// Peinados macizos de los adultos (Meshy, art/adulto/pelo_meshy.gd): mechones esculpidos con su
// textura de luz en gris, que se tiñe con el color del pelo, y su relieve.
//
// COLOR: r luz, b fase de la brisa, a cuánto se mueve. TANGENT, a lo largo del mechón.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 hair_color : source_color = vec3(0.44, 0.17, 0.09);
uniform sampler2D light_tex : filter_linear_mipmap_anisotropic;
uniform sampler2D relief_tex : hint_normal, filter_linear_mipmap_anisotropic;
uniform float relief = 1.0;
uniform float strand_contrast = 1.0;
uniform float shine = 0.03;
uniform float shine_tint = 0.42;
// Lo que se quedan atrás las puntas, en metros y en el espacio del esqueleto (lo pone AdultModel).
uniform vec3 sway = vec3(0.0);
uniform float breeze = 0.0015;

varying vec3 v_dir;
varying float v_strand;

void vertex() {
	float loose = COLOR.a * COLOR.a;
	vec3 move = sway * (0.75 + 0.5 * COLOR.b) * loose;
	float beat = TIME * 1.1 + COLOR.b * 12.0;
	move += vec3(sin(beat), 0.0, cos(beat * 0.83)) * breeze * loose;
	VERTEX += move;
	v_dir = (MODELVIEW_MATRIX * vec4(CUSTOM0.xyz, 0.0)).xyz;
}

void fragment() {
	float l = texture(light_tex, UV).r;
	float strand = mix(1.0, l / 0.55, strand_contrast);
	// Por dentro, casi sin luz.
	float side = FRONT_FACING ? 1.0 : 0.35;
	ALBEDO = hair_color * pow(strand, 1.4) * COLOR.r * side;
	NORMAL_MAP = texture(relief_tex, UV).xyz;
	NORMAL_MAP_DEPTH = relief;
	ROUGHNESS = 0.7;
	AO = mix(1.0, COLOR.r * side, 0.5);
	v_strand = strand * side;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = clamp((ndl + 0.30) / 1.30, 0.0, 1.0);
	float att = LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 1.0, 0.25) : ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR * att * wrap / PI;
	// Brillo de pelo (Kajiya-Kay), como en los mechones planos.
	vec3 dir = normalize(v_dir - NORMAL * dot(v_dir, NORMAL) + vec3(1e-5));
	vec3 h = normalize(LIGHT + VIEW);
	float d1 = dot(normalize(dir + NORMAL * 0.10), h);
	float d2 = dot(normalize(dir - NORMAL * 0.18), h);
	float s1 = pow(sqrt(max(0.0, 1.0 - d1 * d1)), 90.0);
	float s2 = pow(sqrt(max(0.0, 1.0 - d2 * d2)), 18.0);
	float vis = smoothstep(-0.1, 0.4, ndl) * ATTENUATION;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * vis * v_strand * (vec3(s1) * shine + ALBEDO * s2 * shine_tint);
}
