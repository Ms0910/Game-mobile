// Piel del protagonista: cuerpo, narices y orejas de elfo (HeroModel).
//
// El renderizador Compatibility no tiene dispersión de luz bajo la piel, así que se imita:
// - Borde de la sombra cálido: la luz envuelve más en rojo que en verde y azul, así que
//   donde la luz pasa a sombra (y en el borde de las sombras proyectadas) la piel se ve
//   rojiza, como la de verdad. Es lo que más hace que parezca piel y no plástico.
// - Zonas: nariz, orejas, codos, nudillos, rodillas y pies más rosados; frente, nariz y
//   barbilla con algo más de brillo; orejas y dedos finos, que dejan pasar la luz. En el
//   cuerpo las calcula HeroModel en el color de vértice (r = rosado, g = brillo, b = fino);
//   en las narices y las orejas de elfo vienen en `zones`.
// - Orejas translúcidas: con la luz por detrás se iluminan de rojo.
// - Brillo bajo y suave (nunca un punto blanco duro), mate en el cuerpo.
// - Pelusilla: un borde claro muy suave en la silueta, del lado de la luz.
// - Grano muy fino que solo se ve de cerca.
// - Sombra de los pliegues (alfa del color de vértice, calculada fuera del juego): más
//   oscuro y algo más rojizo bajo la barbilla, entre los dedos, en las axilas… Oscurece
//   sobre todo la luz de ambiente y un poco la directa.
// - Músculos del cuerpo grande (`muscle`): relieve por píxel, ver muscle_relief().
shader_type spatial;
render_mode cull_back, depth_draw_opaque;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
// Tinte del color de piel (HeroModel.set_skin_color).
uniform vec3 skin_tint : source_color = vec3(1.0);
// Zonas del color de vértice (el cuerpo) o fijas (narices, orejas de elfo).
uniform bool zones_from_color = false;
uniform vec4 zones = vec4(0.0, 0.0, 0.0, 1.0);
// Las orejas de elfo traen en el color de vértice cuánto oscurecer el hueco.
uniform bool shade_from_color = false;

// Cuánto se sonrojan las zonas rosadas.
uniform float flush = 0.30;
// Luz que envuelve en cada canal (rojo, verde, azul): el rojo, más.
uniform vec3 scatter = vec3(0.50, 0.27, 0.22);
// Luz que atraviesa las partes finas.
uniform vec3 translucent_color : source_color = vec3(1.0, 0.32, 0.20);
uniform float translucency = 0.85;
// Brillo: en el cuerpo y en las zonas con más brillo.
uniform float shine_matte = 0.05;
uniform float shine_oily = 0.16;
// Pelusilla del contorno.
uniform float fuzz = 0.20;
// Grano fino (de cerca).
uniform float grain = 0.045;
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
varying float v_shade;
varying vec3 v_rest;
varying float v_rest_scale;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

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
	v_zones = zones_from_color ? COLOR : zones;
	v_shade = shade_from_color ? COLOR.r : 1.0;
	v_rest = CUSTOM0.xyz;
	// Del OBJ a la vista: del OBJ a la malla (CUSTOM0.w) y de la malla a la vista.
	v_rest_scale = CUSTOM0.w * length((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

void fragment() {
	if (muscle > 0.0) {
		// Relieve de los músculos (bump mapping con derivadas de pantalla, sin tangentes): la
		// normal se inclina según lo que sube la altura de un píxel al siguiente.
		vec4 relief = muscle_relief(v_rest) * muscle;
		vec3 dpx = dFdx(VERTEX);
		vec3 dpy = dFdy(VERTEX);
		float dhx = dot(relief.xyz, dFdx(v_rest)) * v_rest_scale;
		float dhy = dot(relief.xyz, dFdy(v_rest)) * v_rest_scale;
		vec3 n = normalize(NORMAL);
		vec3 r1 = cross(dpy, n);
		vec3 r2 = cross(n, dpx);
		float det = dot(dpx, r1);
		NORMAL = normalize(abs(det) * n - sign(det) * (dhx * r1 + dhy * r2));
	}
	vec3 base = texture(albedo_tex, UV).rgb * skin_tint;
	float f = v_zones.r;
	// Rosado: baja un poco el verde y el azul (vale para cualquier tono de piel).
	base *= mix(vec3(1.0), vec3(1.03, 0.80, 0.78), f * flush);
	// El resto, apenas más apagado.
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	base = mix(base, vec3(lum), 0.06 * (1.0 - f));
	// Grano fino: se funde de lejos.
	vec2 g = UV * 900.0;
	float detail = 1.0 - smoothstep(0.3, 1.0, fwidth(g.x) + fwidth(g.y));
	base *= 1.0 + grain * (noise2(g) - 0.5) * 2.0 * detail;
	ALBEDO = base * v_shade;
	ROUGHNESS = mix(0.75, 0.45, v_zones.g);
	// Pliegues: la luz de ambiente (AO) y, en light(), algo de la directa; con tinte cálido.
	// (0,95 ya es al aire; por debajo de 0,35, del todo metido.)
	float ao = smoothstep(0.35, 0.95, v_zones.a);
	AO = mix(1.0, ao, cavity);
	AO_LIGHT_AFFECT = 0.0;
	ALBEDO *= mix(cavity_color, vec3(1.0), mix(1.0, ao, cavity_direct));
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Luz que envuelve más en rojo, y sombra proyectada con el borde rojizo.
	vec3 wrap = clamp((vec3(ndl) + scatter) / (vec3(1.0) + scatter), 0.0, 1.0);
	vec3 shadow = pow(vec3(ATTENUATION), vec3(0.55, 1.0, 1.1));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * wrap * shadow;

	// Partes finas a contraluz.
	float thin = v_zones.b;
	float back = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 2.0) * clamp(0.25 - ndl, 0.0, 1.0)
			+ clamp(-ndl, 0.0, 1.0) * 0.25;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * translucent_color * back * thin * translucency
			* mix(1.0, ATTENUATION, 0.4);

	// Brillo suave.
	vec3 h = normalize(LIGHT + VIEW);
	float oil = v_zones.g;
	float spec = pow(max(dot(NORMAL, h), 0.0), mix(18.0, 48.0, oil)) * mix(shine_matte, shine_oily, oil);
	float lit = smoothstep(0.0, 0.25, ndl) * ATTENUATION;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * spec * lit;

	// Pelusilla: borde claro y suave del lado de la luz.
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * fres * fuzz * clamp(ndl + 0.3, 0.0, 1.0) * ATTENUATION
			* ALBEDO * 1.5;
}
