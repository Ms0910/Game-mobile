// Superficie de las piezas de equipo: el dibujo se hace aquí. Con TEXTURED va encima de las texturas de un modelo, que se
// retiñen por separado en el cuero y en el metal.

#ifdef TEXTURED
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D orm_tex : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2D relief_tex : hint_normal, filter_linear_mipmap_anisotropic;
#endif

uniform vec3 base : source_color = vec3(0.4);
uniform vec3 second : source_color = vec3(0.2);
// Con texturas: el color del metal, y cuánto manda el tinte sobre el color de la textura.
uniform vec3 metal_tint : source_color = vec3(0.7);
uniform float recolor = 1.0;
uniform float gain = 2.6;
uniform float metal = 0.0;
uniform float rough = 0.7;

// 0 liso · 1 grietas encendidas · 2 musgo · 3 nácar · 4 corteza · 5 cristal · 6 lunares · 7 metal gastado
uniform int pattern = 0;
uniform float size = 40.0;
uniform float depth = 0.4;
// Cuánto se reparten las grietas (0 a 1).
uniform float spread = 1.0;
uniform vec3 glow : source_color = vec3(0.0);
uniform float glow_power = 0.0;
// Brillo del borde, el de las piezas épicas y legendarias.
uniform float rim = 0.0;
// La malla se dobla con los huesos: el sitio de cada punto en reposo va en CUSTOM0.
uniform bool skinned = false;

varying vec3 v_at;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float cloud(vec3 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.0) * 0.3 + noise(p * 4.3 + 3.0) * 0.15;
}

// Distancia al punto más cercano y al siguiente.
vec2 cells(vec3 p) {
	vec3 i = floor(p);
	vec2 best = vec2(9.0);
	for (int x = -1; x <= 1; x++) for (int y = -1; y <= 1; y++) for (int z = -1; z <= 1; z++) {
		vec3 c = i + vec3(float(x), float(y), float(z));
		float d = length(c + 0.15 + 0.7 * vec3(hash(c), hash(c + 5.3), hash(c + 9.1)) - p);
		best = d < best.x ? vec2(d, best.x) : vec2(best.x, min(best.y, d));
	}
	return best;
}

vec3 bump(vec3 at, vec3 n, float height, float much) {
	vec3 px = dFdx(at);
	vec3 py = dFdy(at);
	vec3 r1 = cross(py, n);
	vec3 r2 = cross(n, px);
	float det = dot(px, r1);
	vec3 slope = sign(det) * (dFdx(height) * r1 + dFdy(height) * r2);
	return normalize(abs(det) * n - slope * much);
}

void vertex() {
	v_at = skinned ? CUSTOM0.xyz : VERTEX;
}

void fragment() {
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	vec3 color = base;
	float metallic = metal;
	float roughness = rough;
#ifdef TEXTURED
	{
		vec3 tex = texture(color_tex, UV).rgb;
		vec3 orm = texture(orm_tex, UV).rgb;
		float light = dot(tex, vec3(0.3, 0.55, 0.15));
		metallic = orm.b * 0.8;
		roughness = clamp(orm.g * mix(1.0, rough / 0.7, 0.6), 0.12, 1.0);
		// Lo muy claro (rodilleras, hebillas) no se dispara.
		light *= gain;
		light /= 1.0 + max(light - 0.7, 0.0) * 1.1;
		color = mix(tex, light * mix(base, metal_tint, smoothstep(0.25, 0.75, orm.b)), recolor);
		NORMAL_MAP = texture(relief_tex, UV).xyz;
	}
#endif
	vec3 p = v_at * size;
	float h = 0.0;
	vec3 light_out = vec3(0.0);
	float face = clamp(dot(n, VIEW), 0.0, 1.0);
	if (pattern == 1) {
		vec3 warp = p + cloud(p * 0.7) * 2.0;
		vec2 c = cells(warp);
		float crack = 1.0 - smoothstep(0.0, 0.16, c.y - c.x);
		float where = smoothstep(0.38, 0.62, cloud(p * 0.35 + 11.0) - 0.22 * (1.0 - spread));
		float beat = 0.7 + 0.3 * sin(TIME * 1.7 + cloud(p * 0.3) * 9.0);
		light_out = glow * glow_power * crack * where * beat;
		color = mix(color * (0.65 + 0.6 * cloud(p * 2.0)), second * 0.25, crack);
		h = -crack;
	} else if (pattern == 2) {
		float m = smoothstep(0.42, 0.62, cloud(p) - 0.05 + 0.20 * (INV_VIEW_MATRIX * vec4(n, 0.0)).y);
		float tuft = noise(p * 9.0);
		color = mix(color, second * (0.6 + 0.8 * tuft), m);
		metallic *= 1.0 - m;
		roughness = mix(roughness, 1.0, m);
		h = m * (0.6 + 0.6 * tuft);
	} else if (pattern == 3) {
		float swirl = cloud(p) * 0.5;
		vec3 sheen = 0.5 + 0.5 * cos(6.2832 * (face * 0.85 + swirl + vec3(0.0, 0.33, 0.62)));
		color = mix(base, second, smoothstep(0.25, 0.95, 1.0 - face + swirl * 0.5)) + sheen * 0.07;
		h = noise(p * 3.0) * 0.25;
	} else if (pattern == 4) {
		vec3 q = p * vec3(1.0, 0.28, 1.0);
		float ridge = abs(cloud(q + cloud(p * 0.5) * 1.2) - 0.5) * 2.0;
		float r = smoothstep(0.0, 0.38, ridge);
		color = mix(second, color * (0.75 + 0.5 * cloud(p * 1.7)), r);
		h = r;
		light_out = glow * glow_power * (1.0 - smoothstep(0.0, 0.10, ridge));
	} else if (pattern == 5) {
		float vein = cloud(p * 0.6 + n * 0.8);
		color = mix(second, base, smoothstep(0.3, 0.7, vein));
		light_out = glow * glow_power * (0.18 + 0.55 * pow(1.0 - face, 2.0) + 0.5 * smoothstep(0.55, 0.75, vein));
		h = 0.0;
	} else if (pattern == 6) {
		vec2 c = cells(p);
		float dot_in = 1.0 - smoothstep(0.24, 0.30, c.x);
		color = mix(color * (0.85 + 0.3 * cloud(p * 1.5)), second, dot_in);
		h = dot_in * 0.7;
	} else if (pattern == 7) {
		float wear = cloud(p);
		float scratch = noise(p * vec3(9.0, 0.7, 9.0));
		color = mix(color, second, smoothstep(0.45, 0.75, wear) * 0.7) * (0.9 + 0.2 * scratch);
		roughness = clamp(roughness + (wear - 0.5) * 0.35, 0.1, 1.0);
		h = wear * 0.15 + scratch * 0.08;
	}
#ifndef TEXTURED
	NORMAL = h != 0.0 ? bump(VERTEX, n, h / size, depth) : n;
	n = NORMAL;
#endif
	float edge = pow(1.0 - face, 3.0);
	light_out += glow * rim * edge * (0.75 + 0.25 * sin(TIME * 2.1 + v_at.y * 9.0));
	ALBEDO = clamp(color, 0.0, 1.0);
	METALLIC = metallic;
	ROUGHNESS = roughness;
	EMISSION = light_out;
}
