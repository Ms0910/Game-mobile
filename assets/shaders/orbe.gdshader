shader_type spatial;
// Bola de magia que hierve: el orbe de brasa, sus llamaradas al estallar, las estrellas que caen y el corazón del vórtice.
render_mode unshaded, blend_premul_alpha, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

// El borde, y lo más caliente.
uniform vec3 tint : source_color = vec3(1.0, 0.35, 0.08);
uniform vec3 hot : source_color = vec3(1.0, 0.9, 0.55);
// De 0 a 1: se deshace.
uniform float burnt : hint_range(0.0, 1.0) = 0.0;
// 1: por dentro es un hueco negro, y solo se enciende el borde.
uniform float hollow : hint_range(0.0, 1.0) = 0.0;
uniform float grain = 2.6;
uniform float boil = 0.16;
uniform float dice = 0.0;

varying vec3 spot;

float hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash(i), hash(i + vec3(1, 0, 0)), f.x), mix(hash(i + vec3(0, 1, 0)), hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash(i + vec3(0, 0, 1)), hash(i + vec3(1, 0, 1)), f.x), mix(hash(i + vec3(0, 1, 1)), hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float clouds(vec3 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 3.7) * 0.30 + noise(p * 4.3 + 9.1) * 0.15;
}

void vertex() {
	spot = normalize(VERTEX) * grain + dice * 31.0;
	VERTEX += NORMAL * (clouds(spot + vec3(0.0, -TIME * 1.7, 0.0)) - 0.45) * boil * 2.0 * length(VERTEX);
}

void fragment() {
	float n = clouds(spot * 1.6 + vec3(0.0, -TIME * 2.3, TIME * 0.4));
	float face = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float body = smoothstep(burnt * 1.15 - 0.22, burnt * 1.15 + 0.02, n) * smoothstep(0.0, 0.35, face);
	float heat = clamp(face * 0.75 + (n - 0.5) * 1.8 - burnt * 0.7, 0.0, 1.0);
	vec3 fire = mix(tint * 0.75, hot * 1.35, heat * heat);
	// El hueco: negro dentro y un aro encendido fuera.
	float rim = pow(1.0 - face, 2.0) * smoothstep(0.0, 0.18, face) * 3.0 + smoothstep(0.55, 0.8, n) * 0.25;
	vec3 hole = tint * rim * 1.4;
	ALBEDO = mix(fire, hole, hollow) * body;
	ALPHA = body * mix(mix(0.55, 0.95, heat), 0.96, hollow);
}
