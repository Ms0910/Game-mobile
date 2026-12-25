// Retrato redondo del personaje, junto a su vida: recorta la imagen en círculo y le pone un aro de bronce.
shader_type canvas_item;

uniform vec3 metal : source_color = vec3(0.55, 0.43, 0.26);
uniform vec3 back : source_color = vec3(0.16, 0.19, 0.20);
// Dónde empieza el aro (parte del radio).
uniform float ring = 0.86;
// Con poca vida (1), la cara se pone roja.
uniform float hurt = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	vec4 face = texture(TEXTURE, (p / ring) * 0.5 + 0.5);
	vec3 color = mix(back * (1.15 - 0.8 * r), face.rgb, face.a);
	color = mix(color, vec3(dot(color, vec3(0.4))) * vec3(1.5, 0.28, 0.22), hurt * 0.65);
	color *= mix(1.0, 0.35, smoothstep(ring - 0.14, ring, r));
	if (r > ring) {
		float t = (r - ring) / (1.0 - ring);
		float light = dot(p / r * -cos(t * PI), vec2(-0.5, -0.86));
		color = metal * (0.62 + 0.55 * light) * mix(0.3, 1.0, smoothstep(0.0, 0.16, t)) * mix(0.3, 1.0, smoothstep(1.0, 0.86, t));
		color += vec3(1.0, 0.86, 0.6) * pow(max(light, 0.0), 5.0) * 0.28;
	}
	float soft = fwidth(r);
	COLOR = vec4(color, 1.0 - smoothstep(1.0 - soft * 1.5, 1.0, r));
}
