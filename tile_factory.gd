## Фабрика айтемов: собирает глянцевый шар нужного цвета и слой песка над ним.
## Скрипт ни к чему не прикрепляется: main.gd вызывает его функции напрямую.

const ITEM_SCENE = preload("res://Item.tscn")  # шаблон одного айтема (сцена Item.tscn)
const ItemScript = preload("res://item.gd")  # скрипт айтема (нужен, чтобы взять его настройки)


# ---------- НАСТРОЙКИ ВНЕШНЕГО ВИДА (числа можно менять здесь) ----------

# Пять типов по референсу стеклянных шаров: жёлтый, красный, бирюзовый, зелёный, фиолетовый
const COLORS = [
	Color(1.0, 0.82, 0.12),
	Color(0.88, 0.12, 0.16),
	Color(0.08, 0.58, 0.58),
	Color(0.22, 0.78, 0.28),
	Color(0.58, 0.22, 0.82),
]
const SPHERE_RADIUS = 0.45  # радиус шара в мире
const GLASS_SHADER = preload("res://items/glass_orb.gdshader")  # шейдер стеклянного шара
const COVER_MATERIAL = preload("res://sand/sand_cover_material.tres")  # материал слоя песка над айтемом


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
	material.set_shader_parameter("inner_glow", 0.28)
	material.set_shader_parameter("highlight_sharp", 96.0)
	material.set_shader_parameter("highlight_strength", 1.35)
	material.set_shader_parameter("highlight_soft", 0.35)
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
	material.set_shader_parameter("alpha", alpha)
	material.set_shader_parameter("gem_color", gem_color)

	var mesh = QuadMesh.new()
	mesh.size = Vector2(1.6, 1.6)  # чуть больше диаметра шара (0.9), без сильного налезания на соседей
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.material = material
	return mesh
