// Ala de polilla: la malla es un rectángulo; la forma, el dibujo (ojos, bandas y nervios) y el polvo que brilla, aquí.
shader_type spatial;
render_mode cull_disabled;

uniform bool hind = false;
uniform vec3 base : source_color = vec3(0.62, 0.48, 0.34);
uniform vec3 dark : source_color = vec3(0.17, 0.10, 0.12);
uniform vec3 pale : source_color = vec3(0.93, 0.85, 0.68);
uniform vec3 glow : source_color = vec3(0.55, 0.85, 1.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Hasta dónde llega el ala en cada dirección desde la raíz (0 a 1).
float reach(float a) {
	float r = hind ? 0.62 + 0.36 * pow(sin(clamp(a * 0.75 + 0.35, 0.0, 3.14)), 1.5) : 0.55 + 0.45 * pow(max(cos(a - 0.55), 0.0), 2.2);
	// Redondeada junto al cuerpo y por el lado de la otra ala.
	r *= mix(0.55, 1.0, smoothstep(0.0, 0.34, a)) * mix(0.72, 1.0, smoothstep(1.571, 1.25, a));
	return r * (1.0 - 0.022 * sin(a * (hind ? 26.0 : 20.0)));
}

void fragment() {
	// La raíz, en la esquina de abajo por dentro (delantera) o de arriba por dentro (trasera).
	vec2 p = hind ? vec2(UV.x, UV.y) : vec2(UV.x, 1.0 - UV.y);
	float a = atan(p.y, p.x);
	float d = length(p) / reach(a);
	if (d > 1.0) discard;
	float dust = noise(p * 90.0) * 0.5 + noise(p * 34.0) * 0.5;
	vec3 color = mix(dark, base, smoothstep(0.0, 0.35, d)) * (0.8 + 0.4 * dust);
	// Bandas y borde.
	float wavy = d + 0.03 * sin(a * 17.0);
	color = mix(color, dark, smoothstep(0.05, 0.0, abs(wavy - 0.44)) * 0.8);
	color = mix(color, pale, smoothstep(0.035, 0.0, abs(wavy - 0.51)) * 0.85);
	color = mix(color, dark, smoothstep(0.84, 0.95, d) * 0.9);
	color = mix(color, pale, smoothstep(0.03, 0.0, abs(wavy - 0.89)) * 0.6);
	// Nervios.
	color *= 1.0 - 0.35 * smoothstep(0.06, 0.0, abs(fract(a * 6.5) - 0.5)) * smoothstep(0.1, 0.3, d);
	// El ojo.
	float eye = distance(p, hind ? vec2(0.36, 0.46) : vec2(0.46, 0.40));
	float ring = smoothstep(0.125, 0.115, eye);
	color = mix(color, pale, ring);
	color = mix(color, dark, smoothstep(0.098, 0.09, eye));
	float iris = smoothstep(0.068, 0.055, eye);
	color = mix(color, glow, iris * 0.8);
	color = mix(color, dark, smoothstep(0.03, 0.022, eye));
	vec3 n = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = n;
	float beat = 0.7 + 0.3 * sin(TIME * 1.6);
	float spark = step(0.985, hash(floor(p * 120.0))) * (0.5 + 0.5 * sin(TIME * 3.0 + hash(floor(p * 120.0) + 2.0) * 40.0));
	ALBEDO = color;
	ROUGHNESS = 0.9;
	EMISSION = glow * (iris * (1.0 - smoothstep(0.03, 0.022, eye)) * 0.9 * beat + spark * 0.9 + smoothstep(0.9, 1.0, d) * 0.12);
	BACKLIGHT = color * 0.5;
}
