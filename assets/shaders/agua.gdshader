shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Agua estancada de la ciénaga: oscura como el té, con lentejas de agua a corros y ondas lentas. Refleja lo que tiene encima, se deja
// ver el fondo en la orilla y le llega la luz de los faroles.

#include "res://assets/shaders/mapa.gdshaderinc"

// Luz de las lámparas pintada en el suelo (la misma que en suelo.gdshader).
uniform sampler2D painted : filter_linear, repeat_disable, hint_default_black;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
// Pasos con los que se busca lo que se refleja (0: solo el cielo). Lo pone Settings.
uniform int mirror = 28;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Dos números al azar por casilla. Con enteros: con senos, lejos del centro saldrían anillos.
vec2 chance(ivec2 id) {
	uvec2 v = uvec2(id + 65536) * 1664525u + 1013904223u;
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	v ^= v >> uvec2(16u);
	v.x += v.y * 1664525u;
	v.y += v.x * 1664525u;
	return vec2(v & uvec2(0xffffu)) / 65535.0;
}

float wave(vec2 at) {
	return texture(grain, at / 11.0 + TIME * vec2(0.012, 0.007)).r + texture(grain, at / 5.0 - TIME * vec2(0.010, 0.016)).r * 0.6;
}

void fragment() {
	float deep = world.y - ground_at(world.xz);
	float away = length(VERTEX);
	float here = wave(world.xz);
	// De lejos, más lisa: si no, chispea.
	float calm = 1.0 / (1.0 + away * 0.05);
	vec3 n = normalize(vec3((here - wave(world.xz + vec2(0.25, 0.0))) * calm, 3.2, (here - wave(world.xz + vec2(0.0, 0.25))) * calm));

	// Lentejas de agua: corros con el borde comido, y de cerca, hojita a hojita.
	vec2 drift = world.xz + TIME * vec2(0.010, 0.004);
	float patch_at = texture(grain, drift / 41.0).r * 0.62 + texture(grain, drift / 13.0).r * 0.28 + texture(grain, drift / 3.1).r * 0.18;
	vec2 dot_at = drift * 26.0;
	// En cuanto una hojita ocupa menos de un par de puntos de pantalla, se pinta el corro entero.
	float blur = smoothstep(0.25, 0.7, max(length(dFdx(dot_at)), length(dFdy(dot_at))));
	vec2 dice = mix(chance(ivec2(floor(dot_at))), vec2(0.5), blur);
	float leaf = smoothstep(0.48, 0.34, length(fract(dot_at) - 0.5 - (dice - 0.5) * 0.3));
	leaf = mix(leaf, 0.72, blur);
	float carpet = smoothstep(0.595, 0.645, patch_at + (dice.x - 0.5) * 0.05 + smoothstep(0.7, 0.1, deep) * 0.045);
	float scum = carpet * leaf;
	vec3 green = mix(vec3(0.052, 0.082, 0.020), vec3(0.105, 0.125, 0.030), dice.y) * (0.75 + 0.5 * texture(grain, drift / 7.0).r);

	vec4 lamp = textureLod(painted, (world.xz - origin) / vec2(textureSize(painted, 0)), 0.0);
	vec3 water_tone = mix(vec3(0.040, 0.036, 0.018), vec3(0.008, 0.014, 0.012), smoothstep(0.1, 1.1, deep));
	ALBEDO = mix(water_tone, green, scum);
	ROUGHNESS = mix(0.06, 0.95, scum);
	SPECULAR = mix(0.62, 0.04, scum);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	// La luz se cuela por el agua y brilla en las ondas.
	EMISSION = lamp.rgb * 2.0 * (mix(water_tone * 1.6 + 0.004, green, scum) + (1.0 - scum) * 0.030 * smoothstep(0.95, 1.25, here + 0.12));
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if (mirror > 0 && scum < 0.8) {
		vec3 way = reflect(-VIEW, NORMAL);
		vec3 spot = VERTEX;
		float grid = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		float gone = 0.25 + away * 0.01;
		float before = 0.0;
		vec3 seen = vec3(0.0);
		float hit = 0.0;
		for (int i = 0; i < mirror; i++) {
			float now = before + gone * mix(0.7, 1.0, grid);
			spot = VERTEX + way * now;
			vec4 clip = PROJECTION_MATRIX * vec4(spot, 1.0);
			vec2 uv = clip.xy / clip.w * 0.5 + 0.5;
			if (clip.w <= 0.0 || uv.x < 0.0 || uv.x > 1.0 || uv.y < 0.0 || uv.y > 1.0) {
				break;
			}
			float raw = textureLod(depth_map, uv, 0.0).r;
			vec4 back = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, raw, 1.0);
			float behind = back.z / back.w - spot.z;
			if (raw > 0.0 && behind > 0.0 && behind < gone * 1.8 + 0.4) {
				// Entre el paso anterior y este, dónde topa.
				float a = before;
				float b = now;
				for (int k = 0; k < 5; k++) {
					float m = (a + b) * 0.5;
					vec4 c = PROJECTION_MATRIX * vec4(VERTEX + way * m, 1.0);
					vec2 q = c.xy / c.w * 0.5 + 0.5;
					vec4 f = INV_PROJECTION_MATRIX * vec4(q * 2.0 - 1.0, textureLod(depth_map, q, 0.0).r, 1.0);
					if (f.z / f.w > (VERTEX + way * m).z) {
						b = m;
						uv = q;
					} else {
						a = m;
					}
				}
				vec2 rim = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(1.0), vec2(0.92), uv);
				hit = rim.x * rim.y;
				seen = textureLod(screen, uv, 1.0).rgb;
				break;
			}
			before = now;
			gone *= 1.17;
		}
		RADIANCE = vec4(seen, hit);
	}
#endif
	ALPHA = max(smoothstep(0.0, 0.10, deep) * mix(0.60, 0.965, smoothstep(0.05, 0.9, deep)), scum * smoothstep(0.0, 0.05, deep));
}
