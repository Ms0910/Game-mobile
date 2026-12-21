// Pelo y barba del protagonista (HeroModel): mechones finos y brillo de pelo.
//
// Los mechones de los .glb llevan el UV así: x da la vuelta al mechón e y va de la raíz (0)
// a la punta (1). Godot saca de ahí la tangente al importar, así que BINORMAL apunta a lo
// largo del mechón. Con eso:
// - Pelos finos: bandas a lo largo del mechón, de grosor variable. De lejos, cuando son más
//   finas que un píxel, se funden en el color medio y no parpadean.
// - Brillo de pelo (Kajiya-Kay): el brillo no es un punto sino una banda que cruza los
//   mechones. Hay dos: uno estrecho y claro, y otro más ancho del color del pelo, corrido
//   hacia la punta, como en el pelo de verdad. Los pelos finos lo rompen en hebras.
// - Raíz más oscura que la punta: el gris del color de vértice (los peinados de Godot) o,
//   si no hay, el propio UV (los de Blender).
// - Un poco de luz que atraviesa por los bordes, para que el pelo oscuro no sea una mancha.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec3 hair_color : source_color = vec3(0.44, 0.17, 0.09);
// Pelos finos: cuántos en cada vuelta al mechón y cuánto se nota cada uno.
uniform float strands_per_lock = 22.0;
uniform float strand_contrast = 0.38;
// Brillo: fuerza del claro, del teñido y cuánto se separan los dos.
uniform float shine = 0.30;
uniform float shine_tint = 0.9;
uniform float shine_shift = 0.14;
// Luz por los bordes.
uniform float rim = 0.22;
// Rizos por metro (a la escala del mundo) donde no hay mechones.
uniform float curl_density = 140.0;

varying vec3 v_pos;
varying vec3 v_dir;
varying float v_strand;
varying float v_curl;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + vec3(0.71, 0.113, 0.419));
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x),
			mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x),
			mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float hash1(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

float noise1(float x) {
	float i = floor(x);
	float f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash1(i), hash1(i + 1.0), f);
}

void vertex() {
	// En el espacio del modelo pero a la escala del mundo: los pelos miden lo mismo en el
	// pelo (colgado de la cabeza) y en la barba (con la malla del cuerpo).
	v_pos = VERTEX * length(MODEL_MATRIX[0].xyz);
}

void fragment() {
	// Casquetes y masas de pelo sin mechones (el afro, la cortina…) llevan UV.y = -1: ahí
	// no hay hebras sino rizos, y el brillo no hace banda.
	v_curl = step(UV.y, -0.5);
	float s = clamp(UV.y, 0.0, 1.0);
	float shade = mix(min(COLOR.r, mix(0.60, 1.0, pow(s, 0.7))), COLOR.r, v_curl);

	// Pelos: bandas a lo largo del mechón (x da la vuelta al mechón, así que se juntan hacia
	// la punta, como los pelos de verdad). Cada mechón, con su propio dibujo.
	float x = UV.x * strands_per_lock + noise3(v_pos * 5.0) * 9.0;
	float st = noise1(x) * 0.6 + noise1(x * 2.7 + 13.0) * 0.4;
	// A lo largo, algún pelo se acaba antes (claros y oscuros alargados).
	st = mix(st, noise3(vec3(x * 0.5, s * 6.0, 0.0)), 0.25);
	float detail = 1.0 - smoothstep(0.45, 1.3, fwidth(x));
	float k = 1.0 + strand_contrast * (st - 0.5) * 2.0 * detail;
	if (v_curl > 0.5) {
		// Rizos: bultitos pequeños y, entre ellos, pelos sueltos.
		vec3 p = v_pos * curl_density;
		float c = noise3(p) * 0.65 + noise3(p * 2.3 + 5.0) * 0.35;
		float cd = 1.0 - smoothstep(0.4, 1.2, fwidth(p.x) + fwidth(p.y));
		k = 1.0 + 0.45 * (c - 0.5) * 2.0 * cd;
		st = c;
		detail = cd;
	}
	v_strand = mix(0.5, st, detail);
	v_dir = normalize(BINORMAL + vec3(1e-6));

	ALBEDO = hair_color * shade * k;
	// Luz que atraviesa por los bordes.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = hair_color * rim * fres * shade * 0.5;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// El pelo deja pasar algo de luz: la sombra no corta en seco.
	float wrap = clamp((ndl + 0.35) / 1.35, 0.0, 1.0);
	DIFFUSE_LIGHT += LIGHT_COLOR * ATTENUATION * wrap / PI;

	vec3 h = normalize(LIGHT + VIEW);
	vec3 t1 = normalize(v_dir + NORMAL * shine_shift);
	vec3 t2 = normalize(v_dir - NORMAL * shine_shift * 1.6);
	float d1 = dot(t1, h);
	float d2 = dot(t2, h);
	float s1 = pow(sqrt(max(0.0, 1.0 - d1 * d1)), 90.0);
	float s2 = pow(sqrt(max(0.0, 1.0 - d2 * d2)), 20.0);
	float vis = smoothstep(-0.1, 0.35, ndl) * ATTENUATION;
	float breakup = mix(0.45, 1.5, v_strand);
	// En los rizos, un brillo suave y redondo en vez de la banda.
	float iso = pow(max(dot(NORMAL, h), 0.0), 18.0) * 0.35;
	s1 = mix(s1, iso * 0.4, v_curl);
	s2 = mix(s2, iso, v_curl);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * vis * shine
			* (vec3(s1 * breakup) + ALBEDO * s2 * shine_tint * breakup);
}
