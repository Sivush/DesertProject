extends Node
## Ветер: каждые WIND_EVERY ходов дует и засыпает песком откопанные плитки, которые лежат на поле.
## Сейчас дует всегда сверху и засыпает всё поле (FIXED_SIDE, WHOLE_FIELD).
## Прежний режим — случайная сторона и только крайний ряд — включается этими же настройками.
## Визуально порыв — песчаная волна через всё поле (effects.gd).

const Effects = preload("res://scripts/effects.gd")  # эффекты (песчаная волна)


# ---------- СИГНАЛЫ (сообщения для main.gd) ----------

signal changed  # сменилась сторона или счётчик ходов до порыва: пора обновить предупреждение


# ---------- НАСТРОЙКИ ----------

const ENABLED = false  # false = ветер выкл (проба ползущего фона); true = обычные порывы
const WIND_EVERY = 4  # порыв каждые столько ходов
const SHOW_SIDE = false  # для случайной стороны: true = известна заранее; false = выпадает в момент порыва
const WHOLE_FIELD = true  # true = засыпает откопанные плитки по всему полю; false = только в крайнем ряду со стороны ветра
const MAX_SAME_SIDE = 2  # с одной стороны подряд дует не больше стольких раз
const GUST_DELAY = 0.35  # пауза перед порывом (сек), чтобы игрок успел увидеть результат своего хода

enum Side { LEFT, RIGHT, TOP, BOTTOM }
const SIDE_NAMES = ["слева", "справа", "сверху", "снизу"]  # для надписи, в том же порядке, что Side
const FIXED_SIDE = Side.TOP  # ветер всегда с этой стороны; -1 = сторона случайная
const DIRECTIONS = [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]  # куда дует, в порядке Side


# ---------- НАСТРОЙКИ ПЕСЧАНОЙ ВОЛНЫ ----------

const WAVE_TIME = 1.0  # сколько секунд волна идёт через экран (в это время клики игнорируются)
const WAVE_CENTER = Vector3(0, 0.6, 1.3)  # центр волны: над плитками, посередине видимой части поля
const WAVE_SPAN_X = 11.0  # сколько мира видно по ширине экрана
const WAVE_SPAN_Z = 19.0  # сколько мира видно по высоте экрана
const WAVE_FROM = -0.05  # фронт стартует чуть до начала квадрата
const WAVE_TO = 1.45  # и уходит за конец вместе с хвостом (хвост в шейдере 0.35 + волнистость 0.1)


# ---------- СОСТОЯНИЕ ----------

var side = -1  # откуда подует следующий порыв (одно из Side)
var last_side = -1  # откуда дул последний порыв
var same_side_count = 0  # сколько раз подряд выпала эта сторона
var moves_until_gust = WIND_EVERY  # сколько ходов осталось до порыва
var busy = false  # true, пока идёт порыв (в это время клики по плиткам игнорируются)
var just_gusted = false  # true с момента порыва до следующего хода: надпись напоминает, откуда дуло
var grid_w = 0  # размер поля в клетках: нужен, чтобы понять, где край
var grid_h = 0


# ---------- СТАРТ ----------

func start(new_grid_w, new_grid_h):
	grid_w = new_grid_w
	grid_h = new_grid_h
	Effects.init_sand_relief()
	moves_until_gust = WIND_EVERY
	if side_known():
		choose_side()
	changed.emit()


# Игрок знает заранее, откуда подует? (сторона постоянная или её показывают заранее)
func side_known():
	return FIXED_SIDE >= 0 or SHOW_SIDE


# Выбираем сторону следующего порыва: постоянную, если она задана,
# иначе случайно, но одна сторона не больше MAX_SAME_SIDE раз подряд
func choose_side():
	if FIXED_SIDE >= 0:
		side = FIXED_SIDE
		return

	var options = [Side.LEFT, Side.RIGHT, Side.TOP, Side.BOTTOM]
	if same_side_count >= MAX_SAME_SIDE:
		options.erase(side)

	var new_side = options.pick_random()
	if new_side == side:
		same_side_count += 1
	else:
		same_side_count = 1
	side = new_side


# ---------- ХОДЫ ----------

# Игрок сделал ход (main.gd вызывает это из use_move)
func on_move():
	if not ENABLED:
		return
	just_gusted = false
	moves_until_gust -= 1
	if moves_until_gust <= 0:
		gust()
	else:
		changed.emit()


# ---------- ПОРЫВ ----------

# Попадает ли клетка под порыв: всё поле или только крайний ряд с той стороны, откуда дует
func is_hit(cell):
	if WHOLE_FIELD:
		return true
	match side:
		Side.LEFT:
			return cell.x == 0
		Side.RIGHT:
			return cell.x == grid_w - 1
		Side.TOP:
			return cell.y == 0
		Side.BOTTOM:
			return cell.y == grid_h - 1
	return false


func gust():
	busy = true

	# Небольшая пауза: игрок видит результат своего хода, и только потом налетает ветер
	await get_tree().create_timer(GUST_DELAY).timeout

	# Если сторона не была известна заранее, она выпадает прямо сейчас
	if not side_known():
		choose_side()
	just_gusted = true
	changed.emit()  # надпись покажет «Порыв слева!»

	# Песчаная волна: вдоль ветра она длиной во весь экран, поперёк — тоже во весь экран
	var direction = DIRECTIONS[side]
	var along_x = side == Side.LEFT or side == Side.RIGHT
	var length = WAVE_SPAN_X if along_x else WAVE_SPAN_Z
	var width = WAVE_SPAN_Z if along_x else WAVE_SPAN_X
	Effects.spawn_sand_wave(get_parent(), direction, WAVE_CENTER, length, width, WAVE_FROM, WAVE_TO, WAVE_TIME)

	# Засыпаем откопанные плитки, которые задел порыв, — каждую в тот момент, когда до неё докатится фронт волны.
	# Плитки на полке и в полёте к ней ветер не трогает
	for item in get_parent().field_items():
		if item.is_dug_out() and is_hit(item.cell):
			var u = 0.5 + (item.global_position - WAVE_CENTER).dot(direction) / length  # где плитка вдоль волны (0..1)
			var delay = WAVE_TIME * (u - WAVE_FROM) / (WAVE_TO - WAVE_FROM)
			get_tree().create_timer(delay).timeout.connect(item.bury)

	await get_tree().create_timer(WAVE_TIME).timeout

	# Начинаем новый цикл: счётчик заново (и новая сторона, если она известна заранее).
	# Сторону прошлого порыва запоминаем для надписи до следующего хода
	moves_until_gust = WIND_EVERY
	last_side = side
	if side_known():
		choose_side()
	busy = false
	changed.emit()
