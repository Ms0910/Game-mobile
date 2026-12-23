// Piel del protagonista adulto (art/adulto/): la misma piel que piel.gdshader (sombra cálida,
// poros, manchas, pecas, brillo de dos capas, pliegues), con lo que en la cara de un adulto se
// pinta encima según la posición en reposo: cejas, labios, ojeras, sombra de barba y cicatriz.
// Los puntos de la cara (eye_center, mouth_center) los pone art/adulto/crear_adulto.gd.
// La marca del micelio va en mark_tex (UV del cuerpo): r = trazo, g = lo lejos que está del
// comienzo (la mano), para que crezca con mark_amount.
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform vec3 skin_color : source_color = vec3(0.74, 0.56, 0.46);
uniform vec3 eye_center = vec3(0.03, 1.6, 0.13);
uniform vec3 mouth_center = vec3(0.0, 1.53, 0.15);
uniform vec3 brow_color : source_color = vec3(0.12, 0.08, 0.06);
// Forma de las cejas: grosor (metros) y cuánto se arquean.
uniform float brow_thick = 0.0042;
uniform float brow_arch = 0.0045;
uniform float brow_height = 0.0185;
// Lo que baja la punta de fuera (negativo: sube).
uniform float brow_drop = 0.0085;
// Color de los labios sobre la piel, y cuánto.
uniform vec3 lip_tint : source_color = vec3(0.80, 0.50, 0.47);
uniform float lips = 0.55;
uniform float tired = 0.5;
uniform float stubble = 0.0;
uniform float scar = 0.0;
// Cuero cabelludo: el color del pelo que se ve entre los mechones, y cuánto.
uniform vec3 hair_color : source_color = vec3(0.12, 0.08, 0.06);
uniform float scalp = 0.0;
// Centro de la cabeza: desde él, la línea del pelo baja por la sien hasta la patilla.
uniform float scalp_z = 0.0;
// Marca del micelio.
uniform sampler2D mark_tex : filter_linear_mipmap_anisotropic, repeat_disable, hint_default_black;
uniform vec3 mark_color : source_color = vec3(0.435, 0.84, 0.75);
uniform float mark_amount : hint_range(0.0, 1.0) = 0.0;
uniform float mark_glow = 1.2;
// La piel que tapa la armadura no se dibuja, para que no asome al moverse (UV del cuerpo).
uniform sampler2D cover_tex : filter_linear, repeat_disable, hint_default_black;

// Cuánto se sonrojan las zonas rosadas.
uniform float flush = 0.26;
// Luz que envuelve en cada canal (rojo, verde, azul): el rojo, más.
uniform vec3 scatter = vec3(0.15, 0.07, 0.05);
// Relieve fino y manchas (art/cara/crear_piel.gd), y lo que mide cada repetición en el OBJ
// (metros).
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D stain_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform float detail_size = 0.085;
uniform float stain_size = 0.17;
// Cuánto se inclina la piel en el relieve fino, y cuánto oscurecen los surcos y los poros.
uniform float detail_depth = 0.42;
uniform float pore_dark = 0.12;
// Cuánto cambian el color la sangre y la melanina.
uniform float blood = 0.34;
uniform float melanin = 0.30;
// Pecas, de 0 (ninguna) a 1 (muchas), y su color sobre la piel.
uniform float freckles : hint_range(0.0, 1.0) = 0.0;
uniform vec3 freckle_color : source_color = vec3(0.78, 0.56, 0.42);
// La piel de verdad refleja menos luz que la textura, que con las luces del juego se quema.
// Solo en las pieles claras: las oscuras se quedan con la suya.
uniform float albedo_level = 0.70;
// Brillo: en el cuerpo y en las zonas con grasa.
uniform float shine_matte = 0.35;
uniform float shine_oily = 1.0;
// Pelusilla del contorno.
uniform float fuzz = 0.16;
// Cuánto oscurecen los pliegues la luz de ambiente y la directa, y su color.
uniform float cavity = 0.85;
uniform float cavity_direct = 0.55;
uniform vec3 cavity_color : source_color = vec3(0.62, 0.42, 0.40);

// Definición de los músculos del cuerpo grande (BodyShape, constitución «grande»): relieve
// por píxel calculado de la posición de cada punto en la T-pose (CUSTOM0.xyz, en el OBJ;
// CUSTOM0.w pasa del OBJ a la malla). En el tronco hay muy pocos vértices y la forma solo
// puede cambiar la silueta; el borde del pecho, los abdominales, la espalda, los bíceps y
// los gemelos los hace este relieve (bump mapping sin tangentes, de Mikkelsen), así que no
// dependen de la malla. 0 = nada (cuerpo normal, y siempre en las narices).
uniform float muscle = 0.0;
// Pectorales y esternón (0 con la complexión femenina, que solo tonifica).
uniform float muscle_chest = 1.0;

// Piel de un modelo de Meshy (art/meshy/calcar.py), en el UV del cuerpo: color (el alfa es la tela del
// traje de baño), relieve, y el tono medio de la piel en la textura, que se cambia por skin_color.
uniform sampler2D color_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable, hint_default_white;
uniform sampler2D relief_tex : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec3 painted_skin : source_color = vec3(0.7, 0.55, 0.45);
uniform float painted : hint_range(0.0, 1.0) = 0.0;
uniform float relief = 1.0;

varying vec4 v_zones;
varying vec3 v_rest;
varying vec3 v_rest_normal;
varying float v_rest_scale;
// Normal sin el relieve fino, para la luz que se difumina dentro de la piel, y cuánto brillo
// dejan los surcos y poros.
varying vec3 v_soft_normal;
varying float v_gloss;
// Brillo del dorado del traje.
varying float v_gold;

void vertex() {
	v_zones = COLOR;
	v_rest = CUSTOM0.xyz;
	v_rest_normal = CUSTOM1.xyz;
	// Del OBJ a la vista: del OBJ a la malla (CUSTOM0.w) y de la malla a la vista.
	v_rest_scale = CUSTOM0.w * length((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

// Dónde salen las pecas y cuántas (0 a 1): sobre todo en las mejillas y la nariz; con muchas,
// también en la frente, los hombros y los brazos.
float freckle_amount(vec3 p) {
	vec2 e = vec2(abs(p.x) - eye_center.x, p.y - eye_center.y);
	float front = smoothstep(eye_center.z - 0.045, eye_center.z - 0.005, p.z);
	vec2 cheek = (e - vec2(0.004, -0.026)) / vec2(0.022, 0.014);
	vec2 bridge = (vec2(p.x, e.y) - vec2(0.0, -0.018)) / vec2(0.022, 0.012);
	float face = max(exp(-dot(cheek, cheek)), 0.85 * exp(-dot(bridge, bridge)));
	face = max(face, 0.38 * smoothstep(-0.085, -0.05, e.y));
	float many = smoothstep(0.5, 1.0, freckles);
	float body = 1.0 - smoothstep(mouth_center.y - 0.10, mouth_center.y - 0.07, p.y);
	return freckles * face * front + many * 0.45 * body;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

// Pelos de la ceja, uno a uno: nacen cada poco a lo largo de ella (s), suben h y se tumban (lean).
// Cada uno con su largo y su grueso; de lejos, la media.
float brow_hairs(float s, float h, float reach, float lean, float seed) {
	float x = (s - lean * h * (0.7 + 0.3 * h / reach)) / 0.00085;
	float cell = floor(x);
	float r = hash(vec2(cell, seed));
	float k = (h - reach * 0.18 * r) / (reach * mix(0.55, 1.1, hash(vec2(cell, seed + 7.0))));
	float wide = mix(0.26, 0.42, r) * sqrt(max(1.0 - k, 0.0)) * step(0.0, k);
	float soft = max(fwidth(x), 0.05);
	float one = clamp((wide - abs(fract(x) - 0.5 - (r - 0.5) * 0.36)) / soft + 0.5, 0.0, 1.0) * step(0.001, wide);
	return mix(one, wide * 1.8, smoothstep(0.5, 1.3, soft));
}

// Lo que se pinta en la cara: cejas, labios, ojeras, barba incipiente y cicatriz.
// En brow, cuánto hay de ceja.
vec3 paint_face(vec3 base, vec3 p, vec3 noise, out float brow) {
	brow = 0.0;
	float front = smoothstep(eye_center.z - 0.055, eye_center.z - 0.025, p.z);
	if (front <= 0.0) {
		return base;
	}
	float ax = abs(p.x);
	vec2 e = vec2(ax - eye_center.x, p.y - eye_center.y);
	vec2 m = vec2(ax, p.y - mouth_center.y);
	// Ojeras y sombra del párpado.
	vec2 bag = (e - vec2(-0.003, -0.0125)) / vec2(0.0165, 0.0065);
	vec2 lid = (e - vec2(0.0, 0.0085)) / vec2(0.019, 0.0075);
	base *= mix(vec3(1.0), vec3(0.70, 0.56, 0.60), front * tired * (0.8 * exp(-dot(bag, bag)) + 0.75 * exp(-dot(lid, lid))));
	// Labios: el arco de Cupido arriba y una curva más llena abajo.
	float half_width = 0.0235;
	float u = clamp(m.x / half_width, 0.0, 1.0);
	float top = (0.0078 - 0.0016 * exp(-pow(m.x / 0.0028, 2.0))) * pow(max(1.0 - u * u, 0.0), 0.75);
	float low = -0.0092 * pow(max(1.0 - u * u, 0.0), 0.62);
	float lip = smoothstep(low - 0.0012, low + 0.0014, m.y) * (1.0 - smoothstep(top - 0.0014, top + 0.0012, m.y)) * step(m.x, half_width);
	base = mix(base, base * lip_tint, lip * lips * front);
	base *= mix(1.0, 0.45, front * smoothstep(0.0014, 0.0002, abs(m.y + 0.0004)) * smoothstep(half_width + 0.002, half_width - 0.003, m.x));
	// Barba de pocos días: mandíbula, barbilla y bigote.
	if (stubble > 0.0) {
		float jaw = smoothstep(0.012, -0.016, m.y - max(ax - 0.034, 0.0) * 1.15) * smoothstep(-0.085, -0.055, m.y);
		vec2 tache = (m - vec2(0.010, 0.0145)) / vec2(0.020, 0.0062);
		float beard = max(jaw, exp(-dot(tache, tache)) * 0.9) * (1.0 - lip) * front;
		float dots = smoothstep(0.35, 0.75, hash(floor(p.xy / 0.0011)));
		base = mix(base, mix(base * vec3(0.62, 0.60, 0.62), brow_color, dots * 0.35), beard * stubble * (0.65 + 0.35 * noise.b));
	}
	// Cejas: van del lado de la nariz a la sien, más finas al final.
	float t = (e.x + 0.0165) / 0.0425;
	if (t > -0.1 && t < 1.1 && brow_thick > 0.0) {
		float mid = brow_height + brow_arch * sin(clamp(t, 0.0, 1.0) * 2.5) - brow_drop * t * t;
		float thick = brow_thick * mix(1.0, 0.28, smoothstep(0.45, 1.0, t)) * smoothstep(-0.05, 0.12, t);
		thick = max(thick, 0.0003);
		float d = abs(e.y - mid) / thick;
		// Los de abajo suben y se van tumbando hacia la sien; los de arriba bajan a su encuentro.
		float flow = smoothstep(-0.05, 0.55, t);
		float s = e.x + 0.06 + 0.2 * step(0.0, p.x);
		float up = brow_hairs(s, e.y - mid + thick * 1.05, thick * 2.0, mix(0.15, 2.1, flow), 1.0);
		float middle = brow_hairs(s + 0.0004, e.y - mid + thick * 0.45, thick * 1.6, mix(0.40, 2.6, flow), 2.0);
		float down = brow_hairs(s, mid + thick * 1.05 - e.y, thick * 1.5, mix(0.9, 2.3, flow), 3.0);
		float strands = 1.0 - (1.0 - up) * (1.0 - middle) * (1.0 - down * smoothstep(0.02, 0.2, t));
		float body = max(strands, 0.62 * smoothstep(1.15, 0.2, d)) * smoothstep(-0.09, 0.10, t) * smoothstep(1.08, 0.90, t);
		// La cicatriz corta la ceja izquierda.
		body *= 1.0 - scar * step(0.0, p.x) * smoothstep(0.0024, 0.0010, abs(t - 0.62) * 0.0425);
		brow = front * body;
		base = mix(base, brow_color, brow);
	}
	if (scar > 0.0 && p.x > 0.0) {
		vec2 a = vec2(0.0095, 0.031);
		vec2 b = vec2(0.0165, -0.040);
		vec2 ab = b - a;
		float k = clamp(dot(e - a, ab) / dot(ab, ab), 0.0, 1.0);
		float wide = 0.0011 * (0.45 + sin(k * 3.14159)) * (0.7 + 0.6 * noise.g);
		float d = length(e - a - ab * k + vec2(0.0012 * sin(k * 9.0), 0.0));
		float gap = 1.0 - smoothstep(0.012, 0.009, abs(e.y));
		base = mix(base, base * vec3(1.10, 0.86, 0.82) + vec3(0.015), scar * 0.75 * gap * smoothstep(wide * 1.6, wide * 0.6, d));
	}
	return base;
}

void fragment() {
	if (texture(cover_tex, UV).r > 0.5) {
		discard;
	}
	vec3 n = normalize(NORMAL);
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 drx = dFdx(v_rest) * v_rest_scale;
	vec3 dry = dFdy(v_rest) * v_rest_scale;
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec4 paint = vec4(painted_skin, 0.0);
	if (painted > 0.0) {
		paint = texture(color_tex, UV);
		// Relieve en el espacio del UV, sin tangentes en la malla.
		vec2 du = dFdx(UV);
		vec2 dv = dFdy(UV);
		vec3 along = (r1 * du.x + r2 * dv.x) * sign(det);
		vec3 down = (r1 * du.y + r2 * dv.y) * sign(det);
		float size = max(dot(along, along), dot(down, down));
		if (size > 0.0) {
			vec2 bump = (texture(relief_tex, UV).rg * 2.0 - 1.0) * relief * painted;
			n = normalize(n * sqrt(max(1.0 - dot(bump, bump), 0.05)) + (along * bump.x - down * bump.y) * inversesqrt(size));
		}
	}
	float cloth = paint.a * painted;
	// Pendiente de la piel (en la T-pose): la de los músculos y la del relieve fino. La normal
	// se inclina según lo que sube la altura de un píxel al siguiente (bump mapping con
	// derivadas de pantalla, sin tangentes).
	vec3 slope = vec3(0.0);
	v_soft_normal = normalize(abs(det) * n - sign(det) * (dot(slope, drx) * r1 + dot(slope, dry) * r2));

	// Las dos texturas, proyectadas por los tres ejes.
	vec3 w = pow(abs(normalize(v_rest_normal)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 u = v_rest / detail_size;
	vec3 dx = texture(detail_tex, u.zy).rgb;
	vec3 dy = texture(detail_tex, u.xz).rgb;
	vec3 dz = texture(detail_tex, u.xy).rgb;
	vec2 gx = dx.rg - 0.5;
	vec2 gy = dy.rg - 0.5;
	vec2 gz = dz.rg - 0.5;
	vec3 fine = w.x * vec3(0.0, gx.y, gx.x) + w.y * vec3(gy.x, 0.0, gy.y) + w.z * vec3(gz, 0.0);
	float hollow = 1.0 - dot(w, vec3(dx.b, dy.b, dz.b));
	vec3 s = v_rest / stain_size;
	vec3 stain = w.x * texture(stain_tex, s.zy).rgb + w.y * texture(stain_tex, s.xz).rgb
			+ w.z * texture(stain_tex, s.xy).rgb;
	slope += fine * detail_depth * (1.0 - 0.8 * cloth);
	NORMAL = normalize(abs(det) * n - sign(det) * (dot(slope, drx) * r1 + dot(slope, dry) * r2));

	vec3 base = skin_color;
	base *= mix(1.0, albedo_level, smoothstep(0.03, 0.45, dot(base, vec3(0.299, 0.587, 0.114))));
	base *= mix(vec3(1.0), clamp(paint.rgb / painted_skin, vec3(0.0), vec3(2.0)), painted * (1.0 - paint.a));
	float f = v_zones.r;
	// Sangre: las zonas rosadas y manchas suaves por todo el cuerpo. Baja el verde y el azul
	// (vale para cualquier tono de piel); donde hay menos, más amarilla.
	base *= mix(vec3(1.0), vec3(1.03, 0.78, 0.74), f * flush);
	base *= mix(vec3(0.99, 1.02, 0.96), vec3(1.03, 0.86, 0.83), smoothstep(0.25, 0.80, stain.g) * blood);
	// Melanina: manchas algo más oscuras y pardas.
	base *= mix(vec3(1.0), vec3(0.86, 0.80, 0.74), smoothstep(0.45, 0.90, stain.b) * melanin);
	// Surcos y poros: algo más oscuros y rojizos.
	base *= mix(vec3(1.0), vec3(0.80, 0.62, 0.56), smoothstep(0.10, 0.75, hollow) * pore_dark);
	if (freckles > 0.0) {
		// Cuantas más haya, más bajo es el corte: salen más y las que ya estaban crecen.
		float cut = 1.0 - freckle_amount(v_rest);
		base *= mix(vec3(1.0), freckle_color, smoothstep(cut, cut + 0.22, stain.r) * 0.85);
	}
	float covered = 0.0;
	if (scalp > 0.0) {
		// Nace en la frente, baja por las sienes hasta delante de la oreja y por detrás a la nuca.
		vec2 around = v_rest.xz - vec2(0.0, scalp_z);
		float ahead = around.y / max(length(around), 0.0001);
		float line = eye_center.y + mix(-0.055, 0.066, smoothstep(0.30, 0.88, ahead));
		float cap = smoothstep(line - 0.008, line + 0.012, v_rest.y + (stain.b - 0.5) * 0.012);
		// Las orejas, no.
		cap *= 1.0 - smoothstep(0.2, 0.7, v_zones.b);
		base = mix(base, mix(base * 0.7, hair_color * 0.55, 0.95), cap * scalp);
		covered = cap;
	}
	float brow;
	base = paint_face(base, v_rest, stain, brow);

	// Marca del micelio: la raíz sube algo de la piel, oscura en el borde y encendida en el centro.
	vec2 mark = texture(mark_tex, UV).rg;
	float grown = smoothstep(mark.g - 0.03, mark.g + 0.05, mark_amount * 1.05) * step(0.001, mark_amount);
	base = mix(base, base * vec3(0.50, 0.58, 0.56), smoothstep(0.05, 0.45, mark.r) * grown * 0.60);
	EMISSION = mark_color * mark_glow * smoothstep(0.32, 0.75, mark.r) * grown * (0.25 + 0.75 * smoothstep(0.3, 0.7, stain.g));
	// Dentro de la boca no llega la luz (de atrás se colaría por la rendija de los labios).
	vec3 in_mouth = v_rest - mouth_center;
	float inside = smoothstep(-0.0012, -0.0036, in_mouth.z + in_mouth.x * in_mouth.x * 26.0) * step(-0.045, in_mouth.z)
			* smoothstep(0.012, 0.009, abs(in_mouth.y)) * smoothstep(0.027, 0.023, abs(in_mouth.x));
	// Con la boca abierta se ve el fondo: la piel de dentro (la oclusión la delata), rojiza y a oscuras.
	float bag = smoothstep(0.60, 0.35, v_zones.a) * step(-0.11, in_mouth.z) * smoothstep(0.048, 0.042, abs(in_mouth.x))
			* smoothstep(0.045, 0.035, abs(in_mouth.y)) * smoothstep(-0.004, -0.009, in_mouth.z + in_mouth.x * in_mouth.x * 22.0);
	inside = max(inside, bag);
	base = mix(base, base * vec3(0.16, 0.05, 0.05), inside);
	// Granate y dorado, más oscuros que en la textura, que con las luces del juego se queman.
	v_gold = cloth * smoothstep(0.10, 0.30, paint.g);
	base = mix(base, paint.rgb * mix(vec3(0.72, 0.62, 0.62), vec3(0.60, 0.49, 0.30), v_gold), cloth);
	ALBEDO = base;
	// Las cejas son pelo: sin el brillo de la piel, que las dejaría grises.
	v_gloss = (1.0 - smoothstep(0.05, 0.60, hollow) * 0.75) * (1.0 - inside) * (1.0 - covered) * (1.0 - 0.85 * brow);
	ROUGHNESS = mix(0.75, 0.50, v_zones.g);
	// Pliegues: la luz de ambiente (AO) y, en light(), algo de la directa; con tinte cálido.
	// (0,95 ya es al aire; por debajo de 0,35, del todo metido.)
	float ao = smoothstep(0.35, 0.95, v_zones.a);
	AO = mix(1.0, ao, cavity);
	AO_LIGHT_AFFECT = 0.0;
	ALBEDO *= mix(cavity_color, vec3(1.0), mix(1.0, ao, cavity_direct));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Luz que envuelve más en rojo, y sombra proyectada con el borde rojizo. El rojo entra más
	// hondo y sale difuminado: casi no ve el relieve fino.
	vec3 ndl3 = mix(vec3(ndl), vec3(dot(v_soft_normal, LIGHT)), vec3(0.80, 0.45, 0.30));
	vec3 wrap = clamp((ndl3 + scatter) / (vec3(1.0) + scatter), 0.0, 1.0);
	// Donde la piel se da la vuelta, la sombra que se hace a sí misma sale en dientes de sierra
	// (la malla tiene pocos triángulos): la luz rasante se apaga un poco antes y no se ven.
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		att *= smoothstep(-0.02, 0.22, dot(v_soft_normal, LIGHT));
	}
	vec3 shadow = pow(vec3(att), vec3(0.55, 1.0, 1.1));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap * shadow;

	// Brillo: una capa ancha y suave y otra más nítida donde hay grasa. Crece de refilón.
	vec3 h = normalize(LIGHT + VIEW);
	float oil = max(v_zones.g, v_gold * 1.6);
	float ndh = max(dot(NORMAL, h), 0.0);
	float fresnel = 0.035 + 0.965 * pow(1.0 - clamp(dot(VIEW, h), 0.0, 1.0), 5.0);
	float spec = (pow(ndh, 12.0) * 2.5 * mix(shine_matte, shine_oily, oil) + pow(ndh, 60.0) * 8.5 * oil * 0.6 * shine_oily)
			* fresnel * v_gloss;
	float lit = smoothstep(0.0, 0.35, ndl) * ATTENUATION;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * spec * lit * 3.0;

	// Pelusilla: borde claro y suave del lado de la luz.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * fres * fuzz * clamp(ndl + 0.3, 0.0, 1.0) * ATTENUATION
			* ALBEDO * 1.5;
}
