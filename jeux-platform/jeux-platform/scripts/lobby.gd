extends Control

# Script du lobby multijoueur
# Approche décentralisée : chaque client vérifie si tous sont prêts et lance localement

@onready var room_id_input: LineEdit = $VBoxContainer/RoomIdInput
@onready var player_name_input: LineEdit = $VBoxContainer/PlayerNameInput
@onready var join_button: Button = $VBoxContainer/ButtonsContainer/JoinButton
@onready var create_button: Button = $VBoxContainer/ButtonsContainer/CreateButton
@onready var ready_button: Button = $VBoxContainer/ReadyButton
@onready var start_button: Button = $VBoxContainer/StartButton
@onready var status_label: Label = $VBoxContainer/StatusLabel
@onready var players_list: VBoxContainer = $VBoxContainer/PlayersList

var is_ready: bool = false
var is_host: bool = false  # True si c'est le créateur de la room
var ready_count: int = 0
var players_in_room: Array = []  # Stocker les joueurs localement
var game_starting: bool = false  # Empêche le lancement multiple

func _ready():
	# Connecter les signaux WebSocket
	WebSocketClientPlatform.ws_connected.connect(_on_ws_connected)
	WebSocketClientPlatform.ws_disconnected.connect(_on_ws_disconnected)
	WebSocketClientPlatform.ws_error.connect(_on_ws_error)
	WebSocketClientPlatform.player_joined.connect(_on_player_joined)
	WebSocketClientPlatform.player_left.connect(_on_player_left)
	WebSocketClientPlatform.player_ready.connect(_on_player_ready)
	WebSocketClientPlatform.players_list.connect(_on_players_list)
	
	ready_button.visible = false
	start_button.visible = false
	status_label.text = "Entrez un nom et un ID de room"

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
		is_host = true  # On est le créateur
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
	
	# Se connecter au serveur WebSocket
	var connected = await WebSocketClientPlatform.connect_to_server()
	
	if connected:
		is_host = false  # On rejoint, on n'est pas l'hôte
		WebSocketClientPlatform.is_host = false
		
		# Générer un ID de session unique
		var session_id = str(randi())
		var player_id = str(randi())
		
		# Rejoindre la room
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
	var player_name = data.get("playerName", "Inconnu")
	status_label.text = player_name + " a rejoint la room"
	
	# Mettre à jour la liste locale des joueurs
	if data.has("players"):
		players_in_room = data.get("players", [])
	
	_update_players_list(data)
	_verifier_tous_prets()

func _on_player_left(data: Dictionary):
	var player_name = data.get("playerName", "Inconnu")
	status_label.text = player_name + " a quitté la room"
	
	# Mettre à jour la liste locale des joueurs
	if data.has("players"):
		players_in_room = data.get("players", [])
	
	_update_players_list(data)

func _on_player_ready(data: Dictionary):
	var player_name = data.get("playerName", "Inconnu")
	var ready = data.get("isReady", false)
	print("[Lobby] Player ready: ", player_name, " -> ", ready)
	if ready:
		status_label.text = player_name + " est prêt!"
	else:
		status_label.text = player_name + " n'est plus prêt"
	
	# Mettre à jour le statut du joueur dans notre liste locale
	if data.has("players"):
		players_in_room = data.get("players", [])
	else:
		# Mettre à jour manuellement le joueur dans la liste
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

# Vérifier si tous les joueurs sont prêts (approche décentralisée comme Snake)
func _verifier_tous_prets():
	# Ne pas vérifier si on n'est pas prêt nous-même ou si le jeu démarre déjà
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
		var ready_status = " ✓" if player.get("isReady", false) else ""
		label.text = "• " + player.get("playerName", "Inconnu") + ready_status
		players_list.add_child(label)

func _update_players_list(data: Dictionary):
	# Mettre à jour depuis data si disponible
	if data.has("players"):
		players_in_room = data.get("players", [])
	_update_players_display()

func _on_start_button_pressed():
	# Bouton de secours pour l'hôte (force le démarrage)
	if is_host and not game_starting:
		print("[Lobby] L'hôte force le lancement avec ", ready_count, " joueur(s) prêt(s)")
		game_starting = true
		status_label.text = "Lancement forcé par l'hôte..."
		_lancer_partie()

func _on_back_button_pressed():
	WebSocketClientPlatform.leave_room()
	WebSocketClientPlatform.disconnect_from_server()
	get_tree().quit()
