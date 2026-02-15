extends Node

# Lobby - Gestionnaire de connexion multijoueur ENet
# Remplace WebSocketClient pour la communication temps réel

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
signal chat_message_received(sender_name, message)

# Dictionnaire des joueurs : peer_id -> {name, score, ...}
var players: Dictionary = {}

# Info du joueur local (à définir avant la connexion)
var player_info: Dictionary = {"name": "Joueur"}

var players_loaded: int = 0
var is_server: bool = false

func _ready():
	multiplayer.peer_connected.connect(_on_player_connected)
	multiplayer.peer_disconnected.connect(_on_player_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_ok)
	multiplayer.connection_failed.connect(_on_connected_fail)
	multiplayer.server_disconnected.connect(_on_server_disconnected)

# ==================== CONNEXION ====================

func host_game() -> int:
	"""Crée un serveur ENet (mode host local ou serveur dédié)"""
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_server(PORT, MAX_CONNECTIONS)
	if error:
		push_error("[Lobby] Erreur création serveur: " + str(error))
		return error
	
	multiplayer.multiplayer_peer = peer
	is_server = true
	
	# Ajouter le serveur comme joueur 1
	players[1] = player_info
	player_connected.emit(1, player_info)
	
	print("[Lobby] Serveur créé sur le port ", PORT)
	return OK

func join_game(address: String = "") -> int:
	"""Rejoint un serveur ENet"""
	if address.is_empty():
		address = DEFAULT_SERVER_IP
	
	var peer = ENetMultiplayerPeer.new()
	var error = peer.create_client(address, PORT)
	if error:
		push_error("[Lobby] Erreur connexion client: " + str(error))
		return error
	
	multiplayer.multiplayer_peer = peer
	is_server = false
	
	print("[Lobby] Connexion en cours vers ", address, ":", PORT)
	return OK

func disconnect_from_game():
	"""Déconnexion propre"""
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	players.clear()
	is_server = false
	print("[Lobby] Déconnecté")

# ==================== GESTION DU JEU ====================

@rpc("call_local", "reliable")
func load_game(game_scene_path: String):
	"""Charge une scène de jeu sur tous les clients"""
	print("[Lobby] Chargement de: ", game_scene_path)
	get_tree().change_scene_to_file(game_scene_path)

@rpc("any_peer", "call_local", "reliable")
func player_loaded():
	"""Appelé quand un joueur a fini de charger la scène"""
	if multiplayer.is_server():
		players_loaded += 1
		print("[Lobby] Joueurs chargés: ", players_loaded, "/", players.size())
		if players_loaded == players.size():
			# Tous les joueurs ont chargé, on peut commencer
			var game = get_tree().current_scene
			if game.has_method("start_game"):
				game.start_game()
			players_loaded = 0

# ==================== SIGNAUX MULTIPLAYER ====================

func _on_player_connected(id: int):
	"""Quand un pair se connecte, on lui envoie nos infos"""
	print("[Lobby] Joueur connecté: ", id)
	_register_player.rpc_id(id, player_info)

func _on_player_disconnected(id: int):
	"""Quand un pair se déconnecte"""
	print("[Lobby] Joueur déconnecté: ", id)
	players.erase(id)
	player_disconnected.emit(id)

func _on_connected_ok():
	"""Connexion au serveur réussie (côté client)"""
	var peer_id = multiplayer.get_unique_id()
	players[peer_id] = player_info
	player_connected.emit(peer_id, player_info)
	connection_succeeded.emit()
	print("[Lobby] Connecté au serveur! Mon ID: ", peer_id)

func _on_connected_fail():
	"""Échec de connexion (côté client)"""
	disconnect_from_game()
	connection_failed.emit()
	push_error("[Lobby] Échec de connexion au serveur")

func _on_server_disconnected():
	"""Le serveur s'est déconnecté"""
	disconnect_from_game()
	server_disconnected.emit()
	print("[Lobby] Le serveur s'est déconnecté")

# ==================== SYNCHRONISATION JOUEURS ====================

@rpc("any_peer", "reliable")
func _register_player(new_player_info: Dictionary):
	"""Enregistre les infos d'un nouveau joueur"""
	var new_player_id = multiplayer.get_remote_sender_id()
	players[new_player_id] = new_player_info
	player_connected.emit(new_player_id, new_player_info)
	print("[Lobby] Joueur enregistré: ", new_player_info.get("name", "?"), " (", new_player_id, ")")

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
	"""Retourne true si on est le serveur/host"""
	return multiplayer.is_server()

func set_player_name(name: String):
	"""Définit le nom du joueur local avant connexion"""
	player_info["name"] = name

# ==================== ROOM MANAGEMENT (via serveur) ====================

func register_on_server(player_name: String):
	"""Enregistre le nom du joueur sur le serveur dédié"""
	if multiplayer.multiplayer_peer and multiplayer.get_unique_id() != 0:
		_server_register_player.rpc_id(1, player_name)
		print("[Lobby] Enregistrement sur le serveur: ", player_name)

func create_enet_room(room_id: String, game_type: String = "snake"):
	"""Demande au serveur de créer une room"""
	if multiplayer.multiplayer_peer and multiplayer.get_unique_id() != 0:
		_server_create_room.rpc_id(1, room_id, game_type)
		print("[Lobby] Création room: ", room_id)

func join_enet_room(room_id: String):
	"""Demande au serveur de rejoindre une room"""
	if multiplayer.multiplayer_peer and multiplayer.get_unique_id() != 0:
		_server_join_room.rpc_id(1, room_id)
		print("[Lobby] Rejoindre room: ", room_id)

func leave_enet_room():
	"""Quitte la room actuelle sur le serveur"""
	if multiplayer.multiplayer_peer and multiplayer.get_unique_id() != 0:
		_server_leave_room.rpc_id(1)
		print("[Lobby] Quitter room")

# RPCs vers le serveur (stubs - implémentés côté serveur)
@rpc("any_peer", "reliable")
func _server_register_player(player_name: String):
	pass

@rpc("any_peer", "reliable")
func _server_create_room(room_id: String, game_type: String):
	pass

@rpc("any_peer", "reliable")
func _server_join_room(room_id: String):
	pass

@rpc("any_peer", "reliable")
func _server_leave_room():
	pass

@rpc("any_peer", "reliable")
func _server_set_ready(ready_status: bool):
	pass # Utilisé par Platform, pas Snake

@rpc("any_peer", "reliable")
func _server_start_game():
	pass # Utilisé par Platform, pas Snake

@rpc("any_peer", "reliable")
func _server_send_chat_message(message: String):
	pass # Implémenté côté serveur

func send_chat_message(message: String):
	"""Envoie un message chat aux joueurs de la room"""
	if message.strip_edges().is_empty():
		return
	if multiplayer.multiplayer_peer and multiplayer.get_unique_id() != 0:
		_server_send_chat_message.rpc_id(1, message)
		print("[Lobby] Chat envoyé: ", message)

# ==================== RELAY RPCs (stubs côté client) ====================
# Ces fonctions existent ici car Lobby est un autoload partagé.
# Le serveur les implémente, le client a besoin des déclarations pour les appeler.

@rpc("any_peer", "unreliable")
func relay_game_state(data: Dictionary):
	pass # Envoyé au serveur, implémenté dans server_main.gd

@rpc("any_peer", "reliable")
func relay_game_event(event_type: String, data: Dictionary):
	pass # Envoyé au serveur, implémenté dans server_main.gd

# ==================== CALLBACKS DU SERVEUR ====================

@rpc("authority", "reliable")
func _notify_client(event_type: String, data: Variant):
	"""Notification envoyée par le serveur"""
	print("[Lobby] Notification serveur: ", event_type, " - ", data)
	match event_type:
		"chat_message":
			if typeof(data) == TYPE_DICTIONARY:
				chat_message_received.emit(data.get("sender", "?"), data.get("message", ""))

@rpc("authority", "unreliable")
func _receive_game_state(data: Dictionary):
	"""État du jeu relayé par le serveur - forward au multiplayer manager via signal"""
	game_state_received.emit(data)

@rpc("authority", "reliable")
func _receive_game_event(event_type: String, data: Dictionary):
	"""Événement de jeu relayé par le serveur - forward au multiplayer manager via signal"""
	game_event_received.emit(event_type, data)
