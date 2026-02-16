extends Node

const URL_BASE = "http://87.106.90.220:8080/api"

var http_client = HTTPRequest.new()
var utilisateur_actuel = null
var joueur_actuel = null
var adresse_actuelle = null
var partie_actuelle = null
var auth_token: String = ""

# Génère un UUID v4 aléatoire
func generer_uuid() -> String:
	var uuid = ""
	var hex_chars = "0123456789abcdef"
	for i in range(36):
		if i == 8 or i == 13 or i == 18 or i == 23:
			uuid += "-"
		elif i == 14:
			uuid += "4" # Version 4
		elif i == 19:
			uuid += hex_chars[randi() % 4 + 8] # Variant bits
		else:
			uuid += hex_chars[randi() % 16]
	return uuid

func _ready():
	add_child(http_client)
	http_client.request_completed.connect(_on_request_completed)

func inscription(email: String, password: String, first_name: String, last_name: String, birth_date: String, phone: String, location: String, callback: Callable):
	var data = {
		"email": email,
		"password": password,
		"firstName": first_name,
		"lastName": last_name,
		"birthDate": birth_date,
		"phone": phone,
		"location": location
	}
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

func ajouter_adresse(user_id: String, street: String, city: String, postal_code: String, country: String, callback: Callable, existing_address_id: int = -1):
	# Bug backend: ua_country est varchar(3), on utilise le code pays ISO
	var country_code = _get_country_code(country)
	
	# L'API attend "path" et "zipCode" (noms des colonnes BDD)
	var data = {
		"path": street,
		"zipCode": postal_code,
		"city": city,
		"country": country_code
	}
	# L'API exige un addressId (entier)
	if existing_address_id > 0:
		data["addressId"] = existing_address_id
	else:
		data["addressId"] = randi() % 999999 + 1
	faire_requete("POST", "/utilisateurs/" + user_id + "/address", data, callback)

# Convertit le nom du pays en code ISO 2 lettres
func _get_country_code(country_name: String) -> String:
	var codes = {
		"France": "FR",
		"Belgique": "BE",
		"Suisse": "CH",
		"Canada": "CA",
		"Luxembourg": "LU",
		"Monaco": "MC",
		"Maroc": "MA",
		"Tunisie": "TN",
		"Algérie": "DZ",
		"Sénégal": "SN",
		"Côte d'Ivoire": "CI",
		"Allemagne": "DE",
		"Espagne": "ES",
		"Italie": "IT",
		"Portugal": "PT",
		"Royaume-Uni": "GB",
		"États-Unis": "US",
		"Autre": "XX"
	}
	return codes.get(country_name, country_name.substr(0, 3).to_upper())

func mettre_a_jour_adresse(user_id: String, street: String, city: String, postal_code: String, country: String, callback: Callable):
	var data = {
		"street": street,
		"city": city,
		"postalCode": postal_code,
		"country": country
	}
	faire_requete("PUT", "/utilisateurs/" + user_id + "/address", data, callback)

func recuperer_adresse(user_id: String, callback: Callable):
	faire_requete("GET", "/utilisateurs/" + user_id + "/address", null, callback)

func creer_joueur(username: String, user_id: String, callback: Callable, user_tag: String = ""):
	var player_id = generer_uuid()
	# Générer un userTag si non fourni (format: username#1234)
	var tag = user_tag if user_tag != "" else username + "#" + str(randi() % 10000).pad_zeros(4)
	
	var data = {
		"playerId": player_id,
		"username": username,
		"userId": user_id,
		"userTag": tag
	}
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

func get_player_inventory(player_id: String, callback: Callable):
	"""Récupère l'inventaire du joueur"""
	faire_requete("GET", "/inventory/player/" + player_id, null, callback)
		
func mettre_a_jour_joueur(player_id: String, data: Dictionary, callback: Callable):
	faire_requete("PUT", "/players/" + player_id, data, callback)

func mettre_a_jour_statut_en_jeu(player_id: String, is_in_game: bool, callback: Callable):
	faire_requete("PUT", "/players/" + player_id + "/ingame?isInGame=" + str(is_in_game).to_lower(), null, callback)

func supprimer_joueur(player_id: String, callback: Callable):
	faire_requete("DELETE", "/players/" + player_id, null, callback)

func recuperer_jeux(callback: Callable):
	faire_requete("GET", "/games", null, callback)

func recuperer_jeux_jouables(callback: Callable):
	faire_requete("GET", "/games/playable", null, callback)

func recuperer_jeu(id_game: String, callback: Callable):
	faire_requete("GET", "/games/" + id_game, null, callback)

func recuperer_jeu_par_nom(game_name: String, callback: Callable):
	faire_requete("GET", "/games/name/" + game_name.uri_encode(), null, callback)

func recuperer_stats_joueur(player_id: String, callback: Callable):
	faire_requete("GET", "/stats/player/" + player_id, null, callback)

func recuperer_stats_jeu(game_id: String, callback: Callable):
	faire_requete("GET", "/stats/game/" + game_id, null, callback)

func recuperer_stats_joueur_jeu(player_id: String, game_id: String, callback: Callable):
	faire_requete("GET", "/stats/player/" + player_id + "/game/" + game_id, null, callback)

func recuperer_classement_score(game_id: String, callback: Callable):
	faire_requete("GET", "/stats/leaderboard/" + game_id, null, callback)

func recuperer_top_leaderboard(game_id: String, callback: Callable, limite: int = 10):
	faire_requete("GET", "/leaderboard/" + game_id + "/top?limit=" + str(limite), null, callback)

func recuperer_rang_joueur(game_id: String, player_id: String, callback: Callable):
	faire_requete("GET", "/leaderboard/" + game_id + "/player/" + player_id + "/rank", null, callback)

# Envoie une demande d'ami (utilise userIdRequester et userIdReceiver)
func envoyer_demande_ami(sender_id: String, receiver_id: String, callback: Callable):
	var url = "/friendships?userIdRequester=" + sender_id + "&userIdReceiver=" + receiver_id
	faire_requete("POST", url, null, callback)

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

# Supprime une amitié par son ID (Integer)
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
		print("[API] Response code: ", response_code)
		print("[API] Response body: ", body_res.get_string_from_utf8())

		var reponse = null
		var succes: bool = response_code in [200, 201, 204]
		
		if body_res.size() > 0:
			var json = JSON.new()
			var parse_result = json.parse(body_res.get_string_from_utf8())
			if parse_result == OK:
				var raw_data = json.data
				if raw_data is Dictionary:
					if not succes:
						# Échec : retourner le message d'erreur
						reponse = {
							"message": raw_data.get("message", "Erreur inconnue"),
							"success": false
						}
					else:
						# Succès : conserver la structure de réponse (souvent ApiResponse)
						reponse = raw_data
				else:
					reponse = raw_data
			else:
				reponse = {
					"message": "Réponse JSON invalide",
					"success": false
				}
		else:
			# Pas de body (204 par ex.)
			reponse = {"success": succes}

		if reponse is Dictionary:
			(reponse as Dictionary)["_status_code"] = response_code

		if callback.is_valid():
			callback.call(succes, reponse)

		if is_instance_valid(requete):
			requete.queue_free()
	)

	requete.request(url, headers, method_int, body)

func _on_request_completed(_result, _response_code, _headers, _body):
	pass

var texture_avatar_cache: Texture2D = null
var avatar_cache_user_id: String = ""

# Téléverse un avatar depuis un fichier local
func televerser_avatar(user_id: String, file_path: String, callback: Callable):
	var file = FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		print("❌ Impossible d'ouvrir le fichier: ", file_path)
		callback.call(false, {"message": "Impossible d'ouvrir le fichier"})
		return
	
	var file_data = file.get_buffer(file.get_length())
	file.close()
	
	# Déterminer le content-type
	var extension = file_path.get_extension().to_lower()
	var content_type = "image/png"
	match extension:
		"jpg", "jpeg":
			content_type = "image/jpeg"
		"png":
			content_type = "image/png"
		"webp":
			content_type = "image/webp"
	
	# Construire le corps multipart
	var boundary = "GodotBoundary" + str(randi())
	var body = PackedByteArray()
	
	# Construire le header de la partie
	var part_header = "--" + boundary + "\r\n"
	part_header += "Content-Disposition: form-data; name=\"file\"; filename=\"" + file_path.get_file() + "\"\r\n"
	part_header += "Content-Type: " + content_type + "\r\n"
	part_header += "\r\n"
	
	body.append_array(part_header.to_utf8_buffer())
	body.append_array(file_data)
	
	var part_footer = "\r\n--" + boundary + "--\r\n"
	body.append_array(part_footer.to_utf8_buffer())
	
	# Envoyer la requête
	var url = URL_BASE + "/utilisateurs/" + user_id + "/avatar"
	var headers = [
		"Content-Type: multipart/form-data; boundary=" + boundary
	]
	if auth_token != "":
		headers.append("Authorization: Bearer " + auth_token)
	
	print("[API] Upload avatar → ", url)
	print("[API] Boundary: ", boundary, " | Body size: ", body.size(), " bytes")
	
	var http = HTTPRequest.new()
	add_child(http)
	
	http.request_completed.connect(func(_result, response_code, _headers_res, body_res):
		var succes = response_code == 200 or response_code == 201
		print("[API] Avatar upload response: ", response_code)
		if not succes and body_res.size() > 0:
			print("[API] Response body: ", body_res.get_string_from_utf8())
		
		# Invalider le cache
		if succes:
			texture_avatar_cache = null
			avatar_cache_user_id = ""
		
		if callback.is_valid():
			callback.call(succes, {})
		http.queue_free()
	)
	
	var error = http.request_raw(url, headers, HTTPClient.METHOD_POST, body)
	if error != OK:
		print("❌ Erreur envoi avatar: ", error)
		http.queue_free()
		callback.call(false, {})

func afficher_mon_avatar(cible_noeud: Node):
	if utilisateur_actuel == null:
		return
	
	var user_id = str(utilisateur_actuel.get("userId"))
	if user_id == "":
		return
	
	# Utiliser le cache si disponible
	if texture_avatar_cache != null and user_id == avatar_cache_user_id:
		_appliquer_texture(cible_noeud, texture_avatar_cache)
		return
	
	_telecharger_avatar(user_id, cible_noeud)

func _telecharger_avatar(user_id: String, cible: Node):
	var url = URL_BASE + "/utilisateurs/" + user_id + "/avatar"
	var http = HTTPRequest.new()
	add_child(http)
	
	http.request_completed.connect(func(result, code, headers, body):
		if code == 200 and body.size() > 0:
			var img = Image.new()
			var err = FAILED
			
			# Essayer les différents formats
			err = img.load_jpg_from_buffer(body)
			if err != OK:
				err = img.load_png_from_buffer(body)
			if err != OK:
				err = img.load_webp_from_buffer(body)
			
			if err == OK:
				var texture = ImageTexture.create_from_image(img)
				texture_avatar_cache = texture
				avatar_cache_user_id = user_id
				_appliquer_texture(cible, texture)
			else:
				print("❌ Format d'image non reconnu pour l'avatar")
		else:
			print("ℹ️ Pas d'avatar trouvé (code: ", code, ")")
		
			http.queue_free()
	)
	
	var headers = []
	if auth_token != "":
		headers.append("Authorization: Bearer " + auth_token)
	
	var error = http.request(url, headers)
	if error != OK:
		print("❌ Erreur technique lancement requête avatar")
		http.queue_free()

func _appliquer_texture(cible: Node, texture: Texture2D):
	if not is_instance_valid(cible): return
		
	if cible is TextureRect:
		cible.texture = texture
	elif cible is TextureButton:
		cible.texture_normal = texture
		cible.texture_pressed = texture
		cible.texture_hover = texture
		cible.texture_disabled = texture
		cible.texture_focused = texture
		cible.ignore_texture_size = true
		cible.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	elif cible is Sprite2D:
		(cible as Sprite2D).texture = texture
		
func charger_image_url(url: String, cible: Control):
	if url == "" or url == null: return
	var http = HTTPRequest.new()
	add_child(http)
	http.request_completed.connect(func(result, code, headers, body):
		if code == 200:
			var img = Image.new()
			var err = img.load_jpg_from_buffer(body)
			if err != OK:
				err = img.load_png_from_buffer(body)
			if err != OK:
				err = img.load_webp_from_buffer(body)
			if err == OK:
				var texture = ImageTexture.create_from_image(img)
				_appliquer_texture(cible, texture)
		http.queue_free()
	)
	var headers_arr = []
	if auth_token != "":
		headers_arr.append("Authorization: Bearer " + auth_token)
	http.request(url, headers_arr)
