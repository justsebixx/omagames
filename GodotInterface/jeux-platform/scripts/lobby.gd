extends Control

# Script du lobby multijoueur
# Approche décentralisée : chaque client vérifie si tous sont prêts et lance localement

# Menus
@onready var main_menu: VBoxContainer = $MainMenu
@onready var multiplayer_menu: VBoxContainer = $MultiplayerMenu
@onready var settings_menu: VBoxContainer = $SettingsMenu

# Éléments de sélection de skin
@onready var skin_preview: TextureRect = $MainMenu/SkinSelection/SkinPreview
@onready var skin_buttons_container: HBoxContainer = $MainMenu/SkinSelection/SkinButtons

# Éléments du menu multijoueur
@onready var room_id_input: LineEdit = $MultiplayerMenu/RoomIdInput
@onready var player_name_input: LineEdit = $MultiplayerMenu/PlayerNameInput
@onready var join_button: Button = $MultiplayerMenu/ButtonsContainer/JoinButton
@onready var create_button: Button = $MultiplayerMenu/ButtonsContainer/CreateButton
@onready var ready_button: Button = $MultiplayerMenu/ReadyButton
@onready var leave_room_button: Button = $MultiplayerMenu/LeaveRoomButton
@onready var start_button: Button = $MultiplayerMenu/StartButton
@onready var status_label: Label = $MultiplayerMenu/StatusLabel
@onready var players_list: VBoxContainer = $MultiplayerMenu/PlayersList
@onready var chat_overlay = $ChatOverlay


# Sliders paramètres
@onready var master_slider: HSlider = $SettingsMenu/MasterContainer/MasterSlider
@onready var master_value: Label = $SettingsMenu/MasterContainer/MasterValue
@onready var music_slider: HSlider = $SettingsMenu/MusicContainer/MusicSlider
@onready var music_value: Label = $SettingsMenu/MusicContainer/MusicValue
@onready var sfx_slider: HSlider = $SettingsMenu/SFXContainer/SFXSlider
@onready var sfx_value: Label = $SettingsMenu/SFXContainer/SFXValue

var is_ready: bool = false
var is_host: bool = false # True si c'est le créateur de la room
var ready_count: int = 0
var players_in_room: Array = [] # Stocker les joueurs localement
var game_starting: bool = false # Empêche le lancement multiple

func _ready():
	# Sécurité : si on revient d'une fin de niveau, le jeu peut être resté en pause/ralenti.
	get_tree().paused = false
	Engine.time_scale = 1.0

	# Connecter les signaux Lobby ENet
	Lobby.ws_connected.connect(_on_ws_connected)
	Lobby.ws_disconnected.connect(_on_ws_disconnected)
	Lobby.ws_error.connect(_on_ws_error)
	Lobby.player_joined.connect(_on_player_joined)
	Lobby.player_left.connect(_on_player_left)
	Lobby.player_ready.connect(_on_player_ready)
	Lobby.players_list.connect(_on_players_list)
	Lobby.game_starting.connect(_on_game_starting)

	
	# Connecter le signal de chargement des skins
	SkinManager.skins_loaded.connect(_on_skins_loaded)
	
	# Afficher le menu principal au démarrage
	_show_main_menu()
	
	# Initialiser les paramètres audio
	_init_audio_settings()
	
	# Initialiser la sélection de skin
	_init_skin_selection()
	
	# Synchroniser le skin dans le Lobby avec celui de SkinManager
	Lobby.set_player_skin(SkinManager.selected_skin_id)

# ==================== NAVIGATION ENTRE LES MENUS ====================

func _show_main_menu():
	main_menu.visible = true
	multiplayer_menu.visible = false
	settings_menu.visible = false
	chat_overlay.visible = false


func _show_multiplayer_menu():
	main_menu.visible = false
	multiplayer_menu.visible = true
	settings_menu.visible = false
	chat_overlay.visible = true

	ready_button.visible = false
	leave_room_button.visible = false
	start_button.visible = false
	status_label.text = "Entrez un nom et un ID de room"

func _show_settings_menu():
	main_menu.visible = false
	multiplayer_menu.visible = false
	settings_menu.visible = true
	chat_overlay.visible = false
	_init_audio_settings()

# ==================== BOUTONS MENU PRINCIPAL ====================

func _on_solo_button_pressed():
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_tutorial_button_pressed():
	get_tree().change_scene_to_file("res://scenes/didacticiel.tscn")

func _on_multiplayer_button_pressed():
	_show_multiplayer_menu()

func _on_settings_button_pressed():
	_show_settings_menu()

func _on_quit_button_pressed():
	get_tree().quit()

func _on_back_to_main_pressed():
	# Nettoyer le multijoueur si actif
	if MultiplayerManager.is_multiplayer_active:
		MultiplayerManager.stop_multiplayer()
	
	if Lobby.is_ws_connected():
		Lobby.leave_room()
		Lobby.disconnect_from_server()
	_show_main_menu()

func _on_leave_room_button_pressed():
	"""Quitte la room actuelle et reset l'interface pour en rejoindre une autre"""
	print("[Lobby] Quitter la room...")
	
	# Nettoyer le multijoueur si actif
	if MultiplayerManager.is_multiplayer_active:
		MultiplayerManager.stop_multiplayer()
	
	# Déconnecter du serveur complètement
	if Lobby.is_ws_connected():
		Lobby.leave_room()
		Lobby.disconnect_from_server()
	
	# Reset les variables d'état
	is_ready = false
	is_host = false
	ready_count = 0
	players_in_room.clear()
	game_starting = false
	
	# Réinitialiser l'interface multijoueur
	ready_button.visible = false
	leave_room_button.visible = false
	start_button.visible = false
	join_button.disabled = false
	create_button.disabled = false
	
	# Vider la liste des joueurs
	for child in players_list.get_children():
		child.queue_free()
	
	# Reset le message de statut
	status_label.text = "Entrez un nom et un ID de room"
	
	print("[Lobby] Interface réinitialisée, prêt à rejoindre/créer une room")


# ==================== PARAMÈTRES AUDIO ====================

func _init_audio_settings():
	var master_idx = AudioServer.get_bus_index("Master")
	var music_idx = AudioServer.get_bus_index("Music")
	var sfx_idx = AudioServer.get_bus_index("SFX")
	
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

# ==================== SÉLECTION DE SKIN ====================

func _on_skins_loaded():
	"""Appelé quand les skins sont chargés depuis la BD"""
	print("[Lobby] Skins chargés depuis la BD, rafraîchissement de la sélection")
	_refresh_skin_selection()
	# Synchroniser le skin avec le Lobby
	Lobby.set_player_skin(SkinManager.selected_skin_id)


func _init_skin_selection():
	"""Initialise les boutons de sélection de skin"""
	if not skin_buttons_container:
		return
	
	# Obtenir seulement les skins que le joueur possède
	var accessible_skins = SkinManager.get_available_skins_for_player()
	
	# Créer un bouton pour chaque skin possédé
	for skin in accessible_skins:
		var button = Button.new()
		button.text = skin["name"]
		button.custom_minimum_size = Vector2(120, 40)
		
		# Colorer le bouton actuellement sélectionné
		if skin["id"] == SkinManager.selected_skin_id:
			button.modulate = Color(1.0, 1.0, 0.7)
		
		button.pressed.connect(_on_skin_button_pressed.bind(skin["id"]))
		skin_buttons_container.add_child(button)
	
	# Message si pas de skins disponibles
	if accessible_skins.size() == 0:
		var label = Label.new()
		label.text = "Achetez des skins dans la boutique!"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		skin_buttons_container.add_child(label)
	
	# Mettre à jour l'aperçu
	_update_skin_preview()


func _refresh_skin_selection():
	"""Rafraîchit la sélection de skin (nettoie et recrée)"""
	if not skin_buttons_container:
		return
	
	# Nettoyer les boutons existants
	for child in skin_buttons_container.get_children():
		child.queue_free()
	
	# Réinitialiser
	_init_skin_selection()


func _on_skin_button_pressed(skin_id: String):
	"""Appelé quand on clique sur un bouton de skin"""
	SkinManager.set_selected_skin(skin_id)
	
	# Mettre à jour le skin dans le lobby (pour le multijoueur)
	Lobby.set_player_skin(skin_id)
	
	# Mettre à jour les couleurs des boutons
	_update_skin_buttons()
	
	# Mettre à jour l'aperçu
	_update_skin_preview()


func _update_skin_buttons():
	"""Met à jour la couleur des boutons de skin"""
	if not skin_buttons_container:
		return
	
	var buttons = skin_buttons_container.get_children()
	var accessible_skins = SkinManager.get_available_skins_for_player()
	
	for i in range(min(buttons.size(), accessible_skins.size())):
		var button = buttons[i]
		if accessible_skins[i]["id"] == SkinManager.selected_skin_id:
			button.modulate = Color(1.0, 1.0, 0.7) # Jaune pâle pour le sélectionné
		else:
			button.modulate = Color(1.0, 1.0, 1.0) # Blanc pour les autres


func _update_skin_preview():
	"""Met à jour l'aperçu du skin sélectionné"""
	if not skin_preview:
		return
	
	var selected_skin = SkinManager.get_selected_skin()
	var sprite_path = selected_skin["sprite_path"]
	
	# Charger le sprite complet
	var full_texture = load(sprite_path)
	if full_texture:
		# Créer une AtlasTexture pour n'afficher qu'une seule frame (idle, première frame)
		var atlas = AtlasTexture.new()
		atlas.atlas = full_texture
		atlas.region = Rect2(0, 0, 32, 32) # Première frame du knight (32x32 pixels)
		skin_preview.texture = atlas

# ==================== MULTIJOUEUR ====================

func _on_create_button_pressed():
	var room_id = room_id_input.text.strip_edges()
	var player_name = player_name_input.text.strip_edges()
	
	if room_id.is_empty() or player_name.is_empty():
		status_label.text = "Veuillez remplir tous les champs"
		return
	
	status_label.text = "Connexion au serveur..."
	join_button.disabled = true
	create_button.disabled = true
	
	# Définir le nom et skin
	Lobby.set_player_name(player_name)
	Lobby.set_player_skin(SkinManager.selected_skin_id)
	
	# Connexion au serveur ENet
	var err = Lobby.connect_to_server()
	if err != OK:
		status_label.text = "Échec de la connexion"
		join_button.disabled = false
		create_button.disabled = false
		return
	
	# Attendre connexion
	await Lobby.ws_connected
	
	# Enregistrer le joueur puis créer la room
	Lobby.register_player(player_name)
	Lobby.create_room(room_id)
	
	# Ajouter le joueur local à la liste
	players_in_room.append({
		"name": player_name,
		"skin_id": SkinManager.selected_skin_id,
		"ready": false
	})
	
	is_host = true
	status_label.text = "Room créée! Vous êtes l'hôte. En attente des joueurs..."
	ready_button.visible = true
	leave_room_button.visible = true
	_update_players_display()

func _on_join_button_pressed():
	var room_id = room_id_input.text.strip_edges()
	var player_name = player_name_input.text.strip_edges()
	
	if room_id.is_empty() or player_name.is_empty():
		status_label.text = "Veuillez remplir tous les champs"
		return
	
	status_label.text = "Connexion au serveur..."
	join_button.disabled = true
	create_button.disabled = true
	
	# Définir le nom et skin
	Lobby.set_player_name(player_name)
	Lobby.set_player_skin(SkinManager.selected_skin_id)
	
	# Connexion au serveur ENet
	var err = Lobby.connect_to_server()
	if err != OK:
		status_label.text = "Échec de la connexion"
		join_button.disabled = false
		create_button.disabled = false
		return
	
	# Attendre connexion
	await Lobby.ws_connected
	
	# Enregistrer le joueur puis rejoindre la room
	Lobby.register_player(player_name)
	Lobby.join_room(room_id)
	
	# Ajouter le joueur local à la liste
	players_in_room.append({
		"name": player_name,
		"skin_id": SkinManager.selected_skin_id,
		"ready": false
	})
	
	is_host = false
	status_label.text = "Connecté! En attente que l'hôte lance la partie..."
	ready_button.visible = true
	leave_room_button.visible = true
	_update_players_display()

func _on_ready_button_pressed():
	is_ready = !is_ready
	Lobby.set_ready(is_ready)
	
	# Mettre à jour le statut local dans players_in_room
	for player in players_in_room:
		if player["name"] == Lobby.player_info.get("name", ""):
			player["ready"] = is_ready
			break
	
	if is_ready:
		ready_button.text = "Annuler"
		status_label.text = "Vous êtes prêt! En attente des autres..."
	else:
		ready_button.text = "Prêt"
		status_label.text = "Cliquez sur Prêt quand vous êtes prêt"
	
	# Mettre à jour l'affichage
	_update_players_display()
	
	# Vérifier si tout le monde est prêt après avoir changé notre statut
	_verifier_tous_prets()

func _on_ws_connected():
	print("[Lobby] WebSocket connecté")

func _on_ws_disconnected():
	status_label.text = "Déconnecté du serveur"
	join_button.disabled = false
	ready_button.visible = false

func _on_ws_error(message: String):
	status_label.text = "Erreur: " + message
	join_button.disabled = false

func _on_player_joined(data: Dictionary):
	var player_name = data.get("name", "Inconnu")
	status_label.text = player_name + " a rejoint la room"
	
	# Ajouter le joueur à notre liste locale
	players_in_room.append(data)
	
	_update_players_display()
	_verifier_tous_prets()

func _on_player_left(player_name: String):
	status_label.text = player_name + " a quitté la room"
	
	# Retirer le joueur de la liste locale
	for i in range(players_in_room.size()):
		if players_in_room[i].get("name", "") == player_name:
			players_in_room.remove_at(i)
			break
	
	_update_players_display()
	_verifier_tous_prets()

func _on_player_ready(player_name: String, ready: bool):
	print("[Lobby] Player ready: ", player_name, " -> ", ready)
	if ready:
		status_label.text = player_name + " est prêt!"
	else:
		status_label.text = player_name + " n'est plus prêt"
	
	# Mettre à jour le statut dans la liste locale
	for i in range(players_in_room.size()):
		if players_in_room[i].get("name", "") == player_name:
			players_in_room[i]["ready"] = ready
			break
	
	_update_players_display()
	_verifier_tous_prets()

func _on_players_list(players_array: Array):
	players_in_room = players_array
	_update_players_display()
	_verifier_tous_prets()

func _on_game_starting(game_data: Dictionary):
	if not game_starting:
		game_starting = true
		status_label.text = "Démarrage de la partie..."
		_lancer_partie()

# Vérifier si tous les joueurs sont prêts (approche décentralisée comme Snake)
func _verifier_tous_prets():
	# Ne pas vérifier si on n'est pas prêt nous-même ou si le jeu démarre déjà
	if not is_ready or game_starting:
		return
	
	var nb_joueurs = players_in_room.size()
	var tous_prets = true
	ready_count = 0
	
	for joueur in players_in_room:
		if joueur.get("ready", false):
			ready_count += 1
		else:
			tous_prets = false
	
	print("[Lobby] Vérification: ", ready_count, "/", nb_joueurs, " prêts, tous_prets=", tous_prets)
	
	# Afficher le bouton Start pour l'hôte comme option de secours
	if is_host and ready_count >= 2:
		start_button.visible = true
	
	# Lancer automatiquement si tous les joueurs sont prêts ET au moins 2 joueurs
	if tous_prets and nb_joueurs >= 2:
		game_starting = true
		status_label.text = "Tous les joueurs sont prêts! Lancement dans 1.5s..."
		# Définir le temps de début de partie (synchronisé)
		MultiplayerManager.game_start_time = Time.get_unix_time_from_system() + 1.5
		_lancer_partie()
	else:
		status_label.text = str(ready_count) + "/" + str(nb_joueurs) + " joueur(s) prêt(s). En attente..."

func _lancer_partie():
	print("[Lobby] Lancement de la partie!")
	await get_tree().create_timer(1.5).timeout
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _update_players_display():
	# Nettoyer la liste
	for child in players_list.get_children():
		child.queue_free()
	
	# Ajouter les joueurs
	for player in players_in_room:
		var label = Label.new()
		var ready_status = " ✓" if player.get("ready", false) else ""
		label.text = "• " + player.get("name", "Inconnu") + ready_status
		players_list.add_child(label)

func _update_players_list(data: Dictionary):
	# Supprimer cette fonction, utiliser _update_players_display() directement
	pass

func _on_start_button_pressed():
	# Bouton de secours pour l'hôte (force le démarrage)
	if is_host and not game_starting:
		print("[Lobby] L'hôte force le lancement avec ", ready_count, " joueur(s) prêt(s)")
		game_starting = true
		status_label.text = "Lancement forcé par l'hôte..."
		_lancer_partie()
