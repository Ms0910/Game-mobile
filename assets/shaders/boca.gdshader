// Dientes y lengua de los adultos: se oscurecen hacia el fondo de la boca, adonde no llega la luz.
// COLOR.r = 1 en la lengua.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 mouth_center = vec3(0.0, 1.53, 0.15);
uniform vec3 teeth_color : source_color = vec3(0.80, 0.75, 0.66);
uniform vec3 tongue_color : source_color = vec3(0.56, 0.25, 0.24);

varying float v_deep;
varying float v_tongue;

void vertex() {
	vec3 p = CUSTOM0.xyz - mouth_center;
	v_deep = -(p.z + p.x * p.x * 22.0);
	v_tongue = COLOR.r;
}

void fragment() {
	float light = mix(0.85, 0.10, smoothstep(0.004, 0.034, v_deep));
	ALBEDO = mix(teeth_color, tongue_color, v_tongue) * light;
	ROUGHNESS = mix(0.28, 0.45, v_tongue);
	SPECULAR = 0.5 * light;
}
