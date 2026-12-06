class_name Eclat
extends Area2D
## Un éclat : la monnaie du jeu, lâchée par les monstres et les caisses.
## Quand le héros le touche, il s'ajoute au total de GameState et disparaît.
##
## Les éclats ne sont pas posés à la main dans les salles : ils sont créés
## par le code (voir lacher()), au moment où un gobelin meurt.

## La scène à instancier. preload() la charge une seule fois, à la
## compilation du script, au lieu de la relire à chaque éclat lâché.
const SCENE := preload("res://scenes/props/eclat.tscn")

## Combien d'éclats il vaut.
@export var value: int = 1
## Délai avant de pouvoir le ramasser : il a le temps de jaillir du monstre
## au lieu d'être aspiré dans la même image.
@export var pickup_delay: float = 0.35

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D


## Fait jaillir « count » éclats depuis « origin », dans le nœud « parent »
## (la salle). « static » : on l'appelle sur la classe, sans éclat existant :
## Eclat.lacher(get_parent(), global_position, 2).
static func lacher(parent: Node, origin: Vector2, count: int) -> void:
	for i in count:
		var eclat: Eclat = SCENE.instantiate()
		eclat.position = origin
		# call_deferred() : on est souvent dans un signal physique (le coup
		# d'épée qui tue) ; Godot refuse qu'on ajoute une zone physique
		# pendant ce calcul, on attend donc la fin de l'image.
		parent.add_child.call_deferred(eclat)
		# Chaque éclat part dans une direction au hasard, à 8–16 pixels.
		var landing := origin + Vector2.from_angle(randf() * TAU) * randf_range(8.0, 16.0)
		eclat.jump_to.call_deferred(landing)


func _ready() -> void:
	# Désactivé pendant le saut, réactivé quand on peut le ramasser.
	monitoring = false
	body_entered.connect(_on_body_entered)
	# create_timer(durée, false) : le minuteur s'arrête pendant la pause.
	get_tree().create_timer(pickup_delay, false).timeout.connect(_enable_pickup)


func _enable_pickup() -> void:
	monitoring = true


## Petit saut en cloche jusqu'à « landing » : la position avance en ligne
## droite pendant que le sprite monte puis redescend.
func jump_to(landing: Vector2) -> void:
	var tween := create_tween()
	tween.tween_property(self, "position", landing, 0.3)
	var hop := create_tween()
	hop.tween_property(sprite, "position:y", sprite.position.y - 8.0, 0.15) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	hop.tween_property(sprite, "position:y", sprite.position.y, 0.15) \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	GameState.add_eclats(value)
	# Une seule fois : on coupe la détection, puis l'éclat monte et s'efface.
	set_deferred("monitoring", false)
	var tween := create_tween()
	tween.tween_property(sprite, "position:y", sprite.position.y - 10.0, 0.2)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.2)
	tween.tween_callback(queue_free)
