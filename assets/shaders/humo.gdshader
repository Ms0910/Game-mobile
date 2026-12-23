shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Columnas de humo de la Tierra Quemada, de cara a la cámara y torcidas por el viento.

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;

varying float turn;
varying float shown;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	turn = fract(foot.x * 0.171 + foot.z * 0.093);
	vec3 side = normalize(cross(vec3(0.0, 1.0, 0.0), CAMERA_POSITION_WORLD - foot));
	float up = VERTEX.y + 0.5;
	vec3 at = foot + side * VERTEX.x * length(MODEL_MATRIX[0].xyz) * (0.35 + up) + vec3(0.0, up * length(MODEL_MATRIX[1].xyz), 0.0);
	at.xz += vec2(9.0, 5.0) * up * up;
	shown = smoothstep(6.0, 16.0, distance(foot.xz, CAMERA_POSITION_WORLD.xz)) * smoothstep(190.0, 110.0, distance(foot.xz, CAMERA_POSITION_WORLD.xz));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float up = 1.0 - UV.y;
	float n = texture(grain, vec2(UV.x * 0.25 + turn, UV.y * 0.55 + TIME * 0.035)).r * 0.6 + texture(grain, vec2(UV.x * 0.6 - turn, UV.y * 1.2 + TIME * 0.06)).r * 0.4;
	float x = abs(UV.x * 2.0 - 1.0) + (n - 0.5) * 0.9 + 0.55 * (1.0 - smoothstep(0.0, 0.18, up));
	ALBEDO = mix(vec3(0.85, 0.22, 0.05), mix(vec3(0.015), vec3(0.11, 0.055, 0.05), n), smoothstep(0.0, 0.16, up));
	ALPHA = (1.0 - smoothstep(0.25, 0.95, x)) * smoothstep(0.0, 0.10, up) * (1.0 - smoothstep(0.45, 1.0, up)) * smoothstep(0.25, 0.50, n) * 0.92 * shown;
}
