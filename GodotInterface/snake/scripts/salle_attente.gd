extends Control

var redis_client = null
var refresh_timer: Timer
var heartbeat_timer: Timer
var joueurs_dans_room = []
var is_ready = false
var enet_connected = false

func _ready():
	redis_client = get_node("/root/RedisClient")
	creer_interface()
	charger_joueurs()
	
	# Se connecter au serveur ENet pour le chat et le multiplayer
	_connect_to_enet()
	
	refresh_timer = Timer.new()
	refresh_timer.wait_time = 1.5
	refresh_timer.timeout.connect(charger_joueurs)
	add_child(refresh_timer)
	refresh_timer.start()

	heartbeat_timer = Timer.new()
	heartbeat_timer.wait_time = 10.0
	heartbeat_timer.timeout.connect(func(): redis_client.heartbeat())
	add_child(heartbeat_timer)
	heartbeat_timer.start()

func _exit_tree():
	if refresh_timer:
		refresh_timer.stop()
	if heartbeat_timer:
		heartbeat_timer.stop()
	# Déconnexion ENet
	if enet_connected and has_node("/root/Lobby"):
		Lobby.leave_enet_room()
		Lobby.disconnect_from_game()

func _connect_to_enet():
	"""Se connecte au serveur ENet pour le chat et le multiplayer"""
	if not has_node("/root/Lobby"):
		print("[SalleAttente] Erreur: Lobby autoload introuvable")
		return
	
	Lobby.set_player_name(Global.username if Global.username != "" else "Joueur")
	print("[SalleAttente] Connexion au serveur ENet...")
	
	var result = Lobby.join_game()
	if result == OK:
		# Attendre la confirmation de connexion
		await Lobby.connection_succeeded
		print("[SalleAttente] Connecté au serveur ENet!")
		enet_connected = true
		
		# Enregistrer le joueur sur le serveur
		Lobby.register_on_server(Global.username)
		
		# Rejoindre la room ENet
		await get_tree().create_timer(0.3).timeout
		if Global.is_host:
			print("[SalleAttente] Création room ENet: ", Global.current_room_id)
			Lobby.create_enet_room(Global.current_room_id, "snake")
		else:
			print("[SalleAttente] Rejoindre room ENet: ", Global.current_room_id)
			Lobby.join_enet_room(Global.current_room_id)
	else:
		print("[SalleAttente] Erreur connexion ENet: ", result)
		enet_connected = false

func creer_interface():
	var fond = ColorRect.new()
	fond.color = Color(0.1, 0.15, 0.1, 1)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	
	var panel = Panel.new()
	panel.custom_minimum_size = Vector2(500, 400)
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-250, -200)
	
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0.15, 0.2, 0.15, 1)
	style.border_color = Color(0.3, 0.5, 0.3, 1)
	style.set_border_width_all(3)
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	
	var titre = Label.new()
	titre.text = "SALLE D'ATTENTE"
	titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	titre.position = Vector2(0, 20)
	titre.size = Vector2(500, 40)
	titre.add_theme_font_size_override("font_size", 28)
	titre.add_theme_color_override("font_color", Color(0.4, 0.8, 0.4, 1))
	panel.add_child(titre)
	
	var label_room = Label.new()
	label_room.name = "LabelRoom"
	label_room.text = "Room: " + Global.current_room_id
	label_room.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_room.position = Vector2(0, 60)
	label_room.size = Vector2(500, 25)
	label_room.add_theme_font_size_override("font_size", 14)
	label_room.add_theme_color_override("font_color", Color(0.7, 0.8, 0.7, 1))
	panel.add_child(label_room)

	var label_joueurs_titre = Label.new()
	label_joueurs_titre.text = "Joueurs dans la partie:"
	label_joueurs_titre.position = Vector2(30, 100)
	label_joueurs_titre.add_theme_font_size_override("font_size", 18)
	label_joueurs_titre.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
	panel.add_child(label_joueurs_titre)
	
	var scroll = ScrollContainer.new()
	scroll.name = "ScrollJoueurs"
	scroll.position = Vector2(30, 130)
	scroll.size = Vector2(440, 150)
	panel.add_child(scroll)
	
	var liste_joueurs = VBoxContainer.new()
	liste_joueurs.name = "ListeJoueurs"
	scroll.add_child(liste_joueurs)

	var btn_ready = Button.new()
	btn_ready.name = "BtnReady"
	btn_ready.text = "PRÊT"
	btn_ready.position = Vector2(30, 300)
	btn_ready.size = Vector2(200, 50)
	btn_ready.add_theme_font_size_override("font_size", 20)
	
	var style_btn = StyleBoxFlat.new()
	style_btn.bg_color = Color(0.2, 0.5, 0.2, 1)
	style_btn.border_color = Color(0.3, 0.7, 0.3, 1)
	style_btn.set_border_width_all(2)
	style_btn.corner_radius_top_left = 8
	style_btn.corner_radius_top_right = 8
	style_btn.corner_radius_bottom_left = 8
	style_btn.corner_radius_bottom_right = 8
	btn_ready.add_theme_stylebox_override("normal", style_btn)
	btn_ready.pressed.connect(_on_ready_pressed)
	panel.add_child(btn_ready)
	
	var btn_quitter = Button.new()
	btn_quitter.text = "QUITTER"
	btn_quitter.position = Vector2(270, 300)
	btn_quitter.size = Vector2(200, 50)
	btn_quitter.add_theme_font_size_override("font_size", 20)
	
	var style_btn_quit = StyleBoxFlat.new()
	style_btn_quit.bg_color = Color(0.5, 0.2, 0.2, 1)
	style_btn_quit.border_color = Color(0.7, 0.3, 0.3, 1)
	style_btn_quit.set_border_width_all(2)
	style_btn_quit.corner_radius_top_left = 8
	style_btn_quit.corner_radius_top_right = 8
	style_btn_quit.corner_radius_bottom_left = 8
	style_btn_quit.corner_radius_bottom_right = 8
	btn_quitter.add_theme_stylebox_override("normal", style_btn_quit)
	btn_quitter.pressed.connect(_on_quitter_pressed)
	panel.add_child(btn_quitter)

	var label_statut = Label.new()
	label_statut.name = "LabelStatut"
	label_statut.text = "En attente des joueurs..."
	label_statut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_statut.position = Vector2(0, 360)
	label_statut.size = Vector2(500, 30)
	label_statut.add_theme_font_size_override("font_size", 16)
	label_statut.add_theme_color_override("font_color", Color(0.9, 0.7, 0.3, 1))
	panel.add_child(label_statut)

func charger_joueurs():
	if Global.current_room_id == "":
		return
	
	# Utiliser le nouvel endpoint qui retourne les joueurs avec leur nom et statut ready
	redis_client.faire_requete("GET", "/sessions/room/" + Global.current_room_id + "/players", null, func(succes, data):
		print("[SalleAttente] Joueurs dans room: ", succes, " - ", data)
		if succes:
			var joueurs = []
			var mon_session_id = redis_client.session_id_actuel
			
			if data is Dictionary and data.has("data"):
				var players_data = data.get("data", [])
				if players_data is Array:
					for player in players_data:
						if player is Dictionary:
							# Nouveau format avec playerName et isReady
							var session_id = player.get("sessionId", "")
							if session_id != mon_session_id:
								joueurs.append({
									"playerId": player.get("playerId", ""),
									"playerName": player.get("playerName", "Joueur"),
									"isReady": player.get("isReady", false),
									"status": player.get("status", "online")
								})
						elif player is String:
							# Ancien format (juste les IDs)
							if player != mon_session_id:
								joueurs.append({
									"playerId": player,
									"playerName": "Joueur",
									"isReady": false,
									"status": "online"
								})
			
			joueurs_dans_room = joueurs
			afficher_joueurs()
			verifier_tous_ready()
	)

func afficher_joueurs():
	var liste = get_node("Panel/ScrollJoueurs/ListeJoueurs") if has_node("Panel/ScrollJoueurs/ListeJoueurs") else null
	if liste == null:
		for child in get_children():
			if child is Panel:
				for subchild in child.get_children():
					if subchild.name == "ScrollJoueurs":
						liste = subchild.get_node("ListeJoueurs")
						break
	
	if liste == null:
		return
	
	for child in liste.get_children():
		child.queue_free()
	
	var local_container = HBoxContainer.new()
	local_container.custom_minimum_size = Vector2(400, 35)
	
	var local_label = Label.new()
	local_label.text = Global.username + " (vous)"
	local_label.custom_minimum_size = Vector2(300, 30)
	local_label.add_theme_font_size_override("font_size", 16)
	local_label.add_theme_color_override("font_color", Color(0.5, 1, 0.5, 1))
	local_container.add_child(local_label)
	
	var local_status = Label.new()
	local_status.text = "✓ PRÊT" if is_ready else "⏳ En attente"
	local_status.add_theme_font_size_override("font_size", 14)
	local_status.add_theme_color_override("font_color", Color(0.3, 1, 0.3, 1) if is_ready else Color(1, 0.8, 0.3, 1))
	local_container.add_child(local_status)
	
	liste.add_child(local_container)

	for joueur in joueurs_dans_room:
		if joueur is Dictionary:
			var player_name = joueur.get("playerName", "Joueur")
			var is_player_ready = joueur.get("isReady", false)
			
			var container = HBoxContainer.new()
			container.custom_minimum_size = Vector2(400, 35)
			
			var label = Label.new()
			label.text = player_name
			label.custom_minimum_size = Vector2(300, 30)
			label.add_theme_font_size_override("font_size", 16)
			label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9, 1))
			container.add_child(label)
			
			var status_label = Label.new()
			status_label.text = "✓ PRÊT" if is_player_ready else "⏳ En attente"
			status_label.add_theme_font_size_override("font_size", 14)
			status_label.add_theme_color_override("font_color", Color(0.3, 1, 0.3, 1) if is_player_ready else Color(1, 0.8, 0.3, 1))
			container.add_child(status_label)
			
			liste.add_child(container)

func verifier_tous_ready():
	if not is_ready:
		return
	
	if not is_inside_tree():
		return
	
	var tous_ready = true
	var nb_joueurs = 1 + joueurs_dans_room.size() # Nous + les autres joueurs
	
	for joueur in joueurs_dans_room:
		if joueur is Dictionary:
			var is_player_ready = joueur.get("isReady", false)
			if not is_player_ready:
				tous_ready = false
	
	var label_statut = null
	for child in get_children():
		if child is Panel:
			for subchild in child.get_children():
				if subchild.name == "LabelStatut":
					label_statut = subchild
					break
	
	if label_statut:
		if tous_ready and nb_joueurs >= 2:
			label_statut.text = "Tous prêts! Lancement..."
			label_statut.add_theme_color_override("font_color", Color(0.3, 1, 0.3, 1))
			# Lancer après un délai
			var timer = get_tree().create_timer(1.5)
			if timer:
				await timer.timeout
				lancer_partie()
		elif is_ready:
			label_statut.text = "Vous êtes prêt. En attente des autres..."
		else:
			label_statut.text = "En attente des joueurs..."

func _on_ready_pressed():
	is_ready = !is_ready

	var btn = null
	for child in get_children():
		if child is Panel:
			for subchild in child.get_children():
				if subchild.name == "BtnReady":
					btn = subchild
					break
	
	if btn:
		if is_ready:
			btn.text = "ANNULER"
			var style = btn.get_theme_stylebox("normal").duplicate()
			style.bg_color = Color(0.5, 0.5, 0.2, 1)
			btn.add_theme_stylebox_override("normal", style)
		else:
			btn.text = "PRÊT"
			var style = btn.get_theme_stylebox("normal").duplicate()
			style.bg_color = Color(0.2, 0.5, 0.2, 1)
			btn.add_theme_stylebox_override("normal", style)

	# Utiliser le nouvel endpoint /ready
	redis_client.set_ready(is_ready, func(succes, _data):
		print("[SalleAttente] Ready changé: ", is_ready, " - Succès: ", succes)
	)
	
	afficher_joueurs()
	verifier_tous_ready()

func _on_quitter_pressed():
	# Quitter la room ENet si connecté
	if has_node("/root/Lobby"):
		Lobby.leave_enet_room()
		Lobby.disconnect_from_game()
	
	redis_client.quitter_room(Global.current_room_id, func(_s, _d):
		# Remettre le statut à "online" quand on quitte la room
		redis_client.changer_statut_session("online", func(_s2, _d2): pass )
		Global.current_room_id = ""
		Global.is_host = false
		get_tree().change_scene_to_file("res://scenes/lobby_en_ligne.tscn")
	)

func afficher_message(msg: String):
	var label_statut = null
	for child in get_children():
		if child is Panel:
			for subchild in child.get_children():
				if subchild.name == "LabelStatut":
					label_statut = subchild
					break
	if label_statut:
		label_statut.text = msg

func lancer_partie():
	# La connexion ENet est déjà établie, on lance directement le jeu
	afficher_message("Lancement de la partie...")
	Global.mode_jeu = "en_ligne"
	Global.game_mode = "en_ligne"
	get_tree().change_scene_to_file("res://scenes/game.tscn")
