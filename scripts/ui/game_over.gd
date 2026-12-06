extends CanvasLayer
## L'écran Game Over : un voile sombre, un titre, et une consigne pour
## recommencer. Il reste caché tant que le héros est en vie.
##
## Quand il s'affiche, il met le jeu en pause (get_tree().paused = true) :
## les monstres, le héros et les minuteurs s'arrêtent. Lui continue de
## tourner car son « Process > Mode » vaut « Always » (voir game_over.tscn).

## Temps laissé au héros pour s'écrouler avant que l'écran apparaisse.
@export var delay_before_showing: float = 1.0
## Durée du fondu d'apparition.
@export var fade_duration: float = 0.5

## Vrai une fois le fondu terminé : on n'accepte la touche qu'à ce moment,
## pour ne pas relancer par accident avec un coup d'épée donné en mourant.
var _can_restart := false

@onready var root: Control = $Racine
@onready var hint: Label = $Racine/Contenu/Consigne


func _ready() -> void:
	visible = false


## Appelé par la scène principale quand le héros meurt.
func open() -> void:
	# create_timer() : un minuteur jetable, sans créer de nœud Timer.
	# « await » met la fonction en attente jusqu'au signal « timeout ».
	await get_tree().create_timer(delay_before_showing).timeout

	get_tree().paused = true
	visible = true
	root.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(root, "modulate:a", 1.0, fade_duration)
	await tween.finished
	_can_restart = true

	# La consigne clignote doucement pour attirer l'œil.
	var blink := create_tween().set_loops()
	blink.tween_property(hint, "modulate:a", 0.3, 0.6)
	blink.tween_property(hint, "modulate:a", 1.0, 0.6)


func _process(_delta: float) -> void:
	if _can_restart and Input.is_action_just_pressed("attack"):
		_restart()


func _restart() -> void:
	_can_restart = false
	# Important : enlever la pause AVANT de recharger, sinon la nouvelle
	# salle démarrerait figée (la pause appartient à l'arbre, pas à la scène).
	get_tree().paused = false
	# GameState survit au rechargement (c'est un autoload) : on remet le run
	# à zéro (retour au village, monstres et caisses neufs), sinon il
	# reprendrait dans la dernière salle. Éclats et compétences restent.
	GameState.new_run()
	get_tree().reload_current_scene()
