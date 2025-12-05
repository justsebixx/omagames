extends Node

# Gestionnaire multijoueur - Gère la synchronisation des joueurs distants

var REMOTE_PLAYER_SCENE: PackedScene = null
const SYNC_INTERVAL = 0.05  # 20 fois par seconde
const PLATFORM_LERP_SPEED = 15.0  # Vitesse d'interpolation des plateformes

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
var game_start_time: float = 0.0  # Temps de début de partie (pour sync animations)
var elapsed_game_time: float = 0.0  # Temps écoulé depuis le début (accumulé)
var platform_anim_players: Array = []  # Cache des AnimationPlayer de plateformes
var platforms_initialized: bool = false  # Flag pour initialiser les plateformes une seule fois
var platform_nodes: Dictionary = {}  # Cache des nodes de plateformes (nom -> node)
var received_platform_positions: Dictionary = {}  # Positions cibles reçues du serveur
var current_platform_positions: Dictionary = {}  # Positions actuelles pour interpolation
var platform_sync_timer: float = 0.0
const PLATFORM_SYNC_INTERVAL = 0.05  # Synchro des plateformes 20x/seconde
var player_scores: Dictionary = {}  # player_id -> {name, score}
var finished_players: Dictionary = {}  # Joueurs ayant fini le niveau

func _ready():
	# Connecter les signaux WebSocket
	WebSocketClientPlatform.player_joined.connect(_on_player_joined)
	WebSocketClientPlatform.player_left.connect(_on_player_left)
	WebSocketClientPlatform.player_update.connect(_on_player_update)
	WebSocketClientPlatform.player_move.connect(_on_player_move)  # Handler séparé pour /move
	WebSocketClientPlatform.player_damaged.connect(_on_player_damaged)
	WebSocketClientPlatform.player_died.connect(_on_player_died)
	WebSocketClientPlatform.coin_collected.connect(_on_coin_collected)
	WebSocketClientPlatform.game_finish.connect(_on_player_finish)
	WebSocketClientPlatform.platform_sync.connect(_on_platform_sync)  # Sync plateformes directe

func get_synced_time() -> float:
	"""Retourne le temps écoulé depuis le début de la partie (synchronisé)"""
	return elapsed_game_time

func _process(delta: float) -> void:
	if not is_multiplayer_active or not local_player:
		return
	
	# Accumuler le temps de jeu
	elapsed_game_time += delta
	
	# Vérifier que les joueurs distants sont toujours valides
	_check_remote_players_validity()
	
	# Initialiser le cache des plateformes si nécessaire
	if not platforms_initialized:
		_init_platform_cache()
	
	# Synchroniser les animations par le temps Unix (même sur tous les clients)
	_sync_platforms_by_unix_time()
	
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
	
	# Définir le temps de début de partie si pas encore fait
	if game_start_time == 0.0:
		game_start_time = Time.get_unix_time_from_system()
	
	print("[Multiplayer] Mode multijoueur activé pour: ", WebSocketClientPlatform.get_player_id())
	print("[Multiplayer] Room: ", WebSocketClientPlatform.get_room_id())
	
	# Recréer les joueurs distants si on a leurs données
	for player_id in remote_players_data.keys():
		if not remote_players.has(player_id) or not is_instance_valid(remote_players.get(player_id)):
			var data = remote_players_data[player_id]
			_create_remote_player(player_id, data.get("playerName", "Joueur"))
	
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
	
	# Réinitialiser le temps de jeu
	game_start_time = 0.0
	elapsed_game_time = 0.0
	
	# Réinitialiser le cache des plateformes
	platforms_initialized = false
	platform_anim_players.clear()
	platform_nodes.clear()
	received_platform_positions.clear()
	current_platform_positions.clear()
	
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
	"""Fonction publique pour resynchroniser les plateformes (appelée après respawn)"""
	# Réinitialiser le cache pour forcer une nouvelle recherche
	platforms_initialized = false
	platform_anim_players.clear()
	platform_nodes.clear()
	
	# Réinitialiser le cache immédiatement
	_init_platform_cache()
	
	# Les animations seront synchronisées par le temps Unix dans _process
	print("[Multiplayer] Plateformes resynchronisées après respawn")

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
					# Activer le processing pour pouvoir contrôler l'animation
					anim_player.set_process(true)
					anim_player.set_physics_process(true)
	
	platforms_initialized = true
	print("[Multiplayer] Cache plateformes initialisé: ", platform_nodes.size(), " plateformes - sync par temps Unix")

func _send_platform_positions():
	"""Envoie les positions des plateformes au serveur (appelé par l'hôte)"""
	if not WebSocketClientPlatform.is_host:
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
		WebSocketClientPlatform.send_platform_positions(platforms_data)

func _disable_platform_animation(platform: Node):
	"""Désactive complètement l'animation d'une plateforme"""
	var anim_player = platform.get_node_or_null("AnimationPlayer")
	if anim_player:
		anim_player.stop()
		anim_player.autoplay = ""
		anim_player.set_process(false)
		anim_player.set_physics_process(false)

func _apply_received_platform_positions():
	"""Applique les positions des plateformes avec interpolation fluide (clients non-hôte)"""
	# Ne rien faire si on n'a pas encore reçu de positions
	if received_platform_positions.is_empty():
		return
	
	# Vérifier que le cache est initialisé
	if not platforms_initialized:
		_init_platform_cache()
	
	var delta = get_process_delta_time()
	
	for platform_name in received_platform_positions.keys():
		if platform_nodes.has(platform_name):
			var platform = platform_nodes[platform_name]
			if is_instance_valid(platform):
				var target_pos = received_platform_positions[platform_name]
				
				# Interpolation fluide vers la position cible
				platform.global_position = platform.global_position.lerp(target_pos, delta * PLATFORM_LERP_SPEED)

func _on_platform_positions_received(platforms: Array):
	"""Appelé quand on reçoit les positions des plateformes de l'hôte"""
	# Initialiser le cache si pas encore fait
	if not platforms_initialized:
		_init_platform_cache()
	
	for platform_data in platforms:
		var platform_name = str(platform_data.get("name", ""))
		var x = float(platform_data.get("x", 0.0))
		var y = float(platform_data.get("y", 0.0))
		received_platform_positions[platform_name] = Vector2(x, y)
	
	# Debug: afficher que les positions sont reçues (une fois de temps en temps)
	if Engine.get_frames_drawn() % 60 == 0:
		print("[Multiplayer] Reçu positions de ", platforms.size(), " plateformes")

func _on_platform_sync(data: Dictionary):
	"""Handler pour les messages platform_sync reçus directement"""
	var platforms = data.get("platforms", [])
	if platforms.size() > 0:
		_on_platform_positions_received(platforms)

func _sync_platforms_by_unix_time():
	"""Synchronise les animations des plateformes en utilisant le temps Unix (même sur tous les clients)"""
	if platform_anim_players.is_empty():
		return
	
	# Utiliser le temps Unix qui est synchronisé entre tous les ordinateurs
	var unix_time = Time.get_unix_time_from_system()
	
	for anim_player in platform_anim_players:
		if is_instance_valid(anim_player) and anim_player.has_animation("move"):
			var anim = anim_player.get_animation("move")
			var anim_length = anim.length
			if anim_length > 0:
				# Calculer la position dans l'animation basée sur le temps Unix
				var anim_position = fmod(unix_time, anim_length)
				
				# Forcer l'animation à cette position
				if not anim_player.is_playing():
					anim_player.play("move")
				anim_player.seek(anim_position, true)

func _sync_platform_animations():
	"""Appelé au démarrage - initialise les animations synchronisées"""
	_init_platform_cache()
	print("[Multiplayer] Animations synchronisées par temps Unix")

func _find_all_animation_players(node: Node) -> Array:
	"""Trouve tous les AnimationPlayer dans l'arbre de scène"""
	var result = []
	
	if node is AnimationPlayer:
		result.append(node)
	
	for child in node.get_children():
		result.append_array(_find_all_animation_players(child))
	
	return result

func _send_local_player_update():
	if not local_player or not WebSocketClientPlatform.is_ws_connected():
		return
	
	var anim = local_player.get_node("AnimatedSprite2D").animation
	var flip_h = local_player.get_node("AnimatedSprite2D").flip_h
	var is_on_floor = local_player.is_on_floor()
	
	# Récupérer les positions des plateformes si on est l'hôte
	var platforms_data: Array = []
	if WebSocketClientPlatform.is_host:
		for platform_name in platform_nodes.keys():
			var platform = platform_nodes[platform_name]
			if is_instance_valid(platform):
				platforms_data.append({
					"name": str(platform_name),
					"x": platform.global_position.x,
					"y": platform.global_position.y
				})
	
	# Envoyer avec les pièces, fruits, blocs et plateformes
	WebSocketClientPlatform.send_player_update_with_platforms(
		local_player.position,
		local_player.velocity,
		anim,
		flip_h,
		is_on_floor,
		collected_coins,
		collected_fruits,
		destroyed_blocks,
		platforms_data,
		elapsed_game_time  # Envoyer le temps de jeu pour sync
	)
	
	# L'hôte envoie aussi un message séparé pour les plateformes (backup)
	if WebSocketClientPlatform.is_host and platforms_data.size() > 0:
		WebSocketClientPlatform.send_platform_positions(platforms_data)
	
	# Vider les listes après envoi
	collected_coins.clear()
	collected_fruits.clear()
	destroyed_blocks.clear()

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
	"""Handler pour les messages /move - peut être un update joueur, sync de plateformes, ou fin de partie"""
	# Ne rien faire si le mode multijoueur n'est pas actif
	if not is_multiplayer_active:
		return
	
	var msg_type = data.get("type", "")
	
	# Vérifier si c'est un message de sync de plateformes
	if msg_type == "platform_sync":
		var platforms = data.get("platforms", [])
		if platforms.size() > 0:
			_on_platform_positions_received(platforms)
		return
	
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
		return
	
	var pos = Vector2(pos_data.get("x", 0), pos_data.get("y", 0))
	
	# Ignorer les positions à (0, 0) qui sont probablement invalides
	if pos == Vector2.ZERO:
		return
	
	# Créer le joueur s'il n'existe pas
	if not remote_players.has(player_id):
		_create_remote_player(player_id, player_name)
	
	if remote_players.has(player_id) and is_instance_valid(remote_players[player_id]):
		var vel_data = data.get("velocity", {})
		var vel = Vector2(vel_data.get("x", 0), vel_data.get("y", 0))
		var anim = data.get("animation", "idle")
		var flip_h = data.get("flipH", false)
		
		remote_players[player_id].update_state(pos, vel, anim, flip_h)
	
	# Sauvegarder les données pour recréer le joueur si nécessaire
	remote_players_data[player_id] = data
	
	# Synchroniser le temps de jeu avec l'hôte (si on n'est pas l'hôte)
	if not WebSocketClientPlatform.is_host:
		var host_game_time = data.get("gameTime", 0.0)
		if host_game_time > 0.0:
			# Synchroniser notre temps avec celui de l'hôte
			elapsed_game_time = host_game_time
	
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
	
	# Traiter les positions des plateformes (envoyées par l'hôte) - pas nécessaire avec sync temps
	var platforms = data.get("platforms", [])
	if platforms.size() > 0:
		_on_platform_positions_received(platforms)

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
	
	# Ajouter à la scène de manière différée pour éviter les erreurs
	get_tree().current_scene.call_deferred("add_child", remote_player)
	remote_players[player_id] = remote_player
	
	print("[Multiplayer] Joueur distant créé: ", player_name, " (", player_id, ")")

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
	"""Appelé quand un joueur termine le niveau"""
	var player_id = data.get("playerId", "")
	var player_name = data.get("playerName", "Joueur")
	var final_score = data.get("finalScore", 0)
	
	print("[Multiplayer] Joueur a fini: ", player_name, " avec ", final_score, " pièces")
	
	# Enregistrer le score du joueur
	finished_players[player_id] = {
		"name": player_name,
		"score": final_score
	}
	
	# Mettre à jour aussi dans player_scores
	player_scores[player_id] = {
		"name": player_name,
		"score": final_score
	}

func get_all_player_scores() -> Dictionary:
	"""Retourne les scores de tous les joueurs"""
	return finished_players.duplicate()

func get_finished_players_count() -> int:
	"""Retourne le nombre de joueurs ayant terminé"""
	return finished_players.size()
