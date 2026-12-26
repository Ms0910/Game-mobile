shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Niebla baja: varias sábanas que siguen el suelo (o el agua) alrededor de la cámara. VERTEX.y es la altura de cada una.

#include "res://assets/shaders/mapa.gdshaderinc"
uniform vec3 color : source_color = vec3(0.5);
uniform float thickness = 0.4;
uniform float reach = 48.0;
uniform sampler2D depth : hint_depth_texture, repeat_disable, filter_nearest;

varying vec3 world;
varying float dense;
varying float layer;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	layer = VERTEX.y;
	vec4 land = shares_at(at.xz);
	ivec2 i = clamp(ivec2(round((at.xz - origin) / cell)), ivec2(0), textureSize(heights, 0) - 1);
	float floor_at = texelFetch(heights, i, 0).r;
	at.y = (land.y > 0.3 ? max(floor_at, water) : floor_at) + layer;
	world = at;
	vec2 lean = vec2(ground_at(at.xz + vec2(cell, 0.0)) - ground_at(at.xz - vec2(cell, 0.0)), ground_at(at.xz + vec2(0.0, cell)) - ground_at(at.xz - vec2(0.0, cell))) / (2.0 * cell);
	// Entre los muertos; en la ciénaga y el Bosque Viejo, jirones, y en la Tierra Quemada, poco más que humo.
	dense = clamp(land.y * 0.26 + land.z + land.x * 0.45 + land.w * 0.35, 0.0, 1.0);
	// Se queda en lo llano: por las laderas resbala.
	dense *= 1.0 - smoothstep(0.22, 0.60, length(lean));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(at, 1.0);
}

void fragment() {
	float n = texture(grain, world.xz / 34.0 + TIME * vec2(0.010, 0.006) + layer * 0.3).r;
	n = n * 0.6 + texture(grain, world.xz / 13.0 - TIME * vec2(0.012, 0.015) + layer).r * 0.4;
	float away = distance(world, CAMERA_POSITION_WORLD);
	// De canto no se dibuja: en lo alto de las lomas saldrían líneas.
	vec3 up = normalize(cross(dFdx(world), dFdy(world)));
	float facing = abs(dot(up, normalize(CAMERA_POSITION_WORLD - world)));
	// Se funde con lo que toca: si no, cortaría las lápidas y los troncos en línea recta.
	float far = texture(depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	far = far * 2.0 - 1.0;
#endif
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, far, 1.0);
	float gap = VERTEX.z - behind.z / behind.w;
	ALBEDO = color;
	// De lejos se ve casi de canto: más lisa, para que no salgan rayas.
	ALPHA = mix(smoothstep(0.40, 0.72, n), 0.30, smoothstep(12.0, 38.0, away)) * dense * thickness * smoothstep(reach, reach * 0.55, away) * smoothstep(1.5, 6.0, away) * smoothstep(0.015, 0.11, facing) * smoothstep(0.0, 0.7, gap);
}
