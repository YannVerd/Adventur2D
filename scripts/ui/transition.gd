extends CanvasLayer
## Un voile noir plein écran qui s'assombrit puis s'éclaircit pendant les
## changements de salle. Sans lui, la nouvelle salle apparaîtrait d'un coup.
##
## Ses fonctions durent un moment : on les appelle avec « await »
## (await transition.fade_out()) pour attendre la fin du fondu.

## Durée de chaque fondu, en secondes.
@export var duration: float = 0.25

@onready var veil: ColorRect = $Voile


func _ready() -> void:
	veil.modulate.a = 0.0


## L'écran devient noir.
func fade_out() -> void:
	await _fade_to(1.0)


## L'écran redevient visible.
func fade_in() -> void:
	await _fade_to(0.0)


func _fade_to(alpha: float) -> void:
	var tween := create_tween()
	tween.tween_property(veil, "modulate:a", alpha, duration)
	await tween.finished
