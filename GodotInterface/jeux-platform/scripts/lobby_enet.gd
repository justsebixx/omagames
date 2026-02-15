extends Node

# Lobby - Gestionnaire de connexion multijoueur ENet pour Platform
# Adapté depuis Snake, avec support des fonctionnalités spécifiques Platform (rooms, skins)

const PORT = 7000
const DEFAULT_SERVER_IP = "87.106.90.220"
const MAX_CONNECTIONS = 20

# Signaux pour communiquer avec les scènes
signal player_connected(peer_id, player_info)
signal player_disconnected(peer_id)
signal server_disconnected
signal connection_failed
signal connection_succeeded
signal game_state_received(data)
signal game_event_received(event_type, data)

# Signaux spécifiques Platform (compatibilité avec l'ancien système WebSocket)
signal ws_connected
signal ws_disconnected
signal ws_error(error_message)
signal player_joined(player_data)
signal player_left(player_name)
signal player_ready(player_name, ready_status)
signal players_list(players_array)
signal game_starting(game_data)
signal chat_message_received(sender_name, message)

# Dictionnaire des joueurs : peer_id -> {name, score, skin_id, ready, ...}
var players: Dictionary = {}

# Info du joueur local (à définir avant la connexion)
var player_info: Dictionary = {"name": "Joueur", "skin_id": "bleu", "ready": false}

var players_loaded: int = 0
var is_server: bool = false
var current_room: String = ""

func _ready():
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(_on_connected_fail)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# ==================== CONNEXION ====================

func connect_to_server(address: String = "") -> int:
	"""Connexion au serveur (alias pour join_game)"""
	return join_game(address)

func join_game(address: String = "") -> int:
	"""Rejoint un serveur ENet"""
	if address.is_empty():
		address = DEFAULT_SERVER_IP
	
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, PORT)
	if error:
		push_error("[Lobby] Erreur connexion client: " + str(error))
		ws_error.emit("Erreur de connexion: " + str(error))
		return error
	
	multiplayer.multiplayer_peer = peer
	is_server = false
	
	print("[Lobby] Connexion en cours vers ", address, ":", PORT)
	return OK

func disconnect_from_server():
	"""Déconnexion propre (alias pour disconnect_from_game)"""
	disconnect_from_game()

func disconnect_from_game():
	"""Déconnexion propre"""
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	is_server = false
	current_room = ""
	player_info["ready"] = false
	ws_disconnected.emit()
	print("[Lobby] Déconnecté")

func is_ws_connected() -> bool:
	"""Vérifie si on est connecté au serveur"""
	return multiplayer.multiplayer_peer != null and multiplayer.get_unique_id() != 0

# ==================== ROOM MANAGEMENT ====================

func register_player(player_name: String):
	"""Enregistre le nom du joueur sur le serveur"""
	player_info["name"] = player_name
	if is_ws_connected():
		_server_register_player.rpc_id(1, player_name)
		print("[Lobby] Enregistrement: ", player_name)

func create_room(room_id: String):
	"""Crée une room Platform sur le serveur"""
	current_room = room_id
	if is_ws_connected():
		_server_create_room.rpc_id(1, room_id, "platform")
		print("[Lobby] Création room Platform: ", room_id)

func join_room(room_id: String):
	"""Rejoint une room Platform existante"""
	current_room = room_id
	if is_ws_connected():
		_server_join_room.rpc_id(1, room_id)
		print("[Lobby] Rejoindre room: ", room_id)

func leave_room():
	"""Quitte la room actuelle"""
	if is_ws_connected():
		_server_leave_room.rpc_id(1)
		current_room = ""
		player_info["ready"] = false
		print("[Lobby] Quitter room")

func set_ready(ready_status: bool):
	"""Change le statut ready du joueur"""
	player_info["ready"] = ready_status
	if is_ws_connected():
		_server_set_ready.rpc_id(1, ready_status)
		print("[Lobby] Ready: ", ready_status)

func start_game():
	"""Démarre la partie (host seulement)"""
	if is_ws_connected():
		_server_start_game.rpc_id(1)
		print("[Lobby] Démarrage partie...")

func send_chat_message(message: String):
	"""Envoie un message chat aux joueurs de la room"""
	if message.strip_edges().is_empty():
		return
	if is_ws_connected():
		_server_send_chat_message.rpc_id(1, message)
		print("[Lobby] Chat envoyé: ", message)

# ==================== SIGNAUX MULTIPLAYER ====================

func _on_player_connected(id: int):
	"""Quand un pair se connecte"""
	print("[Lobby] Joueur connecté: ", id)

func _on_player_disconnected(id: int):
	"""Quand un pair se déconnecte"""
	print("[Lobby] Joueur déconnecté: ", id)
	var player_name = players.get(id, {}).get("name", "Inconnu")
	players.erase(id)
	player_disconnected.emit(id)
	player_left.emit(player_name)

func _on_connected_ok():
	"""Connexion au serveur réussie (côté client)"""
	var peer_id = multiplayer.get_unique_id()
	players[peer_id] = player_info.duplicate()
	player_connected.emit(peer_id, player_info)
	connection_succeeded.emit()
	ws_connected.emit()
	print("[Lobby] Connecté! Mon ID: ", peer_id)

func _on_connected_fail():
	"""Échec de connexion (côté client)"""
	disconnect_from_game()
	connection_failed.emit()
	ws_error.emit("Échec de connexion au serveur")
	push_error("[Lobby] Échec de connexion")

func _on_server_disconnected():
	"""Le serveur s'est déconnecté"""
	disconnect_from_game()
	server_disconnected.emit()
	ws_disconnected.emit()
	print("[Lobby] Serveur déconnecté")

# ==================== UTILITAIRES ====================

func get_player_info(peer_id: int) -> Dictionary:
	"""Récupère les infos d'un joueur par son ID"""
	return players.get(peer_id, {})

func get_player_count() -> int:
	"""Nombre de joueurs connectés"""
	return players.size()

func get_my_id() -> int:
	"""Retourne l'ID unique du joueur local"""
	return multiplayer.get_unique_id()

func is_host() -> bool:
	"""Retourne true si on est le host de la room"""
	return player_info.get("is_host", false)

func set_player_name(name: String):
	"""Définit le nom du joueur local"""
	player_info["name"] = name

func set_player_skin(skin_id: String):
	"""Définit le skin du joueur local"""
	player_info["skin_id"] = skin_id

# ==================== RPCs COMPATIBLES SERVEUR ====================
# Ces RPCs doivent exister pour que le checksum RPC soit identique au serveur.
# Même si Platform ne les utilise pas, le serveur les a (pour Snake).

@rpc("call_local", "reliable")
func load_game(game_scene_path: String):
	pass # Utilisé par Snake, pas Platform

@rpc("any_peer", "call_local", "reliable")
func player_loaded():
	pass # Utilisé par Snake, pas Platform

@rpc("any_peer", "reliable")
func _register_player(new_player_info: Dictionary):
	pass # Utilisé par Snake, pas Platform

@rpc("any_peer", "reliable")
func _server_register_player(player_name: String):
	pass # Implémenté côté serveur

@rpc("any_peer", "reliable")
func _server_create_room(room_id: String, game_type: String):
	pass # Implémenté côté serveur

@rpc("any_peer", "reliable")
func _server_join_room(room_id: String):
	pass # Implémenté côté serveur

@rpc("any_peer", "reliable")
func _server_leave_room():
	pass # Implémenté côté serveur

@rpc("any_peer", "reliable")
func _server_set_ready(ready_status: bool):
	pass # Implémenté côté serveur

@rpc("any_peer", "reliable")
func _server_start_game():
	pass # Implémenté côté serveur

@rpc("any_peer", "reliable")
func _server_send_chat_message(message: String):
	pass # Implémenté côté serveur

# ==================== RELAY RPCs ====================

@rpc("any_peer", "unreliable")
func relay_game_state(data: Dictionary):
	pass # Envoyé au serveur pour relayer aux autres joueurs

@rpc("any_peer", "reliable")
func relay_game_event(event_type: String, data: Dictionary):
	pass # Envoyé au serveur pour relayer aux autres joueurs

# ==================== CALLBACKS DU SERVEUR ====================

@rpc("authority", "reliable")
func _notify_client(event_type: String, data: Variant):
	"""Notification envoyée par le serveur"""
	print("[Lobby] Notification: ", event_type)
	
	match event_type:
		"player_joined":
			var player_data = data if typeof(data) == TYPE_DICTIONARY else {"name": str(data)}
			player_joined.emit(player_data)
		"player_left":
			var player_name = data if typeof(data) == TYPE_STRING else str(data)
			player_left.emit(player_name)
		"player_ready":
			if typeof(data) == TYPE_DICTIONARY:
				player_ready.emit(data.get("name", "?"), data.get("ready", false))
		"players_list":
			if typeof(data) == TYPE_ARRAY:
				players_list.emit(data)
		"room_created":
			player_info["is_host"] = true
			print("[Lobby] Room créée, vous êtes host")
		"room_joined":
			player_info["is_host"] = false
			print("[Lobby] Room rejointe")
		"game_starting":
			game_starting.emit(data if typeof(data) == TYPE_DICTIONARY else {})
		"chat_message":
			if typeof(data) == TYPE_DICTIONARY:
				chat_message_received.emit(data.get("sender", "?"), data.get("message", ""))
		_:
			print("[Lobby] Event non géré: ", event_type)

@rpc("authority", "unreliable")
func _receive_game_state(data: Dictionary):
	"""État du jeu relayé par le serveur"""
	game_state_received.emit(data)

@rpc("authority", "reliable")
func _receive_game_event(event_type: String, data: Dictionary):
	"""Événement de jeu relayé par le serveur"""
	game_event_received.emit(event_type, data)
