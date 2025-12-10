extends Area2D

# Zone de fin de niveau

@onready var game_manager = %GameManager
var finish_screen: CanvasLayer = null
var has_finished: bool = false

func _ready():
	# S'abonner aux signaux multijoueur
	if MultiplayerManager:
		MultiplayerManager.player_finished.connect(_on_player_finished)

func _on_body_entered(body: Node2D) -> void:
	if body.name == "Player" and not has_finished:
		has_finished = true
		print("[Finish] Joueur a atteint la fin!")
		_show_finish_screen()

func _show_finish_screen():
	# Récupérer le score du joueur local
	var local_score = game_manager.score
	var player_name = "Joueur"
	
	if WebSocketClientPlatform.is_ws_connected():
		player_name = WebSocketClientPlatform.player_name
	
	# Vérifier si on est en multijoueur
	var is_multiplayer = WebSocketClientPlatform.is_ws_connected() and MultiplayerManager.is_multiplayer_active
	
	if is_multiplayer:
		# Enregistrer notre score localement
		MultiplayerManager.register_player_finish(WebSocketClientPlatform.get_player_id(), player_name, local_score)
		
		# Envoyer notre score final au serveur
		WebSocketClientPlatform.send_game_finish(local_score)
		
		# Afficher l'écran de classement
		_show_multiplayer_results()
	else:
		# Mode solo - afficher simplement le score
		_show_solo_results(local_score)

func _show_solo_results(score: int):
	# Créer l'écran de fin solo
	var finish_screen = _create_finish_ui()
	
	var title = finish_screen.get_node("Panel/VBoxContainer/Title")
	title.text = "FINISH!"
	
	var content = finish_screen.get_node("Panel/VBoxContainer/Content")
	content.text = "Pièces récupérées: " + str(score)
	
	# Cacher le tableau de classement
	var ranking_container = finish_screen.get_node("Panel/VBoxContainer/RankingContainer")
	ranking_container.visible = false
	
	# Ajouter à la scène
	get_tree().current_scene.add_child(finish_screen)
	
	# Mettre le jeu en pause
	get_tree().paused = true

func _on_player_finished(player_id: String, player_name: String, score: int):
	"""Appelé quand un joueur (distant ou local) arrive à la fin"""
	if finish_screen:
		_update_multiplayer_results()

func _show_multiplayer_results():
	# Créer l'écran de fin multijoueur
	finish_screen = _create_finish_ui()
	
	# Mettre à jour l'affichage initial
	_update_multiplayer_results()
	
	# Ajouter à la scène
	get_tree().current_scene.add_child(finish_screen)
	
	# En multijoueur, on ne met PAS en pause
	# Désactiver le joueur local pour qu'il ne bouge plus
	var player = get_tree().current_scene.get_node_or_null("Player")
	if player:
		player.set_physics_process(false)
		player.set_process_input(false)

func _update_multiplayer_results():
	"""Met à jour l'affichage des résultats multijoueur"""
	if not finish_screen:
		return
	
	var title = finish_screen.get_node("Panel/VBoxContainer/Title")
	var content = finish_screen.get_node("Panel/VBoxContainer/Content")
	var ranking_container = finish_screen.get_node("Panel/VBoxContainer/RankingContainer")
	
	# Récupérer les scores
	var finished_players = MultiplayerManager.get_finished_players()
	var total_players = MultiplayerManager.get_total_player_count()
	
	# Compter combien de joueurs ont fini
	var finished_count = finished_players.size()
	
	if finished_count >= total_players:
		# Tous les joueurs ont fini - afficher le classement final
		title.text = "TERMINÉ!"
		content.text = "Tous les joueurs sont arrivés!"
		_update_ranking_display(ranking_container, finished_players, true)
	else:
		# Attente d'autres joueurs
		title.text = "ARRIVÉE!"
		content.text = "En attente... (" + str(finished_count) + "/" + str(total_players) + ")"
		_update_ranking_display(ranking_container, finished_players, false)

func _create_finish_ui() -> CanvasLayer:
	var canvas = CanvasLayer.new()
	canvas.name = "FinishScreen"
	canvas.layer = 100
	canvas.process_mode = Node.PROCESS_MODE_ALWAYS
	
	# Panel de fond semi-transparent
	var panel = Panel.new()
	panel.name = "Panel"
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	
	# Style du panel
	var style = StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.8)
	panel.add_theme_stylebox_override("panel", style)
	
	canvas.add_child(panel)
	
	# Container principal
	var vbox = VBoxContainer.new()
	vbox.name = "VBoxContainer"
	vbox.set_anchors_preset(Control.PRESET_CENTER)
	vbox.position = Vector2(-150, -200)
	vbox.custom_minimum_size = Vector2(300, 400)
	vbox.add_theme_constant_override("separation", 20)
	panel.add_child(vbox)
	
	# Titre
	var title = Label.new()
	title.name = "Title"
	title.text = "FINISH!"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(title)
	
	# Contenu (score ou message)
	var content = Label.new()
	content.name = "Content"
	content.text = ""
	content.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_theme_font_size_override("font_size", 24)
	vbox.add_child(content)
	
	# Container pour le classement
	var ranking_container = VBoxContainer.new()
	ranking_container.name = "RankingContainer"
	ranking_container.add_theme_constant_override("separation", 10)
	vbox.add_child(ranking_container)
	
	# Label "Classement"
	var ranking_title = Label.new()
	ranking_title.name = "RankingTitle"
	ranking_title.text = "Classement"
	ranking_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ranking_title.add_theme_font_size_override("font_size", 28)
	ranking_title.add_theme_color_override("font_color", Color.WHITE)
	ranking_container.add_child(ranking_title)
	
	# Liste des joueurs
	var ranking_list = VBoxContainer.new()
	ranking_list.name = "RankingList"
	ranking_list.add_theme_constant_override("separation", 5)
	ranking_container.add_child(ranking_list)
	
	# Bouton Quitter
	var quit_button = Button.new()
	quit_button.name = "QuitButton"
	quit_button.text = "Quitter"
	quit_button.custom_minimum_size = Vector2(150, 40)
	quit_button.pressed.connect(_on_quit_pressed)
	quit_button.process_mode = Node.PROCESS_MODE_ALWAYS
	vbox.add_child(quit_button)
	
	return canvas

func _update_ranking_display(ranking_container: VBoxContainer, scores: Dictionary, show_winner: bool):
	var ranking_list = ranking_container.get_node("RankingList")
	
	# Nettoyer la liste
	for child in ranking_list.get_children():
		child.queue_free()
	
	# Trier les joueurs par score décroissant
	var sorted_players = []
	for player_id in scores.keys():
		var player_data = scores[player_id]
		sorted_players.append({
			"id": player_id,
			"name": player_data.get("name", "Joueur"),
			"score": player_data.get("score", 0),
			"finished": player_data.get("finished", false)
		})
	
	sorted_players.sort_custom(func(a, b): return a["score"] > b["score"])
	
	# Afficher chaque joueur
	var rank = 1
	for player in sorted_players:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 15)
		
		# Rang
		var rank_label = Label.new()
		rank_label.text = str(rank) + "."
		rank_label.custom_minimum_size = Vector2(40, 0)
		rank_label.add_theme_font_size_override("font_size", 24)
		
		# Couleur selon le rang (si tous ont fini)
		if show_winner:
			match rank:
				1: 
					rank_label.add_theme_color_override("font_color", Color.GOLD)
					# Ajouter couronne pour le gagnant
					if rank == 1:
						rank_label.text = "👑 1."
				2: rank_label.add_theme_color_override("font_color", Color.SILVER)
				3: rank_label.add_theme_color_override("font_color", Color(0.8, 0.5, 0.2))  # Bronze
		else:
			rank_label.add_theme_color_override("font_color", Color.WHITE)
		
		row.add_child(rank_label)
		
		# Nom du joueur
		var name_label = Label.new()
		name_label.text = player["name"]
		name_label.custom_minimum_size = Vector2(120, 0)
		name_label.add_theme_font_size_override("font_size", 20)
		
		# Mettre en évidence le joueur local
		if player["id"] == WebSocketClientPlatform.get_player_id():
			name_label.add_theme_color_override("font_color", Color.CYAN)
			name_label.text += " (Vous)"
		
		row.add_child(name_label)
		
		# Score
		var score_label = Label.new()
		score_label.text = str(player["score"]) + " 🪙"
		score_label.add_theme_font_size_override("font_size", 20)
		score_label.add_theme_color_override("font_color", Color.YELLOW)
		row.add_child(score_label)
		
		# Statut (arrivé ou en cours)
		if not player.get("finished", true):
			var status_label = Label.new()
			status_label.text = "En cours..."
			status_label.add_theme_font_size_override("font_size", 16)
			status_label.add_theme_color_override("font_color", Color.GRAY)
			row.add_child(status_label)
		
		ranking_list.add_child(row)
		rank += 1

func _on_quit_pressed():
	get_tree().paused = false
	
	# Déconnecter du serveur si en multijoueur
	if WebSocketClientPlatform.is_ws_connected():
		WebSocketClientPlatform.leave_room()
		WebSocketClientPlatform.disconnect_from_server()
		MultiplayerManager.stop_multiplayer()
	
	get_tree().quit()
