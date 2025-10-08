extends TextureButton

# Appelé quand le nœud est prêt
func _ready() -> void:
	# Optionnel : changer le curseur quand on passe dessus
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

# Détecter quand le bouton est cliqué
func _pressed() -> void:
	print("Image cliquée !")
