shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
// Ánimas: se ven por el canto y se deshacen hacia los pies. Flotan, y cuando alguien se acerca se desvanecen. COLOR.a = 0: la llama de su vela.

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 color : source_color = vec3(0.42, 0.66, 1.0);
uniform float strength = 1.0;
// Quien anda cerca, y desde dónde empiezan a borrarse (m).
uniform vec3 walker = vec3(0.0, -999.0, 0.0);
uniform vec2 shy = vec2(1.2, 4.0);
uniform vec2 seen = vec2(75.0, 110.0);

varying vec3 body;
varying float flame;
varying float fade;
varying float dice;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	dice = fract(sin(dot(floor(root.xz * 0.0 + INSTANCE_CUSTOM.xy * 97.0), vec2(12.99, 78.23))) * 437.5);
	body = VERTEX;
	flame = 1.0 - COLOR.a;
	float t = TIME * 0.9 + dice * 6.28;
	VERTEX.y += 0.05 * sin(t);
	// El paño ondea más cuanto más abajo.
	float low = smoothstep(1.3, 0.0, body.y) * (1.0 - flame);
	VERTEX.x += low * 0.07 * sin(t * 1.7 + body.y * 4.0);
	VERTEX.z -= low * 0.10 * (0.6 + 0.4 * sin(t * 1.3 + body.y * 3.0));
	fade = smoothstep(shy.x, shy.y, distance(root, walker)) * smoothstep(seen.y, seen.x, distance(root, CAMERA_POSITION_WORLD)) * smoothstep(1.0, 3.0, distance(root + vec3(0.0, 1.2, 0.0), CAMERA_POSITION_WORLD));
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.7);
	float veil = texture(grain, vec2(body.x + body.z, body.y - TIME * 0.12) * 0.42 + dice).r;
	float up = smoothstep(0.0, 1.15, body.y + (veil - 0.5) * 0.7);
	vec3 ghost = mix(color, vec3(0.80, 0.92, 1.0), rim * 0.5) * (0.07 + 0.75 * rim) * (0.45 + 0.9 * veil) * up;
	float flicker = 0.85 + 0.15 * sin(TIME * 11.0 + dice * 40.0) * sin(TIME * 7.3 + dice * 11.0);
	ALBEDO = mix(ghost * strength, vec3(1.0, 0.62, 0.26) * 2.6 * flicker, step(0.5, flame)) * fade;
}
