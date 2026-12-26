shader_type spatial;
// Suelo del mapa (Terrain). La altura, el camino y las zonas vienen de assets/mapa/; el empedrado de la ciudad se dibuja aquí, medido
// desde su centro (las mismas medidas que en City).

#include "res://assets/shaders/mapa.gdshaderinc"
#include "res://assets/shaders/nubes.gdshaderinc"
// Luz de las lámparas (color, la mitad) y sombra al pie de las cosas (alfa), un punto por metro. Lo pinta Scenery.
uniform sampler2D painted : filter_linear, repeat_disable, hint_default_black;
// Capas: hierba, hojarasca, barro, hojas secas, tierra quemada, roca y camino.
uniform sampler2DArray colors : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray reliefs : filter_linear_mipmap_anisotropic, repeat_enable;
// Adoquín y losas: el alfa del color es la altura.
uniform sampler2D cobble : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cobble_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flags : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D flags_relief : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec2 center = vec2(0.0, -70.0);

varying vec3 world;
varying vec3 up;

// Tono de cada capa, y cuánto pierde de su color propio.
const vec4 TINT[7] = {
	vec4(0.66, 0.74, 0.40, 0.55), vec4(0.62, 0.72, 0.50, 0.25), vec4(0.95, 1.05, 0.85, 0.2), vec4(0.40, 0.38, 0.46, 0.75),
	vec4(0.50, 0.44, 0.44, 0.5), vec4(0.62, 0.62, 0.64, 0.75), vec4(1.95, 1.62, 1.22, 0.74)
};
// Metros que abarcan el adoquín y las losas.
const float COBBLE = 3.0;
const float FLAGS = 3.4;

float high(ivec2 at) {
	return texelFetch(heights, clamp(at, ivec2(0), textureSize(heights, 0) - 1), 0).r;
}

void vertex() {
	vec3 flat_at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	ivec2 at = ivec2(round((flat_at.xz - origin) / cell));
	// VERTEX.y trae lo que baja el faldón.
	VERTEX.y += high(at);
	world = vec3(flat_at.x, VERTEX.y, flat_at.z);
	up = vec3(high(at - ivec2(1, 0)) - high(at + ivec2(1, 0)), 2.0 * cell, high(at - ivec2(0, 1)) - high(at + ivec2(0, 1)));
	NORMAL = normalize(up);
}

// Una capa a dos tamaños mezclados, para que no se vea la repetición; de lejos, a otro mucho mayor. `color`.a: su altura.
void layer(vec2 at, vec2 dx, vec2 dy, int index, float blend, float away, out vec4 color, out vec2 bend) {
	mat2 turned = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80));
	vec2 a = at / 3.2;
	vec2 b = turned * at / 7.3;
	vec3 ca = textureGrad(colors, vec3(a, float(index)), dx / 3.2, dy / 3.2).rgb;
	vec3 cb = textureGrad(colors, vec3(b, float(index)), turned * dx / 7.3, turned * dy / 7.3).rgb;
	vec4 tint = TINT[index];
	color.rgb = mix(ca, cb, blend);
	color.rgb = mix(color.rgb, textureGrad(colors, vec3(b * 0.23, float(index)), turned * dx / 31.0, turned * dy / 31.0).rgb, away * 0.6);
	float grey = dot(color.rgb, vec3(0.3, 0.59, 0.11));
	color.a = clamp(grey * 2.4, 0.0, 1.0);
	color.rgb = mix(color.rgb, vec3(grey), tint.a) * tint.rgb;
	bend = mix(textureGrad(reliefs, vec3(a, float(index)), dx / 3.2, dy / 3.2).xy, textureGrad(reliefs, vec3(b, float(index)), turned * dx / 7.3, turned * dy / 7.3).xy, blend) * 2.0 - 1.0;
}

// Mezcla dos capas: por donde se juntan, asoma lo más alto de cada una.
float over(float k, float low, float top) {
	return smoothstep(0.30, 0.70, k + (top - low) * 0.45 * (1.0 - abs(k * 2.0 - 1.0)));
}

// Hojas caídas, una a una: su color y si hay. De lejos, lo que cubren de media.
vec4 fallen(vec2 at, float many, float wide) {
	vec4 out_leaf = vec4(0.0);
	for (int layer_at = 0; layer_at < 3; layer_at++) {
		vec2 p = at * 6.5 + float(layer_at) * vec2(17.3, 5.9);
		vec2 id = floor(p);
		vec3 dice = fract(sin(vec3(dot(id, vec2(127.1, 311.7)), dot(id, vec2(269.5, 183.3)), dot(id, vec2(419.2, 371.9))) + float(layer_at)) * 43758.5453);
		float turn = dice.x * 6.283;
		vec2 q = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * (p - id - 0.5 - (dice.yz - 0.5) * 0.35);
		float body = abs(q.y) - 0.17 * (1.0 - q.x * q.x * 7.5) * smoothstep(-0.42, 0.0, q.x);
		float there = smoothstep(0.03, -0.03, body) * step(abs(q.x), 0.40) * step(dice.z, many);
		vec3 tone = mix(vec3(0.78, 0.40, 0.04), vec3(0.52, 0.13, 0.015), dice.y) * (0.65 + 0.5 * dice.x) * (1.0 - 0.4 * smoothstep(0.03, 0.0, abs(q.y)));
		out_leaf = mix(out_leaf, vec4(tone, 1.0), there);
	}
	return mix(out_leaf, vec4(0.55, 0.23, 0.025, many * 0.45), smoothstep(0.25, 0.8, wide * 6.5));
}

void fragment() {
	vec3 n = normalize(up);
	vec2 at = world.xz;
	vec2 dx = dFdx(at);
	vec2 dy = dFdy(at);
	float dist = length(VERTEX);
	float away = smoothstep(35.0, 160.0, dist);
	float broad = texture(grain, at / 190.0).r;
	float mid = texture(grain, at / 37.0).r;
	float fine = texture(grain, at / 9.0).r;
	float blend = smoothstep(0.35, 0.65, mid);
	vec4 paint = texture(zones, (at - origin) / cell / vec2(textureSize(zones, 0)) + 0.5 / vec2(textureSize(zones, 0)));

	// Las dos zonas que más pesan ahí.
	vec4 land = shares_at(at);
	float share[5] = {1.0 - land.x - land.y - land.z - land.w, land.x, land.y, land.z, land.w};
	int first = 0;
	int second = 1;
	for (int i = 1; i < 5; i++) {
		if (share[i] > share[first]) {
			second = first;
			first = i;
		} else if (i > 1 && share[i] > share[second]) {
			second = i;
		}
	}
	vec4 color; vec2 bend; vec4 other; vec2 other_bend;
	layer(at, dx, dy, first, blend, away, color, bend);
	float next = share[second] / max(share[first] + share[second], 0.001);
	if (next > 0.04) {
		layer(at, dx, dy, second, blend, away, other, other_bend);
		float k = over(clamp(next + (fine - 0.5) * 0.5, 0.0, 1.0), color.a, other.a);
		color = mix(color, other, k);
		bend = mix(bend, other_bend, k);
	}
	// En el bosque y en el claro la tierra asoma entre la hierba por manchas.
	float bald = smoothstep(0.60, 0.74, mid * 0.55 + fine * 0.45) * (share[0] + share[1]) * 0.85;
	float steep = 1.0 - n.y;
	float rock = smoothstep(0.15, 0.28, steep + (fine - 0.5) * 0.14);
	float road = max(smoothstep(0.22, 0.85, paint.r + (fine - 0.5) * 0.75), bald * 0.7) * (1.0 - rock);
	// Manchas grandes, más claras y más oscuras.
	color.rgb *= 0.58 + 0.55 * broad + 0.32 * mid;
	if (road > 0.01) {
		layer(at, dx, dy, 6, blend, away, other, other_bend);
		float k = over(road, color.a, other.a);
		color.rgb = mix(color.rgb, other.rgb * mix(1.0, 0.55, clamp(land.y + land.z + land.w, 0.0, 1.0)), k);
		bend = mix(bend, other_bend, k);
	}
	// Rodadas y pisadas: el camino, más claro por el centro.
	color.rgb *= 1.0 + 0.25 * road * smoothstep(0.7, 1.0, paint.r);
	float rough = 0.95;
	float shine = 0.2;
	float relief = 0.75;

	// La ciudad.
	vec2 p = at - center;
	float r = length(p);
	if (r < 170.0) {
		vec2 side = abs(p);
		float lane = min(side.x, side.y);
		// Fuera de las puertas, el empedrado se va perdiendo.
		float fray = (fine - 0.5) * 1.6;
		float worn = smoothstep(150.0, 122.0, r + fray * 14.0);
		float street = smoothstep(4.7, 4.3, lane + fray * 0.25) * worn;
		street = max(street, smoothstep(3.8, 3.4, abs(r - 66.0) + fray * 0.25));
		// Entre las casas, a corros.
		float alley = smoothstep(120.0, 112.0, r) * smoothstep(0.38, 0.56, mid * 0.6 + fine * 0.5);
		// Alrededor de la plaza, del todo.
		alley = max(alley, smoothstep(46.0, 40.0, r + fray * 4.0) * 1.12);
		float square = smoothstep(31.4, 30.8, r);
		// En la plaza, losas en anillos, con cenefas de adoquín.
		float band = max(smoothstep(0.55, 0.40, abs(r - 30.2)), max(smoothstep(0.45, 0.30, abs(r - 22.0)), smoothstep(0.45, 0.30, abs(r - 13.0))));
		float spoke = smoothstep(0.030, 0.020, abs(fract(atan(p.y, p.x) / 6.28318 * 16.0) - 0.5) * r / 24.0) * step(13.0, r);
		float slab = square * (1.0 - max(band, spoke));
		// Bordillo de losa a los lados de las calles.
		slab = max(slab, smoothstep(0.30, 0.22, abs(lane - 4.75)) * worn * step(31.0, r) * step(4.2, abs(r - 66.0)));
		slab = max(slab, smoothstep(0.30, 0.22, abs(abs(r - 66.0) - 3.85)) * step(5.0, lane));
		float paved = clamp(max(max(street, alley * 0.9), max(square, slab)), 0.0, 1.0);
		if (paved > 0.01) {
			// Las losas y los adoquines siguen la forma de la calle: en la plaza y en la calle redonda, en círculo.
			vec2 q = at;
#if CURRENT_RENDERER == RENDERER_FORWARD_PLUS
			if (dist < 14.0) {
				vec3 view = normalize(CAMERA_POSITION_WORLD - world);
				vec2 move = view.xz / max(view.y, 0.3) * 0.035 * smoothstep(14.0, 8.0, dist) / 8.0;
				float level = 1.0;
				for (int i = 0; i < 8; i++) {
					float h = slab > 0.5 ? textureGrad(flags, q / FLAGS, dx / FLAGS, dy / FLAGS).a : textureGrad(cobble, q / COBBLE, dx / COBBLE, dy / COBBLE).a;
					if (h >= level) {
						break;
					}
					level -= 0.125;
					q -= move;
				}
			}
#endif
			vec4 stone = textureGrad(cobble, q / COBBLE, dx / COBBLE, dy / COBBLE);
			vec2 lean = textureGrad(cobble_relief, q / COBBLE, dx / COBBLE, dy / COBBLE).xy * 2.0 - 1.0;
			vec4 flag = textureGrad(flags, q / FLAGS, dx / FLAGS, dy / FLAGS);
			stone = mix(stone, flag * vec4(1.06, 1.04, 1.0, 1.0), slab);
			lean = mix(lean, textureGrad(flags_relief, q / FLAGS, dx / FLAGS, dy / FLAGS).xy * 2.0 - 1.0, slab);
			stone.rgb *= 0.72 + 0.36 * broad + 0.24 * fine;
			// Musgo en las juntas, sobre todo al oeste; al sur, hollín y ceniza.
			float west = smoothstep(20.0, 80.0, -p.x) * step(side.y, side.x);
			float south = smoothstep(18.0, 95.0, p.y - side.x * 0.45);
			float moss = smoothstep(0.55, 0.20, stone.a) * smoothstep(0.42, 0.62, mid + west * 0.35);
			stone.rgb = mix(stone.rgb, vec3(0.085, 0.115, 0.035) * (0.7 + 0.8 * fine), moss * 0.8 * (1.0 - south));
			stone.rgb = mix(stone.rgb, vec3(0.045, 0.040, 0.038), south * smoothstep(0.28, 0.66, broad * 0.4 + mid * 0.4 + fine * 0.3) * 0.88);
			// Hojas doradas que caen del Árbol Madre.
			float leaves = 0.0;
			if (r < 52.0) {
				vec4 leaf = fallen(at, smoothstep(50.0, 14.0, r) * smoothstep(0.32, 0.68, texture(grain, at / 6.7 + 0.3).r) * 0.75, max(length(dx), length(dy)));
				leaves = leaf.a;
				stone.rgb = mix(stone.rgb, leaf.rgb, leaves);
			}
			// Charcos.
			float puddle = smoothstep(0.645, 0.70, mid * 0.75 + broad * 0.35 + west * 0.10 - stone.a * 0.10) * (1.0 - leaves) * (1.0 - south) * step(r, 118.0);
			stone.rgb *= mix(1.0, 0.42, puddle);
			lean *= 1.0 - puddle * 0.92;
			float k = over(paved, color.a, stone.a);
			color = mix(color, stone, k);
			bend = mix(bend, lean, k);
			relief = mix(relief, 1.15, k);
			rough = mix(rough, mix(mix(0.92, 0.62, stone.a), 0.06, puddle), k);
			shine = mix(shine, mix(0.4, 0.6, puddle), k);
			rock *= 1.0 - k;
		}
	}

	// La roca, pegada a la pared por el lado que mira.
	if (rock > 0.01) {
		vec2 wall = abs(n.x) > abs(n.z) ? world.zy : world.xy;
		vec2 on = (steep > 0.3 ? wall : at) * 0.5;
		layer(on, dFdx(on), dFdy(on), 5, blend, away, other, other_bend);
		// De lejos, lo que da forma a la pared: vetas inclinadas, grietas que bajan y salientes con su sombra.
		vec2 face = steep > 0.3 ? wall : at;
		vec2 tilt = vec2(face.x + face.y * 0.35, face.y * 0.42 - face.x * 0.16);
		float crag = texture(grain, tilt / 38.0).r * 0.6 + texture(grain, tilt / 11.0 + 0.4).r * 0.4;
		float right = texture(grain, (tilt + vec2(1.1, 0.0)) / 38.0).r * 0.6 + texture(grain, (tilt + vec2(1.1, 0.0)) / 11.0 + 0.4).r * 0.4;
		float above = texture(grain, (tilt + vec2(0.0, 1.1)) / 38.0).r * 0.6 + texture(grain, (tilt + vec2(0.0, 1.1)) / 11.0 + 0.4).r * 0.4;
		float vein = smoothstep(0.045, 0.0, abs(texture(grain, vec2(face.x / 23.0, face.y / 74.0) + 0.7).r - 0.5));
		float ledge = smoothstep(0.35, 0.65, sin(world.y * 0.72 + crag * 9.0) * 0.5 + 0.5);
		other.rgb = mix(other.rgb, vec3(dot(other.rgb, vec3(0.333))) * vec3(1.0, 0.99, 1.02), 0.6);
		other.rgb *= mix(0.55, 1.45, smoothstep(0.36, 0.62, crag)) * (0.80 + 0.30 * ledge) * (1.0 - 0.6 * vein);
		// Musgo y hierba en los rellanos.
		other.rgb = mix(other.rgb, vec3(0.085, 0.105, 0.040), smoothstep(0.52, 0.36, steep) * smoothstep(0.45, 0.62, crag) * 0.75 * (1.0 - land.w) * smoothstep(70.0, 30.0, world.y));
		other_bend += vec2(crag - right, crag - above) * 7.0;
		// Con la luna de refilón, tanto relieve parecería nieve cayendo.
		other_bend *= mix(1.0, 0.35, land.z);
		color.rgb = mix(color.rgb, other.rgb * (0.50 + 0.7 * mid) * mix(vec3(1.0), vec3(0.50, 0.42, 0.42), clamp(land.z * 0.8 + land.w, 0.0, 1.0)), rock);
		bend = mix(bend, other_bend, rock);
	}
	// Las montañas: arboledas que trepan por lo menos empinado y, arriba, nieve.
	float climb = smoothstep(14.0, 34.0, world.y) * (1.0 - land.w);
	float woods = climb * smoothstep(0.52, 0.30, steep) * smoothstep(0.35, 0.55, mid * 0.5 + fine * 0.5 + 0.10);
	color.rgb = mix(color.rgb, vec3(0.040, 0.062, 0.034) * (0.6 + 0.9 * fine), woods * 0.8 * away);
	float snow = smoothstep(70.0, 100.0, world.y + (mid - 0.5) * 30.0) * smoothstep(0.52, 0.30, steep) * (1.0 - land.w);
	color.rgb = mix(color.rgb, vec3(0.70, 0.75, 0.82), snow);

	// Orilla mojada de la ciénaga, y del río.
	float wet = smoothstep(0.2, 0.7, land.y) * smoothstep(water + 0.55, water, world.y);
	color.rgb *= mix(1.0, 0.45, wet);
	vec4 lamp = textureLod(painted, (at - origin) / vec2(textureSize(painted, 0)), 0.0);
	ALBEDO = color.rgb * lamp.a * cloud_shadow(at, TIME);
	ROUGHNESS = mix(rough, 0.30, wet);
	SPECULAR = mix(shine, 0.5, wet);
	vec3 bent = normalize(n + (vec3(1.0, 0.0, 0.0) * bend.x - vec3(0.0, 0.0, 1.0) * bend.y) * relief);
	NORMAL = normalize((VIEW_MATRIX * vec4(bent, 0.0)).xyz);

	// Grietas encendidas en la Tierra Quemada.
	float burning = smoothstep(0.55, 0.95, land.w);
	float crack = abs(texture(grain, at / 46.0 + 0.3).r - 0.5) + (fine - 0.5) * 0.05;
	// De lejos no más fina que un punto de la pantalla, y más tenue.
	float thin = max(0.016, fwidth(crack) * 1.5);
	float hot = smoothstep(thin, 0.0, crack) * (0.016 / thin) * (1.0 - rock) * burning * (1.0 - road) * smoothstep(0.45, 0.62, broad);
	// La lava alumbra lo que tiene al lado.
	float warm = smoothstep(0.11, 0.0, crack) * burning * smoothstep(0.45, 0.62, broad) * (1.0 - rock);
	EMISSION = color.rgb * (lamp.rgb * 2.0 * (0.94 + 0.06 * sin(TIME * 7.0 + at.x * 0.2)) + vec3(1.0, 0.30, 0.07) * warm * warm * 1.8);
	EMISSION += vec3(1.0, 0.22, 0.03) * hot * (1.6 + 0.6 * sin(TIME * 1.3 + at.x * 0.3 + at.y * 0.2));
}
