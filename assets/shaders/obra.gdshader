shader_type spatial;
// Lo construido: piedra, yeso, madera y teja (art/ciudad). Las UV van en metros. El tono de cada pieza va en COLOR; su alfa es lo entera que
// está (0: carbonizada). El alfa de la textura de color es la altura: con ella se hunden las juntas de verdad al verlas de cerca.

uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
// Metros que abarca la textura, y lo hondo de su relieve (m).
uniform vec2 tile = vec2(3.0);
uniform float deep = 0.04;
uniform vec2 rough = vec2(0.95, 0.75);
uniform float bump = 1.0;
// Musgo donde da la humedad, y barro que salpica al pie.
uniform float moss = 0.35;
uniform float splash = 0.5;
// Cuánto le cambia el color el tono de cada edificio (wash), y hasta dónde se ve hundido (m).
uniform float dyed = 0.0;
uniform float near = 16.0;

// En OpenGL no caben tantas piezas con lo suyo propio: ahí Buildings reparte materiales.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
uniform vec4 wash : source_color = vec4(1.0);
#else
instance uniform vec4 wash : source_color, instance_index(1) = vec4(1.0);
#endif
// Lo quemado que está todo el edificio, de abajo arriba y por un lado.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
uniform float burnt = 0.0;
#else
instance uniform float burnt : instance_index(0) = 0.0;
#endif

varying vec3 world;
varying float above;
varying vec4 tone;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	above = world.y - MODEL_MATRIX[3].y;
	tone = COLOR;
}

void fragment() {
	vec2 uv = UV / tile;
	float away = length(VERTEX);
	vec2 dx = dFdx(uv);
	vec2 dy = dFdy(uv);
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
	if (deep > 0.0 && away < near) {
		// Se avanza por dentro de la piedra hasta topar con ella.
		vec3 view = normalize(vec3(dot(VIEW, TANGENT), dot(VIEW, -BINORMAL), dot(VIEW, NORMAL)));
		float steps = mix(22.0, 8.0, clamp(view.z, 0.0, 1.0));
		vec2 move = view.xy / max(view.z, 0.25) * deep / tile * smoothstep(near, near * 0.5, away) / steps;
		float level = 1.0;
		float high = textureGrad(color, uv, dx, dy).a;
		float last = high;
		for (int i = 0; i < 22 && high < level; i++) {
			level -= 1.0 / steps;
			uv -= move;
			last = high;
			high = textureGrad(color, uv, dx, dy).a;
		}
		float over = high - level;
		float under = level + 1.0 / steps - last;
		uv += move * clamp(over / max(over + under, 0.001), 0.0, 1.0);
	}
#endif
	vec4 t = textureGrad(color, uv, dx, dy);
	float broad = texture(grain, world.xz / 31.0 + world.y / 23.0).r;
	float fine = texture(grain, (abs(NORMAL.y) > 2.0 ? world.xz : world.xy + world.zx) / 5.3).r;
	vec3 up = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	vec3 c = t.rgb * tone.rgb * mix(vec3(1.0), wash.rgb, dyed);
	c *= 0.84 + 0.32 * broad;
	// Musgo: en lo que mira al cielo, en las juntas y cerca del suelo.
	float damp = moss * (smoothstep(0.35, 0.95, up.y) * 0.75 + smoothstep(1.6, 0.0, above) * 0.65 + 0.10) + moss * (0.5 - t.a) * 0.5;
	float green = smoothstep(0.50, 0.72, damp + (fine - 0.5) * 0.9 + (broad - 0.5) * 0.7);
	c = mix(c, vec3(0.115, 0.150, 0.045) * (0.7 + 0.7 * fine), green * 0.85);
	float mud = splash * smoothstep(0.75, 0.0, above + (fine - 0.5) * 0.7);
	c = mix(c, c * vec3(0.46, 0.38, 0.29), mud);
	// Hollín.
	float soot = clamp((1.0 - tone.a) * (0.80 + 0.4 * fine) + burnt * smoothstep(0.30, 0.62, broad * 0.6 + fine * 0.4 + 0.10), 0.0, 1.0);
	c = mix(c, vec3(dot(c, vec3(0.33))) * vec3(0.13, 0.12, 0.115), soot);
	ALBEDO = c;
	NORMAL_MAP = textureGrad(relief, uv, dx, dy).rgb;
	NORMAL_MAP_DEPTH = bump * (1.0 - 0.4 * green);
	ROUGHNESS = mix(mix(rough.x, rough.y, t.a), 0.95, max(green, soot));
	SPECULAR = 0.35;
	AO = mix(0.55, 1.0, smoothstep(0.05, 0.6, t.a));
	AO_LIGHT_AFFECT = 0.35;
	// Las vigas que aún arden por dentro.
	float ember = smoothstep(0.86, 1.0, soot) * smoothstep(0.80, 0.95, fine) * smoothstep(0.5, 0.2, t.a) * (1.0 - tone.a);
	EMISSION = vec3(1.0, 0.20, 0.03) * ember * (1.0 + 0.6 * sin(TIME * 1.7 + world.x + world.y * 2.0)) * 1.6;
}
