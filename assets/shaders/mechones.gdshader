// Pelo de los adultos en mechones planos (art/adulto/mechones.gd): una textura de hebras con
// transparencia, brillo de pelo (Kajiya-Kay) y un movimiento muy leve de lo que cuelga.
//
// COLOR: r luz, g tono del mechón, b fase de la brisa, a cuánto se mueve. TANGENT, a lo largo del pelo.
shader_type spatial;
// Lo opaco escribe la profundidad y solo las orillas se funden: puntas finas y sin orden raro.
render_mode cull_disabled, depth_prepass_alpha;

uniform vec3 hair_color : source_color = vec3(0.44, 0.17, 0.09);
uniform sampler2D strands_tex : filter_linear_mipmap_anisotropic, repeat_disable;
uniform float shine = 0.05;
uniform float shine_tint = 0.7;
uniform float strand_contrast = 0.75;
// Lo que se quedan atrás las puntas, en metros y en el espacio del esqueleto (lo pone AdultModel).
uniform vec3 sway = vec3(0.0);
uniform float breeze = 0.0015;

varying vec3 v_normal;
varying vec3 v_dir;

void vertex() {
	float loose = COLOR.a * COLOR.a;
	vec3 move = sway * (0.75 + 0.5 * COLOR.b) * loose;
	float beat = TIME * 1.1 + COLOR.b * 12.0;
	move += vec3(sin(beat), 0.0, cos(beat * 0.83)) * breeze * loose;
	// Hacia el cuerpo casi no se mueve: no lo atraviesa.
	move -= NORMAL * min(dot(move, NORMAL), 0.0) * 0.9;
	VERTEX += move;
	v_normal = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_dir = normalize((MODELVIEW_MATRIX * vec4(TANGENT, 0.0)).xyz);
}

void fragment() {
	vec4 hair = texture(strands_tex, UV);
	// De lejos la textura se promedia y el pelo se quedaría en nada: se compensa.
	float lod = max(0.0, log2(max(length(dFdx(UV)), length(dFdy(UV))) * 1024.0));
	ALPHA = clamp(hair.a * (1.0 + lod * 0.45), 0.0, 1.0);
	float strand = mix(1.0, hair.r * 1.35, strand_contrast);
	// Cada mechón, con su tono; las puntas, algo más claras.
	vec3 tone = mix(vec3(0.90, 0.89, 0.88), vec3(1.10, 1.07, 1.03), COLOR.g);
	ALBEDO = hair_color * tone * strand * COLOR.r * mix(0.92, 1.16, UV.y);
	// Siempre hacia fuera, se mire la tira por donde se mire.
	NORMAL = normalize(v_normal);
	ROUGHNESS = 0.7;
	AO = mix(1.0, COLOR.r, 0.5);
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// El pelo deja pasar algo de luz: la sombra no corta en seco.
	float wrap = clamp((ndl + 0.40) / 1.40, 0.0, 1.0);
	// La sombra de un mechón en otro, a medias: entera saca manchas duras en el pelo claro.
	float att = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 1.0, 0.40) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * att * wrap / PI;
	vec3 dir = normalize(v_dir);
	vec3 h = normalize(LIGHT + VIEW);
	float d1 = dot(normalize(dir + NORMAL * 0.10), h);
	float d2 = dot(normalize(dir - NORMAL * 0.18), h);
	float s1 = pow(sqrt(max(0.0, 1.0 - d1 * d1)), 110.0);
	float s2 = pow(sqrt(max(0.0, 1.0 - d2 * d2)), 22.0);
	float vis = smoothstep(-0.1, 0.4, ndl) * ATTENUATION;
	// El brillo se rompe en hebras: el color ya lleva la luz de cada una.
	float strand = dot(ALBEDO, vec3(1.0)) / max(dot(hair_color, vec3(1.0)), 0.001);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * vis * strand * (vec3(s1) * shine + ALBEDO * s2 * shine_tint);
}
