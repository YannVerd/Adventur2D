extends StaticBody2D
## Une caisse en bois qui se casse après quelques coups d'épée.
## Elle contient parfois un éclat.

## Émis quand la caisse se casse. La salle s'y branche pour que GameState
## retienne qu'elle est cassée (voir room.gd).
signal broken

## Nombre de coups encaissés avant de se casser.
@export var health: int = 3
## Chance (de 0 à 1) de trouver un éclat dedans.
@export_range(0.0, 1.0) var eclat_chance: float = 0.5

@onready var sprite: Sprite2D = $Sprite2D
@onready var hurtbox: Hurtbox = $Hurtbox


func _ready() -> void:
	# On branche le signal du composant Hurtbox sur notre propre fonction.
	hurtbox.hurt.connect(_on_hurt)


func _on_hurt(hitbox: Hitbox) -> void:
	health -= hitbox.damage
	if health <= 0:
		_break()
	else:
		_flash_and_shake()


## Petit retour visuel : la caisse blanchit puis tremble.
## Un Tween anime une propriété dans le temps, sans AnimationPlayer :
## pratique pour les effets courts créés depuis le code.
func _flash_and_shake() -> void:
	var tween := create_tween()
	# Un modulate supérieur à 1 éclaircit le sprite.
	sprite.modulate = Color(3, 3, 3)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	# parallel() : le tremblement se joue en même temps que le flash.
	tween.parallel().tween_property(sprite, "position:x", 2.0, 0.04)
	tween.tween_property(sprite, "position:x", -2.0, 0.04)
	tween.tween_property(sprite, "position:x", 0.0, 0.04)


func _break() -> void:
	broken.emit()
	# randf() tire un nombre entre 0 et 1 : inférieur à 0.5 une fois sur deux.
	if randf() < eclat_chance:
		Eclat.lacher(get_parent(), global_position, 1)
	# On coupe les collisions tout de suite : le héros peut passer et l'épée
	# ne compte plus de coups pendant l'effet de disparition.
	# set_deferred() attend la fin de l'étape physique en cours pour modifier
	# une collision : Godot refuse qu'on le fasse au milieu d'un signal physique.
	$CollisionShape2D.set_deferred("disabled", true)
	hurtbox.set_deferred("monitoring", false)

	var tween := create_tween()
	tween.tween_property(sprite, "scale", Vector2(1.4, 0.2), 0.12)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.12)
	# Une fois l'animation finie, on retire la caisse de la scène.
	tween.tween_callback(queue_free)
