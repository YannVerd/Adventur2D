class_name Hurtbox
extends Area2D
## Une zone qui PEUT recevoir des coups. Elle surveille les Hitbox qui entrent
## dans sa zone et prévient son propriétaire par le signal « hurt ».
##
## Elle ne décide pas de ce qui se passe ensuite (perdre des PV, se casser,
## clignoter…) : c'est au nœud parent de choisir, en se branchant sur le signal.
## Le même composant sert aux caisses, aux monstres et au héros.

## Émis à chaque coup reçu, avec la Hitbox qui a frappé.
signal hurt(hitbox: Hitbox)
## Émis quand l'invincibilité commence, puis quand elle se termine.
## Le propriétaire s'en sert pour faire clignoter son sprite.
signal invincibility_started
signal invincibility_ended

## Durée (en secondes) pendant laquelle on ignore les coups après en avoir
## reçu un. 0 = pas d'invincibilité (caisses, monstres). Pour le héros, ces
## « frames d'invincibilité » évitent de perdre toute sa vie en une seconde
## quand on reste collé à un monstre.
@export var invincibility_time: float = 0.0

var is_invincible := false

# Un nœud Timer créé depuis le code : il compte le temps d'invincibilité.
var _timer := Timer.new()


func _ready() -> void:
	# « area_entered » est émis par Godot quand une autre Area2D entre dans la
	# nôtre. Seules les zones des couches cochées dans notre « mask » comptent.
	area_entered.connect(_on_area_entered)

	_timer.one_shot = true
	_timer.timeout.connect(_on_invincibility_timeout)
	add_child(_timer)


func _on_area_entered(area: Area2D) -> void:
	if area is Hitbox and not is_invincible:
		_take_hit(area)


func _take_hit(hitbox: Hitbox) -> void:
	hurt.emit(hitbox)
	hitbox.on_hit()
	if invincibility_time > 0.0:
		is_invincible = true
		invincibility_started.emit()
		_timer.start(invincibility_time)


func _on_invincibility_timeout() -> void:
	is_invincible = false
	invincibility_ended.emit()
	# « area_entered » ne se déclenche qu'à l'ENTRÉE d'une zone. Si le monstre
	# est encore collé à nous, il n'y a pas de nouvelle entrée : on regarde
	# donc nous-mêmes quelles zones nous chevauchent encore.
	for area in get_overlapping_areas():
		if area is Hitbox:
			_take_hit(area)
			return
