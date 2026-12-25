// Lo que llena la barra de experiencia (ExperienceBar): oro viejo que fluye despacio, con el frente encendido.
shader_type canvas_item;

uniform vec2 size = vec2(680.0, 9.0);
uniform float part = 0.5;
uniform vec3 gold : source_color = vec3(0.86, 0.56, 0.16);
uniform vec3 magic : source_color = vec3(0.44, 0.88, 0.63);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = UV * size;
	vec3 color = vec3(0.030, 0.026, 0.024) * (0.6 + UV.y);
	float left = part * size.x - at.x;
	if (left > 0.0) {
		float flow = noise(vec2(at.x * 0.045 - TIME * 0.5, at.y * 0.22)) * 0.6 + noise(vec2(at.x * 0.12 - TIME * 0.9, at.y * 0.4 + 5.0)) * 0.4;
		color = gold * (0.55 + 0.6 * flow) * (1.25 - 0.75 * UV.y);
		color += vec3(1.0, 0.9, 0.65) * 0.35 * smoothstep(0.22, 0.0, abs(UV.y - 0.26));
		if (part < 0.999) color += magic * exp(-left * 0.16) * 0.9;
	}
	COLOR = vec4(color, 1.0);
}
