extends Node

const URL_BASE = "http://87.106.90.220:8080/api"

var session_actuelle = null
var session_id_actuel = null
var player_id_actuel = null

func creer_session(player_id: String, callback: Callable):
	player_id_actuel = player_id
	var player_name = Global.username if Global.username != "" else "Joueur"
	
	var data = {
		"playerId": player_id,
		"playerName": player_name,
		"gameId": "snake",
		"platform": "Godot"
	}
	
	print("Création session pour: ", player_id, " (", player_name, ")")
	faire_requete("POST", "/sessions", data, func(succes, reponse):
		if succes and reponse is Dictionary:
			if reponse.has("data") and reponse["data"] is Dictionary:
				session_id_actuel = reponse["data"].get("sessionId", "")
			elif reponse.has("sessionId"):
				session_id_actuel = reponse.get("sessionId", "")
			print("Session ID reçu: ", session_id_actuel)
		if callback.is_valid():
			callback.call(succes, reponse)
	)

func heartbeat(callback: Callable = Callable()):
	if session_id_actuel:
		faire_requete("PUT", "/sessions/" + session_id_actuel + "/heartbeat", null, callback)

func changer_statut_session(statut: String, callback: Callable = Callable()):
	if session_id_actuel:
		faire_requete("PUT", "/sessions/" + session_id_actuel + "/status?status=" + statut, null, callback)

func set_ready(is_ready: bool, callback: Callable = Callable()):
	if session_id_actuel:
		var ready_str = "true" if is_ready else "false"
		faire_requete("PUT", "/sessions/" + session_id_actuel + "/ready?isReady=" + ready_str, null, callback)

func supprimer_session(callback: Callable = Callable()):
	if session_id_actuel:
		faire_requete("DELETE", "/sessions/" + session_id_actuel, null, callback)
		session_id_actuel = null
		player_id_actuel = null

func recuperer_session(player_id: String, callback: Callable):
	faire_requete("GET", "/sessions/" + player_id, null, callback)

func recuperer_joueurs_en_ligne(callback: Callable):
	faire_requete("GET", "/sessions/online", null, callback)

func nombre_joueurs_en_ligne(callback: Callable):
	faire_requete("GET", "/sessions/online/count", null, callback)

func rejoindre_room(room_id: String, callback: Callable = Callable()):
	print("[Redis] Rejoindre room: ", room_id, " avec session_id: ", session_id_actuel)
	if session_id_actuel and session_id_actuel != "":
		faire_requete("POST", "/sessions/" + session_id_actuel + "/room/" + room_id + "/join", null, callback)
	else:
		print("[Redis] ERREUR: session_id_actuel est null!")
		if callback.is_valid():
			callback.call(false, {})

func quitter_room(room_id: String, callback: Callable = Callable()):
	if session_id_actuel:
		faire_requete("POST", "/sessions/" + session_id_actuel + "/room/" + room_id + "/leave", null, callback)

func joueurs_dans_room(room_id: String, callback: Callable):
	faire_requete("GET", "/sessions/room/" + room_id + "/players", null, callback)

func nombre_joueurs_room(room_id: String, callback: Callable):
	faire_requete("GET", "/sessions/room/" + room_id + "/count", null, callback)


func mettre_a_jour_score(game_id: String, player_id: String, score: float, player_name: String, callback: Callable = Callable()):
	var url = "/leaderboard/" + game_id + "/player/" + player_id + "/score?score=" + str(score) + "&playerName=" + player_name
	faire_requete("PUT", url, null, callback)

func incrementer_score(game_id: String, player_id: String, increment: float, callback: Callable = Callable()):
	var url = "/leaderboard/" + game_id + "/player/" + player_id + "/increment?increment=" + str(increment)
	faire_requete("POST", url, null, callback)

func top_joueurs(game_id: String, limite: int, callback: Callable):
	faire_requete("GET", "/leaderboard/" + game_id + "/top?limit=" + str(limite), null, callback)

func rang_joueur(game_id: String, player_id: String, callback: Callable):
	faire_requete("GET", "/leaderboard/" + game_id + "/player/" + player_id + "/rank", null, callback)

func score_joueur(game_id: String, player_id: String, callback: Callable):
	faire_requete("GET", "/leaderboard/" + game_id + "/player/" + player_id + "/score", null, callback)

func faire_requete(methode: String, endpoint: String, data = null, callback: Callable = Callable()):
	var url = URL_BASE + endpoint
	var headers = ["Content-Type: application/json"]
	
	if session_id_actuel and session_id_actuel != "":
		headers.append("X-Session-UUID: " + session_id_actuel)
	
	var body = ""
	if data:
		body = JSON.stringify(data)
	
	print("Request: ", methode, " ", url)
	if body != "":
		print("Body: ", body)
	
	var method_int = HTTPClient.METHOD_GET
	match methode:
		"GET": method_int = HTTPClient.METHOD_GET
		"POST": method_int = HTTPClient.METHOD_POST
		"PUT": method_int = HTTPClient.METHOD_PUT
		"DELETE": method_int = HTTPClient.METHOD_DELETE
	
	var requete = HTTPRequest.new()
	add_child(requete)
	requete.request_completed.connect(func(_result, response_code, _headers_res, body_res):
		print("Response code: ", response_code)
		print("Response: ", body_res.get_string_from_utf8())
		
		var reponse = null
		if body_res.size() > 0:
			var json = JSON.new()
			var parse_result = json.parse(body_res.get_string_from_utf8())
			if parse_result == OK:
				reponse = json.data
		
		if callback.is_valid():
			callback.call(response_code == 200 or response_code == 201 or response_code == 204, reponse)
		
		requete.queue_free()
	)
	
	requete.request(url, headers, method_int, body)
