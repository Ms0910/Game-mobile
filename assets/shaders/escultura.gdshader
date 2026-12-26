shader_type spatial;
// Esculturas escaneadas (art/libres): el relieve y los rincones vienen del escaneo; la piedra, el musgo y los churretes se pintan aquí.

uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic;
uniform vec3 tint : source_color = vec3(0.80, 0.81, 0.84);
uniform float moss = 0.5;

varying vec3 spot;
varying vec3 side;

void vertex() {
	// A la escala de la escultura en el mundo.
	float size = length(MODEL_MATRIX[0].xyz);
	spot = VERTEX * size;
	side = NORMAL;
}

vec3 rock(vec3 p, vec3 w) {
	return texture(stone, p.zy).rgb * w.x + texture(stone, p.xz).rgb * w.y + texture(stone, p.xy).rgb * w.z;
}

float spotty(vec3 p, vec3 w) {
	return texture(grain, p.zy).r * w.x + texture(grain, p.xz).r * w.y + texture(grain, p.xy).r * w.z;
}

void fragment() {
	vec3 w = pow(abs(normalize(side)), vec3(4.0));
	w /= w.x + w.y + w.z;
	float cave = texture(orm, UV).r;
	vec3 t = rock(spot * 0.45, w);
	float grey = dot(t, vec3(0.3, 0.59, 0.11));
	vec3 color = tint * (0.42 + 1.1 * grey);
	// Los rincones guardan mugre; por los costados chorrea el agua.
	float drip = spotty(spot * vec3(1.9, 0.16, 1.9), w);
	color *= mix(0.30, 1.0, smoothstep(0.25, 0.95, cave)) * mix(1.0, 0.55, smoothstep(0.50, 0.72, drip) * (1.0 - w.y));
	vec3 n = normalize(NORMAL);
	NORMAL_MAP = texture(relief, UV).rgb;
	float up = dot((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz, vec3(0.0, 1.0, 0.0));
	float blot = spotty(spot * 0.31, w) * 0.65 + spotty(spot * 1.7, w) * 0.35;
	float green = moss * smoothstep(0.42, 0.62, blot + 0.22 * up + 0.14 * (1.0 - cave));
	color = mix(color, vec3(0.105, 0.125, 0.055) * (0.6 + grey), green);
	ALBEDO = color;
	AO = cave;
	AO_LIGHT_AFFECT = 0.35;
	ROUGHNESS = mix(0.72, 0.95, green);
	SPECULAR = 0.35;
}
