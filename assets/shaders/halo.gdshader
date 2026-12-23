shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Resplandor alrededor de cada luz: se ve desde lejos entre la niebla y guía por el camino.

uniform float far = 190.0;

varying vec3 tone;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float away = distance(at, CAMERA_POSITION_WORLD);
	float beat = 1.0 + 0.07 * sin(TIME * 9.0 + at.x * 3.1) + 0.05 * sin(TIME * 14.3 + at.z * 2.3);
	// De lejos no se queda en un punto.
	float size = length(MODEL_MATRIX[0].xyz) * (1.0 + away * 0.012) * beat;
	tone = COLOR.rgb * smoothstep(far, far * 0.5, away) * smoothstep(0.6, 3.0, away);
	vec3 seen = (VIEW_MATRIX * vec4(at, 1.0)).xyz;
	// Algo hacia la cámara, para no quedar cortado por el farol.
	seen *= 1.0 - 0.25 / max(away, 1.0);
	POSITION = PROJECTION_MATRIX * vec4(seen + vec3(VERTEX.xy * size, 0.0), 1.0);
}

void fragment() {
	float soft = max(1.0 - length(UV * 2.0 - 1.0), 0.0);
	ALBEDO = tone * (soft * soft * 0.5 + pow(soft, 7.0) * 0.9);
}
