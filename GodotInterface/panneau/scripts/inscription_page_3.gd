extends Control

const CONNEXION_SCENE := "res://scenes/connexion.tscn"
const HOME_SCENE := "res://scenes/home.tscn"
const INSCRIPTION_PAGE2_SCENE := "res://scenes/inscription-page2.tscn"

@onready var btn_suivant: Button = $connexionFrame/Buttoninscrire
@onready var btn_retour: Button = $connexionFrame/ButtonRetour
@onready var mail: LineEdit = $connexionFrame/LineEditEmail
@onready var confmail: LineEdit = $connexionFrame/LineEditConfEmail
@onready var MDP: LineEdit = $connexionFrame/LineEditMDP
@onready var confMDP: LineEdit = $connexionFrame/LineEditCondMDP
@onready var lbl_err: Label = $connexionFrame/LabelErreur

const ERR_COLOR := Color(1, 0.25, 0.25)
const ERR_WIDTH := 2
const RADIUS := 6
const STATES: PackedStringArray = ["normal", "hover", "focus"]


const MIN_PWD_LEN := 8

var _orig: Dictionary = {}
var _show_errors := false


var EMAIL_RE: RegEx

func _ready() -> void:
	EMAIL_RE = RegEx.new()
	var pattern := r"^(?=.{1,254}$)(?=.{1,64}@)[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+" \
		+r"(?:\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*@" \
		+r"(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+" \
		+r"[A-Za-z]{2,63}$"
	var err := EMAIL_RE.compile(pattern)
	if err != OK:
		push_error("EMAIL_RE compile error: %s" % err)

	MDP.secret = true
	confMDP.secret = true
	MDP.secret_character = "•"
	confMDP.secret_character = "•"

	btn_retour.pressed.connect(_on_retour)
	btn_suivant.pressed.connect(_on_suivant)
	btn_retour.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_suivant.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


	for f in _fields():
		_orig[f] = {
			"normal": f.get_theme_stylebox("normal"),
			"hover": f.get_theme_stylebox("hover"),
			"focus": f.get_theme_stylebox("focus")
		}
		f.text_changed.connect(_on_text_changed.bind(f))

	if lbl_err:
		lbl_err.visible = false

	_restore_from_global()

	_restore_all_borders()


func _restore_from_global() -> void:
	if mail:
		mail.text = Global.inscription_email
		mail.caret_column = mail.text.length()
	if confmail:
		confmail.text = Global.inscription_email_confirm if Global.inscription_email_confirm != "" else Global.inscription_email
		confmail.caret_column = confmail.text.length()
	if MDP:
		MDP.text = Global.inscription_password
		MDP.caret_column = MDP.text.length()
	if confMDP:
		confMDP.text = Global.inscription_password_confirm if Global.inscription_password_confirm != "" else Global.inscription_password
		confMDP.caret_column = confMDP.text.length()


func _save_to_global() -> void:
	Global.inscription_email = mail.text.strip_edges()
	Global.inscription_email_confirm = confmail.text.strip_edges()
	Global.inscription_password = MDP.text
	Global.inscription_password_confirm = confMDP.text

func _on_retour() -> void:
	_save_to_global()
	var err := get_tree().change_scene_to_file(INSCRIPTION_PAGE2_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)

func _on_suivant() -> void:
	_save_to_global()
	_show_errors = true

	var empties: Array[LineEdit] = []
	for f in _fields():
		var empty := f.text.strip_edges().is_empty()
		if _show_errors: _set_red_border(f, empty)
		if empty: empties.append(f)

	if empties.size() > 0:
		if lbl_err:
			lbl_err.text = "Merci de remplir tous les champs." if empties.size() == _fields().size() else "Complétez les champs surlignés en rouge."
			lbl_err.visible = true
		empties[0].grab_focus()
		return

	if not _validate_emails(true):
		return

	if not _validate_passwords(true):
		return

	if lbl_err: lbl_err.visible = false

	# Normaliser ce qui part à l'API (les champs principaux)
	Global.inscription_email = mail.text.strip_edges()
	Global.inscription_password = MDP.text
	
	desactiver_boutons(true)
	afficher_statut("Inscription en cours...")
	
	# Appel API d'inscription
	ApiClient.inscription(
		Global.inscription_email,
		Global.inscription_password,
		Global.inscription_prenom,
		Global.inscription_nom,
		Global.inscription_date_naissance,
		Global.inscription_telephone,
		Global.inscription_localisation,
		_on_inscription_reponse
	)

func _on_inscription_reponse(succes: bool, data) -> void:
	desactiver_boutons(false)
	
	print("=== INSCRIPTION REPONSE ===")
	print("Succes: ", succes)
	print("Data: ", data)
	print("===========================")
	
	if succes and data is Dictionary and data.has("token"):
		Global.auth_token = data.get("token", "")
		Global.user_id = str(data.get("userId", ""))
		Global.user_email = data.get("email", "")
		Global.first_name = data.get("firstName", "")
		Global.last_name = data.get("lastName", "")
		Global.username = Global.first_name if Global.first_name != "" else Global.user_email.split("@")[0]
		
		ApiClient.set_auth_token(Global.auth_token)
		afficher_statut("Création du profil joueur...")
		desactiver_boutons(true)
		var player_username = Global.inscription_pseudo if Global.inscription_pseudo != "" else Global.first_name
		
		print("📝 Création du joueur avec pseudo: ", player_username)
		ApiClient.creer_joueur(player_username, Global.user_id, func(player_succes, player_data):
			desactiver_boutons(false)
			if player_succes:
				print("✅ Joueur créé avec succès")
				ApiClient.joueur_actuel = player_data
				Global.player_id = str(player_data.get("playerId", ""))
				if player_data.has("username"):
					Global.username = player_data.get("username", "")
			else:
				print("❌ Erreur lors de la création du joueur: ", player_data)
			
			Global.clear_inscription_data()
			
			afficher_succes("Compte créé ! Bienvenue " + Global.username)
			await get_tree().create_timer(1.0).timeout
			get_tree().change_scene_to_file(HOME_SCENE)
		)
	elif succes:
		Global.clear_inscription_data()
		afficher_succes("Compte créé ! Connectez-vous maintenant")
		await get_tree().create_timer(1.0).timeout
		get_tree().change_scene_to_file(CONNEXION_SCENE)
	else:
		var message = "Erreur lors de l'inscription"
		if data is Dictionary and data.has("message"):
			message = data.get("message")
		afficher_erreur(message)


func desactiver_boutons(disabled: bool) -> void:
	btn_suivant.disabled = disabled
	btn_retour.disabled = disabled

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

func _fields() -> Array[LineEdit]:
	return [mail, confmail, MDP, confMDP]

func _on_text_changed(_t: String, le: LineEdit) -> void:
	# Toujours valider le mot de passe quand on tape dedans pour afficher les exigences
	if le == MDP or le == confMDP:
		_validate_passwords(true)
	
	if not _show_errors:
		_restore_border(le)
		# Ne pas cacher l'erreur si on tape dans le mot de passe (pour voir les exigences)
		if lbl_err and le != MDP and le != confMDP:
			lbl_err.visible = false
		return
	var empty := le.text.strip_edges().is_empty()
	_set_red_border(le, empty)
	_validate_emails(true)
	_validate_passwords(true)

func _validate_emails(show_ui: bool) -> bool:
	var email_txt := mail.text.strip_edges()
	var conf_txt := confmail.text.strip_edges()

	var ok1 := EMAIL_RE.search(email_txt) != null
	var ok2 := EMAIL_RE.search(conf_txt) != null
	var same := email_txt == conf_txt
	var all_ok := ok1 and ok2 and same

	if show_ui:
		_set_red_border(mail, not ok1)
		_set_red_border(confmail, not ok2 or (ok1 and ok2 and not same))
		if lbl_err:
			if not ok1 and not ok2: lbl_err.text = "Les deux adresses e‑mail sont invalides."
			elif not ok1: lbl_err.text = "L’adresse e‑mail est invalide."
			elif not ok2: lbl_err.text = "La confirmation d’e‑mail est invalide."
			elif not same: lbl_err.text = "Les deux adresses e‑mail ne correspondent pas."
			lbl_err.visible = not all_ok
	return all_ok

func _validate_passwords(show_ui: bool) -> bool:
	var p1 := MDP.text
	var p2 := confMDP.text

	# Validation complète du mot de passe
	var has_length := p1.length() >= MIN_PWD_LEN
	var has_upper := _has_uppercase(p1)
	var has_digit := _has_digit(p1)
	var has_special := _has_special_char(p1)
	
	var ok_pwd1 := has_length and has_upper and has_digit and has_special
	var ok_len2 := p2.length() >= MIN_PWD_LEN
	var same := p1 == p2
	var all_ok := ok_pwd1 and ok_len2 and same

	if show_ui:
		_set_red_border(MDP, not ok_pwd1)
		_set_red_border(confMDP, not ok_len2 or (ok_pwd1 and ok_len2 and not same))

		if lbl_err and not all_ok:
			# Afficher le premier critère manquant dans l'ordre de priorité
			if not has_length:
				lbl_err.text = "Il manque au moins %d caractères" % MIN_PWD_LEN
			elif not has_upper:
				lbl_err.text = "Il manque une majuscule"
			elif not has_digit:
				lbl_err.text = "Il manque un chiffre"
			elif not has_special:
				lbl_err.text = "Il manque un caractère spécial (!@#$%...)"
			elif not ok_len2:
				lbl_err.text = "Confirmation du mot de passe trop courte (min %d caractères)." % MIN_PWD_LEN
			elif not same:
				lbl_err.text = "Les deux mots de passe ne correspondent pas."
			lbl_err.visible = true
	return all_ok

func _has_uppercase(text: String) -> bool:
	for i in range(text.length()):
		var c = text[i]
		if c >= 'A' and c <= 'Z':
			return true
	return false

func _has_digit(text: String) -> bool:
	for i in range(text.length()):
		var c = text[i]
		if c >= '0' and c <= '9':
			return true
	return false

func _has_special_char(text: String) -> bool:
	var special_chars = "!@#$%^&*()_+-=[]{}|;:',.<>?/~`"
	for i in range(text.length()):
		if special_chars.contains(text[i]):
			return true
	return false

func _restore_all_borders() -> void:
	for f in _fields():
		_restore_border(f)

func _restore_border(le: LineEdit) -> void:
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
		_restore_border(le)
