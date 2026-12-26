shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Rayos de sol (o de luna) entre los árboles: láminas a lo largo de la luz que giran para verse siempre de cara.

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 to_light = vec3(0.0, 1.0, 0.0);

varying vec3 tone;
varying float turn;

void vertex() {
	vec3 foot = MODEL_MATRIX[3].xyz;
	float wide = length(MODEL_MATRIX[0].xyz);
	float tall = length(MODEL_MATRIX[1].xyz);
	turn = fract(foot.x * 0.13 + foot.z * 0.29);
	vec3 side = normalize(cross(to_light, CAMERA_POSITION_WORLD - foot));
	vec3 at = foot + to_light * (VERTEX.y + 0.5) * tall + side * VERTEX.x * wide;
	float away = distance(foot.xz, CAMERA_POSITION_WORLD.xz);
	tone = COLOR.rgb * smoothstep(75.0, 40.0, away) * smoothstep(3.0, 9.0, away);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float across = abs(UV.x * 2.0 - 1.0);
	float up = 1.0 - UV.y;
	float streak = 0.55 + 0.9 * (texture(grain, vec2(UV.x * 0.35 + turn, turn + TIME * 0.012)).r - 0.3);
	ALBEDO = tone * pow(max(1.0 - across, 0.0), 1.6) * smoothstep(0.0, 0.22, up) * smoothstep(1.0, 0.45, up) * streak;
}
