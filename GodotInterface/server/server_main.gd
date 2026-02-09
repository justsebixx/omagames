extends Node

# Serveur dédié Godot pour le multijoueur ENet
# exporter en mode headless et déployer sur le VPS

const PORT = 7000
const MAX_CONNECTIONS = 20

var rooms: Dictionary = {}

var peer_rooms: Dictionary = {}

var players: Dictionary = {}

func _ready():
	print("========================================")
	print("  Serveur Multijoueur Omagames v1.0")
	print("  Port: ", PORT)
	print("  Max connexions: ", MAX_CONNECTIONS)
	print("========================================")
	
	_start_server()

func _start_server():
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_CONNECTIONS)
	
	if error != OK:
		push_error("Impossible de démarrer le serveur: " + str(error))
		get_tree().quit(1)
		return
	
	multiplayer.multiplayer_peer = peer
	
	# Connecter les signaux
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	
	print("[Server] Serveur démarré sur le port ", PORT)

func _on_peer_connected(peer_id: int):
	print("[Server] Joueur connecté: ", peer_id)
	players[peer_id] = {"name": "Player_" + str(peer_id), "room": ""}

func _on_peer_disconnected(peer_id: int):
	print("[Server] Joueur déconnecté: ", peer_id)
	
	if peer_rooms.has(peer_id):
		var room_id = peer_rooms[peer_id]
		_leave_room(peer_id, room_id)
		peer_rooms.erase(peer_id)
	
	players.erase(peer_id)

# ==================== GESTION DES ROOMS ====================

@rpc("any_peer", "reliable")
func _server_register_player(player_name: String):
	"""Enregistre le nom d'un joueur"""
	var peer_id = multiplayer.get_remote_sender_id()
	if players.has(peer_id):
		players[peer_id]["name"] = player_name
		print("[Server] Joueur ", peer_id, " enregistré comme: ", player_name)

@rpc("any_peer", "reliable")
func _server_create_room(room_id: String, game_type: String):
	"""Crée une nouvelle room"""
	var peer_id = multiplayer.get_remote_sender_id()
	
	if rooms.has(room_id):
		_notify_client.rpc_id(peer_id, "error", "Room existe déjà")
		return
	
	rooms[room_id] = {
		"players": {peer_id: players.get(peer_id, {})},
		"game_type": game_type,
		"host_id": peer_id,
		"status": "waiting"
	}
	
	peer_rooms[peer_id] = room_id
	players[peer_id]["room"] = room_id
	
	print("[Server] Room créée: ", room_id, " par ", peer_id)
	_notify_client.rpc_id(peer_id, "room_created", room_id)

@rpc("any_peer", "reliable")
func _server_join_room(room_id: String):
	"""Rejoint une room existante"""
	var peer_id = multiplayer.get_remote_sender_id()
	
	if not rooms.has(room_id):
		_notify_client.rpc_id(peer_id, "error", "Room introuvable")
		return
	
	var room = rooms[room_id]
	room["players"][peer_id] = players.get(peer_id, {})
	peer_rooms[peer_id] = room_id
	players[peer_id]["room"] = room_id
	
	print("[Server] Joueur ", peer_id, " a rejoint la room ", room_id)
	
	# Notifier tous les joueurs de la room
	for player_id in room["players"].keys():
		_notify_client.rpc_id(player_id, "player_joined", peer_id, players[peer_id]["name"])

@rpc("any_peer", "reliable")
func _server_leave_room():
	"""Quitte la room actuelle"""
	var peer_id = multiplayer.get_remote_sender_id()
	
	if not peer_rooms.has(peer_id):
		return
	
	var room_id = peer_rooms[peer_id]
	_leave_room(peer_id, room_id)
	peer_rooms.erase(peer_id)
	players[peer_id]["room"] = ""

func _leave_room(peer_id: int, room_id: String):
	"""Retire un joueur d'une room"""
	if not rooms.has(room_id):
		return
	
	var room = rooms[room_id]
	room["players"].erase(peer_id)
	
	for player_id in room["players"].keys():
		_notify_client.rpc_id(player_id, "player_left", peer_id)
	
	if room["players"].is_empty():
		rooms.erase(room_id)
		print("[Server] Room supprimée (vide): ", room_id)

	elif room["host_id"] == peer_id and not room["players"].is_empty():
		var new_host = room["players"].keys()[0]
		room["host_id"] = new_host
		_notify_client.rpc_id(new_host, "became_host", room_id)
		print("[Server] Nouvel hôte de ", room_id, ": ", new_host)

# ==================== RELAY DE MESSAGES ====================

@rpc("any_peer", "unreliable")
func relay_game_state(data: Dictionary):
	"""Relaye l'état du jeu aux autres joueurs de la room"""
	var peer_id = multiplayer.get_remote_sender_id()
	
	if not peer_rooms.has(peer_id):
		return
	
	var room_id = peer_rooms[peer_id]
	if not rooms.has(room_id):
		return
	
	data["sender_id"] = peer_id
	
	for player_id in rooms[room_id]["players"].keys():
		if player_id != peer_id:
			_receive_game_state.rpc_id(player_id, data)

@rpc("any_peer", "reliable")
func relay_game_event(event_type: String, data: Dictionary):
	"""Relaye un événement de jeu (reliable)"""
	var peer_id = multiplayer.get_remote_sender_id()
	
	if not peer_rooms.has(peer_id):
		return
	
	var room_id = peer_rooms[peer_id]
	if not rooms.has(room_id):
		return
	
	data["sender_id"] = peer_id
	
	for player_id in rooms[room_id]["players"].keys():
		if player_id != peer_id:
			_receive_game_event.rpc_id(player_id, event_type, data)

# ==================== CALLBACKS CLIENTS ====================

@rpc("authority", "reliable")
func _notify_client(event_type: String, data: Variant):
	"""Notification envoyée au client (implémentée côté client)"""
	pass

@rpc("authority", "unreliable")
func _receive_game_state(data: Dictionary):
	"""État du jeu reçu (implémenté côté client)"""
	pass

@rpc("authority", "reliable")
func _receive_game_event(event_type: String, data: Dictionary):
	"""Événement de jeu reçu (implémenté côté client)"""
	pass

# ==================== UTILITAIRES ====================

func get_room_info(room_id: String) -> Dictionary:
	"""Retourne les infos d'une room"""
	return rooms.get(room_id, {})

func get_active_rooms() -> Array:
	"""Retourne la liste des rooms actives"""
	var result = []
	for room_id in rooms.keys():
		var room = rooms[room_id]
		result.append({
			"room_id": room_id,
			"game_type": room["game_type"],
			"player_count": room["players"].size(),
			"status": room["status"]
		})
	return result
