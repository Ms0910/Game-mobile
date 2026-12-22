// Piel del protagonista: el cuerpo, con las orejas, y la nariz (HeroModel).
//
// El renderizador Compatibility no tiene dispersión de luz bajo la piel, así que se imita:
// - Borde de la sombra cálido: la luz envuelve más en rojo que en verde y azul, así que
//   donde la luz pasa a sombra (y en el borde de las sombras proyectadas) la piel se ve
//   rojiza, como la de verdad. Es lo que más hace que parezca piel y no plástico.
// - Zonas: nariz, orejas, codos, nudillos, rodillas y pies más rosados; frente, nariz y
//   barbilla con algo más de brillo; orejas y dedos finos, que dejan pasar la luz. Las
//   calcula HeroModel en el color de vértice (r = rosado, g = brillo, b = fino).
// - Orejas translúcidas: con la luz por detrás se iluminan de rojo.
// - Relieve fino (detail_tex): surcos, placas y poros. La luz directa lo ve entero; la que
//   envuelve, sobre todo la roja, casi nada, porque dentro de la piel se difumina. Se funde
//   solo de lejos (mipmaps).
// - Color que no es plano (stain_tex): zonas con más sangre y con más melanina, y las pecas
//   (`freckles`: la nariz y las mejillas, y con muchas también la frente y los hombros).
// - Brillo de dos capas, una ancha y suave y otra más nítida donde hay grasa (frente, nariz,
//   barbilla), que se rompe en los poros y crece de refilón.
// - Pelusilla: un borde claro muy suave en la silueta, del lado de la luz.
// Las dos texturas las genera art/cara/crear_piel.gd y se proyectan por los tres ejes desde la
// posición en la T-pose, así que no tienen costuras ni se mueven sobre la piel al animarse.
// - Sombra de los pliegues (alfa del color de vértice, calculada fuera del juego): más
//   oscuro y algo más rojizo bajo la barbilla, entre los dedos, en las axilas… Oscurece
//   sobre todo la luz de ambiente y un poco la directa.
// - Músculos del cuerpo grande (`muscle`): relieve por píxel, ver muscle_relief().
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
// Tinte del color de piel (HeroModel.set_skin_color).
uniform vec3 skin_tint : source_color = vec3(1.0);
// Si se mueve con los huesos (el cuerpo): trae la T-pose en CUSTOM0 y CUSTOM1. La nariz no.
uniform bool skinned = false;

// Cuánto se sonrojan las zonas rosadas.
uniform float flush = 0.26;
// Luz que envuelve en cada canal (rojo, verde, azul): el rojo, más.
uniform vec3 scatter = vec3(0.15, 0.07, 0.05);
// Luz que atraviesa las partes finas.
uniform vec3 translucent_color : source_color = vec3(1.0, 0.32, 0.20);
uniform float translucency = 0.85;
// Relieve fino y manchas (art/cara/crear_piel.gd), y lo que mide cada repetición en el OBJ
// (metros).
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D stain_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
uniform float detail_size = 0.085;
uniform float stain_size = 0.17;
// Cuánto se inclina la piel en el relieve fino, y cuánto oscurecen los surcos y los poros.
uniform float detail_depth = 0.55;
uniform float pore_dark = 0.22;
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

varying vec4 v_zones;
varying vec3 v_rest;
varying vec3 v_rest_normal;
varying float v_rest_scale;
// Normal sin el relieve fino, para la luz que se difumina dentro de la piel, y cuánto brillo
// dejan los surcos y poros.
varying vec3 v_soft_normal;
varying float v_gloss;

// Bulto suave (campana) centrado en c con medio ancho sig en cada eje: su gradiente (xyz) y
// su altura (w), de 0 a 1.
vec4 lobe(vec3 p, vec3 c, vec3 sig) {
	vec3 d = (p - c) / sig;
	float v = exp(-dot(d, d));
	return vec4(-2.0 * v * d / sig, v);
}

// Relieve de los músculos en el punto p de la T-pose (OBJ: metros, Y arriba, la cara a +Z,
// +X a la izquierda del personaje): gradiente (xyz) y altura (w), en metros. Simétrico.
// Lo que da al tronco no tiene medida en z (100): va con la máscara de delante o de detrás.
vec4 muscle_relief(vec3 p) {
	float side = p.x < 0.0 ? -1.0 : 1.0;
	vec3 q = vec3(abs(p.x), p.y, p.z);
	vec4 h = vec4(0.0);
	float trunk = 1.0 - smoothstep(0.17, 0.22, q.x);
	// Pectorales, con el borde de abajo corto (marca la sombra bajo el pecho), y el esternón.
	float front = smoothstep(0.03, 0.09, q.z) * trunk;
	float pec_low = q.y > 0.19 ? 0.065 : 0.024;
	h += muscle_chest * front * 0.013 * lobe(q, vec3(0.078, 0.19, 0.0), vec3(0.055, pec_low, 100.0));
	h -= muscle_chest * front * 0.004 * lobe(q, vec3(0.0, 0.18, 0.0), vec3(0.014, 0.06, 100.0));
	// Abdominales: tres pares y la línea del centro.
	float belly = smoothstep(0.08, 0.13, q.z) * (1.0 - smoothstep(0.10, 0.14, q.x));
	for (int i = 0; i < 3; i++) {
		h += belly * 0.0035 * lobe(q, vec3(0.034, 0.085 - float(i) * 0.05, 0.0), vec3(0.022, 0.019, 100.0));
	}
	h -= belly * 0.003 * lobe(q, vec3(0.0, 0.03, 0.0), vec3(0.009, 0.09, 100.0));
	// Espalda: la columna hundida y los omóplatos.
	float back = smoothstep(-0.03, -0.09, q.z) * trunk;
	h -= back * 0.004 * lobe(q, vec3(0.0, 0.10, 0.0), vec3(0.012, 0.15, 100.0));
	h += back * 0.005 * lobe(q, vec3(0.075, 0.22, 0.0), vec3(0.040, 0.035, 100.0));
	// Bíceps (delante del brazo) y tríceps (detrás), a lo largo de x en la T-pose.
	h += 0.006 * lobe(q, vec3(0.26, 0.275, 0.015), vec3(0.045, 0.030, 0.030));
	h += 0.005 * lobe(q, vec3(0.255, 0.29, -0.065), vec3(0.050, 0.030, 0.030));
	// Gemelos.
	h += 0.006 * lobe(q, vec3(0.115, -0.62, -0.09), vec3(0.040, 0.060, 0.035));
	h.x *= side;
	return h;
}

void vertex() {
	v_zones = COLOR;
	// La nariz ya está en las coordenadas del OBJ.
	v_rest = skinned ? CUSTOM0.xyz : VERTEX;
	v_rest_normal = skinned ? CUSTOM1.xyz : NORMAL;
	// Del OBJ a la vista: del OBJ a la malla (CUSTOM0.w) y de la malla a la vista.
	v_rest_scale = (skinned ? CUSTOM0.w : 1.0) * length((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

// Dónde salen las pecas y cuántas (0 a 1): sobre todo en las mejillas y la nariz; con muchas,
// también en la frente, los hombros y los brazos.
float freckle_amount(vec3 p) {
	float ax = abs(p.x);
	float front = smoothstep(0.06, 0.13, p.z);
	vec2 cheek = (vec2(ax, p.y) - vec2(0.080, 0.562)) / vec2(0.048, 0.034);
	vec2 bridge = (vec2(ax, p.y) - vec2(0.0, 0.575)) / vec2(0.050, 0.022);
	float face = max(exp(-dot(cheek, cheek)), 0.85 * exp(-dot(bridge, bridge)));
	face = max(face, 0.38 * smoothstep(0.44, 0.52, p.y) * (1.0 - smoothstep(0.72, 0.80, p.y)));
	float many = smoothstep(0.5, 1.0, freckles);
	// Hombros, parte alta del pecho y de la espalda, y brazos (la T-pose los tiene en alto).
	float body = smoothstep(0.14, 0.28, p.y) * (1.0 - smoothstep(0.34, 0.40, p.y)) * (1.0 - smoothstep(0.30, 0.50, ax));
	return freckles * face * front * step(0.40, p.y) + many * 0.55 * body;
}

void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 drx = dFdx(v_rest) * v_rest_scale;
	vec3 dry = dFdy(v_rest) * v_rest_scale;
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	// Pendiente de la piel (en la T-pose): la de los músculos y la del relieve fino. La normal
	// se inclina según lo que sube la altura de un píxel al siguiente (bump mapping con
	// derivadas de pantalla, sin tangentes).
	vec3 slope = muscle > 0.0 ? muscle_relief(v_rest).xyz * muscle : vec3(0.0);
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
	slope += fine * detail_depth;
	NORMAL = normalize(abs(det) * n - sign(det) * (dot(slope, drx) * r1 + dot(slope, dry) * r2));

	vec3 base = texture(albedo_tex, UV).rgb * skin_tint;
	base *= mix(1.0, albedo_level, smoothstep(0.03, 0.45, dot(base, vec3(0.299, 0.587, 0.114))));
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
	ALBEDO = base;
	v_gloss = 1.0 - smoothstep(0.05, 0.60, hollow) * 0.75;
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

	// Partes finas a contraluz.
	float thin = v_zones.b;
	float back = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 2.0) * clamp(0.25 - ndl, 0.0, 1.0)
			+ clamp(-ndl, 0.0, 1.0) * 0.25;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * translucent_color * back * thin * translucency
			* mix(1.0, ATTENUATION, 0.4);

	// Brillo: una capa ancha y suave y otra más nítida donde hay grasa. Crece de refilón.
	vec3 h = normalize(LIGHT + VIEW);
	float oil = v_zones.g;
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
