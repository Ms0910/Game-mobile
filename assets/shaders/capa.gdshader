// Capa (HeroCape). La malla es una rejilla lisa: su forma sale de `points`, los puntos que mueve la simulación, unidos con
// curvas (Catmull-Rom). Hecha de hojas o de plumas solapadas, como un tejado; la última fila deja el borde recortado.
shader_type spatial;
render_mode cull_disabled;

const int COLS = 8;
const int ROWS = 10;
uniform vec3 points[80];
uniform float fold = 0.012;
uniform vec3 base : source_color = vec3(0.16, 0.3, 0.1);
uniform vec3 second : source_color = vec3(0.45, 0.4, 0.12);
uniform vec3 inside : source_color = vec3(0.1, 0.08, 0.05);
// Cuántas hojas a lo ancho y a lo largo, y lo largas que son.
uniform vec2 count = vec2(9.0, 12.0);
uniform float slim = 1.0;
uniform float sheen = 0.0;
uniform float rough = 0.85;

varying vec3 v_along;
varying vec3 v_down;

vec3 point(int c, int r) {
	// Más allá del borde se sigue en línea recta.
	int cc = clamp(c, 0, COLS - 1);
	int rr = clamp(r, 0, ROWS - 1);
	vec3 p = points[rr * COLS + cc];
	if (c < 0) p += p - points[rr * COLS + 1];
	if (c >= COLS) p += p - points[rr * COLS + COLS - 2];
	if (r < 0) p += p - points[COLS + cc];
	if (r >= ROWS) p += p - points[(ROWS - 2) * COLS + cc];
	return p;
}

vec4 curve(float t) {
	return 0.5 * vec4(t * (t * (2.0 - t) - 1.0), t * t * (3.0 * t - 5.0) + 2.0, t * (t * (4.0 - 3.0 * t) + 1.0), t * t * (t - 1.0));
}

vec3 cloth(vec2 uv) {
	vec2 g = clamp(uv, 0.0, 1.0) * vec2(float(COLS - 1), float(ROWS - 1));
	ivec2 i = ivec2(min(floor(g), vec2(float(COLS - 2), float(ROWS - 2))));
	vec4 a = curve(g.x - float(i.x));
	vec4 b = curve(g.y - float(i.y));
	vec3 at = vec3(0.0);
	for (int r = 0; r < 4; r++) {
		vec3 row = vec3(0.0);
		for (int c = 0; c < 4; c++) row += a[c] * point(i.x + c - 1, i.y + r - 1);
		at += b[r] * row;
	}
	return at;
}

void vertex() {
	vec2 e = vec2(0.02, 0.02);
	vec3 at = cloth(UV);
	vec3 along = cloth(UV + vec2(e.x, 0.0)) - cloth(UV - vec2(e.x, 0.0));
	vec3 down = cloth(UV + vec2(0.0, e.y)) - cloth(UV - vec2(0.0, e.y));
	vec3 n = normalize(cross(down, along));
	// Pliegues a lo largo, que se abren hacia abajo.
	float open = smoothstep(0.0, 0.5, UV.y);
	float wave = UV.x * 24.0 + sin(UV.y * 5.0) * 0.7;
	at += n * sin(wave) * fold * open;
	n = normalize(n - normalize(along) * cos(wave) * fold * open * 24.0 * 0.04 / max(length(along), 0.01));
	VERTEX = at;
	NORMAL = n;
	v_along = (MODELVIEW_MATRIX * vec4(normalize(along), 0.0)).xyz;
	v_down = (MODELVIEW_MATRIX * vec4(normalize(down), 0.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	// La hoja de arriba tapa a la de abajo: se busca la primera, de más a menos solapada, que cae en este punto.
	vec2 g = vec2(UV.x * count.x, UV.y * count.y);
	float row = floor(g.y);
	bool found = false;
	vec3 color = vec3(0.0);
	float shade = 1.0;
	vec2 slope = vec2(0.0);
	for (int k = 2; k >= 0; k--) {
		float r = row - float(k);
		if (r < -1.0 || r > count.y - 3.0 || found) continue;
		float shift = mod(abs(r), 2.0) * 0.5;
		float c = floor(g.x + shift);
		float id = hash(vec2(c, r));
		float x = fract(g.x + shift) - 0.5 + (id - 0.5) * 0.16;
		float y = (g.y - r) / (2.3 + 0.5 * id);
		float w = 0.56 * slim * pow(max(1.0 - y, 0.0), 0.55) * smoothstep(-0.35, 0.25, y);
		if (y < 0.0 || y > 1.0 || abs(x) > w) continue;
		found = true;
		float vein = smoothstep(0.035, 0.0, abs(x));
		float ribs = sin((y * 9.0 - abs(x) * 7.0) * 3.0);
		color = mix(base, second, id * id) * (0.75 + 0.5 * hash(vec2(r, c) + 3.0)) * (1.0 + 0.10 * ribs + 0.35 * vein);
		shade = mix(0.6, 1.0, smoothstep(0.1, 0.6, y)) * mix(0.75, 1.0, smoothstep(0.0, 0.10, w - abs(x)));
		slope = vec2(x * 1.3, ribs * 0.06);
	}
	if (!found) discard;
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	n = normalize(n + v_along * slope.x + v_down * slope.y);
	NORMAL = n;
	float edge = pow(1.0 - clamp(dot(n, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = FRONT_FACING ? color * shade + second * edge * sheen : inside * (0.7 + 0.3 * shade);
	ROUGHNESS = rough;
	SPECULAR = 0.15 + 0.3 * sheen;
	AO = mix(0.7, 1.0, shade);
	BACKLIGHT = FRONT_FACING ? vec3(0.0) : inside * 0.3;
}
