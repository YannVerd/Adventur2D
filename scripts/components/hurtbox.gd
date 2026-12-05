class_name Hurtbox
extends Area2D
## Une zone qui PEUT recevoir des coups. Elle surveille les Hitbox qui entrent
## dans sa zone et prévient son propriétaire par le signal « hurt ».
##
## Elle ne décide pas de ce qui se passe ensuite (perdre des PV, se casser,
## clignoter…) : c'est au nœud parent de choisir, en se branchant sur le signal.
## Le même composant servira donc aux caisses, aux monstres et au héros.

## Émis à chaque coup reçu, avec la Hitbox qui a frappé.
signal hurt(hitbox: Hitbox)


func _ready() -> void:
	# « area_entered » est émis par Godot quand une autre Area2D entre dans la
	# nôtre. Seules les zones des couches cochées dans notre « mask » comptent.
	area_entered.connect(_on_area_entered)


func _on_area_entered(area: Area2D) -> void:
	if area is Hitbox:
		hurt.emit(area)
