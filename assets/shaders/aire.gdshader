shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Lo que flota en el aire: polen, hojas que caen, luciérnagas, esporas, ceniza y chispas. Cada copia calcula sola dónde
// está dentro de una caja que va con la cámara, así que no le cuesta nada al procesador. INSTANCE_CUSTOM: cuatro dados.

#include "res://assets/shaders/mapa.gdshaderinc"
uniform vec3 color : source_color = vec3(1.0);
uniform vec3 color2 : source_color = vec3(1.0);
// Lado de la caja, hasta qué altura del suelo, tamaño (de y a) y hacia dónde va (m/s).
uniform float side = 40.0;
uniform float tall = 6.0;
uniform vec2 size = vec2(0.02, 0.04);
uniform vec3 speed = vec3(0.0);
// Cuánto da vueltas por el camino, y en qué zona sale.
uniform float wander = 0.5;
uniform float zone = 0.0;
// Si su radio no es 0, solo sale en este sitio (x, z, radio).
uniform vec3 spot = vec3(0.0);
uniform float strength = 1.0;
// 0: mota redonda. 1: hoja que da vueltas. 2: se enciende y se apaga.
uniform int kind = 0;

varying vec4 tone;

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec3 eye = CAMERA_POSITION_WORLD;
	float pace = 0.6 + 0.8 * dice.w;
	vec2 at = dice.xz * side + speed.xz * TIME * pace;
	at += wander * vec2(sin(TIME * 0.7 * pace + dice.w * 40.0), cos(TIME * 0.55 * pace + dice.y * 40.0));
	at = mod(at - eye.xz + side * 0.5, side) - side * 0.5 + eye.xz;
	float high = mod(dice.y * tall + speed.y * TIME * pace, tall);
	float bob = 0.3 * wander * sin(TIME * 0.9 * pace + dice.x * 30.0);
	vec3 p = vec3(at.x, max(ground_at(at), zone > 1.5 && zone < 2.5 ? water : -100.0) + max(high + bob, 0.05), at.y);

	float away = distance(p, eye);
	float a = strength * smoothstep(side * 0.5, side * 0.34, distance(p.xz, eye.xz)) * smoothstep(1.5, 4.0, away);
	a *= smoothstep(0.0, 0.12, high / tall) * smoothstep(1.0, 0.8, high / tall);
	a *= smoothstep(0.35, 0.70, share_at(at, zone));
	if (spot.z > 0.0) {
		a *= smoothstep(spot.z, spot.z * 0.7, distance(at, spot.xy));
	}
	if (kind == 2) {
		a *= pow(max(sin(TIME * (0.8 + dice.w) + dice.x * 50.0), 0.0), 3.0);
	}
	tone = vec4(mix(color, color2, dice.z), a);

	float s = mix(size.x, size.y, dice.w) * step(0.004, a);
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 top = INV_VIEW_MATRIX[1].xyz;
	if (kind == 1) {
		float turn = TIME * (1.2 + dice.x * 1.6) + dice.y * 30.0;
		right = vec3(cos(turn), 0.35 * sin(turn * 1.3), sin(turn));
		top = normalize(cross(right, vec3(0.3 * sin(turn * 0.7), 1.0, 0.3)));
	}
	VERTEX = p + (right * VERTEX.x + top * VERTEX.y) * s;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float a;
	if (kind == 1) {
		// Hoja: dos arcos que se cruzan.
		a = step(abs(p.x), 0.55 * (1.0 - p.y * p.y)) * (0.75 + 0.25 * step(0.05, abs(p.x)));
	} else {
		float soft = max(1.0 - length(p), 0.0);
		a = kind == 2 ? soft * soft * 0.6 + pow(soft, 5.0) * 2.0 : smoothstep(0.0, 0.7, soft);
	}
	ALBEDO = tone.rgb;
	ALPHA = clamp(a * tone.a, 0.0, 1.0);
}
