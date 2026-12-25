shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Agua clara que corre. UV: lo que lleva corrido y lo que se aparta del centro (m). Se vuelve transparente en la orilla, y hace
// espuma donde cae y donde roza.

#include "res://assets/shaders/mapa.gdshaderinc"

// 1: agua quieta (la laguna).
uniform float still = 0.0;
// Color de lo hondo y de donde se ve el fondo.
uniform vec3 deep_tone : source_color = vec3(0.05, 0.16, 0.19);
uniform vec3 shallow_tone : source_color = vec3(0.20, 0.36, 0.33);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Ondas largas que bajan con la corriente y otras cortas que las cruzan.
float wave(vec2 at, float run) {
	return texture(grain, at / vec2(26.0, 15.0) - vec2(run * 0.050, 0.0)).r * 2.2
		+ texture(grain, at / vec2(11.0, 7.0) - vec2(run * 0.125, run * 0.010)).r * 0.8
		+ texture(grain, at.yx / 4.3 - vec2(run * 0.02, run * 0.24)).r * 0.16;
}

void fragment() {
	float deep = world.y - ground_at(world.xz);
	vec2 at = mix(UV, world.xz, still);
	float run = TIME * mix(1.0, 0.10, still);
	// Lo empinada que baja, sacado de la propia lámina.
	vec3 lie = normalize(cross(dFdx(world), dFdy(world)));
	float steep = smoothstep(0.02, 0.35, 1.0 - abs(lie.y));
	float here = wave(at, run);
	vec2 lean = vec2(here - wave(at + vec2(0.3, 0.0), run), here - wave(at + vec2(0.0, 0.3), run));
	// De lejos, más lisa: si no, chispea.
	float calm = 1.0 / (1.0 + length(VERTEX) * 0.018);
	vec3 n = normalize(vec3(lean.x * calm, mix(1.25, 1.6, still), lean.y * calm));

	// Vetas de espuma: pocas en lo llano, junto a la orilla algunas, y toda la caída.
	float streak = texture(grain, at / vec2(9.0, 1.9) - vec2(run * 0.16, 0.0)).r * 0.6 + texture(grain, at / vec2(3.4, 1.1) - vec2(run * 0.42, 0.0)).r * 0.4;
	float edge = smoothstep(0.42, 0.05, deep);
	float foam = smoothstep(0.66, 0.84, streak + edge * 0.17 + steep * 0.42) * (1.0 - still * 0.9);
	foam = max(foam, steep * smoothstep(0.30, 0.62, streak));

	vec3 tone = mix(shallow_tone, deep_tone, smoothstep(0.1, 1.5, deep));
	ALBEDO = mix(tone * 0.55, vec3(0.62, 0.70, 0.70), foam);
	ROUGHNESS = mix(0.07, 0.75, foam);
	SPECULAR = mix(0.55, 0.2, foam);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float facing = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALPHA = smoothstep(0.0, 0.14, max(deep, steep * 0.5)) * mix(mix(0.50, 0.93, smoothstep(0.1, 1.4, deep)) + 0.2 * facing * facing, 0.95, foam);
}
