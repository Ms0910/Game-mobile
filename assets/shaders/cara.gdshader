// Ojos, cejas, boca y rubor del protagonista, dibujados sobre la lámina de la cara
// (assets/models/cara/cara.glb, generada por art/cara/crear_cara.py).
//
// No usa texturas: cada rasgo es una forma con bordes suavizados, así que se ve nítido a
// cualquier tamaño y personalizarlo es cambiar parámetros (HeroModel.set_face).
//
// Las UV de la lámina son una proyección de frente: UV_SIZE metros por unidad de UV y
// (0,5; 0,5) en el centro de la cara. Aquí todo se mide en metros desde ese centro (x hacia
// la derecha mirando de frente, y hacia arriba), en la escala del OBJ en T-pose.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

const float UV_SIZE = 0.40;
const vec3 LINE = vec3(0.17, 0.09, 0.07);
const vec3 MOUTH_IN = vec3(0.42, 0.10, 0.11);
const vec3 TONGUE = vec3(0.90, 0.42, 0.44);

// 0 redondos, 1 almendrados, 2 grandes, 3 felices (cerrados en arco).
uniform int eye_style = 0;
uniform vec3 eye_color : source_color = vec3(0.36, 0.22, 0.12);
uniform float eye_size = 1.0;
// Distancia del centro de cada ojo al centro de la cara, y altura de los ojos.
uniform float eye_spacing = 0.075;
uniform float eye_height = 0.035;
// 0 abiertos, 1 cerrados (parpadeo).
uniform float blink : hint_range(0.0, 1.0) = 0.0;
// 0 suaves, 1 gruesas, 2 sin cejas.
uniform int brow_style = 0;
uniform vec3 brow_color : source_color = vec3(0.25, 0.15, 0.09);
// 0 sonrisa, 1 abierta, 2 neutra, 3 sorpresa, 4 gato.
uniform int mouth_style = 0;
uniform float mouth_height = -0.072;
uniform float mouth_size = 1.0;
uniform float blush : hint_range(0.0, 1.0) = 0.5;
uniform vec3 blush_color : source_color = vec3(1.0, 0.48, 0.46);

// --- Formas (distancia con signo: negativa dentro) --------------------------------------

float sd_ellipse(vec2 p, vec2 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k1 > 0.0 ? k0 * (k0 - 1.0) / k1 : -min(r.x, r.y);
}

// Distancia a un trozo de circunferencia de centro c y radio r, entre los ángulos a0 y a1.
float sd_arc(vec2 p, vec2 c, float r, float a0, float a1) {
	vec2 d = p - c;
	float a = clamp(atan(d.y, d.x), a0, a1);
	return length(d - vec2(cos(a), sin(a)) * r);
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

// Cuánto cubre la forma este píxel (borde suavizado de un píxel de ancho).
float cover(float d, float aa) {
	return clamp(0.5 - d / aa, 0.0, 1.0);
}

// Pinta el color c con opacidad a encima de dst.
vec4 over(vec4 dst, vec3 c, float a) {
	float oa = a + dst.a * (1.0 - a);
	vec3 oc = (c * a + dst.rgb * dst.a * (1.0 - a)) / max(oa, 1e-5);
	return vec4(oc, oa);
}

vec2 rotate(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

// --- Rasgos -----------------------------------------------------------------------------

// side: -1 ojo de la izquierda (mirando de frente), +1 el de la derecha.
vec4 eye(vec4 dst, vec2 q, float side, float aa, inout float glow) {
	q /= eye_size;
	aa /= eye_size;
	float open = 1.0 - blink;
	if (eye_style == 3 || open < 0.2) {
		float d;
		if (eye_style == 3) {
			d = sd_arc(q, vec2(0.0, -0.008), 0.017, 0.45, PI - 0.45) - 0.0030;
		} else {
			d = sd_arc(q, vec2(0.0, 0.016), 0.020, -PI + 0.6, -0.6) - 0.0024;
		}
		return over(dst, LINE, cover(d, aa));
	}
	vec2 r = vec2(0.021, 0.029);
	vec2 e = q;
	if (eye_style == 1) {
		r = vec2(0.024, 0.020);
		e = rotate(e, side * 0.14);
	} else if (eye_style == 2) {
		r = vec2(0.025, 0.035);
	}
	// Al parpadear el ojo se aplasta hacia la línea de abajo.
	e.y = (e.y + r.y) / open - r.y;
	float d = sd_ellipse(e, r);
	float m = cover(d, aa);
	// Iris: oscuro arriba, el color del ojo abajo, borde oscuro.
	float t = clamp((e.y + r.y) / (2.0 * r.y), 0.0, 1.0);
	vec3 dark = eye_color * 0.22;
	vec3 iris = mix(eye_color * 1.2, dark, smoothstep(0.1, 0.8, t));
	iris = mix(LINE * 0.7, iris, cover(d + 0.0026, aa));
	float dp = sd_ellipse(e - vec2(0.0, r.y * 0.08), r * vec2(0.45, 0.48));
	iris = mix(iris, dark * 0.35, cover(dp, aa) * 0.85);
	dst = over(dst, iris, m);
	// Brillos: los dos ojos los llevan en el mismo lado (la luz viene del mismo sitio).
	float k = r.y / 0.029;
	float h1 = length(e - vec2(-0.0072, 0.0105) * k) - 0.0068 * k;
	float h2 = length(e - vec2(0.0075, -0.0105) * k) - 0.0032 * k;
	float hl = max(cover(h1, aa), cover(h2, aa) * 0.9) * m;
	dst = over(dst, vec3(1.0), hl);
	glow = max(glow, hl);
	if (eye_style == 1) {
		// Párpado de arriba marcado.
		float dl = sd_arc(e, vec2(0.0, -0.016), 0.036, 0.75, PI - 0.75) - 0.0026;
		dst = over(dst, LINE, cover(dl, aa));
	}
	return dst;
}

vec4 brow(vec4 dst, vec2 q, float side, float aa) {
	if (brow_style == 2) {
		return dst;
	}
	q.x *= side;  // simétricas
	float a = atan(q.y + 0.032, q.x);
	float d = sd_arc(q, vec2(0.0, -0.032), 0.032, 1.08, 2.06);
	// Más gruesas por dentro que por fuera.
	float inner = clamp((a - 1.08) / 0.98, 0.0, 1.0);
	float th = (brow_style == 1 ? 0.0050 : 0.0030) * mix(0.55, 1.0, inner);
	return over(dst, brow_color, cover(d - th, aa));
}

vec4 mouth(vec4 dst, vec2 q, float aa) {
	q /= mouth_size;
	aa /= mouth_size;
	if (mouth_style == 0) {
		float d = sd_arc(q, vec2(0.0, 0.012), 0.016, -PI + 0.78, -0.78) - 0.0026;
		dst = over(dst, LINE, cover(d, aa));
	} else if (mouth_style == 1) {
		float d = max(length(q - vec2(0.0, 0.004)) - 0.015, q.y - 0.004);
		dst = over(dst, MOUTH_IN, cover(d, aa));
		float dt = max(length(q - vec2(0.0, -0.013)) - 0.008, d);
		dst = over(dst, TONGUE, cover(dt, aa));
		dst = over(dst, LINE, cover(abs(d) - 0.0011, aa));
	} else if (mouth_style == 2) {
		float d = sd_segment(q, vec2(-0.008, 0.0), vec2(0.008, 0.0)) - 0.0022;
		dst = over(dst, LINE, cover(d, aa));
	} else if (mouth_style == 3) {
		float d = sd_ellipse(q, vec2(0.0062, 0.0082));
		dst = over(dst, MOUTH_IN, cover(d, aa));
		dst = over(dst, LINE, cover(abs(d) - 0.0011, aa));
	} else {
		float d = min(sd_arc(q, vec2(-0.0062, 0.004), 0.0062, -PI, 0.0),
				sd_arc(q, vec2(0.0062, 0.004), 0.0062, -PI, 0.0)) - 0.0021;
		dst = over(dst, LINE, cover(d, aa));
	}
	return dst;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * UV_SIZE;
	float aa = max(length(fwidth(p)), 1e-6);
	vec4 col = vec4(0.0);
	float glow = 0.0;

	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? -1.0 : 1.0;
		vec2 c = vec2(side * eye_spacing, eye_height);
		float db = sd_ellipse(p - vec2(side * (eye_spacing + 0.022), eye_height - 0.042), vec2(0.022, 0.011));
		col = over(col, blush_color, (1.0 - smoothstep(-0.008, 0.004, db)) * 0.35 * blush);
		col = brow(col, p - (c + vec2(0.0, 0.046 * eye_size)), side, aa);
		col = eye(col, p - c, side, aa, glow);
	}
	col = mouth(col, p - vec2(0.0, mouth_height), aa);

	ALBEDO = col.rgb;
	ALPHA = col.a;
	ROUGHNESS = 0.5;
	EMISSION = vec3(glow * 0.45);
}
