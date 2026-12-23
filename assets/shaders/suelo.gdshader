shader_type spatial;
// Suelo del mapa (Terrain). La altura, el camino y la zona vienen de assets/mapa/.

#include "res://assets/shaders/mapa.gdshaderinc"
#include "res://assets/shaders/nubes.gdshaderinc"
// Luz de las lámparas (color, la mitad) y sombra al pie de las cosas (alfa), un punto por metro. Lo pinta Scenery.
uniform sampler2D painted : filter_linear, repeat_disable, hint_default_black;
// Capas: hierba, hojarasca, barro, hojas secas, tierra quemada, roca y camino.
uniform sampler2DArray colors : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;

varying vec3 world;
varying vec3 up;

// Tono de cada capa, y cuánto pierde de su color propio.
const vec4 TINT[7] = {
	vec4(0.66, 0.74, 0.40, 0.55), vec4(0.62, 0.72, 0.50, 0.25), vec4(0.95, 1.05, 0.85, 0.2), vec4(0.40, 0.38, 0.46, 0.75),
	vec4(0.50, 0.44, 0.44, 0.5), vec4(0.62, 0.62, 0.64, 0.75), vec4(1.05, 0.93, 0.76, 0.62)
};

float high(ivec2 at) {
	return texelFetch(heights, clamp(at, ivec2(0), textureSize(heights, 0) - 1), 0).r;
}

void vertex() {
	vec3 flat_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 at = ivec2(round((flat_at.xz - origin) / cell));
	VERTEX.y = high(at);
	world = vec3(flat_at.x, VERTEX.y, flat_at.z);
	up = vec3(high(at - ivec2(1, 0)) - high(at + ivec2(1, 0)), 2.0 * cell, high(at - ivec2(0, 1)) - high(at + ivec2(0, 1)));
	NORMAL = normalize(up);
}

// Una capa a dos tamaños mezclados, para que no se vea la repetición.
void layer(vec2 at, float index, float blend, out vec3 color, out vec2 bend) {
	vec2 a = at / 3.2;
	vec2 b = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * at / 7.3;
	vec4 tint = TINT[int(index)];
	color = mix(texture(colors, vec3(a, index)).rgb, texture(colors, vec3(b, index)).rgb, blend);
	color = mix(color, vec3(dot(color, vec3(0.3, 0.59, 0.11))), tint.a) * tint.rgb;
	bend = mix(texture(reliefs, vec3(a, index)).xy, texture(reliefs, vec3(b, index)).xy, blend) * 2.0 - 1.0;
}

void fragment() {
	vec3 n = normalize(up);
	vec2 at = world.xz;
	float broad = texture(grain, at / 190.0).r;
	float mid = texture(grain, at / 37.0).r;
	float fine = texture(grain, at / 9.0).r;
	float blend = smoothstep(0.35, 0.65, mid);
	vec4 paint = texture(zones, (at - origin) / cell / vec2(textureSize(zones, 0)) + 0.5 / vec2(textureSize(zones, 0)));
	float zone = paint.b * 4.0;
	float first = clamp(floor(zone), 0.0, 3.0);
	float next = smoothstep(0.25, 0.75, zone - first + (fine - 0.5) * 0.7);

	vec3 color; vec2 bend; vec3 other; vec2 other_bend;
	layer(at, first, blend, color, bend);
	layer(at, first + 1.0, blend, other, other_bend);
	color = mix(color, other, next);
	bend = mix(bend, other_bend, next);
	// Manchas grandes, más claras y más oscuras.
	color *= 0.62 + 0.5 * broad + 0.28 * mid;

	float steep = 1.0 - n.y;
	float rock = smoothstep(0.17, 0.30, steep + (fine - 0.5) * 0.12);
	float road = smoothstep(0.35, 0.65, paint.r + (fine - 0.5) * 0.55) * (1.0 - rock);
	layer(at, 6.0, blend, other, other_bend);
	color = mix(color, other * mix(1.0, 0.55, smoothstep(1.2, 3.0, zone)), road);
	bend = mix(bend, other_bend, road);
	// Rodadas y pisadas: el camino, más claro por el centro.
	color *= 1.0 + 0.25 * road * smoothstep(0.7, 1.0, paint.r);
	// La roca, pegada a la pared por el lado que mira.
	vec2 wall = abs(n.x) > abs(n.z) ? world.zy : world.xy;
	layer(mix(at, wall, step(0.3, steep)) * 0.5, 5.0, blend, other, other_bend);
	color = mix(color, other * (0.55 + 0.6 * mid) * mix(1.0, 0.45, smoothstep(2.0, 4.0, zone)), rock);
	bend = mix(bend, other_bend, rock);

	// Orilla mojada de la ciénaga.
	float swamp = clamp(1.6 - abs(zone - 2.0) * 1.6, 0.0, 1.0);
	float wet = swamp * smoothstep(water + 0.55, water, world.y);
	color *= mix(1.0, 0.45, wet);
	vec4 lamp = textureLod(painted, (at - origin) / vec2(textureSize(painted, 0)), 0.0);
	ALBEDO = color * lamp.a * cloud_shadow(at, TIME);
	ROUGHNESS = mix(0.95, 0.35, wet);
	SPECULAR = mix(0.2, 0.5, wet);
	vec3 bent = normalize(n + (vec3(1.0, 0.0, 0.0) * bend.x - vec3(0.0, 0.0, 1.0) * bend.y) * 0.75);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);

	// Grietas encendidas en la Tierra Quemada.
	float crack = abs(texture(grain, at / 46.0 + 0.3).r - 0.5) + (fine - 0.5) * 0.05;
	// De lejos no más fina que un punto de la pantalla, y más tenue.
	float thin = max(0.016, fwidth(crack) * 1.5);
	float hot = smoothstep(thin, 0.0, crack) * (0.016 / thin) * (1.0 - rock) * smoothstep(3.55, 3.95, zone) * (1.0 - road) * smoothstep(0.45, 0.62, broad);
	// La lava alumbra lo que tiene al lado.
	float warm = smoothstep(0.11, 0.0, crack) * smoothstep(3.55, 3.95, zone) * smoothstep(0.45, 0.62, broad) * (1.0 - rock);
	EMISSION = color * (lamp.rgb * 2.0 * (0.94 + 0.06 * sin(TIME * 7.0 + at.x * 0.2)) + vec3(1.0, 0.30, 0.07) * warm * warm * 1.8);
	EMISSION += vec3(1.0, 0.22, 0.03) * hot * (1.6 + 0.6 * sin(TIME * 1.3 + at.x * 0.3 + at.y * 0.2));
}
