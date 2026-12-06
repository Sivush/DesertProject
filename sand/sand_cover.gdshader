// Слой песка над закопанной плиткой: песок как вокруг, плотный в центре и тающий к краям.
// Силуэт шара прячем; намёк — редкие яркие искры цвета шара (не сплошная заливка цветом).
shader_type spatial;

#include "res://sand/sand_common.gdshaderinc"

const float TINT_STRENGTH = 0.06;
const float SPARKLE_SIZE = 14.0;
const float SPARKLE_RARITY = 0.975;
const float SPARKLE_CELLS = 0.45;

uniform float alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec4 gem_color : source_color = vec4(1.0, 0.78, 0.25, 1.0);

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	float d = distance(UV, vec2(0.5)) * 2.0;
	float mask = 1.0 - smoothstep(0.7, 1.0, d);

	vec3 tint = gem_color.rgb;
	float shimmer = 0.5 + 0.5 * sin(TIME * 2.0 + world_pos.x * 1.7 + world_pos.z * 1.3);
	float glow = (1.0 - smoothstep(0.15, 0.55, d)) * TINT_STRENGTH * (0.5 + 0.5 * shimmer);

	vec2 cell = floor(world_pos.xz * SPARKLE_SIZE);
	float can_sparkle = step(1.0 - SPARKLE_CELLS, hash(cell + 7.0));
	float sparkle = can_sparkle * step(SPARKLE_RARITY, sin(TIME * 4.0 + hash(cell) * 6.2832));
	float sparkle_pulse = sparkle * (0.65 + 0.35 * shimmer);

	ALBEDO = mix(sand_albedo(world_pos.xz), tint, glow);
	EMISSION = tint * (glow * 0.06 + sparkle_pulse * 1.0);
	NORMAL = normalize((VIEW_MATRIX * vec4(sand_world_normal(world_pos.xz), 0.0)).xyz);
	ROUGHNESS = mix(0.9, 0.35, sparkle_pulse);
	SPECULAR = 0.12;
	ALPHA = mask * alpha;
}
