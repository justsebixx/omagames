extends Node

# Gestionnaire multijoueur Platform - Version ENet avec Relay via Lobby
# Communication via /root/Lobby (autoload) avec le serveur ENet

# Signal émis quand un nouveau joueur finit le niveau
signal player_finished(peer_id: int, player_name: String, score: int)

var REMOTE_PLAYER_SCENE: PackedScene = null
const SYNC_INTERVAL = 0.05  # 20 fois par seconde

var remote_players: Dictionary = {}  # peer_id -> RemotePlayer node
var remote_players_data: Dictionary = {}  # peer_id -> dernières données (persiste)
var local_player: CharacterBody2D = null
var sync_timer: float = 0.0
var is_multiplayer_active: bool = false
var collected_coins: Array = []  # Liste des pièces collectées à envoyer
var collected_fruits: Array = []  # Liste des fruits collectés à envoyer
var destroyed_blocks: Array = []  # Liste des blocs détruits à envoyer
var all_collected_coins: Dictionary = {}  # Toutes les pièces collectées (persiste)
var all_collected_fruits: Dictionary = {}  # Tous les fruits collectés (persiste)
var all_destroyed_blocks: Dictionary = {}  # Tous les blocs détruits (persiste)
var game_start_time: float = 0.0  # Temps de début de partie (pour sync animations)
var platform_anim_players: Array = []  # Cache des AnimationPlayer de plateformes
var platforms_initialized: bool = false  # Flag pour initialiser les plateformes une seule fois
var platform_nodes: Dictionary = {}  # Cache des nodes de plateformes (nom -> node)
var received_platform_positions: Dictionary = {}  # Positions reçues du serveur (nom -> position)
var platform_sync_timer: float = 0.0
const PLATFORM_SYNC_INTERVAL = 2.0  # Synchro des plateformes 1x/2secondes
var player_scores: Dictionary = {}  # peer_id -> {name, score}
var finished_players: Dictionary = {}  # Joueurs ayant fini le niveau

# ==================== ENet HELPERS ====================

func _send_game_state(data: Dictionary):
	"""Envoie l'état du jeu au serveur pour relay"""
	if is_multiplayer_active and Lobby.is_ws_connected():
		Lobby.relay_game_state.rpc_id(1, data)

func _send_game_event(event_type: String, data: Dictionary):
	"""Envoie un événement de jeu au serveur pour relay"""
	if is_multiplayer_active and Lobby.is_ws_connected():
		Lobby.relay_game_event.rpc_id(1, event_type, data)

func _ready():
	# Connecter les signaux Lobby ENet
	Lobby.game_state_received.connect(_on_game_state_received)
	Lobby.game_event_received.connect(_on_game_event_received)
	Lobby.player_connected.connect(_on_player_connected)
	Lobby.player_disconnected.connect(_on_player_disconnected)

# ==================== HANDLERS SIGNAUX LOBBY ====================

func _on_game_state_received(data: Dictionary):
	"""Reçoit l'état d'un joueur depuis le serveur"""
	var peer_id = data.get("sender_id", 0)  # Le serveur envoie "sender_id"
	if peer_id == Lobby.get_my_id():
		return # Ignorer nos propres données
	
	# Traiter comme un player_update
	_handle_player_update(peer_id, data)

func _on_game_event_received(event_type: String, data: Dictionary):
	"""Reçoit un événement de jeu depuis le serveur"""
	match event_type:
		"platform_positions":
			_on_platform_positions_received(data.get("platforms", []))
		"coin_collected":
			_handle_coin_collected(data)
		"fruit_collected":
			_handle_fruit_collected(data)
		"block_destroyed":
			_handle_block_destroyed(data)
		"player_damaged":
			_handle_player_damaged(data)
		"player_died":
			_handle_player_died(data)
		"game_finish":
			_handle_player_finish(data)
		_:
			print("[MultiplayerManager] Événement non géré: ", event_type)

func _on_player_connected(peer_id: int, player_info: Dictionary):
	"""Un joueur s'est connecté"""
	print("[MultiplayerManager] Joueur connecté: ", peer_id, " - ", player_info.get("name", "?"))

func _on_player_disconnected(peer_id: int):
	"""Un joueur s'est déconnecté"""
	print("[MultiplayerManager] Joueur déconnecté: ", peer_id)
	_remove_remote_player(peer_id)

func get_synced_time() -> float:
	"""Retourne le temps écoulé depuis le début de la partie (synchronisé)"""
	if game_start_time == 0.0:
		return 0.0
	return Time.get_unix_time_from_system() - game_start_time

func _process(delta: float) -> void:
	if not is_multiplayer_active or not local_player:
		return
	
	# Vérifier que les joueurs distants sont toujours valides
	_check_remote_players_validity()
	
	# Initialiser le cache des plateformes si nécessaire
	if not platforms_initialized:
		_init_platform_cache()
	
	# Les clients non-hôte appliquent les positions des plateformes reçues
	if not Lobby.is_host():
		_apply_received_platform_positions()
	
	# Envoyer la position du joueur local régulièrement
	sync_timer += delta
	if sync_timer >= SYNC_INTERVAL:
		sync_timer = 0.0
		_send_local_player_update()
	
	# Plateformes désactivées : chaque client gère ses animations localement
	# Plus besoin d'envoyer les positions des plateformes via le réseau

func _check_remote_players_validity():
	"""Vérifie et recrée les joueurs distants invalides"""
	for player_id in remote_players_data.keys():
		if not remote_players.has(player_id) or not is_instance_valid(remote_players.get(player_id)):
			var data = remote_players_data[player_id]
			var player_name = data.get("playerName", "Joueur")
			var skin_id = data.get("skinId", "default")
			print("[Multiplayer] Recréation du joueur distant: ", player_name)
			_create_remote_player(player_id, player_name, skin_id)
			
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
	
	# Nettoyer les scores des parties précédentes
	finished_players.clear()
	player_scores.clear()
	print("[Multiplayer] Scores des parties précédentes nettoyés")
	
	# Définir le temps de début de partie si pas encore fait
	if game_start_time == 0.0:
		game_start_time = Time.get_unix_time_from_system()
	
	print("[Multiplayer] Mode multijoueur activé pour: ", Lobby.get_my_id())
	print("[Multiplayer] Room: ", Lobby.current_room)
	
	# Recréer les joueurs distants si on a leurs données
	for peer_id in remote_players_data.keys():
		if not remote_players.has(peer_id) or not is_instance_valid(remote_players.get(peer_id)):
			var data = remote_players_data[peer_id]
			_create_remote_player(peer_id, data.get("name", "Joueur"), data.get("skin_id", "bleu"))
	
	# Supprimer les pièces déjà collectées et synchroniser les animations
	await get_tree().process_frame
	_remove_already_collected_coins()
	_sync_platform_animations()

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
	finished_players.clear()
	player_scores.clear()
	
	# Supprimer tous les joueurs distants
	for player_id in remote_players.keys():
		if remote_players[player_id] and is_instance_valid(remote_players[player_id]):
			remote_players[player_id].queue_free()
	remote_players.clear()
	
	print("[Multiplayer] Mode multijoueur désactivé")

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
	"""Fonction publique pour resynchroniser les plateformes (appelée après respawn)"""
	# Réinitialiser le cache pour forcer une nouvelle recherche
	platforms_initialized = false
	platform_anim_players.clear()
	platform_nodes.clear()

func _init_platform_cache():
	"""Initialise le cache des plateformes"""
	if platforms_initialized:
		return
	
	platform_anim_players.clear()
	platform_nodes.clear()
	
	# Trouver le node Platforms
	var platforms_parent = get_tree().current_scene.get_node_or_null("Platforms")
	if platforms_parent:
		for child in platforms_parent.get_children():
			if child is AnimatableBody2D:
				platform_nodes[child.name] = child
				# Chercher l'AnimationPlayer
				var anim_player = child.get_node_or_null("AnimationPlayer")
				if anim_player:
					platform_anim_players.append(anim_player)
	
	platforms_initialized = true
	print("[Multiplayer] Cache plateformes initialisé: ", platform_nodes.size(), " plateformes, isHost=", Lobby.is_host())
	
	# Ne PAS arrêter les animations - on laisse jouer jusqu'à recevoir les positions du serveur

func _send_platform_positions():
	"""Envoie les positions des plateformes au serveur (appelé par l'hôte)"""
	if not Lobby.is_host():
		return
	
	var platforms_data: Array = []
	for platform_name in platform_nodes.keys():
		var platform = platform_nodes[platform_name]
		if is_instance_valid(platform):
			platforms_data.append({
				"name": platform_name,
				"x": platform.global_position.x,
				"y": platform.global_position.y
			})
	
	if platforms_data.size() > 0:
		_send_game_event("platform_positions", {"platforms": platforms_data})

func _apply_received_platform_positions():
	"""Applique les positions des plateformes reçues du serveur (clients non-hôte)"""
	# Ne rien faire si on n'a pas encore reçu de positions
	if received_platform_positions.is_empty():
		return
	
	for platform_name in received_platform_positions.keys():
		if platform_nodes.has(platform_name):
			var platform = platform_nodes[platform_name]
			if is_instance_valid(platform):
				var target_pos = received_platform_positions[platform_name]
				platform.global_position = target_pos
				
				# Arrêter l'animation locale car on utilise les positions du serveur
				var anim_player = platform.get_node_or_null("AnimationPlayer")
				if anim_player and anim_player.is_playing():
					anim_player.stop()

func _on_platform_positions_received(platforms: Array):
	"""Appelé quand on reçoit les positions des plateformes de l'hôte"""
	for platform_data in platforms:
		var platform_name = platform_data.get("name", "")
		var x = platform_data.get("x", 0.0)
		var y = platform_data.get("y", 0.0)
		received_platform_positions[platform_name] = Vector2(x, y)

func _sync_platforms_continuous():
	"""Déprécié - Gardé pour compatibilité"""
	pass

func _sync_platform_animations():
	"""Synchronise les animations des plateformes (appelé une fois au démarrage)"""
	_init_platform_cache()
	print("[Multiplayer] Synchronisation initiale des plateformes")

func _find_all_animation_players(node: Node) -> Array:
	"""Trouve tous les AnimationPlayer dans l'arbre de scène"""
	var result = []
	
	if node is AnimationPlayer:
		result.append(node)
	
	for child in node.get_children():
		result.append_array(_find_all_animation_players(child))
	
	return result

func _send_local_player_update():
	if not local_player or not Lobby.is_ws_connected():
		return
	
	var anim = local_player.get_node("AnimatedSprite2D").animation
	var flip_h = local_player.get_node("AnimatedSprite2D").flip_h
	var is_on_floor = local_player.is_on_floor()
	
	# Envoyer via ENet relay
	var player_data = {
		"peer_id": Lobby.get_my_id(),
		"name": Lobby.player_info.get("name", "Joueur"),
		"skin_id": Lobby.player_info.get("skin_id", "bleu"),
		"position": {"x": local_player.position.x, "y": local_player.position.y},
		"velocity": {"x": local_player.velocity.x, "y": local_player.velocity.y},
		"animation": anim,
		"flipH": flip_h,
		"isOnFloor": is_on_floor,
		"coins": collected_coins.duplicate(),
		"fruits": collected_fruits.duplicate(),
		"blocks": destroyed_blocks.duplicate()
	}
	
	_send_game_state(player_data)
	
	# Vider les listes après envoi
	collected_coins.clear()
	collected_fruits.clear()
	destroyed_blocks.clear()

func _send_platform_sync():
	"""Envoie séparément les positions des plateformes (hôte seulement)"""
	if not local_player or not Lobby.is_ws_connected():
		return
	
	# Récupérer les positions des plateformes
	var platforms_data: Array = []
	for platform_name in platform_nodes.keys():
		var platform = platform_nodes[platform_name]
		if is_instance_valid(platform):
			platforms_data.append({
				"name": platform_name,
				"x": platform.global_position.x,
				"y": platform.global_position.y
			})
	
	# Envoyer uniquement si on a des plateformes
	if platforms_data.size() > 0:
		_send_game_event("platform_positions", {"platforms": platforms_data})

# ==================== HANDLERS DE MISE À JOUR JOUEURS ====================

func _handle_player_update(peer_id: int, data: Dictionary):
	"""Traite les mises à jour d'un joueur (ENet)"""
	if not is_multiplayer_active or peer_id == Lobby.get_my_id():
		return
	
	# Créer le joueur distant s'il n'existe pas
	if not remote_players.has(peer_id):
		var player_name = data.get("name", "Joueur")
		var skin_id = data.get("skin_id", "bleu")
		_create_remote_player(peer_id, player_name, skin_id)
	
	# Mettre à jour les données persistées
	remote_players_data[peer_id] = data
	
	# Extraire les infos de position
	var pos_data = data.get("position", {})
	var vel_data = data.get("velocity", {})
	var pos = Vector2(pos_data.get("x", 0), pos_data.get("y", 0))
	var vel = Vector2(vel_data.get("x", 0), vel_data.get("y", 0))
	var anim = data.get("animation", "idle")
	var flip_h = data.get("flipH", false)
	
	# Mettre à jour le joueur distant
	if remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id]):
		remote_players[peer_id].update_state(pos, vel, anim, flip_h)
	
	# Traiter les collectibles
	_handle_collectibles(data)

func _handle_collectibles(data: Dictionary):
	"""Traite les pièces/fruits/blocs collectés"""
	var coins = data.get("coins", [])
	var fruits = data.get("fruits", [])
	var blocks = data.get("blocks", [])
	
	for coin_name in coins:
		if not all_collected_coins.has(coin_name):
			all_collected_coins[coin_name] = true
			_hide_coin(coin_name)
	
	for fruit_name in fruits:
		if not all_collected_fruits.has(fruit_name):
			all_collected_fruits[fruit_name] = true
			_hide_fruit(fruit_name)
	
	for block_name in blocks:
		if not all_destroyed_blocks.has(block_name):
			all_destroyed_blocks[block_name] = true
			_destroy_block(block_name)

func _handle_coin_collected(data: Dictionary):
	"""Un joueur a collecté une pièce"""
	var coin_name = data.get("name", "")
	if coin_name != "" and not all_collected_coins.has(coin_name):
		all_collected_coins[coin_name] = true
		_hide_coin(coin_name)

func _handle_fruit_collected(data: Dictionary):
	"""Un joueur a collecté un fruit"""
	var fruit_name = data.get("name", "")
	if fruit_name != "" and not all_collected_fruits.has(fruit_name):
		all_collected_fruits[fruit_name] = true
		_hide_fruit(fruit_name)

func _handle_block_destroyed(data: Dictionary):
	"""Un joueur a détruit un bloc"""
	var block_name = data.get("name", "")
	if block_name != "" and not all_destroyed_blocks.has(block_name):
		all_destroyed_blocks[block_name] = true
		_destroy_block(block_name)

func _handle_player_damaged(data: Dictionary):
	"""Un joueur a été blessé"""
	var peer_id = data.get("peer_id", 0)
	print("[MultiplayerManager] Joueur ", peer_id, " endommagé")

func _handle_player_died(data: Dictionary):
	"""Un joueur est mort"""
	var peer_id = data.get("peer_id", 0)
	print("[MultiplayerManager] Joueur ", peer_id, " est mort")

func _handle_player_finish(data: Dictionary):
	"""Un joueur a fini le niveau"""
	var peer_id = data.get("peer_id", 0)
	var player_name = data.get("name", "Joueur")
	var score = data.get("score", 0)
	
	finished_players[peer_id] = {
		"name": player_name,
		"score": score,
		"time": Time.get_unix_time_from_system()
	}
	
	player_scores[peer_id] = {"name": player_name, "score": score}
	print("[MultiplayerManager] ", player_name, " a fini avec ", score, " points")
	
	# Émettre le signal pour que les écrans de finish puissent se mettre à jour
	player_finished.emit(peer_id, player_name, score)

# ==================== ANCIENS HANDLERS WEBSOCKET (À SUPPRIMER) ====================

func _on_player_joined(data: Dictionary):
	pass # Déprécié

func _on_player_left(data: Dictionary):
	pass # Déprécié

func _on_player_move(data: Dictionary):
	pass # Déprécié

func _on_player_update(data: Dictionary):
	pass # Déprécié

func _on_player_damaged(data: Dictionary):
	pass # Déprécié

func _on_player_died(data: Dictionary):
	pass # Déprécié

func _on_coin_collected(data: Dictionary):
	pass # Déprécié

func _on_player_finish(data: Dictionary):
	pass # Déprécié

# ==================== GESTION DES JOUEURS DISTANTS ====================

func _create_remote_player(peer_id: int, player_name: String, skin_id: String):
	"""Crée un joueur distant dans la scène"""
	if REMOTE_PLAYER_SCENE == null:
		REMOTE_PLAYER_SCENE = load("res://scenes/remote_player.tscn")
	
	var remote_player = REMOTE_PLAYER_SCENE.instantiate()
	remote_player.name = "RemotePlayer_" + str(peer_id)
	remote_player.peer_id = peer_id
	remote_player.player_name = player_name
	remote_player.skin_id = skin_id
	
	if get_tree().current_scene:
		get_tree().current_scene.add_child(remote_player)
		remote_players[peer_id] = remote_player
		print("[MultiplayerManager] Joueur distant créé: ", player_name, " (", peer_id, ")")

func _remove_remote_player(peer_id: int):
	"""Supprime un joueur distant"""
	if remote_players.has(peer_id):
		var player = remote_players[peer_id]
		if is_instance_valid(player):
			player.queue_free()
		remote_players.erase(peer_id)
		remote_players_data.erase(peer_id)
		print("[MultiplayerManager] Joueur distant supprimé: ", peer_id)

# ==================== HELPERS COLLECTIBLES ====================

func _hide_coin(coin_name: String):
	"""Cache une pièce par son nom"""
	var coins = get_tree().get_nodes_in_group("coins")
	for coin in coins:
		if coin.name == coin_name:
			if coin.has_method("collect_by_remote"):
				coin.collect_by_remote()
			else:
				coin.visible = false
			return

func _hide_fruit(fruit_name: String):
	"""Cache un fruit par son nom"""
	var fruits = get_tree().get_nodes_in_group("fruits")
	for fruit in fruits:
		if fruit.name == fruit_name:
			if fruit.has_method("collect_by_remote"):
				fruit.collect_by_remote()
			else:
				fruit.visible = false
			return

func _destroy_block(block_name: String):
	"""Détruit un bloc par son nom"""
	var blocks = get_tree().get_nodes_in_group("blocks")
	for block in blocks:
		if block.name == block_name:
			if block.has_method("destroy_by_remote"):
				block.destroy_by_remote()
			else:
				block.queue_free()
			return

# ==================== MÉTHODES PUBLIQUES POUR LES SCRIPTS DE JEU ====================

func notify_coin_collected(coin_name: String):
	"""Appelé par coin.gd quand le joueur local collecte une pièce"""
	collected_coins.append(coin_name)
	all_collected_coins[coin_name] = true

func notify_fruit_collected(fruit_name: String):
	"""Appelé par fruit_vie.gd quand le joueur local collecte un fruit"""
	collected_fruits.append(fruit_name)
	all_collected_fruits[fruit_name] = true

func notify_block_destroyed(block_name: String):
	"""Appelé par supressionbloc.gd quand le joueur local détruit un bloc"""
	destroyed_blocks.append(block_name)
	all_destroyed_blocks[block_name] = true

func notify_player_damaged():
	"""Appelé par player.gd quand le joueur local est endommagé"""
	_send_game_event("player_damaged", {"peer_id": Lobby.get_my_id()})

func notify_player_died():
	"""Appelé par player.gd quand le joueur local meurt"""
	_send_game_event("player_died", {"peer_id": Lobby.get_my_id()})

func notify_game_finish(player_name: String, score: int):
	"""Appelé par finish_zone.gd quand le joueur finit"""
	_send_game_event("game_finish", {
		"peer_id": Lobby.get_my_id(),
		"name": player_name,
		"score": score
	})

func get_all_player_scores() -> Dictionary:
	"""Retourne les scores de tous les joueurs"""
	return finished_players.duplicate()

func get_finished_players_count() -> int:
	"""Retourne le nombre de joueurs ayant terminé"""
	return finished_players.size()
