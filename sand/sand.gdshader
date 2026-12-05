// Песок пустыни под полем — мягкий, светлый, «пушистый».
shader_type spatial;

#include "res://sand/sand_common.gdshaderinc"

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = sand_albedo(world_pos.xz);
	NORMAL = normalize((VIEW_MATRIX * vec4(sand_world_normal(world_pos.xz), 0.0)).xyz);
	// Не глина: чуть меньше roughness — мягкий рассеянный свет по песчинкам
	ROUGHNESS = 0.92;
	SPECULAR = 0.12;
}
