extends CanvasLayer

func _ready():
	add_to_group("ui")
	# Afficher tous les cœurs au démarrage
	for heart in $PointDeVie.get_children():
		heart.visible = true

# --- Mise à jour des POINTS DE VIE ---
func update_life(value: int) -> void:
	# Récupérer uniquement les TextureRect (cœurs), pas le Label
	var hearts = []
	for child in $PointDeVie.get_children():
		if child is TextureRect:
			hearts.append(child)

	# Sécurité : empêche un crash si value > nombre de cœurs
	value = clamp(value, 0, hearts.size())

	# Cache tout
	for heart in hearts:
		heart.visible = false

	# Montre uniquement ce qu'il faut
	for i in range(value):
		hearts[i].visible = true


# --- Mise à jour du SCORE ---
func update_score(value: int) -> void:
	$ScoreLabel.text = str(value)
