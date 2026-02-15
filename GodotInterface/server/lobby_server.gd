extends Node

# Lobby côté SERVEUR dédié (compatible SNAKE + PLATFORM)
# Autoload nommé "Lobby" — le chemin /root/Lobby correspond au client.
# Ce script doit avoir les MÊMES @rpc (même ordre!) que le client lobby.gd.
# Le serveur reçoit les données et les RENVOIT manuellement aux autres clients.

const PORT = 7000
const MAX_CONNECTIONS = 20

signal player_connected(peer_id, player_info)
signal player_disconnected(peer_id)
signal server_disconnected
signal connection_failed
signal connection_succeeded

var players: Dictionary = {} # peer_id -> {name, ...}
var player_info: Dictionary = {"name": "DedicatedServer"}
var players_loaded: int = 0
var is_server: bool = true

var rooms: Dictionary = {} # room_id -> {players: [peer_ids], game_type: "snake"}
var player_rooms: Dictionary = {} # peer_id -> room_id (lookup rapide)

func _ready():
	print("========================================")
	print("  Serveur Multijoueur Omagames v4.0")
	print("  Port: ", PORT)
	print("  Max connexions: ", MAX_CONNECTIONS)
	print("========================================")

	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)

	_start_server()

func _start_server():
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_CONNECTIONS)
	if error != OK:
		push_error("[Server] Impossible de démarrer le serveur: " + str(error))
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = peer
	print("[Server] Serveur ENet démarré sur le port ", PORT)

# ==================== CONNEXION / DÉCONNEXION ====================

func _on_peer_connected(peer_id: int):
	print("[Server] Joueur connecté: ", peer_id)

func _on_peer_disconnected(peer_id: int):
	print("[Server] Joueur déconnecté: ", peer_id)
	# Nettoyer le joueur de sa room
	if player_rooms.has(peer_id):
		var room_id = player_rooms[peer_id]
		if rooms.has(room_id):
			rooms[room_id]["players"].erase(peer_id)
			print("[Server] Joueur ", peer_id, " retiré de la room ", room_id)
			if rooms[room_id]["players"].is_empty():
				rooms.erase(room_id)
				print("[Server] Room ", room_id, " supprimée (vide)")
		player_rooms.erase(peer_id)
	players.erase(peer_id)
	player_disconnected.emit(peer_id)

# ==================== RPCs — MÊME ORDRE QUE LE CLIENT lobby.gd ====================

@rpc("call_local", "reliable")
func load_game(game_scene_path: String):
	print("[Server] load_game demandé: ", game_scene_path, " (ignoré)")

@rpc("any_peer", "call_local", "reliable")
func player_loaded():
	players_loaded += 1
	var sender_id = multiplayer.get_remote_sender_id()
	print("[Server] player_loaded reçu de: ", sender_id)

@rpc("any_peer", "reliable")
func _register_player(new_player_info: Dictionary):
	var sender_id = multiplayer.get_remote_sender_id()
	players[sender_id] = new_player_info
	player_connected.emit(sender_id, new_player_info)
	print("[Server] Joueur enregistré: ", new_player_info.get("name", "?"), " (ID: ", sender_id, ")")

@rpc("any_peer", "reliable")
func _server_register_player(player_name: String):
	var sender_id = multiplayer.get_remote_sender_id()
	players[sender_id] = {"name": player_name}
	print("[Server] Player registered: ", player_name, " (", sender_id, ")")

@rpc("any_peer", "reliable")
func _server_create_room(room_id: String, game_type: String):
	var sender_id = multiplayer.get_remote_sender_id()
	if not rooms.has(room_id):
		rooms[room_id] = {"players": [sender_id], "game_type": game_type}
		player_rooms[sender_id] = room_id
		print("[Server] Room créée: ", room_id, " par ", sender_id)
	else:
		# Ajouter le joueur à la room existante
		if not rooms[room_id]["players"].has(sender_id):
			rooms[room_id]["players"].append(sender_id)
		player_rooms[sender_id] = room_id
		print("[Server] ", sender_id, " ajouté à room existante: ", room_id)

@rpc("any_peer", "reliable")
func _server_join_room(room_id: String):
	var sender_id = multiplayer.get_remote_sender_id()
	if rooms.has(room_id):
		# Envoyer au nouveau joueur la liste des joueurs déjà présents
		for peer_id in rooms[room_id]["players"]:
			if players.has(peer_id):
				_notify_client.rpc_id(sender_id, "player_joined", {
					"name": players[peer_id].get("name", "?"),
					"skin_id": players[peer_id].get("skin_id", 0),
					"ready": players[peer_id].get("ready", false)
				})
		
		# Ajouter le nouveau joueur à la room
		if not rooms[room_id]["players"].has(sender_id):
			rooms[room_id]["players"].append(sender_id)
		player_rooms[sender_id] = room_id
		print("[Server] ", sender_id, " rejoint room: ", room_id, " (", rooms[room_id]["players"].size(), " joueurs)")
		
		# Notifier les autres joueurs qu'un nouveau joueur a rejoint
		if players.has(sender_id):
			for peer_id in rooms[room_id]["players"]:
				if peer_id != sender_id:
					_notify_client.rpc_id(peer_id, "player_joined", {
						"name": players[sender_id].get("name", "?"),
						"skin_id": players[sender_id].get("skin_id", 0),
						"ready": players[sender_id].get("ready", false)
					})
	else:
		# Créer la room si elle n'existe pas encore
		rooms[room_id] = {"players": [sender_id], "game_type": "snake"}
		player_rooms[sender_id] = room_id
		print("[Server] Room auto-créée: ", room_id, " pour ", sender_id)

@rpc("any_peer", "reliable")
func _server_leave_room():
	var sender_id = multiplayer.get_remote_sender_id()
	if player_rooms.has(sender_id):
		var room_id = player_rooms[sender_id]
		if rooms.has(room_id):
			rooms[room_id]["players"].erase(sender_id)
			print("[Server] ", sender_id, " quitte room: ", room_id)
			if rooms[room_id]["players"].is_empty():
				rooms.erase(room_id)
				print("[Server] Room supprimée: ", room_id)
		player_rooms.erase(sender_id)

@rpc("any_peer", "reliable")
func _server_set_ready(ready_status: bool):
	var sender_id = multiplayer.get_remote_sender_id()
	if players.has(sender_id):
		players[sender_id]["ready"] = ready_status
		print("[Server] ", sender_id, " ready: ", ready_status)
		# Notifier les autres joueurs de la room
		if player_rooms.has(sender_id):
			var room_id = player_rooms[sender_id]
			if rooms.has(room_id):
				for peer_id in rooms[room_id]["players"]:
					if peer_id != sender_id:
						_notify_client.rpc_id(peer_id, "player_ready", {
							"name": players[sender_id].get("name", "?"),
							"ready": ready_status
						})

@rpc("any_peer", "reliable")
func _server_start_game():
	var sender_id = multiplayer.get_remote_sender_id()
	print("[Server] Démarrage partie demandé par ", sender_id)
	# Trouver tous les joueurs dans la même room et leur envoyer game_starting
	if player_rooms.has(sender_id):
		var room_id = player_rooms[sender_id]
		if rooms.has(room_id):
			for peer_id in rooms[room_id]["players"]:
				_notify_client.rpc_id(peer_id, "game_starting", {})

# ==================== CHAT ====================

@rpc("any_peer", "reliable")
func _server_send_chat_message(message: String):
	var sender_id = multiplayer.get_remote_sender_id()
	if not player_rooms.has(sender_id):
		return
	var room_id = player_rooms[sender_id]
	if not rooms.has(room_id):
		return
	var sender_name = players.get(sender_id, {}).get("name", "?")
	print("[Server] Chat de ", sender_name, ": ", message)
	for peer_id in rooms[room_id]["players"]:
		_notify_client.rpc_id(peer_id, "chat_message", {
			"sender": sender_name,
			"message": message
		})

# ==================== RELAY RPCs ====================
# Le serveur reçoit les données et les RENVOIE manuellement aux autres joueurs
# de la même room. Godot server_relay ne suffit pas quand on utilise rpc_id(1, ...).

@rpc("any_peer", "unreliable")
func relay_game_state(data: Dictionary):
	var sender_id = multiplayer.get_remote_sender_id()
	# Trouver la room du sender
	if not player_rooms.has(sender_id):
		return
	var room_id = player_rooms[sender_id]
	if not rooms.has(room_id):
		return
	# Ajouter l'ID de l'envoyeur dans les données
	data["sender_id"] = sender_id
	# Envoyer aux autres joueurs de la même room
	for peer_id in rooms[room_id]["players"]:
		if peer_id != sender_id:
			_receive_game_state.rpc_id(peer_id, data)

@rpc("any_peer", "reliable")
func relay_game_event(event_type: String, data: Dictionary):
	var sender_id = multiplayer.get_remote_sender_id()
	if not player_rooms.has(sender_id):
		return
	var room_id = player_rooms[sender_id]
	if not rooms.has(room_id):
		return
	data["sender_id"] = sender_id
	for peer_id in rooms[room_id]["players"]:
		if peer_id != sender_id:
			_receive_game_event.rpc_id(peer_id, event_type, data)
	print("[Server] Relay event '", event_type, "' de ", sender_id, " à ", rooms[room_id]["players"].size() - 1, " joueurs")

@rpc("authority", "reliable")
func _notify_client(event_type: String, data: Variant):
	pass

@rpc("authority", "unreliable")
func _receive_game_state(data: Dictionary):
	pass

@rpc("authority", "reliable")
func _receive_game_event(event_type: String, data: Dictionary):
	pass

# ==================== UTILITAIRES ====================

func get_player_info(peer_id: int) -> Dictionary:
	return players.get(peer_id, {})

func get_player_count() -> int:
	return players.size()

func get_my_id() -> int:
	return multiplayer.get_unique_id()

func is_host() -> bool:
	return true

func set_player_name(p_name: String):
	player_info["name"] = p_name

func host_game() -> int:
	return OK

func join_game(_address: String = "") -> int:
	return OK

func disconnect_from_game():
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	print("[Server] Déconnecté")
