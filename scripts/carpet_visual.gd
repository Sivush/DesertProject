extends Node3D
## Ковёр FPV: пилот ЗА низом экрана, смотрит вперёд по ковру.
## Низ экрана = корма (посадка шаров); верх арта = нос/бахрома уходит в песок.
## Текстуру переворачиваем по Y (раньше бахрома была у низа = «кормой вперёд»).

const CARPET_SHADER = preload("res://shaders/carpet_tex.gdshader")
const CARPET_PATH = "res://assets/carpet/carpet-fpv-perspective.jpg"

const WIDTH = 5.0
const HEIGHT = 2.4
const MESH_Y = 0.15
# Посадка у низа экрана (корма), не у бахромы-носа
const SLOT_FROM_BOTTOM = 0.22


func _ready():
	var tex = _load_carpet_tex()
	if tex == null:
		push_error("Carpet texture missing: %s" % CARPET_PATH)
		return

	var mat = ShaderMaterial.new()
	mat.shader = CARPET_SHADER
	mat.set_shader_parameter("carpet_tex", tex)

	var mesh = PlaneMesh.new()
	mesh.size = Vector2(WIDTH, HEIGHT)
	mesh.orientation = PlaneMesh.FACE_Z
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
	# Нос с бахромой → вверх экрана (вдаль); корма → низ (пилот за телефоном)
	img.flip_y()
	return ImageTexture.create_from_image(img)
