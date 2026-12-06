extends Node3D
## Полка: шары садятся на корму ковра (между камерой и тканью).

const Effects = preload("res://scripts/effects.gd")


signal shelf_full
signal triple_removed


const SLOT_COUNT = 5
const SLOT_SPACING = 0.55
const SLOT_SCALE = 0.46
const PUNCH_SCALE = 0.52
# Запасной ряд в локали камеры: ближе камеры, чем ковёр z=-6.7
const SLOT_Y_FALLBACK = -2.40
const SLOT_DEPTH_FALLBACK = -6.35
const ARRIVE_TIME = 0.34
const ARRIVE_WAIT = 0.42
const PUNCH_TIME = 0.07
const MERGE_TIME = 0.28
const MERGE_SCALE = 0.06
const MERGE_GOLD = 36
const MERGE_LIFT = 0.12


var items = []
var busy = false


func is_full():
	return items.size() >= SLOT_COUNT


func has_item(item):
	return items.has(item)


func _camera() -> Camera3D:
	return get_viewport().get_camera_3d()


func _carpet() -> Node3D:
	var camera = _camera()
	if camera == null:
		return null
	return camera.get_node_or_null("Carpet") as Node3D


func slot_position(index: int) -> Vector3:
	var camera = _camera()
	if camera == null:
		return Vector3.ZERO
	var carpet = _carpet()
	var local_pos: Vector3
	if carpet != null and carpet.has_method("front_slot_local"):
		# front_slot в локали ковра → в локаль камеры (ковёр — ребёнок камеры)
		local_pos = carpet.transform * carpet.front_slot_local(index, SLOT_COUNT, SLOT_SPACING)
	else:
		local_pos = Vector3(
			(index - (SLOT_COUNT - 1) / 2.0) * SLOT_SPACING,
			SLOT_Y_FALLBACK,
			SLOT_DEPTH_FALLBACK
		)
	return camera.global_transform * local_pos


func add_item(item):
	busy = true

	var insert_at = items.size()
	for i in items.size():
		if items[i].type == item.type:
			insert_at = i + 1
	items.insert(insert_at, item)

	_prepare_for_shelf(item)

	arrange()
	await get_tree().create_timer(ARRIVE_WAIT).timeout

	await remove_matches()
	busy = false

	if is_full():
		shelf_full.emit()


func _prepare_for_shelf(item) -> void:
	item.freeze = true
	item.linear_velocity = Vector3.ZERO
	item.angular_velocity = Vector3.ZERO
	item.rotation = Vector3.ZERO
	item.gravity_scale = 0.0
	if item.has_node("CollisionShape3D"):
		item.get_node("CollisionShape3D").set_deferred("disabled", true)
	if item.has_node("Cover"):
		var cover = item.get_node("Cover")
		cover.visible = false
		if cover.mesh and cover.mesh.material:
			cover.mesh.material.set_shader_parameter("alpha", 0.0)


func arrange():
	for i in items.size():
		var item = items[i]
		if not is_instance_valid(item):
			continue
		_prepare_for_shelf(item)
		# Остаёмся в дереве сцены (не child ковра) — стабильный global_position
		var mesh = item.get_node("MeshInstance3D")
		var target = slot_position(i)
		var punch = Vector3(PUNCH_SCALE, PUNCH_SCALE, PUNCH_SCALE)
		var settled = Vector3(SLOT_SCALE, SLOT_SCALE, SLOT_SCALE)

		var tween = create_tween()
		tween.set_trans(Tween.TRANS_QUAD)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(item, "global_position", target, ARRIVE_TIME)
		tween.parallel().tween_property(item, "rotation", Vector3.ZERO, ARRIVE_TIME)
		tween.parallel().tween_property(mesh, "scale", punch, ARRIVE_TIME)
		tween.set_trans(Tween.TRANS_BACK)
		tween.set_ease(Tween.EASE_OUT)
		tween.tween_property(mesh, "scale", settled, PUNCH_TIME)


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


func _merge_triple(group):
	for item in group:
		items.erase(item)

	var center = Vector3.ZERO
	for item in group:
		center += item.global_position
	center /= float(group.size())
	var camera = _camera()
	if camera != null:
		center += camera.global_transform.basis.z * (-MERGE_LIFT)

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
