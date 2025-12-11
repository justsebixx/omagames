extends Node

signal player_moved
signal game_state_updated
signal player_joined
signal player_left_game
signal game_ended
signal items_synced
signal item_was_collected

var ws_client = null
var redis_client = null
var mon_player_id: String = ""
var est_en_ligne: bool = false
var autres_joueurs: Dictionary = {}

func initialiser(is_online: bool):
	est_en_ligne = is_online
	autres_joueurs.clear()
	
	if est_en_ligne:
		redis_client = get_node("/root/RedisClient")
		ws_client = get_node("/root/WebSocketClient")
		mon_player_id = redis_client.session_id_actuel if redis_client.session_id_actuel else Global.user_id
		
		ws_client.player_move.connect(_on_ws_player_move)
		ws_client.game_state.connect(_on_ws_game_state)
		ws_client.player_left.connect(_on_ws_player_left)
		ws_client.game_end.connect(_on_ws_game_end)
		ws_client.items_state.connect(_on_ws_items_state)
		ws_client.item_collected.connect(_on_ws_item_collected)

func async_connect():
	if not est_en_ligne:
		return
	
	await ws_client.connect_to_server()
	if ws_client.connected:
		ws_client.join_room(Global.current_room_id, redis_client.session_id_actuel, mon_player_id, Global.username)

func envoyer_etat_jeu(serpent: Array, direction: Vector2, score: int, nourriture_pos: Vector2 = Vector2(-1, -1)):
	if not ws_client or Global.current_room_id == "":
		return
	
	var snake_array = []
	for pos in serpent:
		snake_array.append([int(pos.x), int(pos.y)])
	
	var data = {
		"playerId": mon_player_id,
		"playerName": Global.username,
		"snake": snake_array,
		"direction": [int(direction.x), int(direction.y)],
		"score": score
	}
	
	if Global.is_host and nourriture_pos.x >= 0:
		data["food"] = [int(nourriture_pos.x), int(nourriture_pos.y)]
	
	ws_client.send_game_state(data)

func envoyer_mouvement(serpent: Array, direction: Vector2, score: int):
	if not ws_client or Global.current_room_id == "":
		return
	
	var snake_array = []
	for pos in serpent:
		snake_array.append([int(pos.x), int(pos.y)])
	
	ws_client.send_move(snake_array, [int(direction.x), int(direction.y)], score)

func envoyer_position_pomme(nourriture_pos: Vector2):
	if not ws_client or Global.current_room_id == "" or not Global.is_host:
		return
	
	var data = {
		"food": [int(nourriture_pos.x), int(nourriture_pos.y)]
	}
	ws_client.send_game_state(data)

func envoyer_items_state(speedboost_pos: Vector2, bombe_pos: Vector2, poison_pos: Vector2):
	if not ws_client or not est_en_ligne or not Global.is_host:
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
	
	ws_client.send_items_state(sb, b, p)

func envoyer_item_collected(item_type: String):
	if not ws_client or not est_en_ligne:
		return
	ws_client.send_item_collected(item_type)

func _on_ws_player_move(data: Dictionary):
	var pid = data.get("playerId", "")
	print("[Multiplayer] Message player_move reçu de: ", pid, " (moi: ", mon_player_id, ")")
	if pid == "" or pid == mon_player_id:
		return
	
	var snake_data = data.get("snake_body", [])
	var snake_array = []
	if snake_data is Array:
		for pos in snake_data:
			if pos is Dictionary:
				snake_array.append(Vector2(pos.get("x", 0), pos.get("y", 0)))
			elif pos is Array and pos.size() >= 2:
				snake_array.append(Vector2(pos[0], pos[1]))
	
	print("[Multiplayer] Snake array size pour ", pid, ": ", snake_array.size())
	
	var dir_vec = Vector2.RIGHT
	var dir_data = data.get("direction", "right")
	if dir_data is String:
		match dir_data:
			"up": dir_vec = Vector2.UP
			"down": dir_vec = Vector2.DOWN
			"left": dir_vec = Vector2.LEFT
			"right": dir_vec = Vector2.RIGHT
	elif dir_data is Array and dir_data.size() >= 2:
		dir_vec = Vector2(dir_data[0], dir_data[1])
	
	autres_joueurs[pid] = {
		"snake": snake_array,
		"direction": dir_vec,
		"playerName": data.get("playerName", "Joueur"),
		"score": data.get("score", 0)
	}
	
	print("[Multiplayer] Joueur ajouté/mis à jour: ", pid, " - Total joueurs: ", autres_joueurs.size())
	
	player_moved.emit(pid, snake_array)

func _on_ws_game_state(data: Dictionary):
	var nourriture_pos = Vector2(-1, -1)
	
	if not Global.is_host and data.has("food") and data.get("food") != null:
		var food_data = data.get("food")
		if food_data is Array and food_data.size() >= 2:
			nourriture_pos = Vector2(food_data[0], food_data[1])
	
	var pid = data.get("playerId", "")
	if pid != "" and pid != mon_player_id:
		var snake_data = data.get("snake", [])
		var snake_array = []
		if snake_data is Array:
			for pos in snake_data:
				if pos is Array and pos.size() >= 2:
					snake_array.append(Vector2(pos[0], pos[1]))
		
		var dir_data = data.get("direction", [1, 0])
		var dir_vec = Vector2.RIGHT
		if dir_data is Array and dir_data.size() >= 2:
			dir_vec = Vector2(dir_data[0], dir_data[1])
		
		autres_joueurs[pid] = {
			"snake": snake_array,
			"direction": dir_vec,
			"playerName": data.get("playerName", "Joueur"),
			"score": data.get("score", 0)
		}
	
	game_state_updated.emit(nourriture_pos)

func _on_ws_player_left(data: Dictionary):
	var pid = data.get("playerId", "")
	if pid != "" and pid in autres_joueurs:
		autres_joueurs.erase(pid)
		player_left_game.emit(pid)

func _on_ws_game_end(_data: Dictionary):
	game_ended.emit()

func _on_ws_items_state(data: Dictionary):
	if Global.is_host:
		return
	
	var speedboost_pos = Vector2(-1, -1)
	var bombe_pos = Vector2(-1, -1)
	var poison_pos = Vector2(-1, -1)
	
	if data.has("speedboost"):
		var sb = data.get("speedboost")
		if sb is Array and sb.size() >= 2:
			speedboost_pos = Vector2(sb[0], sb[1])
	
	if data.has("bombe"):
		var b = data.get("bombe")
		if b is Array and b.size() >= 2:
			bombe_pos = Vector2(b[0], b[1])
	
	if data.has("poison"):
		var p = data.get("poison")
		if p is Array and p.size() >= 2:
			poison_pos = Vector2(p[0], p[1])
	
	items_synced.emit(speedboost_pos, bombe_pos, poison_pos)

func _on_ws_item_collected(data: Dictionary):
	var item_type = data.get("itemType", "")
	var pid = data.get("playerId", "")
	
	if pid == mon_player_id:
		return
	
	item_was_collected.emit(item_type)
