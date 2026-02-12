extends Node

# WebSocket client pour la synchronisation multijoueur en temps réel
# Adapté pour le jeu de plateforme

const WS_URL = "ws://87.106.90.220:8080/ws-raw"

var socket: WebSocketPeer
var connected: bool = false
var current_room_id: String = ""
var session_id: String = ""
var player_id: String = ""
var player_name: String = ""
var is_host: bool = false
var ping_timer: Timer = null
var last_ping_time: float = 0.0
const PING_INTERVAL: float = 15.0  # Envoyer un ping toutes les 15 secondes

# Signaux pour communiquer avec le jeu
signal ws_connected()
signal ws_disconnected()
signal ws_error(message: String)
signal player_joined(data: Dictionary)
signal player_left(data: Dictionary)
signal player_ready(data: Dictionary)
signal game_start(data: Dictionary)
signal player_update(data: Dictionary)
signal player_damaged(data: Dictionary)
signal player_died(data: Dictionary)
signal game_state(data: Dictionary)
signal game_end(data: Dictionary)
signal players_list(data: Dictionary)
signal coin_collected(data: Dictionary)
signal enemy_killed(data: Dictionary)
signal game_starting(data: Dictionary)
signal player_move(data: Dictionary)
signal platform_sync(data: Dictionary)
signal game_finish(data: Dictionary)

func _ready():
	set_process(false)
	# Créer un timer pour les pings réguliers
	ping_timer = Timer.new()
	ping_timer.wait_time = PING_INTERVAL
	ping_timer.timeout.connect(_send_ping)
	add_child(ping_timer)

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
	
	# Attendre la connexion
	await get_tree().create_timer(1.0).timeout
	
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		connected = true
		ping_timer.start()  # Démarrer le timer de ping
		last_ping_time = Time.get_ticks_msec() / 1000.0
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
	if ping_timer:
		ping_timer.stop()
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
			# Vérifier si c'est un message de démarrage de jeu
			if data.get("gameStarting", false):
				print("[WebSocket] Game starting reçu via player_ready!")
				emit_signal("game_starting", data)
			else:
				emit_signal("player_ready", data)
		"game_start":
			emit_signal("game_start", data)
		"game_starting":
			print("[WebSocket] Game starting recu!")
			emit_signal("game_starting", data)
		"player_update":
			# Vérifier si c'est un message de démarrage de jeu
			if data.get("gameStarting", false):
				print("[WebSocket] Game starting via player_update!")
				emit_signal("game_starting", data)
			else:
				emit_signal("player_update", data)
		"player_damaged":
			emit_signal("player_damaged", data)
		"player_died":
			emit_signal("player_died", data)
		"game_state":
			emit_signal("game_state", data)
		"game_end":
			emit_signal("game_end", data)
		"coin_collected":
			emit_signal("coin_collected", data)
		"enemy_killed":
			emit_signal("enemy_killed", data)
		"player_move":
			emit_signal("player_move", data)
		"player_disconnected":
			emit_signal("player_left", data)
		"platform_sync":
			emit_signal("platform_sync", data)
		"game_finish", "player_finish":
			emit_signal("game_finish", data)
		_:
			print("[WebSocket] Type de message inconnu: ", msg_type)

func _send_ping():
	# Envoyer un message léger pour maintenir la connexion active
	if connected and socket and socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		var current_time = Time.get_ticks_msec() / 1000.0
		if current_time - last_ping_time >= PING_INTERVAL:
			_send_message("/app/ping", {"timestamp": Time.get_ticks_msec()})
			last_ping_time = current_time
			print("[WebSocket] Ping envoye")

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
	# Ne pas logger les pings pour éviter le spam
	if not destination.contains("/ping"):
		print("[WebSocket] Envoye: ", json_str)

# ==================== ACTIONS ROOM ====================

func join_room(room_id: String, p_session_id: String, p_player_id: String, p_player_name: String):
	current_room_id = room_id
	session_id = p_session_id
	player_id = p_player_id
	player_name = p_player_name
	
	var payload = {
		"sessionId": session_id,
		"playerId": player_id,
		"playerName": player_name,
		"gameType": "platform"
	}
	
	# Ajouter le skinId seulement si SkinManager existe et est prêt
	if SkinManager and SkinManager.selected_skin_id:
		payload["skinId"] = SkinManager.selected_skin_id
	
	_send_message("/app/room/" + room_id + "/join", payload)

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

func send_game_start():
	if current_room_id != "":
		# Utiliser le canal ready qui fonctionne, avec un flag gameStarting
		_send_message("/app/room/" + current_room_id + "/ready", {
			"sessionId": session_id,
			"playerId": player_id,
			"playerName": player_name,
			"isReady": true,
			"gameStarting": true
		})

# ==================== ACTIONS JEU PLATEFORME ====================

# Envoie la position et l'état du joueur (appelé régulièrement)
# Utilise /move comme le Snake
func send_player_update(position: Vector2, velocity: Vector2, animation: String, flip_h: bool, is_on_floor: bool):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/move", {
			"playerId": player_id,
			"playerName": player_name,
			"position": {"x": position.x, "y": position.y},
			"velocity": {"x": velocity.x, "y": velocity.y},
			"animation": animation,
			"flipH": flip_h,
			"isOnFloor": is_on_floor
		})

# Envoie la position avec les pièces collectées
func send_player_update_with_coins(position: Vector2, velocity: Vector2, animation: String, flip_h: bool, is_on_floor: bool, coins_collected: Array):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/move", {
			"playerId": player_id,
			"playerName": player_name,
			"position": {"x": position.x, "y": position.y},
			"velocity": {"x": velocity.x, "y": velocity.y},
			"animation": animation,
			"flipH": flip_h,
			"isOnFloor": is_on_floor,
			"coinsCollected": coins_collected
		})

# Envoie la position avec pièces, fruits et blocs
func send_player_update_full(position: Vector2, velocity: Vector2, animation: String, flip_h: bool, is_on_floor: bool, coins_collected: Array, fruits_collected: Array, blocks_destroyed: Array):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/move", {
			"playerId": player_id,
			"playerName": player_name,
			"position": {"x": position.x, "y": position.y},
			"velocity": {"x": velocity.x, "y": velocity.y},
			"animation": animation,
			"flipH": flip_h,
			"isOnFloor": is_on_floor,
			"coinsCollected": coins_collected,
			"fruitsCollected": fruits_collected,
			"blocksDestroyed": blocks_destroyed
		})

# Envoie la position avec pièces, fruits, blocs ET plateformes (utilisé par l'hôte)
func send_player_update_with_platforms(position: Vector2, velocity: Vector2, animation: String, flip_h: bool, is_on_floor: bool, coins_collected: Array, fruits_collected: Array, blocks_destroyed: Array, platforms: Array):
	if current_room_id != "":
		var payload = {
			"playerId": player_id,
			"playerName": player_name,
			"position": {"x": position.x, "y": position.y},
			"velocity": {"x": velocity.x, "y": velocity.y},
			"animation": animation,
			"flipH": flip_h,
			"isOnFloor": is_on_floor,
			"coinsCollected": coins_collected,
			"fruitsCollected": fruits_collected,
			"blocksDestroyed": blocks_destroyed
		}
		# Ajouter les plateformes seulement si non vide
		if platforms.size() > 0:
			payload["platforms"] = platforms
		_send_message("/app/game/" + current_room_id + "/move", payload)

# Signale que le joueur a pris des dégâts
func send_player_damaged(life: int, damage: int):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/damaged", {
			"playerId": player_id,
			"playerName": player_name,
			"life": life,
			"damage": damage
		})

# Signale que le joueur est mort
func send_player_died():
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/died", {
			"playerId": player_id,
			"playerName": player_name
		})

# Signale qu'une pièce a été collectée
func send_coin_collected(coin_id: String, new_score: int):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/coin", {
			"playerId": player_id,
			"playerName": player_name,
			"coinId": coin_id,
			"score": new_score
		})

# Signale qu'un fruit de vie a été collecté
func send_fruit_collected(fruit_id: String, new_life: int):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/fruit", {
			"playerId": player_id,
			"playerName": player_name,
			"fruitId": fruit_id,
			"life": new_life
		})

# Signale qu'un ennemi a été tué
func send_enemy_killed(enemy_id: String):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/enemy_killed", {
			"playerId": player_id,
			"playerName": player_name,
			"enemyId": enemy_id
		})

# Envoie les positions des plateformes (appelé par l'hôte)
func send_platform_positions(platforms: Array):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/move", {
			"playerId": player_id,
			"playerName": player_name,
			"type": "platform_sync",
			"platforms": platforms
		})

# Envoie l'état complet du jeu (score, vies, position)
func send_game_state(score: int, life: int, position: Vector2):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/state", {
			"playerId": player_id,
			"playerName": player_name,
			"score": score,
			"life": life,
			"position": {"x": position.x, "y": position.y}
		})

# Signale la fin de partie
func send_game_end(final_score: int, won: bool):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/end", {
			"playerId": player_id,
			"playerName": player_name,
			"finalScore": final_score,
			"won": won
		})

# Signale que le joueur a atteint la fin du niveau
func send_game_finish(final_score: int):
	if current_room_id != "":
		_send_message("/app/game/" + current_room_id + "/move", {
			"playerId": player_id,
			"playerName": player_name,
			"type": "player_finish",
			"finalScore": final_score
		})

# ==================== UTILITAIRES ====================

func is_ws_connected() -> bool:
	return connected

func get_player_id() -> String:
	return player_id

func get_room_id() -> String:
	return current_room_id
