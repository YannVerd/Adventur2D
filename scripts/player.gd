extends CharacterBody2D
## Le héros : se déplace dans 8 directions, s'anime dans 4 directions,
## donne des coups d'épée et perd des points de vie au contact des monstres.
## Avec les compétences achetées au village, il peut aussi rouler et charger
## son attaque.
##
## Son comportement est organisé en « machine à états » : à chaque instant,
## le héros est dans UN état (se déplacer, frapper, rouler…) et chaque état a
## sa propre fonction, appelée à chaque image physique. Changer d'état passe
## toujours par _change_state(), qui range ce que l'ancien état laisse
## derrière lui et prépare le nouveau. Avantage : plus besoin d'empiler des
## booléens (is_attacking, is_rolling, is_charging…) qui finissent par se
## contredire. Pour ajouter une action, on ajoute un état.

## Émis quand les points de vie changent. Le HUD s'y branche (dans main.gd)
## pour afficher les cœurs, sans que le héros ait besoin de le connaître.
signal health_changed(health: int, max_health: int)
## Émis quand les points de vie tombent à 0.
signal died

## Les états possibles du héros.
enum State {
	MOVE,       ## Se déplace librement (ou reste immobile).
	ATTACK,     ## Donne un coup d'épée : il ne bouge pas pendant le coup.
	CHARGE,     ## Garde l'attaque enfoncée pour charger un coup puissant.
	ROLL,       ## Roule dans une direction, intouchable.
	KNOCKBACK,  ## Repoussé par un coup : plus de contrôle un instant.
	DEAD,       ## À terre : plus rien ne se passe.
}

## Vitesse de déplacement, en pixels par seconde.
@export var speed: float = 80.0

## Points de vie maximum (sans compétence), et points de vie actuels.
@export var max_health: int = 5
@onready var health: int = max_health

## Vitesse du recul quand un monstre nous touche, et son freinage.
@export var knockback_speed: float = 200.0
@export var knockback_friction: float = 1000.0

@export_group("Roulade")
## Vitesse et durée de la roulade, puis délai avant de pouvoir rouler à nouveau.
@export var roll_speed: float = 190.0
@export var roll_duration: float = 0.28
@export var roll_cooldown: float = 0.35

@export_group("Attaque chargée")
## Temps à garder l'attaque enfoncée avant que le coup soit chargé.
@export var charge_duration: float = 0.6
## Pendant la charge, le héros avance plus lentement (fraction de « speed »).
@export var charge_speed_factor: float = 0.5
## Dégâts et taille de l'épée pour le coup chargé.
@export var charged_damage: int = 3
@export var charged_scale: float = 1.6

## L'état en cours. On ne le modifie qu'avec _change_state().
var state := State.MOVE

## Dernière direction regardée : bas, haut, gauche ou droite.
## On la garde même à l'arrêt, pour savoir dans quel sens frapper.
var facing := Vector2.DOWN

## Vitesse de recul en cours.
var knockback := Vector2.ZERO

## PV max de départ, avant les compétences (voir _apply_competences()).
var _base_max_health: int
## Direction de la roulade en cours.
var _roll_direction := Vector2.ZERO
## Temps restant : de roulade en cours, et avant de pouvoir rouler à nouveau.
var _roll_time_left := 0.0
var _roll_cooldown_left := 0.0
## Temps passé à charger, et vrai quand la charge est complète.
var _charge_time := 0.0
var _is_charged := false
## Vrai pendant le coup chargé (pour remettre l'épée normale à la fin).
var _is_charged_strike := false

# « @onready » : la variable est remplie quand le nœud entre dans la scène,
# une fois que ses enfants existent. « $AnimatedSprite2D » = l'enfant de ce nom.
@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
## Pivot de l'épée : on le tourne vers la direction regardée avant chaque coup.
@onready var sword: Node2D = $Epee
## La lame elle-même, qu'on montre tenue devant soi pendant la charge.
@onready var blade: Node2D = $Epee/Balancier
## La zone qui frappe : le coup chargé augmente ses dégâts.
@onready var sword_hitbox: Hitbox = $Epee/Hitbox
## Joue l'animation « attaque » : balayage de la lame et activation de la Hitbox.
@onready var animation_player: AnimationPlayer = $AnimationPlayer
## Zone qui reçoit les coups des monstres (couche 3 « attaques_ennemis »).
@onready var hurtbox: Hurtbox = $Hurtbox

## Dégâts normaux de l'épée, retenus pour les remettre après un coup chargé.
@onready var _sword_damage: int = sword_hitbox.damage

## Tween du clignotement pendant l'invincibilité, pour pouvoir l'arrêter.
var _blink_tween: Tween
## Tween de la lueur de l'épée chargée.
var _charge_tween: Tween


func _ready() -> void:
	# « animation_finished » est émis quand une animation non bouclée se termine.
	animation_player.animation_finished.connect(_on_animation_finished)
	hurtbox.hurt.connect(_on_hurt)
	hurtbox.invincibility_started.connect(_start_blinking)
	hurtbox.invincibility_ended.connect(_stop_blinking)

	# Les compétences achetées au village changent le héros. On les applique
	# au départ, puis à chaque nouvel achat.
	_base_max_health = max_health
	_apply_competences()
	GameState.competences_changed.connect(_on_competences_changed)


# --- La machine à états -----------------------------------------------------

func _physics_process(delta: float) -> void:
	_roll_cooldown_left = maxf(_roll_cooldown_left - delta, 0.0)

	# « match » est le « switch » de GDScript : seule la branche de l'état en
	# cours s'exécute.
	match state:
		State.MOVE:
			_state_move()
		State.ATTACK:
			pass  # On attend la fin de l'animation (_on_animation_finished).
		State.CHARGE:
			_state_charge(delta)
		State.ROLL:
			_state_roll(delta)
		State.KNOCKBACK:
			_state_knockback(delta)
		State.DEAD:
			pass


## Quitte l'état en cours et entre dans « new_state ».
func _change_state(new_state: State) -> void:
	_exit_state(state)
	state = new_state
	_enter_state(new_state)


## Ce qu'on fait en entrant dans un état : une seule fois, pas à chaque image.
func _enter_state(new_state: State) -> void:
	match new_state:
		State.MOVE:
			pass
		State.ATTACK:
			_start_attack()
		State.CHARGE:
			_start_charge()
		State.ROLL:
			_start_roll()
		State.KNOCKBACK:
			pass
		State.DEAD:
			_die()


## Ce qu'on range en quittant un état.
func _exit_state(old_state: State) -> void:
	match old_state:
		State.CHARGE:
			_stop_charge_glow()
			blade.visible = false
		State.ROLL:
			sprite.rotation = 0.0
			# De nouveau touchable. set_deferred() : on ne change pas une zone
			# physique au milieu d'un calcul physique.
			hurtbox.set_deferred("monitoring", true)


# --- État MOVE : marcher, et décider de frapper ou de rouler ----------------

func _state_move() -> void:
	# « just_pressed » : vrai seulement à l'image où la touche est enfoncée.
	# Garder la touche appuyée ne déclenche donc pas une rafale de coups.
	if Input.is_action_just_pressed("attack"):
		_change_state(State.ATTACK)
		return
	if Input.is_action_just_pressed("roll") and _can_roll():
		_change_state(State.ROLL)
		return

	# Les actions « move_* » sont définies dans Projet > Paramètres du projet >
	# Contrôles : ZQSD (touches physiques), flèches et stick gauche de manette.
	var direction := _input_direction()
	velocity = direction * speed
	move_and_slide()

	if direction != Vector2.ZERO:
		facing = _to_four_directions(direction)
	_update_animation(direction != Vector2.ZERO)


func _input_direction() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_up", "move_down")


# --- État ATTACK : le coup d'épée --------------------------------------------

## Lance un coup d'épée dans la direction regardée.
## Toute l'animation (lame qui balaie, Hitbox active quelques centièmes de
## seconde) est décrite dans l'AnimationPlayer : ouvre-le dans l'éditeur pour
## voir la piste de chaque propriété sur la ligne de temps.
func _start_attack() -> void:
	velocity = Vector2.ZERO
	_update_animation(false)

	# L'animation est dessinée pour un coup vers la droite (angle 0).
	# On tourne tout le pivot : 90° vers le bas, 180° à gauche, -90° vers le haut.
	sword.rotation = facing.angle()

	# Vers le haut, l'épée passe derrière le héros. Entre nœuds frères, Godot
	# dessine dans l'ordre de l'arbre : on place l'épée en premier enfant
	# (dessinée avant le sprite, donc dessous) ou en dernier (par-dessus).
	move_child(sword, 0 if facing == Vector2.UP else -1)

	# stop() puis play() : rejoue depuis le début même si l'animation tournait.
	animation_player.stop()
	animation_player.play("attaque")


func _on_animation_finished(animation_name: StringName) -> void:
	if animation_name != &"attaque":
		return
	var was_charged_strike := _is_charged_strike
	if _is_charged_strike:
		_is_charged_strike = false
		sword.scale = Vector2.ONE
		sword_hitbox.damage = _sword_damage

	# Si on a été touché pendant le coup, l'état a déjà changé (recul) :
	# on ne s'en mêle pas.
	if state != State.ATTACK:
		return
	# Attaque toujours enfoncée à la fin d'un coup normal : on charge.
	if not was_charged_strike and Input.is_action_pressed("attack") \
			and GameState.has_competence(&"attaque_chargee"):
		_change_state(State.CHARGE)
	else:
		_change_state(State.MOVE)


# --- État CHARGE : l'attaque chargée -----------------------------------------

func _start_charge() -> void:
	_charge_time = 0.0
	_is_charged = false
	# La lame reste tendue devant le héros, immobile (angle 0 du balancier).
	sword.rotation = facing.angle()
	blade.rotation = 0.0
	blade.visible = true


func _state_charge(delta: float) -> void:
	# Relâché : coup chargé si la charge est complète, sinon rien.
	if not Input.is_action_pressed("attack"):
		if _is_charged:
			_is_charged_strike = true
			sword.scale = Vector2.ONE * charged_scale
			sword_hitbox.damage = _sword_damage * charged_damage
			_change_state(State.ATTACK)
		else:
			_change_state(State.MOVE)
		return

	_charge_time += delta
	if not _is_charged and _charge_time >= charge_duration:
		_is_charged = true
		_start_charge_glow()

	# On peut se déplacer lentement, mais on garde le regard (et la lame)
	# dans la même direction, comme dans un Zelda.
	var direction := _input_direction()
	velocity = direction * speed * charge_speed_factor
	move_and_slide()
	_update_animation(direction != Vector2.ZERO)


## L'épée chargée brille : elle passe du blanc éclatant à la normale en boucle.
func _start_charge_glow() -> void:
	_charge_tween = create_tween().set_loops()
	_charge_tween.tween_property(blade, "modulate", Color(2.5, 2.5, 1.5), 0.1)
	_charge_tween.tween_property(blade, "modulate", Color.WHITE, 0.1)


func _stop_charge_glow() -> void:
	if _charge_tween:
		_charge_tween.kill()
	blade.modulate = Color.WHITE


# --- État ROLL : la roulade --------------------------------------------------

func _can_roll() -> bool:
	return GameState.has_competence(&"roulade") and _roll_cooldown_left == 0.0


func _start_roll() -> void:
	# On roule vers où pousse le joueur, ou à défaut devant soi.
	var direction := _input_direction()
	_roll_direction = direction.normalized() if direction != Vector2.ZERO else facing
	facing = _to_four_directions(_roll_direction)
	_roll_time_left = roll_duration
	_roll_cooldown_left = roll_duration + roll_cooldown
	_update_animation(true)

	# Intouchable : la Hurtbox ne surveille plus rien pendant la roulade.
	hurtbox.set_deferred("monitoring", false)

	# Un tour complet du sprite, dans le sens de la marche.
	var turn := TAU if _roll_direction.x >= 0.0 else -TAU
	create_tween().tween_property(sprite, "rotation", turn, roll_duration)


func _state_roll(delta: float) -> void:
	velocity = _roll_direction * roll_speed
	move_and_slide()
	_roll_time_left -= delta
	if _roll_time_left <= 0.0:
		_change_state(State.MOVE)


# --- État KNOCKBACK : repoussé par un coup -----------------------------------

func _state_knockback(delta: float) -> void:
	# move_toward() rapproche le vecteur de zéro d'un pas fixe à chaque image.
	velocity = knockback
	knockback = knockback.move_toward(Vector2.ZERO, knockback_friction * delta)
	move_and_slide()
	if knockback == Vector2.ZERO:
		_change_state(State.MOVE)


func _on_hurt(attacker: Hitbox) -> void:
	if state == State.DEAD:
		return  # Déjà mort : on attend l'écran Game Over.
	health = maxi(health - attacker.damage, 0)
	health_changed.emit(health, max_health)

	if health == 0:
		_change_state(State.DEAD)
		return

	# Repoussé dans la direction opposée au monstre.
	knockback = (global_position - attacker.global_position).normalized() * knockback_speed
	_change_state(State.KNOCKBACK)


# --- Animations, placement, compétences --------------------------------------

## Ramène une direction quelconque (y compris en diagonale) à l'une des 4
## directions : on garde l'axe dominant. En diagonale parfaite, le côté gagne.
func _to_four_directions(direction: Vector2) -> Vector2:
	if absf(direction.x) >= absf(direction.y):
		return Vector2.RIGHT if direction.x > 0 else Vector2.LEFT
	return Vector2.DOWN if direction.y > 0 else Vector2.UP


## Choisit l'animation selon l'état (« idle » ou « run ») et la direction.
## Les noms suivent le modèle « état_direction » : idle_down, run_side…
func _update_animation(is_moving: bool) -> void:
	var anim_state := "run" if is_moving else "idle"
	var suffix := "side"
	if facing == Vector2.DOWN:
		suffix = "down"
	elif facing == Vector2.UP:
		suffix = "up"
	else:
		# Une seule animation de profil (tournée vers la droite) :
		# on la retourne en miroir quand le héros va à gauche.
		sprite.flip_h = facing == Vector2.LEFT

	# play() ne redémarre pas une animation déjà en cours : on peut l'appeler
	# à chaque image sans casser le cycle.
	sprite.play(anim_state + "_" + suffix)


## Place le héros à l'entrée d'une salle, tourné dans la direction donnée,
## sans élan ni recul hérités de la salle précédente.
func place_at(new_position: Vector2, direction: Vector2) -> void:
	global_position = new_position
	velocity = Vector2.ZERO
	knockback = Vector2.ZERO
	facing = direction
	if state != State.DEAD:
		_change_state(State.MOVE)
	_update_animation(false)


## Applique les compétences achetées. Pour l'instant, seul le cœur
## supplémentaire change une valeur ; la roulade et l'attaque chargée sont
## vérifiées au moment de s'en servir (_can_roll(), _on_animation_finished()).
func _apply_competences() -> void:
	var bonus := 1 if GameState.has_competence(&"coeur") else 0
	var gained := _base_max_health + bonus - max_health
	max_health += gained
	# Un cœur acheté arrive plein.
	health += gained


## Rend tous les points de vie (retour au village).
func heal_full() -> void:
	health = max_health
	health_changed.emit(health, max_health)


func _on_competences_changed() -> void:
	_apply_competences()
	health_changed.emit(health, max_health)


## Clignotement pendant l'invincibilité : un Tween qui boucle (set_loops())
## et fait varier la transparence du sprite.
func _start_blinking() -> void:
	_blink_tween = create_tween().set_loops()
	_blink_tween.tween_property(sprite, "modulate:a", 0.2, 0.05)
	_blink_tween.tween_property(sprite, "modulate:a", 1.0, 0.05)


func _stop_blinking() -> void:
	if _blink_tween:
		_blink_tween.kill()
	sprite.modulate.a = 1.0


func _die() -> void:
	# Plus de coups reçus. set_deferred() : on ne change pas une zone physique
	# au milieu du signal physique qui nous a appelés.
	hurtbox.set_deferred("monitoring", false)
	velocity = Vector2.ZERO
	_stop_blinking()
	sprite.play("idle_side" if facing.x != 0 else "idle_down")
	sprite.stop()

	# Petite chute : le héros bascule sur le côté et rougit.
	# parallel() : les deux propriétés changent en même temps.
	var tween := create_tween()
	tween.tween_property(sprite, "rotation", PI / 2, 0.4) \
		.set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(sprite, "modulate", Color(1, 0.4, 0.4), 0.4)

	# La scène principale écoute ce signal pour afficher le Game Over.
	died.emit()
