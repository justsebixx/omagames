extends Node

# Gestionnaire multijoueur Snake - Version ENet avec Relay via Lobby autoload
# TOUTES les communications passent par /root/Lobby (seul nœud partagé client/serveur)
# Ce node est un enfant local de la scène de jeu, PAS un autoload.

signal player_moved(peer_id, snake_array)
signal game_state_updated(food_pos)
signal player_joined(peer_id, player_name)
signal player_left_game(peer_id)
signal game_ended
signal items_synced(speedboost_pos, bombe_pos, poison_pos)
signal item_was_collected(item_type)

var mon_peer_id: int = 0
var est_en_ligne: bool = false
var autres_joueurs: Dictionary = {} # peer_id -> {snake, direction, playerName, score}

# Position de la nourriture (gérée par l'hôte)
var food_position: Vector2 = Vector2(-1, -1)

func _ready():
	# Connecter les signaux du Lobby autoload
	if has_node("/root/Lobby"):
		Lobby.player_connected.connect(_on_player_connected)
		Lobby.player_disconnected.connect(_on_player_disconnected)
		Lobby.server_disconnected.connect(_on_server_disconnected)
		# Recevoir les données relayées par le serveur via le Lobby
		Lobby.game_state_received.connect(_on_game_state_received)
		Lobby.game_event_received.connect(_on_game_event_received)

func initialiser(is_online: bool):
	est_en_ligne = is_online
	autres_joueurs.clear()
	
	if est_en_ligne:
		mon_peer_id = multiplayer.get_unique_id()
		print("[MultiplayerManager] Mode en ligne activé, mon ID: ", mon_peer_id)

func async_connect():
	"""Connexion au serveur ENet"""
	if not est_en_ligne:
		return
	
	# La connexion est gérée par Lobby
	var result = Lobby.join_game()
	if result != OK:
		push_error("[MultiplayerManager] Échec de connexion")
		return
	
	# Attendre la connexion
	await Lobby.connection_succeeded
	mon_peer_id = multiplayer.get_unique_id()
	print("[MultiplayerManager] Connecté avec ID: ", mon_peer_id)

# ==================== ENVOI DE DONNÉES (via Relay serveur) ====================

func envoyer_etat_jeu(serpent: Array, direction: Vector2, score: int, nourriture_pos: Vector2 = Vector2(-1, -1)):
	"""Envoie l'état du jeu au serveur qui le relaie aux autres joueurs"""
	if not est_en_ligne or not multiplayer.has_multiplayer_peer():
		return
	
	var snake_array = []
	for pos in serpent:
		snake_array.append([int(pos.x), int(pos.y)])
	
	var data = {
		"type": "player_state",
		"snake": snake_array,
		"direction": [int(direction.x), int(direction.y)],
		"score": score,
		"playerName": Global.username
	}
	
	# Envoyer au serveur via Lobby (le seul nœud partagé client/serveur)
	Lobby.relay_game_state.rpc_id(1, data)
	
	# Si on est l'hôte et qu'on a une nouvelle position de nourriture
	if Global.is_host and nourriture_pos.x >= 0:
		var food_data = {
			"type": "food",
			"food": [int(nourriture_pos.x), int(nourriture_pos.y)]
		}
		Lobby.relay_game_event.rpc_id(1, "food", food_data)

func envoyer_mouvement(serpent: Array, direction: Vector2, score: int):
	"""Alias pour envoyer_etat_jeu (compatibilité)"""
	envoyer_etat_jeu(serpent, direction, score)

func envoyer_position_pomme(nourriture_pos: Vector2):
	"""Envoie la position de la pomme (hôte seulement)"""
	if not est_en_ligne or not Global.is_host or not multiplayer.has_multiplayer_peer():
		return
	
	var data = {
		"type": "food",
		"food": [int(nourriture_pos.x), int(nourriture_pos.y)]
	}
	Lobby.relay_game_event.rpc_id(1, "food", data)

func envoyer_items_state(speedboost_pos: Vector2, bombe_pos: Vector2, poison_pos: Vector2):
	"""Envoie l'état des items spéciaux (hôte seulement)"""
	if not est_en_ligne or not Global.is_host or not multiplayer.has_multiplayer_peer():
		return
	
	var sb = [-1, -1]
	if speedboost_pos.x >= 0:
		sb = [int(speedboost_pos.x), int(speedboost_pos.y)]
	
	var b = [-1, -1]
	if bombe_pos.x >= 0:
		b = [int(bombe_pos.x), int(bombe_pos.y)]
	
	var p = [-1, -1]
	if poison_pos.x >= 0:
		p = [int(poison_pos.x), int(poison_pos.y)]
	
	var data = {
		"type": "items",
		"speedboost": sb,
		"bombe": b,
		"poison": p
	}
	Lobby.relay_game_event.rpc_id(1, "items", data)

func envoyer_item_collected(item_type: String):
	"""Notifie que le joueur a collecté un item"""
	if not est_en_ligne or not multiplayer.has_multiplayer_peer():
		return
	
	var data = {
		"type": "item_collected",
		"itemType": item_type
	}
	Lobby.relay_game_event.rpc_id(1, "item_collected", data)

# ==================== RÉCEPTION DES DONNÉES (via signaux du Lobby) ====================
# Le serveur relaie les données via Lobby._receive_game_state / _receive_game_event
# Le Lobby émet des signaux que nous captons ici.

func _on_game_state_received(data: Dictionary):
	"""Reçoit l'état du jeu d'un autre joueur (relayé par le serveur via Lobby)"""
	var sender_id = data.get("sender_id", 0)
	
	# Ignorer nos propres messages
	if sender_id == mon_peer_id or sender_id == 0:
		return
	
	var msg_type = data.get("type", "player_state")
	
	if msg_type == "player_state":
		var snake_data = data.get("snake", [])
		var snake_positions = []
		for pos in snake_data:
			if pos is Array and pos.size() >= 2:
				snake_positions.append(Vector2(pos[0], pos[1]))
		
		var dir_data = data.get("direction", [1, 0])
		var direction = Vector2.RIGHT
		if dir_data is Array and dir_data.size() >= 2:
			direction = Vector2(dir_data[0], dir_data[1])
		
		var player_name = data.get("playerName", "Joueur")
		var score = data.get("score", 0)
		
		# Mettre à jour les données du joueur
		autres_joueurs[sender_id] = {
			"snake": snake_positions,
			"direction": direction,
			"playerName": player_name,
			"score": score
		}
		
		player_moved.emit(sender_id, snake_positions)

func _on_game_event_received(event_type: String, data: Dictionary):
	"""Reçoit un événement de jeu (relayé par le serveur via Lobby)"""
	var sender_id = data.get("sender_id", 0)
	
	# Ignorer nos propres messages
	if sender_id == mon_peer_id:
		return
	
	match event_type:
		"food":
			if not Global.is_host:
				var food_data = data.get("food", [])
				if food_data is Array and food_data.size() >= 2:
					food_position = Vector2(food_data[0], food_data[1])
					game_state_updated.emit(food_position)
		
		"items":
			if not Global.is_host:
				var speedboost_pos = Vector2(-1, -1)
				var bombe_pos = Vector2(-1, -1)
				var poison_pos = Vector2(-1, -1)
				
				var sb = data.get("speedboost", [-1, -1])
				if sb is Array and sb.size() >= 2 and sb[0] >= 0:
					speedboost_pos = Vector2(sb[0], sb[1])
				
				var b = data.get("bombe", [-1, -1])
				if b is Array and b.size() >= 2 and b[0] >= 0:
					bombe_pos = Vector2(b[0], b[1])
				
				var p = data.get("poison", [-1, -1])
				if p is Array and p.size() >= 2 and p[0] >= 0:
					poison_pos = Vector2(p[0], p[1])
				
				items_synced.emit(speedboost_pos, bombe_pos, poison_pos)
		
		"item_collected":
			var item_type = data.get("itemType", "")
			if item_type != "":
				item_was_collected.emit(item_type)

func _on_player_game_over(sender_id: int, final_score: int):
	"""Un autre joueur a terminé la partie"""
	print("[MultiplayerManager] Joueur ", sender_id, " a terminé avec score: ", final_score)
	
	if autres_joueurs.has(sender_id):
		autres_joueurs[sender_id]["game_over"] = true
		autres_joueurs[sender_id]["final_score"] = final_score

# ==================== GESTION DES CONNEXIONS ====================

func _on_player_connected(peer_id: int, info: Dictionary):
	"""Quand un nouveau joueur se connecte"""
	if peer_id == mon_peer_id or peer_id == 1:
		return # Ignorer soi-même et le serveur
	
	var player_name = info.get("name", "Joueur")
	autres_joueurs[peer_id] = {
		"snake": [],
		"direction": Vector2.RIGHT,
		"playerName": player_name,
		"score": 0
	}
	
	player_joined.emit(peer_id, player_name)
	print("[MultiplayerManager] Nouveau joueur: ", player_name, " (", peer_id, ")")

func _on_player_disconnected(peer_id: int):
	"""Quand un joueur se déconnecte"""
	if autres_joueurs.has(peer_id):
		autres_joueurs.erase(peer_id)
		player_left_game.emit(peer_id)
		print("[MultiplayerManager] Joueur déconnecté: ", peer_id)

func _on_server_disconnected():
	"""Quand le serveur se déconnecte"""
	autres_joueurs.clear()
	game_ended.emit()
	print("[MultiplayerManager] Serveur déconnecté")

# ==================== UTILITAIRES ====================

func notify_game_over(score: int):
	"""Notifie les autres joueurs qu'on a perdu"""
	if est_en_ligne and multiplayer.has_multiplayer_peer():
		var data = {
			"type": "game_over",
			"score": score,
			"playerName": Global.username
		}
		Lobby.relay_game_event.rpc_id(1, "game_over", data)

func get_other_players() -> Dictionary:
	"""Retourne le dictionnaire des autres joueurs"""
	return autres_joueurs

func get_player_count() -> int:
	"""Retourne le nombre total de joueurs (inclus soi-même)"""
	return autres_joueurs.size() + 1
