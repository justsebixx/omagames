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
var all_collected_coins: Dictionary = {}  # Toutes les pièces collectées (persiste)

func _ready():
	# Connecter les signaux WebSocket
	WebSocketClientPlatform.player_joined.connect(_on_player_joined)
	WebSocketClientPlatform.player_left.connect(_on_player_left)
	WebSocketClientPlatform.player_update.connect(_on_player_update)
	WebSocketClientPlatform.player_move.connect(_on_player_update)  # Alias pour /move
	WebSocketClientPlatform.player_damaged.connect(_on_player_damaged)
	WebSocketClientPlatform.player_died.connect(_on_player_died)
	WebSocketClientPlatform.coin_collected.connect(_on_coin_collected)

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
	all_collected_coins.clear()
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

func _remove_already_collected_coins():
	"""Supprime les pièces déjà collectées (après rechargement de scène)"""
	var coins = get_tree().get_nodes_in_group("coins")
	for coin in coins:
		if coin.has_method("collect_by_remote") and all_collected_coins.has(coin.coin_id):
			coin.collect_by_remote()
			print("[Multiplayer] Pièce déjà collectée supprimée: ", coin.coin_id)

func _send_local_player_update():
	if not local_player or not WebSocketClientPlatform.is_ws_connected():
		return
	
	var anim = local_player.get_node("AnimatedSprite2D").animation
	var flip_h = local_player.get_node("AnimatedSprite2D").flip_h
	var is_on_floor = local_player.is_on_floor()
	
	# Envoyer avec les pièces collectées
	WebSocketClientPlatform.send_player_update_with_coins(
		local_player.position,
		local_player.velocity,
		anim,
		flip_h,
		is_on_floor,
		collected_coins
	)
	
	# Vider la liste après envoi
	collected_coins.clear()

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
	
	print("[Multiplayer] Player update reçu de: ", player_name, " (", player_id, ")")
	
	# Créer le joueur s'il n'existe pas
	if not remote_players.has(player_id):
		_create_remote_player(player_id, player_name)
	
	if remote_players.has(player_id) and is_instance_valid(remote_players[player_id]):
		var pos_data = data.get("position", {})
		var vel_data = data.get("velocity", {})
		var pos = Vector2(pos_data.get("x", 0), pos_data.get("y", 0))
		var vel = Vector2(vel_data.get("x", 0), vel_data.get("y", 0))
		var anim = data.get("animation", "idle")
		var flip_h = data.get("flipH", false)
		
		remote_players[player_id].update_state(pos, vel, anim, flip_h)
	
	# Sauvegarder les données pour recréer le joueur si nécessaire
	remote_players_data[player_id] = data
	
	# Traiter les pièces collectées par l'autre joueur
	var coins_collected = data.get("coinsCollected", [])
	for coin_id in coins_collected:
		_remove_coin_by_id(coin_id)
		all_collected_coins[coin_id] = true

func _remove_coin_by_id(coin_id: String):
	"""Supprime une pièce par son ID"""
	var coins = get_tree().get_nodes_in_group("coins")
	for coin in coins:
		if coin.has_method("collect_by_remote") and coin.coin_id == coin_id:
			coin.collect_by_remote()
			print("[Multiplayer] Pièce collectée par autre joueur: ", coin_id)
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
