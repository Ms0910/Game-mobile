// Sombra de las nubes que pasan. `shade` es cuánto oscurecen; lo pone Atmosphere según la zona.

uniform sampler2D cloud_map : filter_linear_mipmap, repeat_enable;
uniform float shade = 0.0;

float cloud_shadow(vec2 at, float time) {
	vec2 p = (at + time * vec2(2.6, 1.4)) / 210.0;
	float n = textureLod(cloud_map, p, 0.0).r * 0.75 + textureLod(cloud_map, p * 2.7 + 0.4, 0.0).r * 0.25;
	return 1.0 - shade * smoothstep(0.48, 0.62, n);
}
