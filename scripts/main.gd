extends Node2D
## Scène principale : une salle, le héros, l'interface (HUD) et l'écran Game Over.
##
## C'est elle qui relie les morceaux entre eux : le héros émet des signaux,
## le HUD et le Game Over y réagissent, sans se connaître les uns les autres.

@onready var room := $Salle01
@onready var player := $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var hud := $HUD
@onready var game_over := $GameOver


func _ready() -> void:
	_limit_camera_to(room.get_bounds())

	# Les cœurs suivent les PV du héros…
	player.health_changed.connect(hud.update_hearts)
	player.health_changed.connect(func(_health, _max_health): hud.shake())
	# … et on les dessine une première fois, avant tout coup reçu.
	hud.update_hearts(player.health, player.max_health)

	# À la mort du héros, l'écran Game Over prend le relais.
	player.died.connect(game_over.open)


## Empêche la caméra de montrer ce qui dépasse de la salle (le vide noir).
## Elle suit le héros, mais s'arrête quand elle atteint un bord.
func _limit_camera_to(bounds: Rect2) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
