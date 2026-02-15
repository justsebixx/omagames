extends Control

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

@onready
var slider_music = $ScrollContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/HSlider
@onready var slider_sfx = $ScrollContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer2/HSlider
@onready
var slider_collect = $ScrollContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer3/HSlider


func _hide_panier_actualite_search() -> void:
	var panel := get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel")
	if panel == null:
		return

	for node_name in ["ButtonPanier", "Shoppingcart", "ButtonActualites", "LogoActualités", "LineEditRechercher"]:
		var n := (panel as Node).get_node_or_null(node_name)
		if n == null:
			continue
		if n is CanvasItem:
			(n as CanvasItem).visible = false
		if n is Control:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready():
	_hide_panier_actualite_search()
	ApiClient.afficher_mon_avatar(btn_profils)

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
	_load_audio_settings()

	# Valeurs initiales
	slider_music.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	slider_sfx.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	slider_collect.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Collectibles"))

	slider_music.connect("value_changed", _on_music_changed)
	slider_sfx.connect("value_changed", _on_sfx_changed)
	slider_collect.connect("value_changed", _on_collect_changed)


func _on_music_changed(value):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), value)
	_save_audio_settings()


func _on_sfx_changed(value):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), value)
	_save_audio_settings()


func _on_collect_changed(value):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Collectibles"), value)
	_save_audio_settings()


func _save_audio_settings():
	var cfg = ConfigFile.new()

	cfg.set_value("audio", "Music", slider_music.value)
	cfg.set_value("audio", "SFX", slider_sfx.value)
	cfg.set_value("audio", "Collectibles", slider_collect.value)

	cfg.save("user://settings.cfg")


func _load_audio_settings():
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		return

	if cfg.has_section_key("audio", "Music"):
		slider_music.value = cfg.get_value("audio", "Music")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), slider_music.value)

	if cfg.has_section_key("audio", "SFX"):
		slider_sfx.value = cfg.get_value("audio", "SFX")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), slider_sfx.value)

	if cfg.has_section_key("audio", "Collectibles"):
		slider_collect.value = cfg.get_value("audio", "Collectibles")
		AudioServer.set_bus_volume_db(
			AudioServer.get_bus_index("Collectibles"), slider_collect.value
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
