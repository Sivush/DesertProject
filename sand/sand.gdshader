// Песок пустыни под полем.
shader_type spatial;

#include "res://sand/sand_common.gdshaderinc"

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	ALBEDO = sand_albedo(world_pos.xz);
	// Нормаль задана в мире, а Godot ждёт её относительно камеры: переводим через VIEW_MATRIX
	NORMAL = normalize((VIEW_MATRIX * vec4(sand_world_normal(world_pos.xz), 0.0)).xyz);
	ROUGHNESS = 1.0;
}
