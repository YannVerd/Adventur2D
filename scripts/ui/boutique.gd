extends CanvasLayer
## La boutique du marchand : la liste des compétences, leur prix, et les
## éclats du joueur. Haut/bas pour choisir, Attaque pour acheter,
## Interaction (E) ou Échap pour partir.
##
## Comme le Game Over, elle met le jeu en pause pendant qu'elle est ouverte
## et continue de tourner grâce à son « Process > Mode » réglé sur « Always ».
##
## Les lignes de la liste sont fabriquées par le code (_build_rows), une par
## compétence : la boutique s'adapte toute seule au nombre d'articles.

## Couleurs du texte selon l'état d'un article.
const COLOR_PRICE := Color(0.75, 0.95, 1.0)
const COLOR_TOO_EXPENSIVE := Color(0.9, 0.35, 0.35)
const COLOR_OWNED := Color(0.55, 0.85, 0.45)

var _competences: Array[Competence] = []
## Index de l'article sélectionné.
var _selected := 0
## Faux pendant la première image : la touche qui a ouvert la boutique ne doit
## pas la refermer aussitôt.
var _accepts_input := false

@onready var rows_box: VBoxContainer = $Racine/Panneau/Contenu/Liste
@onready var description: Label = $Racine/Panneau/Contenu/Description
@onready var balance: Label = $Racine/Panneau/Contenu/Solde
@onready var message: Label = $Racine/Panneau/Contenu/Message


func _ready() -> void:
	visible = false


## Ouvre la boutique avec ces articles.
func open(competences: Array[Competence]) -> void:
	_competences = competences
	_selected = 0
	_build_rows()
	_refresh()
	message.text = ""
	get_tree().paused = true
	visible = true
	_accepts_input = false
	# On attend la fin de l'image en cours avant d'écouter les touches.
	await get_tree().process_frame
	_accepts_input = true


func close() -> void:
	_accepts_input = false
	visible = false
	# Une image d'attente avant d'enlever la pause : sinon le marchand verrait
	# encore la touche « E » enfoncée et rouvrirait la boutique, ou le héros
	# donnerait un coup d'épée avec la touche d'achat.
	await get_tree().process_frame
	get_tree().paused = false


func _process(_delta: float) -> void:
	if not visible or not _accepts_input:
		return
	if Input.is_action_just_pressed("move_up"):
		_select(_selected - 1)
	elif Input.is_action_just_pressed("move_down"):
		_select(_selected + 1)
	elif Input.is_action_just_pressed("attack"):
		_buy_selected()
	elif Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("ui_cancel"):
		close()


func _select(index: int) -> void:
	# wrapi() fait boucler : au-dessus du premier, on revient au dernier.
	_selected = wrapi(index, 0, _competences.size())
	message.text = ""
	_refresh()


func _buy_selected() -> void:
	var competence := _competences[_selected]
	if GameState.has_competence(competence.id):
		message.text = "Déjà acquise."
	elif GameState.buy(competence):
		message.text = "Merci ! %s acquise." % competence.nom
	else:
		message.text = "Pas assez d'éclats."
		_shake(rows_box.get_child(_selected))
	_refresh()


## Une ligne par compétence : icône, nom, prix. On vide l'ancienne liste
## avant de la reconstruire.
func _build_rows() -> void:
	for child in rows_box.get_children():
		rows_box.remove_child(child)
		child.queue_free()

	for competence in _competences:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)

		var cursor := Label.new()
		cursor.name = "Curseur"
		cursor.text = ">"
		cursor.custom_minimum_size.x = 6
		row.add_child(cursor)

		var icon := TextureRect.new()
		icon.texture = competence.icone
		icon.custom_minimum_size = Vector2(14, 14)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var nom := Label.new()
		nom.text = competence.nom
		# SIZE_EXPAND_FILL : le nom prend toute la place libre, ce qui
		# pousse le prix contre le bord droit.
		nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nom)

		var prix := Label.new()
		prix.name = "Prix"
		row.add_child(prix)

		rows_box.add_child(row)


## Met à jour le curseur, les prix et la description.
func _refresh() -> void:
	for i in _competences.size():
		var competence := _competences[i]
		var row: HBoxContainer = rows_box.get_child(i)
		var is_selected := i == _selected
		row.get_node("Curseur").modulate.a = 1.0 if is_selected else 0.0
		row.modulate = Color.WHITE if is_selected else Color(0.6, 0.6, 0.65)

		var prix: Label = row.get_node("Prix")
		if GameState.has_competence(competence.id):
			prix.text = "Acquise"
			prix.add_theme_color_override("font_color", COLOR_OWNED)
		else:
			prix.text = "%d éclats" % competence.prix
			var affordable := GameState.eclats >= competence.prix
			prix.add_theme_color_override("font_color", COLOR_PRICE if affordable else COLOR_TOO_EXPENSIVE)

	if not _competences.is_empty():
		description.text = _competences[_selected].description
	balance.text = "Tes éclats : %d" % GameState.eclats


func _shake(control: Control) -> void:
	var tween := create_tween()
	tween.tween_property(control, "position:x", 3.0, 0.04)
	tween.tween_property(control, "position:x", -3.0, 0.04)
	tween.tween_property(control, "position:x", 0.0, 0.04)
