extends Node2D
## Scène principale : la salle en cours, le héros, l'interface (HUD), le
## fondu entre les salles et l'écran Game Over.
##
## Le héros, le HUD et le Game Over restent en place pendant tout le run ;
## seule la salle change. Quand le héros passe une porte, on détruit la salle
## actuelle et on instancie la suivante à partir de sa scène (.tscn). Ce que
## la salle détruite doit « se rappeler » est gardé dans GameState.

@onready var player := $Player
@onready var camera: Camera2D = $Player/Camera2D
@onready var hud := $HUD
@onready var game_over := $GameOver
@onready var transition := $Transition

## La salle affichée. Elle est créée par le code, pas posée dans main.tscn.
var room: Room

## Vrai pendant un changement de salle, pour ignorer une seconde porte.
var _is_changing_room := false


func _ready() -> void:
	# Les cœurs suivent les PV du héros…
	player.health_changed.connect(hud.update_hearts)
	player.health_changed.connect(func(_health, _max_health): hud.shake())
	# … et on les dessine une première fois, avant tout coup reçu.
	hud.update_hearts(player.health, player.max_health)

	# Le compteur d'éclats suit GameState, qui survit aux morts : on affiche
	# tout de suite ceux déjà gagnés lors des runs précédents.
	GameState.eclats_changed.connect(hud.update_eclats)
	hud.update_eclats(GameState.eclats)

	# À la mort du héros, l'écran Game Over prend le relais.
	player.died.connect(game_over.open)

	# On démarre dans la salle notée par GameState : la première salle en
	# début de run.
	_load_room(GameState.current_room, GameState.entry_door)


## Le héros a franchi une porte : fondu au noir, changement de salle, retour.
func _on_door_entered(door: Porte) -> void:
	if _is_changing_room:
		return
	_is_changing_room = true

	# La pause fige tout (héros, monstres, minuteurs) pendant le fondu. Le
	# voile continue de tourner car son « Process > Mode » vaut « Always ».
	get_tree().paused = true
	await transition.fade_out()
	var target := _resolve_door(door)
	_load_room(target[0], target[1])
	await transition.fade_in()
	get_tree().paused = false

	_is_changing_room = false


## Où mène la porte : [chemin de la salle, nom de la porte d'arrivée].
## Les portes du donjon ne connaissent pas leur destination à l'avance : elle
## dépend de l'ordre des salles tiré pour ce run, que GameState connaît.
func _resolve_door(door: Porte) -> Array:
	match door.destination:
		Porte.Destination.SALLE_SUIVANTE:
			# On entre dans la salle suivante par sa porte sud…
			return [GameState.next_room(GameState.current_room), GameState.ENTRY_DOOR]
		Porte.Destination.SALLE_PRECEDENTE:
			# … et on revient dans la précédente par sa porte nord.
			return [GameState.previous_room(GameState.current_room), GameState.EXIT_DOOR]
		_:
			return [door.target_room, door.target_door]


## Remplace la salle actuelle par celle de la scène « room_path », et place
## le héros devant la porte « door_name » (ou au départ si elle est vide).
func _load_room(room_path: String, door_name: StringName) -> void:
	if room:
		# remove_child() la retire de l'arbre tout de suite ; queue_free()
		# libère sa mémoire à la fin de l'image.
		remove_child(room)
		room.queue_free()

	# load() lit la scène sur le disque, instantiate() en fabrique une copie.
	room = load(room_path).instantiate()
	add_child(room)
	# Premier enfant : la salle est dessinée sous le héros et l'interface.
	move_child(room, 0)
	room.door_entered.connect(_on_door_entered)

	# Revenir au village par une porte termine le run : le donjon est remis à
	# neuf et le héros soigné. Éclats et compétences, eux, restent.
	if room_path == GameState.FIRST_ROOM and not door_name.is_empty():
		GameState.new_run()
		player.heal_full()
	GameState.enter_room(room_path, door_name)

	if door_name.is_empty():
		player.place_at(room.get_start_position(), Vector2.DOWN)
	else:
		var door := room.get_door(door_name)
		player.place_at(door.get_arrival_position(), door.get_inward_direction())

	hud.update_room(GameState.room_number(room_path), GameState.dungeon.size())
	_connect_boss()

	_limit_camera_to(room.get_bounds())
	# Sans ça, la caméra glisserait depuis l'ancienne position du héros.
	camera.reset_smoothing()


## Si la salle a un boss (groupe « boss »), sa barre de vie apparaît en bas
## de l'écran et suit ses points de vie. Sinon, on la cache.
func _connect_boss() -> void:
	hud.hide_boss()
	if room.has_signal(&"boss_defeated"):
		room.boss_defeated.connect(hud.show_message.bind("Victoire !", 2.5))
	# Un boss déjà vaincu pendant ce run a été retiré par la salle : il n'est
	# plus dans le groupe, et la barre reste cachée.
	for boss in get_tree().get_nodes_in_group(&"boss"):
		hud.show_boss(boss.display_name, boss.health, boss.max_health)
		boss.health_changed.connect(hud.update_boss)
		boss.died.connect(hud.hide_boss)


## Empêche la caméra de montrer ce qui dépasse de la salle (le vide noir).
## Elle suit le héros, mais s'arrête quand elle atteint un bord.
func _limit_camera_to(bounds: Rect2) -> void:
	camera.limit_left = int(bounds.position.x)
	camera.limit_top = int(bounds.position.y)
	camera.limit_right = int(bounds.end.x)
	camera.limit_bottom = int(bounds.end.y)
