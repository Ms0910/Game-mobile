shader_type spatial;
// Lo macizo que viene de Meshy: rocas, setas, faroles, el puente y los troncos. El tono de cada copia va en COLOR; su alfa es
// cuánto color conserva (0: ceniza).
// En la hoguera, `power` es lo encendidas que están las brasas.

uniform sampler2D color : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Rugosidad en el verde y metal en el azul.
uniform sampler2D orm : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float bright = 1.0;
uniform float metal = 0.0;
// Lo que brilla: 0, nada; 1, los cristales claros de donde UV2.x es 1 (el farol); 2, lo turquesa (las setas); 3, lo rojo
// (las brasas). Del tono de COLOR.
uniform int glow = 0;
uniform float power = 1.0;
// Lo que queda más cerca de la cámara que esto (m, desde y hasta) se deshace, para no tapar la vista. 0: nunca.
uniform vec2 melt = vec2(0.0);

varying vec4 tone;
varying float beat;
varying float pane;

void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	tone = COLOR;
	pane = UV2.x;
	beat = 1.0;
	if (glow == 1) {
		beat += 0.08 * sin(TIME * 9.0 + at.x * 3.1) + 0.08 * sin(TIME * 14.3 + at.z * 2.3);
	} else if (glow == 2) {
		beat += 0.18 * sin(TIME * 0.9 + at.x + at.z);
	}
}

void fragment() {
	if (melt.y > 0.0) {
		float seen = smoothstep(melt.x, melt.y, -VERTEX.z);
		float grid = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
		if (seen <= grid) {
			discard;
		}
	}
	vec3 t = texture(color, UV).rgb * bright;
	float grey = dot(t, vec3(0.3, 0.59, 0.11));
	vec4 m = texture(orm, UV);
	ROUGHNESS = m.g;
	METALLIC = m.b * metal;
	SPECULAR = 0.25;
	NORMAL_MAP = texture(relief, UV).rgb;
	if (glow == 1) {
		float lit = pane * smoothstep(0.30, 0.50, grey);
		ALBEDO = t * mix(vec3(1.0), tone.rgb, lit);
		EMISSION = tone.rgb * lit * power * beat;
	} else if (glow == 2) {
		float lit = smoothstep(0.02, 0.10, t.b - t.r);
		grey = grey * grey * 1.3;
		ALBEDO = mix(t * 0.75, grey * tone.rgb, lit);
		EMISSION = grey * tone.rgb * lit * power * beat;
	} else if (glow == 3) {
		float lit = smoothstep(0.03, 0.14, t.r - t.b);
		ALBEDO = mix(t, vec3(grey * 0.35), lit);
		EMISSION = t * lit * power;
	} else {
		ALBEDO = mix(vec3(grey), t, tone.a) * tone.rgb;
	}
}
