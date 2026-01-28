extends Node

# webSocket client pour la synchronisation multijoueur en temps réel
# format simplifié

const WS_URL = "ws://87.106.90.220:8080/ws-raw"

var socket: WebSocketPeer
var connected: bool = false
var current_room_id: String = ""
var session_id: String = ""
var player_id: String = ""
var player_name: String = ""

signal ws_connected()
signal ws_disconnected()
signal ws_error(message: String)
signal player_joined(data: Dictionary)
signal player_left(data: Dictionary)
signal player_ready(data: Dictionary)
signal game_start(data: Dictionary)
signal player_move(data: Dictionary)
signal game_state(data: Dictionary)
signal game_end(data: Dictionary)
signal players_list(data: Dictionary)
signal item_collected(data: Dictionary)
signal items_state(data: Dictionary)

func _ready():
	set_process(false)

func _process(_delta):
	if socket:
		socket.poll()
		
		var state = socket.get_ready_state()
		
		if state == WebSocketPeer.STATE_OPEN:
			while socket.get_available_packet_count() > 0:
				var packet = socket.get_packet()
				var message = packet.get_string_from_utf8()
				_on_message_received(message)
		
		elif state == WebSocketPeer.STATE_CLOSING:
			pass
		
		elif state == WebSocketPeer.STATE_CLOSED:
			var code = socket.get_close_code()
			var reason = socket.get_close_reason()
			print("[WebSocket] Connexion fermee. Code: ", code, " Raison: ", reason)
			connected = false
			set_process(false)
			emit_signal("ws_disconnected")

func connect_to_server():
	socket = WebSocketPeer.new()
	var err = socket.connect_to_url(WS_URL)
	
	if err != OK:
		print("[WebSocket] Erreur de connexion: ", err)
		emit_signal("ws_error", "Impossible de se connecter au serveur WebSocket")
		return false
	
	print("[WebSocket] Connexion en cours a ", WS_URL)
	set_process(true)
	
	await get_tree().create_timer(1.0).timeout
	
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		connected = true
		print("[WebSocket] Connecte!")
		emit_signal("ws_connected")
		return true
	else:
		print("[WebSocket] Echec de connexion")
		return false

func disconnect_from_server():
	if socket:
		socket.close()
		connected = false
		set_process(false)
	print("[WebSocket] Deconnecte")

func _on_message_received(message: String):
	print("[WebSocket] Message recu: ", message)
	
	var json = JSON.new()
	var error = json.parse(message)
	if error != OK:
		print("[WebSocket] Erreur parsing JSON: ", json.get_error_message())
		return
	
	var data = json.data
	if not data is Dictionary:
		return
	
	var msg_type = data.get("type", "")
	
	match msg_type:
		"connected":
			print("[WebSocket] Connecte au serveur")
		"player_joined":
			emit_signal("player_joined", data)
			if data.has("players"):
				emit_signal("players_list", data)
		"player_left":
			emit_signal("player_left", data)
		"player_ready":
			emit_signal("player_ready", data)
		"game_start":
			emit_signal("game_start", data)
		"player_move":
			emit_signal("player_move", data)
		"game_state":
			emit_signal("game_state", data)
		"game_end":
			emit_signal("game_end", data)
		"item_collected":
			emit_signal("item_collected", data)
		"items_state":
			emit_signal("items_state", data)
		"player_disconnected":
			emit_signal("player_left", data)
		_:
			print("[WebSocket] Type de message inconnu: ", msg_type)

func _send_message(destination: String, payload: Dictionary):
	if not connected or not socket:
		print("[WebSocket] Non connecte, impossible d envoyer")
		return
	
	var message = {
		"destination": destination,
		"payload": payload
	}
	var json_str = JSON.stringify(message)
	socket.send_text(json_str)
	print("[WebSocket] Envoye: ", json_str)

func join_room(room_id: String, p_session_id: String, p_player_id: String, p_player_name: String):
	current_room_id = room_id
	session_id = p_session_id
	player_id = p_player_id
	player_name = p_player_name
	
	_send_message("/app/room/" + room_id + "/join", {
		"sessionId": session_id,
		"playerId": player_id,
		"playerName": player_name
	})

func leave_room():
	if current_room_id != "":
		_send_message("/app/room/" + current_room_id + "/leave", {
			"playerId": player_id,
			"playerName": player_name
		})
		current_room_id = ""

func set_ready(is_ready: bool):
	if current_room_id != "":
		_send_message("/app/room/" + current_room_id + "/ready", {
			"sessionId": session_id,
			"playerName": player_name,
			"isReady": is_ready
		})

func send_move(snake: Array, dir: Array, current_score: int):
	if current_room_id != "":
		var snake_body = []
		for pos in snake:
			snake_body.append({"x": int(pos[0]), "y": int(pos[1])})
		
		var direction_str = "right"
		if dir[0] == 0 and dir[1] == -1:
			direction_str = "up"
		elif dir[0] == 0 and dir[1] == 1:
			direction_str = "down"
		elif dir[0] == -1 and dir[1] == 0:
			direction_str = "left"
		elif dir[0] == 1 and dir[1] == 0:
			direction_str = "right"
		
		_send_message("/app/game/" + current_room_id + "/move", {
			"playerId": player_id,
			"playerName": player_name,
			"direction": direction_str,
			"position": {"x": int(snake[0][0]), "y": int(snake[0][1])},
			"snake_body": snake_body,
			"score": current_score
		})

func send_game_state(game_data: Dictionary):
	if current_room_id != "":
		game_data["playerId"] = player_id
		game_data["playerName"] = player_name
		_send_message("/app/game/" + current_room_id + "/state", game_data)

func send_game_end():
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/end", {
			"playerId": player_id,
			"playerName": player_name
		})

func send_item_collected(item_type: String):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/state", {
			"type": "item_collected",
			"playerId": player_id,
			"playerName": player_name,
			"itemType": item_type
		})

func send_items_state(speedboost: Array, bombe: Array, poison: Array):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/state", {
			"type": "items_state",
			"speedboost": speedboost,
			"bombe": bombe,
			"poison": poison
		})
