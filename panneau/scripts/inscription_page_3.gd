extends Control

const INSCRIPTION_PAGE3_SCENE := "res://scenes/inscription-page3.tscn"
const INSCRIPTION_PAGE2_SCENE := "res://scenes/inscription-page2.tscn"

@onready var btn_suivant: Button = $connexionFrame/Buttoninscrire
@onready var btn_retour : Button = $connexionFrame/ButtonRetour
@onready var mail     : LineEdit = $connexionFrame/LineEditEmail
@onready var confmail : LineEdit = $connexionFrame/LineEditConfEmail
@onready var MDP      : LineEdit = $connexionFrame/LineEditMDP
@onready var confMDP  : LineEdit = $connexionFrame/LineEditCondMDP
@onready var lbl_err  : Label    = $connexionFrame/LabelErreur

const ERR_COLOR := Color(1, 0.25, 0.25)
const ERR_WIDTH := 2
const RADIUS    := 6
const STATES: PackedStringArray = ["normal", "hover", "focus"]

# Règles MDP
const MIN_PWD_LEN := 8   # ajuste si besoin

var _orig: Dictionary = {}  # LineEdit -> {normal,hover,focus}
var _show_errors := false

# EMAIL: regex solide (domaine ASCII)
var EMAIL_RE: RegEx

func _ready() -> void:
	# EMAIL: compile regex
	EMAIL_RE = RegEx.new()
	var pattern := r"^(?=.{1,254}$)(?=.{1,64}@)[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+" \
		+ r"(?:\.[A-Za-z0-9!#$%&'*+/=?^_`{|}~-]+)*@" \
		+ r"(?:[A-Za-z0-9](?:[A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+" \
		+ r"[A-Za-z]{2,63}$"
	var err := EMAIL_RE.compile(pattern)
	if err != OK:
		push_error("EMAIL_RE compile error: %s" % err)

	# PASSWORD: masquer les champs avec des “étoiles”
	MDP.secret = true
	confMDP.secret = true
	# Optionnel: changer le caractère (par défaut '•')
	MDP.secret_character = "•"
	confMDP.secret_character = "•"

	btn_retour.pressed.connect(_on_retour)
	btn_suivant.pressed.connect(_on_suivant)
	btn_retour.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_suivant.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# Mémorise styles + signaux
	for f in _fields():
		_orig[f] = {
			"normal": f.get_theme_stylebox("normal"),
			"hover":  f.get_theme_stylebox("hover"),
			"focus":  f.get_theme_stylebox("focus")
		}
		f.text_changed.connect(_on_text_changed.bind(f))

	if lbl_err:
		lbl_err.visible = false

	_restore_all_borders()

func _on_retour() -> void:
	var err := get_tree().change_scene_to_file(INSCRIPTION_PAGE2_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)

func _on_suivant() -> void:
	_show_errors = true

	# 1) champs vides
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

	# 2) emails
	if not _validate_emails(true):
		return

	# 3) PASSWORD: vérif des deux mots de passe
	if not _validate_passwords(true):
		return

	# 4) OK -> prochaine scène
	if lbl_err: lbl_err.visible = false
	var err := get_tree().change_scene_to_file(INSCRIPTION_PAGE3_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)

func _fields() -> Array[LineEdit]:
	return [mail, confmail, MDP, confMDP]

func _on_text_changed(_t: String, le: LineEdit) -> void:
	if not _show_errors:
		_restore_border(le)
		if lbl_err: lbl_err.visible = false
		return
	# Après premier clic: mise à jour live
	var empty := le.text.strip_edges().is_empty()
	_set_red_border(le, empty)
	_validate_emails(true)
	_validate_passwords(true)

# EMAIL
func _validate_emails(show_ui: bool) -> bool:
	var email_txt := mail.text.strip_edges()
	var conf_txt  := confmail.text.strip_edges()

	var ok1 := EMAIL_RE.search(email_txt) != null
	var ok2 := EMAIL_RE.search(conf_txt) != null
	var same := email_txt == conf_txt
	var all_ok := ok1 and ok2 and same

	if show_ui:
		_set_red_border(mail, not ok1)
		_set_red_border(confmail, not ok2 or (ok1 and ok2 and not same))
		if lbl_err:
			if not ok1 and not ok2: lbl_err.text = "Les deux adresses e‑mail sont invalides."
			elif not ok1:          lbl_err.text = "L’adresse e‑mail est invalide."
			elif not ok2:          lbl_err.text = "La confirmation d’e‑mail est invalide."
			elif not same:         lbl_err.text = "Les deux adresses e‑mail ne correspondent pas."
			lbl_err.visible = not all_ok
	return all_ok

# PASSWORD
func _validate_passwords(show_ui: bool) -> bool:
	var p1 := MDP.text
	var p2 := confMDP.text

	var ok_len1 := p1.length() >= MIN_PWD_LEN
	var ok_len2 := p2.length() >= MIN_PWD_LEN
	var same := p1 == p2
	var all_ok := ok_len1 and ok_len2 and same

	if show_ui:
		# Bordures: rouge si trop court ou mismatch
		_set_red_border(MDP, not ok_len1)
		_set_red_border(confMDP, not ok_len2 or (ok_len1 and ok_len2 and not same))

		if lbl_err and not all_ok:
			if not ok_len1 and not ok_len2:
				lbl_err.text = "Les deux mots de passe sont trop courts (min %d caractères)." % MIN_PWD_LEN
			elif not ok_len1:
				lbl_err.text = "Mot de passe trop court (min %d caractères)." % MIN_PWD_LEN
			elif not ok_len2:
				lbl_err.text = "Confirmation du mot de passe trop courte (min %d caractères)." % MIN_PWD_LEN
			elif not same:
				lbl_err.text = "Les deux mots de passe ne correspondent pas."
			lbl_err.visible = true
	return all_ok

# Styles utilitaires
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
