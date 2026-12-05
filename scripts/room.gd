extends Node2D
## Une salle du donjon : deux calques de tuiles, le sol dessous et les murs dessus.
##
## Pour dessiner ou modifier une salle : ouvrir sa scène, sélectionner le calque
## « Sol » ou « Murs », puis peindre avec l'onglet « TileMap » en bas de l'éditeur.

@onready var walls: TileMapLayer = $Murs


## Rectangle occupé par la salle, en pixels. Sert à borner la caméra.
## get_used_rect() donne le rectangle des cases peintes, compté en tuiles :
## on le multiplie par la taille d'une tuile (16 × 16) pour passer en pixels.
func get_bounds() -> Rect2:
	var cells := walls.get_used_rect()
	var tile_size := Vector2(walls.tile_set.tile_size)
	return Rect2(Vector2(cells.position) * tile_size, Vector2(cells.size) * tile_size)
