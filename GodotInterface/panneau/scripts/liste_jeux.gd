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
const CONNEXION := "res://scenes/connexion.tscn"

# TODO : à modifier le chemin et mettre les jeux dans le dossier du projet
const SNAKE_PROJECT_PATH := "../snake"
const PLATFORM_PROJECT_PATH := "../jeux-platform"

@onready var btn_panier: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonPanier") as Button
@onready var btn_accueil: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAccueil
@onready
var btn_actualite: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonActualites") as Button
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
@onready var btn_deconnexion: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonDeconnexion") as Button

var games_container: HBoxContainer


func _hide_panier_actualite_search() -> void:
	var panel := get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel")
	if panel == null:
		return

	for node_name in ["ButtonPanier", "Shoppingcart", "ButtonActualites", "LogoActualités", "LineEditRechercher"]:
		var n := (panel as Node).get_node_or_null(node_name)
		if n == null:
			continue
		if n is CanvasItem:
			(n as CanvasItem).visible = false
		if n is Control:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_hide_panier_actualite_search()
	ApiClient.afficher_mon_avatar(btn_profils)

	btn_profils.pressed.connect(_on_profils_pressed)
	btn_jeux.pressed.connect(_on_jeux_pressed)
	btn_boutique.pressed.connect(_on_boutique_pressed)
	btn_amis.pressed.connect(_on_amis_pressed)
	btn_profiljoueur.pressed.connect(_on_profiljoueur_pressed)
	btn_parametres.pressed.connect(_on_parametres_pressed)
	btn_accueil.pressed.connect(_on_accueil_pressed)
	if btn_deconnexion:
		btn_deconnexion.pressed.connect(_on_deconnexion_pressed)

	btn_profils.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_jeux.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_boutique.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_amis.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_profiljoueur.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_parametres.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_accueil.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if btn_deconnexion:
		btn_deconnexion.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	_creer_cartes_jeux_like_home()


func _creer_cartes_jeux_like_home() -> void:
	var panel: Control = $ScrollContainer/MarginContainer/VBoxContainer/Panel

	# Nettoyer ce que la page "Jeux" avait avant (pour avoir la même chose que Home)
	var old_title := panel.get_node_or_null("LabelisteJeux")
	if old_title:
		old_title.queue_free()
	var old_search := panel.get_node_or_null("LineEditRechercher")
	if old_search:
		old_search.queue_free()
	var old_line := panel.get_node_or_null("Line1")
	if old_line:
		old_line.queue_free()
	var old_container := panel.get_node_or_null("JeuxContainer")
	if old_container:
		old_container.queue_free()

	# Titre (même position/texte que Home)
	var games_title = panel.get_node_or_null("GamesTitle")
	if games_title == null:
		games_title = Label.new()
		games_title.name = "GamesTitle"
		games_title.position = Vector2(236, 190)
		games_title.add_theme_font_size_override("font_size", 20)
		games_title.text = "Nos Jeux Disponibles"
		panel.add_child(games_title)

	# Container des cartes (même que Home)
	games_container = panel.get_node_or_null("GamesContainer") as HBoxContainer
	if games_container == null:
		games_container = HBoxContainer.new()
		games_container.name = "GamesContainer"
		games_container.position = Vector2(230, 240)
		games_container.custom_minimum_size = Vector2(740, 360)
		games_container.add_theme_constant_override("separation", 30)
		games_container.alignment = BoxContainer.ALIGNMENT_CENTER
		panel.add_child(games_container)
	else:
		for child in games_container.get_children():
			child.queue_free()

	_creer_carte_jeu("Platformer", "Jeu de plateforme multijoueur", "res://assets/imageplatform.png", _on_platform_pressed)
	_creer_carte_jeu("Snake", "Jeu classique Snake en ligne", "res://assets/snake.png", _on_snake_pressed)


func _creer_carte_jeu(nom: String, description: String, image_path: String, callback: Callable) -> void:
	var game_card = Panel.new()
	game_card.custom_minimum_size = Vector2(340, 360)

	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.056, 0.056, 0.056, 1.0)
	style.border_color = Color(0.2, 0.6, 0.3, 1)
	style.set_border_width_all(3)
	style.corner_radius_top_left = 15
	style.corner_radius_top_right = 15
	style.corner_radius_bottom_left = 15
	style.corner_radius_bottom_right = 15
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 8
	game_card.add_theme_stylebox_override("panel", style)

	var texture_rect = TextureRect.new()
	texture_rect.texture = load(image_path)
	texture_rect.position = Vector2(20, 20)
	texture_rect.custom_minimum_size = Vector2(300, 180)
	texture_rect.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	game_card.add_child(texture_rect)

	var label_nom = Label.new()
	label_nom.text = nom
	label_nom.position = Vector2(20, 215)
	label_nom.add_theme_font_size_override("font_size", 28)
	label_nom.add_theme_color_override("font_color", Color(0.85, 0.9, 1, 1))
	game_card.add_child(label_nom)

	var label_desc = Label.new()
	label_desc.text = description
	label_desc.position = Vector2(20, 250)
	label_desc.custom_minimum_size = Vector2(300, 40)
	label_desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	label_desc.add_theme_font_size_override("font_size", 14)
	label_desc.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75, 1))
	game_card.add_child(label_desc)

	var btn_jouer = Button.new()
	btn_jouer.text = "JOUER"
	btn_jouer.position = Vector2(100, 300)
	btn_jouer.custom_minimum_size = Vector2(140, 45)
	btn_jouer.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var btn_style = StyleBoxFlat.new()
	btn_style.bg_color = Color(0.2, 0.6, 0.3, 1)
	# Même corner radius que le bouton vert de base (Home)
	btn_style.corner_radius_top_left = 10
	btn_style.corner_radius_top_right = 10
	btn_style.corner_radius_bottom_left = 10
	btn_style.corner_radius_bottom_right = 10
	btn_jouer.add_theme_stylebox_override("normal", btn_style)
	btn_jouer.add_theme_stylebox_override("focus", btn_style.duplicate())
	btn_jouer.add_theme_font_size_override("font_size", 18)

	var btn_style_hover = btn_style.duplicate()
	btn_style_hover.bg_color = Color(0.25, 0.7, 0.35, 1)
	btn_jouer.add_theme_stylebox_override("hover", btn_style_hover)

	var btn_style_pressed = btn_style.duplicate()
	btn_style_pressed.bg_color = Color(0.15, 0.5, 0.25, 1)
	btn_jouer.add_theme_stylebox_override("pressed", btn_style_pressed)

	btn_jouer.pressed.connect(callback)
	game_card.add_child(btn_jouer)

	games_container.add_child(game_card)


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


func _on_deconnexion_pressed() -> void:
	Global.logout()
	var err = get_tree().change_scene_to_file(CONNEXION)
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
