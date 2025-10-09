extends Control
# Tous tes boutons normaux
var buttons = []
const PROFIL_UTILISATEUR_SCENE := "res://scenes/ModificationUtilisateur.tscn"  # adapte le chemin exact

@onready var btn_profils: TextureButton = $Panel/TextureButtonProfil
# Tous tes TextureButton
var texture_buttons = []

func _ready() -> void:
	# Boutons normaux
	btn_profils.pressed.connect(_on_profils_pressed)
	buttons = [
		$ButtonAccueil,
		$ButtonJeux,
		$ButtonBoutique,
		$ButtonOffresDuJour,
		$"ButtonActualités",
		$"../ButtonParamètres",
		$"../ButtonAmis",
	]

	# TextureButtons (ajoute ici tous tes TextureButtons)
	texture_buttons = [
		$BoutonProfil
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
		
		
		
func _on_profils_pressed() -> void:
	var err := get_tree().change_scene_to_file(PROFIL_UTILISATEUR_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)
		

func _on_any_button_pressed(button):
	button.modulate = Color(0.8, 0.8, 0.8)
	print("Bouton pressé :", button.name)

func _on_any_button_up(button):
	button.modulate = Color(1, 1, 1)
