shader_type spatial;
render_mode cull_disabled;
// Pájaros y cuervos que mueve Birds. INSTANCE_CUSTOM.x: 0 posado, 1 volando; .y: por dónde va el aleteo; .z: cabeceo.
// UV2.x: cuánto se aleja del cuerpo cada punto del ala (con signo). UV2.y: 1 en la cabeza.

varying vec3 tone;

void vertex() {
	float fly = INSTANCE_CUSTOM.x;
	float out_at = abs(UV2.x);
	float angle = sin(INSTANCE_CUSTOM.y) * 0.95 + 0.2;
	// Posado, el ala se pliega hacia atrás pegada al cuerpo.
	vec3 open = vec3(sign(UV2.x) * out_at * cos(angle), VERTEX.y + out_at * sin(angle), VERTEX.z);
	vec3 shut = vec3(sign(UV2.x) * (0.062 + out_at * 0.03), VERTEX.y + 0.02 - out_at * 0.12, VERTEX.z * 0.45 + out_at * 0.50);
	if (UV2.x != 0.0) {
		VERTEX = mix(shut, open, fly);
	}
	// Picotea: baja la cabeza.
	VERTEX.y -= UV2.y * INSTANCE_CUSTOM.z * 0.20 * (1.0 - fly);
	VERTEX.z -= UV2.y * INSTANCE_CUSTOM.z * 0.05;
	tone = COLOR.rgb;
}

void fragment() {
	ALBEDO = tone;
	ROUGHNESS = 0.75;
	SPECULAR = 0.3;
}
