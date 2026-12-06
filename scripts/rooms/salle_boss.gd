extends Room
## La salle du boss : une salle comme les autres (elle hérite de room.gd),
## avec en plus une sortie fermée qui ne s'ouvre qu'à la mort du boss. La
## sortie ramène au village : c'est la fin victorieuse du run.

## Émis à la mort du boss. La scène principale affiche alors un message.
signal boss_defeated

@onready var sortie: Porte = $PorteNord


func _ready() -> void:
	# super() : d'abord tout ce que fait une salle normale (portes, monstres,
	# objets déjà détruits pendant ce run…).
	super()
	var boss := get_node_or_null(^"Demon")
	if boss == null:
		# Le boss a déjà été vaincu pendant ce run (room.gd l'a retiré) :
		# la sortie est ouverte d'emblée.
		sortie.open(false)
	else:
		boss.died.connect(_on_boss_died)


func _on_boss_died() -> void:
	boss_defeated.emit()
	# On attend un peu : la mort du boss a son petit spectacle.
	await get_tree().create_timer(1.2, false).timeout
	sortie.open()
