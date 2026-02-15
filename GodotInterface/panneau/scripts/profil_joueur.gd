extends Control

# Constante pour le chemin de la scène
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

# Boutons normaux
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

# Label pour le pseudo du joueur
@onready
var label_pseudo: Label = $ScrollContainer/MarginContainer/VBoxContainer/Panel/LabelPseudoJoueur

@onready var photo_joueur: Sprite2D = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/PhotoJoueur") as Sprite2D

var _center_avatar_target: TextureRect = null


func _setup_center_avatar() -> void:
	# Le Sprite2D PhotoJoueur sert de repère (position/scale) dans la scène.
	var panel: Control = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel") as Control
	if panel == null or photo_joueur == null:
		return
	if photo_joueur.texture == null:
		return

	# Empêcher double création si _ready() est rappelé.
	var existing: Node = (panel as Node).get_node_or_null("AvatarFrame")
	if existing != null:
		_center_avatar_target = (existing as Node).get_node_or_null("AvatarImage") as TextureRect
		if _center_avatar_target:
			photo_joueur.visible = false
		return

	var tex_size: Vector2 = (photo_joueur.texture as Texture2D).get_size()
	var size: Vector2 = Vector2(tex_size.x * photo_joueur.scale.x, tex_size.y * photo_joueur.scale.y)
	# Assurer un carré (nécessaire pour un masque circulaire propre)
	var side: float = max(size.x, size.y)
	size = Vector2(side, side)

	# Le Sprite2D est centré; le Control utilise top-left
	var top_left: Vector2 = photo_joueur.position - (size * 0.5)

	# Cadre rond (bordure) via Panel + StyleBoxFlat
	var frame: Panel = Panel.new()
	frame.name = "AvatarFrame"
	frame.position = top_left
	frame.size = size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.border_color = Color(1, 1, 1, 0.25)
	sb.set_border_width_all(3)
	var r: int = int(side * 0.5)
	sb.corner_radius_top_left = r
	sb.corner_radius_top_right = r
	sb.corner_radius_bottom_left = r
	sb.corner_radius_bottom_right = r
	frame.add_theme_stylebox_override("panel", sb)
	panel.add_child(frame)

	# Image avatar (recadrée en cercle via shader)
	var avatar: TextureRect = TextureRect.new()
	avatar.name = "AvatarImage"
	avatar.position = Vector2.ZERO
	avatar.size = size
	avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var shader: Shader = Shader.new()
	shader.code = """
shader_type canvas_item;

uniform float radius = 0.5;
uniform float feather = 0.01;

void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p);
	float mask = 1.0 - smoothstep(radius - feather, radius, d);
	vec4 col = texture(TEXTURE, UV);
	COLOR = vec4(col.rgb, col.a * mask);
}
"""
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = shader
	avatar.material = mat
	frame.add_child(avatar)

	_center_avatar_target = avatar
	photo_joueur.visible = false

# Label pour le score total (optionnel - peut ne pas exister dans la scène)
var label_total_score: Label = null


func _hide_panier_actualite_search() -> void:
	var panel: Node = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel")
	if panel == null:
		return

	for node_name: String in ["ButtonPanier", "Shoppingcart", "ButtonActualites", "LogoActualités", "LineEditRechercher"]:
		var n: Node = (panel as Node).get_node_or_null(node_name)
		if n == null:
			continue
		if n is CanvasItem:
			(n as CanvasItem).visible = false
		if n is Control:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

# Liste de tous les boutons normaux


func _ready() -> void:
	# Connexion du bouton profil à sa fonction dédiée
	_hide_panier_actualite_search()
	_setup_center_avatar()
	ApiClient.afficher_mon_avatar(btn_profils)
	if _center_avatar_target:
		ApiClient.afficher_mon_avatar(_center_avatar_target)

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

	# Chercher le label de score (optionnel)
	label_total_score = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/LabelTotalScore")
	if not label_total_score:
		print("[ProfilJoueur] Label score total non trouvé - implémentation dans la scène requise")

	# Afficher le pseudo du joueur connecté
	_afficher_pseudo_joueur()
	
	# Afficher le score total
	_afficher_score_total()


func _afficher_pseudo_joueur() -> void:
	if label_pseudo:
		if Global.is_logged_in():
			# Afficher le username ou le prénom si disponible
			var pseudo = Global.username
			if pseudo == "":
				pseudo = Global.first_name
			if pseudo == "":
				pseudo = Global.user_email.split("@")[0] if Global.user_email != "" else "Joueur"
			label_pseudo.text = pseudo
		else:
			label_pseudo.text = "Non connecté"


func _afficher_score_total() -> void:
	"""Affiche le score total intégral du joueur (p_total_score)"""
	if not Global.is_logged_in():
		if label_total_score:
			label_total_score.text = "Score total: 0"
		return
	
	# Récupérer les données du joueur
	ApiClient.recuperer_joueur(Global.player_id, func(succes, data):
		if succes and data is Dictionary and data.has("data"):
			var player_data = (data as Dictionary)["data"]
			var total_score = player_data.get("pTotalScore", 0)
			
			if label_total_score:
				label_total_score.text = "Score total: " + str(total_score)
		else:
			if label_total_score:
				label_total_score.text = "Score total: Erreur"
	)


# Fonction appelée quand on clique sur le bouton profil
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


# Fonctions pour les effets visuels des boutons
func _on_any_button_pressed(button: Button) -> void:
	button.modulate = Color(0.8, 0.8, 0.8)
	print("Bouton pressé :", button.name)


func _on_any_button_up(button: Button) -> void:
	button.modulate = Color(1, 1, 1)
