shader_type spatial;
render_mode cull_disabled;
uniform sampler2D n_h : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D n_n : repeat_enable, filter_linear_mipmap_anisotropic, hint_normal;
void fragment() {
	vec2 uv = UV * vec2(1.0, 0.35);
	float h = texture(n_h, uv).r;
	float g = texture(n_h, uv * vec2(1.0, 0.4) + 0.37).r;
	vec3 c = mix(vec3(0.035, 0.028, 0.028), vec3(0.10, 0.082, 0.074), smoothstep(0.25, 0.55, h));
	c = mix(c, vec3(0.25, 0.225, 0.21), smoothstep(0.55, 0.85, h) * (0.45 + 0.55 * g));
	c = mix(c, vec3(0.05, 0.075, 0.03), COLOR.g * smoothstep(0.35, 0.65, g) * 0.75);
	c *= mix(1.0, 0.04, COLOR.r);
	ALBEDO = c;
	ROUGHNESS = 0.92;
	NORMAL_MAP = texture(n_n, uv).rgb;
	NORMAL_MAP_DEPTH = 1.6;
}
