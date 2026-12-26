shader_type spatial;
render_mode cull_disabled;
// Hojas, ramas de pino y hierba: láminas recortadas que mueve el viento.
// UV2.x: lo que se mueve; UV2.y: la luz que le llega (menos por dentro de la copa). El tono de cada planta va en COLOR.

uniform sampler2D leaf : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float cut = 0.4;
uniform float sway = 0.12;
// Cuánta luz pasa a través.
uniform float through = 0.35;
// Las hojas fotografiadas de un modelo ya traen su sombra: se aclaran.
uniform float bright = 1.0;
// Las del Árbol Madre: el verde de la lámina se queda en gris y el color lo pone el tono.
uniform float gold = 0.0;
// Si no es 0, encoge hasta desaparecer a esa distancia (la hierba).
uniform float near_only = 0.0;
#include "res://assets/shaders/nubes.gdshaderinc"
// Luz y sombra pintadas en el suelo: solo para la hierba (las mismas que en suelo.gdshader).
uniform sampler2D painted : filter_linear, repeat_disable, hint_default_black;
uniform vec2 origin;

// Lo que queda más cerca de la cámara que esto (m, desde y hasta) se deshace, para no tapar la vista. 0: nunca.
uniform vec2 melt = vec2(3.0, 6.5);

varying vec3 tone;
varying float lit;
varying vec3 lamp;

void vertex() {
	vec3 at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float gust = sin(TIME * 1.1 + at.x * 0.35 + at.z * 0.28) + 0.5 * sin(TIME * 2.7 + at.x * 1.3 + at.z * 0.9);
	if (near_only > 0.0) {
		VERTEX *= smoothstep(near_only, near_only * 0.65, distance(MODEL_MATRIX[3].xyz, CAMERA_POSITION_WORLD));
	}
	VERTEX.x += gust * sway * UV2.x;
	VERTEX.z += gust * sway * 0.6 * UV2.x;
	tone = COLOR.rgb;
	lit = UV2.y * cloud_shadow(at.xz, TIME);
	lamp = vec3(0.0);
	if (near_only > 0.0) {
		vec4 spot = textureLod(painted, (at.xz - origin) / vec2(textureSize(painted, 0)), 0.0);
		lamp = spot.rgb * 2.0;
		lit *= spot.a;
	}
}

void fragment() {
	vec4 t = texture(leaf, UV);
	t.rgb = mix(t.rgb, vec3(dot(t.rgb, vec3(0.35, 0.55, 0.10))) * 1.7, gold) * bright;
	if (melt.y > 0.0) {
		float seen = smoothstep(melt.x, melt.y, -VERTEX.z);
		// Trama de puntos.
		float grid = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (seen <= grid) {
			discard;
		}
	}
	ALBEDO = t.rgb * tone * lit;
	ALPHA = t.a;
	ALPHA_SCISSOR_THRESHOLD = cut;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	EMISSION = t.rgb * tone * lamp * 1.2;
	BACKLIGHT = t.rgb * tone * through * lit;
	// Las dos caras se iluminan igual: así la copa se ve como un volumen y no como cartas.
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
