extends CharacterBody2D
## Le héros : se déplace dans 8 directions et s'anime dans 4 directions.

## Vitesse de déplacement, en pixels par seconde.
@export var speed: float = 80.0

## Dernière direction regardée : bas, haut, gauche ou droite.
## On la garde même à l'arrêt, pour savoir dans quel sens frapper plus tard.
var facing := Vector2.DOWN

# « @onready » : la variable est remplie quand le nœud entre dans la scène,
# une fois que ses enfants existent. « $AnimatedSprite2D » = l'enfant de ce nom.
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


func _physics_process(_delta: float) -> void:
	# Les actions « move_* » sont définies dans Projet > Paramètres du projet >
	# Contrôles : ZQSD (touches physiques), flèches et stick gauche de manette.
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * speed
	move_and_slide()

	if direction != Vector2.ZERO:
		facing = _to_four_directions(direction)
	_update_animation(direction != Vector2.ZERO)


## Ramène une direction quelconque (y compris en diagonale) à l'une des 4
## directions : on garde l'axe dominant. En diagonale parfaite, le côté gagne.
func _to_four_directions(direction: Vector2) -> Vector2:
	if absf(direction.x) >= absf(direction.y):
		return Vector2.RIGHT if direction.x > 0 else Vector2.LEFT
	return Vector2.DOWN if direction.y > 0 else Vector2.UP


## Choisit l'animation selon l'état (« idle » ou « run ») et la direction.
## Les noms suivent le modèle « état_direction » : idle_down, run_side…
func _update_animation(is_moving: bool) -> void:
	var state := "run" if is_moving else "idle"
	var suffix := "side"
	if facing == Vector2.DOWN:
		suffix = "down"
	elif facing == Vector2.UP:
		suffix = "up"
	else:
		# Une seule animation de profil (tournée vers la droite) :
		# on la retourne en miroir quand le héros va à gauche.
		sprite.flip_h = facing == Vector2.LEFT

	# play() ne redémarre pas une animation déjà en cours : on peut l'appeler
	# à chaque image sans casser le cycle.
	sprite.play(state + "_" + suffix)
