extends Node2D
## Scène principale : une salle et le héros.

@onready var room := $Salle01
@onready var camera: Camera2D = $Player/Camera2D


func _ready() -> void:
	_limit_camera_to(room.get_bounds())


## Empêche la caméra de montrer ce qui dépasse de la salle (le vide noir).
## Elle suit le héros, mais s'arrête quand elle atteint un bord.
func _limit_camera_to(bounds: Rect2) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
