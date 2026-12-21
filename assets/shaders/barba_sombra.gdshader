// Sombra de la barba (piel sin afeitar): la malla «Sombra» de las barbas.
//
// El alfa del color de vértice dice cuánta sombra hay en cada sitio (más en el centro de la
// barba, nada en el borde). Encima se dibujan puntitos de pelo cortado; de lejos, cuando son
// más pequeños que un píxel, se funden en un tono medio.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

uniform vec3 hair_color : source_color = vec3(0.33, 0.13, 0.07);
// Puntitos por metro (a la escala del mundo).
uniform float dot_density = 900.0;

varying vec3 v_pos;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

void vertex() {
	v_pos = VERTEX * length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	vec3 p = v_pos * dot_density;
	vec3 cell = floor(p);
	vec3 off = vec3(hash3(cell), hash3(cell + 7.1), hash3(cell + 13.7)) * 0.5 + 0.25;
	float d = length(fract(p) - off);
	float pore = (1.0 - smoothstep(0.18, 0.34, d)) * step(0.35, hash3(cell + 3.3));
	float detail = 1.0 - smoothstep(0.35, 1.0, fwidth(p.x) + fwidth(p.y));
	float dots = mix(0.55, mix(0.35, 1.0, pore), detail);
	ALBEDO = hair_color * COLOR.rgb;
	ALPHA = clamp(COLOR.a * dots * 1.35, 0.0, 1.0);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
