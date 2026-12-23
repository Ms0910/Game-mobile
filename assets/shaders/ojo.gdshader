// Ojo del protagonista adulto: esclerótica algo apagada, iris con fibras y borde oscuro, pupila y
// un reflejo fijo que lo mantiene vivo en la penumbra. Se dibuja según la dirección desde el
// centro del ojo (eye_center, el izquierdo; el otro es su reflejo), con la posición en reposo.
shader_type spatial;
render_mode cull_back;

uniform vec3 eye_center = vec3(0.03, 1.6, 0.13);
uniform vec3 iris_color : source_color = vec3(0.22, 0.27, 0.27);
uniform vec3 white_color : source_color = vec3(0.60, 0.55, 0.51);
uniform float iris_size = 0.41;
uniform float pupil_size = 0.15;
// Brillo propio del iris (la marca del micelio extendida).
uniform float glow = 0.0;
// Hacia dónde mira, en radianes: de lado (+ a la izquierda del personaje) y hacia arriba.
uniform vec2 gaze = vec2(0.0);

varying vec3 v_dir;

void vertex() {
	vec3 c = vec3(sign(CUSTOM0.x) * eye_center.x, eye_center.yz);
	v_dir = CUSTOM0.xyz - c;
}

void fragment() {
	vec3 d = normalize(v_dir);
	// e: la misma dirección, vista desde el iris girado.
	vec2 s = sin(gaze);
	vec2 c = cos(gaze);
	vec3 e = vec3(c.x * d.x - s.x * d.z, d.y, s.x * d.x + c.x * d.z);
	e = vec3(e.x, c.y * e.y - s.y * e.z, s.y * e.y + c.y * e.z);
	float r = e.z > 0.0 ? length(e.xy) : 1.0;
	float a = atan(e.y, e.x);
	float fibres = 0.5 + 0.5 * sin(a * 34.0 + sin(a * 11.0) * 3.0);
	vec3 iris = iris_color * mix(0.55, 1.25, fibres * 0.5 + smoothstep(iris_size, pupil_size, r) * 0.5);
	iris *= mix(1.0, 0.22, smoothstep(iris_size * 0.78, iris_size, r));
	// Más clara abajo, como si le entrara la luz.
	iris *= mix(0.75, 1.35, smoothstep(0.25, -0.35, e.y));
	float edge = fwidth(r) + 0.012;
	vec3 white = white_color * mix(vec3(1.0), vec3(0.80, 0.60, 0.56), smoothstep(0.45, 0.95, r));
	vec3 base = mix(iris, white, smoothstep(iris_size - edge, iris_size + edge, r));
	base = mix(vec3(0.012), base, smoothstep(pupil_size - edge, pupil_size + edge, r));
	// Sombra del párpado de arriba.
	base *= mix(1.0, 0.42, smoothstep(0.02, 0.42, d.y));
	ALBEDO = base;
	// El reflejo es de la luz: sigue al ojo solo a medias.
	float spark = 1.0 - smoothstep(0.05, 0.085, distance(mix(d.xy, e.xy, 0.5), vec2(-0.13, 0.17)));
	EMISSION = vec3(0.55) * spark + iris_color * glow * smoothstep(iris_size, iris_size * 0.7, r) * smoothstep(pupil_size, pupil_size * 1.3, r);
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
