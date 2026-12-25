// Barra con forma de espada (SwordBar): la hoja se llena desde la guarda hacia la punta. Sin empuñadura (`hilt` = 0) queda solo
// una hoja estrecha.
shader_type canvas_item;

// Lo que mide la barra (píxeles de la interfaz), y cuánto está llena.
uniform vec2 size = vec2(440.0, 64.0);
uniform float part = 1.0;
uniform vec3 fill : source_color = vec3(0.2, 0.6, 0.2);
// La mitad del ancho de la hoja, y lo que ocupa la empuñadura.
uniform float blade = 13.0;
uniform float hilt = 84.0;
uniform vec3 metal : source_color = vec3(0.55, 0.43, 0.26);
uniform vec3 steel : source_color = vec3(0.62, 0.66, 0.70);

const float GUARD = 24.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// Pone `color` encima, donde la distancia `d` es negativa.
void lay(inout vec4 under, vec3 color, float d, float soft) {
	float a = smoothstep(soft, -soft, d);
	under = vec4(mix(under.rgb, color, a), max(under.a, a));
}

vec3 bronze(vec2 at, vec2 slope) {
	float light = dot(slope, vec2(-0.45, -0.89));
	return metal * (0.75 + 0.35 * noise(at * 0.35)) * (0.75 + 0.7 * light) + vec3(1.0, 0.86, 0.6) * pow(max(light, 0.0), 4.0) * 0.35;
}

void fragment() {
	vec2 p = vec2(UV.x * size.x, (UV.y - 0.5) * size.y);
	float soft = 0.75 * fwidth(p.x);
	float y = abs(p.y);

	// La hoja: recta, y en curva hacia la punta.
	float start = hilt > 0.0 ? hilt - 4.0 : 3.0;
	float end = size.x - 4.0;
	float point = blade * 3.4;
	float k = clamp((p.x - end + point) / point, 0.0, 1.0);
	float slope = blade * 1.7 * pow(k, 0.7) / point;
	float d_blade = max((y - blade * (1.0 - pow(k, 1.7))) / sqrt(1.0 + slope * slope), max(start - p.x, p.x - end));

	// La empuñadura: pomo, puño y guarda, con las puntas hacia la hoja.
	float d_grip = 1e3;
	float d_guard = 1e3;
	float d_ball = 1e3;
	float d_pommel = 1e3;
	float bend = hilt - 8.0 + 0.012 * y * y;
	vec2 ball = vec2(hilt - 8.0 + 0.012 * GUARD * GUARD, sign(p.y) * GUARD);
	if (hilt > 0.0) {
		float along = clamp((p.x - 16.0) / (hilt - 26.0), 0.0, 1.0);
		d_grip = max(y - 5.2 - 1.6 * sin(along * PI), max(16.0 - p.x, p.x - hilt + 8.0));
		d_guard = max(abs(p.x - bend) - mix(6.5, 3.0, y / GUARD), y - GUARD);
		d_ball = length(p - ball) - 4.6;
		d_pommel = length(p - vec2(13.0, 0.0)) - 10.0;
	}

	// Un filo oscuro alrededor de todo, para que se vea sobre cualquier fondo.
	float all = min(min(d_blade, d_grip), min(min(d_guard, d_ball), d_pommel));
	vec4 c = vec4(0.02, 0.016, 0.014, 0.85 * smoothstep(2.6, 1.0, all));

	// Cuero trenzado.
	float wrap = abs(fract((p.x + p.y * 0.8) / 7.0) - 0.5) * 2.0;
	vec3 leather = vec3(0.23, 0.12, 0.07) * (0.45 + 0.8 * smoothstep(0.0, 0.45, wrap)) * (1.15 - 0.10 * (p.y + 4.0));
	lay(c, leather, d_grip, soft);

	// Acero con los dos filos afilados, y dentro el canal que se llena.
	float side = p.y < 0.0 ? 1.0 : 0.0;
	float rim = blade * 0.27;
	vec3 iron = steel * mix(0.55, 1.12, side) * (0.86 + 0.28 * noise(vec2(p.x * 0.06, p.y * 1.4)));
	iron += 0.25 * smoothstep(1.2, 0.0, abs(d_blade + 0.9)) * side;
	lay(c, iron, d_blade, soft);
	float d_canal = d_blade + rim;
	float high = p.y / blade;
	lay(c, vec3(0.035, 0.03, 0.03) * (1.0 + high), d_canal, soft);
	float level = mix(start + 8.0, end - rim * 2.0, part);
	vec3 juice = fill * (1.0 - 0.42 * high) * (0.88 + 0.24 * noise(vec2(p.x * 0.035 - TIME * 0.35, p.y * 0.12)));
	juice += vec3(0.30) * smoothstep(0.16, 0.0, abs(high + 0.42)) * 0.45;
	juice += fill * 0.9 * smoothstep(7.0, 0.0, level - p.x) * step(part, 0.995);
	if (part > 0.0) lay(c, juice, max(d_canal + 0.6, p.x - level), soft);
	// La sombra de la guarda sobre la hoja.
	if (hilt > 0.0 && p.x > hilt - 4.0) c.rgb *= mix(0.45, 1.0, smoothstep(bend + 4.0, bend + 14.0, p.x));

	if (hilt > 0.0) {
		lay(c, bronze(p, vec2((p.x - bend) / 7.0, sign(p.y) * 0.35 * y / GUARD - 0.25)), d_guard, soft);
		lay(c, bronze(p, (p - ball) / 4.6), d_ball, soft);
		vec2 q = p - vec2(13.0, 0.0);
		lay(c, bronze(p, q / 10.0), d_pommel, soft);
		// Una gema en el pomo, del color de lo que lleva la hoja.
		lay(c, vec3(0.03), length(q) - 5.6, soft);
		lay(c, fill * (0.7 - 0.09 * q.y) + 0.5 * smoothstep(2.2, 0.4, length(q + vec2(1.4, 1.8))), length(q) - 4.6, soft);
	}
	COLOR = c;
}
