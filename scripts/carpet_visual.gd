extends Node3D
## Основной ковёр FPV: волновой magic_carpet + albedo PNG с альфой.
## Пилот за низом экрана; шары — front_slot_local() на корме.

const CARPET_SHADER = preload("res://shaders/magic_carpet.gdshader")
const CARPET_PATH = "res://assets/carpet/carpet_albedo.png"

# FACE_Z: X — ширина экрана, Y — вверх в песок (длина ковра)
const WIDTH = 3.4
const HEIGHT = 2.6
const MESH_Y = 0.05
const SLOT_FROM_BOTTOM = 0.18


func _ready():
	var tex = _load_carpet_tex()
	if tex == null:
		push_error("Carpet texture missing: %s" % CARPET_PATH)
		return

	var mat = ShaderMaterial.new()
	mat.shader = CARPET_SHADER
	mat.set_shader_parameter("carpet_tex", tex)
	mat.set_shader_parameter("alpha_scissor", 0.5)
	mat.set_shader_parameter("wave_speed", 3.5)
	mat.set_shader_parameter("wave_amplitude", 0.04)
	mat.set_shader_parameter("edge_flutter", 0.08)
	mat.set_shader_parameter("roughness_val", 0.85)

	var mesh = PlaneMesh.new()
	mesh.size = Vector2(WIDTH, HEIGHT)
	mesh.orientation = PlaneMesh.FACE_Z
	mesh.subdivide_width = 32
	mesh.subdivide_depth = 48
	mesh.material = mat

	var mi = MeshInstance3D.new()
	mi.name = "CarpetArt"
	mi.mesh = mesh
	mi.position = Vector3(0, MESH_Y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func front_slot_local(index: int, count: int, spacing: float) -> Vector3:
	var x = (index - (count - 1) / 2.0) * spacing
	var y_bottom = position.y + MESH_Y - HEIGHT * 0.5
	var y = y_bottom + HEIGHT * SLOT_FROM_BOTTOM
	var z = position.z - 0.08
	return Vector3(x, y, z)


func _load_carpet_tex() -> ImageTexture:
	var abs_path = ProjectSettings.globalize_path(CARPET_PATH)
	var img = Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)
