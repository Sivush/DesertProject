extends Node3D
## Главный скрипт игры.
## Создаёт плитки на поле, обрабатывает клики мыши и следит за победой и проигрышем.
## Внешний вид плиток собирает tile_factory.gd, а поведение плитки (копание) описано в item.gd.
## Ветер живёт в wind.gd: main.gd только сообщает ему о каждом ходе.

const TileFactory = preload("res://scripts/tile_factory.gd")  # фабрика плиток
const Effects = preload("res://scripts/effects.gd")


# ---------- НАСТРОЙКИ ----------

const GRID_W = 5  # клеток поля по ширине (слева направо)
const GRID_H = 6  # клеток поля по высоте (от дальнего края к ближнему)
const CELL_W = 1.7  # ширина клетки в мире
const CELL_H = 1.6  # высота клетки в мире (меньше ширины, чтобы вытянутое поле влезло в экран; плитка 1.2)
const ITEM_COUNT = 105  # густо по полосе; кратно 3 и 7 цветам (7×15)
const MOVE_LIMIT = 125  # сколько ходов (кликов по плиткам) даётся на уровень
# Длинная полоса дрейфа: перескок за краем экрана, не видно
const DRIFT_WRAP_MIN_Z = -28.0
const DRIFT_WRAP_MAX_Z = 28.0
const DRIFT_MIN_SPACING = 1.05  # минимальная дистанция между центрами шаров


# ---------- ССЫЛКИ НА УЗЛЫ СЦЕНЫ ----------

@onready var shelf = $Shelf  # полка, на которую летят плитки (скрипт shelf.gd)
@onready var result_label = $UI/ResultLabel  # надпись «Победа!» / «Вы проиграли»
@onready var moves_label = $UI/MovesLabel  # надпись «Ходы: N»
@onready var wind = $Wind  # ветер (скрипт wind.gd)
@onready var wind_label = $UI/WindLabel  # предупреждение «Ветер слева через N»


# ---------- СОСТОЯНИЕ ИГРЫ ----------

var items_left = ITEM_COUNT  # сколько плиток ещё не собрано
var game_over = false  # true, когда игра закончилась (победа или проигрыш)
var moves_left = MOVE_LIMIT  # сколько ходов осталось


# ---------- СТАРТ УРОВНЯ ----------

func _ready():
	# Подписываемся на сигналы полки: когда она заполнилась и когда собралась тройка
	shelf.shelf_full.connect(_on_shelf_full)
	shelf.triple_removed.connect(_on_triple_removed)
	# И на сигнал ветра: когда сменилась сторона или счётчик, обновляем предупреждение
	wind.changed.connect(update_wind_label)

	# Больше закопанных: ~10% на песке, ~20% верхушка, ~70% под песком
	var burials = []
	for i in ITEM_COUNT:
		var r = float(i) / float(ITEM_COUNT)
		if r < 0.10:
			burials.append(0)  # ON_SAND
		elif r < 0.30:
			burials.append(1)  # TIP
		else:
			burials.append(2)  # BURIED
	burials.shuffle()

	# Раскладываем по всей длинной полосе (часть сразу за экраном — приедет с дрейфом)
	for i in ITEM_COUNT:
		var type = floori(i / 3.0) % TileFactory.type_count()
		var item = TileFactory.create(type, 0)
		add_child(item)
		var pos = _find_spawn_pos(item)
		item.cell = Vector2i(0, 0)
		item.place(pos.x, pos.z, burials[i])

	update_moves_label()
	wind.start(GRID_W, GRID_H)


# Случайная точка на полосе без пересечений с уже лежащими шарами
func _find_spawn_pos(self_item):
	var half_w = (GRID_W - 1) / 2.0 * CELL_W
	for _attempt in 80:
		var pos = Vector3(
			randf_range(-half_w, half_w),
			0.0,
			randf_range(DRIFT_WRAP_MIN_Z, DRIFT_WRAP_MAX_Z)
		)
		if _drift_spot_free(pos, self_item):
			return pos
	return Vector3(randf_range(-half_w, half_w), 0.0, randf_range(DRIFT_WRAP_MIN_Z, DRIFT_WRAP_MAX_Z))


# Плитки, которые лежат на поле (не на полке и не в полёте к ней). Нужно ветру
func field_items():
	var result = []
	for child in get_children():
		if child is RigidBody3D and not shelf.has_item(child) and not child.is_queued_for_deletion():
			result.append(child)
	return result


# ---------- ПОБЕДА И ПРОИГРЫШ ----------

# Полка убрала тройку одинаковых плиток
func _on_triple_removed():
	items_left -= 3
	if items_left <= 0:
		end_game("Победа!")

# Полка заполнилась, а тройки не собрались
func _on_shelf_full():
	end_game("Вы проиграли")

# Заканчиваем игру и показываем надпись
func end_game(text):
	game_over = true
	result_label.text = text + "\nНажми, чтобы начать заново"
	result_label.show()


# ---------- ХОДЫ ----------

# Обновляет надпись с оставшимися ходами
func update_moves_label():
	moves_label.text = "Ходы: %d" % moves_left

# Игрок сделал ход: тратим один ход и проверяем, не закончились ли они
func use_move():
	moves_left -= 1
	update_moves_label()
	wind.on_move()
	if moves_left <= 0:
		check_out_of_moves()

func _process(delta):
	# Проба: ветер выкл — песок и шары тихо ползут сверху вниз
	if not wind.ENABLED:
		Effects.update_sand_drift(delta)
		_drift_field_items(delta)


# Шары едут вместе с рябью; уехавшие за край появляются сверху на свободном месте
func _drift_field_items(delta):
	var step = Effects.DRIFT_SPEED * delta
	var span = DRIFT_WRAP_MAX_Z - DRIFT_WRAP_MIN_Z
	for item in field_items():
		item.position.x += step.x
		item.position.z += step.y
		if item.position.z > DRIFT_WRAP_MAX_Z:
			_respawn_drift_item(item, item.position.z - span)
		elif item.position.z < DRIFT_WRAP_MIN_Z:
			_respawn_drift_item(item, item.position.z + span)


# Ставит шар на новый z, подбирая x без пересечения; заново случайная глубина в песке
func _respawn_drift_item(item, new_z):
	item.randomize_burial()
	var half_w = (GRID_W - 1) / 2.0 * CELL_W
	var pos = Vector3.ZERO
	var found = false
	# Небольшой разброс по z, но остаёмся далеко за экраном — перескок не виден
	for _attempt in 30:
		pos = Vector3(randf_range(-half_w, half_w), item.position.y, new_z + randf_range(-1.0, 1.0))
		if _drift_spot_free(pos, item):
			found = true
			break
	if not found:
		pos = Vector3(randf_range(-half_w, half_w), item.position.y, new_z)
	item.position = pos


func _drift_spot_free(pos, self_item):
	var min_d2 = DRIFT_MIN_SPACING * DRIFT_MIN_SPACING
	for other in field_items():
		if other == self_item:
			continue
		var dx = other.position.x - pos.x
		var dz = other.position.z - pos.z
		if dx * dx + dz * dz < min_d2:
			return false
	return true


# Обновляет предупреждение о ветре
func update_wind_label():
	if not wind.ENABLED:
		wind_label.text = ""
		return
	# Во время порыва и до следующего хода показываем, откуда он налетел
	if wind.busy:
		wind_label.text = "Порыв %s!" % wind.SIDE_NAMES[wind.side]
		return
	if wind.just_gusted:
		var n = wind.moves_until_gust
		wind_label.text = "Порыв %s! Следующий через %d %s" % [wind.SIDE_NAMES[wind.last_side], n, moves_word(n)]
		return

	# Сторону называем, только если она известна заранее (см. side_known() в wind.gd)
	var where = ""
	if wind.side_known():
		where = " " + wind.SIDE_NAMES[wind.side]

	if wind.moves_until_gust == 1:
		wind_label.text = "Ветер%s после этого хода!" % where
	else:
		wind_label.text = "Ветер%s через %d %s" % [where, wind.moves_until_gust, moves_word(wind.moves_until_gust)]

# «через 3 хода», но «через 5 ходов»
func moves_word(n):
	return "хода" if n >= 2 and n <= 4 else "ходов"

# Ходы закончились: ждём, пока полка доиграет анимацию, и только потом решаем, проиграл ли игрок.
# Последний ход мог собрать последнюю тройку, и тогда это победа, а не проигрыш
func check_out_of_moves():
	while shelf.busy:
		await get_tree().process_frame  # ждём один кадр и проверяем снова
	if not game_over:
		end_game("Ходы закончились")


# ---------- КЛИКИ МЫШИ ----------

func _input(event):
	# Реагируем только на нажатие левой кнопки мыши
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# Если игра закончилась, любой клик начинает её заново
		if game_over:
			get_tree().reload_current_scene()
			return

		# Ходов не осталось: клики по плиткам больше не работают
		if moves_left <= 0:
			return

		# Пускаем луч от камеры через точку клика и смотрим, во что он попал
		var camera = $Camera3D
		var from = camera.project_ray_origin(event.position)
		var to = from + camera.project_ray_normal(event.position) * 100
		var query = PhysicsRayQueryParameters3D.create(from, to)
		query.collision_mask = 1  # только шары (песок на слое 2 — иначе перехватывает клик по закопанным)
		var result = get_world_3d().direct_space_state.intersect_ray(query)
		if result:
			var item = result.collider
			# Нас интересуют только плитки, которые ещё не на полке (и полка с ветром сейчас не заняты анимацией)
			if item is RigidBody3D and not shelf.has_item(item) and not shelf.busy and not wind.busy:
				if not item.is_dug_out():
					item.dig()  # плитка ещё в песке: копаем
					use_move()
				elif not shelf.is_full():
					shelf.add_item(item)  # плитка откопана: отправляем на полку
					use_move()
