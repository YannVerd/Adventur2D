extends Ennemi
## Un squelette archer : il garde ses distances et tire des flèches.
##
## Il ne fonce pas sur le héros comme le gobelin : il recule s'il est trop
## près, avance s'il est trop loin, et tire régulièrement. Pour le battre,
## il faut le coincer contre un mur ou esquiver ses flèches (la roulade
## rend invincible !).

## La scène de la flèche (scenes/enemies/fleche.tscn).
@export var projectile_scene: PackedScene
## Distance qu'il cherche à garder avec le héros.
@export var preferred_distance: float = 72.0
## Temps entre deux tirs, en secondes.
@export var shoot_interval: float = 1.8
## Temps pendant lequel il « vise » (il s'arrête et rougit) avant de tirer :
## ça laisse au joueur le temps de réagir.
@export var aim_time: float = 0.35

## Temps restant avant le prochain tir.
var _cooldown := 1.0
## Temps restant de visée. Pendant la visée, il ne bouge pas.
var _aiming := 0.0


func _get_movement(delta: float) -> Vector2:
	var to_target := _to_target()
	if to_target == Vector2.ZERO:
		return Vector2.ZERO

	if _aiming > 0.0:
		_aiming -= delta
		sprite.flip_h = to_target.x < 0
		if _aiming <= 0.0:
			_shoot(to_target)
		return Vector2.ZERO

	_cooldown -= delta
	if _cooldown <= 0.0:
		_start_aiming()
		return Vector2.ZERO

	# Trop près : il recule. Trop loin : il approche. Entre les deux, il
	# tourne autour du héros (orthogonal() donne la direction perpendiculaire).
	var distance := to_target.length()
	var direction := to_target.normalized()
	if distance < preferred_distance - 12.0:
		return -direction * speed
	elif distance > preferred_distance + 12.0:
		return direction * speed
	return direction.orthogonal() * speed * 0.5


func _start_aiming() -> void:
	_aiming = aim_time
	_cooldown = shoot_interval
	sprite.modulate = Color(1.8, 0.8, 0.8)


func _shoot(to_target: Vector2) -> void:
	sprite.modulate = Color.WHITE
	# La flèche part de la poitrine du squelette, pas de ses pieds.
	var origin := global_position + Vector2(0, -7)
	Projectile.tirer(projectile_scene, get_parent(), origin, to_target)


func _on_hurt(attacker: Hitbox) -> void:
	# Touché pendant qu'il vise : le tir est annulé.
	_aiming = 0.0
	sprite.modulate = Color.WHITE
	# super() appelle la version de la classe parente (Ennemi) : points de
	# vie, recul, flash et mort restent gérés là-bas.
	super(attacker)
