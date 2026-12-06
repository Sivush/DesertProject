## Фабрика айтемов: собирает глянцевый шар нужного цвета и слой песка над ним.
## Скрипт ни к чему не прикрепляется: main.gd вызывает его функции напрямую.

const ITEM_SCENE = preload("res://scenes/Item.tscn")  # шаблон одного айтема
const ItemScript = preload("res://scripts/item.gd")


# ---------- НАСТРОЙКИ ВНЕШНЕГО ВИДА (числа можно менять здесь) ----------

# 7 типов: контрастные, насыщенные, хорошо читаются на песке
const COLORS = [
	Color(0.55, 0.08, 0.95),  # электрик-фиолет
	Color(0.05, 0.35, 1.0),   # чистый синий
	Color(1.0, 0.85, 0.05),   # ярко-жёлтый
	Color(0.05, 0.85, 0.2),   # кислотный зелёный
	Color(1.0, 0.08, 0.45),   # маджента
	Color(1.0, 0.35, 0.0),    # огневой оранжевый
	Color(0.0, 0.92, 0.95),   # циан
]
const SPHERE_RADIUS = 0.45  # радиус шара в мире
const GLASS_SHADER = preload("res://shaders/glass_orb.gdshader")
const COVER_MATERIAL = preload("res://sand/sand_cover_material.tres")


# Сколько всего типов айтемов
static func type_count():
	return COLORS.size()


# Создаёт готовый айтем.
# type: тип (0..4), digs: сколько копаний ему нужно (сейчас всегда 1)
static func create(type, digs):
	var item = ITEM_SCENE.instantiate()
	item.setup(type, digs, COLORS[type])

	# Глянцевый шар нужного цвета
	var mesh_node = item.get_node("MeshInstance3D")
	mesh_node.material_override = make_gem_material(COLORS[type])
	mesh_node.mesh = make_sphere()

	# Столкновение под размер шара (в сцене по умолчанию может быть другое)
	var collision = item.get_node("CollisionShape3D")
	var shape = SphereShape3D.new()
	shape.radius = SPHERE_RADIUS
	collision.shape = shape

	# Песок: полупрозрачный слой над шаром, закрывает его, пока айтем закопан
	var cover = MeshInstance3D.new()
	cover.name = "Cover"  # имя нужно, чтобы найти слой при копании (item.gd)
	cover.mesh = make_cover(ItemScript.COVER_ALPHA[digs], COLORS[type])
	cover.position = Vector3(0, SPHERE_RADIUS + 0.05, 0)
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # иначе прозрачный квадрат даёт квадратную тень
	item.add_child(cover)

	return item


# Стеклянный материал: заливка + явный белый блик (как на референсе)
static func make_gem_material(color):
	var material = ShaderMaterial.new()
	material.shader = GLASS_SHADER
	material.set_shader_parameter("gem_color", color)
	material.set_shader_parameter("swirl_speed", 1.35)
	return material


# Форма айтема: сфера (побольше сегментов — блик ровнее)
static func make_sphere():
	var mesh = SphereMesh.new()
	mesh.radius = SPHERE_RADIUS
	mesh.height = SPHERE_RADIUS * 2.0
	mesh.radial_segments = 32
	mesh.rings = 16
	return mesh


# Слой песка над айтемом: плоский квадрат с тем же песком, что и вокруг
# (шейдер sand/sand_cover.gdshader). В центре плотно, к краям тает.
# alpha: общая плотность слоя (0 = песка нет, 1 = полностью закрыто)
# gem_color: цвет шара — им же блестят искорки в песке
static func make_cover(alpha, gem_color = Color(1.0, 0.78, 0.25)):
	# У каждого айтема своя копия материала: плотность песка разная и меняется при копании
	var material = COVER_MATERIAL.duplicate()
	material.render_priority = 0
	material.set_shader_parameter("alpha", alpha)
	material.set_shader_parameter("gem_color", gem_color)

	var mesh = QuadMesh.new()
	mesh.size = Vector2(1.6, 1.6)  # чуть больше диаметра шара (0.9), без сильного налезания на соседей
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.material = material
	return mesh
