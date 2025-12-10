extends Control

var api_client = null
var redis_client = null
var parties_liste = []
var refresh_timer: Timer

func _ready():
	api_client = get_node("/root/ApiClient")
	redis_client = get_node("/root/RedisClient")
	creer_interface_lobby()
	
	var player_id = Global.user_id if Global.user_id != "" else Global.username
	redis_client.creer_session(player_id, func(_succes, _data):
		charger_parties()
	)
	
	refresh_timer = Timer.new()
	refresh_timer.wait_time = 5.0
	refresh_timer.timeout.connect(charger_parties)
	add_child(refresh_timer)
	refresh_timer.start()

func _exit_tree():
	if refresh_timer:
		refresh_timer.stop()

func creer_interface_lobby():
	var fond = ColorRect.new()
	fond.color = Color("#87a96b")
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.z_index = -10
	add_child(fond)
	
	var titre = Label.new()
	titre.text = "LOBBY EN LIGNE"
	titre.position = Vector2(250, 30)
	titre.add_theme_font_size_override("font_size", 40)
	titre.add_theme_color_override("font_color", Color.WHITE)
	add_child(titre)

	var label_pseudo = Label.new()
	label_pseudo.name = "LabelPseudo"
	label_pseudo.position = Vector2(50, 80)
	label_pseudo.add_theme_font_size_override("font_size", 18)
	label_pseudo.add_theme_color_override("font_color", Color.WHITE)
	add_child(label_pseudo)
	
	if Global.username != "":
		label_pseudo.text = "Connecté: " + Global.username
	else:
		label_pseudo.text = "Non connecté"

	var scroll = ScrollContainer.new()
	scroll.name = "ScrollParties"
	scroll.position = Vector2(50, 120)
	scroll.size = Vector2(700, 300)
	add_child(scroll)
	
	var liste_parties = VBoxContainer.new()
	liste_parties.name = "ListeParties"
	scroll.add_child(liste_parties)

	var btn_creer = Button.new()
	btn_creer.text = "CRÉER UNE PARTIE"
	btn_creer.position = Vector2(50, 440)
	btn_creer.size = Vector2(200, 50)
	btn_creer.pressed.connect(_on_creer_partie_pressed)
	add_child(btn_creer)
	
	var btn_rafraichir = Button.new()
	btn_rafraichir.text = "RAFRAÎCHIR"
	btn_rafraichir.position = Vector2(270, 440)
	btn_rafraichir.size = Vector2(150, 50)
	btn_rafraichir.pressed.connect(charger_parties)
	add_child(btn_rafraichir)
	
	var btn_retour = Button.new()
	btn_retour.text = "RETOUR"
	btn_retour.position = Vector2(440, 440)
	btn_retour.size = Vector2(150, 50)
	btn_retour.pressed.connect(_on_retour_pressed)
	add_child(btn_retour)
	
	var btn_deconnexion = Button.new()
	btn_deconnexion.text = "DÉCONNEXION"
	btn_deconnexion.position = Vector2(610, 440)
	btn_deconnexion.size = Vector2(140, 50)
	btn_deconnexion.pressed.connect(_on_deconnexion_pressed)
	add_child(btn_deconnexion)
	
	var label_statut = Label.new()
	label_statut.name = "LabelStatut"
	label_statut.text = ""
	label_statut.position = Vector2(50, 510)
	label_statut.add_theme_font_size_override("font_size", 16)
	label_statut.add_theme_color_override("font_color", Color.YELLOW)
	add_child(label_statut)
	
	var label_en_ligne = Label.new()
	label_en_ligne.name = "LabelEnLigne"
	label_en_ligne.text = "Joueurs en ligne: ..."
	label_en_ligne.position = Vector2(550, 80)
	label_en_ligne.add_theme_font_size_override("font_size", 16)
	label_en_ligne.add_theme_color_override("font_color", Color.WHITE)
	add_child(label_en_ligne)
	
	redis_client.nombre_joueurs_en_ligne(func(succes, data):
		if succes:
			var nombre = 0
			if data is int:
				nombre = data
			elif data is Dictionary and data.has("count"):
				nombre = data.get("count", 0)
			elif data is Dictionary and data.has("data"):
				nombre = data.get("data", 0)
			get_node("LabelEnLigne").text = "Joueurs en ligne: " + str(nombre)
	)

func charger_parties():
	afficher_message("Chargement des parties...")
	
	redis_client.faire_requete("GET", "/sessions/online?gameId=snake", null, func(succes, data):
		print("[Lobby] Sessions online snake: ", succes, " - ", data)
		if succes:
			var joueurs = []
			if data is Dictionary and data.has("data"):
				var d = data.get("data")
				if d is Array:
					joueurs = d
			elif data is Array:
				joueurs = data
			
			var rooms = {}
			
			for joueur in joueurs:
				if joueur is Dictionary:
					var room_id = joueur.get("currentRoom", "")
					var player_name = joueur.get("playerName", "Joueur")
					var status = joueur.get("status", "")
					
					if room_id != "" and room_id != null and str(room_id).begins_with("snake-") and status == "playing":
						if not rooms.has(room_id):
							var parts = room_id.split("-")
							var host_name = parts[1] if parts.size() > 1 else player_name
							rooms[room_id] = {
								"roomId": room_id,
								"joueurs": [],
								"host": host_name
							}
						rooms[room_id]["joueurs"].append(player_name)
			
			parties_liste = []
			for room_id in rooms:
				var room = rooms[room_id]
				parties_liste.append({
					"roomId": room_id,
					"host": room["host"],
					"joueurs": room["joueurs"],
					"nb_joueurs": room["joueurs"].size()
				})
			
			afficher_parties()
			if parties_liste.size() == 0:
				afficher_message("Aucune partie en cours")
			else:
				afficher_message("")
		else:
			afficher_message("Aucune partie disponible")
			parties_liste = []
			afficher_parties()
	)
	
	redis_client.nombre_joueurs_en_ligne(func(succes, data):
		if succes and has_node("LabelEnLigne"):
			var nombre = 0
			if data is int:
				nombre = data
			elif data is Dictionary and data.has("count"):
				nombre = data.get("count", 0)
			get_node("LabelEnLigne").text = "Joueurs en ligne: " + str(nombre)
	)

func afficher_parties():
	var liste = get_node("ScrollParties/ListeParties")

	for child in liste.get_children():
		child.queue_free()
	
	if parties_liste.size() == 0:
		var label_vide = Label.new()
		label_vide.text = "Aucune partie disponible. Créez-en une!"
		label_vide.add_theme_font_size_override("font_size", 18)
		label_vide.add_theme_color_override("font_color", Color.WHITE)
		liste.add_child(label_vide)
		return
	
	for partie in parties_liste:
		var container = HBoxContainer.new()
		container.custom_minimum_size = Vector2(680, 50)
		
		var room_id = partie.get("roomId", "?")
		var host = partie.get("host", "Inconnu")
		var nb_joueurs = partie.get("nb_joueurs", 0)
		
		var label = Label.new()
		label.text = "Partie de " + host + " (" + str(nb_joueurs) + "/4 joueurs)"
		label.custom_minimum_size = Vector2(400, 40)
		label.add_theme_font_size_override("font_size", 16)
		label.add_theme_color_override("font_color", Color.WHITE)
		container.add_child(label)
		
		var btn_rejoindre = Button.new()
		btn_rejoindre.text = "REJOINDRE"
		btn_rejoindre.custom_minimum_size = Vector2(120, 40)
		btn_rejoindre.pressed.connect(func(): _on_rejoindre_partie(room_id))
		container.add_child(btn_rejoindre)
		
		liste.add_child(container)

func _on_creer_partie_pressed():
	if Global.username == "":
		afficher_message("Erreur: Vous devez être connecté")
		return
	
	afficher_message("Création de la partie...")
	
	var room_id = "snake-" + Global.username + "-" + str(int(Time.get_unix_time_from_system()))
	
	var player_id = Global.user_id if Global.user_id != "" else Global.username
	
	print("[Lobby] Création partie - player_id: ", player_id, " room_id: ", room_id)
	
	redis_client.creer_session(player_id, func(session_ok, _session_data):
		print("[Lobby] Session créée: ", session_ok)
		if session_ok:
			redis_client.rejoindre_room(room_id, func(succes, _data):
				print("[Lobby] Room rejointe: ", succes)
				if succes:
					# Mettre le statut à "playing" pour être visible dans le lobby
					redis_client.changer_statut_session("playing", func(_s, _d): pass)
					Global.current_room_id = room_id
					Global.is_host = true
					afficher_message("Partie créée! Redirection...")
					await get_tree().create_timer(0.5).timeout
					get_tree().change_scene_to_file("res://scenes/salle_attente.tscn")
				else:
					afficher_message("Erreur lors de la création de la room")
			)
		else:
			afficher_message("Erreur: Impossible de créer la session")
	)

func _on_rejoindre_partie(room_id: String):
	afficher_message("Connexion à la partie...")
	
	var player_id = Global.user_id if Global.user_id != "" else Global.username
	redis_client.creer_session(player_id, func(session_ok, _session_data):
		if session_ok:
			redis_client.rejoindre_room(room_id, func(succes, _data):
				if succes:
					# Mettre le statut à "playing" pour être visible
					redis_client.changer_statut_session("playing", func(_s, _d): pass)
					Global.current_room_id = room_id
					Global.is_host = false
					get_tree().change_scene_to_file("res://scenes/salle_attente.tscn")
				else:
					afficher_message("Erreur: Impossible de rejoindre la partie")
			)
		else:
			afficher_message("Erreur: Impossible de créer la session")
	)

func _on_retour_pressed():
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

func _on_deconnexion_pressed():
	redis_client.supprimer_session()
	api_client.utilisateur_actuel = null
	api_client.joueur_actuel = null
	get_tree().change_scene_to_file("res://scenes/connexion.tscn")

func afficher_message(msg: String):
	if has_node("LabelStatut"):
		get_node("LabelStatut").text = msg
