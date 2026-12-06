extends Ennemi
## Le démon : le premier boss, au bout du donjon.
##
## Il suit un cycle simple, une petite machine à états comme celle du héros :
##   POURSUITE : il marche lentement vers le héros ;
##   PREPARATION : il s'arrête et rougit (le joueur doit réagir !) ;
##   CHARGE : il fonce en ligne droite jusqu'à un mur ou la fin de l'élan ;
##   REPOS : il souffle un instant… c'est le moment de frapper.
## Sous la moitié de ses points de vie, il enrage : il va plus vite et
## lance un cercle de boules de feu à la fin de chaque charge.

enum State { POURSUITE, PREPARATION, CHARGE, REPOS }

## Nom affiché au-dessus de la barre de vie.
@export var display_name: String = "Démon"
## La scène de la boule de feu (scenes/enemies/boule_de_feu.tscn).
@export var projectile_scene: PackedScene
## Vitesse pendant la charge.
@export var charge_speed: float = 200.0
## Durée maximale d'une charge, en secondes.
@export var charge_duration: float = 0.7
## Durée de chaque état (en secondes), hors charge.
@export var chase_time: float = 2.2
@export var prepare_time: float = 0.6
@export var rest_time: float = 0.9
## Nombre de boules de feu du cercle, une fois enragé.
@export var fireball_count: int = 8

var state := State.REPOS
## Temps restant dans l'état en cours.
var _state_time := 1.0
## Direction de la charge, choisie à la fin de la préparation.
var _charge_direction := Vector2.ZERO


## Vrai sous la moitié des points de vie.
func is_enraged() -> bool:
	return health * 2 <= max_health


func _get_movement(delta: float) -> Vector2:
	if not is_instance_valid(target):
		return Vector2.ZERO
	_state_time -= delta
	match state:
		State.POURSUITE:
			if _state_time <= 0.0:
				_change_state(State.PREPARATION)
			var factor := 1.4 if is_enraged() else 1.0
			return (target.global_position - global_position).normalized() * speed * factor
		State.PREPARATION:
			if _state_time <= 0.0:
				_change_state(State.CHARGE)
			return Vector2.ZERO
		State.CHARGE:
			# get_slide_collision_count() : combien de choses il a heurtées
			# au dernier move_and_slide(). Un mur arrête la charge.
			if _state_time <= 0.0 or get_slide_collision_count() > 0:
				_change_state(State.REPOS)
				return Vector2.ZERO
			return _charge_direction * charge_speed
		_:
			if _state_time <= 0.0:
				_change_state(State.POURSUITE)
			return Vector2.ZERO


func _change_state(new_state: State) -> void:
	state = new_state
	match state:
		State.POURSUITE:
			_state_time = chase_time
		State.PREPARATION:
			_state_time = prepare_time
			# Il rougit de plus en plus : le signal qu'il va charger.
			create_tween().tween_property(sprite, "modulate", Color(2.2, 0.6, 0.6), prepare_time)
		State.CHARGE:
			_state_time = charge_duration
			_charge_direction = (target.global_position - global_position).normalized()
			sprite.flip_h = _charge_direction.x < 0
		State.REPOS:
			_state_time = rest_time
			sprite.modulate = Color.WHITE
			if is_enraged():
				_fire_ring()


## Lance « fireball_count » boules de feu tout autour de lui.
func _fire_ring() -> void:
	var origin := global_position + Vector2(0, -14)
	# Un petit décalage au hasard pour que le cercle change à chaque fois.
	var offset := randf() * TAU
	for i in fireball_count:
		var angle := offset + TAU * i / fireball_count
		Projectile.tirer(projectile_scene, get_parent(), origin, Vector2.from_angle(angle))


func _update_animation() -> void:
	super()
	# Pendant la préparation, il fait face au héros.
	if state == State.PREPARATION and is_instance_valid(target):
		sprite.flip_h = target.global_position.x < global_position.x


func _flash() -> void:
	# Pendant la préparation, on garde sa couleur rouge d'avertissement.
	if state != State.PREPARATION:
		super()


## Une mort plus spectaculaire que celle d'un simple monstre.
func _die() -> void:
	is_dead = true
	died.emit()
	Eclat.lacher(get_parent(), global_position, randi_range(eclats_min, eclats_max))
	$CollisionShape2D.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hitbox.set_deferred("monitorable", false)

	var tween := create_tween()
	# Il clignote une dizaine de fois, puis s'efface en grossissant.
	for i in 6:
		tween.tween_property(sprite, "modulate", Color(3, 3, 3), 0.08)
		tween.tween_property(sprite, "modulate", Color(1, 0.3, 0.3), 0.08)
	tween.tween_property(sprite, "scale", Vector2(1.5, 1.5), 0.3)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.3)
	tween.tween_callback(queue_free)
