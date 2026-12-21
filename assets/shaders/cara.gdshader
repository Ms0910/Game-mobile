// Ojos, cejas, boca, pecas y rubor del protagonista, dibujados sobre la lámina de la cara
// (assets/models/cara/cara.glb, generada por art/cara/crear_cara.py).
//
// No usa texturas: cada rasgo es una forma con bordes suavizados, así que se ve nítido a
// cualquier tamaño y personalizarlo es cambiar parámetros (HeroModel.set_face).
//
// Las UV de la lámina son una proyección de frente: UV_SIZE metros por unidad de UV y
// (0,5; 0,5) en el centro de la cara. Aquí todo se mide en metros desde ese centro (x hacia
// la derecha mirando de frente, y hacia arriba), en la escala del OBJ en T-pose.
//
// Estilo de referencia: chibi con ojos grandes (blanco a los lados, iris que se aclara hacia
// abajo, línea de pestañas gruesa con la punta hacia fuera y dos brillos), cejas gruesas,
// sonrisa cerrada con hoyuelos, pecas y rubor suave.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

const float UV_SIZE = 0.40;
const vec3 LINE = vec3(0.16, 0.08, 0.06);
const vec3 LASH = vec3(0.10, 0.05, 0.04);
const vec3 SCLERA = vec3(0.98, 0.96, 0.94);
const vec3 MOUTH_IN = vec3(0.42, 0.10, 0.11);
const vec3 TONGUE = vec3(0.90, 0.42, 0.44);
const vec3 LIP = vec3(0.86, 0.48, 0.44);
const vec3 SHADOW = vec3(0.62, 0.36, 0.28);
const vec3 FRECKLE = vec3(0.70, 0.38, 0.24);
// Nariz (punto de la cara donde está, en las mismas medidas).
const vec2 NOSE = vec2(0.0, -0.018);
// Pecas de un lado (el otro es su reflejo): posición y radio.
const vec3 FRECKLES[9] = {
	vec3(0.060, -0.016, 0.0019), vec3(0.072, -0.008, 0.0016), vec3(0.083, -0.019, 0.0021),
	vec3(0.095, -0.010, 0.0015), vec3(0.068, -0.027, 0.0015), vec3(0.090, -0.030, 0.0017),
	vec3(0.106, -0.021, 0.0014), vec3(0.016, -0.004, 0.0013), vec3(0.026, -0.012, 0.0015)
};

// 0 redondos, 1 almendrados, 2 grandes, 3 felices (cerrados en arco).
uniform int eye_style = 0;
uniform vec3 eye_color : source_color = vec3(0.40, 0.22, 0.10);
uniform float eye_size = 1.0;
// Distancia del centro de cada ojo al centro de la cara, y altura de los ojos.
uniform float eye_spacing = 0.076;
uniform float eye_height = 0.030;
// 0 abiertos, 1 cerrados (parpadeo).
uniform float blink : hint_range(0.0, 1.0) = 0.0;
// 0 suaves, 1 gruesas, 2 sin cejas.
uniform int brow_style = 1;
uniform vec3 brow_color : source_color = vec3(0.30, 0.13, 0.07);
// 0 sonrisa, 1 abierta, 2 neutra, 3 sorpresa, 4 gato.
uniform int mouth_style = 0;
uniform float mouth_height = -0.070;
uniform float mouth_size = 1.0;
uniform float blush : hint_range(0.0, 1.0) = 0.5;
uniform vec3 blush_color : source_color = vec3(1.0, 0.50, 0.46);
uniform float freckles : hint_range(0.0, 1.0) = 0.6;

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

// side: -1 ojo de la izquierda (mirando de frente), +1 el de la derecha. El lado de fuera
// del ojo es side * x > 0.
vec4 eye(vec4 dst, vec2 q, float side, float aa, inout float glow) {
	q /= eye_size;
	aa /= eye_size;
	float open = 1.0 - blink;
	if (eye_style == 3 || open < 0.2) {
		// Cerrado: arco de pestañas, más grueso en el centro, con la punta hacia fuera.
		float d;
		if (eye_style == 3) {
			d = sd_arc(q, vec2(0.0, -0.010), 0.019, 0.40, PI - 0.40) - 0.0032;
		} else {
			d = sd_arc(q, vec2(0.0, 0.018), 0.022, -PI + 0.55, -0.55) - 0.0030;
		}
		dst = over(dst, LASH, cover(d, aa));
		float flick = sd_segment(q, vec2(side * 0.018, -0.002), vec2(side * 0.024, 0.003)) - 0.0018;
		return over(dst, LASH, cover(flick, aa));
	}
	vec2 r = vec2(0.026, 0.031);
	vec2 e = q;
	if (eye_style == 1) {
		r = vec2(0.028, 0.022);
		e = rotate(e, side * 0.12);
	} else if (eye_style == 2) {
		r = vec2(0.029, 0.036);
	}
	// Al parpadear el ojo se aplasta hacia la línea de abajo.
	e.y = (e.y + r.y) / open - r.y;
	float d = sd_ellipse(e, r);
	float m = cover(d, aa);
	// Blanco del ojo.
	dst = over(dst, SCLERA, m);
	// Iris grande, pegado al párpado de arriba: oscuro arriba, el color del ojo abajo.
	vec2 ri = r * vec2(0.86, 0.98);
	vec2 ic = vec2(0.0, r.y * 0.02);
	float di = max(sd_ellipse(e - ic, ri), d);
	float t = clamp((e.y - ic.y + ri.y) / (2.0 * ri.y), 0.0, 1.0);
	vec3 dark = eye_color * 0.25;
	vec3 iris = mix(eye_color * 1.35 + vec3(0.06, 0.03, 0.0), dark, smoothstep(0.05, 0.75, t));
	// Anillo oscuro por fuera del iris.
	iris = mix(dark * 0.8, iris, cover(sd_ellipse(e - ic, ri) + 0.0022, aa));
	// Pupila.
	float dp = sd_ellipse(e - ic - vec2(0.0, ri.y * 0.10), ri * vec2(0.46, 0.50));
	iris = mix(iris, dark * 0.3, cover(dp, aa) * 0.9);
	dst = over(dst, iris, cover(di, aa));
	// Sombra del párpado sobre la parte de arriba del ojo.
	float lid_shade = smoothstep(r.y * 0.2, r.y, e.y) * 0.35;
	dst = over(dst, LASH, lid_shade * m);
	// Brillos: los dos ojos los llevan en el mismo lado (la luz viene del mismo sitio).
	float k = r.y / 0.031;
	float h1 = sd_ellipse(e - vec2(0.0068, 0.0085) * k, vec2(0.0060, 0.0068) * k);
	float h2 = length(e - vec2(-0.0065, -0.0095) * k) - 0.0030 * k;
	float h3 = length(e - vec2(0.0115, 0.0005) * k) - 0.0015 * k;
	float hl = max(max(cover(h1, aa), cover(h2, aa) * 0.85), cover(h3, aa) * 0.8) * cover(di, aa);
	dst = over(dst, vec3(1.0), hl);
	glow = max(glow, hl);
	// Línea de pestañas de arriba: gruesa, más por fuera, y acaba en punta hacia fuera.
	float upper = smoothstep(-r.y * 0.15, r.y * 0.35, e.y);
	float outer = clamp(0.5 + side * e.x / (2.0 * r.x), 0.0, 1.0);
	float th = mix(0.0034, 0.0070, outer) * upper;
	float dl = abs(d + th * 0.45) - th * 0.55;
	dst = over(dst, LASH, cover(dl, aa) * upper);
	float flick = sd_segment(e, vec2(side * r.x * 0.96, r.y * 0.02),
			vec2(side * (r.x + 0.0045), r.y * 0.20)) - 0.0019;
	dst = over(dst, LASH, cover(flick, aa));
	if (eye_style == 1) {
		float lid = sd_arc(e, vec2(0.0, -0.016), 0.036, 0.75, PI - 0.75) - 0.0024;
		dst = over(dst, LASH, cover(lid, aa));
	}
	// Línea fina de abajo, solo por fuera.
	float lower = (1.0 - smoothstep(-r.y * 0.55, -r.y * 0.2, e.y)) * smoothstep(0.35, 0.8, outer);
	dst = over(dst, LINE, cover(abs(d) - 0.0007, aa) * lower * 0.6);
	return dst;
}

vec4 brow(vec4 dst, vec2 q, float side, float aa) {
	if (brow_style == 2) {
		return dst;
	}
	q.x *= side;  // simétricas: por dentro es x < 0
	vec2 c = vec2(0.0, -0.055);
	float a = atan(q.y - c.y, q.x - c.x);
	float a0 = PI * 0.5 - 0.36;
	float a1 = PI * 0.5 + 0.40;
	float d = sd_arc(q, c, 0.055, a0, a1);
	// Gruesas por dentro y afiladas por fuera.
	float inner = clamp((a - a0) / (a1 - a0), 0.0, 1.0);
	float th = (brow_style == 1 ? 0.0066 : 0.0036) * mix(0.35, 1.0, smoothstep(0.0, 0.8, inner));
	dst = over(dst, brow_color, cover(d - th, aa));
	return dst;
}

vec4 mouth(vec4 dst, vec2 q, float aa) {
	q /= mouth_size;
	aa /= mouth_size;
	if (mouth_style == 0) {
		// Sonrisa cerrada, más fina en las comisuras, con hoyuelos y un poco de labio.
		float lip = sd_ellipse(q - vec2(0.0, -0.0085), vec2(0.0085, 0.0032));
		dst = over(dst, LIP, (1.0 - smoothstep(-0.002, 0.002, lip)) * 0.35);
		vec2 c = vec2(0.0, 0.018);
		float r = 0.024;
		float a0 = 0.95;
		float a = atan(q.y - c.y, q.x - c.x);
		float d = sd_arc(q, c, r, -PI + a0, -a0);
		float mid = 1.0 - abs(a + PI * 0.5) / (PI * 0.5 - a0);
		dst = over(dst, LINE, cover(d - mix(0.0010, 0.0022, clamp(mid, 0.0, 1.0)), aa));
		// Hoyuelos: un trazo corto que sube desde cada comisura.
		vec2 end = c + vec2(cos(-a0), sin(-a0)) * r;
		for (int i = 0; i < 2; i++) {
			float s = i == 0 ? -1.0 : 1.0;
			vec2 qs = q * vec2(s, 1.0);
			float dd = sd_segment(qs, end - vec2(0.0006, 0.0004), end + vec2(0.0028, 0.0042)) - 0.0011;
			dst = over(dst, LINE, cover(dd, aa) * 0.85);
		}
	} else if (mouth_style == 1) {
		float d = max(length(q - vec2(0.0, 0.004)) - 0.015, q.y - 0.004);
		dst = over(dst, MOUTH_IN, cover(d, aa));
		float dt = max(length(q - vec2(0.0, -0.013)) - 0.008, d);
		dst = over(dst, TONGUE, cover(dt, aa));
		dst = over(dst, LINE, cover(abs(d) - 0.0011, aa));
	} else if (mouth_style == 2) {
		float d = sd_segment(q, vec2(-0.008, 0.0), vec2(0.008, 0.0)) - 0.0019;
		dst = over(dst, LINE, cover(d, aa));
	} else if (mouth_style == 3) {
		float d = sd_ellipse(q, vec2(0.0062, 0.0082));
		dst = over(dst, MOUTH_IN, cover(d, aa));
		dst = over(dst, LINE, cover(abs(d) - 0.0011, aa));
	} else {
		float d = min(sd_arc(q, vec2(-0.0062, 0.004), 0.0062, -PI, 0.0),
				sd_arc(q, vec2(0.0062, 0.004), 0.0062, -PI, 0.0)) - 0.0019;
		dst = over(dst, LINE, cover(d, aa));
	}
	return dst;
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * UV_SIZE;
	float aa = max(length(fwidth(p)), 1e-6);
	vec4 col = vec4(0.0);
	float glow = 0.0;

	// Sombra suave bajo la nariz.
	float ns = sd_ellipse(p - NOSE - vec2(0.0, -0.016), vec2(0.013, 0.0045));
	col = over(col, SHADOW, (1.0 - smoothstep(-0.004, 0.004, ns)) * 0.22);

	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? -1.0 : 1.0;
		vec2 c = vec2(side * eye_spacing, eye_height);
		float db = sd_ellipse(p - vec2(side * (eye_spacing + 0.016), eye_height - 0.046), vec2(0.026, 0.014));
		col = over(col, blush_color, (1.0 - smoothstep(-0.010, 0.005, db)) * 0.40 * blush);
		for (int f = 0; f < 9; f++) {
			vec3 fr = FRECKLES[f];
			float df = length(p - vec2(side * fr.x, fr.y)) - fr.z;
			col = over(col, FRECKLE, cover(df, aa) * 0.65 * freckles);
		}
		col = brow(col, p - (c + vec2(0.0, 0.046 * eye_size)), side, aa);
		col = eye(col, p - c, side, aa, glow);
	}
	col = mouth(col, p - vec2(0.0, mouth_height), aa);

	ALBEDO = col.rgb;
	ALPHA = col.a;
	ROUGHNESS = 0.5;
	EMISSION = vec3(glow * 0.45);
}
