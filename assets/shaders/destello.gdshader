shader_type spatial;
// Destello en forma de estrella, siempre de cara a la cámara: al salir el rayo, donde da y en el cristal mientras se carga.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.31, 0.94, 0.82);
// Lo que tapa lo de detrás: solo sumando luz, sobre la hierba clara todo acabaría blanco.
const float COVER = 0.62;
uniform float strength = 1.0;
// Giro de los picos (radianes).
uniform float turn = 0.0;

void vertex() {
	float size = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * size, INV_VIEW_MATRIX[1] * size, INV_VIEW_MATRIX[2] * size, MODEL_MATRIX[3]);
}

float spikes(vec2 p, float thin, float reach) {
	vec2 q = abs(p);
	return exp(-q.x * thin) * exp(-q.y * reach) + exp(-q.y * thin) * exp(-q.x * reach);
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec2 a = vec2(p.x * cos(turn) - p.y * sin(turn), p.x * sin(turn) + p.y * cos(turn));
	vec2 b = vec2(a.x - a.y, a.x + a.y) * 0.7071;
	float heart = exp(-r * r * 60.0);
	float light = heart + exp(-r * r * 9.0) * 0.45 + spikes(a, 34.0, 3.4) * 0.8 + spikes(b, 44.0, 6.5) * 0.5;
	light *= 1.0 - smoothstep(0.55, 1.0, r);
	light = min(light, 1.0) * strength;
	ALBEDO = mix(tint * tint * 1.15, mix(tint, vec3(1.0), 0.75) * 1.35, clamp(heart * 1.2 + light * light * 0.5, 0.0, 1.0)) * light;
	ALPHA = light * COVER;
}
