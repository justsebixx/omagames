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

# Boutons normaux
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

# Label pour le pseudo du joueur
@onready
var label_pseudo: Label = $ScrollContainer/MarginContainer/VBoxContainer/Panel/LabelPseudoJoueur

# Label pour le score total (optionnel - peut ne pas exister dans la scène)
var label_total_score: Label = null

# Liste de tous les boutons normaux


func _ready() -> void:
	# Connexion du bouton profil à sa fonction dédiée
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
