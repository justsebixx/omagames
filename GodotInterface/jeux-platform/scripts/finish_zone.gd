extends Area2D

# Zone de fin de niveau

const GAME_ID = "platform_game_2025"  # ID du jeu de plateforme dans la base de données

@onready var game_manager = %GameManager

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player":
		print("[Finish] Joueur a atteint la fin!")
		_show_finish_screen()

func _show_finish_screen():
	# Récupérer le score du joueur local
	var local_score = game_manager.score
	var player_name = "Joueur"
	
	if Lobby.is_ws_connected():
		player_name = Lobby.player_info.get("name", "Joueur")
	
	# Enregistrer le score dans la base de données si connecté depuis le panneau
	if Global.player_id != "" and Global.auth_token != "":
		var won = true  # Le joueur a fini le niveau
		print("[Finish] Enregistrement du score: ", local_score, " pour le joueur: ", Global.player_id)
		
		# 1. Récupérer les données actuelles du joueur
		ApiClient.recuperer_joueur(Global.player_id, func(succes_get: bool, player_data: Variant):
			if not succes_get or player_data == null:
				print("[Finish] ✗ Impossible de récupérer les données du joueur")
				return
			
			# 2. Calculer les nouveaux totaux
			var current_total_points = player_data.get("pTotalPoints", 0)
			if current_total_points == null or current_total_points == 0:
				current_total_points = player_data.get("totalPoints", 0)
			var current_total_score = player_data.get("totalScore", 0)
			
			var new_total_points = current_total_points + local_score
			var new_total_score = current_total_score + local_score
			
			print("[Finish] Totaux actuels - Points: ", current_total_points, " Score: ", current_total_score)
			print("[Finish] Nouveaux totaux - Points: ", new_total_points, " Score: ", new_total_score)
			
			# 3. Mettre à jour le joueur avec les nouveaux totaux
			var update_data = {
				"totalPoints": new_total_points,
				"totalScore": new_total_score
			}
			
			ApiClient.mettre_a_jour_joueur(Global.player_id, update_data, func(succes_update: bool, data_update: Variant):
				if succes_update:
					print("[Finish] ✓ Totaux mis à jour avec succès!")
					print("[Finish] TotalPoints: ", new_total_points, " | TotalScore: ", new_total_score)
					
					# 4. Optionnel: enregistrer aussi dans les stats
					ApiClient.enregistrer_partie(Global.player_id, GAME_ID, local_score, won, func(succes_stats: bool, _data_stats: Variant):
						if succes_stats:
							print("[Finish] ✓ Stats de la partie enregistrées")
						else:
							print("[Finish] ⚠ Erreur lors de l'enregistrement des stats (totaux déjà mis à jour)")
					)
				else:
					print("[Finish] ✗ Erreur lors de la mise à jour des totaux")
					if data_update != null:
						print("[Finish] Erreur: ", data_update)
			)
		)
	elif Global.auth_token != "":
		print("[Finish] ⚠ Player ID non disponible, impossible d'enregistrer le score")
		print("[Finish] User ID: ", Global.user_id)
		print("[Finish] Token présent: ", Global.auth_token != "")
	else:
		print("[Finish] Mode hors ligne, score non enregistré")
	
	# Vérifier si on est en multijoueur
	var is_multiplayer = Lobby.is_ws_connected() and MultiplayerManager.is_multiplayer_active
	
	if is_multiplayer:
		# Envoyer notre score final au serveur
		MultiplayerManager.notify_game_finish(player_name, local_score)
		
		# Afficher l'écran de classement
		_show_multiplayer_results(player_name, local_score)
	else:
		# Mode solo - afficher simplement le score
		_show_solo_results(local_score)

func _show_solo_results(score: int):
	# Créer l'écran de fin solo
	var finish_screen = _create_finish_ui()
	
	var title = finish_screen.get_node("Panel/CenterPanel/MarginContainer/VBoxContainer/Title")
	title.text = "FINISH!"
	
	var content = finish_screen.get_node("Panel/CenterPanel/MarginContainer/VBoxContainer/Content")
	content.text = "Pièces récupérées: " + str(score)
	
	# Cacher le tableau de classement
	var ranking_container = finish_screen.get_node("Panel/CenterPanel/MarginContainer/VBoxContainer/RankingContainer")
	ranking_container.visible = false
	
	# Ajouter à la scène
	get_tree().current_scene.add_child(finish_screen)
	
	# Mettre le jeu en pause
	get_tree().paused = true

func _show_multiplayer_results(player_name: String, local_score: int):
	# Créer l'écran de fin multijoueur
	var finish_screen = _create_finish_ui()
	
	var title = finish_screen.get_node("Panel/CenterPanel/MarginContainer/VBoxContainer/Title")
	title.text = "FINISH!"
	
	var content = finish_screen.get_node("Panel/CenterPanel/MarginContainer/VBoxContainer/Content")
	content.text = "En attente des autres joueurs..."
	
	# Récupérer les scores de tous les joueurs
	var all_scores = MultiplayerManager.get_all_player_scores()
	
	# Ajouter notre propre score
	all_scores[Lobby.get_my_id()] = {
		"name": player_name,
		"score": local_score
	}
	
	# Afficher le classement
	var ranking_container = finish_screen.get_node("Panel/CenterPanel/MarginContainer/VBoxContainer/RankingContainer")
	_update_ranking_display(ranking_container, all_scores)
	
	# Ajouter à la scène
	get_tree().current_scene.add_child(finish_screen)
	
	# En multijoueur, on ne met PAS en pause pour continuer à envoyer les positions des plateformes
	# Le joueur local est juste bloqué visuellement par l'écran de fin
	# Désactiver le joueur local pour qu'il ne bouge plus
	var player = get_tree().current_scene.get_node_or_null("Player")
	if player:
		player.set_physics_process(false)
		player.set_process_input(false)

func _create_finish_ui() -> CanvasLayer:
	var canvas = CanvasLayer.new()
	canvas.name = "FinishScreen"
	canvas.layer = 100
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Panel de fond semi-transparent
	var background = Panel.new()
	background.name = "Panel"
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Style du fond
	var bg_style = StyleBoxFlat.new()
	bg_style.bg_color = Color(0, 0, 0, 0.85)
	background.add_theme_stylebox_override("panel", bg_style)
	
	canvas.add_child(background)
	
	# Panel central avec style amélioré
	var center_panel = Panel.new()
	center_panel.name = "CenterPanel"
	center_panel.set_anchors_preset(Control.PRESET_CENTER)
	center_panel.position = Vector2(-300, -280)
	center_panel.custom_minimum_size = Vector2(600, 560)
	
	# Style du panel central avec bordure et coins arrondis
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.12, 0.12, 0.15, 0.95)
	panel_style.border_width_left = 3
	panel_style.border_width_top = 3
	panel_style.border_width_right = 3
	panel_style.border_width_bottom = 3
	panel_style.border_color = Color(0.8, 0.7, 0.3, 1)  # Bordure dorée
	panel_style.corner_radius_top_left = 15
	panel_style.corner_radius_top_right = 15
	panel_style.corner_radius_bottom_left = 15
	panel_style.corner_radius_bottom_right = 15
	panel_style.shadow_size = 10
	panel_style.shadow_color = Color(0, 0, 0, 0.5)
	center_panel.add_theme_stylebox_override("panel", panel_style)
	
	background.add_child(center_panel)
	
	# Container principal avec marges
	var margin = MarginContainer.new()
	margin.name = "MarginContainer"
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 30)
	margin.add_theme_constant_override("margin_right", 30)
	margin.add_theme_constant_override("margin_top", 30)
	margin.add_theme_constant_override("margin_bottom", 30)
	center_panel.add_child(margin)
	
	var vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.add_theme_constant_override("separation", 25)
	margin.add_child(vbox)
	
	# Titre avec effet
	var title = Label.new()
	title.name = "Title"
	title.text = "NIVEAU TERMINÉ !"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 42)
	title.add_theme_color_override("font_color", Color(1, 0.84, 0, 1))  # Or
	title.add_theme_color_override("font_outline_color", Color(0.3, 0.2, 0, 1))
	title.add_theme_constant_override("outline_size", 3)
	vbox.add_child(title)
	
	# Ligne de séparation décorative
	var separator1 = ColorRect.new()
	separator1.custom_minimum_size = Vector2(0, 2)
	separator1.color = Color(0.8, 0.7, 0.3, 0.5)
	vbox.add_child(separator1)
	
	# Contenu (score ou message)
	var content = Label.new()
	content.name = "Content"
	content.text = ""
	content.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_theme_font_size_override("font_size", 22)
	content.add_theme_color_override("font_color", Color(0.9, 0.9, 1, 1))
	vbox.add_child(content)
	
	# Container pour le classement avec fond
	var ranking_container = VBoxContainer.new()
	ranking_container.name = "RankingContainer"
	ranking_container.add_theme_constant_override("separation", 15)
	vbox.add_child(ranking_container)
	
	# Label "Classement"
	var ranking_title = Label.new()
	ranking_title.name = "RankingTitle"
	ranking_title.text = "CLASSEMENT"
	ranking_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ranking_title.add_theme_font_size_override("font_size", 32)
	ranking_title.add_theme_color_override("font_color", Color(1, 0.84, 0, 1))
	ranking_title.add_theme_color_override("font_outline_color", Color(0.2, 0.2, 0.2, 1))
	ranking_title.add_theme_constant_override("outline_size", 2)
	ranking_container.add_child(ranking_title)
	
	# Panel pour la liste du classement
	var ranking_panel = Panel.new()
	ranking_panel.name = "RankingPanel"
	var ranking_panel_style = StyleBoxFlat.new()
	ranking_panel_style.bg_color = Color(0.08, 0.08, 0.1, 0.8)
	ranking_panel_style.corner_radius_top_left = 10
	ranking_panel_style.corner_radius_top_right = 10
	ranking_panel_style.corner_radius_bottom_left = 10
	ranking_panel_style.corner_radius_bottom_right = 10
	ranking_panel_style.border_width_left = 1
	ranking_panel_style.border_width_top = 1
	ranking_panel_style.border_width_right = 1
	ranking_panel_style.border_width_bottom = 1
	ranking_panel_style.border_color = Color(0.3, 0.3, 0.35, 1)
	ranking_panel.add_theme_stylebox_override("panel", ranking_panel_style)
	ranking_container.add_child(ranking_panel)
	
	# Margin pour la liste
	var ranking_margin = MarginContainer.new()
	ranking_margin.name = "MarginContainer"
	ranking_margin.add_theme_constant_override("margin_left", 15)
	ranking_margin.add_theme_constant_override("margin_right", 15)
	ranking_margin.add_theme_constant_override("margin_top", 15)
	ranking_margin.add_theme_constant_override("margin_bottom", 15)
	ranking_panel.add_child(ranking_margin)
	
	# Liste des joueurs
	var ranking_list = VBoxContainer.new()
	ranking_list.name = "RankingList"
	ranking_list.add_theme_constant_override("separation", 8)
	ranking_margin.add_child(ranking_list)
	
	# Spacer flexible
	var spacer = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)
	
	# Bouton Retour au menu stylisé
	var button_container = HBoxContainer.new()
	button_container.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(button_container)
	
	var quit_button = Button.new()
	quit_button.name = "QuitButton"
	quit_button.text = "Retour au menu"
	quit_button.custom_minimum_size = Vector2(250, 50)
	quit_button.pressed.connect(_on_quit_pressed)
	quit_button.process_mode = Node.PROCESS_MODE_ALWAYS
	quit_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	# Style du bouton
	var button_style = StyleBoxFlat.new()
	button_style.bg_color = Color(0.2, 0.5, 0.8, 1)
	button_style.corner_radius_top_left = 10
	button_style.corner_radius_top_right = 10
	button_style.corner_radius_bottom_left = 10
	button_style.corner_radius_bottom_right = 10
	quit_button.add_theme_stylebox_override("normal", button_style)
	
	var button_hover = button_style.duplicate()
	button_hover.bg_color = Color(0.25, 0.6, 0.9, 1)
	quit_button.add_theme_stylebox_override("hover", button_hover)
	
	var button_pressed = button_style.duplicate()
	button_pressed.bg_color = Color(0.15, 0.4, 0.7, 1)
	quit_button.add_theme_stylebox_override("pressed", button_pressed)
	
	quit_button.add_theme_font_size_override("font_size", 22)
	quit_button.add_theme_color_override("font_color", Color.WHITE)
	
	button_container.add_child(quit_button)
	
	return canvas

func _update_ranking_display(ranking_container: VBoxContainer, scores: Dictionary):
	var ranking_list = ranking_container.get_node("RankingPanel/MarginContainer/RankingList")
	
	# Nettoyer la liste
	for child in ranking_list.get_children():
		child.queue_free()
	
	# Trier les joueurs par score décroissant
	var sorted_players = []
	for player_id in scores.keys():
		sorted_players.append({
			"id": player_id,
			"name": scores[player_id].get("name", "Joueur"),
			"score": scores[player_id].get("score", 0)
		})
	
	sorted_players.sort_custom(func(a, b): return a["score"] > b["score"])
	
	# Afficher chaque joueur avec un design amélioré
	var rank = 1
	for player in sorted_players:
		# Panel pour chaque ligne
		var row_panel = Panel.new()
		var row_style = StyleBoxFlat.new()
		
		# Couleur de fond selon le rang
		match rank:
			1: 
				row_style.bg_color = Color(1, 0.84, 0, 0.15)  # Or transparent
			2:
				row_style.bg_color = Color(0.75, 0.75, 0.75, 0.15)  # Argent transparent
			3:
				row_style.bg_color = Color(0.8, 0.5, 0.2, 0.15)  # Bronze transparent
			_:
				# Couleurs alternées pour les autres
				if rank % 2 == 0:
					row_style.bg_color = Color(0.15, 0.15, 0.18, 0.6)
				else:
					row_style.bg_color = Color(0.12, 0.12, 0.15, 0.6)
		
		row_style.corner_radius_top_left = 8
		row_style.corner_radius_top_right = 8
		row_style.corner_radius_bottom_left = 8
		row_style.corner_radius_bottom_right = 8
		
		# Bordure pour le podium
		if rank <= 3:
			row_style.border_width_left = 2
			row_style.border_width_right = 2
			row_style.border_width_top = 2
			row_style.border_width_bottom = 2
			match rank:
				1: row_style.border_color = Color(1, 0.84, 0, 0.8)  # Or
				2: row_style.border_color = Color(0.75, 0.75, 0.75, 0.8)  # Argent
				3: row_style.border_color = Color(0.8, 0.5, 0.2, 0.8)  # Bronze
		
		row_panel.add_theme_stylebox_override("panel", row_style)
		row_panel.custom_minimum_size = Vector2(0, 45)
		
		# Margin pour le contenu de la ligne
		var row_margin = MarginContainer.new()
		row_margin.add_theme_constant_override("margin_left", 15)
		row_margin.add_theme_constant_override("margin_right", 15)
		row_margin.add_theme_constant_override("margin_top", 8)
		row_margin.add_theme_constant_override("margin_bottom", 8)
		row_panel.add_child(row_margin)
		
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 15)
		row_margin.add_child(row)
		
		# Médaille ou numéro de rang
		var rank_label = Label.new()
		rank_label.custom_minimum_size = Vector2(50, 0)
		rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		
		# Emoji médailles pour le podium
		match rank:
			1: 
				rank_label.text = "🥇"
				rank_label.add_theme_font_size_override("font_size", 28)
			2: 
				rank_label.text = "🥈"
				rank_label.add_theme_font_size_override("font_size", 26)
			3: 
				rank_label.text = "🥉"
				rank_label.add_theme_font_size_override("font_size", 24)
			_:
				rank_label.text = str(rank) + "."
				rank_label.add_theme_font_size_override("font_size", 22)
				rank_label.add_theme_color_override("font_color", Color(0.7, 0.7, 0.7, 1))
		
		row.add_child(rank_label)
		
		# Nom du joueur
		var name_label = Label.new()
		name_label.text = player["name"]
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.add_theme_font_size_override("font_size", 22)
		
		# Couleur du nom selon le rang
		match rank:
			1: name_label.add_theme_color_override("font_color", Color(1, 0.9, 0.4, 1))
			2: name_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.9, 1))
			3: name_label.add_theme_color_override("font_color", Color(0.9, 0.65, 0.35, 1))
			_: name_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.95, 1))
		
		# Gras pour les 3 premiers
		if rank <= 3:
			name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			name_label.add_theme_constant_override("outline_size", 1)
		
		row.add_child(name_label)
		
		# Score avec icône
		var score_container = HBoxContainer.new()
		score_container.add_theme_constant_override("separation", 8)
		
		var coin_icon = Label.new()
		coin_icon.text = "🪙"
		coin_icon.add_theme_font_size_override("font_size", 20)
		score_container.add_child(coin_icon)
		
		var score_label = Label.new()
		score_label.text = str(player["score"])
		score_label.custom_minimum_size = Vector2(60, 0)
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_label.add_theme_font_size_override("font_size", 22)
		
		# Couleur du score
		match rank:
			1: score_label.add_theme_color_override("font_color", Color(1, 0.9, 0.2, 1))
			2: score_label.add_theme_color_override("font_color", Color(0.9, 0.9, 1, 1))
			3: score_label.add_theme_color_override("font_color", Color(1, 0.8, 0.4, 1))
			_: score_label.add_theme_color_override("font_color", Color(1, 0.95, 0.6, 1))
		
		if rank <= 3:
			score_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			score_label.add_theme_constant_override("outline_size", 1)
		
		score_container.add_child(score_label)
		row.add_child(score_container)
		
		ranking_list.add_child(row_panel)
		rank += 1


func _on_quit_pressed():
	get_tree().paused = false
	
	# Déconnecter du serveur si en multijoueur
	if Lobby.is_ws_connected():
		Lobby.leave_room()
		Lobby.disconnect_from_server()
		MultiplayerManager.stop_multiplayer()
	
	# Retourner au menu lobby
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
