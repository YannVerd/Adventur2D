class_name Competence
extends Resource
## Une compétence achetable au village : son nom, son prix, son effet décrit.
##
## C'est une « Resource » maison : un simple paquet de données, enregistré
## dans un fichier .tres (voir resources/competences/). On le crée dans le
## dossier FileSystem avec clic droit > Créer nouveau > Ressource… >
## Competence, puis on remplit les champs dans l'Inspecteur, sans code.
## Ajouter une compétence au magasin ne demande donc pas de toucher au code
## de la boutique : seulement à celui du héros, qui en applique l'effet.

## Identifiant utilisé par le code (GameState.has_competence(&"roulade")).
@export var id: StringName
## Nom affiché dans la boutique.
@export var nom: String
## Ce qu'elle fait, affiché sous la liste.
@export_multiline var description: String
## Prix en éclats.
@export var prix: int = 5
## Petite image affichée devant le nom.
@export var icone: Texture2D
