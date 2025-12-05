extends Control

# Script du lobby avec menu principal
# Solo, Multijoueur, Paramètres

# Menus
@onready var main_menu: VBoxContainer = $MainMenu
@onready var multiplayer_menu: VBoxContainer = $MultiplayerMenu
@onready var settings_menu: VBoxContainer = $SettingsMenu

# Menu Multijoueur
@onready var room_id_input: LineEdit = $MultiplayerMenu/RoomIdInput
@onready var player_name_input: LineEdit = $MultiplayerMenu/PlayerNameInput
@onready var join_button: Button = $MultiplayerMenu/ButtonsContainer/JoinButton
@onready var create_button: Button = $MultiplayerMenu/ButtonsContainer/CreateButton
@onready var ready_button: Button = $MultiplayerMenu/ReadyButton
@onready var start_button: Button = $MultiplayerMenu/StartButton
@onready var status_label: Label = $MultiplayerMenu/StatusLabel
@onready var players_list: VBoxContainer = $MultiplayerMenu/PlayersList

# Menu Paramètres
@onready var music_slider: HSlider = $SettingsMenu/MusicContainer/MusicSlider
@onready var music_value: Label = $SettingsMenu/MusicContainer/MusicValue
@onready var sfx_slider: HSlider = $SettingsMenu/SFXContainer/SFXSlider
@onready var sfx_value: Label = $SettingsMenu/SFXContainer/SFXValue
@onready var master_slider: HSlider = $SettingsMenu/MasterContainer/MasterSlider
@onready var master_value: Label = $SettingsMenu/MasterContainer/MasterValue

var is_ready: bool = false
var is_host: bool = false
var ready_count: int = 0
var players_in_room: Array = []
var game_starting: bool = false

func _ready():
	# Connecter les signaux WebSocket
	WebSocketClientPlatform.ws_connected.connect(_on_ws_connected)
	WebSocketClientPlatform.ws_disconnected.connect(_on_ws_disconnected)
	WebSocketClientPlatform.ws_error.connect(_on_ws_error)
	WebSocketClientPlatform.player_joined.connect(_on_player_joined)
	WebSocketClientPlatform.player_left.connect(_on_player_left)
	WebSocketClientPlatform.player_ready.connect(_on_player_ready)
	WebSocketClientPlatform.players_list.connect(_on_players_list)
	
	# Afficher le menu principal
	_show_main_menu()
	
	# Initialiser les sliders avec les valeurs actuelles
	_init_audio_settings()

func _init_audio_settings():
	# Récupérer les index des bus audio
	var master_idx = AudioServer.get_bus_index("Master")
	var music_idx = AudioServer.get_bus_index("Music")
	var sfx_idx = AudioServer.get_bus_index("SFX")
	
	# Initialiser avec les valeurs actuelles ou 100%
	if master_idx >= 0:
		master_slider.value = db_to_linear(AudioServer.get_bus_volume_db(master_idx)) * 100
	else:
		master_slider.value = 100
	
	if music_idx >= 0:
		music_slider.value = db_to_linear(AudioServer.get_bus_volume_db(music_idx)) * 100
	else:
		music_slider.value = 100
	
	if sfx_idx >= 0:
		sfx_slider.value = db_to_linear(AudioServer.get_bus_volume_db(sfx_idx)) * 100
	else:
		sfx_slider.value = 100
	
	_update_volume_labels()

func _update_volume_labels():
	master_value.text = str(int(master_slider.value)) + "%"
	music_value.text = str(int(music_slider.value)) + "%"
	sfx_value.text = str(int(sfx_slider.value)) + "%"

# ==================== NAVIGATION MENUS ====================

func _show_main_menu():
	main_menu.visible = true
	multiplayer_menu.visible = false
	settings_menu.visible = false

func _show_multiplayer_menu():
	main_menu.visible = false
	multiplayer_menu.visible = true
	settings_menu.visible = false
	
	# Réinitialiser l'état du menu multijoueur
	ready_button.visible = false
	start_button.visible = false
	join_button.disabled = false
	create_button.disabled = false
	status_label.text = "Entrez un nom et un ID de room"
	is_ready = false
	game_starting = false
	players_in_room.clear()
	_update_players_display()

func _show_settings_menu():
	main_menu.visible = false
	multiplayer_menu.visible = false
	settings_menu.visible = true

# ==================== BOUTONS MENU PRINCIPAL ====================

func _on_solo_button_pressed():
	# Lancer le jeu en solo
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_multiplayer_button_pressed():
	_show_multiplayer_menu()

func _on_settings_button_pressed():
	_show_settings_menu()

func _on_quit_button_pressed():
	get_tree().quit()

func _on_back_to_main_pressed():
	# Si on était connecté, se déconnecter
	if WebSocketClientPlatform.is_ws_connected():
		WebSocketClientPlatform.leave_room()
		WebSocketClientPlatform.disconnect_from_server()
	_show_main_menu()

# ==================== PARAMÈTRES AUDIO ====================

func _on_master_slider_changed(value: float):
	var master_idx = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(value / 100.0))
	master_value.text = str(int(value)) + "%"

func _on_music_slider_changed(value: float):
	var music_idx = AudioServer.get_bus_index("Music")
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, linear_to_db(value / 100.0))
	music_value.text = str(int(value)) + "%"

func _on_sfx_slider_changed(value: float):
	var sfx_idx = AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(value / 100.0))
	sfx_value.text = str(int(value)) + "%"

# ==================== MULTIJOUEUR ====================

func _on_create_button_pressed():
	var room_id = room_id_input.text.strip_edges()
	var player_name = player_name_input.text.strip_edges()
	
	if room_id.is_empty() or player_name.is_empty():
		status_label.text = "Veuillez remplir tous les champs"
		return
	
	status_label.text = "Création de la room..."
	join_button.disabled = true
	create_button.disabled = true
	
	var connected = await WebSocketClientPlatform.connect_to_server()
	
	if connected:
		is_host = true
		WebSocketClientPlatform.is_host = true
		
		var session_id = str(randi())
		var player_id = str(randi())
		
		WebSocketClientPlatform.join_room(room_id, session_id, player_id, player_name)
		status_label.text = "Room créée! Vous êtes l'hôte. En attente des joueurs..."
		ready_button.visible = true
	else:
		status_label.text = "Échec de la connexion"
		join_button.disabled = false
		create_button.disabled = false

func _on_join_button_pressed():
	var room_id = room_id_input.text.strip_edges()
	var player_name = player_name_input.text.strip_edges()
	
	if room_id.is_empty() or player_name.is_empty():
		status_label.text = "Veuillez remplir tous les champs"
		return
	
	status_label.text = "Connexion en cours..."
	join_button.disabled = true
	create_button.disabled = true
	
	var connected = await WebSocketClientPlatform.connect_to_server()
	
	if connected:
		is_host = false
		WebSocketClientPlatform.is_host = false
		
		var session_id = str(randi())
		var player_id = str(randi())
		
		WebSocketClientPlatform.join_room(room_id, session_id, player_id, player_name)
		status_label.text = "Connecté! En attente que l'hôte lance la partie..."
		ready_button.visible = true
	else:
		status_label.text = "Échec de la connexion"
		join_button.disabled = false
		create_button.disabled = false

func _on_ready_button_pressed():
	is_ready = !is_ready
	WebSocketClientPlatform.set_ready(is_ready)
	
	if is_ready:
		ready_button.text = "Annuler"
		status_label.text = "Vous êtes prêt! En attente des autres..."
	else:
		ready_button.text = "Prêt"
		status_label.text = "Cliquez sur Prêt quand vous êtes prêt"
	
	_verifier_tous_prets()

func _on_start_button_pressed():
	if is_host and not game_starting:
		print("[Lobby] L'hôte force le lancement avec ", ready_count, " joueur(s) prêt(s)")
		game_starting = true
		status_label.text = "Lancement forcé par l'hôte..."
		_lancer_partie()

# ==================== WEBSOCKET CALLBACKS ====================

func _on_ws_connected():
	print("[Lobby] WebSocket connecté")

func _on_ws_disconnected():
	status_label.text = "Déconnecté du serveur"
	join_button.disabled = false
	create_button.disabled = false
	ready_button.visible = false

func _on_ws_error(message: String):
	status_label.text = "Erreur: " + message
	join_button.disabled = false
	create_button.disabled = false

func _on_player_joined(data: Dictionary):
	var player_name = data.get("playerName", "Inconnu")
	status_label.text = player_name + " a rejoint la room"
	
	if data.has("players"):
		players_in_room = data.get("players", [])
	
	_update_players_list(data)
	_verifier_tous_prets()

func _on_player_left(data: Dictionary):
	var player_name = data.get("playerName", "Inconnu")
	status_label.text = player_name + " a quitté la room"
	
	if data.has("players"):
		players_in_room = data.get("players", [])
	
	_update_players_list(data)

func _on_player_ready(data: Dictionary):
	var player_name = data.get("playerName", "Inconnu")
	var ready = data.get("isReady", false)
	
	if ready:
		status_label.text = player_name + " est prêt!"
	else:
		status_label.text = player_name + " n'est plus prêt"
	
	if data.has("players"):
		players_in_room = data.get("players", [])
	else:
		for i in range(players_in_room.size()):
			if players_in_room[i].get("playerName", "") == player_name:
				players_in_room[i]["isReady"] = ready
				break
	
	_update_players_display()
	_verifier_tous_prets()

func _on_players_list(data: Dictionary):
	if data.has("players"):
		players_in_room = data.get("players", [])
	_update_players_list(data)
	_verifier_tous_prets()

# ==================== LOGIQUE MULTIJOUEUR ====================

func _verifier_tous_prets():
	if not is_ready or game_starting:
		return
	
	var nb_joueurs = players_in_room.size()
	var tous_prets = true
	ready_count = 0
	
	for joueur in players_in_room:
		if joueur.get("isReady", false):
			ready_count += 1
		else:
			tous_prets = false
	
	if is_host and ready_count >= 2:
		start_button.visible = true
	
	if tous_prets and nb_joueurs >= 2:
		game_starting = true
		status_label.text = "Tous les joueurs sont prêts! Lancement dans 1.5s..."
		MultiplayerManager.game_start_time = Time.get_unix_time_from_system() + 1.5
		_lancer_partie()
	else:
		status_label.text = str(ready_count) + "/" + str(nb_joueurs) + " joueur(s) prêt(s). En attente..."

func _lancer_partie():
	print("[Lobby] Lancement de la partie!")
	await get_tree().create_timer(1.5).timeout
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _update_players_display():
	for child in players_list.get_children():
		child.queue_free()
	
	for player in players_in_room:
		var label = Label.new()
		var ready_status = " ✓" if player.get("isReady", false) else ""
		label.text = "• " + player.get("playerName", "Inconnu") + ready_status
		players_list.add_child(label)

func _update_players_list(data: Dictionary):
	if data.has("players"):
		players_in_room = data.get("players", [])
	_update_players_display()
