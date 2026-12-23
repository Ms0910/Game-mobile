shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// Burbujas de la ciénaga: salen del agua, crecen y revientan, cada vez en otro sitio. INSTANCE_CUSTOM: cuatro dados.

#include "res://assets/shaders/mapa.gdshaderinc"
uniform float side = 34.0;

varying float fade;

float pick(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec3 eye = CAMERA_POSITION_WORLD;
	float beat = TIME / (2.0 + 2.5 * dice.w) + dice.y * 17.0;
	float turn = floor(beat);
	float age = beat - turn;
	vec2 at = vec2(pick(dice.x * 13.0 + turn), pick(dice.z * 29.0 + turn * 1.7)) * side;
	at = mod(at - eye.xz + side * 0.5, side) - side * 0.5 + eye.xz;
	float deep = step(0.12, water - ground_at(at)) * step(abs(zone_at(at) - 2.0), 0.6);
	float grown = smoothstep(0.0, 0.75, age) * (1.0 + 0.5 * smoothstep(0.93, 1.0, age));
	fade = 1.0 - smoothstep(0.93, 1.0, age);
	vec3 p = vec3(at.x, water, at.y) + VERTEX * mix(0.05, 0.16, dice.w) * smoothstep(1.0, 2.5, distance(vec3(at.x, water, at.y), eye)) * grown * deep;
	VERTEX = p;
}

void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = vec3(0.55, 0.64, 0.36);
	ROUGHNESS = 0.08;
	SPECULAR = 0.8;
	ALPHA = (0.55 + 0.45 * rim) * fade;
}
