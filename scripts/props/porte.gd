@tool
class_name Porte
extends Area2D
## Une porte vers une autre salle : une zone invisible posée dans l'ouverture
## d'un mur. Quand le héros y entre, elle émet « player_entered ».
##
## Pour relier deux salles fixes, on pose une Porte dans chacune et on les
## fait pointer l'une vers l'autre dans l'Inspecteur : « Target Room » (la
## scène de l'autre salle) et « Target Door » (le nom de la porte d'arrivée).
## Dans le donjon, dont l'ordre change à chaque run, on choisit plutôt
## « Destination : Salle suivante » ou « Salle précédente ».
##
## « @tool » fait tourner ce script dans l'éditeur aussi : changer « Wall »
## dans l'Inspecteur tourne la zone et affiche ou cache l'arche tout de suite.

## Émis quand le héros entre dans la zone de la porte.
signal player_entered

## Où mène la porte.
##   SALLE_CHOISIE : la salle « Target Room », par la porte « Target Door » ;
##   SALLE_SUIVANTE / SALLE_PRECEDENTE : la salle suivante ou précédente du
##   donjon tiré pour ce run (voir GameState.dungeon). C'est la scène
##   principale qui fait le calcul : la porte ne connaît pas le run.
enum Destination { SALLE_CHOISIE, SALLE_SUIVANTE, SALLE_PRECEDENTE }

## Le mur où se trouve la porte. Seul le mur du haut a une arche dessinée :
## le pack 0x72 ne dessine les portes que de face.
enum Wall { HAUT, BAS, GAUCHE, DROITE }

@export var wall: Wall = Wall.HAUT:
	set(value):
		wall = value
		_update_look()

@export var destination: Destination = Destination.SALLE_CHOISIE

## La salle où mène la porte (seulement pour SALLE_CHOISIE).
@export_file("*.tscn") var target_room: String
## Le nom de la porte par laquelle on arrive dans cette salle-là.
@export var target_door: StringName

## Une porte fermée bloque le passage (le battant est dessiné sur le mur du
## haut). La sortie de la salle du boss est fermée jusqu'à sa mort.
@export var ouverte: bool = true:
	set(value):
		ouverte = value
		_update_look()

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
	if ouverte and body.is_in_group("player"):
		player_entered.emit()


## Ouvre la porte, avec une petite secousse. « animate » à false : ouverture
## immédiate (en revenant dans la salle du boss déjà vaincu, par exemple).
func open(animate: bool = true) -> void:
	if ouverte:
		return
	if not animate:
		ouverte = true
		return
	var battant: Sprite2D = $Battant
	var tween := create_tween()
	for i in 3:
		tween.tween_property(battant, "position:x", 1.0, 0.05)
		tween.tween_property(battant, "position:x", -1.0, 0.05)
	tween.tween_property(battant, "position:x", 0.0, 0.05)
	tween.tween_callback(func(): ouverte = true)


## La zone (32 × 16) est dessinée pour un mur horizontal : sur les murs de
## côté, on la tourne d'un quart de tour.
func _update_look() -> void:
	# Le setter de « wall » peut être appelé avant que les enfants existent
	# (au chargement de la scène) : on attend alors _ready().
	if not is_node_ready():
		return
	var horizontal := wall == Wall.HAUT or wall == Wall.BAS
	$CollisionShape2D.rotation = 0.0 if horizontal else PI / 2
	$Barriere/CollisionShape2D.rotation = $CollisionShape2D.rotation
	$Arche.visible = wall == Wall.HAUT
	$Battant.visible = wall == Wall.HAUT and not ouverte
	# La barrière est un mur invisible, actif seulement porte fermée.
	# set_deferred() : ce setter peut être appelé pendant un calcul physique.
	$Barriere/CollisionShape2D.set_deferred("disabled", ouverte)
