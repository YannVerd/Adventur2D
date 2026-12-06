@tool
class_name Porte
extends Area2D
## Une porte vers une autre salle : une zone invisible posée dans l'ouverture
## d'un mur. Quand le héros y entre, elle émet « player_entered ».
##
## Pour relier deux salles, on pose une Porte dans chacune et on les fait
## pointer l'une vers l'autre dans l'Inspecteur : « Target Room » (la scène
## de l'autre salle) et « Target Door » (le nom de la porte d'arrivée).
##
## « @tool » fait tourner ce script dans l'éditeur aussi : changer « Wall »
## dans l'Inspecteur tourne la zone et affiche ou cache l'arche tout de suite.

## Émis quand le héros entre dans la zone de la porte.
signal player_entered

## Le mur où se trouve la porte. Seul le mur du haut a une arche dessinée :
## le pack 0x72 ne dessine les portes que de face.
enum Wall { HAUT, BAS, GAUCHE, DROITE }

@export var wall: Wall = Wall.HAUT:
	set(value):
		wall = value
		_update_look()

## La salle où mène la porte.
@export_file("*.tscn") var target_room: String
## Le nom de la porte par laquelle on arrive dans cette salle-là.
@export var target_door: StringName

## Distance entre la porte et l'endroit où le héros apparaît en arrivant.
## Il doit être hors de la zone, sinon il repartirait aussitôt.
@export var arrival_distance: float = 32.0


func _ready() -> void:
	_update_look()
	# Engine.is_editor_hint() est vrai quand le script tourne dans l'éditeur :
	# là, on ne veut que l'apparence, pas la détection du héros.
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


## Direction qui va de la porte vers l'intérieur de la salle.
func get_inward_direction() -> Vector2:
	match wall:
		Wall.HAUT:
			return Vector2.DOWN
		Wall.BAS:
			return Vector2.UP
		Wall.GAUCHE:
			return Vector2.RIGHT
		_:
			return Vector2.LEFT


## Endroit où le héros apparaît quand il arrive par cette porte.
func get_arrival_position() -> Vector2:
	return global_position + get_inward_direction() * arrival_distance


func _on_body_entered(body: Node2D) -> void:
	# Les gobelins aussi sont des corps physiques : on ne réagit qu'au héros.
	if body.is_in_group("player"):
		player_entered.emit()


## La zone (32 × 16) est dessinée pour un mur horizontal : sur les murs de
## côté, on la tourne d'un quart de tour.
func _update_look() -> void:
	# Le setter de « wall » peut être appelé avant que les enfants existent
	# (au chargement de la scène) : on attend alors _ready().
	if not is_node_ready():
		return
	var horizontal := wall == Wall.HAUT or wall == Wall.BAS
	$CollisionShape2D.rotation = 0.0 if horizontal else PI / 2
	$Arche.visible = wall == Wall.HAUT
