// Ropa del protagonista adulto (art/adulto/ropa.gd): lino, lana, cuero y vendas.
//
// Todo se proyecta desde la posición en reposo (CUSTOM0), sin costuras y sin moverse sobre la
// tela al animarse. Color de vértice: r = suela, g = metal, b = borde doblado, a = sombra de los
// pliegues. Usa las dos texturas de la piel (art/cara/crear_piel.gd): el grano para el cuero y las
// manchas para el desgaste, la suciedad y las arrugas grandes.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 color : source_color = vec3(0.14, 0.15, 0.17);
// Color de lo gastado (bordes, roces) y de la suciedad que sube desde abajo.
uniform vec3 worn_color : source_color = vec3(0.30, 0.29, 0.28);
uniform vec3 dirt_color : source_color = vec3(0.13, 0.10, 0.075);
uniform vec3 metal_color : source_color = vec3(0.37, 0.39, 0.42);
uniform sampler2D detail_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D stain_tex : filter_linear_mipmap_anisotropic, repeat_enable, hint_default_black;
// 1 cuero (grano y brillo), 0 tela (hilos).
uniform float leather = 0.0;
// Hilos por metro y cuánto se notan.
uniform float threads = 520.0;
uniform float weave = 0.5;
// Arrugas grandes: altura en metros, y cuánto se estiran a lo largo.
uniform float folds = 0.006;
uniform float wear = 0.5;
uniform float dirt = 0.5;
// Vendas: vueltas alrededor del antebrazo, de wrap_a a wrap_b (el lado izquierdo; el otro, igual).
uniform float wraps = 0.0;
uniform vec3 wrap_a = vec3(0.3, 1.1, 0.0);
uniform vec3 wrap_b = vec3(0.45, 0.9, 0.05);

// Muslos, en el espacio del esqueleto: cadera, rodilla, su lado de fuera, y su grosor en cinco alturas
// por 12 direcciones (Ropa.thigh). En thigh_b, w es cuánto se dobla. La tela que quede dentro sale
// hacia el lado del muslo en el que está en reposo. 0 = sin muslos.
uniform float thigh_room = 0.0;
uniform vec4 thigh_a[2];
uniform vec4 thigh_b[2];
uniform vec4 thigh_side[2];
uniform float thigh_size[60];
// Borde de abajo del cinturón, que sujeta la tela.
uniform float belt_y = 10.0;

varying vec3 v_rest;
varying vec3 v_rest_normal;
varying float v_scale;

float thigh_at(float level, vec2 dir) {
	float turn = fract(atan(dir.y, dir.x) / 6.28318 + 1.0) * 12.0;
	int t0 = int(turn) % 12;
	int t1 = (t0 + 1) % 12;
	int k = min(int(level), 3);
	float f = fract(turn);
	return mix(mix(thigh_size[k * 12 + t0], thigh_size[k * 12 + t1], f),
			mix(thigh_size[k * 12 + 12 + t0], thigh_size[k * 12 + 12 + t1], f), level - float(k));
}

void out_of_thigh(int i, vec3 rest, inout vec3 p, inout vec3 n) {
	vec3 axis = thigh_b[i].xyz - thigh_a[i].xyz;
	float len = length(axis);
	axis /= len;
	float s = dot(p - thigh_a[i].xyz, axis);
	// Por encima de la cadera se acaba enseguida.
	float cap = smoothstep(-0.05, 0.0, s) * thigh_b[i].w * smoothstep(0.0, 0.035, belt_y - rest.y);
	if (cap <= 0.0 || s > len) {
		return;
	}
	// Alrededor del muslo: x hacia fuera, y hacia delante.
	vec3 out_dir = normalize(thigh_side[i].xyz - axis * dot(thigh_side[i].xyz, axis));
	vec3 front = cross(axis, out_dir) * (i == 0 ? 1.0 : -1.0);
	vec3 off = p - thigh_a[i].xyz - axis * s;
	vec2 r = vec2(dot(off, out_dir), dot(off, front));
	float level = clamp(s / len, 0.0, 1.0) * 4.0;
	float far = length(r);
	float size = thigh_at(level, r) + thigh_room;
	if (far >= size) {
		return;
	}
	vec2 way = vec2(rest.x * (i == 0 ? 1.0 : -1.0) - thigh_a[0].w, rest.z);
	way = normalize(way / max(length(way), 1e-4) + r / max(far, 1e-4) * 0.5);
	float goal = max(thigh_at(level, way) + thigh_room, far);
	float along = dot(r, way);
	float go = sqrt(max(along * along + goal * goal - far * far, 0.0)) - along;
	go *= cap * smoothstep(0.0, 0.006, size - far);
	vec2 to = r + way * go;
	p += (out_dir * way.x + front * way.y) * go;
	vec3 round_n = normalize(out_dir * to.x + front * to.y);
	n = normalize(mix(n, round_n * (dot(n, round_n) < 0.0 ? -1.0 : 1.0), smoothstep(0.0, 0.03, go) * 0.7));
}

void vertex() {
	if (thigh_room > 0.0) {
		for (int i = 0; i < 2; i++) {
			out_of_thigh(i, CUSTOM0.xyz, VERTEX, NORMAL);
		}
	}
	v_rest = CUSTOM0.xyz;
	v_rest_normal = CUSTOM1.xyz;
	v_scale = length((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
}

float stains(vec3 p, vec3 w, float size, int channel) {
	vec3 s = p / size;
	return dot(w, vec3(texture(stain_tex, s.zy)[channel], texture(stain_tex, s.xz)[channel], texture(stain_tex, s.xy)[channel]));
}

// Normal sin el relieve y cuánto metal, para la luz.
varying vec3 v_soft_normal;
varying float v_metal;

void fragment() {
	vec3 n = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	v_soft_normal = n;
	vec3 w = pow(abs(normalize(v_rest_normal)), vec3(4.0));
	w /= w.x + w.y + w.z;
	vec3 p = v_rest;

	// Altura de la tela en metros: arrugas largas y, según el material, hilos, grano o vendas.
	float broad = stains(p * vec3(1.0, 0.22, 1.0), w, 0.95, 1);
	float height = broad * folds;
	float shade = 1.0;
	float fine = 0.0;
	if (leather > 0.5) {
		vec3 u = p / 0.13;
		fine = dot(w, vec3(texture(detail_tex, u.zy).b, texture(detail_tex, u.xz).b, texture(detail_tex, u.xy).b));
		height += fine * 0.0007;
		shade *= mix(0.72, 1.05, fine);
	} else {
		// Hilos: trama y urdimbre en el plano que mira hacia fuera; de lejos se funden.
		vec2 t = w.x > max(w.y, w.z) ? p.zy : (w.y > w.z ? p.xz : p.xy);
		t *= threads;
		float fade = 1.0 - smoothstep(0.25, 0.9, max(fwidth(t.x), fwidth(t.y)));
		float over = sin(t.x * 3.14159) * sin(t.y * 3.14159);
		shade *= 1.0 + over * weave * 0.35 * fade;
		height += abs(over) * weave * 0.0004 * fade;
	}
	if (wraps > 0.0) {
		vec3 q = vec3(abs(p.x), p.yz);
		vec3 axis = normalize(wrap_b - wrap_a);
		vec3 d = q - wrap_a;
		float along = dot(d, axis);
		vec3 side = normalize(cross(axis, vec3(0.0, 0.0, 1.0)));
		vec3 up = cross(side, axis);
		float turn = atan(dot(d, up), dot(d, side)) / 6.28318;
		float band = along / 0.024 + turn * (p.x < 0.0 ? -1.0 : 1.0) + broad * 0.7;
		float f = fract(band);
		// Cada vuelta monta sobre la anterior: sube poco a poco y cae de golpe en su borde.
		height += (f * 0.0022 - smoothstep(0.90, 1.0, f) * 0.0022) * wraps;
		shade *= mix(1.0, 0.45, wraps * smoothstep(0.86, 0.99, f)) * mix(1.0, 1.12, wraps * smoothstep(0.10, 0.0, f));
		shade *= 0.86 + 0.28 * fract(sin(floor(band) * 12.99) * 43758.5);
	}

	// Relieve con las derivadas de la altura en pantalla (sin tangentes).
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, n);
	vec3 r2 = cross(n, dpx);
	float det = dot(dpx, r1);
	vec2 slope = vec2(dFdx(height), dFdy(height)) * v_scale;
	NORMAL = normalize(abs(det) * n - sign(det) * (slope.x * r1 + slope.y * r2));

	float blotch = stains(p, w, 0.42, 2);
	float speck = stains(p, w, 0.16, 1);
	vec3 base = color * mix(0.90, 1.08, blotch) * shade;
	// Gastado en los bordes y donde roza; sucio hacia abajo.
	float rub = clamp(COLOR.b * 0.75 + smoothstep(0.55, 1.0, speck) * 0.22, 0.0, 1.0) * wear;
	base = mix(base, worn_color, rub);
	float low = 1.0 - smoothstep(0.02, 0.95, p.y + (speck - 0.5) * 0.35);
	base = mix(base, dirt_color, low * dirt);
	base = mix(base, vec3(0.055, 0.045, 0.04), COLOR.r);
	float metal = COLOR.g;
	base = mix(base, metal_color * mix(0.55, 1.1, speck), metal);
	float ao = smoothstep(0.25, 0.95, COLOR.a);
	ALBEDO = base * mix(0.45, 1.0, ao);
	v_metal = metal;
	ROUGHNESS = mix(mix(0.92, 0.58 + 0.25 * (1.0 - fine) + 0.12 * blotch, step(0.5, leather)), 0.45, metal);
	SPECULAR = mix(mix(0.18, 0.42, step(0.5, leather)), 0.6, metal);
	AO = ao;
	AO_LIGHT_AFFECT = 0.25;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	// Con luz rasante, la sombra que se hace la tela a sí misma sale en bandas (la malla tiene
	// pocos triángulos): la luz se apaga un poco antes y no se ven.
	float att = ATTENUATION;
	if (LIGHT_IS_DIRECTIONAL) {
		att *= smoothstep(-0.02, 0.24, dot(v_soft_normal, LIGHT));
	}
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * clamp((ndl + 0.05) / 1.05, 0.0, 1.0) * att * (1.0 - 0.6 * v_metal);
	float shine = mix(70.0, 5.0, ROUGHNESS);
	float spec = pow(max(dot(NORMAL, normalize(LIGHT + VIEW)), 0.0), shine) * (shine + 8.0) / 8.0;
	SPECULAR_LIGHT += LIGHT_COLOR / PI * spec * mix(mix(0.012, 0.045, step(0.5, leather)), 0.30, v_metal)
			* smoothstep(0.0, 0.3, ndl) * att;
}
