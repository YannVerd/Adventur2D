extends CanvasLayer
## L'interface affichée par-dessus le jeu : les cœurs du héros et, dessous,
## le nombre d'éclats ; en haut à droite, la salle du donjon où l'on est ;
## en bas, la barre de vie du boss quand il y en a un.
##
## Un CanvasLayer se dessine dans son propre calque, indépendant de la caméra :
## les cœurs restent collés en haut à gauche de l'écran quand le héros bouge.
##
## Le HUD ne connaît pas le héros : la scène principale branche le signal
## « health_changed » du héros sur update_hearts(). Chacun son rôle.

## Combien de points de vie vaut un cœur. Avec 1, le héros (5 PV) a 5 cœurs.
## Avec 2, il aurait 3 cœurs dont un demi : le code gère déjà les demi-cœurs.
@export var health_per_heart: int = 1

## Les trois images de cœur, découpées dans la planche 0x72 (voir hud.tscn).
@export var heart_full: Texture2D
@export var heart_half: Texture2D
@export var heart_empty: Texture2D

## Le conteneur qui aligne les cœurs de gauche à droite.
@onready var hearts_box: HBoxContainer = $Coeurs
## Le nombre d'éclats, à droite de la petite icône.
@onready var eclats_label: Label = $Eclats/Nombre
## « Salle 2/5 » en haut à droite.
@onready var room_label: Label = $Salle
## La barre de vie du boss : un fond et une jauge (deux ColorRect).
@onready var boss_bar: Control = $Boss
@onready var boss_name: Label = $Boss/Nom
@onready var boss_gauge: ColorRect = $Boss/Fond/Jauge
## Un message au centre de l'écran (« Victoire ! »).
@onready var message: Label = $Message


func _ready() -> void:
	boss_bar.visible = false
	message.visible = false


## Redessine la rangée de cœurs pour « health » PV sur « max_health ».
func update_hearts(health: int, max_health: int) -> void:
	# ceili() arrondit au-dessus : 5 PV à 2 PV par cœur = 3 cœurs.
	var heart_count := ceili(float(max_health) / health_per_heart)

	# On ajuste le nombre de TextureRect (une image par cœur) : on en ajoute
	# s'il en manque, on retire ceux en trop (si les PV max baissent un jour).
	while hearts_box.get_child_count() < heart_count:
		var heart := TextureRect.new()
		heart.stretch_mode = TextureRect.STRETCH_KEEP
		hearts_box.add_child(heart)
	while hearts_box.get_child_count() > heart_count:
		var extra := hearts_box.get_child(-1)
		hearts_box.remove_child(extra)
		extra.queue_free()

	# Chaque cœur couvre une tranche de PV : le cœur i va de
	# i * health_per_heart à (i + 1) * health_per_heart.
	for i in heart_count:
		var heart: TextureRect = hearts_box.get_child(i)
		var health_in_heart := clampi(health - i * health_per_heart, 0, health_per_heart)
		if health_in_heart == health_per_heart:
			heart.texture = heart_full
		elif health_in_heart > 0:
			heart.texture = heart_half
		else:
			heart.texture = heart_empty


## Petit sursaut de la rangée de cœurs quand le héros est touché.
func shake() -> void:
	var tween := create_tween()
	tween.tween_property(hearts_box, "position:x", hearts_box.position.x + 2, 0.04)
	tween.tween_property(hearts_box, "position:x", hearts_box.position.x - 2, 0.04)
	tween.tween_property(hearts_box, "position:x", hearts_box.position.x, 0.04)


## Affiche le nombre d'éclats, avec un petit saut quand il augmente.
func update_eclats(eclats: int) -> void:
	var gained := eclats > int(eclats_label.text)
	eclats_label.text = str(eclats)
	if gained:
		var tween := create_tween()
		tween.tween_property(eclats_label, "position:y", -2.0, 0.06)
		tween.tween_property(eclats_label, "position:y", 0.0, 0.06)


## Affiche « Salle n/total », ou rien si n vaut 0 (au village).
func update_room(number: int, total: int) -> void:
	room_label.visible = number > 0
	room_label.text = "Salle %d/%d" % [number, total]


## Montre la barre de vie du boss, pleine.
func show_boss(display_name: String, health: int, max_health: int) -> void:
	boss_name.text = display_name
	boss_bar.visible = true
	update_boss(health, max_health)


## Ajuste la jauge : sa largeur suit la part de points de vie restants.
func update_boss(health: int, max_health: int) -> void:
	var ratio := float(health) / max_health
	var full_width: float = boss_gauge.get_parent().size.x
	create_tween().tween_property(boss_gauge, "size:x", full_width * ratio, 0.15)


func hide_boss() -> void:
	boss_bar.visible = false


## Affiche « text » au centre de l'écran pendant quelques secondes.
func show_message(text: String, duration: float = 2.5) -> void:
	message.text = text
	message.visible = true
	message.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(message, "modulate:a", 1.0, 0.3)
	tween.tween_interval(duration)
	tween.tween_property(message, "modulate:a", 0.0, 0.5)
	tween.tween_callback(message.hide)
