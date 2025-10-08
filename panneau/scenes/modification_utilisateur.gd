extends Control

const BASE := "ScrollContainer/MarginContainer/VBoxContainer/Panel/"

@onready var button_sauvegarde: Button = \
	get_node_or_null(BASE + "ButtonSauvegarderinfos") as Button

@onready var required_fields: Array[LineEdit] = [
	get_node_or_null(BASE + "LineEditMail") as LineEdit,
	get_node_or_null(BASE + "LineEditPseudo") as LineEdit,
	get_node_or_null(BASE + "LineEditTelephone") as LineEdit,
	get_node_or_null(BASE + "LineEditPrénom") as LineEdit,
	get_node_or_null(BASE + "LineEditNom") as LineEdit,
	get_node_or_null(BASE + "LineEditAdresse") as LineEdit,
	get_node_or_null(BASE + "LineCodePostal") as LineEdit,
	get_node_or_null(BASE + "LineEditVille") as LineEdit,
]

var _field_labels := {
	"LineEditMail": "E-mail",
	"LineEditPseudo": "Pseudo",
	"LineEditTelephone": "Téléphone",
	"LineEditPrénom": "Prénom",
	"LineEditNom": "Nom",
	"LineEditAdresse": "Adresse",
	"LineCodePostal": "Code postal",
	"LineEditVille": "Ville",
}

var _orig_normal: Dictionary = {}
var _orig_focus:  Dictionary = {}

@onready var label_alerte: Label = get_node_or_null(BASE + "LabelAlerte") as Label

func _ready() -> void:
	if button_sauvegarde == null:
		push_error("Introuvable: " + BASE + "ButtonSauvegarderinfos")
		return

	for le in required_fields:
		if le == null:
			push_error("Un LineEdit requis est introuvable sous " + BASE + " (vérifie les noms).")
			return

	_ensure_warning_label()
	label_alerte.visible = false  # ← masqué au démarrage

	# Connexions + sauvegarde des styles
	button_sauvegarde.pressed.connect(_on_save_pressed)
	for le in required_fields:
		var n := le.get_theme_stylebox("normal")
		var f := le.get_theme_stylebox("focus")
		# stocke les styles d'origine s'ils existent
		_orig_normal[le] = n if n == null else n.duplicate()
		_orig_focus[le]  = f if f == null else f.duplicate()
		# On ne met à jour QUE la bordure en saisie (pas le label)
		le.text_changed.connect(_on_field_changed.bind(le))

func _on_save_pressed() -> void:
	var missing: Array[String] = []
	var all_ok := true

	for le in required_fields:
		var t := le.text.strip_edges()
		var ok := t != ""

		# Exemple: validation Code Postal (si présent)
		if le.name == "LineEditCodePostal":
			ok = ok and _is_valid_cp(t)
			if not ok and t != "":
				missing.append("Code postal (5 chiffres)")

		if not ok:
			missing.append(_field_labels.get(le.name, le.name))

		_mark_error(le, not ok)
		if not ok:
			all_ok = false

	# Affiche le label UNIQUEMENT maintenant (au clic sur Sauvegarder)
	if all_ok:
		label_alerte.visible = false
		label_alerte.text = ""
		print("Tous les champs requis sont remplis. → Procéder à la sauvegarde.")
	else:
		label_alerte.visible = true
		label_alerte.text = "Veuillez remplir: " + ", ".join(missing) + "."

func _on_field_changed(_new_text: String, le: LineEdit) -> void:
	# Pas d'affichage de label ici, seulement l'aspect visuel du champ
	var t := le.text.strip_edges()
	var ok := t != ""
	if le.name == "LineEditCodePostal":
		ok = ok and _is_valid_cp(t)
	_mark_error(le, not ok)

func _mark_error(le: LineEdit, is_error: bool) -> void:
	if is_error:
		var sb := StyleBoxFlat.new()
		sb.bg_color = le.get_theme_color("background_color")
		sb.border_color = Color(1.0, 0.2, 0.2)  # rouge
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		le.add_theme_stylebox_override("normal", sb)
		le.add_theme_stylebox_override("focus", sb)
	else:
		var n := _orig_normal.get(le) as StyleBox
		var f := _orig_focus.get(le)  as StyleBox
		if n != null:
			le.add_theme_stylebox_override("normal", n)
		else:
			le.remove_theme_stylebox_override("normal")
		if f != null:
			le.add_theme_stylebox_override("focus", f)
		else:
			le.remove_theme_stylebox_override("focus")

# ——— Helpers ———

func _ensure_warning_label() -> void:
	if label_alerte != null:
		_configure_label_style(label_alerte)
		label_alerte.visible = false
		return

	var parent := button_sauvegarde.get_parent()
	if parent == null:
		return
	label_alerte = Label.new()
	label_alerte.name = "LabelAlerte"
	_configure_label_style(label_alerte)
	label_alerte.visible = false
	parent.add_child(label_alerte)

	if parent is Container:
		var idx := (parent as Node).get_children().find(button_sauvegarde)
		if idx >= 0:
			(parent as Container).move_child(label_alerte, idx)

func _configure_label_style(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2)) # rouge

# Validation basique Code Postal (5 chiffres). Appelée uniquement si le champ existe.
func _is_valid_cp(cp: String) -> bool:
	if cp.length() != 5:
		return false
	for ch in cp:
		if ch < "0" or ch > "9":
			return false
	return true
