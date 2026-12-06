class_name Room
extends Node2D
## Une salle du donjon : deux calques de tuiles (le sol dessous, les murs
## dessus), ses portes, ses monstres et ses objets.
##
## Pour dessiner ou modifier une salle : ouvrir sa scène, sélectionner le calque
## « Sol » ou « Murs », puis peindre avec l'onglet « TileMap » en bas de l'éditeur.
##
## La salle ne sait pas changer de salle elle-même : quand le héros passe une
## porte, elle émet « door_entered » et la scène principale (main.gd) s'occupe
## du reste. Chacun son rôle, comme pour le HUD.

## Émis quand le héros franchit une des portes de la salle.
signal door_entered(door: Porte)

## Groupe des objets dont GameState retient la disparition. Les scènes du
## gobelin et de la caisse en font partie (onglet Nœud > Groupes).
const REMEMBERED_GROUP := &"remembered"

@onready var walls: TileMapLayer = $Murs


func _ready() -> void:
	# Portes, monstres et objets sont posés directement sous la racine de la
	# salle : get_children() suffit à les passer en revue.
	for node in get_children():
		if node is Apparition:
			# D'abord remplacer le point d'apparition par son monstre : le
			# monstre est ensuite traité comme s'il avait été posé à la main.
			node = _spawn_from(node)
			if node == null:
				continue
		if node is Porte:
			# bind() ajoute un argument à l'appel : la porte elle-même.
			node.player_entered.connect(door_entered.emit.bind(node))
		elif node.is_in_group(REMEMBERED_GROUP):
			_forget_or_watch(node)


## Remplace le point d'apparition « marker » par le monstre tiré pour ce
## run. Le monstre prend le nom du point : GameState se souvient de lui par
## ce nom (« Apparition3 ») s'il meurt. Renvoie le monstre, ou null.
func _spawn_from(marker: Apparition) -> Node:
	var scene := marker.choisir(scene_file_path)
	var spawn_name := marker.name
	var spawn_position := marker.position
	# On libère le point tout de suite, pour que son nom soit disponible.
	remove_child(marker)
	marker.free()
	if scene == null:
		return null
	var enemy := scene.instantiate()
	enemy.name = spawn_name
	enemy.position = spawn_position
	add_child(enemy)
	return enemy


## Un objet déjà détruit pendant ce run est retiré tout de suite ; sinon on
## guette sa disparition pour que GameState s'en souvienne.
func _forget_or_watch(node: Node) -> void:
	var node_path := get_path_to(node)
	if GameState.is_removed(scene_file_path, node_path):
		# free() et non queue_free() : il disparaît avant même d'être dessiné.
		node.free()
		return
	# Le gobelin émet « died », la caisse « broken ».
	var signal_name := &"died" if node.has_signal(&"died") else &"broken"
	node.connect(signal_name, GameState.remember_removed.bind(scene_file_path, node_path))


## Trouve une porte de la salle par son nom.
func get_door(door_name: StringName) -> Porte:
	return get_node(NodePath(door_name)) as Porte


## Point d'apparition au début d'un run : le repère « Depart ».
func get_start_position() -> Vector2:
	return $Depart.global_position


## Rectangle occupé par la salle, en pixels. Sert à borner la caméra.
## get_used_rect() donne le rectangle des cases peintes, compté en tuiles :
## on le multiplie par la taille d'une tuile (16 × 16) pour passer en pixels.
func get_bounds() -> Rect2:
	var cells := walls.get_used_rect()
	var tile_size := Vector2(walls.tile_set.tile_size)
	return Rect2(Vector2(cells.position) * tile_size, Vector2(cells.size) * tile_size)
