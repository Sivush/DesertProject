extends Node3D
## Полка: хранит собранные айтемы, раскладывает их по слотам и убирает тройки одинаковых.

const Effects = preload("res://scripts/effects.gd")


# ---------- СИГНАЛЫ (сообщения для main.gd) ----------

signal shelf_full  # полка заполнилась
signal triple_removed  # собралась и убралась тройка одинаковых айтемов


# ---------- НАСТРОЙКИ ----------

const SLOT_COUNT = 5  # сколько слотов на ковре
const SLOT_SPACING = 0.52  # ряд на корме широкого ковра; позиция от Carpet.front_slot_local
const SLOT_SCALE = 0.34
const PUNCH_SCALE = 0.38
# Запасной локаль камеры, если узла Carpet нет
const SLOT_Y_FALLBACK = -2.90
const SLOT_DEPTH_FALLBACK = -7.05
const ARRIVE_TIME = 0.34  # сколько секунд айтем летит в слот
const ARRIVE_WAIT = 0.42  # пауза после раскладки (чуть дольше полёта — успевает scale-punch)
const PUNCH_TIME = 0.07  # длительность плюха
const MERGE_TIME = 0.28  # тройка слетается в центр
const MERGE_SCALE = 0.06  # во сколько сжимаются шары к центру
const MERGE_GOLD = 36  # сколько золотых блёсток в момент сбора
const MERGE_LIFT = 0.2  # чуть поднять центр слёта к камере, чтобы взрыв был читаемее


# ---------- СОСТОЯНИЕ ----------

var items = []  # айтемы на полке по порядку слева направо
var busy = false  # true, пока идёт анимация (в это время клики по айтемам игнорируются)


# ---------- ПРОСТЫЕ ПРОВЕРКИ ----------

# Полка полностью занята?
func is_full():
	return items.size() >= SLOT_COUNT

# Этот айтем уже на полке?
func has_item(item):
	return items.has(item)


# ---------- ПОЗИЦИЯ СЛОТА ----------

# Где в мире находится слот с номером index.
# Слоты от переднего края ковра (камера → Carpet), иначе запасные константы.
func slot_position(index):
	var camera = get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.ZERO
	var carpet = camera.get_node_or_null("Carpet")
	var local_pos: Vector3
	if carpet != null and carpet.has_method("front_slot_local"):
		local_pos = carpet.front_slot_local(index, SLOT_COUNT, SLOT_SPACING)
	else:
		local_pos = Vector3(
			(index - (SLOT_COUNT - 1) / 2.0) * SLOT_SPACING,
			SLOT_Y_FALLBACK,
			SLOT_DEPTH_FALLBACK
		)
	return camera.global_transform * local_pos


# ---------- ДОБАВЛЕНИЕ АЙТЕМА ----------

func add_item(item):
	busy = true

	# Ищем место: если на полке уже есть айтемы такого же типа, ставим новый рядом с ними
	var insert_at = items.size()
	for i in items.size():
		if items[i].type == item.type:
			insert_at = i + 1
	items.insert(insert_at, item)

	# Отключаем физику и клики по айтему, пока он на полке
	item.freeze = true
	item.get_node("CollisionShape3D").set_deferred("disabled", true)

	# Раскладываем айтемы по слотам и ждём окончания анимации
	arrange()
	await get_tree().create_timer(ARRIVE_WAIT).timeout

	# Убираем тройки, если они собрались
	await remove_matches()
	busy = false

	# Если после этого полка всё ещё полная, игра проиграна
	if is_full():
		shelf_full.emit()


# ---------- РАСКЛАДКА ----------

# Прямой полёт в слот + scale-punch: в конце короткий «плюх» по размеру
func arrange():
	for i in items.size():
		var item = items[i]
		var mesh = item.get_node("MeshInstance3D")
		var target = slot_position(i)
		var punch = Vector3(PUNCH_SCALE, PUNCH_SCALE, PUNCH_SCALE)
		var settled = Vector3(SLOT_SCALE, SLOT_SCALE, SLOT_SCALE)

		var tween = create_tween()
		tween.set_trans(Tween.TRANS_QUAD)
		tween.set_ease(Tween.EASE_OUT)
		# Летит в слот и сжимается почти до размера полки
		tween.tween_property(item, "global_position", target, ARRIVE_TIME)
		tween.parallel().tween_property(mesh, "scale", punch, ARRIVE_TIME)
		# Плюх: чуть крупнее → финальный размер
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(mesh, "scale", settled, PUNCH_TIME)


# ---------- ТРОЙКИ ----------

# Убирает тройки: шары слетаются в центр группы → золотой взрыв → сдвиг оставшихся
func remove_matches():
	var cleared_any = false
	while true:
		var group = _find_triple()
		if group.is_empty():
			break
		cleared_any = true
		await _merge_triple(group)

	if cleared_any:
		arrange()
		await get_tree().create_timer(ARRIVE_WAIT * 0.6).timeout


# Первые три айтема одного типа, которых хватает на тройку
func _find_triple():
	var counts = {}
	for item in items:
		counts[item.type] = counts.get(item.type, 0) + 1

	for type in counts:
		if counts[type] >= 3:
			var group = []
			for item in items:
				if item.type == type:
					group.append(item)
					if group.size() == 3:
						return group
	return []


# Слёт трёх шаров в центр, золото, удаление
func _merge_triple(group):
	for item in group:
		items.erase(item)

	var center = Vector3.ZERO
	for item in group:
		center += item.global_position
	center /= float(group.size())
	center.y += MERGE_LIFT

	var shrink = Vector3(MERGE_SCALE, MERGE_SCALE, MERGE_SCALE)
	for item in group:
		var mesh = item.get_node("MeshInstance3D")
		var tween = create_tween()
		tween.set_parallel(true)
		tween.set_trans(Tween.TRANS_QUAD)
		tween.set_ease(Tween.EASE_IN)
		tween.tween_property(item, "global_position", center, MERGE_TIME)
		tween.tween_property(mesh, "scale", shrink, MERGE_TIME)

	await get_tree().create_timer(MERGE_TIME).timeout

	Effects.spawn_gold(get_parent(), center, MERGE_GOLD, group[0].gem_color)
	for item in group:
		item.queue_free()

	triple_removed.emit()
