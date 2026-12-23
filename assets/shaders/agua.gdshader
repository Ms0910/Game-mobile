shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;
// Agua estancada de la ciénaga: turbia, con ondas lentas y verdín. Se vuelve transparente en la orilla.

#include "res://assets/shaders/mapa.gdshaderinc"

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float wave(vec2 at) {
	return texture(grain, at / 11.0 + TIME * vec2(0.012, 0.007)).r + texture(grain, at / 5.0 - TIME * vec2(0.010, 0.016)).r;
}

void fragment() {
	float deep = world.y - ground_at(world.xz);
	float here = wave(world.xz);
	vec3 n = normalize(vec3(here - wave(world.xz + vec2(0.25, 0.0)), 4.5, here - wave(world.xz + vec2(0.0, 0.25))));
	float scum = smoothstep(0.56, 0.68, texture(grain, world.xz / 23.0 + TIME * 0.002).r);
	ALBEDO = mix(vec3(0.018, 0.035, 0.026), vec3(0.075, 0.105, 0.03), scum);
	ROUGHNESS = mix(0.16, 0.8, scum);
	SPECULAR = 0.45;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALPHA = smoothstep(0.0, 0.32, deep) * 0.88;
}
