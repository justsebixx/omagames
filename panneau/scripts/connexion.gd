# connexion.gd (attaché au Control racine de connexion.tscn)
extends Control

const INSCRIPTION1_SCENE := "res://scenes/inscription-page1.tscn"
const HOME_SCENE := "res://scenes/home.tscn"

const ERR_COLOR := Color(1, 0.25, 0.25)
const ERR_WIDTH := 2
const RADIUS    := 6
const STATES: PackedStringArray = ["normal", "hover", "focus"]

@onready var btn_inscription: Button = $connexionFrame/ButtonInscription
@onready var btn_connexion: Button = $connexionFrame/ButtonSeConnecter
@onready var input_email: LineEdit = $connexionFrame/LineEditAdresseMail
@onready var input_password: LineEdit = $connexionFrame/LineEditMotDePasse
@onready var lbl_err: Label = $connexionFrame/LabelErreur

var _orig: Dictionary = {}

func _ready() -> void:
	btn_inscription.pressed.connect(_on_inscription_pressed)
	btn_connexion.pressed.connect(_on_connexion_pressed)
	btn_inscription.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_connexion.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	input_password.secret = true
	input_password.secret_character = "•"
	
	for f in [input_email, input_password]:
		_orig[f] = {
			"normal": f.get_theme_stylebox("normal"),
			"hover":  f.get_theme_stylebox("hover"),
			"focus":  f.get_theme_stylebox("focus")
		}
		f.text_changed.connect(_on_text_changed.bind(f))
	
	if lbl_err:
		lbl_err.visible = false

func _on_inscription_pressed() -> void:
	var err := get_tree().change_scene_to_file(INSCRIPTION1_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)
		
func _on_connexion_pressed() -> void:
	var email = input_email.text.strip_edges()
	var password = input_password.text
	
	# Validation de base
	var has_error := false
	
	if email.length() < 5 or not "@" in email:
		_set_red_border(input_email, true)
		has_error = true
	else:
		_set_red_border(input_email, false)
	
	if password.length() < 6:
		_set_red_border(input_password, true)
		has_error = true
	else:
		_set_red_border(input_password, false)
	
	if has_error:
		afficher_erreur("Veuillez remplir correctement tous les champs")
		return
	
	# Désactiver les boutons pendant la requête
	desactiver_boutons(true)
	afficher_statut("Connexion en cours...")
	
	# Appel API
	ApiClient.connexion(email, password, _on_connexion_reponse)

func _on_connexion_reponse(succes: bool, data) -> void:
	desactiver_boutons(false)
	
	print("=== CONNEXION REPONSE ===")
	print("Succes: ", succes)
	print("Data: ", data)
	print("=========================")
	
	if succes and data is Dictionary and data.has("token"):
		Global.auth_token = data.get("token", "")
		Global.user_id = str(data.get("userId", ""))
		Global.user_email = data.get("email", "")
		Global.first_name = data.get("firstName", "")
		Global.last_name = data.get("lastName", "")
		Global.username = Global.first_name if Global.first_name != "" else Global.user_email.split("@")[0]
		
		ApiClient.utilisateur_actuel = data
		ApiClient.set_auth_token(Global.auth_token)
		
		# Récupérer les informations du joueur
		afficher_statut("Chargement du profil...")
		desactiver_boutons(true)
		ApiClient.recuperer_joueur_par_userid(Global.user_id, _on_recuperation_joueur)
	else:
		var message = "Email ou mot de passe incorrect"
		if data is Dictionary and data.has("message"):
			message = data.get("message")
		afficher_erreur(message)

func _on_recuperation_joueur(succes: bool, data) -> void:
	desactiver_boutons(false)
	
	print("=== RECUPERATION JOUEUR ===")
	print("Succes: ", succes)
	print("Data: ", data)
	print("===========================")
	
	if succes and data is Dictionary:
		# Récupérer les informations du joueur
		Global.player_id = str(data.get("playerId", ""))
		if data.has("username"):
			Global.username = data.get("username", "")
		
		ApiClient.joueur_actuel = data
		
		afficher_succes("Connecté ! Bienvenue " + Global.username)
		await get_tree().create_timer(1.0).timeout
		get_tree().change_scene_to_file(HOME_SCENE)
	else:
		# Si le joueur n'existe pas, le créer automatiquement
		print("Joueur non trouvé, création automatique...")
		afficher_statut("Création du profil joueur...")
		desactiver_boutons(true)
		ApiClient.creer_joueur(Global.first_name, Global.user_id, _on_creation_joueur_connexion)

func _on_text_changed(_t: String, le: LineEdit) -> void:
	if not le.text.strip_edges().is_empty():
		_set_red_border(le, false)
		if lbl_err:
			lbl_err.visible = false

func _on_creation_joueur_connexion(succes: bool, data) -> void:
	desactiver_boutons(false)
	
	print("=== CREATION JOUEUR (CONNEXION) ===")
	print("Succes: ", succes)
	print("Data: ", data)
	print("===================================")
	
	if succes and data is Dictionary:
		Global.player_id = str(data.get("playerId", ""))
		if data.has("username"):
			Global.username = data.get("username", "")
		
		ApiClient.joueur_actuel = data
		
		afficher_succes("Connecté ! Bienvenue " + Global.username)
		await get_tree().create_timer(1.0).timeout
		get_tree().change_scene_to_file(HOME_SCENE)
	else:
		# En cas d'erreur, on continue quand même vers home
		afficher_succes("Connecté ! Bienvenue")
		await get_tree().create_timer(1.0).timeout
		get_tree().change_scene_to_file(HOME_SCENE)

func _set_red_border(le: LineEdit, on: bool) -> void:
	if on:
		var dict_for_le: Dictionary = _orig.get(le, {}) as Dictionary
		var base_sb: StyleBox = dict_for_le.get("normal", le.get_theme_stylebox("normal")) as StyleBox
		var sb: StyleBoxFlat
		if base_sb is StyleBoxFlat:
			sb = (base_sb as StyleBoxFlat).duplicate()
		else:
			sb = StyleBoxFlat.new()
			sb.draw_center = false
		sb.border_color = ERR_COLOR
		sb.border_width_left = ERR_WIDTH
		sb.border_width_right = ERR_WIDTH
		sb.border_width_top = ERR_WIDTH
		sb.border_width_bottom = ERR_WIDTH
		sb.corner_radius_top_left = RADIUS
		sb.corner_radius_top_right = RADIUS
		sb.corner_radius_bottom_left = RADIUS
		sb.corner_radius_bottom_right = RADIUS
		sb.anti_aliasing = true
		le.add_theme_stylebox_override("normal", sb)
		le.add_theme_stylebox_override("hover", sb.duplicate())
		le.add_theme_stylebox_override("focus", sb.duplicate())
	else:
		var stored: Dictionary = _orig.get(le, {}) as Dictionary
		if stored.is_empty():
			for state in STATES:
				le.remove_theme_stylebox_override(state)
		else:
			for state in STATES:
				var s: StyleBox = stored.get(state, null) as StyleBox
				if s != null:
					le.add_theme_stylebox_override(state, s)
				else:
					le.remove_theme_stylebox_override(state)
	le.queue_redraw()

func desactiver_boutons(disabled: bool) -> void:
	btn_connexion.disabled = disabled
	btn_inscription.disabled = disabled

func afficher_erreur(message: String) -> void:
	if lbl_err:
		lbl_err.text = message
		lbl_err.add_theme_color_override("font_color", Color(1, 0.4, 0.4))
		lbl_err.visible = true

func afficher_statut(message: String) -> void:
	if lbl_err:
		lbl_err.text = message
		lbl_err.add_theme_color_override("font_color", Color(0.9, 0.9, 0.5))
		lbl_err.visible = true

func afficher_succes(message: String) -> void:
	if lbl_err:
		lbl_err.text = message
		lbl_err.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
		lbl_err.visible = true
