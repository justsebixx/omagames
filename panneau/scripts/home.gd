extends Control

# Constante pour le chemin de la scène
const PROFIL_UTILISATEUR_SCENE := "res://scenes/ModificationUtilisateur.tscn"
const PROFIL_JOUEUR_SCENE := "res://scenes/ProfilJoueur.tscn"


# Boutons normaux
@onready var btn_profils: TextureButton = $Panel/TextureButtonProfil
@onready var btn_parametres: Button = $Panel/ButtonParamètres

# Liste de tous les boutons normaux
var buttons = []
# Liste de tous les TextureButtons
var texture_buttons = []

func _ready() -> void:
	# Connexion du bouton profil à sa fonction dédiée
	btn_profils.pressed.connect(_on_profils_pressed)
	btn_parametres.pressed.connect(_on_parametres_pressed)

	# Connexion du bouton paramètres (si nécessaire)
	# btn_parametres.pressed.connect(_on_parametres_pressed)

	# Initialisation des listes de boutons
	buttons = [
		$ButtonAccueil,
		$ButtonJeux,
		$ButtonBoutique,
		$ButtonOffresDuJour,
		$ButtonActualités,
		$ButtonParamètres,
		$ButtonAmis,
	]

	texture_buttons = [
		$BoutonProfil
	]

	# Configuration des boutons normaux
	#for btn in buttons:
		#btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		#btn.pressed.connect(_on_any_button_pressed.bind(btn))
		#btn.button_up.connect(_on_any_button_up.bind(btn))
#
	## Configuration des TextureButtons
	#for tbtn in texture_buttons:
		#tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		#tbtn.pressed.connect(_on_any_button_pressed.bind(tbtn))
		#tbtn.button_up.connect(_on_any_button_up.bind(tbtn))

# Fonction appelée quand on clique sur le bouton profil
func _on_profils_pressed() -> void:
	var err = get_tree().change_scene_to_file(PROFIL_UTILISATEUR_SCENE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)
		
func _on_parametres_pressed() -> void:
	var err = get_tree().change_scene_to_file(PROFIL_JOUEUR_SCENE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

# Fonctions pour les effets visuels des boutons
func _on_any_button_pressed(button: Button) -> void:
	button.modulate = Color(0.8, 0.8, 0.8)
	print("Bouton pressé :", button.name)

func _on_any_button_up(button: Button) -> void:
	button.modulate = Color(1, 1, 1)
