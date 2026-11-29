## Фабрика плиток: собирает готовую плитку нужного типа (форма, цвет, стрелка, пыль).
## Скрипт ни к чему не прикрепляется: main.gd вызывает его функции напрямую.

const ITEM_SCENE = preload("res://Item.tscn")  # шаблон одной плитки (сцена Item.tscn)
const ItemScript = preload("res://item.gd")  # скрипт плитки (нужен, чтобы взять его настройки)


# ---------- НАСТРОЙКИ ВНЕШНЕГО ВИДА (числа можно менять здесь) ----------

const COLORS = [Color.RED, Color.GREEN, Color.BLUE, Color.YELLOW, Color.PURPLE]  # цвет каждого типа
const SEGMENTS = [3, 4, 5, 6, 8]  # число углов у формы каждого типа (3 = треугольник, 4 = ромб...)
const ARROW_TEXTURE = preload("res://items/arrow_white.png")  # картинка стрелки
const ARROW_SIZES = [0.7, 0.85, 0.95, 1.05, 1.15]  # размер стрелки для каждого типа (по форме плитки)
const COVER_MATERIAL = preload("res://sand/sand_cover_material.tres")  # материал слоя песка над плиткой


# Сколько всего типов плиток
static func type_count():
	return COLORS.size()


# Создаёт готовую плитку.
# type: тип плитки (0..4), digs: сколько копаний ей нужно (1 или 2)
static func create(type, digs):
	var item = ITEM_SCENE.instantiate()
	item.setup(type, digs)

	# Красим плитку и задаём ей форму
	var mesh_node = item.get_node("MeshInstance3D")
	var material = StandardMaterial3D.new()
	material.albedo_color = COLORS[type]
	mesh_node.material_override = material
	mesh_node.mesh = make_shape(type)

	# Стрелка: плоская картинка чуть выше плитки
	var arrow = MeshInstance3D.new()
	arrow.name = "Arrow"  # имя нужно, чтобы найти её потом (полка уменьшает её)
	arrow.mesh = make_arrow(type)
	arrow.position = Vector3(0, 0.09, 0)
	arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # тень даёт сама плитка
	item.add_child(arrow)

	# Песок: полупрозрачный слой ещё выше стрелки, он закрывает плитку и стрелку
	var cover = MeshInstance3D.new()
	cover.name = "Cover"  # имя нужно, чтобы найти пыль при копании (item.gd)
	cover.mesh = make_cover(ItemScript.COVER_ALPHA[digs])
	cover.position = Vector3(0, 0.12, 0)
	cover.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # иначе прозрачный квадрат пыли даёт квадратную тень
	item.add_child(cover)

	return item


# Форма плитки: очень тонкий цилиндр с малым числом граней.
# 3 грани = треугольник, 4 = ромб, 5 = пятиугольник и так далее
static func make_shape(type):
	var mesh = CylinderMesh.new()
	mesh.height = 0.15
	mesh.top_radius = 0.6
	mesh.bottom_radius = 0.6
	mesh.radial_segments = SEGMENTS[type]
	return mesh


# Слой песка над плиткой: плоский квадрат, на котором нарисован тот же песок, что и вокруг
# (шейдер sand/sand_cover.gdshader). В центре плотно, к краям тает.
# alpha: общая плотность слоя (0 = песка нет, 1 = полностью закрыто)
static func make_cover(alpha):
	# У каждой плитки своя копия материала: плотность песка у всех разная и меняется при копании
	var material = COVER_MATERIAL.duplicate()
	material.set_shader_parameter("alpha", alpha)

	# Плоский квадрат, лежащий горизонтально
	var mesh = QuadMesh.new()
	mesh.size = Vector2(1.8, 1.8)  # чуть больше плитки (1.2), но не налезает на соседей
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.material = material
	return mesh


# Стрелка на плитке: плоский квадрат с белой картинкой стрелки.
# Размер зависит от типа, чтобы стрелка помещалась на мелких плитках
static func make_arrow(type):
	var material = StandardMaterial3D.new()
	material.albedo_texture = ARROW_TEXTURE
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var mesh = QuadMesh.new()
	mesh.size = Vector2(ARROW_SIZES[type], ARROW_SIZES[type])
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.material = material
	return mesh
