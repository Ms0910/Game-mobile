shader_type spatial;
// Sello de un hechizo en el suelo: aros, runas y una estrella por dentro. También es el círculo con el que se apunta.
// UV: de -1 a 1, desde el centro (Spells.Seal).
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.6, 0.9, 1.0);
// Lo que tapa lo de detrás: solo sumando luz, sobre la hierba clara todo acabaría blanco.
const float COVER = 0.60;
// De 0 (cerrado) a 1 (abierto del todo), y lo que se ve.
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// Puntas de la estrella (0 = sin ella), y lo que gira (radianes por segundo).
uniform float points = 7.0;
uniform float spin = 0.25;
// Velo de dentro.
uniform float veil = 0.16;

float band(float d, float wide) {
	return 1.0 - smoothstep(wide * 0.45, wide, abs(d));
}

float dice(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

float stroke(vec2 p, vec2 a, vec2 b) {
	vec2 ab = b - a;
	return 1.0 - smoothstep(0.05, 0.13, length(p - a - ab * clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0)));
}

// Una runa: un palo y dos o tres trazos que le salen, distintos en cada casilla.
float rune(vec2 p, float n) {
	float light = stroke(p, vec2(0.5, 0.1), vec2(0.5, 0.9));
	for (int i = 0; i < 3; i++) {
		float k = float(i);
		if (dice(n * 3.1 + k) < 0.3) continue;
		float side = dice(n * 7.7 + k) < 0.5 ? 0.18 : 0.82;
		light = max(light, stroke(p, vec2(0.5, 0.15 + 0.7 * dice(n + k * 5.3)), vec2(side, 0.15 + 0.7 * dice(n * 1.9 + k * 2.7))));
	}
	return light;
}

void fragment() {
	vec2 p = UV / max(open, 0.02);
	float r = length(p);
	float turn = TIME * spin;
	float angle = atan(p.y, p.x);
	float light = band(r - 0.965, 0.022) + band(r - 0.80, 0.014) + band(r - 0.30, 0.012) * 0.6;
	// Runas entre los dos aros.
	float cells = 20.0;
	float at = (angle + turn) / TAU * cells;
	float n = mod(floor(at), cells);
	vec2 q = vec2(fract(at), (r - 0.825) / 0.115);
	if (q.y > 0.0 && q.y < 1.0) {
		light += rune(q, n + 1.0) * (0.65 + 0.35 * sin(TIME * 3.0 + n * 2.4));
	}
	// Estrella: rectas entre puntas del aro de dentro.
	if (points > 0.5 && r < 0.80) {
		float skip = floor((points - 1.0) * 0.5);
		float far = 0.79 * cos(PI * skip / points);
		for (float i = 0.0; i < points; i += 1.0) {
			float a = TAU * i / points - turn * 0.7;
			light = max(light, band(dot(p, vec2(cos(a), sin(a))) - far, 0.013) * 0.75);
		}
	}
	float inside = 1.0 - step(1.0, r);
	light = clamp(light, 0.0, 1.0) * inside;
	float soft = (veil * (0.35 + 0.65 * r * r)) * inside;
	float all = clamp(light + soft, 0.0, 1.0) * fade;
	ALBEDO = mix(tint * tint * 1.1, mix(tint, vec3(1.0), 0.45) * 1.25, light) * all;
	ALPHA = all * COVER;
}
