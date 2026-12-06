extends Ennemi
## Un gobelin : le premier monstre. Il attend, poursuit le héros quand celui-ci
## s'approche, recule quand on le frappe et meurt après quelques coups.
## Il fait mal au contact grâce à sa Hitbox (couche 3 « attaques_ennemis »).
##
## Tout le reste (points de vie, recul, mort, éclats) vient de la classe
## Ennemi (scripts/enemies/ennemi.gd) : ici, on décrit seulement sa façon de
## se déplacer.
##
## L'orc (scenes/enemies/orc.tscn) est une scène héritée de celle-ci : même
## script, mais un autre sprite et d'autres valeurs dans l'Inspecteur.


## Il fonce droit sur le héros dès qu'il le repère.
func _get_movement(_delta: float) -> Vector2:
	# normalized() garde la direction mais ramène la longueur à 1 :
	# multiplié par « speed », on avance à la même vitesse dans tous les sens.
	return _to_target().normalized() * speed
