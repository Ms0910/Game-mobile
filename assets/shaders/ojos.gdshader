shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Ojos que miran desde la oscuridad: parpadean, y se apagan cuando uno se acerca.

varying vec3 tone;
varying float open;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float luck = fract(at.x * 0.317 + at.z * 0.713);
	float away = distance(at, CAMERA_POSITION_WORLD);
	// Se esconden un rato y vuelven.
	float out_there = smoothstep(-0.15, 0.1, sin(TIME * (0.16 + 0.12 * luck) + luck * 60.0));
	tone = COLOR.rgb * smoothstep(15.0, 21.0, away) * smoothstep(75.0, 50.0, away) * out_there;
	float blink = fract(TIME * (0.17 + 0.1 * luck) + luck);
	open = smoothstep(0.0, 0.018, abs(blink - 0.5) - 0.006);
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz + vec3(VERTEX.xy * length(MODEL_MATRIX[0].xyz) * vec2(1.0, 0.5), 0.0);
	POSITION = PROJECTION_MATRIX * vec4(seen, 1.0);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * vec2(2.0, 1.0);
	p.x = abs(p.x) - 0.95;
	// Rasgados: más altos por fuera.
	p.y += p.x * 0.35;
	float d = length(p * vec2(1.6, 2.3 / max(open, 0.05)));
	ALBEDO = tone * (smoothstep(0.62, 0.42, d) * 1.4 + 0.35 * pow(max(1.0 - length(p) * 0.95, 0.0), 2.0)) * step(0.05, open);
}
