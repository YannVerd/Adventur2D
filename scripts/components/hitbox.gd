class_name Hitbox
extends Area2D
## Une zone qui FAIT mal : l'épée du héros, plus tard les griffes d'un monstre,
## une flèche… Elle ne surveille rien elle-même (monitoring = false) : ce sont
## les Hurtbox qui la repèrent quand elle entre dans leur zone.
##
## « class_name » enregistre ce script comme un nouveau type : on peut écrire
## « area is Hitbox » ailleurs, et le retrouver dans la liste « Ajouter un nœud ».

## Points de vie retirés à chaque coup.
@export var damage: int = 1


## Appelé par la Hurtbox qui vient de recevoir ce coup. Ne fait rien pour une
## épée ou un monstre ; un Projectile s'en sert pour disparaître.
func on_hit() -> void:
	pass
