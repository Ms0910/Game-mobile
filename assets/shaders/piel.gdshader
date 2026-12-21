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

varying vec4 v_zones;
varying float v_shade;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	v_zones = zones_from_color ? COLOR : zones;
	v_shade = shade_from_color ? COLOR.r : 1.0;
}

void fragment() {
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
