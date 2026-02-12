extends Node

# Gestionnaire multijoueur Platform - Version ENet avec RPCs
# Remplace l'ancienne version basée sur WebSocket

var REMOTE_PLAYER_SCENE: PackedScene = null
const SYNC_INTERVAL = 0.05 # 20 fois par seconde

var remote_players: Dictionary = {} # peer_id -> RemotePlayer node
var remote_players_data: Dictionary = {} # peer_id -> dernières données
var local_player: CharacterBody2D = null
var sync_timer: float = 0.0
var is_multiplayer_active: bool = false
var collected_coins: Array = []
var collected_fruits: Array = []
var destroyed_blocks: Array = []
var all_collected_coins: Dictionary = {}
var all_collected_fruits: Dictionary = {}
var all_destroyed_blocks: Dictionary = {}
var game_start_time: float = 0.0
var player_scores: Dictionary = {}
var finished_players: Dictionary = {}

var mon_peer_id: int = 0

func _ready():
	if has_node("/root/Lobby"):
		Lobby.player_connected.connect(_on_player_connected)
		Lobby.player_disconnected.connect(_on_player_disconnected)
		Lobby.server_disconnected.connect(_on_server_disconnected)

func _process(delta: float) -> void:
	if not is_multiplayer_active or not local_player:
		return
	
	_check_remote_players_validity()
	
	sync_timer += delta
	if sync_timer >= SYNC_INTERVAL:
		sync_timer = 0.0
		_send_local_player_update()

func _check_remote_players_validity():
	for peer_id in remote_players_data.keys():
		if not remote_players.has(peer_id) or not is_instance_valid(remote_players.get(peer_id)):
			var data = remote_players_data[peer_id]
			var player_name = data.get("playerName", "Joueur")
			_create_remote_player(peer_id, player_name)
			
			if remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id]):
				var pos = data.get("position", Vector2.ZERO)
				var anim = data.get("animation", "idle")
				var flip_h = data.get("flipH", false)
				remote_players[peer_id].update_state(pos, Vector2.ZERO, anim, flip_h)

func start_multiplayer(player: CharacterBody2D):
	local_player = player
	is_multiplayer_active = true
	mon_peer_id = multiplayer.get_unique_id()
	
	if game_start_time == 0.0:
		game_start_time = Time.get_unix_time_from_system()
	
	print("[Multiplayer] Mode activé, mon ID: ", mon_peer_id)
	
	for peer_id in remote_players_data.keys():
		if not remote_players.has(peer_id) or not is_instance_valid(remote_players.get(peer_id)):
			var data = remote_players_data[peer_id]
			_create_remote_player(peer_id, data.get("playerName", "Joueur"))
	
	await get_tree().process_frame
	_remove_already_collected_items()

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
	
	for peer_id in remote_players.keys():
		if remote_players[peer_id] and is_instance_valid(remote_players[peer_id]):
			remote_players[peer_id].queue_free()
	remote_players.clear()

func sync_platforms():
	"""Stub pour compatibilité avec player.gd (pas de sync plateformes en ENet)"""
	pass

func notify_coin_collected(coin_id: String):
	collected_coins.append(coin_id)
	all_collected_coins[coin_id] = true

func notify_fruit_collected(fruit_id: String):
	collected_fruits.append(fruit_id)
	all_collected_fruits[fruit_id] = true

func notify_block_destroyed(block_id: String):
	destroyed_blocks.append(block_id)
	all_destroyed_blocks[block_id] = true

func _remove_already_collected_items():
	var coins = get_tree().get_nodes_in_group("coins")
	for coin in coins:
		if coin.has_method("collect_by_remote") and all_collected_coins.has(coin.coin_id):
			coin.collect_by_remote()
	
	var fruits = get_tree().get_nodes_in_group("fruits")
	for fruit in fruits:
		if fruit.has_method("collect_by_remote") and all_collected_fruits.has(fruit.fruit_id):
			fruit.collect_by_remote()
	
	var blocks = get_tree().get_nodes_in_group("blocks")
	for block in blocks:
		if block.has_method("destroy_by_remote") and all_destroyed_blocks.has(block.block_id):
			block.destroy_by_remote()

func _send_local_player_update():
	if not local_player or not multiplayer.has_multiplayer_peer():
		return
	
	var anim = local_player.get_node("AnimatedSprite2D").animation
	var flip_h = local_player.get_node("AnimatedSprite2D").flip_h
	var is_on_floor = local_player.is_on_floor()
	
	_sync_player_state.rpc(
		local_player.position,
		local_player.velocity,
		anim,
		flip_h,
		is_on_floor,
		collected_coins.duplicate(),
		collected_fruits.duplicate(),
		destroyed_blocks.duplicate()
	)
	
	collected_coins.clear()
	collected_fruits.clear()
	destroyed_blocks.clear()

# ==================== RPCs ====================

@rpc("any_peer", "unreliable")
func _sync_player_state(pos: Vector2, vel: Vector2, anim: String, flip_h: bool, is_on_floor: bool, coins: Array, fruits: Array, blocks: Array):
	var sender_id = multiplayer.get_remote_sender_id()
	
	if sender_id == mon_peer_id or pos == Vector2.ZERO:
		return
	
	if not remote_players.has(sender_id):
		_create_remote_player(sender_id, "Joueur")
	
	if remote_players.has(sender_id) and is_instance_valid(remote_players[sender_id]):
		remote_players[sender_id].update_state(pos, vel, anim, flip_h)
	
	remote_players_data[sender_id] = {
		"position": pos,
		"velocity": vel,
		"animation": anim,
		"flipH": flip_h,
		"isOnFloor": is_on_floor
	}
	
	for coin_id in coins:
		_remove_coin_by_id(coin_id)
		all_collected_coins[coin_id] = true
	
	for fruit_id in fruits:
		_remove_fruit_by_id(fruit_id)
		all_collected_fruits[fruit_id] = true
	
	for block_id in blocks:
		_remove_block_by_id(block_id)
		all_destroyed_blocks[block_id] = true

@rpc("any_peer", "reliable")
func _player_damaged(life: int, damage: int):
	var sender_id = multiplayer.get_remote_sender_id()
	if remote_players.has(sender_id):
		remote_players[sender_id].play_hurt()

@rpc("any_peer", "reliable")
func _player_died():
	var sender_id = multiplayer.get_remote_sender_id()
	if remote_players.has(sender_id):
		remote_players[sender_id].play_died()

@rpc("any_peer", "reliable")
func _player_finish(final_score: int, player_name: String):
	var sender_id = multiplayer.get_remote_sender_id()
	finished_players[sender_id] = {"name": player_name, "score": final_score}
	player_scores[sender_id] = {"name": player_name, "score": final_score}

# ==================== HELPERS ====================

func _remove_coin_by_id(coin_id: String):
	for coin in get_tree().get_nodes_in_group("coins"):
		if coin.has_method("collect_by_remote") and coin.coin_id == coin_id:
			coin.collect_by_remote()
			return

func _remove_fruit_by_id(fruit_id: String):
	for fruit in get_tree().get_nodes_in_group("fruits"):
		if fruit.has_method("collect_by_remote") and fruit.fruit_id == fruit_id:
			fruit.collect_by_remote()
			return

func _remove_block_by_id(block_id: String):
	for block in get_tree().get_nodes_in_group("blocks"):
		if block.has_method("destroy_by_remote") and block.block_id == block_id:
			block.destroy_by_remote()
			return

func _create_remote_player(peer_id: int, player_name: String):
	if remote_players.has(peer_id) and is_instance_valid(remote_players[peer_id]):
		return
	
	if remote_players.has(peer_id):
		remote_players.erase(peer_id)
	
	if REMOTE_PLAYER_SCENE == null:
		REMOTE_PLAYER_SCENE = load("res://scenes/remote_player.tscn")
	
	if REMOTE_PLAYER_SCENE == null:
		push_error("[Multiplayer] Impossible de charger remote_player.tscn")
		return
	
	var remote_player = REMOTE_PLAYER_SCENE.instantiate()
	remote_player.setup(str(peer_id), player_name)
	
	if remote_players_data.has(peer_id):
		remote_player.position = remote_players_data[peer_id].get("position", Vector2.ZERO)
	elif local_player and is_instance_valid(local_player):
		remote_player.position = local_player.position + Vector2(30, 0)
	
	get_tree().current_scene.call_deferred("add_child", remote_player)
	remote_players[peer_id] = remote_player

func _on_player_connected(peer_id: int, info: Dictionary):
	if not is_multiplayer_active or peer_id == mon_peer_id:
		return
	_create_remote_player(peer_id, info.get("name", "Joueur"))

func _on_player_disconnected(peer_id: int):
	if remote_players.has(peer_id):
		remote_players[peer_id].queue_free()
		remote_players.erase(peer_id)
		remote_players_data.erase(peer_id)

func _on_server_disconnected():
	stop_multiplayer()

# ==================== API PUBLIQUE ====================

func send_player_damaged(life: int, damage: int):
	if multiplayer.has_multiplayer_peer():
		_player_damaged.rpc(life, damage)

func send_player_died():
	if multiplayer.has_multiplayer_peer():
		_player_died.rpc()

func send_game_finish(final_score: int):
	if multiplayer.has_multiplayer_peer():
		var player_name = Lobby.player_info.get("name", "Joueur") if has_node("/root/Lobby") else "Joueur"
		_player_finish.rpc(final_score, player_name)

func get_all_player_scores() -> Dictionary:
	return finished_players.duplicate()

func get_finished_players_count() -> int:
	return finished_players.size()
