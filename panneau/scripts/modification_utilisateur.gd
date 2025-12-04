extends Control

const BASE := "ScrollContainer/MarginContainer/VBoxContainer/Panel/"
const PROFIL_UTILISATEUR_SCENE := "res://scenes/ModificationUtilisateur.tscn"
const PARAMETRES := "res://scenes/parametres.tscn"
const HOME := "res://scenes/home.tscn"
const JEUX := "res://scenes/liste_jeux.tscn"
const BOUTIQUE = "res://scenes/boutique.tscn"
const AMIS = "res://scenes/amis.tscn"
const PANIER = "res://scenes/panier.tscn"
const ACTUALITE = "res://scenes/actualite.tscn"
const PROFIL_JOUEUR_SCENE := "res://scenes/ProfilJoueur.tscn"

@onready var button_sauvegarde: Button = get_node_or_null(BASE + "ButtonSauvegarderinfos") as Button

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
	"LineEditCodePostal": "Code postal",
	"LineEditVille": "Ville",
}
const HOME_SCENE := "res://scenes/home.tscn"  # adapte le chemin exact
var _orig_normal: Dictionary = {}
var _orig_focus: Dictionary = {}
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
	_charger_donnees_profil()
	ApiClient.afficher_mon_avatar(btn_profils)
	label_alerte.visible = false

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

	button_sauvegarde.pressed.connect(_on_save_pressed)
	for le in required_fields:
		var n := le.get_theme_stylebox("normal")
		var f := le.get_theme_stylebox("focus")
		_orig_normal[le] = n if n == null else n.duplicate()
		_orig_focus[le] = f if f == null else f.duplicate()
		le.text_changed.connect(_on_field_changed.bind(le))


func _on_save_pressed() -> void:
	var missing: Array[String] = []
	var all_ok := true

	for le in required_fields:
		var t := le.text.strip_edges()
		var ok := t != ""

		if le.name == "LineEditCodePostal":
			ok = ok and _is_valid_cp(t)
			if not ok and t != "":
				missing.append("Code postal (5 chiffres)")

		if not ok:
			missing.append(_field_labels.get(le.name, le.name))

		_mark_error(le, not ok)
		if not ok:
			all_ok = false

	if all_ok:
		label_alerte.visible = false
		label_alerte.text = ""
		print("Tous les champs requis sont remplis. → Procéder à la sauvegarde.")
	else:
		label_alerte.visible = true
		label_alerte.text = "Veuillez remplir: " + ", ".join(missing) + "."


func _charger_donnees_profil() -> void:
	var user = ApiClient.utilisateur_actuel
	var user_id = str(user.get("userId"))  # Assurez-vous que c'est une String

	print("Chargement du profil pour : ", user_id)

	if user.has("email"):
		get_node(BASE + "LineEditMail").text = user["email"]
	if user.has("firstName"):
		get_node(BASE + "LineEditPrénom").text = user["firstName"]
	if user.has("lastName"):
		get_node(BASE + "LineEditNom").text = user["lastName"]

	ApiClient.recuperer_utilisateur(
		user_id,
		func(succes, data):
			if succes and data:
				if data.get("phone"):
					get_node(BASE + "LineEditTelephone").text = data["phone"]
	)

	ApiClient.recuperer_joueur_par_userid(
		user_id,
		func(succes, data):
			if succes and data:
				if data.get("username"):
					get_node(BASE + "LineEditPseudo").text = data["username"]

				ApiClient.joueur_actuel = data
	)

	ApiClient.recuperer_adresse(
		user_id,
		func(succes, data):
			if succes and data:
				if data.get("path"):
					get_node(BASE + "LineEditAdresse").text = data["path"]

				if data.get("zipCode"):
					get_node(BASE + "LineCodePostal").text = data["zipCode"]

				if data.get("city"):
					get_node(BASE + "LineEditVille").text = data["city"]
	)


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


# Fonctions pour les effets visuels des boutons
func _on_any_button_pressed(button: Button) -> void:
	button.modulate = Color(0.8, 0.8, 0.8)
	print("Bouton pressé :", button.name)


func _on_any_button_up(button: Button) -> void:
	button.modulate = Color(1, 1, 1)


func _on_field_changed(_new_text: String, le: LineEdit) -> void:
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
		var f := _orig_focus.get(le) as StyleBox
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
	l.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))  # rouge


func _is_valid_cp(cp: String) -> bool:
	if cp.length() != 5:
		return false
	for ch in cp:
		if ch < "0" or ch > "9":
			return false
	return true
