shader_type spatial;
// Anillo que se abre y se apaga, con otro dentro a trazos, como un sello: al salir el rayo y donde da.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.31, 0.94, 0.82);
// Lo que tapa lo de detrás: solo sumando luz, sobre la hierba clara todo acabaría blanco.
const float COVER = 0.62;
// De 0 (acaba de salir) a 1 (apagado).
uniform float time : hint_range(0.0, 1.0) = 0.0;
uniform float strength = 1.0;
// Trazos del anillo de dentro.
uniform float marks = 9.0;

float band(float r, float at, float wide) {
	return 1.0 - smoothstep(0.0, wide, abs(r - at));
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float angle = atan(p.y, p.x);
	float open = 1.0 - pow(1.0 - time, 3.0);
	float at = mix(0.12, 0.90, open);
	float wide = mix(0.16, 0.05, open);
	float light = band(r, at, wide);
	// Por dentro, un velo que se va detrás del anillo.
	light += smoothstep(at - 0.45, at, r) * step(r, at) * 0.22;
	float dash = smoothstep(-0.15, 0.25, sin(angle * marks + time * 5.0));
	light += band(r, at * 0.72, wide * 0.6) * dash * 0.7;
	light *= pow(max(1.0 - time, 0.0), 1.4) * strength * (1.0 - smoothstep(0.95, 1.0, r));
	light = clamp(light, 0.0, 1.0);
	ALBEDO = mix(tint * tint * 1.1, mix(tint, vec3(1.0), 0.6) * 1.2, band(r, at, wide * 0.35) * 0.8) * light;
	ALPHA = light * COVER;
}
