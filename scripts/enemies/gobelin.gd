extends CharacterBody2D
## Un gobelin : le premier monstre. Il attend, poursuit le héros quand celui-ci
## s'approche, recule quand on le frappe et meurt après quelques coups.
## Il fait mal au contact grâce à sa Hitbox (couche 3 « attaques_ennemis »).
##
## Toute la scène est réutilisable : on l'instancie autant de fois qu'on veut,
## et chaque copie a ses propres points de vie. Les variables « @export »
## se règlent copie par copie dans l'Inspecteur.

## Émis à la mort. La salle s'y branche pour que GameState retienne que ce
## gobelin est mort (voir room.gd).
signal died

## Vitesse de poursuite, en pixels par seconde (le héros va à 80).
@export var speed: float = 40.0
## Points de vie : un coup d'épée en retire 1.
@export var health: int = 3
## Distance, en pixels, à partir de laquelle il repère le héros.
@export var detection_radius: float = 100.0
## Vitesse du recul quand il est touché.
@export var knockback_speed: float = 180.0
## Freinage du recul, en pixels par seconde, chaque seconde.
@export var knockback_friction: float = 900.0
## Nombre d'éclats lâchés à la mort, tiré au hasard entre ces deux valeurs.
@export var eclats_min: int = 1
@export var eclats_max: int = 2

## Vitesse de recul en cours. Vector2.ZERO = pas de recul, il peut marcher.
var knockback := Vector2.ZERO

## Le héros, retrouvé grâce au groupe « player » (voir _ready).
var target: Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox


func _ready() -> void:
	hurtbox.hurt.connect(_on_hurt)
	# Les groupes sont des étiquettes posées sur les nœuds (onglet Nœud >
	# Groupes). Le héros porte l'étiquette « player » : on le retrouve ainsi
	# sans connaître son chemin dans l'arbre de la scène.
	target = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	if knockback != Vector2.ZERO:
		# Pendant le recul, il ne contrôle plus ses mouvements : il glisse
		# en freinant peu à peu, puis reprend la poursuite.
		velocity = knockback
		knockback = knockback.move_toward(Vector2.ZERO, knockback_friction * delta)
	else:
		velocity = _chase_direction() * speed

	move_and_slide()
	_update_animation()


## Direction vers le héros s'il est assez proche, sinon Vector2.ZERO (il attend).
func _chase_direction() -> Vector2:
	# is_instance_valid() : vrai si le nœud existe encore (pas supprimé).
	if not is_instance_valid(target):
		return Vector2.ZERO
	var to_target := target.global_position - global_position
	if to_target.length() > detection_radius:
		return Vector2.ZERO
	# normalized() garde la direction mais ramène la longueur à 1 :
	# multiplié par « speed », on avance à la même vitesse dans tous les sens.
	return to_target.normalized()


func _update_animation() -> void:
	if velocity.length() > 1.0:
		sprite.play("run")
	else:
		sprite.play("idle")
	# Le sprite regarde à droite : on le retourne quand il va à gauche.
	# Pendant le recul on garde son orientation, il fait toujours face au héros.
	if knockback == Vector2.ZERO and absf(velocity.x) > 1.0:
		sprite.flip_h = velocity.x < 0


func _on_hurt(attacker: Hitbox) -> void:
	health -= attacker.damage
	# Recul : on le pousse dans la direction opposée à celle du coup.
	var push := (global_position - attacker.global_position).normalized()
	knockback = push * knockback_speed

	if health <= 0:
		_die()
	else:
		_flash()


## Flash blanc, comme la caisse.
func _flash() -> void:
	sprite.modulate = Color(3, 3, 3)
	create_tween().tween_property(sprite, "modulate", Color.WHITE, 0.15)


func _die() -> void:
	died.emit()
	# randi_range() tire un entier entre les deux bornes, incluses.
	# get_parent() : la salle. Les éclats y restent quand le gobelin disparaît.
	Eclat.lacher(get_parent(), global_position, randi_range(eclats_min, eclats_max))
	# Plus de collisions ni de dégâts pendant l'effet de disparition.
	# set_deferred() : on ne touche pas aux collisions au milieu d'un signal physique.
	$CollisionShape2D.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)
	hitbox.set_deferred("monitorable", false)

	sprite.modulate = Color(3, 3, 3)
	var tween := create_tween()
	# On le laisse finir son recul (le recul continue dans _physics_process),
	# puis il s'aplatit et disparaît.
	tween.tween_property(sprite, "modulate", Color(1, 0.3, 0.3), 0.15)
	tween.tween_property(sprite, "scale", Vector2(1.4, 0.2), 0.12)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.12)
	tween.tween_callback(queue_free)
