extends CharacterBody2D
## Le héros : se déplace dans 8 directions en vue de dessus.

## Vitesse de déplacement, en pixels par seconde.
@export var speed: float = 80.0


func _physics_process(_delta: float) -> void:
	# Les actions « ui_* » existent par défaut (flèches du clavier).
	# Étape 2 de la feuille de route : créer tes propres actions (ZQSD, manette)
	# dans Projet > Paramètres du projet > Contrôles, puis les utiliser ici.
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * speed
	move_and_slide()
