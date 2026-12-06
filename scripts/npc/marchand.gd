extends StaticBody2D
## Le marchand du village. Quand le héros s'approche, une bulle « E : parler »
## apparaît ; la touche d'interaction ouvre la boutique.
##
## Les compétences en vente ne sont pas écrites dans le code : ce sont des
## fichiers .tres (des ressources Competence) glissés dans la liste
## « Competences » de l'Inspecteur.

## Ce que vend le marchand.
@export var competences: Array[Competence] = []

## Vrai tant que le héros est assez près pour parler.
var _player_near := false

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var bubble: Label = $Bulle
@onready var talk_zone: Area2D = $ZoneParole
@onready var boutique := $Boutique


func _ready() -> void:
	bubble.visible = false
	# Deux signaux d'Area2D : un corps entre dans la zone, un corps en sort.
	talk_zone.body_entered.connect(_on_body_entered)
	talk_zone.body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if _player_near and Input.is_action_just_pressed("interact") and not boutique.visible:
		boutique.open(competences)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = true
		bubble.visible = true
		# Le marchand se tourne vers le héros.
		sprite.flip_h = body.global_position.x < global_position.x


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_near = false
		bubble.visible = false
