extends Control

const CONNEXION_SCENE := "res://scenes/connexion.tscn"
const INSCRIPTION_PAGE2_SCENE := "res://scenes/inscription-page2.tscn"

@onready var btn_suivant: Button = $Panel/connexionFrame/ButtonSuivant
@onready var btn_retour : Button = $Panel/connexionFrame/ButtonRetour
@onready var nom     : LineEdit = $Panel/connexionFrame/LineEditNom
@onready var prenom  : LineEdit = $Panel/connexionFrame/LineEditPrenom
@onready var date_na : LineEdit = $Panel/connexionFrame/LineEditDate
@onready var tel     : LineEdit = $Panel/connexionFrame/LineEditNumero
@onready var lbl_err : Label    = $Panel/connexionFrame/LabelErreur

const ERR_COLOR := Color(1, 0.25, 0.25)
const ERR_WIDTH := 2
const RADIUS    := 6
const STATES: PackedStringArray = ["normal", "hover", "focus"]

# Dictionnaire des styles initiaux
var _orig: Dictionary = {}  # clef: LineEdit, valeur: Dictionary {normal,hover,focus}

# sauvegarde des styles initiaux résolus

func _ready() -> void:
	btn_retour.pressed.connect(_on_retour)
	btn_suivant.pressed.connect(_on_suivant)

	# mémorise les styles d'origine une seule fois
	for f in _fields():
		_orig[f] = {
			"normal": f.get_theme_stylebox("normal"),
			"hover":  f.get_theme_stylebox("hover"),
			"focus":  f.get_theme_stylebox("focus")
		}
		f.text_changed.connect(_on_text_changed.bind(f))

	if lbl_err:
		lbl_err.visible = false

func _on_retour() -> void:
	var err := get_tree().change_scene_to_file(CONNEXION_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)

func _on_suivant() -> void:
	var empties: Array[LineEdit] = []
	for f in _fields():
		var empty := f.text.strip_edges().is_empty()
		_set_red_border(f, empty)
		if empty:
			empties.append(f)

	if empties.size() > 0:
		if lbl_err:
			lbl_err.text = "Merci de remplir tous les champs." if empties.size() == _fields().size() else "Complétez les champs surlignés en rouge."
			lbl_err.visible = true
		empties[0].grab_focus()
		return

	if lbl_err:
		lbl_err.visible = false

	var err := get_tree().change_scene_to_file(INSCRIPTION_PAGE2_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)

func _fields() -> Array[LineEdit]:
	return [nom, prenom, date_na, tel]

func _on_text_changed(_t: String, le: LineEdit) -> void:
	if le.text.strip_edges().is_empty():
		_set_red_border(le, true)
	else:
		_set_red_border(le, false)
		if lbl_err:
			lbl_err.visible = false

# Applique/retire une bordure rouge. À false, on restaure EXACTEMENT le style initial.
# Applique/retire une bordure rouge. À false, on restaure EXACTEMENT le style initial.
func _set_red_border(le: LineEdit, on: bool) -> void:
	if on:
		# Récupère le style "normal" d'origine de façon typée (pas d'inférence depuis Variant)
		var dict_for_le: Dictionary = _orig.get(le, {}) as Dictionary
		var base_sb: StyleBox = dict_for_le.get("normal", le.get_theme_stylebox("normal")) as StyleBox

		var sb: StyleBoxFlat
		if base_sb is StyleBoxFlat:
			sb = (base_sb as StyleBoxFlat).duplicate()
		else:
			sb = StyleBoxFlat.new()
			sb.draw_center = false  # évite de recouvrir un fond inconnu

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

		# Même rendu pour tous les états
		le.add_theme_stylebox_override("normal", sb)
		le.add_theme_stylebox_override("hover", sb.duplicate())
		le.add_theme_stylebox_override("focus", sb.duplicate())

	else:
		# Restaure exactement ce qui a été mémorisé
		var stored: Dictionary = _orig.get(le, {}) as Dictionary
		if stored.is_empty():
			# Repli: on enlève les overrides si on n'a rien mémorisé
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
