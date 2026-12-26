shader_type spatial;
// Las cintas del rayo de la varita (MagicBolt.Strips): siempre de cara a la cámara, con el centro blanco y un halo de color;
// al apagarse, el centro se tiñe.
// Los puntos van en el mundo. NORMAL: hacia dónde va la cinta; COLOR: el del halo; UV.x: metros desde la varita; UV.y: lado
// (0 o 1); UV2: medio ancho (m) y brillo.
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, world_vertex_coords;

// Lo que tapa lo de detrás: solo sumando luz, sobre la hierba clara todo acabaría blanco.
const float COVER = 0.62;
// Hasta dónde ha llegado (m).
uniform float head = 1000.0;
uniform float fade = 1.0;
// Lo que se han movido la varita y el blanco desde que se dibujó, y lo que mide el rayo (m).
uniform vec3 move_from = vec3(0.0);
uniform vec3 move_to = vec3(0.0);
uniform float far = 1.0;

varying float bright;
varying vec3 tint;

void vertex() {
	vec3 way = normalize(NORMAL);
	VERTEX += mix(move_from, move_to, clamp(UV.x / far, 0.0, 1.0));
	vec3 side = cross(way, CAMERA_POSITION_WORLD - VERTEX);
	side = length(side) > 0.0001 ? normalize(side) : vec3(0.0, 1.0, 0.0);
	// Sale en punta del cristal.
	VERTEX += side * (UV.y * 2.0 - 1.0) * UV2.x * mix(0.2, 1.0, smoothstep(0.0, 0.6, UV.x));
	bright = UV2.y;
	tint = pow(COLOR.rgb, vec3(2.2));
}

void fragment() {
	float off = abs(UV.y * 2.0 - 1.0);
	float core = 1.0 - smoothstep(0.03, 0.16, off);
	float halo = pow(max(1.0 - off, 0.0), 2.4);
	float on = bright * fade * (1.0 - smoothstep(head - 0.5, head, UV.x));
	vec3 deep = tint * tint * 1.15;
	ALBEDO = mix(deep * halo, mix(tint, vec3(1.0), 0.85 * sqrt(fade)) * 1.35, core) * on;
	ALPHA = clamp(max(halo * COVER, core) * on, 0.0, 1.0);
}
