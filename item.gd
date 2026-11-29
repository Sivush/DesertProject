extends RigidBody3D
## Одна плитка (осколок). Скрипт прикреплён к корневому узлу сцены Item.tscn.
## Плитка сама знает свой тип, сколько копаний ей осталось, умеет копаться и засыпаться ветром.

const Effects = preload("res://effects.gd")  # эффекты (пыль)


# ---------- НАСТРОЙКИ КОПАНИЯ ----------
# Индекс в списках = сколько копаний осталось у плитки (0, 1 или 2).
# Сейчас плитки лежат под одним слоем (main.gd), значения для 2 остались на случай глубоких плиток

const DIG_HEIGHTS = [0.33, 0.28, 0.24]  # высота плитки: чем глубже, тем ниже в песке
const DIG_TILTS = [0, 10, 15]  # наклон плитки в градусах: чем глубже, тем больше наклон
const GOLD_BURST = 15  # сколько золотых блёсток вылетает при обычном копании
const GOLD_BURST_FULL = 40  # сколько блёсток, когда плитка откопана до конца
const COVER_ALPHA = [0.0, 0.92, 0.97]  # плотность пыли сверху: 0 = пыли нет, 1 = полностью закрыто 


# ---------- ДАННЫЕ ПЛИТКИ ----------

var type = 0  # тип плитки (0..4): определяет цвет, форму и размер стрелки
var digs = 0  # сколько копаний ещё осталось (0 = плитка откопана)
var cell = Vector2i.ZERO  # клетка на поле 4x6: x от 0 до 3, y от 0 до 5 (крайние номера = край поля)


# Начальная настройка плитки. Вызывается фабрикой сразу после создания
func setup(new_type, new_digs):
	type = new_type
	digs = new_digs
	freeze = true  # плитка лежит неподвижно (без физики), пока её не отправят на полку
	update_shadow()


# Закопанная плитка не отбрасывает тень: иначе по тени на песке угадывается её форма
func update_shadow():
	var mesh_node = get_node("MeshInstance3D")
	if digs > 0:
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


# Ставит плитку на поле в точку (x, z): высота и наклон зависят от глубины, поворот случайный
func place(x, z):
	position = Vector3(x, DIG_HEIGHTS[digs], z)
	rotation_degrees = Vector3(0, randf_range(0, 360), DIG_TILTS[digs])


# Плитка откопана и готова лететь на полку?
func is_dug_out():
	return digs <= 0


# Одно копание: плитка поднимается, выпрямляется, а пыль над ней редеет
func dig():
	# Облачко песчинок в месте плитки
	var effect_pos = Vector3(global_position.x, 0.3, global_position.z)
	Effects.spawn_dust(get_parent(), effect_pos)

	# Уменьшаем счётчик копаний
	digs -= 1
	update_shadow()

	# Золото рассыпается: когда плитка откопана до конца, блёсток больше
	if digs == 0:
		Effects.spawn_gold(get_parent(), effect_pos, GOLD_BURST_FULL)
	else:
		Effects.spawn_gold(get_parent(), effect_pos, GOLD_BURST)

	# Плавная анимация (0.25 секунды): все изменения идут одновременно
	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", DIG_HEIGHTS[digs], 0.25)  # плитка поднимается
	tween.tween_property(self, "rotation_degrees:z", DIG_TILTS[digs], 0.25)  # плитка выпрямляется
	var cover = get_node("Cover")
	tween.tween_property(cover.mesh.material, "shader_parameter/alpha", COVER_ALPHA[digs], 0.25)  # песок редеет


# Ветер засыпал плитку: она снова уходит под один слой песка (обратное копанию).
# Золото не рассыпается: золото — награда за копание
func bury():
	Effects.spawn_dust(get_parent(), Vector3(global_position.x, 0.3, global_position.z))

	digs = 1
	update_shadow()

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", DIG_HEIGHTS[digs], 0.3)  # плитка опускается
	tween.tween_property(self, "rotation_degrees:z", DIG_TILTS[digs], 0.3)  # плитка наклоняется
	var cover = get_node("Cover")
	tween.tween_property(cover.mesh.material, "shader_parameter/alpha", COVER_ALPHA[digs], 0.3)  # песок возвращается
