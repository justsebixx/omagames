extends Control

# Script UI pour la scène Lobby du jeu de plateforme
# Gère les boutons et menus. Utilise l'autoload Lobby pour le réseau.

@onready var main_menu = $MainMenu
@onready var multiplayer_menu = $MultiplayerMenu
@onready var settings_menu = $SettingsMenu
@onready var player_name_input = $MultiplayerMenu/PlayerNameInput
@onready var room_id_input = $MultiplayerMenu/RoomIdInput
@onready var status_label = $MultiplayerMenu/StatusLabel
@onready var players_label = $MultiplayerMenu/PlayersLabel
@onready var players_list = $MultiplayerMenu/PlayersList
@onready var ready_button = $MultiplayerMenu/ReadyButton
@onready var start_button = $MultiplayerMenu/StartButton

var is_connected: bool = false
var is_ready: bool = false

func _ready():
	_show_main_menu()
	
	# Connecter les signaux du Lobby autoload
	Lobby.connection_succeeded.connect(_on_connection_succeeded)
	Lobby.connection_failed.connect(_on_connection_failed)
	Lobby.player_connected.connect(_on_player_connected)
	Lobby.player_disconnected.connect(_on_player_disconnected)
	Lobby.server_disconnected.connect(_on_server_disconnected)

# ==================== NAVIGATION MENUS ====================

func _show_main_menu():
	main_menu.visible = true
	multiplayer_menu.visible = false
	settings_menu.visible = false

func _show_multiplayer_menu():
	main_menu.visible = false
	multiplayer_menu.visible = true
	settings_menu.visible = false

func _show_settings_menu():
	main_menu.visible = false
	multiplayer_menu.visible = false
	settings_menu.visible = true

# ==================== BOUTONS MENU PRINCIPAL ====================

func _on_solo_button_pressed():
	print("[Lobby UI] Lancement solo")
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_multiplayer_button_pressed():
	_show_multiplayer_menu()

func _on_settings_button_pressed():
	_show_settings_menu()

func _on_quit_button_pressed():
	get_tree().quit()

# ==================== BOUTONS MULTIPLAYER ====================

func _on_create_button_pressed():
	"""Crée une partie (premier joueur = hôte logique)"""
	var p_name = player_name_input.text.strip_edges()
	if p_name.is_empty():
		status_label.text = "Entrez un pseudo!"
		return

	Lobby.set_player_name(p_name)
	status_label.text = "Connexion au serveur..."

	var error = Lobby.join_game()  # Se connecte au serveur dédié
	if error != OK:
		status_label.text = "Erreur de connexion: " + str(error)

func _on_join_button_pressed():
	"""Rejoint une partie existante"""
	var p_name = player_name_input.text.strip_edges()
	if p_name.is_empty():
		status_label.text = "Entrez un pseudo!"
		return

	Lobby.set_player_name(p_name)
	status_label.text = "Connexion au serveur..."

	var error = Lobby.join_game()  # Se connecte au serveur dédié
	if error != OK:
		status_label.text = "Erreur de connexion: " + str(error)

func _on_ready_button_pressed():
	is_ready = !is_ready
	ready_button.text = "Annuler" if is_ready else "Prêt"
	status_label.text = "Prêt!" if is_ready else "En attente..."

func _on_start_button_pressed():
	"""L'hôte démarre la partie pour tout le monde"""
	if Lobby.get_player_count() < 2:
		status_label.text = "Il faut au moins 2 joueurs!"
		return

	# Charger la scène de jeu sur tous les clients
	Lobby.load_game.rpc("res://scenes/game.tscn")

func _on_back_to_main_pressed():
	if is_connected:
		Lobby.disconnect_from_game()
		is_connected = false
	_show_main_menu()

# ==================== CALLBACKS RÉSEAU ====================

func _on_connection_succeeded():
	is_connected = true
	status_label.text = "Connecté! En attente de joueurs..."
	ready_button.visible = true
	start_button.visible = true
	_update_players_list()

func _on_connection_failed():
	is_connected = false
	status_label.text = "Échec de connexion au serveur"

func _on_player_connected(peer_id: int, info: Dictionary):
	print("[Lobby UI] Joueur connecté: ", info.get("name", "?"), " (", peer_id, ")")
	_update_players_list()

func _on_player_disconnected(peer_id: int):
	print("[Lobby UI] Joueur déconnecté: ", peer_id)
	_update_players_list()

func _on_server_disconnected():
	is_connected = false
	status_label.text = "Déconnecté du serveur"
	ready_button.visible = false
	start_button.visible = false
	_clear_players_list()

# ==================== AFFICHAGE JOUEURS ====================

func _update_players_list():
	_clear_players_list()
	for peer_id in Lobby.players.keys():
		var info = Lobby.players[peer_id]
		var label = Label.new()
		label.text = "• " + info.get("name", "Joueur") + " (ID: " + str(peer_id) + ")"
		label.add_theme_font_size_override("font_size", 16)
		players_list.add_child(label)
	
	players_label.text = "Joueurs (" + str(Lobby.get_player_count()) + "):"

func _clear_players_list():
	for child in players_list.get_children():
		child.queue_free()

# ==================== PARAMÈTRES AUDIO ====================

func _on_master_slider_changed(value: float):
	var idx = AudioServer.get_bus_index("Master")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(value / 100.0))

func _on_music_slider_changed(value: float):
	var idx = AudioServer.get_bus_index("Music")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(value / 100.0))

func _on_sfx_slider_changed(value: float):
	var idx = AudioServer.get_bus_index("SFX")
	if idx >= 0:
		AudioServer.set_bus_volume_db(idx, linear_to_db(value / 100.0))
