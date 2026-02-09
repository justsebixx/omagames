extends Node

# Gestionnaire multijoueur Snake - Version ENet avec RPCs
# Remplace l'ancienne version basée sur WebSocket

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
	# Connecter les signaux du Lobby
	if has_node("/root/Lobby"):
		Lobby.player_connected.connect(_on_player_connected)
		Lobby.player_disconnected.connect(_on_player_disconnected)
		Lobby.server_disconnected.connect(_on_server_disconnected)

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

# ==================== ENVOI DE DONNÉES (RPCs) ====================

func envoyer_etat_jeu(serpent: Array, direction: Vector2, score: int, nourriture_pos: Vector2 = Vector2(-1, -1)):
	"""Envoie l'état du jeu aux autres joueurs"""
	if not est_en_ligne or not multiplayer.has_multiplayer_peer():
		return
	
	var snake_array = []
	for pos in serpent:
		snake_array.append([int(pos.x), int(pos.y)])
	
	var dir_array = [int(direction.x), int(direction.y)]
	
	# Appeler le RPC sur tous les autres joueurs
	_sync_player_state.rpc(snake_array, dir_array, score, Global.username)
	
	# Si on est l'hôte et qu'on a une nouvelle position de nourriture
	if Global.is_host and nourriture_pos.x >= 0:
		_sync_food_position.rpc([int(nourriture_pos.x), int(nourriture_pos.y)])

func envoyer_mouvement(serpent: Array, direction: Vector2, score: int):
	"""Alias pour envoyer_etat_jeu (compatibilité)"""
	envoyer_etat_jeu(serpent, direction, score)

func envoyer_position_pomme(nourriture_pos: Vector2):
	"""Envoie la position de la pomme (hôte seulement)"""
	if not est_en_ligne or not Global.is_host or not multiplayer.has_multiplayer_peer():
		return
	
	_sync_food_position.rpc([int(nourriture_pos.x), int(nourriture_pos.y)])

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
	
	_sync_items_state.rpc(sb, b, p)

func envoyer_item_collected(item_type: String):
	"""Notifie que le joueur a collecté un item"""
	if not est_en_ligne or not multiplayer.has_multiplayer_peer():
		return
	
	_sync_item_collected.rpc(item_type)

# ==================== RPCs (RÉCEPTION) ====================

@rpc("any_peer", "reliable")
func _sync_player_state(snake_array: Array, dir_array: Array, score: int, player_name: String):
	"""Reçoit l'état d'un autre joueur"""
	var sender_id = multiplayer.get_remote_sender_id()
	
	# Ignorer nos propres messages
	if sender_id == mon_peer_id:
		return
	
	# Convertir les données
	var snake_positions = []
	for pos in snake_array:
		if pos is Array and pos.size() >= 2:
			snake_positions.append(Vector2(pos[0], pos[1]))
	
	var direction = Vector2.RIGHT
	if dir_array.size() >= 2:
		direction = Vector2(dir_array[0], dir_array[1])
	
	# Mettre à jour les données du joueur
	autres_joueurs[sender_id] = {
		"snake": snake_positions,
		"direction": direction,
		"playerName": player_name,
		"score": score
	}
	
	player_moved.emit(sender_id, snake_positions)

@rpc("authority", "reliable")
func _sync_food_position(food_array: Array):
	"""Reçoit la position de la nourriture (depuis l'hôte)"""
	if Global.is_host:
		return # L'hôte ne reçoit pas ses propres updates
	
	if food_array.size() >= 2:
		food_position = Vector2(food_array[0], food_array[1])
		game_state_updated.emit(food_position)

@rpc("authority", "reliable")
func _sync_items_state(speedboost: Array, bombe: Array, poison: Array):
	"""Reçoit l'état des items spéciaux (depuis l'hôte)"""
	if Global.is_host:
		return
	
	var speedboost_pos = Vector2(-1, -1)
	var bombe_pos = Vector2(-1, -1)
	var poison_pos = Vector2(-1, -1)
	
	if speedboost.size() >= 2 and speedboost[0] >= 0:
		speedboost_pos = Vector2(speedboost[0], speedboost[1])
	if bombe.size() >= 2 and bombe[0] >= 0:
		bombe_pos = Vector2(bombe[0], bombe[1])
	if poison.size() >= 2 and poison[0] >= 0:
		poison_pos = Vector2(poison[0], poison[1])
	
	items_synced.emit(speedboost_pos, bombe_pos, poison_pos)

@rpc("any_peer", "reliable")
func _sync_item_collected(item_type: String):
	"""Reçoit la notification qu'un item a été collecté"""
	var sender_id = multiplayer.get_remote_sender_id()
	
	if sender_id == mon_peer_id:
		return
	
	item_was_collected.emit(item_type)

@rpc("any_peer", "reliable")
func _player_game_over(final_score: int):
	"""Notifie que le joueur a perdu"""
	var sender_id = multiplayer.get_remote_sender_id()
	print("[MultiplayerManager] Joueur ", sender_id, " a terminé avec score: ", final_score)
	
	if autres_joueurs.has(sender_id):
		autres_joueurs[sender_id]["game_over"] = true
		autres_joueurs[sender_id]["final_score"] = final_score

# ==================== GESTION DES CONNEXIONS ====================

func _on_player_connected(peer_id: int, info: Dictionary):
	"""Quand un nouveau joueur se connecte"""
	if peer_id == mon_peer_id:
		return
	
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
		_player_game_over.rpc(score)

func get_other_players() -> Dictionary:
	"""Retourne le dictionnaire des autres joueurs"""
	return autres_joueurs

func get_player_count() -> int:
	"""Retourne le nombre total de joueurs (inclus soi-même)"""
	return autres_joueurs.size() + 1
