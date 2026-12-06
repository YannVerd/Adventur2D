class_name Projectile
extends Hitbox
## Un tir de monstre : la flèche du squelette, la boule de feu du démon.
##
## C'est une Hitbox (elle hérite de hitbox.gd) qui avance toute seule : le
## héros la reçoit comme le coup d'un gobelin, sans rien changer à son code.
## Elle disparaît quand elle touche un mur ou le héros, ou au bout de
## « lifetime » secondes.
##
## Comme l'éclat, elle n'est jamais posée à la main : le monstre qui tire
## l'instancie avec tirer().

## Vitesse, en pixels par seconde.
@export var speed: float = 110.0
## Durée de vie maximale, en secondes (au cas où elle ne touche rien).
@export var lifetime: float = 3.0
## Faut-il tourner le sprite dans le sens du tir ? Oui pour une flèche,
## inutile pour une boule.
@export var rotate_sprite: bool = true

var direction := Vector2.RIGHT


## Crée un tir de la scène « scene », dans « parent » (la salle), qui part de
## « origin » vers « dir ».
static func tirer(scene: PackedScene, parent: Node, origin: Vector2, dir: Vector2) -> Projectile:
	var projectile: Projectile = scene.instantiate()
	projectile.position = origin
	projectile.direction = dir.normalized()
	# Même précaution que pour les éclats : on peut être au milieu d'un
	# calcul physique.
	parent.add_child.call_deferred(projectile)
	return projectile


func _ready() -> void:
	if rotate_sprite:
		# angle() donne l'angle du vecteur ; le sprite de la flèche pointe
		# vers le haut, d'où le quart de tour en plus.
		$Sprite2D.rotation = direction.angle() + PI / 2
	body_entered.connect(_on_body_entered)
	# create_timer(durée, false) : le minuteur s'arrête pendant la pause.
	get_tree().create_timer(lifetime, false).timeout.connect(queue_free)


func _physics_process(delta: float) -> void:
	position += direction * speed * delta


func _on_body_entered(body: Node2D) -> void:
	# Les monstres sont aussi des corps physiques : on les traverse.
	if body is Ennemi:
		return
	# Un mur (le calque « Murs »), une caisse ou le héros : le tir s'arrête.
	# queue_free() attend la fin de l'image : la Hurtbox du héros a le temps
	# de recevoir le coup.
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	queue_free()
