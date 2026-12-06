extends Node3D
## Основной ковёр FPV. Шары полки — front_slot_local() на видимой корме.

const CARPET_SHADER = preload("res://shaders/magic_carpet.gdshader")
const CARPET_PATH = "res://assets/carpet/carpet_albedo.png"

const WIDTH = 3.4
const HEIGHT = 2.6
const MESH_Y = 0.05
# Ряд на ткани кормы (синее поле со звёздами), не под нижним обрезом кадра
const SLOT_FROM_BOTTOM = 0.62
# +Z = к камере (поверх ткани)
const SLOT_Z = 0.32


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


## Локаль Carpet: X ряд, Y от кормы к носу, +Z к камере (поверх ткани).
func front_slot_local(index: int, count: int, spacing: float) -> Vector3:
	var x = (index - (count - 1) / 2.0) * spacing
	var y = MESH_Y - HEIGHT * 0.5 + HEIGHT * SLOT_FROM_BOTTOM
	return Vector3(x, y, SLOT_Z)


func _load_carpet_tex() -> ImageTexture:
	var abs_path = ProjectSettings.globalize_path(CARPET_PATH)
	var img = Image.load_from_file(abs_path)
	if img == null or img.is_empty():
		return null
	return ImageTexture.create_from_image(img)
