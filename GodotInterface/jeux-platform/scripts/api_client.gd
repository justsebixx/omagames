extends Node

const URL_BASE = "http://87.106.90.220:8080/api"

var auth_token: String = ""
var player_id: String = ""

func set_auth_token(token: String):
	auth_token = token
	print("[Platform ApiClient] Token défini")

func get_player_inventory(player_id_param: String, callback: Callable):
	"""Récupère l'inventaire du joueur"""
	faire_requete("GET", "/inventory/player/" + player_id_param, null, callback)

func recuperer_joueur_par_userid(user_id: String, callback: Callable):
	"""Récupère le joueur par son ID utilisateur"""
	faire_requete("GET", "/players/user/" + user_id, null, callback)

func enregistrer_partie(player_id_param: String, game_id: String, score: int, won: bool, callback: Callable):
	"""Enregistre le score d'une partie dans les stats"""
	var endpoint = "/stats/record?playerId=" + player_id_param + "&gameId=" + game_id + "&score=" + str(score) + "&won=" + str(won).to_lower()
	faire_requete("POST", endpoint, null, callback)

func mettre_a_jour_joueur(player_id_param: String, data: Dictionary, callback: Callable):
	"""Met à jour les données du joueur"""
	faire_requete("PUT", "/players/" + player_id_param, data, callback)

func recuperer_joueur(player_id_param: String, callback: Callable):
	"""Récupère les informations d'un joueur par son ID"""
	faire_requete("GET", "/players/" + player_id_param, null, callback)

func faire_requete(methode: String, endpoint: String, body_data, callback: Callable):
	var url = URL_BASE + endpoint
	var headers = ["Content-Type: application/json"]
	
	if auth_token != "":
		headers.append("Authorization: Bearer " + auth_token)
	
	var body = ""
	if body_data != null:
		body = JSON.stringify(body_data)
	
	var method_int = HTTPClient.METHOD_GET
	match methode:
		"GET": method_int = HTTPClient.METHOD_GET
		"POST": method_int = HTTPClient.METHOD_POST
		"PUT": method_int = HTTPClient.METHOD_PUT
		"DELETE": method_int = HTTPClient.METHOD_DELETE
	
	var requete = HTTPRequest.new()
	add_child(requete)
	
	print("[Platform API] ", methode, " ", url)
	if body != "":
		print("[Platform API] Body: ", body)
	
	requete.request_completed.connect(func(_result, response_code, _headers_res, body_res):
		print("[Platform API] Response code: ", response_code)
		
		var reponse = null
		if body_res.size() > 0:
			var response_text = body_res.get_string_from_utf8()
			print("[Platform API] Response: ", response_text)
			
			var json = JSON.new()
			var parse_result = json.parse(response_text)
			if parse_result == OK:
				var raw_data = json.data
				if raw_data is Dictionary and raw_data.has("data"):
					reponse = raw_data.get("data")
				else:
					reponse = raw_data
		
		if callback.is_valid():
			var succes = response_code >= 200 and response_code < 300
			callback.call(succes, reponse)
		
		# Nettoyer la requête après un court délai
		await get_tree().create_timer(0.5).timeout
		if is_instance_valid(requete):
			requete.queue_free()
	)
	
	var err = requete.request(url, headers, method_int, body)
	if err != OK:
		push_error("[Platform API] Erreur lors de la requête: ", err)
		if callback.is_valid():
			callback.call(false, null)
