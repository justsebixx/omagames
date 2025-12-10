extends Node

# Gestionnaire multijoueur - Gère la synchronisation des joueurs distants

var REMOTE_PLAYER_SCENE: PackedScene = null
const SYNC_INTERVAL = 0.05  # 20 fois par seconde

var remote_players: Dictionary = {}  # player_id -> RemotePlayer node
var remote_players_data: Dictionary = {}  # player_id -> dernières données (persiste)
var local_player: CharacterBody2D = null
var sync_timer: float = 0.0
var is_multiplayer_active: bool = false
var collected_coins: Array = []  # Liste des pièces collectées à envoyer
var collected_fruits: Array = []  # Liste des fruits collectés à envoyer
var destroyed_blocks: Array = []  # Liste des blocs détruits à envoyer
var all_collected_coins: Dictionary = {}  # Toutes les pièces collectées (persiste)
var all_collected_fruits: Dictionary = {}  # Tous les fruits collectés (persiste)
var all_destroyed_blocks: Dictionary = {}  # Tous les blocs détruits (persiste)
var player_scores: Dictionary = {}  # player_id -> {name, score}
var finished_players: Dictionary = {}  # Joueurs ayant fini: player_id -> {name, score, finished}
var total_players_in_room: int = 0  # Nombre total de joueurs dans la room

# Signal émis quand un joueur termine
signal player_finished(player_id: String, player_name: String, score: int)

func _ready():
	# Connecter les signaux WebSocket
	WebSocketClientPlatform.players_list.connect(_on_players_list)  # Liste complète des joueurs
	WebSocketClientPlatform.player_joined.connect(_on_player_joined)
	WebSocketClientPlatform.player_left.connect(_on_player_left)
	WebSocketClientPlatform.player_update.connect(_on_player_update)
	WebSocketClientPlatform.player_move.connect(_on_player_move)  # Handler séparé pour /move
	WebSocketClientPlatform.player_damaged.connect(_on_player_damaged)
	WebSocketClientPlatform.player_died.connect(_on_player_died)
	WebSocketClientPlatform.coin_collected.connect(_on_coin_collected)
	WebSocketClientPlatform.game_finish.connect(_on_player_finish)

func _process(delta: float) -> void:
	if not is_multiplayer_active or not local_player:
		return
	
	# Vérifier que les joueurs distants sont toujours valides
	_check_remote_players_validity()
	
	# Envoyer la position du joueur local régulièrement
	sync_timer += delta
	if sync_timer >= SYNC_INTERVAL:
		sync_timer = 0.0
		_send_local_player_update()

func _check_remote_players_validity():
	"""Vérifie et recrée les joueurs distants invalides"""
	for player_id in remote_players_data.keys():
		if not remote_players.has(player_id) or not is_instance_valid(remote_players.get(player_id)):
			var data = remote_players_data[player_id]
			var player_name = data.get("playerName", "Joueur")
			print("[Multiplayer] Recréation du joueur distant: ", player_name)
			_create_remote_player(player_id, player_name)
			
			# Appliquer la dernière position connue
			if remote_players.has(player_id) and is_instance_valid(remote_players[player_id]):
				var pos_data = data.get("position", {})
				var pos = Vector2(pos_data.get("x", 0), pos_data.get("y", 0))
				var anim = data.get("animation", "idle")
				var flip_h = data.get("flipH", false)
				remote_players[player_id].update_state(pos, Vector2.ZERO, anim, flip_h)

func start_multiplayer(player: CharacterBody2D):
	local_player = player
	is_multiplayer_active = true
	
	print("[Multiplayer] Mode multijoueur activé pour: ", WebSocketClientPlatform.get_player_id())
	print("[Multiplayer] Room: ", WebSocketClientPlatform.get_room_id())
	
	# Recréer les joueurs distants si on a leurs données
	for player_id in remote_players_data.keys():
		if not remote_players.has(player_id) or not is_instance_valid(remote_players.get(player_id)):
			var data = remote_players_data[player_id]
			_create_remote_player(player_id, data.get("playerName", "Joueur"))
	
	# Supprimer les pièces déjà collectées
	await get_tree().process_frame
	_remove_already_collected_coins()

func stop_multiplayer():
	is_multiplayer_active = false
	local_player = null
	collected_coins.clear()
	collected_fruits.clear()
	destroyed_blocks.clear()
	all_collected_coins.clear()
	all_collected_fruits.clear()
	all_destroyed_blocks.clear()
	remote_players_data.clear()
	
	# Supprimer tous les joueurs distants
	for player_id in remote_players.keys():
		if remote_players[player_id] and is_instance_valid(remote_players[player_id]):
			remote_players[player_id].queue_free()
	remote_players.clear()
	
	print("[Multiplayer] Mode multijoueur désactivé")

func notify_coin_collected(coin_id: String):
	"""Appelé quand le joueur local collecte une pièce"""
	collected_coins.append(coin_id)
	all_collected_coins[coin_id] = true

func notify_fruit_collected(fruit_id: String):
	"""Appelé quand le joueur local collecte un fruit"""
	collected_fruits.append(fruit_id)
	all_collected_fruits[fruit_id] = true

func notify_block_destroyed(block_id: String):
	"""Appelé quand le joueur local détruit un bloc"""
	destroyed_blocks.append(block_id)
	all_destroyed_blocks[block_id] = true

func _remove_already_collected_coins():
	"""Supprime les éléments déjà collectés/détruits (après rechargement de scène)"""
	# Pièces
	var coins = get_tree().get_nodes_in_group("coins")
	for coin in coins:
		if coin.has_method("collect_by_remote") and all_collected_coins.has(coin.coin_id):
			coin.collect_by_remote()
			print("[Multiplayer] Pièce déjà collectée supprimée: ", coin.coin_id)
	
	# Fruits
	var fruits = get_tree().get_nodes_in_group("fruits")
	for fruit in fruits:
		if fruit.has_method("collect_by_remote") and all_collected_fruits.has(fruit.fruit_id):
			fruit.collect_by_remote()
			print("[Multiplayer] Fruit déjà collecté supprimé: ", fruit.fruit_id)
	
	# Blocs
	var blocks = get_tree().get_nodes_in_group("blocks")
	for block in blocks:
		if block.has_method("destroy_by_remote") and all_destroyed_blocks.has(block.block_id):
			block.destroy_by_remote()
			print("[Multiplayer] Bloc déjà détruit supprimé: ", block.block_id)

func sync_platforms():
	"""Fonction publique appelée après respawn - ne fait plus rien car pas de sync plateformes"""
	print("[Multiplayer] Joueur respawné")

func _send_local_player_update():
	if not local_player or not WebSocketClientPlatform.is_ws_connected():
		return
	
	var anim = local_player.get_node("AnimatedSprite2D").animation
	var flip_h = local_player.get_node("AnimatedSprite2D").flip_h
	var is_on_floor = local_player.is_on_floor()
	
	# Envoyer la position GLOBALE du joueur (pas la position locale)
	WebSocketClientPlatform.send_player_update_full(
		local_player.global_position,
		local_player.velocity,
		anim,
		flip_h,
		is_on_floor,
		collected_coins,
		collected_fruits,
		destroyed_blocks
	)
	
	# Vider les listes après envoi
	collected_coins.clear()
	collected_fruits.clear()
	destroyed_blocks.clear()

func _on_players_list(data: Dictionary):
	"""Reçu quand on rejoint une room - liste de tous les joueurs déjà présents"""
	if not is_multiplayer_active:
		return
	
	var players = data.get("players", [])
	var local_id = WebSocketClientPlatform.get_player_id()
	
	print("[Multiplayer] Liste des joueurs reçue: ", players.size(), " joueurs")
	
	# Créer un joueur distant pour chaque joueur sauf nous-même
	for player_data in players:
		var player_id = player_data.get("id", "")
		var player_name = player_data.get("name", "Joueur")
		
		# Ignorer notre propre ID
		if player_id == "" or player_id == local_id:
			continue
		
		# Créer le joueur distant s'il n'existe pas déjà
		if not remote_players.has(player_id):
			_create_remote_player(player_id, player_name)
			print("[Multiplayer] Joueur distant créé depuis la liste: ", player_name, " (", player_id, ")")
		
		# Initialiser remote_players_data pour comptage correct
		if not remote_players_data.has(player_id):
			remote_players_data[player_id] = {
				"playerId": player_id,
				"playerName": player_name,
				"position": {"x": 0, "y": 0},
				"velocity": {"x": 0, "y": 0},
				"animation": "idle",
				"flipH": false
			}

func _on_player_joined(data: Dictionary):
	# Ne rien faire si le mode multijoueur n'est pas actif (on est dans le lobby)
	if not is_multiplayer_active:
		return
	
	var player_id = data.get("playerId", "")
	var player_name = data.get("playerName", "Joueur")
	
	# Ne pas créer un joueur distant pour nous-même
	if player_id == "" or player_id == WebSocketClientPlatform.get_player_id():
		return
	
	_create_remote_player(player_id, player_name)

func _on_player_left(data: Dictionary):
	var player_id = data.get("playerId", "")
	
	if remote_players.has(player_id):
		remote_players[player_id].queue_free()
		remote_players.erase(player_id)
		print("[Multiplayer] Joueur distant supprimé: ", player_id)

func _on_player_move(data: Dictionary):
	"""Handler pour les messages /move - peut être un update joueur ou fin de partie"""
	# Ne rien faire si le mode multijoueur n'est pas actif
	if not is_multiplayer_active:
		print("[Multiplayer] player_move reçu mais multijoueur inactif")
		return
	
	var msg_type = data.get("type", "")
	var player_id = data.get("playerId", "")
	
	# Log périodique
	if Engine.get_frames_drawn() % 120 == 0:
		print("[Multiplayer] player_move reçu - type: ", msg_type, " playerId: ", player_id)
	
	# Vérifier si c'est un message de fin de partie
	if msg_type == "player_finish":
		_on_player_finish(data)
		return
	
	# Sinon, traiter comme un update de joueur normal
	_on_player_update(data)

func _on_player_update(data: Dictionary):
	# Ne rien faire si le mode multijoueur n'est pas actif
	if not is_multiplayer_active:
		return
	
	var player_id = data.get("playerId", "")
	var player_name = data.get("playerName", "Joueur")
	
	# Ignorer les updates sans player_id
	if player_id == "":
		return
	
	# Ignorer nos propres updates
	if player_id == WebSocketClientPlatform.get_player_id():
		return
	
	# Ignorer les messages qui n'ont pas de position valide (comme platform_sync mal routé)
	var pos_data = data.get("position", {})
	if pos_data.is_empty():
		print("[Multiplayer] Update sans position pour: ", player_name)
		return
	
	var pos = Vector2(pos_data.get("x", 0), pos_data.get("y", 0))
	
	# Log périodique pour déboguer
	if Engine.get_frames_drawn() % 120 == 0:
		print("[Multiplayer] Update reçu pour ", player_name, " (", player_id, ") à position ", pos)
	
	# Créer le joueur s'il n'existe pas
	if not remote_players.has(player_id):
		_create_remote_player(player_id, player_name)
		print("[Multiplayer] Joueur distant créé depuis update: ", player_name, " à position ", pos)
	
	if remote_players.has(player_id) and is_instance_valid(remote_players[player_id]):
		var vel_data = data.get("velocity", {})
		var vel = Vector2(vel_data.get("x", 0), vel_data.get("y", 0))
		var anim = data.get("animation", "idle")
		var flip_h = data.get("flipH", false)
		
		remote_players[player_id].update_state(pos, vel, anim, flip_h)
	else:
		print("[Multiplayer] ERREUR: Joueur distant invalide après création: ", player_id)
	
	# Sauvegarder les données pour recréer le joueur si nécessaire
	remote_players_data[player_id] = data
	
	# Traiter les pièces collectées par l'autre joueur
	var coins_collected = data.get("coinsCollected", [])
	for coin_id in coins_collected:
		_remove_coin_by_id(coin_id)
		all_collected_coins[coin_id] = true
	
	# Traiter les fruits collectés par l'autre joueur
	var fruits_collected = data.get("fruitsCollected", [])
	for fruit_id in fruits_collected:
		_remove_fruit_by_id(fruit_id)
		all_collected_fruits[fruit_id] = true
	
	# Traiter les blocs détruits par l'autre joueur
	var blocks_destroyed = data.get("blocksDestroyed", [])
	for block_id in blocks_destroyed:
		_remove_block_by_id(block_id)
		all_destroyed_blocks[block_id] = true

func _remove_coin_by_id(coin_id: String):
	"""Supprime une pièce par son ID"""
	var coins = get_tree().get_nodes_in_group("coins")
	for coin in coins:
		if coin.has_method("collect_by_remote") and coin.coin_id == coin_id:
			coin.collect_by_remote()
			print("[Multiplayer] Pièce collectée par autre joueur: ", coin_id)
			return

func _remove_fruit_by_id(fruit_id: String):
	"""Supprime un fruit par son ID"""
	var fruits = get_tree().get_nodes_in_group("fruits")
	for fruit in fruits:
		if fruit.has_method("collect_by_remote") and fruit.fruit_id == fruit_id:
			fruit.collect_by_remote()
			print("[Multiplayer] Fruit collecté par autre joueur: ", fruit_id)
			return

func _remove_block_by_id(block_id: String):
	"""Détruit un bloc par son ID"""
	var blocks = get_tree().get_nodes_in_group("blocks")
	for block in blocks:
		if block.has_method("destroy_by_remote") and block.block_id == block_id:
			block.destroy_by_remote()
			print("[Multiplayer] Bloc détruit par autre joueur: ", block_id)
			return

func _create_remote_player(player_id: String, player_name: String):
	# Vérifier si le joueur existe déjà ET est valide
	if remote_players.has(player_id) and is_instance_valid(remote_players[player_id]):
		return
	
	# Nettoyer l'ancienne référence si invalide
	if remote_players.has(player_id):
		remote_players.erase(player_id)
	
	# Charger la scène si pas déjà fait
	if REMOTE_PLAYER_SCENE == null:
		REMOTE_PLAYER_SCENE = load("res://scenes/remote_player.tscn")
	
	if REMOTE_PLAYER_SCENE == null:
		print("[Multiplayer] ERREUR: Impossible de charger remote_player.tscn")
		return
	
	var remote_player = REMOTE_PLAYER_SCENE.instantiate()
	remote_player.setup(player_id, player_name)
	
	# Utiliser la dernière position connue si disponible
	if remote_players_data.has(player_id):
		var data = remote_players_data[player_id]
		var pos_data = data.get("position", {})
		remote_player.position = Vector2(pos_data.get("x", 0), pos_data.get("y", 0))
	elif local_player and is_instance_valid(local_player):
		remote_player.position = local_player.position + Vector2(30, 0)
	
	# Ajouter à la scène immédiatement (pas de deferred car peut causer des problèmes)
	get_tree().current_scene.add_child(remote_player)
	remote_players[player_id] = remote_player
	
	print("[Multiplayer] Joueur distant créé et ajouté à la scène: ", player_name, " (", player_id, ") à position ", remote_player.position)

func _on_player_damaged(data: Dictionary):
	var player_id = data.get("playerId", "")
	
	if remote_players.has(player_id):
		remote_players[player_id].play_hurt()

func _on_player_died(data: Dictionary):
	var player_id = data.get("playerId", "")
	
	if remote_players.has(player_id):
		remote_players[player_id].play_died()

func _on_coin_collected(data: Dictionary):
	var coin_id = data.get("coinId", "")
	var player_id = data.get("playerId", "")
	
	# Ne pas traiter si c'est nous qui avons collecté
	if player_id == WebSocketClientPlatform.get_player_id():
		return
	
	# Trouver et supprimer la pièce
	var coins = get_tree().get_nodes_in_group("coins")
	for coin in coins:
		if coin.name == coin_id or str(coin.get_instance_id()) == coin_id:
			coin.queue_free()
			break

func _on_player_finish(data: Dictionary):
	"""Appelé quand un joueur distant termine le niveau"""
	var player_id = data.get("playerId", "")
	var player_name = data.get("playerName", "Joueur")
	var final_score = data.get("finalScore", 0)
	
	print("[Multiplayer] Joueur a fini: ", player_name, " avec ", final_score, " pièces")
	
	# Enregistrer que ce joueur a terminé
	register_player_finish(player_id, player_name, final_score)

func register_player_finish(player_id: String, player_name: String, score: int):
	"""Enregistre qu'un joueur a terminé (local ou distant)"""
	finished_players[player_id] = {
		"name": player_name,
		"score": score,
		"finished": true
	}
	
	# Émettre le signal
	player_finished.emit(player_id, player_name, score)
	
	print("[Multiplayer] Joueur enregistré comme terminé: ", player_name)

func get_finished_players() -> Dictionary:
	"""Retourne tous les joueurs avec leur statut"""
	var all_players = {}
	
	# Ajouter tous les joueurs connus (de remote_players_data)
	for pid in remote_players_data.keys():
		var pdata = remote_players_data[pid]
		all_players[pid] = {
			"name": pdata.get("playerName", "Joueur"),
			"score": 0,
			"finished": false
		}
	
	# Ajouter le joueur local
	var local_id = WebSocketClientPlatform.get_player_id()
	if not all_players.has(local_id):
		all_players[local_id] = {
			"name": WebSocketClientPlatform.player_name,
			"score": 0,
			"finished": false
		}
	
	# Mettre à jour avec les joueurs qui ont fini
	for pid in finished_players.keys():
		if all_players.has(pid):
			all_players[pid] = finished_players[pid]
		else:
			all_players[pid] = finished_players[pid]
	
	return all_players

func get_total_player_count() -> int:
	"""Retourne le nombre total de joueurs dans la partie"""
	# Compter: joueur local + joueurs distants
	return 1 + remote_players_data.size()
