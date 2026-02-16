extends Node

const URL_BASE = "http://87.106.90.220:8080/api"

var http_client = HTTPRequest.new()
var utilisateur_actuel = null
var joueur_actuel = null
var partie_actuelle = null
var auth_token: String = ""

func _ready():
	add_child(http_client)
	http_client.request_completed.connect(_on_request_completed)

func inscription(email: String, password: String, first_name: String, last_name: String, birth_date: String, phone: String, location: String, callback: Callable, avatar: String = ""):
	var data = {
		"email": email,
		"password": password,
		"firstName": first_name,
		"lastName": last_name,
		"birthDate": birth_date,
		"phone": phone,
		"location": location
	}
	if avatar != "":
		data["avatar"] = avatar
	faire_requete("POST", "/auth/register", data, callback)

func connexion(email: String, password: String, callback: Callable):
	var data = {
		"email": email,
		"password": password
	}
	faire_requete("POST", "/auth/login", data, callback)

func changer_mot_de_passe(user_id: String, old_password: String, new_password: String, callback: Callable):
	var endpoint = "/auth/password/" + user_id + "?oldPassword=" + old_password.uri_encode() + "&newPassword=" + new_password.uri_encode()
	faire_requete("PUT", endpoint, null, callback)

func set_auth_token(token: String):
	auth_token = token

func creer_utilisateur(data: Dictionary, callback: Callable):
	faire_requete("POST", "/utilisateurs", data, callback)

func recuperer_utilisateurs(callback: Callable):
	faire_requete("GET", "/utilisateurs", null, callback)

func recuperer_utilisateur(user_id: String, callback: Callable):
	faire_requete("GET", "/utilisateurs/" + user_id, null, callback)

func recuperer_utilisateur_par_email(email: String, callback: Callable):
	faire_requete("GET", "/utilisateurs/email/" + email.uri_encode(), null, callback)

func mettre_a_jour_utilisateur(user_id: String, data: Dictionary, callback: Callable):
	faire_requete("PUT", "/utilisateurs/" + user_id, data, callback)

func verifier_utilisateur(user_id: String, callback: Callable):
	faire_requete("PUT", "/utilisateurs/" + user_id + "/verify", null, callback)

func supprimer_utilisateur(user_id: String, callback: Callable):
	faire_requete("DELETE", "/utilisateurs/" + user_id, null, callback)

func ajouter_adresse(user_id: String, street: String, city: String, postal_code: String, country: String, callback: Callable):
	var data = {
		"street": street,
		"city": city,
		"postalCode": postal_code,
		"country": country
	}
	faire_requete("POST", "/utilisateurs/" + user_id + "/address", data, callback)

func recuperer_adresse(user_id: String, callback: Callable):
	faire_requete("GET", "/utilisateurs/" + user_id + "/address", null, callback)

func creer_joueur(username: String, user_id: String, callback: Callable, user_tag: String = ""):
	var data = {
		"username": username,
		"userId": user_id
	}
	if user_tag != "":
		data["userTag"] = user_tag
	faire_requete("POST", "/players", data, callback)

func recuperer_joueurs(callback: Callable):
	faire_requete("GET", "/players", null, callback)

func recuperer_joueurs_en_jeu(callback: Callable):
	faire_requete("GET", "/players/ingame", null, callback)

func recuperer_joueur(player_id: String, callback: Callable):
	faire_requete("GET", "/players/" + player_id, null, callback)

func recuperer_joueur_par_username(username: String, callback: Callable):
	faire_requete("GET", "/players/username/" + username.uri_encode(), null, callback)

func recuperer_joueur_par_usertag(user_tag: String, callback: Callable):
	faire_requete("GET", "/players/usertag/" + user_tag.uri_encode(), null, callback)

func recuperer_joueur_par_userid(user_id: String, callback: Callable):
	faire_requete("GET", "/players/user/" + user_id, null, callback)

func mettre_a_jour_joueur(player_id: String, data: Dictionary, callback: Callable):
	faire_requete("PUT", "/players/" + player_id, data, callback)

func mettre_a_jour_statut_en_jeu(player_id: String, is_in_game: bool, callback: Callable):
	faire_requete("PUT", "/players/" + player_id + "/ingame?isInGame=" + str(is_in_game).to_lower(), null, callback)

func supprimer_joueur(player_id: String, callback: Callable):
	faire_requete("DELETE", "/players/" + player_id, null, callback)

func creer_jeu(id_game: String, game_name: String, description: String, min_players: int, max_players: int, callback: Callable):
	var data = {
		"idGames": id_game,
		"name": game_name,
		"description": description,
		"minPlayers": min_players,
		"maxPlayers": max_players,
		"isPlayable": true
	}
	faire_requete("POST", "/games", data, callback)

func recuperer_jeux(callback: Callable):
	faire_requete("GET", "/games", null, callback)

func recuperer_jeux_jouables(callback: Callable):
	faire_requete("GET", "/games/playable", null, callback)

func recuperer_jeu(id_game: String, callback: Callable):
	faire_requete("GET", "/games/" + id_game, null, callback)

func recuperer_jeu_par_nom(game_name: String, callback: Callable):
	faire_requete("GET", "/games/name/" + game_name.uri_encode(), null, callback)

func recuperer_jeux_par_joueurs(player_count: int, callback: Callable):
	faire_requete("GET", "/games/players/" + str(player_count), null, callback)

func mettre_a_jour_jeu(id_game: String, data: Dictionary, callback: Callable):
	faire_requete("PUT", "/games/" + id_game, data, callback)

func definir_jeu_jouable(id_game: String, playable: bool, callback: Callable):
	faire_requete("PUT", "/games/" + id_game + "/playable?playable=" + str(playable).to_lower(), null, callback)

func supprimer_jeu(id_game: String, callback: Callable):
	faire_requete("DELETE", "/games/" + id_game, null, callback)

func enregistrer_stats(player_id: String, game_id: String, games_played: int, games_won: int, total_score: int, callback: Callable):
	var data = {
		"playerId": player_id,
		"gameId": game_id,
		"gamesPlayed": games_played,
		"gamesWon": games_won,
		"totalScore": total_score
	}
	faire_requete("POST", "/stats", data, callback)

func enregistrer_partie(player_id: String, game_id: String, score: int, won: bool, callback: Callable):
	var endpoint = "/stats/record?playerId=" + player_id + "&gameId=" + game_id + "&score=" + str(score) + "&won=" + str(won).to_lower()
	faire_requete("POST", endpoint, null, callback)

func recuperer_stats_joueur(player_id: String, callback: Callable):
	faire_requete("GET", "/stats/player/" + player_id, null, callback)

func recuperer_stats_jeu(game_id: String, callback: Callable):
	faire_requete("GET", "/stats/game/" + game_id, null, callback)

func recuperer_stats_joueur_jeu(player_id: String, game_id: String, callback: Callable):
	faire_requete("GET", "/stats/player/" + player_id + "/game/" + game_id, null, callback)

func recuperer_classement_score(game_id: String, callback: Callable):
	faire_requete("GET", "/stats/leaderboard/" + game_id, null, callback)

func recuperer_classement_winrate(game_id: String, callback: Callable):
	faire_requete("GET", "/stats/leaderboard/" + game_id + "/winrate", null, callback)

func supprimer_stats(player_id: String, game_id: String, callback: Callable):
	faire_requete("DELETE", "/stats/player/" + player_id + "/game/" + game_id, null, callback)

func creer_session(player_id: String, player_name: String, game_id: String, platform: String, callback: Callable):
	var data = {
		"playerId": player_id,
		"playerName": player_name,
		"gameId": game_id,
		"platform": platform
	}
	faire_requete("POST", "/sessions", data, callback)

func heartbeat_session(player_id: String, callback: Callable):
	faire_requete("PUT", "/sessions/" + player_id + "/heartbeat", null, callback)

func mettre_a_jour_statut_session(player_id: String, status: String, callback: Callable):
	faire_requete("PUT", "/sessions/" + player_id + "/status?status=" + status, null, callback)

func rejoindre_salle(player_id: String, room_id: String, callback: Callable):
	faire_requete("POST", "/sessions/" + player_id + "/room/" + room_id + "/join", null, callback)

func quitter_salle(player_id: String, room_id: String, callback: Callable):
	faire_requete("POST", "/sessions/" + player_id + "/room/" + room_id + "/leave", null, callback)

func recuperer_joueurs_salle(room_id: String, callback: Callable):
	faire_requete("GET", "/sessions/room/" + room_id + "/players", null, callback)

func compter_joueurs_salle(room_id: String, callback: Callable):
	faire_requete("GET", "/sessions/room/" + room_id + "/count", null, callback)

func recuperer_joueurs_en_ligne(callback: Callable, game_id: String = "", room_id: String = ""):
	var endpoint = "/sessions/online"
	var params = []
	if game_id != "":
		params.append("gameId=" + game_id)
	if room_id != "":
		params.append("roomId=" + room_id)
	if params.size() > 0:
		endpoint += "?" + "&".join(params)
	faire_requete("GET", endpoint, null, callback)

func compter_joueurs_en_ligne(callback: Callable, game_id: String = ""):
	var endpoint = "/sessions/online/count"
	if game_id != "":
		endpoint += "?gameId=" + game_id
	faire_requete("GET", endpoint, null, callback)

func deconnecter_session(player_id: String, callback: Callable):
	faire_requete("DELETE", "/sessions/" + player_id, null, callback)

func vider_salle(room_id: String, callback: Callable):
	faire_requete("DELETE", "/sessions/room/" + room_id, null, callback)

func mettre_a_jour_score_leaderboard(game_id: String, player_id: String, score: int, player_name: String, callback: Callable):
	var endpoint = "/leaderboard/" + game_id + "/player/" + player_id + "/score?score=" + str(score) + "&playerName=" + player_name.uri_encode()
	faire_requete("PUT", endpoint, null, callback)

func incrementer_score_leaderboard(game_id: String, player_id: String, increment: int, callback: Callable):
	var endpoint = "/leaderboard/" + game_id + "/player/" + player_id + "/increment?increment=" + str(increment)
	faire_requete("PUT", endpoint, null, callback)

func recuperer_top_leaderboard(game_id: String, callback: Callable, limite: int = 10):
	faire_requete("GET", "/leaderboard/" + game_id + "/top?limit=" + str(limite), null, callback)

func recuperer_rang_joueur(game_id: String, player_id: String, callback: Callable):
	faire_requete("GET", "/leaderboard/" + game_id + "/player/" + player_id + "/rank", null, callback)

func recuperer_score_joueur(game_id: String, player_id: String, callback: Callable):
	faire_requete("GET", "/leaderboard/" + game_id + "/player/" + player_id + "/score", null, callback)

func recuperer_classement_quotidien(game_id: String, callback: Callable, limite: int = 10):
	faire_requete("GET", "/leaderboard/" + game_id + "/daily/top?limit=" + str(limite), null, callback)

func recuperer_classement_hebdomadaire(game_id: String, callback: Callable, limite: int = 10):
	faire_requete("GET", "/leaderboard/" + game_id + "/weekly/top?limit=" + str(limite), null, callback)

func supprimer_score_leaderboard(game_id: String, player_id: String, callback: Callable):
	faire_requete("DELETE", "/leaderboard/" + game_id + "/player/" + player_id, null, callback)

func total_joueurs_leaderboard(game_id: String, callback: Callable):
	faire_requete("GET", "/leaderboard/" + game_id + "/total", null, callback)

func envoyer_demande_ami(sender_id: String, receiver_id: String, callback: Callable):
	faire_requete("POST", "/friendships?senderId=" + sender_id + "&receiverId=" + receiver_id, null, callback)

func accepter_demande_ami(friendship_id: String, callback: Callable):
	faire_requete("PUT", "/friendships/" + friendship_id + "/accept", null, callback)

func bloquer_utilisateur(friendship_id: String, callback: Callable):
	faire_requete("PUT", "/friendships/" + friendship_id + "/block", null, callback)

func recuperer_demandes_envoyees(user_id: String, callback: Callable):
	faire_requete("GET", "/friendships/sent/" + user_id, null, callback)

func recuperer_demandes_recues(user_id: String, callback: Callable):
	faire_requete("GET", "/friendships/received/" + user_id, null, callback)

func recuperer_amis(user_id: String, callback: Callable):
	faire_requete("GET", "/friendships/accepted/" + user_id, null, callback)

func recuperer_demandes_en_attente(user_id: String, callback: Callable):
	faire_requete("GET", "/friendships/pending/" + user_id, null, callback)

func recuperer_demandes_envoyees_en_attente(user_id: String, callback: Callable):
	faire_requete("GET", "/friendships/sent-pending/" + user_id, null, callback)

func supprimer_amitie(friendship_id: String, callback: Callable):
	faire_requete("DELETE", "/friendships/" + friendship_id, null, callback)

func faire_requete(methode: String, endpoint: String, data = null, callback: Callable = Callable()):
	var url = URL_BASE + endpoint
	var headers = ["Content-Type: application/json"]
	
	if auth_token != "":
		headers.append("Authorization: Bearer " + auth_token)
	
	var body = ""
	if data:
		body = JSON.stringify(data)
	
	var method_int = HTTPClient.METHOD_GET
	match methode:
		"GET": method_int = HTTPClient.METHOD_GET
		"POST": method_int = HTTPClient.METHOD_POST
		"PUT": method_int = HTTPClient.METHOD_PUT
		"DELETE": method_int = HTTPClient.METHOD_DELETE
	
	var requete = HTTPRequest.new()
	add_child(requete)
	
	print("[API] ", methode, " ", url)
	if body != "":
		print("[API] Body: ", body)
	
	requete.request_completed.connect(func(_result, response_code, _headers_res, body_res):
		# Debug pour voir si api fonctionne
		print("[API] Response code: ", response_code)
		print("[API] Response body: ", body_res.get_string_from_utf8())
		
		var reponse = null
		if body_res.size() > 0:
			var json = JSON.new()
			var parse_result = json.parse(body_res.get_string_from_utf8())
			if parse_result == OK:
				var raw_data = json.data
				if raw_data is Dictionary and raw_data.has("data"):
					reponse = raw_data.get("data")
				else:
					reponse = raw_data
		
		if callback.is_valid():
			var succes = response_code == 200 or response_code == 201
			if reponse == null:
				reponse = {}
			callback.call(succes, reponse)
		
		if is_instance_valid(requete):
			requete.queue_free()
	)
	
	requete.request(url, headers, method_int, body)

func _on_request_completed(_result, _response_code, _headers, _body):
	pass
