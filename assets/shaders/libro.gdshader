shader_type canvas_item;
// El libro de hechizos abierto (SpellBook): tapas de cuero con cantos de bronce, y dos páginas de pergamino que caen hacia el lomo.

// Lo que mide (píxeles de la interfaz).
uniform vec2 size = vec2(1200.0, 640.0);
// Lo que asoman las tapas por fuera de las páginas.
uniform float cover = 16.0;
uniform vec3 paper : source_color = vec3(0.86, 0.77, 0.58);
uniform vec3 leather : source_color = vec3(0.20, 0.075, 0.055);
uniform vec3 metal : source_color = vec3(0.66, 0.48, 0.24);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 7.0) * 0.28 + noise(p * 4.3 + 3.0) * 0.15 + noise(p * 9.1) * 0.07;
}

float round_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 at = UV * size;
	vec2 mid = at - size * 0.5;
	// De 0 en el lomo a 1 en el canto de fuera.
	float across = abs(mid.x) / (size.x * 0.5);
	float out_edge = round_box(mid, size * 0.5 - 1.0, 12.0);
	if (out_edge > 0.0) discard;

	// Cuero: grano fino, un filo claro por fuera y una costura.
	float grain = cloud(at * 0.09) * 0.6 + noise(at * 0.55) * 0.4;
	vec3 color = leather * (0.55 + 0.9 * grain);
	color *= mix(1.7, 1.0, smoothstep(0.0, 4.0, -out_edge));
	// Cantoneras de bronce.
	vec2 corner = min(at, size - at);
	float tip = corner.x + corner.y;
	if (tip < 62.0) {
		float worn = 0.65 + 0.6 * cloud(at * 0.15);
		color = metal * worn * mix(1.35, 0.6, clamp(at.y / size.y, 0.0, 1.0)) * mix(0.35, 1.0, smoothstep(62.0, 58.0, tip));
		color *= mix(1.5, 1.0, smoothstep(0.0, 3.0, -out_edge));
	}

	// Las páginas: el borde de arriba y de abajo se curva hacia el lomo.
	float sag = 9.0 * (1.0 - smoothstep(0.0, 0.16, across)) - 3.0 * sin(clamp((across - 0.05) / 0.95, 0.0, 1.0) * PI);
	vec2 page = vec2(mid.x, mid.y - sag);
	float edge = round_box(page, size * 0.5 - cover, 5.0);
	// Las hojas de debajo asoman por los lados.
	if (edge > 0.0 && edge < 6.0) {
		color = paper * (0.42 + 0.22 * step(0.5, fract(edge * 0.5))) * mix(1.0, 0.7, edge / 6.0);
	} else if (edge <= 0.0) {
		float fibre = cloud(vec2(at.x * 0.012, at.y * 0.016)) * 0.7 + cloud(at * 0.09 + 5.0) * 0.3;
		color = paper * (0.84 + 0.26 * fibre);
		color += (noise(at * 0.9) - 0.5) * 0.025;
		// Manchas de humedad, y los bordes tostados.
		float stain = smoothstep(0.60, 0.72, cloud(at * 0.0065 + 21.0));
		color *= mix(vec3(1.0), vec3(0.90, 0.84, 0.74), stain * 0.7);
		float burnt = smoothstep(46.0, 0.0, -edge + (cloud(at * 0.03) - 0.5) * 34.0);
		color *= mix(vec3(1.0), vec3(0.70, 0.53, 0.36), burnt * 0.75);
		// La curva hacia el lomo: sombra, y una luz donde la hoja sube.
		color *= mix(0.34, 1.0, smoothstep(0.0, 0.085, across));
		color *= 1.0 + 0.07 * exp(-pow((across - 0.17) * 11.0, 2.0));
		color *= mix(1.0, 0.90, smoothstep(0.75, 1.0, across));
	} else {
		// La sombra de las hojas sobre las tapas.
		color *= mix(0.4, 1.0, smoothstep(6.0, 13.0, edge));
	}
	COLOR = vec4(color, 1.0);
}
