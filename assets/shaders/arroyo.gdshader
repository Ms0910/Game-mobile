shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Agua clara que corre. UV: lo que lleva corrido y lo que se aparta del centro (m). Se vuelve transparente en la orilla, y hace
// espuma donde cae y donde roza.

#include "res://assets/shaders/mapa.gdshaderinc"

// 1: agua quieta (la laguna).
uniform float still = 0.0;

varying vec3 world;
varying float fall;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wave(vec2 at, float run) {
	return texture(grain, at / 7.0 - vec2(run * 0.16, 0.0)).r + texture(grain, at / 3.1 - vec2(run * 0.33, run * 0.02)).r;
}

void fragment() {
	float deep = world.y - ground_at(world.xz);
	vec2 at = mix(UV, world.xz, still);
	float run = TIME * mix(1.0, 0.09, still);
	float here = wave(at, run);
	vec3 n = normalize(vec3(here - wave(at + vec2(0.2, 0.0), run), mix(1.5, 4.0, still), here - wave(at + vec2(0.0, 0.2), run)));
	// Lo empinada que baja el agua: de la propia lámina.
	vec3 flat_way = normalize(cross(dFdx(world), dFdy(world)));
	float steep = clamp((1.0 - abs(flat_way.y)) * 22.0 - 0.06, 0.0, 1.0);
	float froth = texture(grain, at / vec2(5.0, 1.7) - vec2(run * 0.30, 0.0)).r;
	float edge = smoothstep(0.30, 0.04, deep);
	float foam = smoothstep(0.66, 0.92, froth + steep * 0.26 + edge * 0.12) * (1.0 - still * 0.85);
	ALBEDO = mix(mix(vec3(0.05, 0.10, 0.09), vec3(0.015, 0.045, 0.045), smoothstep(0.1, 0.8, deep)), vec3(0.50, 0.57, 0.55), foam);
	ROUGHNESS = mix(0.10, 0.7, foam);
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALPHA = smoothstep(0.0, 0.12, deep) * mix(mix(0.45, 0.82, smoothstep(0.1, 0.7, deep)), 0.9, foam);
}
