// Lo que comparten los shaders que siguen el relieve del mapa. Los datos los pone Terrain.dress().

uniform sampler2D heights : filter_nearest, repeat_disable;
uniform sampler2D zones : filter_linear, repeat_disable;
uniform sampler2D shares : filter_linear, repeat_disable;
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

// Cuánto hay ahí de la zona 1, la 2, la 3 y la 4; lo que falta hasta 1 es de la 0.
vec4 shares_at(vec2 at) {
	return textureLod(shares, ((at - origin) / cell + 0.5) / vec2(textureSize(shares, 0)), 0.0);
}

float share_at(vec2 at, float zone) {
	vec4 all = shares_at(at);
	return zone < 0.5 ? 1.0 - all.x - all.y - all.z - all.w : (zone < 1.5 ? all.x : (zone < 2.5 ? all.y : (zone < 3.5 ? all.z : all.w)));
}
