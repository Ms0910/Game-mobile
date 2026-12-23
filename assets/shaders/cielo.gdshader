shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// Bóveda del cielo: degradado, nubes que se mueven, estrellas y el sol o la luna. Va siempre alrededor de la cámara.

uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform vec3 cloud : source_color;
// Cuánto cielo tapan las nubes, cuánto se ven las estrellas, y tamaño y color del astro.
uniform float cover = 0.4;
uniform float stars = 0.0;
uniform float disc = 0.03;
uniform vec3 light : source_color;
uniform vec3 to_light = vec3(0.0, 1.0, 0.0);

varying vec3 way;

void vertex() {
	way = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
}

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1) * 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void fragment() {
	vec3 d = normalize(way);
	float up = max(d.y, 0.0);
	vec3 color = mix(horizon, top, pow(smoothstep(0.02, 0.75, up), 0.7));

	// Estrellas: una por casilla, solo en algunas, y titilan.
	vec3 p = d * 95.0;
	float luck = hash(floor(p));
	float star = step(0.965, luck) * smoothstep(0.32, 0.0, length(fract(p) - 0.5)) * (0.65 + 0.35 * sin(TIME * (1.0 + luck * 3.0) + luck * 900.0));

	float facing = dot(d, to_light);
	float body = smoothstep(cos(disc) - 0.0006, cos(disc) + 0.0004, facing);
	// La luna tiene manchas; el sol, no.
	vec3 face = d - to_light * facing;
	float spots = mix(1.0, 0.72 + 0.5 * texture(grain, face.xz * 1.4 + 0.2).r, stars);

	// Nubes en una capa plana, que se junta hacia el horizonte.
	vec2 sheet = d.xz / (up + 0.16) * 0.16;
	vec2 drift = TIME * vec2(0.0022, 0.0012);
	float big = texture(grain, sheet + drift).r;
	float n = big * 0.50 + texture(grain, sheet * 2.3 + drift * 1.7).r * 0.26 + texture(grain, sheet * 5.7 + drift * 2.6).r * 0.15 + texture(grain, sheet * 13.0 + drift * 4.0).r * 0.09;
	float thick = smoothstep(0.72 - cover * 0.52, 0.86 - cover * 0.30, n) * smoothstep(0.0, 0.16, up);
	// El lado que mira al astro, más claro.
	float lit = clamp(0.55 + (big - texture(grain, sheet + drift + to_light.xz * 0.02).r) * 3.5 + pow(max(facing, 0.0), 6.0) * 0.5, 0.0, 1.4);

	color += vec3(0.85, 0.9, 1.0) * star * stars * smoothstep(0.08, 0.35, up);
	color += light * pow(max(facing, 0.0), 90.0) * 0.35 + light * pow(max(facing, 0.0), 9.0) * 0.12;
	color = mix(color, light * 1.5 * spots, body);
	color = mix(color, mix(horizon * 0.75, cloud, lit), thick * 0.92);
	ALBEDO = color;
}
