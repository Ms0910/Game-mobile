shader_type spatial;
// La esfera de la Égida lunar: se ve por el borde, con un panal de luz que se enciende donde le dan.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.66, 0.78, 1.0);
// De 0 a 1: lo que ha subido, de los pies a la cabeza; y lo que se ve.
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
// Lo que le queda por parar: cuanto menos, más se agrieta.
uniform float left : hint_range(0.0, 1.0) = 1.0;
// Hacia dónde le han dado (desde el centro), y hace cuánto (s).
uniform vec3 hit_way = vec3(0.0, 0.0, 1.0);
uniform float hit_time = 9.0;

varying vec3 way;

float cells(vec2 p) {
	vec2 s = vec2(1.0, 1.7320508);
	vec2 a = mod(p, s) - s * 0.5;
	vec2 b = mod(p - s * 0.5, s) - s * 0.5;
	vec2 g = abs(dot(a, a) < dot(b, b) ? a : b);
	return 0.5 - max(g.x, dot(g, s * 0.5));
}

void vertex() {
	way = normalize(VERTEX);
}

void fragment() {
	vec3 w = normalize(way);
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.6);
	// Panal por la cara que más mira hacia ahí, para que no se estire en los polos.
	vec3 a = abs(w);
	vec2 flat_at = a.y > max(a.x, a.z) ? w.xz / a.y : (a.x > a.z ? w.zy / a.x : w.xy / a.z);
	float edge = cells(flat_at * 3.6);
	float comb = 1.0 - smoothstep(0.02, 0.07, edge);
	float gap = distance(w, normalize(hit_way));
	float wave = exp(-pow((gap - hit_time * 2.6) * 5.0, 2.0)) * exp(-hit_time * 3.2);
	float flash = exp(-gap * 3.5) * exp(-hit_time * 5.0);
	float sheen = 0.5 + 0.5 * sin(w.y * 7.0 - TIME * 2.2);
	float crack = comb * (1.0 - left) * 0.55 * (0.6 + 0.4 * sin(TIME * 17.0 + flat_at.x * 9.0));
	float light = rim * 0.85 + comb * (0.05 + 0.10 * sheen + rim * 0.35 + wave * 1.6 + flash) + wave * 0.5 + flash * 0.55 + crack + 0.035;
	float up = w.y * 0.5 + 0.5;
	light *= smoothstep(0.0, 0.05, open * 1.06 - up);
	light += exp(-pow((up - open * 1.06) * 26.0, 2.0)) * step(open, 0.99);
	light = clamp(light, 0.0, 1.0) * fade;
	ALBEDO = mix(tint * tint * 1.1, vec3(1.0), light * light * 0.7) * light;
	ALPHA = light * 0.6;
}
