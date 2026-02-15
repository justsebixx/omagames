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

		requete.queue_free()
	)

	requete.request(url, headers, method_int, body)

func _on_request_completed(_result, _response_code, _headers, _body):
	pass

var texture_avatar_cache: Texture2D = null
var url_avatar_cache: String = ""

func afficher_mon_avatar(cible_noeud: Control):
	if utilisateur_actuel == null:
		return

	if utilisateur_actuel.has("avatar") and utilisateur_actuel["avatar"] != null:
		_traiter_affichage_avatar(utilisateur_actuel["avatar"], cible_noeud)
		
	else:
		print("Avatar inconnu, récupération du profil complet...")
		var user_id = str(utilisateur_actuel.get("userId"))
		
		recuperer_utilisateur(user_id, func(succes, data):
			if succes and data is Dictionary and data.has("data"):
				utilisateur_actuel.merge(data["data"], true)
				
				if utilisateur_actuel.has("avatar") and utilisateur_actuel["avatar"] != null:
					_traiter_affichage_avatar(utilisateur_actuel["avatar"], cible_noeud)
		)

func _traiter_affichage_avatar(url: String, cible_noeud: Control):
	if url == "": return

	if texture_avatar_cache != null and url == url_avatar_cache:
		_appliquer_texture(cible_noeud, texture_avatar_cache)
		return

	_telecharger_et_appliquer(url, cible_noeud)

func _telecharger_et_appliquer(url: String, cible: Control):
	var http = HTTPRequest.new()
	add_child(http)
	
	http.request_completed.connect(func(_result, code, _headers, body):
		if code == 200:
			var img = Image.new()
			var err = FAILED
			
			# 1. TENTATIVE : Charger en JPG
			err = img.load_jpg_from_buffer(body)
			
			# 2. TENTATIVE : Si échec, essayer en PNG
			if err != OK:
				err = img.load_png_from_buffer(body)
				
			# 3. TENTATIVE : Si échec, essayer en WebP (fréquent sur le web)
			if err != OK:
				err = img.load_webp_from_buffer(body)
			
			# VERDICT
			if err == OK:
				var texture = ImageTexture.create_from_image(img)
				
				# Mise en cache
				texture_avatar_cache = texture
				url_avatar_cache = url
				
				# Affichage
				_appliquer_texture(cible, texture)
			else:
				print("❌ Erreur : Format d'image non reconnu pour ", url)
		else:
			print("❌ Erreur téléchargement (Code HTTP ", code, ") : ", url)
		
		http.queue_free()
	)
	
	# ASTUCE : On ajoute un User-Agent pour éviter d'être bloqué par certains sites
	var headers = [
		"User-Agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36"
	]
	
	# Lancer la requête avec les headers
	var error = http.request(url, headers)
	if error != OK:
		print("Erreur technique lancement requête")
		http.queue_free()

func _appliquer_texture(cible: Control, texture: Texture2D):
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
		
func charger_image_url(url: String, cible: Control):
	if url == "" or url == null: return
	_telecharger_et_appliquer(url, cible)

# ==================== INVENTAIRE ====================

func get_player_inventory(player_id: String, callback: Callable):
	"""Récupère l'inventaire du joueur"""
	faire_requete("GET", "/inventory/player/" + player_id, null, callback)

func player_has_item(player_id: String, item_id: int, callback: Callable):
	"""Vérifie si le joueur possède un item"""
	faire_requete("GET", "/inventory/player/" + player_id + "/has/" + str(item_id), null, callback)

func add_item_to_inventory(player_id: String, item_id: int, callback: Callable):
	"""Ajoute un item à l'inventaire du joueur (achat)"""
	faire_requete("POST", "/inventory?playerId=" + player_id + "&itemId=" + str(item_id), null, callback)

func remove_item_from_inventory(player_id: String, item_id: int, callback: Callable):
	"""Retire un item de l'inventaire du joueur"""
	faire_requete("DELETE", "/inventory/player/" + player_id + "/item/" + str(item_id), null, callback)


# ==================== POINTS ====================

func deduct_points(player_id: String, amount: int, callback: Callable, current_total_points: int = -1):
	"""Déduit des points du joueur.
	Essaye plusieurs endpoints possibles; si aucun ne répond et qu'on connaît le total actuel,
	fallback sur PUT /players/{id} avec totalPoints mis à jour.
	"""
	var candidates: PackedStringArray = [
		"/players/" + player_id + "/deduct-points?amount=" + str(amount),
		"/players/" + player_id + "/deductPoints?amount=" + str(amount),
		"/players/" + player_id + "/deduct_points?amount=" + str(amount),
		"/players/" + player_id + "/deduct?amount=" + str(amount),
		"/players/" + player_id + "/points/deduct?amount=" + str(amount)
	]

	_deduct_points_try(player_id, amount, callback, current_total_points, candidates, 0)


func _deduct_points_try(
		player_id: String,
		amount: int,
		callback: Callable,
		current_total_points: int,
		candidates: PackedStringArray,
		index: int
	) -> void:
	if not callback.is_valid():
		return

	if index >= candidates.size():
		# Fallback: mise à jour directe du joueur si possible
		if current_total_points >= 0:
			var new_total: int = current_total_points - amount
			if new_total < 0:
				new_total = 0
			mettre_a_jour_joueur(player_id, {"totalPoints": new_total}, func(s_ok: bool, rep: Variant):
				if callback.is_valid():
					callback.call(s_ok, rep)
			)
			return
		callback.call(false, {"message": "Endpoint de déduction des points introuvable"})
		return

	var endpoint: String = candidates[index]
	faire_requete("PUT", endpoint, null, func(succes: bool, rep: Variant):
		if not callback.is_valid():
			return
		if succes:
			callback.call(true, rep)
		else:
			_deduct_points_try(player_id, amount, callback, current_total_points, candidates, index + 1)
	)
