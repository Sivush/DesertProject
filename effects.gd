## Визуальные эффекты. Сюда будем добавлять новые (звуки, частицы сборки тройки и т.д.).
## Скрипт ни к чему не прикрепляется: другие скрипты вызывают его функции напрямую.

const SAND_WAVE_SHADER = preload("res://sand/sand_wave.gdshader")  # шейдер песчаной волны ветра
const SAND_NOISE = preload("res://sand/sand_warp.tres")  # шум для волнистого фронта и струй
const RELIEF_LAG = 1.5  # насколько граница нового рельефа отстаёт от фронта волны (единиц мира)

static var sand_offset = Vector2.ZERO  # текущий сдвиг узора ряби (то же значение, что sand_offset_new в шейдерах)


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


# Золотые блёстки: разлетаются вверх, падают и гаснут.
# parent: узел, в который добавится эффект (обычно главная сцена)
# pos: место в мире, где появятся блёстки
# amount: сколько блёсток
static func spawn_gold(parent, pos, amount):
	var gold = CPUParticles3D.new()

	# Одна блёстка: крошечная яркая золотая сфера без теней.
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

	# Цвет за время жизни: яркое золото, к концу тает до прозрачного
	var ramp = Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.45, 1.0))
	ramp.set_color(1, Color(1.0, 0.7, 0.2, 0.0))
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

	# Рельеф: позади волны песок ложится новым узором. Новый узор = случайный сдвиг ряби
	var dir2 = Vector2(direction.x, direction.z)
	RenderingServer.global_shader_parameter_set("sand_offset_old", sand_offset)
	sand_offset = Vector2(randf_range(-100, 100), randf_range(-100, 100))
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


# Закрепляет новый узор ряби на всём поле: старый больше не нужен.
# Вызывается в конце волны и в начале уровня (если прошлый уровень перезапустили посреди волны)
static func reset_sand_relief():
	RenderingServer.global_shader_parameter_set("sand_offset_old", sand_offset)
	RenderingServer.global_shader_parameter_set("sand_offset_new", sand_offset)
	RenderingServer.global_shader_parameter_set("wind_front", 10000.0)
