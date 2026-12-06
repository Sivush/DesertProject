extends Node3D
## Лаборатория: ковёр вдоль Z, наполовину уходит за низ кадра.


func _ready():
	var cam: Camera3D = $Camera3D
	cam.position = Vector3(0.0, 3.7, 4.8)
	cam.rotation_degrees = Vector3(-50.0, 0.0, 0.0)
	cam.fov = 52.0
	cam.current = true
