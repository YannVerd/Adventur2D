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
## compétences achetées au village. new_run() ne les efface pas, et ils sont
## écrits sur le disque (voir « Sauvegarde » plus bas) pour survivre à la
## fermeture du jeu.

## Émis quand le nombre d'éclats change. Le HUD s'y branche.
signal eclats_changed(eclats: int)
## Émis après l'achat d'une compétence. Le héros s'y branche pour en
## profiter tout de suite (un cœur de plus, par exemple).
signal competences_changed

## Le fichier de sauvegarde. « user:// » est un dossier que Godot réserve au
## jeu sur l'ordinateur du joueur (on ne peut pas écrire dans « res:// » une
## fois le jeu exporté). Sous Windows, c'est
## %APPDATA%\Godot\app_userdata\Adventur2D\ ; dans l'éditeur, le menu
## Projet > Ouvrir le dossier de données utilisateur y mène directement.
## Supprimer ce fichier remet la progression à zéro.
const SAVE_PATH := "user://sauvegarde.cfg"
## Numéro de format de la sauvegarde. On l'augmentera si un jour on change ce
## qu'on y écrit, pour savoir lire (ou convertir) les anciennes sauvegardes.
const SAVE_VERSION := 1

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


func _ready() -> void:
	# Les autoloads sont prêts avant la scène principale : quand le HUD et le
	# héros demandent les éclats et les compétences, ils sont déjà chargés.
	load_game()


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
	# On sauvegarde tout de suite : le fichier est minuscule, et ainsi rien
	# n'est perdu si le jeu plante ou si on le ferme brutalement.
	save_game()


## Vrai si la compétence « id » a été achetée au village.
func has_competence(id: StringName) -> bool:
	return _competences.has(id)


## Achète une compétence si on a assez d'éclats. Renvoie vrai si l'achat a
## eu lieu.
func buy(competence: Competence) -> bool:
	if has_competence(competence.id) or eclats < competence.prix:
		return false
	_competences[competence.id] = true
	# add_eclats() sauvegarde : la compétence, notée juste avant, est écrite
	# en même temps que le nouveau solde.
	add_eclats(-competence.prix)
	competences_changed.emit()
	return true


# --- Sauvegarde --------------------------------------------------------------
#
# On utilise un ConfigFile : un format texte à sections, comme les fichiers
# .ini (project.godot en est un). Il sait écrire les types de Godot (int,
# Array, StringName…) et on peut ouvrir le fichier dans un éditeur de texte
# pour voir ce qu'il contient :
#
#   [meta]
#   version=1
#
#   [progression]
#   eclats=12
#   competences=["roulade"]
#
# On ne sauvegarde que ce qui dure d'un run à l'autre. L'état du run en cours
# (salle, ennemis tués) est volontairement oublié : relancer le jeu, c'est
# repartir du village, comme après une mort.


## Écrit les éclats et les compétences dans SAVE_PATH.
func save_game() -> void:
	var file := ConfigFile.new()
	file.set_value("meta", "version", SAVE_VERSION)
	file.set_value("progression", "eclats", eclats)
	# Les clés du dictionnaire sont des StringName : on les écrit comme une
	# simple liste de textes, plus lisible dans le fichier.
	var ids := []
	for id: StringName in _competences:
		ids.append(String(id))
	file.set_value("progression", "competences", ids)
	var err := file.save(SAVE_PATH)
	if err != OK:
		push_error("Sauvegarde impossible dans %s (erreur %s)" % [
			SAVE_PATH, error_string(err)])


## Relit SAVE_PATH s'il existe. Sans fichier (première partie), on garde les
## valeurs de départ : 0 éclat, aucune compétence.
func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := ConfigFile.new()
	var err := file.load(SAVE_PATH)
	if err != OK:
		push_error("Sauvegarde illisible : %s (erreur %s)" % [
			SAVE_PATH, error_string(err)])
		return
	# get_value() prend une valeur par défaut, renvoyée si la clé manque.
	# On vérifie aussi le type : un fichier modifié à la main ne doit pas
	# faire planter le jeu.
	var saved_eclats: Variant = file.get_value("progression", "eclats", 0)
	eclats = maxi(saved_eclats, 0) if saved_eclats is int else 0
	_competences.clear()
	var ids: Variant = file.get_value("progression", "competences", [])
	if ids is Array:
		for id: Variant in ids:
			if id is String or id is StringName:
				_competences[StringName(id)] = true
	eclats_changed.emit(eclats)
	competences_changed.emit()
