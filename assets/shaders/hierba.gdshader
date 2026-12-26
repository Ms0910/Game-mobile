shader_type spatial;
render_mode cull_disabled;
// Hierba brizna a brizna, y las flores que asoman entre ella (Grass). Cada brizna pisa el suelo donde le toca, se dobla con las rachas
// de viento, se aparta de quien pasa y encoge hasta desaparecer a lo lejos. A contraluz se enciende.
// UV: x, de lado a lado (-1 a 1); y, de abajo arriba. UV2: de dónde sale, desde el centro de la mata. COLOR: el tono de la mata; COLOR.a: al azar.

#include "res://assets/shaders/mapa.gdshaderinc"
#include "res://assets/shaders/nubes.gdshaderinc"
// Luz y sombra pintadas en el suelo (las mismas que en suelo.gdshader).
uniform sampler2D painted : filter_linear, repeat_disable, hint_default_black;
// Hasta dónde llega (m).
uniform float reach = 60.0;
// Quien anda por ella (los pies).
uniform vec3 walker = vec3(0.0, -999.0, 0.0);
// Pétalos: las flores llevan UV.y mayor que 1; el puro de las espadañas, mayor que 2.
varying vec3 tone;
varying vec3 lamp;
varying float high;
varying float lit;

void vertex() {
	vec2 root = (MODEL_MATRIX * vec4(UV2.x, 0.0, UV2.y, 1.0)).xz;
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float dice = COLOR.a;
	high = UV.y;
	float bend = min(high, 1.0) * min(high, 1.0);
	float small = smoothstep(reach * (0.72 + 0.28 * dice), reach * (0.45 + 0.30 * dice), distance(root, CAMERA_POSITION_WORLD.xz));
	vec3 off = (at - vec3(root.x, MODEL_MATRIX[3].y, root.y)) * small;
	// Las rachas cruzan el prado; cada brizna tiembla además a lo suyo.
	float gust = textureLod(grain, root / 46.0 - TIME * vec2(0.055, 0.030), 0.0).r;
	gust = smoothstep(0.32, 0.72, gust);
	vec2 push = vec2(0.86, 0.50) * (0.10 + 0.55 * gust) + 0.05 * vec2(sin(TIME * 3.1 + dice * 40.0), cos(TIME * 2.6 + dice * 57.0)) * (0.4 + gust);
	vec2 away = root - walker.xz;
	float near = smoothstep(0.95, 0.15, length(away)) * step(abs(walker.y - MODEL_MATRIX[3].y), 1.2);
	push = mix(push, normalize(away + 0.001) * 1.25, near);
	float tall = off.y;
	off.xz += push * bend * tall;
	off.y *= 1.0 - 0.45 * dot(push, push) * bend;
	vec3 world = vec3(root.x, ground_at(root) - 0.02, root.y) + off;
	VERTEX = (inverse(MODEL_MATRIX) * vec4(world, 1.0)).xyz;
	// Casi como el suelo: así el prado se ilumina de una pieza y no como cuchillas sueltas.
	vec3 side = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	NORMAL = normalize(inverse(mat3(MODEL_MATRIX)) * normalize(vec3(0.0, 1.0, 0.0) + side * 0.35 + vec3(push.x, 0.0, push.y) * 0.4 * bend));
	tone = COLOR.rgb * (0.80 + 0.45 * dice);
	// Unas cuantas, secas.
	tone = mix(tone, vec3(1.15, 0.92, 0.48) * dot(tone, vec3(0.4)), step(0.90, fract(dice * 7.3)) * 0.7);
	vec4 spot = textureLod(painted, (root - origin) / vec2(textureSize(painted, 0)), 0.0);
	lamp = spot.rgb * 2.0;
	lit = spot.a * cloud_shadow(root, TIME) * (0.88 + 0.25 * gust);
}

void fragment() {
	vec3 color;
	float deep;
	if (high > 2.02) {
		color = mix(vec3(0.075, 0.038, 0.018), vec3(0.20, 0.17, 0.09), step(high, 2.35)) * dot(tone, vec3(0.5));
		deep = 1.0;
	} else if (high > 1.02) {
		// Pétalos, y el botón del medio.
		color = mix(vec3(0.95, 0.62, 0.06), tone, smoothstep(0.25, 0.40, abs(UV.x)));
		deep = 1.0;
	} else {
		float up = clamp(high, 0.0, 1.0);
		color = mix(vec3(0.075, 0.105, 0.030), vec3(0.20, 0.31, 0.060), up) * tone;
		// El nervio.
		color *= 1.0 - 0.22 * smoothstep(0.35, 0.0, abs(UV.x));
		deep = mix(0.30, 1.0, smoothstep(0.0, 0.65, up));
	}
	ALBEDO = color * deep * lit;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// Sin la luz que la atraviesa quedaría apagada.
	ALBEDO *= 1.7;
#endif
	ROUGHNESS = 0.62;
	SPECULAR = 0.22 * deep;
	EMISSION = color * lamp * deep * 1.2;
	BACKLIGHT = color * vec3(1.05, 1.15, 0.55) * deep * lit * 1.1;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
