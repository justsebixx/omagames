extends Control

# chemins de scenes
const PROFIL_UTILISATEUR_SCENE := "res://scenes/ModificationUtilisateur.tscn"
const PARAMETRES := "res://scenes/parametres.tscn"
const HOME := "res://scenes/home.tscn"
const JEUX := "res://scenes/liste_jeux.tscn"
const BOUTIQUE = "res://scenes/boutique.tscn"
const AMIS = "res://scenes/amis.tscn"
const PANIER = "res://scenes/panier.tscn"
const ACTUALITE = "res://scenes/actualite.tscn"
const PROFIL_JOUEUR_SCENE := "res://scenes/ProfilJoueur.tscn"

# TODO : à modifier le chemin et mettre les jeux dans le dossier du projet
const SNAKE_PROJECT_PATH := "../snake"
const PLATFORM_PROJECT_PATH := "../jeux-platform"

@onready var btn_panier: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonPanier
@onready var btn_accueil: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAccueil
@onready
var btn_actualite: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonActualites
@onready
var btn_profils: TextureButton = $ScrollContainer/MarginContainer/VBoxContainer/Panel/TextureButtonProfil
@onready var btn_jeux: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonJeux
@onready
var btn_boutique: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonBoutique
@onready var btn_amis: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAmis
@onready
var btn_profiljoueur: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonProfilJoueur
@onready
var btn_parametres: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonParamètres

var jeux_container: VBoxContainer


func _ready() -> void:
	btn_panier.pressed.connect(_on_panier_pressed)
	btn_profils.pressed.connect(_on_profils_pressed)
	btn_jeux.pressed.connect(_on_jeux_pressed)
	btn_boutique.pressed.connect(_on_boutique_pressed)
	btn_amis.pressed.connect(_on_amis_pressed)
	btn_profiljoueur.pressed.connect(_on_profiljoueur_pressed)
	btn_parametres.pressed.connect(_on_parametres_pressed)
	btn_accueil.pressed.connect(_on_accueil_pressed)
	btn_actualite.pressed.connect(_on_actualite_pressed)

	btn_panier.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_profils.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_jeux.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_boutique.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_amis.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_profiljoueur.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_parametres.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_accueil.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_actualite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_creer_liste_jeux()


func _creer_liste_jeux() -> void:
	var panel = $ScrollContainer/MarginContainer/VBoxContainer/Panel

	jeux_container = VBoxContainer.new()
	jeux_container.name = "JeuxContainer"
	jeux_container.position = Vector2(230, 220)
	jeux_container.add_theme_constant_override("separation", 20)
	panel.add_child(jeux_container)

	_ajouter_jeu("Snake", "Mode ligne disponible.", _on_snake_pressed)
	_ajouter_jeu("Platform", "Mode ligne disponible.", _on_platform_pressed)


func _ajouter_jeu(nom: String, description: String, callback: Callable) -> void:
	var jeu_panel = Panel.new()
	jeu_panel.custom_minimum_size = Vector2(700, 100)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.15, 0.15, 1)
	style.border_color = Color(0.3, 0.5, 0.3, 1)
	style.set_border_width_all(2)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	jeu_panel.add_theme_stylebox_override("panel", style)

	var label_nom = Label.new()
	label_nom.text = nom
	label_nom.position = Vector2(20, 15)
	label_nom.add_theme_font_size_override("font_size", 22)
	label_nom.add_theme_color_override("font_color", Color(0.4, 0.8, 0.4, 1))
	jeu_panel.add_child(label_nom)

	var label_desc = Label.new()
	label_desc.text = description
	label_desc.position = Vector2(20, 45)
	label_desc.add_theme_font_size_override("font_size", 14)
	label_desc.add_theme_color_override("font_color", Color(0.8, 0.8, 0.8, 1))
	jeu_panel.add_child(label_desc)

	var btn_jouer = Button.new()
	btn_jouer.text = "JOUER"
	btn_jouer.position = Vector2(580, 30)
	btn_jouer.custom_minimum_size = Vector2(100, 40)
	btn_jouer.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.2, 0.5, 0.2, 1)
	btn_style.corner_radius_top_left = 8
	btn_style.corner_radius_top_right = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right = 8
	btn_jouer.add_theme_stylebox_override("normal", btn_style)

	var btn_style_hover = btn_style.duplicate()
	btn_style_hover.bg_color = Color(0.3, 0.6, 0.3, 1)
	btn_jouer.add_theme_stylebox_override("hover", btn_style_hover)

	btn_jouer.pressed.connect(callback)
	jeu_panel.add_child(btn_jouer)

	jeux_container.add_child(jeu_panel)


func _on_snake_pressed() -> void:
	print("Lancement du jeu Snake...")

	if not Global.is_logged_in():
		push_error("Utilisateur pas connecté")
		return
	
	# Convertir le chemin relatif en chemin absolu
	var absolute_path = ProjectSettings.globalize_path("res://").path_join(SNAKE_PROJECT_PATH)
	
	var args = [
		"--path",
		absolute_path,
		"--",
		"--token=" + Global.auth_token,
		"--user_id=" + Global.user_id,
		"--username=" + Global.username,
		"--email=" + Global.user_email,
		"--first_name=" + Global.first_name,
		"--last_name=" + Global.last_name
	]

	var godot_path = OS.get_executable_path()

	print("=== LANCEMENT SNAKE ===")
	print("Godot path: ", godot_path)
	print("Args: ", args)
	print(
		"Token: ",
		(
			Global.auth_token.substr(0, 20) + "..."
			if Global.auth_token.length() > 20
			else Global.auth_token
		)
	)
	print("User ID: ", Global.user_id)
	print("Username: ", Global.username)
	print("=======================")

	var pid = OS.create_process(godot_path, args)
	if pid == -1:
		push_error("Erreur lors du lancement du jeu Snake")
	else:
		print("Jeu Snake lancé... ", pid)


func _on_platform_pressed() -> void:
	print("Lancement du jeu Platform...")

	if not Global.is_logged_in():
		push_error("Utilisateur pas connecté")
		return

	var absolute_path = ProjectSettings.globalize_path("res://").path_join(PLATFORM_PROJECT_PATH)

	var args = [
		"--path",
		absolute_path,
		"--",
		"--token=" + Global.auth_token,
		"--user_id=" + Global.user_id,
		"--username=" + Global.username,
		"--email=" + Global.user_email,
		"--first_name=" + Global.first_name,
		"--last_name=" + Global.last_name
	]

	var godot_path = OS.get_executable_path()

	print("=== LANCEMENT PLATFORM ===")
	print("Godot path: ", godot_path)
	print("Args: ", args)
	print(
		"Token: ",
		(
			Global.auth_token.substr(0, 20) + "..."
			if Global.auth_token.length() > 20
			else Global.auth_token
		)
	)
	print("User ID: ", Global.user_id)
	print("Username: ", Global.username)
	print("=======================")

	var pid = OS.create_process(godot_path, args)
	if pid == -1:
		push_error("Erreur lors du lancement du jeu Platform")
	else:
		print("Jeu Platform lancé... ", pid)


func _on_actualite_pressed() -> void:
	var err = get_tree().change_scene_to_file(ACTUALITE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_profils_pressed() -> void:
	var err = get_tree().change_scene_to_file(PROFIL_UTILISATEUR_SCENE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_accueil_pressed() -> void:
	var err = get_tree().change_scene_to_file(HOME)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_jeux_pressed() -> void:
	var err = get_tree().change_scene_to_file(JEUX)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_parametres_pressed() -> void:
	var err = get_tree().change_scene_to_file(PARAMETRES)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_boutique_pressed() -> void:
	var err = get_tree().change_scene_to_file(BOUTIQUE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_panier_pressed() -> void:
	var err = get_tree().change_scene_to_file(PANIER)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_amis_pressed() -> void:
	var err = get_tree().change_scene_to_file(AMIS)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_profiljoueur_pressed() -> void:
	var err = get_tree().change_scene_to_file(PROFIL_JOUEUR_SCENE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)


func _on_any_button_pressed(button: Button) -> void:
	button.modulate = Color(0.8, 0.8, 0.8)
	print("Bouton pressé :", button.name)


func _on_any_button_up(button: Button) -> void:
	button.modulate = Color(1, 1, 1)
