// Слой песка над закопанной плиткой: тот же песок, что и вокруг, плотный в центре и тающий к краям.
// В середине слоя песок отливает золотом и поблёскивает: так видно, что здесь что-то закопано.
shader_type spatial;

#include "res://sand/sand_common.gdshaderinc"

// ---------- НАСТРОЙКИ ЗОЛОТА ----------
const vec3 GOLD_COLOR = vec3(1.0, 0.78, 0.25);
const float GOLD_STRENGTH = 0.45;  // насколько сильно песок окрашен в золото (0 = совсем нет)
const float SPARKLE_SIZE = 12.0;  // искорок на единицу мира: больше = искорки мельче
const float SPARKLE_RARITY = 0.99;  // ближе к 1 = искорки реже и короче
const float SPARKLE_CELLS = 0.45;  // какая доля клеток вообще умеет вспыхивать (0..1)

uniform float alpha : hint_range(0.0, 1.0) = 1.0;  // плотность слоя: 0 = песка нет, 1 = плитку не видно

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Случайное число 0..1 для клетки: одна и та же клетка всегда даёт одно и то же число
float hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
}

void fragment() {
	// Расстояние от центра квадрата: 0 в центре, 1 на краю. Плитка заканчивается примерно на 0.67
	float d = distance(UV, vec2(0.5)) * 2.0;
	float mask = 1.0 - smoothstep(0.7, 1.0, d);

	// Золото только в середине слоя и медленно переливается волной
	float shimmer = 0.5 + 0.5 * sin(TIME * 2.0 + world_pos.x * 1.7 + world_pos.z * 1.3);
	float gold = (1.0 - smoothstep(0.2, 0.75, d)) * GOLD_STRENGTH * (0.6 + 0.4 * shimmer);

	// Искорки: поле делится на крошечные клетки, и каждая вспыхивает в свой случайный момент
	vec2 cell = floor(world_pos.xz * SPARKLE_SIZE);
	float can_sparkle = step(1.0 - SPARKLE_CELLS, hash(cell + 7.0));
	float sparkle = can_sparkle * step(SPARKLE_RARITY, sin(TIME * 3.0 + hash(cell) * 6.2832));

	ALBEDO = mix(sand_albedo(world_pos.xz), GOLD_COLOR, gold);
	EMISSION = GOLD_COLOR * (gold * 0.3 * shimmer + sparkle * gold * 3.0);
	// Нормаль как у песка вокруг (даже если плитка под слоем наклонена), иначе свет на слое будет другим
	NORMAL = normalize((VIEW_MATRIX * vec4(sand_world_normal(world_pos.xz), 0.0)).xyz);
	ROUGHNESS = mix(1.0, 0.4, gold);
	ALPHA = mask * alpha;
}
