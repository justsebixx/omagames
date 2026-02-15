extends Control

const SIGNUP_SCENE := "res://scenes/inscription-page1.tscn"
const INSCRIPTION_PAGE2_SCENE := "res://scenes/inscription-page3.tscn"

@onready var btn_suivant: Button = $connexionFrame/ButtonSuivant
@onready var btn_retour: Button = $connexionFrame/ButtonRetour
@onready var pseudo: LineEdit = $connexionFrame/LineEditPseudo
@onready var lbl_err: Label = $connexionFrame/LabelErreur

const ERR_COLOR := Color(1, 0.25, 0.25)
const ERR_WIDTH := 2
const RADIUS := 6
const STATES: PackedStringArray = ["normal", "hover", "focus"]

var _orig: Dictionary = {}

# sauvegarde des styles initiaux résolus


func _ready() -> void:
	btn_suivant.pressed.connect(_on_suivant)
	btn_retour.pressed.connect(_on_retour)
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


func _restore_from_global() -> void:
	if pseudo:
		pseudo.text = Global.inscription_pseudo
		_set_red_border(pseudo, pseudo.text.strip_edges().is_empty())
		pseudo.caret_column = pseudo.text.length()


func _save_to_global() -> void:
	Global.inscription_pseudo = pseudo.text.strip_edges()


func _on_retour() -> void:
	_save_to_global()
	var err := get_tree().change_scene_to_file(SIGNUP_SCENE)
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
			lbl_err.text = (
				"Merci de remplir tous les champs."
				if empties.size() == _fields().size()
				else "Complétez les champs surlignés en rouge."
			)
			lbl_err.visible = true
		empties[0].grab_focus()
		return

	if lbl_err:
		lbl_err.visible = false

	_save_to_global()

	var err := get_tree().change_scene_to_file(INSCRIPTION_PAGE2_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)


func _fields() -> Array[LineEdit]:
	return [pseudo]


func _on_text_changed(_t: String, le: LineEdit) -> void:
	if le.text.strip_edges().is_empty():
		_set_red_border(le, true)
	else:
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
