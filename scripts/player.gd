extends CharacterBody2D
## Le héros : se déplace dans 8 directions, s'anime dans 4 directions
## et donne des coups d'épée.

## Vitesse de déplacement, en pixels par seconde.
@export var speed: float = 80.0

## Dernière direction regardée : bas, haut, gauche ou droite.
## On la garde même à l'arrêt, pour savoir dans quel sens frapper.
var facing := Vector2.DOWN

## Vrai pendant un coup d'épée : le héros s'arrête le temps de frapper.
var is_attacking := false

# « @onready » : la variable est remplie quand le nœud entre dans la scène,
# une fois que ses enfants existent. « $AnimatedSprite2D » = l'enfant de ce nom.
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
## Pivot de l'épée : on le tourne vers la direction regardée avant chaque coup.
@onready var sword: Node2D = $Epee
## Joue l'animation « attaque » : balayage de la lame et activation de la Hitbox.
@onready var animation_player: AnimationPlayer = $AnimationPlayer


func _ready() -> void:
	# « animation_finished » est émis quand une animation non bouclée se termine.
	animation_player.animation_finished.connect(_on_animation_finished)


func _physics_process(_delta: float) -> void:
	if is_attacking:
		return

	# « just_pressed » : vrai seulement à l'image où la touche est enfoncée.
	# Garder la touche appuyée ne déclenche donc pas une rafale de coups.
	if Input.is_action_just_pressed("attack"):
		_attack()
		return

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


## Lance un coup d'épée dans la direction regardée.
## Toute l'animation (lame qui balaie, Hitbox active quelques centièmes de
## seconde) est décrite dans l'AnimationPlayer : ouvre-le dans l'éditeur pour
## voir la piste de chaque propriété sur la ligne de temps.
func _attack() -> void:
	is_attacking = true
	velocity = Vector2.ZERO
	_update_animation(false)

	# L'animation est dessinée pour un coup vers la droite (angle 0).
	# On tourne tout le pivot : 90° vers le bas, 180° à gauche, -90° vers le haut.
	sword.rotation = facing.angle()

	# Vers le haut, l'épée passe derrière le héros. Entre nœuds frères, Godot
	# dessine dans l'ordre de l'arbre : on place l'épée en premier enfant
	# (dessinée avant le sprite, donc dessous) ou en dernier (par-dessus).
	move_child(sword, 0 if facing == Vector2.UP else -1)

	# stop() puis play() : rejoue depuis le début même si l'animation tournait.
	animation_player.stop()
	animation_player.play("attaque")


func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name == &"attaque":
		is_attacking = false
