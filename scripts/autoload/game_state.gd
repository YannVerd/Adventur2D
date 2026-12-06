extends Node
## L'état du run en cours, partagé par tout le jeu.
##
## Ce script est un « autoload » (Projet > Paramètres du projet > Globales) :
## Godot le crée une seule fois au lancement, avant la scène principale, et le
## garde jusqu'à la fermeture du jeu. On y accède de partout par son nom,
## GameState, comme une variable globale.
##
## Pourquoi en a-t-on besoin ? Quand le héros quitte une salle, la salle est
## détruite (queue_free) avec tout ce qu'elle contient. Si on y revient, on
## recrée une salle neuve à partir de sa scène : les gobelins tués seraient
## de retour et les caisses cassées réparées. GameState, lui, survit au
## changement de salle : il se souvient de ce qui a disparu.
##
## Il garde aussi ce qui dure plus longtemps qu'un run : les éclats et les
## compétences achetées au village. new_run() ne les efface pas. Pour
## l'instant ils disparaissent quand on ferme le jeu : la sauvegarde sur le
## disque viendra à l'étape 9.

## Émis quand le nombre d'éclats change. Le HUD s'y branche.
signal eclats_changed(eclats: int)
## Émis après l'achat d'une compétence. Le héros s'y branche pour en
## profiter tout de suite (un cœur de plus, par exemple).
signal competences_changed

## Le village : chaque run commence (et recommence après la mort) ici.
const FIRST_ROOM := "res://scenes/rooms/village.tscn"

## Salle où se trouve le héros (chemin de sa scène).
var current_room: String = FIRST_ROOM
## Nom de la porte par laquelle il y est entré. Vide = début du run : le
## héros apparaît alors sur le repère « Depart » de la salle.
var entry_door: StringName = &""

## Ce qui a disparu pour de bon, salle par salle :
## { "res://scenes/rooms/room_01.tscn": { "Gobelin2": true, … }, … }
## Les clés intérieures sont les chemins des nœuds depuis la racine de la salle.
var _removed := {}

## Les éclats ramassés, toutes parties confondues : on les garde à la mort.
var eclats: int = 0
## Les compétences achetées : { &"roulade": true, … }. Un dictionnaire sert
## ici d'ensemble : seule la présence de la clé compte.
var _competences := {}


## Remet tout à zéro pour un nouveau run (après un Game Over).
func new_run() -> void:
	current_room = FIRST_ROOM
	entry_door = &""
	_removed.clear()


## Note la salle où entre le héros, et par quelle porte.
func enter_room(room_path: String, door_name: StringName) -> void:
	current_room = room_path
	entry_door = door_name


## Retient qu'un objet de la salle a disparu (gobelin tué, caisse cassée).
func remember_removed(room_path: String, node_path: NodePath) -> void:
	# get_or_add() renvoie le dictionnaire de la salle, en le créant s'il
	# n'existe pas encore.
	var room_removed: Dictionary = _removed.get_or_add(room_path, {})
	room_removed[str(node_path)] = true


## Vrai si cet objet de cette salle a déjà disparu pendant le run.
func is_removed(room_path: String, node_path: NodePath) -> bool:
	return _removed.get(room_path, {}).has(str(node_path))


## Ajoute des éclats (un éclat ramassé, par exemple).
func add_eclats(amount: int) -> void:
	eclats += amount
	eclats_changed.emit(eclats)


## Vrai si la compétence « id » a été achetée au village.
func has_competence(id: StringName) -> bool:
	return _competences.has(id)


## Achète une compétence si on a assez d'éclats. Renvoie vrai si l'achat a
## eu lieu.
func buy(competence: Competence) -> bool:
	if has_competence(competence.id) or eclats < competence.prix:
		return false
	_competences[competence.id] = true
	add_eclats(-competence.prix)
	competences_changed.emit()
	return true
