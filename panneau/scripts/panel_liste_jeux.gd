extends Panel

# Tous tes boutons existants
var buttons = []

# Tous tes TextureButton
var texture_buttons = []

func _ready() -> void:
	# Boutons normaux
	buttons = [
		$ButtonAccueil,
		$ButtonJeux,
		$ButtonBoutique,
		$ButtonOffresDuJour,
		$"ButtonActualités",
		$"ButtonParamètres",
		$ButtonAmis,
	]

	# TextureButtons (ajoute ici tous tes TextureButtons)
	texture_buttons = [
		$TextureButtonProfil,
	]

	# Configure tous les boutons normaux
	for btn in buttons:
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.pressed.connect(func() -> void:
			_on_any_button_pressed(btn)
		)
		btn.button_up.connect(func() -> void:
			_on_any_button_up(btn)
		)

	# Configure tous les TextureButton
	for tbtn in texture_buttons:
		tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tbtn.pressed.connect(func() -> void:
			_on_any_button_pressed(tbtn)
		)
		tbtn.button_up.connect(func() -> void:
			_on_any_button_up(tbtn)
		)

func _on_any_button_pressed(button):
	button.modulate = Color(0.8, 0.8, 0.8)
	print("Bouton pressé :", button.name)

func _on_any_button_up(button):
	button.modulate = Color(1, 1, 1)
