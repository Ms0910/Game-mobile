shader_type spatial;
// Faroles, velas, setas y braseros. UV2.x: cuánto brilla cada parte; UV2.y: cuánto le tiembla la luz.

varying float power;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float beat = sin(TIME * 9.0 + at.x * 3.1) * 0.5 + sin(TIME * 14.3 + at.z * 2.3) * 0.5;
	float calm = sin(TIME * 0.9 + at.x + at.z);
	power = UV2.x * (1.0 + 0.16 * beat * UV2.y + 0.18 * calm * (1.0 - UV2.y));
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	SPECULAR = 0.25;
	EMISSION = COLOR.rgb * power;
}
