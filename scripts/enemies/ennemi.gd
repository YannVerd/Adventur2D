class_name Ennemi
extends CharacterBody2D
## Ce que tous les monstres ont en commun : des points de vie, un recul quand
## on les frappe, un flash blanc, une mort qui lâche des éclats.
##
## Chaque monstre (gobelin, squelette, démon…) a son propre script qui
## commence par « extends Ennemi » : il hérite de tout ce qui est écrit ici
## et ne décrit que ce qui le rend différent, c'est-à-dire sa façon de se
## déplacer (_get_movement) et, s'il le veut, ce qu'il fait d'autre.
##
## C'est l'héritage : le même principe que « extends CharacterBody2D », qui
## nous donne déjà move_and_slide() sans l'écrire nous-mêmes.

## Émis à la mort. La salle s'y branche pour que GameState retienne que ce
## monstre est mort (voir room.gd).
signal died
## Émis quand il perd des points de vie. La barre de vie du boss s'y branche.
signal health_changed(health: int, max_health: int)

## Vitesse de déplacement, en pixels par seconde (le héros va à 80).
@export var speed: float = 40.0
## Points de vie : un coup d'épée en retire 1.
@export var health: int = 3
## Distance, en pixels, à partir de laquelle il repère le héros.
@export var detection_radius: float = 100.0
## Vitesse du recul quand il est touché. 0 = il ne recule pas (le boss).
@export var knockback_speed: float = 180.0
## Freinage du recul, en pixels par seconde, chaque seconde.
@export var knockback_friction: float = 900.0
## Nombre d'éclats lâchés à la mort, tiré au hasard entre ces deux valeurs.
@export var eclats_min: int = 1
@export var eclats_max: int = 2

## Points de vie de départ, retenus pour la barre de vie.
var max_health: int
## Vitesse de recul en cours. Vector2.ZERO = pas de recul, il peut marcher.
var knockback := Vector2.ZERO
## Vrai dès que les points de vie tombent à 0.
var is_dead := false

## Le héros, retrouvé grâce au groupe « player » (voir _ready).
var target: Node2D

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var hitbox: Hitbox = $Hitbox


func _ready() -> void:
	max_health = health
	hurtbox.hurt.connect(_on_hurt)
	# Les groupes sont des étiquettes posées sur les nœuds (onglet Nœud >
	# Groupes). Le héros porte l'étiquette « player » : on le retrouve ainsi
	# sans connaître son chemin dans l'arbre de la scène.
	target = get_tree().get_first_node_in_group("player")


func _physics_process(delta: float) -> void:
	if knockback != Vector2.ZERO:
		# Pendant le recul, il ne contrôle plus ses mouvements : il glisse
		# en freinant peu à peu, puis reprend sa route.
		velocity = knockback
		knockback = knockback.move_toward(Vector2.ZERO, knockback_friction * delta)
	elif is_dead:
		velocity = Vector2.ZERO
	else:
		velocity = _get_movement(delta)

	move_and_slide()
	_update_animation()


## La vitesse voulue à cette image. Chaque monstre la réécrit (« override »)
## dans son propre script ; par défaut, il ne bouge pas.
func _get_movement(_delta: float) -> Vector2:
	return Vector2.ZERO


## Vecteur qui va du monstre au héros, ou Vector2.ZERO si le héros n'existe
## plus ou est trop loin pour être repéré.
func _to_target() -> Vector2:
	# is_instance_valid() : vrai si le nœud existe encore (pas supprimé).
	if not is_instance_valid(target):
		return Vector2.ZERO
	var to_target := target.global_position - global_position
	if to_target.length() > detection_radius:
		return Vector2.ZERO
	return to_target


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
	if is_dead:
		return
	health -= attacker.damage
	health_changed.emit(maxi(health, 0), max_health)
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
	is_dead = true
	died.emit()
	# randi_range() tire un entier entre les deux bornes, incluses.
	# get_parent() : la salle. Les éclats y restent quand le monstre disparaît.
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
