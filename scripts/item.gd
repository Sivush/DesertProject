extends RigidBody3D
## Один айтем (глянцевый шар). Скрипт прикреплён к корневому узлу сцены Item.tscn.

const Effects = preload("res://scripts/effects.gd")


# ---------- УРОВНИ В ПЕСКЕ ----------
# 0 = лежит на песке, 1 = только верхушка, 2 = полностью под песком (копать)

enum Burial { ON_SAND, TIP, BURIED }

# Поверхность песка ≈ 0.25, радиус ≈ 0.45
const HEIGHT_ON_SAND = 0.70  # лежит сверху
const HEIGHT_TIP = -0.05  # чуть верхушка побольше (было -0.15)
const HEIGHT_BURIED = -0.2  # ещё глубже + плотный песок с искрами

const COVER_Y = 0.5  # локальная высота слоя песка над центром шара (как в фабрике)

const BURIAL_HEIGHTS = [HEIGHT_ON_SAND, HEIGHT_TIP, HEIGHT_BURIED]
const BURIAL_TILTS = [0.0, 10.0, 14.0]
const BURIAL_DIGS = [0, 0, 1]
const BURIAL_COVER = [0.0, 0.0, 0.98]

const DIG_HEIGHTS = [HEIGHT_ON_SAND, HEIGHT_BURIED, HEIGHT_BURIED]
const DIG_TILTS = [0, 14, 14]
const COVER_ALPHA = [0.0, 0.98, 0.99]
const GOLD_BURST = 15
const GOLD_BURST_FULL = 40


var type = 0
var digs = 0
var cell = Vector2i.ZERO
var gem_color = Color(1.0, 0.9, 0.45)
var burial = Burial.TIP


func setup(new_type, new_digs, new_color = Color(1.0, 0.9, 0.45)):
	type = new_type
	digs = new_digs
	gem_color = new_color
	freeze = true
	update_shadow()


func update_shadow():
	get_node("MeshInstance3D").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func place(x, z, burial_level = -1):
	if burial_level < 0:
		burial_level = [Burial.ON_SAND, Burial.TIP, Burial.BURIED].pick_random()
	apply_burial(burial_level)
	position = Vector3(x, BURIAL_HEIGHTS[burial], z)
	rotation_degrees = Vector3(0, randf_range(0, 360), BURIAL_TILTS[burial])


func apply_burial(burial_level):
	burial = burial_level
	digs = BURIAL_DIGS[burial]
	update_shadow()
	if has_node("Cover"):
		var cover = get_node("Cover")
		cover.position = Vector3(0, COVER_Y, 0)
		cover.scale = Vector3.ONE
		cover.mesh.material.set_shader_parameter("alpha", BURIAL_COVER[burial])


func randomize_burial():
	# Чаще закопанные при респавне с дрейфа
	var roll = randf()
	var level = Burial.BURIED
	if roll < 0.10:
		level = Burial.ON_SAND
	elif roll < 0.30:
		level = Burial.TIP
	apply_burial(level)
	position.y = BURIAL_HEIGHTS[burial]
	rotation_degrees.z = BURIAL_TILTS[burial]


func is_dug_out():
	return digs <= 0


func dig():
	var effect_pos = Vector3(global_position.x, 0.3, global_position.z)
	Effects.spawn_dust(get_parent(), effect_pos)

	digs -= 1
	burial = Burial.ON_SAND
	update_shadow()

	if digs == 0:
		Effects.spawn_gold(get_parent(), effect_pos, GOLD_BURST_FULL, gem_color)
	else:
		Effects.spawn_gold(get_parent(), effect_pos, GOLD_BURST, gem_color)

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", DIG_HEIGHTS[max(digs, 0)], 0.25)
	tween.tween_property(self, "rotation_degrees:z", DIG_TILTS[max(digs, 0)], 0.25)
	var cover = get_node("Cover")
	cover.position = Vector3(0, COVER_Y, 0)
	cover.scale = Vector3.ONE
	tween.tween_property(cover.mesh.material, "shader_parameter/alpha", COVER_ALPHA[max(digs, 0)], 0.25)


func bury():
	Effects.spawn_dust(get_parent(), Vector3(global_position.x, 0.3, global_position.z))

	digs = 1
	burial = Burial.BURIED
	update_shadow()

	var tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "position:y", HEIGHT_BURIED, 0.3)
	tween.tween_property(self, "rotation_degrees:z", BURIAL_TILTS[Burial.BURIED], 0.3)
	var cover = get_node("Cover")
	cover.position = Vector3(0, COVER_Y, 0)
	cover.scale = Vector3.ONE
	tween.tween_property(cover.mesh.material, "shader_parameter/alpha", COVER_ALPHA[1], 0.3)
