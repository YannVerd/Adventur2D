extends CharacterBody2D
## Le héros : se déplace dans 8 directions, s'anime dans 4 directions,
## donne des coups d'épée et perd des points de vie au contact des monstres.

## Émis quand les points de vie changent. Le HUD s'y branche (dans main.gd)
## pour afficher les cœurs, sans que le héros ait besoin de le connaître.
signal health_changed(health: int, max_health: int)
## Émis quand les points de vie tombent à 0.
signal died

## Vitesse de déplacement, en pixels par seconde.
@export var speed: float = 80.0

## Dernière direction regardée : bas, haut, gauche ou droite.
## On la garde même à l'arrêt, pour savoir dans quel sens frapper.
var facing := Vector2.DOWN

## Points de vie maximum, et points de vie actuels.
@export var max_health: int = 5
@onready var health: int = max_health

## Vitesse du recul quand un monstre nous touche, et son freinage.
@export var knockback_speed: float = 200.0
@export var knockback_friction: float = 1000.0
## Vitesse de recul en cours. Vector2.ZERO = pas de recul.
var knockback := Vector2.ZERO

## Vrai pendant un coup d'épée : le héros s'arrête le temps de frapper.
var is_attacking := false

# « @onready » : la variable est remplie quand le nœud entre dans la scène,
# une fois que ses enfants existent. « $AnimatedSprite2D » = l'enfant de ce nom.
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
## Pivot de l'épée : on le tourne vers la direction regardée avant chaque coup.
@onready var sword: Node2D = $Epee
## Joue l'animation « attaque » : balayage de la lame et activation de la Hitbox.
@onready var animation_player: AnimationPlayer = $AnimationPlayer
## Zone qui reçoit les coups des monstres (couche 3 « attaques_ennemis »).
@onready var hurtbox: Hurtbox = $Hurtbox

## Tween du clignotement pendant l'invincibilité, pour pouvoir l'arrêter.
var _blink_tween: Tween


func _ready() -> void:
	# « animation_finished » est émis quand une animation non bouclée se termine.
	animation_player.animation_finished.connect(_on_animation_finished)
	hurtbox.hurt.connect(_on_hurt)
	hurtbox.invincibility_started.connect(_start_blinking)
	hurtbox.invincibility_ended.connect(_stop_blinking)


func _physics_process(delta: float) -> void:
	# Touché : on est repoussé, sans contrôle, jusqu'à ce que le recul s'épuise.
	# move_toward() rapproche le vecteur de zéro d'un pas fixe à chaque image.
	if knockback != Vector2.ZERO:
		velocity = knockback
		knockback = knockback.move_toward(Vector2.ZERO, knockback_friction * delta)
		move_and_slide()
		return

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


## Place le héros à l'entrée d'une salle, tourné dans la direction donnée,
## sans élan ni recul hérités de la salle précédente.
func place_at(new_position: Vector2, direction: Vector2) -> void:
	global_position = new_position
	velocity = Vector2.ZERO
	knockback = Vector2.ZERO
	facing = direction
	_update_animation(false)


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


func _on_hurt(attacker: Hitbox) -> void:
	if health == 0:
		return  # Déjà mort : on attend l'écran Game Over.
	health = maxi(health - attacker.damage, 0)
	health_changed.emit(health, max_health)

	# Repoussé dans la direction opposée au monstre.
	knockback = (global_position - attacker.global_position).normalized() * knockback_speed

	if health == 0:
		_die()


## Clignotement pendant l'invincibilité : un Tween qui boucle (set_loops())
## et fait varier la transparence du sprite.
func _start_blinking() -> void:
	_blink_tween = create_tween().set_loops()
	_blink_tween.tween_property(sprite, "modulate:a", 0.2, 0.05)
	_blink_tween.tween_property(sprite, "modulate:a", 1.0, 0.05)


func _stop_blinking() -> void:
	if _blink_tween:
		_blink_tween.kill()
	sprite.modulate.a = 1.0


func _die() -> void:
	# Plus de contrôle ni de coups reçus. set_deferred() : on ne change pas
	# une zone physique au milieu du signal physique qui nous a appelés.
	set_physics_process(false)
	hurtbox.set_deferred("monitoring", false)
	_stop_blinking()
	sprite.play("idle_side" if facing.x != 0 else "idle_down")
	sprite.stop()

	# Petite chute : le héros bascule sur le côté et rougit.
	# parallel() : les deux propriétés changent en même temps.
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", PI / 2, 0.4) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "modulate", Color(1, 0.4, 0.4), 0.4)

	# La scène principale écoute ce signal pour afficher le Game Over.
	died.emit()
