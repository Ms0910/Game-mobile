shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// Mariposas y aves lejanas: van solas, sin que nadie las mueva. Dan vueltas alrededor de un sitio y baten las alas.
// UV2.x: cuánto se aleja del cuerpo cada punto del ala (con signo). INSTANCE_CUSTOM: cuatro dados.

#include "res://assets/shaders/mapa.gdshaderinc"
uniform float side = 50.0;
uniform float zone = 0.0;
// Radio y rapidez de la vuelta, altura (de y a), aleteos por segundo, parte del tiempo que planea y tamaño.
uniform float radius = 2.0;
uniform float pace = 1.0;
uniform vec2 high = vec2(0.5, 1.6);
uniform float flaps = 7.0;
uniform float glide = 0.0;
uniform float size = 1.0;

varying vec3 tone;

vec3 place(vec4 dice, vec2 home, float time) {
	float t = time * pace * (0.7 + 0.6 * dice.w) * (dice.x > 0.5 ? 1.0 : -1.0) + dice.y * 40.0;
	vec2 at = vec2(sin(t) + 0.45 * sin(t * 2.3 + dice.w * 9.0), cos(t) + 0.45 * cos(t * 1.7 + dice.z * 9.0)) * radius * (0.6 + 0.8 * dice.z);
	return vec3(home.x + at.x, mix(high.x, high.y, dice.y) + (0.25 * sin(t * 3.1) + 0.12 * sin(t * 7.7)) * min(radius * 0.4, 2.0), home.y + at.y);
}

void vertex() {
	vec4 dice = INSTANCE_CUSTOM;
	vec3 eye = CAMERA_POSITION_WORLD;
	vec2 home = mod(dice.xz * side - eye.xz + side * 0.5, side) - side * 0.5 + eye.xz;
	vec3 p = place(dice, home, TIME);
	vec3 ahead = normalize(place(dice, home, TIME + 0.05) - p);
	p.y += ground_at(home);
	float seen = step(abs(zone_at(home) - zone), 0.4) * smoothstep(side * 0.5, side * 0.42, distance(home, eye.xz));

	// Pegada a la cámara taparía media pantalla.
	seen *= smoothstep(1.2, 2.6, distance(p, eye));

	float beat = sin(TIME * flaps * 6.2832 * (0.85 + 0.3 * dice.w) + dice.x * 60.0);
	beat = mix(beat, 0.25, glide * smoothstep(-0.2, 0.3, sin(TIME * 0.8 + dice.y * 50.0)));
	vec3 v = VERTEX;
	float out_at = abs(UV2.x);
	float angle = beat * 1.05 + 0.15;
	v.x = sign(UV2.x) * out_at * cos(angle) + (UV2.x == 0.0 ? VERTEX.x : 0.0);
	v.y += out_at * sin(angle);

	vec3 back = -ahead;
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), back));
	vec3 top = cross(back, right);
	p += (right * v.x + top * v.y + back * v.z) * size * seen * (0.8 + 0.4 * dice.z);
	tone = COLOR.rgb;
	NORMAL = top;
	VERTEX = p;
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
	BACKLIGHT = tone * 0.5;
}
