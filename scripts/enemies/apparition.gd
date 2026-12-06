class_name Apparition
extends Marker2D
## Un point d'apparition de monstre : à chaque run, la salle le remplace par un
## monstre tiré au hasard dans la liste « ennemis » (ou par rien du tout, selon
## « chance »). Le même donjon n'a donc jamais tout à fait les mêmes monstres.
##
## Le tirage dépend de la « graine » du run (voir GameState.rng_for()) :
## pendant un même run, revenir dans une salle redonne les mêmes monstres au
## même endroit. Sans ça, sortir et rentrer ferait réapparaître un orc à la
## place d'un gobelin tué !
##
## Le remplacement est fait par la salle (room.gd), avant tout le reste.

## Les monstres possibles. Mettre deux fois la même scène la rend deux fois
## plus probable.
@export var ennemis: Array[PackedScene] = []
## Chance (de 0 à 1) qu'un monstre apparaisse vraiment ici.
@export_range(0.0, 1.0) var chance: float = 1.0


## Tire la scène du monstre pour ce run, ou null si personne n'apparaît.
## « room_path » : la scène de la salle, pour que chaque salle ait son tirage.
func choisir(room_path: String) -> PackedScene:
	if ennemis.is_empty():
		return null
	var rng: RandomNumberGenerator = GameState.rng_for(room_path, name)
	if rng.randf() >= chance:
		return null
	return ennemis[rng.randi_range(0, ennemis.size() - 1)]

