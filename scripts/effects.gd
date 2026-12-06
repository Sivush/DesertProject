## Визуальные эффекты. Сюда будем добавлять новые (звуки, частицы сборки тройки и т.д.).
## Скрипт ни к чему не прикрепляется: другие скрипты вызывают его функции напрямую.

const SAND_WAVE_SHADER = preload("res://sand/sand_wave.gdshader")
const SAND_NOISE = preload("res://sand/sand_warp.tres")
const RELIEF_LAG = 1.5  # насколько граница нового рельефа отстаёт от фронта волны (единиц мира)

static var sand_offset = Vector2.ZERO  # текущий сдвиг узора ряби (то же значение, что sand_offset_new в шейдерах)
const START_SAND_OFFSET = Vector2(2.8, 1.2)  # стартовый сдвиг: спокойный «красивый» рельеф на первом кадре
# Тихий дрейф ряби сверху вниз по экрану (world Z). Для пробы без ветра.
const DRIFT_ENABLED = true
const DRIFT_SPEED = Vector2(0.0, 0.55)  # единиц мира в секунду; y = вдоль поля сверху вниз


# Облачко пыли: песчинки разлетаются вверх и падают.
# parent: узел, в который добавится эффект (обычно главная сцена)
# pos: место в мире, где появится пыль
static func spawn_dust(parent, pos):
	var dust = CPUParticles3D.new()

	# Одна песчинка: крошечная светлая сфера без теней
	var mesh = SphereMesh.new()
	mesh.radius = 0.04
	mesh.height = 0.08
	var material = StandardMaterial3D.new()
	material.albedo_color = Color("F5E3B3")
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	dust.mesh = mesh

	# Поведение частиц
	dust.emitting = false  # пока выключено, чтобы сначала поставить на место
	dust.amount = 30  # сколько песчинок
	dust.lifetime = 0.7  # сколько секунд живёт каждая
	dust.one_shot = true  # один взрыв, а не непрерывный поток
	dust.explosiveness = 1.0  # все песчинки вылетают разом
	dust.direction = Vector3(0, 1, 0)  # летят вверх
	dust.spread = 60  # разброс в стороны (градусы)
	dust.initial_velocity_min = 1.5  # скорость вылета (от и до)
	dust.initial_velocity_max = 3.0
	dust.gravity = Vector3(0, -8, 0)  # падают вниз
	dust.scale_amount_min = 0.6  # случайный размер песчинок
	dust.scale_amount_max = 1.4

	# Ставим в нужное место и запускаем
	parent.add_child(dust)
	dust.global_position = pos
	dust.emitting = true

	# Через секунду убираем узел, чтобы не копился мусор
	parent.get_tree().create_timer(1.0).timeout.connect(dust.queue_free)


# Блёстки цвета шара (или золото, если цвет не передали): разлетаются вверх, падают и гаснут.
# parent: узел, в который добавится эффект (обычно главная сцена)
# pos: место в мире, где появятся блёстки
# amount: сколько блёсток
# color: цвет шара; если не задан — классическое золото
static func spawn_gold(parent, pos, amount, color = Color(1.0, 0.9, 0.45)):
	var gold = CPUParticles3D.new()

	# Одна блёстка: крошечная яркая сфера без теней.
	# Цвет берётся из color_ramp ниже, поэтому материал читает цвет частицы (vertex_color_use_as_albedo)
	var mesh = SphereMesh.new()
	mesh.radius = 0.03
	mesh.height = 0.06
	var material = StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	gold.mesh = mesh
	gold.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	# Яркий цвет шара → чуть темнее и прозрачнее к концу жизни
	var bright = Color(
		minf(color.r * 1.15 + 0.12, 1.0),
		minf(color.g * 1.15 + 0.12, 1.0),
		minf(color.b * 1.15 + 0.12, 1.0),
		1.0
	)
	var fade = Color(color.r * 0.85, color.g * 0.85, color.b * 0.85, 0.0)
	var ramp = Gradient.new()
	ramp.set_color(0, bright)
	ramp.set_color(1, fade)
	gold.color_ramp = ramp

	# Поведение частиц: летят выше и дольше, чем песчинки, чтобы было видно на фоне пыли
	gold.emitting = false  # пока выключено, чтобы сначала поставить на место
	gold.amount = amount
	gold.lifetime = 1.0
	gold.one_shot = true
	gold.explosiveness = 1.0  # все блёстки вылетают разом
	gold.direction = Vector3(0, 1, 0)
	gold.spread = 70
	gold.initial_velocity_min = 2.0
	gold.initial_velocity_max = 4.0
	gold.gravity = Vector3(0, -9, 0)
	gold.scale_amount_min = 0.5
	gold.scale_amount_max = 1.5

	parent.add_child(gold)
	gold.global_position = pos
	gold.emitting = true

	parent.get_tree().create_timer(1.3).timeout.connect(gold.queue_free)


# Песчаная волна ветра: полупрозрачная полоса песка проходит над полем по направлению ветра.
# parent: узел, в который добавится эффект (обычно главная сцена)
# direction: куда дует ветер (Vector3 длиной 1 вдоль X или Z)
# center: центр квадрата волны в мире
# length, width: размер квадрата вдоль ветра и поперёк
# from_progress, to_progress: откуда и докуда проходит фронт (0 = начало квадрата, 1 = конец)
# duration: сколько секунд идёт волна
static func spawn_sand_wave(parent, direction, center, length, width, from_progress, to_progress, duration):
	var material = ShaderMaterial.new()
	material.shader = SAND_WAVE_SHADER
	material.set_shader_parameter("noise_texture", SAND_NOISE)
	material.set_shader_parameter("quad_size", Vector2(length, width))
	material.set_shader_parameter("progress", from_progress)

	# Плоский квадрат над полем: вдоль локальной оси X — длина, вдоль Z — ширина
	var mesh = QuadMesh.new()
	mesh.size = Vector2(length, width)
	mesh.orientation = PlaneMesh.FACE_Y
	mesh.material = material

	var wave = MeshInstance3D.new()
	wave.mesh = mesh
	wave.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(wave)
	wave.global_position = center
	# Поворачиваем квадрат так, чтобы его ось X смотрела туда, куда дует ветер
	wave.rotation.y = atan2(-direction.z, direction.x)

	# Рельеф: позади волны рябь чуть сдвигается по ветру (тот же характер узора, не «другая пустыня»)
	var dir2 = Vector2(direction.x, direction.z)
	if dir2.length_squared() < 0.0001:
		dir2 = Vector2(0, 1)
	else:
		dir2 = dir2.normalized()
	var across = Vector2(-dir2.y, dir2.x)
	# Сдвиг на несколько шагов ряби вдоль ветра + лёгкий боковой дрейф
	var shift = dir2 * randf_range(1.8, 3.2) + across * randf_range(-0.7, 0.7)
	RenderingServer.global_shader_parameter_set("sand_offset_old", sand_offset)
	sand_offset += shift
	RenderingServer.global_shader_parameter_set("sand_offset_new", sand_offset)
	RenderingServer.global_shader_parameter_set("wind_dir", dir2)

	# Граница «старый/новый узор» идёт за фронтом волны с отставанием, чтобы смена пряталась под летящим песком
	var center_along = Vector2(center.x, center.z).dot(dir2)
	var front_from = center_along + (from_progress - 0.5) * length - RELIEF_LAG
	var front_to = center_along + (to_progress - 0.5) * length - RELIEF_LAG
	RenderingServer.global_shader_parameter_set("wind_front", front_from)

	# Одновременно двигаем фронт волны и границу узора, потом всё убираем
	var tween = wave.create_tween()
	tween.set_parallel(true)
	tween.tween_property(material, "shader_parameter/progress", to_progress, duration)
	tween.tween_method(func(v): RenderingServer.global_shader_parameter_set("wind_front", v), front_from, front_to, duration)
	tween.chain().tween_callback(func():
		reset_sand_relief()
		wave.queue_free()
	)


# Стартовый рельеф уровня: фиксированный красивый сдвиг, без случайного «чужого» узора
static func init_sand_relief():
	sand_offset = START_SAND_OFFSET
	reset_sand_relief()


# Каждый кадр чуть сдвигает рябь. Минус: в шейдере q = p + offset, поэтому
# −DRIFT совпадает с движением шаров (+Z / вниз по экрану).
static func update_sand_drift(delta):
	if not DRIFT_ENABLED:
		return
	sand_offset -= DRIFT_SPEED * delta
	reset_sand_relief()


# Закрепляет новый узор ряби на всём поле: старый больше не нужен.
# Вызывается в конце волны и после init_sand_relief()
static func reset_sand_relief():
	RenderingServer.global_shader_parameter_set("sand_offset_old", sand_offset)
	RenderingServer.global_shader_parameter_set("sand_offset_new", sand_offset)
	RenderingServer.global_shader_parameter_set("wind_front", 10000.0)
