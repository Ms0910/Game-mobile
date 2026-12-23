// Lo que comparten los shaders que siguen el relieve del mapa. Los datos los pone Terrain.dress().

uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D zones : filter_linear, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 origin;
uniform float cell = 2.0;
uniform float water = 0.35;

float ground_at(vec2 at) {
	vec2 p = clamp((at - origin) / cell, vec2(0.0), vec2(textureSize(heights, 0)) - 1.001);
	ivec2 i = ivec2(floor(p));
	vec2 f = p - vec2(i);
	return mix(mix(texelFetch(heights, i, 0).r, texelFetch(heights, i + ivec2(1, 0), 0).r, f.x),
		mix(texelFetch(heights, i + ivec2(0, 1), 0).r, texelFetch(heights, i + ivec2(1, 1), 0).r, f.x), f.y);
}

// Zona, de 0 a 4.
float zone_at(vec2 at) {
	vec2 size = vec2(textureSize(zones, 0));
	return textureLod(zones, ((at - origin) / cell + 0.5) / size, 0.0).b * 4.0;
}
