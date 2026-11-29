extends Node3D
## Главный скрипт игры.
## Создаёт плитки на поле, обрабатывает клики мыши и следит за победой и проигрышем.
## Внешний вид плиток собирает tile_factory.gd, а поведение плитки (копание) описано в item.gd.
## Ветер живёт в wind.gd: main.gd только сообщает ему о каждом ходе.

const TileFactory = preload("res://tile_factory.gd")  # фабрика плиток


# ---------- НАСТРОЙКИ ----------

const GRID_W = 4  # клеток поля по ширине (слева направо)
const GRID_H = 6  # клеток поля по высоте (от дальнего края к ближнему)
const CELL_W = 2.0  # ширина клетки в мире
const CELL_H = 1.6  # высота клетки в мире (меньше ширины, чтобы вытянутое поле влезло в экран; плитка 1.2)
const ITEM_COUNT = 21  # сколько плиток на уровне (должно делиться на 3 и быть не больше GRID_W * GRID_H)
const MOVE_LIMIT = 63  # сколько ходов (кликов по плиткам) даётся на уровень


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

	# Делим поле на сетку и перемешиваем клетки, чтобы плитки не лежали друг на друге
	var cells = []
	for gx in GRID_W:
		for gz in GRID_H:
			cells.append(Vector2i(gx, gz))
	cells.shuffle()

	# Создаём плитки одну за другой
	for i in ITEM_COUNT:
		# Плитки идут тройками, а тройки по кругу перебирают типы (21 плитка = 7 троек: типы 0,1,2,3,4,0,1).
		# Так плиток каждого типа всегда кратно трём, и уровень можно пройти
		var type = floori(i / 3.0) % TileFactory.type_count()
		# Плитка лежит под одним слоем песка: откапывается с первого касания
		var digs = 1

		# Фабрика собирает готовую плитку, а мы ставим её в свою клетку со случайным сдвигом
		var item = TileFactory.create(type, digs)
		var cell = cells[i]
		item.cell = cell  # запоминаем клетку, чтобы ветер знал, кто стоит у края
		var x = (cell.x - (GRID_W - 1) / 2.0) * CELL_W  # номер клетки -> координата в мире, поле по центру
		var z = (cell.y - (GRID_H - 1) / 2.0) * CELL_H
		# Сдвиг по высоте меньше: клетки там теснее, и соседние плитки иначе налезут друг на друга
		item.place(x + randf_range(-0.3, 0.3), z + randf_range(-0.15, 0.15))
		add_child(item)

	update_moves_label()
	wind.start(GRID_W, GRID_H)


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

# Обновляет предупреждение о ветре
func update_wind_label():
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
