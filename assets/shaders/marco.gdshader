// Marco de la ficha del personaje (ForgedPanel): piedra oscura por dentro, un canto de bronce en relieve y una placa con su
// remache en cada esquina.
shader_type canvas_item;

// Lo que mide el panel y lo ancho que es el canto (píxeles de la interfaz).
uniform vec2 size = vec2(400.0, 300.0);
uniform float edge = 9.0;
// Lado de las placas de las esquinas (0: sin placas).
uniform float plate = 20.0;
uniform vec3 metal : source_color = vec3(0.55, 0.43, 0.26);
uniform vec3 stone : source_color = vec3(0.105, 0.092, 0.082);
uniform float alpha = 0.97;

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

// Metal gastado con la luz de arriba a la izquierda. `slope`: hacia dónde mira la superficie.
vec3 forged(vec2 at, vec2 slope) {
	float light = dot(slope, vec2(-0.5, -0.86));
	float worn = 0.72 + 0.5 * cloud(at * 0.16) + 0.12 * (noise(vec2(at.x * 0.9, at.y * 0.9)) - 0.5);
	vec3 c = metal * worn * (0.62 + 0.55 * light);
	return c + vec3(1.0, 0.86, 0.6) * pow(max(light, 0.0), 5.0) * 0.28;
}

void fragment() {
	vec2 at = UV * size;
	vec2 away = min(at, size - at);
	float d = min(away.x, away.y);
	// Hacia fuera, por el lado más cercano.
	vec2 out_way = away.x < away.y ? vec2(at.x < size.x * 0.5 ? -1.0 : 1.0, 0.0) : vec2(0.0, at.y < size.y * 0.5 ? -1.0 : 1.0);

	// La piedra: vetas, y más oscura hacia los lados.
	float grain = cloud(at * 0.022) * 0.7 + cloud(at * 0.11 + 11.0) * 0.3;
	vec3 color = stone * (0.55 + 0.95 * grain);
	vec2 mid = UV - 0.5;
	color *= 1.12 - 0.75 * dot(mid, mid);
	// La sombra del canto sobre la piedra.
	color *= mix(0.35, 1.0, smoothstep(edge, edge + 16.0, d));

	if (d < edge) {
		// Media caña con un surco cerca de dentro.
		float t = d / edge;
		float tilt = cos(t * PI);
		if (t > 0.68) tilt = -cos((t - 0.68) / 0.32 * PI);
		color = forged(at, out_way * tilt);
		color *= mix(0.25, 1.0, smoothstep(0.0, 0.14, t)) * mix(0.3, 1.0, smoothstep(0.0, 0.10, abs(t - 0.68)));
		color *= mix(0.3, 1.0, smoothstep(1.0, 0.88, t));
	}
	if (plate > 0.0) {
		// Placa en rombo, con el remache en el centro.
		vec2 c = away - vec2(plate * 0.5);
		float r = abs(c.x) + abs(c.y);
		float far = plate * 0.72;
		if (r < far + 2.0) {
			vec2 flip = sign(size * 0.5 - at);
			vec2 slope = normalize(sign(c) * flip + 0.0001);
			color = r > far ? vec3(0.02, 0.016, 0.012) : forged(at, slope * smoothstep(far * 0.45, far * 0.9, r) + vec2(-0.12, -0.2));
			float stud = length(c) / (plate * 0.24);
			if (stud < 1.0) color = forged(at + 40.0, c * flip / (plate * 0.24)) * 1.35;
			else if (stud < 1.25) color *= 0.35;
		}
	}
	COLOR = vec4(color, alpha);
}
