// Ojos, boca, pecas y rubor del protagonista, dibujados sobre la lámina de la cara
// (assets/models/cara/cara.glb, generada por art/cara/crear_cara.py). Las cejas son
// mallas 3D aparte (scripts/world/brows.gd).
//
// No usa texturas: cada rasgo es una forma con bordes suavizados, así que se ve nítido a
// cualquier tamaño y personalizarlo es cambiar parámetros (HeroModel.set_face).
//
// Las UV de la lámina son una proyección de frente: UV_SIZE metros por unidad de UV y
// (0,5; 0,5) en el centro de la cara. Aquí todo se mide en metros desde ese centro (x hacia
// la derecha mirando de frente, y hacia arriba), en la escala del OBJ en T-pose.
//
// Estilo: ojos de proporciones normales (párpados con forma, iris que no llena el ojo,
// blanco sombreado, pestañas finas y pliegue del párpado) y labios del color de la piel
// un poco más rosados, sin contornos: se funden con la piel en vez de verse pintados.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;

const float UV_SIZE = 0.40;
const vec3 LASH = vec3(0.10, 0.06, 0.05);
const vec3 SCLERA = vec3(0.93, 0.91, 0.89);
const vec3 CARUNCLE = vec3(0.85, 0.52, 0.50);
const vec3 SKIN_SHADOW = vec3(0.58, 0.34, 0.27);
const vec3 LIP = vec3(0.80, 0.45, 0.42);
const vec3 LIP_LINE = vec3(0.42, 0.18, 0.16);
const vec3 MOUTH_IN = vec3(0.26, 0.08, 0.08);
const vec3 TEETH = vec3(0.92, 0.89, 0.85);
const vec3 TONGUE = vec3(0.72, 0.32, 0.32);
const vec3 FRECKLE = vec3(0.70, 0.38, 0.24);
// Nariz (punto de la cara donde está, en las mismas medidas).
const vec2 NOSE = vec2(0.0, -0.018);
// Pecas de un lado (el otro es su reflejo): posición y radio.
const vec3 FRECKLES[9] = {
	vec3(0.060, -0.016, 0.0019), vec3(0.072, -0.008, 0.0016), vec3(0.083, -0.019, 0.0021),
	vec3(0.095, -0.010, 0.0015), vec3(0.068, -0.027, 0.0015), vec3(0.090, -0.030, 0.0017),
	vec3(0.106, -0.021, 0.0014), vec3(0.016, -0.004, 0.0013), vec3(0.026, -0.012, 0.0015)
};

// 0 normales, 1 almendrados, 2 grandes, 3 caidos.
uniform int eye_style = 0;
uniform vec3 eye_color : source_color = vec3(0.40, 0.22, 0.10);
uniform float eye_size = 1.0;
// Distancia del centro de cada ojo al centro de la cara, y altura de los ojos.
uniform float eye_spacing = 0.072;
uniform float eye_height = 0.028;
// 0 abiertos, 1 cerrados (parpadeo).
uniform float blink : hint_range(0.0, 1.0) = 0.0;
// 0 sonrisa, 1 abierta, 2 neutra, 3 sorpresa, 4 picara.
uniform int mouth_style = 0;
uniform float mouth_height = -0.070;
uniform float mouth_size = 1.0;
uniform float blush : hint_range(0.0, 1.0) = 0.5;
uniform vec3 blush_color : source_color = vec3(1.0, 0.50, 0.46);
uniform float freckles : hint_range(0.0, 1.0) = 0.6;
// Cara femenina (HeroModel.set_body): pestañas más marcadas y con cola, y labios algo más
// llenos y rosados.
uniform float feminine : hint_range(0.0, 1.0) = 0.0;
// Tinte del color de piel (HeroModel.set_skin_color): los labios, las sombras, el rubor y
// las pecas lo siguen para que no queden pintados encima de una piel más oscura.
uniform vec3 skin_tint : source_color = vec3(1.0);

// --- Utilidades -------------------------------------------------------------------------

float sd_ellipse(vec2 p, vec2 r) {
	float k0 = length(p / r);
	float k1 = length(p / (r * r));
	return k1 > 0.0 ? k0 * (k0 - 1.0) / k1 : -min(r.x, r.y);
}

// Cuánto cubre la forma este píxel (borde suavizado de ancho aa).
float cover(float d, float aa) {
	return clamp(0.5 - d / aa, 0.0, 1.0);
}

// Pinta el color c con opacidad a encima de dst.
vec4 over(vec4 dst, vec3 c, float a) {
	float oa = a + dst.a * (1.0 - a);
	vec3 oc = (c * a + dst.rgb * dst.a * (1.0 - a)) / max(oa, 1e-5);
	return vec4(oc, oa);
}

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// Banda suave alrededor de d = 0 (1 en el centro, 0 a partir de w).
float band(float d, float w) {
	float k = d / max(w, 1e-6);
	return exp(-k * k * 2.0);
}

// --- Ojos -------------------------------------------------------------------------------

// Forma de cada estilo: semiancho, altura del párpado de arriba y del de abajo, y cuánto
// sube el rabillo de fuera respecto al lagrimal.
void eye_shape(out float rx, out float hu, out float hl, out float tilt) {
	rx = 0.030;
	hu = 0.0155;
	hl = 0.0095;
	tilt = 0.0030;
	if (eye_style == 1) {
		rx = 0.031;
		hu = 0.0120;
		hl = 0.0075;
		tilt = 0.0065;
	} else if (eye_style == 2) {
		rx = 0.0315;
		hu = 0.0190;
		hl = 0.0120;
		tilt = 0.0020;
	} else if (eye_style == 3) {
		rx = 0.030;
		hu = 0.0140;
		hl = 0.0090;
		tilt = -0.0040;
	}
}

// Altura de los párpados en t (-1 lagrimal, +1 rabillo). El de arriba es más alto hacia
// dentro y el de abajo más hondo hacia fuera, como en un ojo de verdad.
float lid_up(float t, float hu, float tilt) {
	float k = clamp(1.0 - t * t, 0.0, 1.0);
	return tilt * 0.5 * t + hu * pow(k, 0.55) * (1.0 - 0.18 * t);
}

float lid_low(float t, float hl, float tilt) {
	float k = clamp(1.0 - t * t, 0.0, 1.0);
	return tilt * 0.5 * t - hl * pow(k, 0.75) * (1.0 + 0.15 * t);
}

// side: -1 ojo de la izquierda (mirando de frente), +1 el de la derecha.
vec4 eye(vec4 dst, vec2 q, float side, float aa, inout float glow) {
	q /= eye_size;
	aa /= eye_size;
	float rx, hu, hl, tilt;
	eye_shape(rx, hu, hl, tilt);
	// x hacia fuera de la cara.
	float xo = side * q.x;
	float t = xo / rx;
	float tc = clamp(t, -1.0, 1.0);
	float up_open = lid_up(tc, hu, tilt);
	float lo = lid_low(tc, hl, tilt);
	// Al parpadear baja el párpado de arriba hasta el de abajo.
	float up = mix(up_open, lo + 0.0003, blink);
	float inside_x = cover(abs(t) - 1.0, aa / rx);

	// Pliegue del párpado: sombra suave por encima del ojo que sigue su forma.
	float crease_gap = eye_style == 3 ? 0.0042 : 0.0058;
	float crease_t = clamp(t * 0.95, -1.0, 1.0);
	float crease_y = lid_up(crease_t, hu, tilt) + crease_gap * (1.0 - 0.35 * crease_t * crease_t);
	float crease_side = smoothstep(1.08, 0.55, abs(t - 0.1));
	dst = over(dst, (SKIN_SHADOW * skin_tint), band(q.y - crease_y, 0.0016) * 0.20 * crease_side);
	// Un poco de sombra en el párpado, entre las pestañas y el pliegue.
	float lid_zone = smoothstep(up_open - 0.0005, up_open + 0.002, q.y) * (1.0 - smoothstep(crease_y - 0.002, crease_y + 0.0005, q.y));
	dst = over(dst, (SKIN_SHADOW * skin_tint), lid_zone * 0.08 * inside_x);
	// Ojera muy suave debajo.
	dst = over(dst, (SKIN_SHADOW * skin_tint), band(q.y - (lo - 0.0035), 0.0025) * 0.06 * smoothstep(1.1, 0.3, abs(t)));

	// Hueco del ojo.
	float m = cover(q.y - up, aa) * cover(lo - q.y, aa) * inside_x;
	if (m > 0.0) {
		// Blanco: más oscuro en las esquinas y bajo el párpado de arriba (el ojo es una
		// bola y el párpado le hace sombra).
		float h01 = clamp((q.y - lo) / max(up_open - lo, 1e-5), 0.0, 1.0);
		float shade = 1.0 - 0.28 * smoothstep(0.35, 1.0, abs(t)) - 0.32 * smoothstep(0.45, 1.0, h01);
		vec3 white = SCLERA * shade;
		// Lagrimal rosado.
		float car = sd_ellipse(vec2(xo + rx * 0.90, q.y - lo * 0.2), vec2(rx * 0.12, (up_open - lo) * 0.32));
		white = mix(white, (CARUNCLE * skin_tint) * shade, (1.0 - smoothstep(-0.0015, 0.0015, car)) * 0.55);
		dst = over(dst, white, m);

		// Iris: no cambia de sitio al parpadear (lo tapa el párpado).
		float open_h = lid_up(0.0, hu, tilt) - lid_low(0.0, hl, tilt);
		float ri = clamp(open_h * 0.56, 0.0100, 0.0145);
		vec2 ic = vec2(0.0, lid_low(0.0, hl, tilt) + open_h * 0.55);
		vec2 d = vec2(xo, q.y) - ic;
		float r = length(d) / ri;
		float ang = atan(d.y, d.x);
		// Fibras del iris y anillo oscuro por fuera.
		float fib = 0.5 + 0.5 * sin(ang * 31.0 + sin(ang * 7.0) * 2.0) * sin(ang * 13.0 + 1.3);
		vec3 iris = eye_color * (0.80 + 0.40 * fib * smoothstep(0.35, 0.9, r));
		iris = mix(iris, eye_color * 1.30 + vec3(0.05, 0.03, 0.0), (1.0 - smoothstep(0.40, 0.62, r)) * 0.55);
		iris = mix(iris, eye_color * 0.35, smoothstep(0.78, 1.0, r));
		// Pupila.
		iris = mix(iris, vec3(0.025, 0.02, 0.02), cover(r - 0.40, aa / ri));
		// Sombra del párpado sobre el iris.
		iris *= 1.0 - 0.40 * smoothstep(0.35, 1.0, h01);
		float mi = cover(length(d) - ri, aa) * m;
		dst = over(dst, iris, mi);

		// Un brillo pequeño (los dos ojos en el mismo lado: la luz viene del mismo sitio)
		// y un reflejo tenue abajo.
		vec2 hp = vec2(q.x, q.y) - vec2(ic.x * side + ri * 0.38, ic.y + ri * 0.36);
		float hl1 = cover(length(hp) - ri * 0.17, aa) * mi;
		float hl2 = band(length(vec2(q.x, q.y) - vec2(-ri * 0.30, ic.y - ri * 0.50)), ri * 0.16) * mi * 0.25;
		float shine = max(hl1 * 0.85, hl2);
		dst = over(dst, vec3(1.0), shine);
		glow = max(glow, hl1 * 0.5);
	}

	// Línea de pestañas de arriba: fina en el lagrimal, más gruesa hacia fuera, y se
	// alarga un poco más allá del rabillo.
	// Con la cara femenina, más gruesa y con una cola más larga que sube en el rabillo.
	float tail = mix(1.15, 1.32, feminine);
	float tl = clamp(t, -1.0, tail);
	float yl = tl <= 1.0 ? mix(lid_up(tl, hu, tilt), lo + 0.0003, blink)
			: lid_up(1.0, hu, tilt) + (tl - 1.0) * rx * mix(0.30, 0.62, feminine) * (1.0 - blink * 0.6);
	float th = mix(0.0006, 0.0016, smoothstep(-0.8, 0.8, tl)) * mix(1.0, 1.65, feminine)
			* (1.0 - smoothstep(1.0, tail, t)) * smoothstep(-1.05, -0.85, t);
	float dl = abs(q.y - (yl + th * 0.35)) - th * 0.65;
	dst = over(dst, LASH, cover(dl, aa * 1.3) * 0.92 * step(-1.05, t) * step(t, tail));
	// Línea de abajo: apenas un borde, más marcado hacia fuera.
	if (blink < 0.8) {
		float low_line = band(q.y - lo, 0.0006 + aa * 0.5) * smoothstep(-0.6, 0.7, t) * inside_x;
		dst = over(dst, LASH, low_line * 0.30);
	}
	return dst;
}

// --- Boca -------------------------------------------------------------------------------

// Labios de semiancho w. lift_l y lift_r: cuánto suben las comisuras; open: cuánto se
// abre en el centro; hu y hl: grosor del labio de arriba y del de abajo.
vec4 lips(vec4 dst, vec2 q, float aa, float w, float lift_l, float lift_r, float open, float hu, float hl, bool teeth) {
	hu *= mix(1.0, 1.18, feminine);
	hl *= mix(1.0, 1.15, feminine);
	vec3 lip_color = LIP * skin_tint;
	lip_color = mix(lip_color, lip_color * vec3(1.08, 0.88, 0.95), feminine);
	float lip_alpha = mix(1.0, 1.35, feminine);
	float t = q.x / w;
	float tc = clamp(t, -1.0, 1.0);
	float k = clamp(1.0 - tc * tc, 0.0, 1.0);
	float soft = aa + 0.0010;
	float lift = tc < 0.0 ? lift_l : lift_r;
	// Línea entre los labios.
	float ym = lift * tc * tc;
	// Abertura: el borde de arriba casi recto, el de abajo más redondo.
	float g_up = open * 0.35 * pow(k, 0.6);
	float g_lo = open * pow(k, 0.5);
	// Borde de arriba del labio superior, con el arco de Cupido.
	float bp = (abs(tc) - 0.32) / 0.16;
	float bc = tc / 0.10;
	float bow = 1.0 + 0.22 * exp(-bp * bp) - 0.25 * exp(-bc * bc);
	float top = ym + g_up + hu * pow(k, 0.65) * bow;
	float bottom = ym - g_lo - hl * pow(k, 0.55);
	float in_x = smoothstep(1.02, 0.88, abs(t));

	// Sombra bajo el labio de abajo.
	dst = over(dst, (SKIN_SHADOW * skin_tint), band(q.y - (bottom - 0.0028), 0.0022) * 0.14 * smoothstep(1.0, 0.2, abs(t)));
	// Labio de abajo (más claro, con un brillo) y de arriba (un poco más oscuro).
	float low_lip = cover(bottom - q.y, soft) * cover(q.y - (ym - g_lo), soft) * in_x;
	float shine = band(q.y - (bottom * 0.45 + (ym - g_lo) * 0.55), hl * 0.25) * band(tc, 0.45);
	dst = over(dst, mix(lip_color, lip_color * 1.15 + vec3(0.06), shine * 0.6), low_lip * 0.42 * lip_alpha);
	float up_lip = cover(q.y - top, soft) * cover((ym + g_up) - q.y, soft) * in_x;
	dst = over(dst, lip_color * 0.92, up_lip * 0.50 * lip_alpha);

	if (open > 0.0) {
		// Boca abierta: interior oscuro, dientes de arriba y la lengua al fondo.
		float hole = cover(q.y - (ym + g_up), aa) * cover((ym - g_lo) - q.y, aa) * smoothstep(1.0, 0.9, abs(t));
		vec3 inner = MOUTH_IN;
		if (teeth) {
			float tooth = smoothstep(ym + g_up - (g_up + g_lo) * 0.45, ym + g_up - (g_up + g_lo) * 0.30, q.y);
			inner = mix(inner, TEETH * (0.80 + 0.20 * k), tooth * smoothstep(0.95, 0.70, abs(t)));
		}
		float tongue = smoothstep(ym - g_lo * 0.45, ym - g_lo * 0.85, q.y) * smoothstep(0.75, 0.3, abs(t));
		inner = mix(inner, TONGUE, tongue * 0.6);
		dst = over(dst, inner, hole * 0.95);
		// Borde de la abertura, suave.
		float edge = max(band(q.y - (ym + g_up), 0.0006), band(q.y - (ym - g_lo), 0.0006));
		dst = over(dst, (LIP_LINE * skin_tint), edge * 0.35 * in_x);
	} else {
		// Línea entre los labios: suave, más fina en las comisuras.
		float lw = mix(0.0004, 0.0008, k);
		dst = over(dst, (LIP_LINE * skin_tint), band(q.y - ym, lw + aa * 0.5) * 0.65 * smoothstep(1.06, 0.85, abs(t)));
	}
	// Sombra en las comisuras.
	for (int i = 0; i < 2; i++) {
		float s = i == 0 ? -1.0 : 1.0;
		float lc = s < 0.0 ? lift_l : lift_r;
		float dc = length(q - vec2(s * w * 1.0, lc - open * 0.1));
		dst = over(dst, (SKIN_SHADOW * skin_tint), band(dc, 0.0016) * 0.25);
	}
	return dst;
}

vec4 mouth(vec4 dst, vec2 q, float aa) {
	q /= mouth_size;
	aa /= mouth_size;
	if (mouth_style == 0) {
		return lips(dst, q, aa, 0.021, 0.0030, 0.0030, 0.0, 0.0042, 0.0058, false);
	} else if (mouth_style == 1) {
		return lips(dst, q, aa, 0.020, 0.0036, 0.0036, 0.0060, 0.0034, 0.0050, true);
	} else if (mouth_style == 2) {
		return lips(dst, q, aa, 0.018, 0.0, 0.0, 0.0, 0.0045, 0.0060, false);
	} else if (mouth_style == 3) {
		return lips(dst, q, aa, 0.010, 0.0, 0.0, 0.0065, 0.0040, 0.0050, false);
	}
	return lips(dst, q, aa, 0.018, 0.0005, 0.0040, 0.0, 0.0040, 0.0055, false);
}

void fragment() {
	vec2 p = vec2(UV.x - 0.5, 0.5 - UV.y) * UV_SIZE;
	float aa = max(length(fwidth(p)), 1e-6);
	vec4 col = vec4(0.0);
	float glow = 0.0;

	// Sombra suave bajo la nariz.
	float ns = sd_ellipse(p - NOSE - vec2(0.0, -0.016), vec2(0.013, 0.0045));
	col = over(col, (SKIN_SHADOW * skin_tint), (1.0 - smoothstep(-0.004, 0.004, ns)) * 0.20);

	for (int i = 0; i < 2; i++) {
		float side = i == 0 ? -1.0 : 1.0;
		vec2 c = vec2(side * eye_spacing, eye_height);
		float db = sd_ellipse(p - vec2(side * (eye_spacing + 0.016), eye_height - 0.046), vec2(0.026, 0.014));
		col = over(col, (blush_color * skin_tint), (1.0 - smoothstep(-0.010, 0.005, db)) * 0.35 * blush);
		for (int f = 0; f < 9; f++) {
			vec3 fr = FRECKLES[f];
			float df = length(p - vec2(side * fr.x, fr.y)) - fr.z;
			col = over(col, (FRECKLE * skin_tint), cover(df, aa) * 0.55 * freckles);
		}
		col = eye(col, p - c, side, aa, glow);
	}
	col = mouth(col, p - vec2(0.0, mouth_height), aa);

	ALBEDO = col.rgb;
	ALPHA = col.a;
	ROUGHNESS = 0.5;
	EMISSION = vec3(glow * 0.25);
}
