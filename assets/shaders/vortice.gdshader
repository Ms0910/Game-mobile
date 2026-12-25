shader_type spatial;
// El remolino del Vórtice umbrío, tumbado: brazos que giran y caen hacia un hueco negro. UV: de -1 a 1, desde el centro.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(0.71, 0.48, 1.0);
uniform float open : hint_range(0.0, 1.0) = 1.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float arms = 4.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	vec2 p = UV / max(open, 0.02);
	float r = length(p);
	float angle = atan(p.y, p.x) + log(max(r, 0.01)) * 2.6 + TIME * 4.2;
	vec2 round = vec2(cos(angle), sin(angle));
	float smoke = noise(round * 2.4 + vec2(r * 5.0 + TIME * 1.8, 0.0)) * 0.65 + noise(round * 5.5 + vec2(0.0, r * 11.0 + TIME * 3.0)) * 0.35;
	float arm = pow(0.5 + 0.5 * sin(angle * arms), 2.2) * (0.45 + smoke * 0.9);
	float edge = 1.0 - smoothstep(0.55, 1.0, r + (smoke - 0.5) * 0.30);
	float heart = 1.0 - smoothstep(0.10, 0.30, r);
	float ring = exp(-pow((r - 0.27) * 11.0, 2.0));
	float light = clamp((arm * (1.0 - heart) + ring * 0.8) * edge, 0.0, 1.0) * fade;
	// La sombra que tapa el suelo, más negra hacia el centro.
	float dark = clamp(edge * mix(0.45, 0.80, smoke) + heart, 0.0, 1.0) * fade;
	ALBEDO = mix(tint * tint, mix(tint, vec3(1.0), 0.45) * 1.2, light * light) * light;
	ALPHA = clamp(dark * 0.86, 0.0, 1.0);
}
