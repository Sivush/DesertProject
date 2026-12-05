extends RigidBody3D
## Один айтем (глянцевый шар). Скрипт прикреплён к корневому узлу сцены Item.tscn.
## Айтем знает свой тип, сколько копаний осталось, умеет копаться и засыпаться ветром.

const Effects = preload("res://effects.gd")  # эффекты (пыль)


# ---------- НАСТРОЙКИ КОПАНИЯ ----------
# Индекс в списках = сколько копаний осталось у плитки (0, 1 или 2).
# Сейчас плитки лежат под одним слоем (main.gd), значения для 2 остались на случай глубоких плиток

# Поверхность песка ≈ 0.25, радиус шара ≈ 0.45.
# digs=0: центр у плоскости песка → шар наполовину в песке (не парит).
# digs=1+: глубже + слой песка сверху.
const DIG_HEIGHTS = [0.27, 0.12, 0.06]
const DIG_TILTS = [0, 8, 14]  # наклон в градусах: чем глубже, тем сильнее «утонул»
const GOLD_BURST = 15  # сколько золотых блёсток вылетает при обычном копании
const GOLD_BURST_FULL = 40  # сколько блёсток, когда айтем откопан до конца
const COVER_ALPHA = [0.0, 0.98, 0.99]  # плотность песка сверху: шар почти не читается, намёк — искры


# ---------- ДАННЫЕ АЙТЕМА ----------

var type = 0  # тип (0..4): цвет шара
var digs = 0  # сколько копаний ещё осталось (0 = откопан)
var cell = Vector2i.ZERO  # клетка на поле 4x6: x от 0 до 3, y от 0 до 5 (крайние номера = край поля)
var gem_color = Color(1.0, 0.9, 0.45)  # цвет шара для искр (ставит фабрика)


# Начальная настройка плитки. Вызывается фабрикой сразу после создания
func setup(new_type, new_digs, new_color = Color(1.0, 0.9, 0.45)):
	type = new_type
	digs = new_digs
	gem_color = new_color
	freeze = true  # плитка лежит неподвижно (без физики), пока её не отправят на полку
	update_shadow()


# На поле шар утоплен в песке — тень рисуется на плоскости и выглядит как «парит», поэтому всегда выкл.
func update_shadow():
	get_node("MeshInstance3D").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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

	# Искры цвета шара: когда откопан до конца, блёсток больше
	if digs == 0:
		Effects.spawn_gold(get_parent(), effect_pos, GOLD_BURST_FULL, gem_color)
	else:
		Effects.spawn_gold(get_parent(), effect_pos, GOLD_BURST, gem_color)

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
