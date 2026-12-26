shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Llamas de los braseros, siempre de cara a la cámara.

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying float turn;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	turn = fract(at.x * 0.37 + at.z * 0.71);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - at));
	vec3 p = at + (side * VERTEX.x + vec3(0.0, VERTEX.y + 0.5, 0.0)) * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(p, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float n = texture(grain, vec2(UV.x * 0.22 + turn, UV.y * 0.16 + TIME * 0.42)).r * 0.65 + texture(grain, vec2(UV.x * 0.5 - turn, UV.y * 0.36 + TIME * 0.75)).r * 0.35;
	float x = abs(UV.x * 2.0 - 1.0 + (n - 0.5) * up * 1.3);
	float body = (1.0 - smoothstep(0.0, 0.75 * (1.0 - up * 0.8), x)) * smoothstep(0.0, 0.06, up) * smoothstep(1.0, 0.72, up);
	float heat = clamp(body * 1.5 - up * 1.15 + (n - 0.42) * 1.7, 0.0, 1.0);
	ALBEDO = mix(vec3(0.9, 0.13, 0.02), vec3(1.0, 0.72, 0.28), heat) * smoothstep(0.02, 0.4, heat) * 1.5;
}
