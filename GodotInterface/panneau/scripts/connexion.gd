# connexion.gd (attaché au Control racine de connexion.tscn)
extends Control

const INSCRIPTION1_SCENE := "res://scenes/inscription-page1.tscn"
const HOME_SCENE := "res://scenes/home.tscn"
const QR_BACKEND_URL := "http://87.106.90.220:5000/api"

const ERR_COLOR := Color(1, 0.25, 0.25)
const ERR_WIDTH := 2
const RADIUS := 6
const STATES: PackedStringArray = ["normal", "hover", "focus"]

@onready var btn_inscription: Button = $connexionFrame/ButtonInscription
@onready var btn_connexion: Button = $connexionFrame/ButtonSeConnecter
@onready var input_email: LineEdit = $connexionFrame/LineEditAdresseMail
@onready var input_password: LineEdit = $connexionFrame/LineEditMotDePasse
@onready var lbl_err: Label = $connexionFrame/LabelErreur
@onready var qr_texture: TextureRect = $connexionFrame/QRCodeTexture
@onready var qr_status_label: Label = $connexionFrame/LabelQRStatus

var _orig: Dictionary = {}
var _qr_session_id: String = ""
var _qr_poll_timer: Timer = null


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
			"hover": f.get_theme_stylebox("hover"),
			"focus": f.get_theme_stylebox("focus")
		}
		f.text_changed.connect(_on_text_changed.bind(f))

	if lbl_err:
		lbl_err.visible = false

	# Démarrer la génération du QR code
	_generate_qr_session()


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


func _on_connexion_reponse(succes: bool, data: Variant) -> void:
	desactiver_boutons(false)

	print("=== CONNEXION REPONSE ===")
	print("Succes: ", succes)
	print("Data: ", data)
	print("=========================")

	if succes and data is Dictionary:
		var root: Dictionary = data
		var payload: Dictionary = root
		if root.has("data") and root["data"] is Dictionary:
			payload = root["data"] as Dictionary

		var token := str(payload.get("token", root.get("token", "")))
		if token != "":
			Global.auth_token = token
			Global.player_id = str(payload.get("playerId", root.get("playerId", "")))
			Global.user_id = str(payload.get("userId", root.get("userId", "")))
			Global.user_email = str(payload.get("email", root.get("email", "")))
			Global.first_name = str(payload.get("firstName", root.get("firstName", "")))
			Global.last_name = str(payload.get("lastName", root.get("lastName", "")))
			Global.username = (
				Global.first_name if Global.first_name != "" else Global.user_email.split("@")[0]
			)

			ApiClient.utilisateur_actuel = payload
			ApiClient.set_auth_token(Global.auth_token)

			# Charger le joueur et l'adresse pour le cache
			var user_id = Global.user_id
			ApiClient.recuperer_joueur_par_userid(user_id, func(_succes_joueur, data_joueur):
				if _succes_joueur and data_joueur:
					ApiClient.joueur_actuel = data_joueur
					print("✅ Profil joueur chargé dans le cache")
				else:
					print("⚠️ Pas de profil joueur")
					ApiClient.joueur_actuel = null
			)
			
			ApiClient.recuperer_adresse(user_id, func(_succes_adresse, data_adresse):
				if _succes_adresse and data_adresse:
					ApiClient.adresse_actuelle = data_adresse
					print("✅ Adresse chargée dans le cache")
				else:
					print("⚠️ Pas d'adresse")
					ApiClient.adresse_actuelle = null
			)

			afficher_succes("Connecté ! Bienvenue " + Global.username)
			await get_tree().create_timer(1.0).timeout
			get_tree().change_scene_to_file(HOME_SCENE)
			return

		# Succès HTTP mais format inattendu (évite d'afficher "Connexion réussie" en rouge)
		push_warning("Réponse de connexion inattendue: %s" % str(root))
		afficher_erreur("Connexion impossible : réponse invalide")
		return

	var message = "Email ou mot de passe incorrect"
	if data is Dictionary and (data as Dictionary).has("message"):
		message = str((data as Dictionary).get("message"))
	afficher_erreur(message)


func _on_text_changed(_t: String, le: LineEdit) -> void:
	if not le.text.strip_edges().is_empty():
		_set_red_border(le, false)
		if lbl_err:
			lbl_err.visible = false


func _set_red_border(le: LineEdit, on: bool) -> void:
	if on:
		var dict_for_le: Dictionary = _orig.get(le, {}) as Dictionary
		var base_sb: StyleBox = (
			dict_for_le.get("normal", le.get_theme_stylebox("normal")) as StyleBox
		)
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


# ==================== QR CODE LOGIN ====================

func _generate_qr_session() -> void:
	if qr_status_label:
		qr_status_label.text = "Chargement du QR code..."

	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_qr_generate_response.bind(http))
	http.request(
		QR_BACKEND_URL + "/auth/qr/generate",
		["Content-Type: application/json"],
		HTTPClient.METHOD_POST,
		"{}"
	)


func _on_qr_generate_response(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	http.queue_free()

	if response_code != 200:
		if qr_status_label:
			qr_status_label.text = "Erreur de connexion au serveur"
		# Réessayer après 5s
		await get_tree().create_timer(5.0).timeout
		_generate_qr_session()
		return

	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		return

	var data: Dictionary = json.data
	if not data.get("success", false):
		return

	_qr_session_id = data.get("sessionId", "")
	var qr_image_b64: String = data.get("qrImage", "")

	if qr_image_b64.is_empty():
		return

	# Décoder l'image base64 du serveur (format: data:image/png;base64,...)
	var base64_data: String = qr_image_b64
	if base64_data.find(",") != -1:
		base64_data = base64_data.substr(base64_data.find(",") + 1)

	var raw_bytes: PackedByteArray = Marshalls.base64_to_raw(base64_data)
	var img: Image = Image.new()
	var err: int = img.load_png_from_buffer(raw_bytes)
	if err == OK and qr_texture:
		qr_texture.texture = ImageTexture.create_from_image(img)

	if qr_status_label:
		qr_status_label.text = "Scannez avec l'app mobile"

	# Démarrer le polling
	_start_qr_polling()


func _start_qr_polling() -> void:
	# Arrêter le timer précédent
	if _qr_poll_timer and is_instance_valid(_qr_poll_timer):
		_qr_poll_timer.stop()
		_qr_poll_timer.queue_free()

	_qr_poll_timer = Timer.new()
	_qr_poll_timer.wait_time = 2.0
	_qr_poll_timer.autostart = true
	_qr_poll_timer.timeout.connect(_poll_qr_status)
	add_child(_qr_poll_timer)


func _poll_qr_status() -> void:
	if _qr_session_id.is_empty():
		return

	var http := HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(_on_qr_status_response.bind(http))
	http.request(
		QR_BACKEND_URL + "/auth/qr/status/" + _qr_session_id,
		[],
		HTTPClient.METHOD_GET
	)


func _on_qr_status_response(_result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, http: HTTPRequest) -> void:
	http.queue_free()

	if response_code != 200:
		return

	var json := JSON.new()
	if json.parse(body.get_string_from_utf8()) != OK:
		return

	var data: Dictionary = json.data
	var status: String = data.get("status", "")

	match status:
		"approved":
			_stop_qr_polling()
			_on_qr_approved(data)
		"expired":
			_stop_qr_polling()
			_generate_qr_session() # Regénérer
		"pending":
			pass # Continuer le polling


func _on_qr_approved(data: Dictionary) -> void:
	var token: String = data.get("token", "")
	var user: Dictionary = data.get("user", {})

	if token.is_empty():
		afficher_erreur("Erreur: token manquant")
		return

	# Stocker les données utilisateur
	Global.auth_token = token
	Global.user_id = str(user.get("userId", ""))
	Global.user_email = user.get("email", "")
	Global.first_name = user.get("firstName", "")
	Global.last_name = user.get("lastName", "")
	Global.username = (
		Global.first_name if Global.first_name != "" else Global.user_email.split("@")[0]
	)

	ApiClient.utilisateur_actuel = user
	ApiClient.set_auth_token(Global.auth_token)

	if qr_status_label:
		qr_status_label.add_theme_color_override("font_color", Color(0.4, 1, 0.4))
		qr_status_label.text = "Connecté ! Bienvenue " + Global.username

	afficher_succes("Connecté via QR ! Bienvenue " + Global.username)
	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file(HOME_SCENE)


func _stop_qr_polling() -> void:
	if _qr_poll_timer and is_instance_valid(_qr_poll_timer):
		_qr_poll_timer.stop()
		_qr_poll_timer.queue_free()
		_qr_poll_timer = null
