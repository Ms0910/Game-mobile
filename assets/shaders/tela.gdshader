shader_type spatial;
render_mode cull_disabled;
// Telas, hiedra, flores y paja de la ciudad: el color va en COLOR y la trama la pone aquí. Los estandartes se mecen.

uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform float straw = 0.0;
// En OpenGL no caben tantas piezas con lo suyo propio: ahí Buildings reparte materiales.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
uniform float burnt = 0.0;
#else
instance uniform float burnt : instance_index(0) = 0.0;
#endif

varying vec3 world;
varying vec3 tone;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Los tonos se eligen como se ven en pantalla.
	tone = pow(COLOR.rgb, vec3(2.2));
	float gust = sin(TIME * 1.4 + world.x * 0.7 + world.y * 1.3) * 0.6 + sin(TIME * 3.1 + world.z * 1.1 + world.y * 2.0) * 0.3;
	VERTEX += NORMAL * gust * 0.022 * (1.0 - straw);
}

void fragment() {
	float n = texture(grain, UV * mix(0.7, 0.25, straw)).r;
	float weave = texture(grain, UV * mix(vec2(9.0), vec2(14.0, 1.2), straw)).r;
	float soot = burnt * smoothstep(0.35, 0.6, texture(grain, world.xz / 7.0 + world.y / 6.0).r + 0.15);
	ALBEDO = mix(tone * (0.62 + 0.5 * n + 0.35 * (weave - 0.5)), vec3(0.02), soot);
	ROUGHNESS = 0.95;
	SPECULAR = 0.12;
	BACKLIGHT = tone * 0.22 * (1.0 - soot);
}
