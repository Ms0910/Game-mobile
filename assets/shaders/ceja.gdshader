// Pelos de las cejas 3D (scripts/world/brows.gd).
//
// UV: x de 0 (inicio, junto a la nariz) a 1 (cola); y de 0 a 1 de un borde al otro.
// UV2: lo mismo en metros (a lo largo, a lo ancho), para que los pelos midan igual en
// todos los estilos. Cerca del inicio los pelos apuntan hacia arriba y luego se tumban
// hacia la cola, como en una ceja de verdad; en el contorno solo quedan pelos sueltos.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec3 brow_color : source_color = vec3(0.30, 0.13, 0.07);
// Separación entre pelos y largo de cada pelo, en metros.
uniform float strand_gap = 0.0008;
uniform float strand_length = 0.0055;

float hash(float n) {
	return fract(sin(n * 91.7 + 17.3) * 43758.5453);
}

void fragment() {
	float t = UV.x;
	float s = UV.y * 2.0 - 1.0;
	vec2 q = UV2;
	// Ángulo de los pelos respecto a la ceja: casi de pie al inicio, tumbados después; los
	// de arriba un poco más tumbados que los de abajo.
	float ang = mix(1.25, 0.20, smoothstep(0.03, 0.40, t)) - s * 0.12;
	vec2 dir = vec2(cos(ang), sin(ang));
	vec2 nrm = vec2(-dir.y, dir.x);
	float across = dot(q, nrm) / strand_gap;
	float row = floor(across);
	float fy = fract(across) - 0.5;
	float rnd = hash(row);
	float along = dot(q, dir) / (strand_length * (0.7 + 0.6 * rnd)) + rnd * 7.0;
	float seg = fract(along);
	float strand = (1.0 - smoothstep(0.10, 0.45, abs(fy)))
			* smoothstep(0.0, 0.15, seg) * (1.0 - smoothstep(0.65, 1.0, seg));
	// De lejos los pelos son más finos que un píxel: se ve el color medio.
	float detail = 1.0 - smoothstep(0.4, 1.0, fwidth(across));
	float hair = mix(0.5, strand, detail);

	// Más oscuras en el centro y en el inicio, más claras en los bordes.
	vec3 col = brow_color * mix(0.62, 1.35, hair) * mix(1.12, 0.92, (1.0 - abs(s)) * (1.0 - t * 0.5));
	// Sombra en el borde de abajo (donde la ceja se junta con la piel) y algo de luz arriba.
	col *= mix(0.70, 1.12, smoothstep(-1.0, 0.6, s));
	ALBEDO = col;
	// Brillo suave del pelo.
	ROUGHNESS = 0.65;
	SPECULAR = 0.35;
	// Contorno con pelos sueltos: fuera del centro solo se dibuja donde hay pelo.
	float rim = smoothstep(0.55, 0.95, abs(s));
	ALPHA = mix(1.0, mix(0.6, strand * 1.6, detail), rim);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
}
