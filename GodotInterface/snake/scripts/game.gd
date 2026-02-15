extends Node2D

const TAILLE_CELLULE = 40

const COLONNES_BASE = 20
const LIGNES_BASE = 15

var colonnes: int = COLONNES_BASE
var lignes: int = LIGNES_BASE
var largeur_jeu: int = colonnes * TAILLE_CELLULE
var hauteur_jeu: int = lignes * TAILLE_CELLULE

var offset_x: float = 0.0
var offset_y: float = 0.0

const COULEUR_CLAIRE = Color("#AAD751")
const COULEUR_FONCEE = Color("#A2D149")
const COULEUR_BORDURE = Color("#578A34")

var serpent: Array = []
var direction: Vector2 = Vector2.RIGHT
var prochaine_direction: Vector2 = Vector2.RIGHT

var serpent2: Array = []
var direction2: Vector2 = Vector2.LEFT
var prochaine_direction2: Vector2 = Vector2.LEFT
var serpent2_actif: bool = false

var score: int = 0
var score2: int = 0

var jeu_en_cours: bool = false
var jeu_pause: bool = false

var timer: Timer
var timer2: Timer
var vitesse: float = 0.12
var vitesse2: float = 0.12

var label_fin_jeu: Label
var btn_rejouer: Button
var btn_menu: Button

var pause_overlay: ColorRect
var pause_label: Label
var btn_reprendre: Button
var btn_menu_pause: Button

var snake_renderer: Node
var item_manager: Node
var round_manager: Node
var multiplayer_manager: Node

# traille de la fenêtre
const FENETRE_LARGEUR = 1152
const FENETRE_HAUTEUR = 648

func _ready():
	randomize()
	
	snake_renderer = preload("res://scripts/snake_renderer.gd").new()
	add_child(snake_renderer)
	
	item_manager = preload("res://scripts/item_manager.gd").new()
	add_child(item_manager)
	
	round_manager = preload("res://scripts/round_manager.gd").new()
	add_child(round_manager)
	
	# Initialiser le multiplayer manager avec ENet
	multiplayer_manager = preload("res://scripts/multiplayer_manager_enet.gd").new()
	add_child(multiplayer_manager)
	
	creer_ui()
	connecter_signaux()
	
	# La connexion au serveur ENet a déjà été faite dans salle_attente.gd
	# On initialise juste le multiplayer manager
	if Global.mode_jeu == "en_ligne":
		# IMPORTANT: initialiser le multiplayer manager pour activer le mode en ligne
		multiplayer_manager.initialiser(true)
		# Connecter les signaux
		multiplayer_manager.player_moved.connect(_on_player_moved)
		multiplayer_manager.game_state_updated.connect(_on_game_state_updated)
		multiplayer_manager.player_left_game.connect(_on_player_left)
		multiplayer_manager.game_ended.connect(fin_de_partie)
		multiplayer_manager.items_synced.connect(_on_items_synced)
		multiplayer_manager.item_was_collected.connect(_on_item_was_collected)
	
	initialiser_jeu()

func calculer_taille_map():
	var nb_joueurs = 1
	
	if Global.mode_jeu == "multi":
		nb_joueurs = 2
	elif Global.mode_jeu == "en_ligne":
		# Récupérer le nombre de joueurs connectés
		nb_joueurs = multiplayer.get_peers().size() + 1 # +1 pour nous-mêmes
		nb_joueurs = max(2, nb_joueurs)
	
	match nb_joueurs:
		1:
			colonnes = COLONNES_BASE
			lignes = LIGNES_BASE
		2:
			colonnes = COLONNES_BASE + 5
			lignes = LIGNES_BASE + 3
		3:
			colonnes = COLONNES_BASE + 10
			lignes = LIGNES_BASE + 5
		_:
			colonnes = COLONNES_BASE + 15
			lignes = LIGNES_BASE + 7
	
	largeur_jeu = colonnes * TAILLE_CELLULE
	hauteur_jeu = lignes * TAILLE_CELLULE

func calculer_offset_centrage():
	var taille_fenetre = get_viewport().get_visible_rect().size
	if taille_fenetre.x <= 0 or taille_fenetre.y <= 0:
		taille_fenetre = Vector2(FENETRE_LARGEUR, FENETRE_HAUTEUR)
	
	offset_x = (taille_fenetre.x - largeur_jeu) / 2.0
	offset_y = (taille_fenetre.y - hauteur_jeu) / 2.0
	
	offset_x = max(0, offset_x)
	offset_y = max(0, offset_y)

func creer_ui():
	round_manager.creer_labels(self)
	
	label_fin_jeu = Label.new()
	label_fin_jeu.name = "LabelFinJeu"
	label_fin_jeu.text = "Fin du jeu"
	label_fin_jeu.add_theme_font_size_override("font_size", 64)
	label_fin_jeu.add_theme_color_override("font_color", Color.WHITE)
	label_fin_jeu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_fin_jeu.set_size(Vector2(FENETRE_LARGEUR, 80))
	label_fin_jeu.visible = false
	add_child(label_fin_jeu)
	
	btn_rejouer = Button.new()
	btn_rejouer.text = "REJOUER"
	btn_rejouer.set_size(Vector2(200, 60))
	btn_rejouer.pressed.connect(_on_rejouer_pressed)
	btn_rejouer.visible = false
	add_child(btn_rejouer)
	
	btn_menu = Button.new()
	btn_menu.text = "MENU"
	btn_menu.set_size(Vector2(200, 60))
	btn_menu.pressed.connect(_on_menu_pressed)
	btn_menu.visible = false
	add_child(btn_menu)
	
	# Menu pause
	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0, 0, 0, 0.7)
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.visible = false
	add_child(pause_overlay)
	
	pause_label = Label.new()
	pause_label.text = "PAUSE"
	pause_label.add_theme_font_size_override("font_size", 72)
	pause_label.set_anchors_preset(Control.PRESET_CENTER)
	pause_label.set_position(Vector2(845, 300))
	pause_overlay.add_child(pause_label)
	
	btn_reprendre = Button.new()
	btn_reprendre.text = "Reprendre (Échap)"
	btn_reprendre.set_anchors_preset(Control.PRESET_CENTER)
	btn_reprendre.set_position(Vector2(860, 450))
	btn_reprendre.set_size(Vector2(200, 50))
	btn_reprendre.pressed.connect(_on_reprendre_pressed)
	pause_overlay.add_child(btn_reprendre)
	
	btn_menu_pause = Button.new()
	btn_menu_pause.text = "Menu Principal"
	btn_menu_pause.set_anchors_preset(Control.PRESET_CENTER)
	btn_menu_pause.set_position(Vector2(860, 550))
	btn_menu_pause.set_size(Vector2(200, 50))
	btn_menu_pause.pressed.connect(_on_menu_pause_pressed)
	pause_overlay.add_child(btn_menu_pause)
	
	timer = Timer.new()
	timer.wait_time = vitesse
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
	
	timer2 = Timer.new()
	timer2.wait_time = vitesse2
	timer2.timeout.connect(_on_timer2_timeout)
	add_child(timer2)

func connecter_signaux():
	item_manager.item_spawned.connect(_on_item_spawned)
	item_manager.item_collected.connect(_on_item_collected)
	item_manager.speedboost_effect_ended.connect(_on_speedboost_effect_ended)
	item_manager.speedboost2_effect_ended.connect(_on_speedboost2_effect_ended)
	item_manager.poison_effect_ended.connect(_on_poison_effect_ended)
	item_manager.poison2_effect_ended.connect(_on_poison2_effect_ended)
	
	round_manager.round_started.connect(_on_round_started)
	round_manager.round_ended.connect(_on_round_ended)
	round_manager.match_ended.connect(_on_match_ended)

func initialiser_jeu():
	score = 0
	score2 = 0
	
	calculer_taille_map()
	calculer_offset_centrage()
	item_manager.set_dimensions(colonnes, lignes)
	snake_renderer.set_offset(offset_x, offset_y)
	
	var centre_y = int(lignes / 2)
	serpent = [Vector2(6, centre_y), Vector2(5, centre_y), Vector2(4, centre_y)]
	direction = Vector2.RIGHT
	prochaine_direction = Vector2.RIGHT
	
	serpent2_actif = (Global.mode_jeu == "multi")
	if serpent2_actif:
		serpent2 = [Vector2(colonnes - 7, centre_y), Vector2(colonnes - 6, centre_y), Vector2(colonnes - 5, centre_y)]
		direction2 = Vector2.LEFT
		prochaine_direction2 = Vector2.LEFT
	else:
		serpent2 = []
	
	var est_host = (Global.mode_jeu != "en_ligne") or Global.is_host
	item_manager.initialiser(est_host)
	
	if est_host:
		item_manager.generer_nourriture(serpent, serpent2)
	
	vitesse = item_manager.vitesse_normale
	vitesse2 = item_manager.vitesse_normale
	timer.wait_time = vitesse
	timer2.wait_time = vitesse2
	
	jeu_en_cours = true
	jeu_pause = false
	label_fin_jeu.visible = false
	btn_rejouer.visible = false
	btn_menu.visible = false
	
	if serpent2_actif or Global.mode_jeu == "en_ligne":
		round_manager.initialiser()
		round_manager.demarrer_round()
	
	timer.start()
	if serpent2_actif:
		timer2.start()
	
	queue_redraw()

func _unhandled_input(event):
	if event.is_action_pressed("ui_cancel"):
		toggle_pause()
		return
	
	if not jeu_en_cours or jeu_pause:
		return
	
	if event.is_action_pressed("ui_right") and direction != Vector2.LEFT:
		prochaine_direction = Vector2.RIGHT
	elif event.is_action_pressed("ui_left") and direction != Vector2.RIGHT:
		prochaine_direction = Vector2.LEFT
	elif event.is_action_pressed("ui_up") and direction != Vector2.DOWN:
		prochaine_direction = Vector2.UP
	elif event.is_action_pressed("ui_down") and direction != Vector2.UP:
		prochaine_direction = Vector2.DOWN
	
	if serpent2_actif:
		if event is InputEventKey and event.pressed:
			match event.keycode:
				KEY_D:
					if direction2 != Vector2.LEFT:
						prochaine_direction2 = Vector2.RIGHT
				KEY_A:
					if direction2 != Vector2.RIGHT:
						prochaine_direction2 = Vector2.LEFT
				KEY_W:
					if direction2 != Vector2.DOWN:
						prochaine_direction2 = Vector2.UP
				KEY_S:
					if direction2 != Vector2.UP:
						prochaine_direction2 = Vector2.DOWN

func _on_timer_timeout():
	if not jeu_en_cours or jeu_pause:
		return
	
	direction = prochaine_direction
	
	if item_manager.poison_actif and randf() < 0.45:
		var directions = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		directions.erase(-direction)
		direction = directions[randi() % directions.size()]
	
	var nouvelle_tete = serpent[0] + direction
	
	if nouvelle_tete.x < 0 or nouvelle_tete.x >= colonnes or nouvelle_tete.y < 0 or nouvelle_tete.y >= lignes:
		fin_de_partie("collision_mur", 1)
		return
	
	if nouvelle_tete in serpent or (serpent2_actif and nouvelle_tete in serpent2):
		fin_de_partie("collision_serpent", 1)
		return
	
	serpent.insert(0, nouvelle_tete)
	
	if nouvelle_tete == item_manager.nourriture_pos:
		score += 1
		item_manager.generer_nourriture(serpent, serpent2)
		if Global.mode_jeu == "en_ligne" and Global.is_host:
			multiplayer_manager.envoyer_position_pomme(item_manager.nourriture_pos)
	else:
		serpent.pop_back()
	
	verifier_collision_items(1)
	
	if Global.mode_jeu == "en_ligne":
		multiplayer_manager.envoyer_mouvement(serpent, direction, score)
	
	queue_redraw()

func _on_timer2_timeout():
	if not jeu_en_cours or jeu_pause or not serpent2_actif:
		return
	
	direction2 = prochaine_direction2
	
	if item_manager.poison2_actif and randf() < 0.45:
		var directions = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		directions.erase(-direction2)
		direction2 = directions[randi() % directions.size()]
	
	var nouvelle_tete = serpent2[0] + direction2
	
	if nouvelle_tete.x < 0 or nouvelle_tete.x >= colonnes or nouvelle_tete.y < 0 or nouvelle_tete.y >= lignes:
		fin_de_partie("collision_mur", 2)
		return
	
	if nouvelle_tete in serpent2 or nouvelle_tete in serpent:
		fin_de_partie("collision_serpent", 2)
		return
	
	serpent2.insert(0, nouvelle_tete)
	
	if nouvelle_tete == item_manager.nourriture_pos:
		score2 += 1
		item_manager.generer_nourriture(serpent, serpent2)
	else:
		serpent2.pop_back()
	
	verifier_collision_items(2)
	queue_redraw()

func verifier_collision_items(joueur: int):
	var tete = serpent[0] if joueur == 1 else serpent2[0]
	
	if tete == item_manager.speedboost_pos:
		item_manager.activer_speedboost(joueur)
		if joueur == 1:
			timer.wait_time = item_manager.vitesse_boost
		else:
			timer2.wait_time = item_manager.vitesse_boost
		if Global.mode_jeu == "en_ligne":
			multiplayer_manager.envoyer_item_collected("speedboost")
			multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
	
	if tete == item_manager.bombe_pos:
		item_manager.activer_bombe()
		if Global.mode_jeu == "en_ligne":
			multiplayer_manager.envoyer_item_collected("bombe")
			multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
		fin_de_partie("bombe", joueur)
	
	if tete == item_manager.poison_pos:
		item_manager.activer_poison(joueur)
		if joueur == 1:
			timer.wait_time = item_manager.vitesse_poison
		else:
			timer2.wait_time = item_manager.vitesse_poison
		if Global.mode_jeu == "en_ligne":
			multiplayer_manager.envoyer_item_collected("poison")
			multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)

func fin_de_partie(raison: String = "", perdant: int = 0):
	jeu_en_cours = false
	timer.stop()
	timer2.stop()
	
	if serpent2_actif or Global.mode_jeu == "en_ligne":
		var vainqueur = 2 if perdant == 1 else 1
		var match_termine = round_manager.enregistrer_victoire(vainqueur)
		
		if not match_termine:
			afficher_ecran_fin_round("Joueur " + str(vainqueur))
		else:
			afficher_ecran_fin_partie()
	else:
		label_fin_jeu.text = "Game Over! Score: " + str(score)
		centrer_ui_fin()
		label_fin_jeu.visible = true
		btn_rejouer.text = "REJOUER"
		btn_rejouer.visible = true
		btn_menu.visible = true

func afficher_ecran_fin_round(vainqueur: String):
	label_fin_jeu.text = vainqueur + " gagne ce round!"
	centrer_ui_fin()
	label_fin_jeu.visible = true
	btn_rejouer.text = "ROUND SUIVANT"
	btn_rejouer.visible = true
	btn_menu.visible = true

func afficher_ecran_fin_partie():
	var vainqueur_final = round_manager.obtenir_vainqueur()
	label_fin_jeu.text = vainqueur_final + " remporte la partie!"
	centrer_ui_fin()
	label_fin_jeu.visible = true
	btn_rejouer.text = "NOUVELLE PARTIE"
	btn_rejouer.visible = true
	btn_menu.visible = true
	round_manager.masquer_labels()

func centrer_ui_fin():
	var taille_fenetre = get_viewport().get_visible_rect().size
	if taille_fenetre.x <= 0 or taille_fenetre.y <= 0:
		taille_fenetre = Vector2(FENETRE_LARGEUR, FENETRE_HAUTEUR)
	var centre_x = taille_fenetre.x / 2.0
	var centre_y = taille_fenetre.y / 2.0
	label_fin_jeu.set_size(Vector2(taille_fenetre.x, 80))
	label_fin_jeu.position = Vector2(0, centre_y - 150)
	btn_rejouer.position = Vector2(centre_x - 100, centre_y - 30)
	btn_menu.position = Vector2(centre_x - 100, centre_y + 50)

func _draw():
	for x in range(colonnes):
		for y in range(lignes):
			var couleur = COULEUR_CLAIRE if (x + y) % 2 == 0 else COULEUR_FONCEE
			var rect = Rect2(offset_x + x * TAILLE_CELLULE, offset_y + y * TAILLE_CELLULE, TAILLE_CELLULE, TAILLE_CELLULE)
			draw_rect(rect, couleur)
	
	item_manager.dessiner_items(self, offset_x, offset_y)
	
	if serpent2_actif:
		snake_renderer.dessiner_serpent(self, serpent2, direction2, offset_x, offset_y)
	
	if Global.mode_jeu == "en_ligne":
		for pid in multiplayer_manager.autres_joueurs:
			var joueur = multiplayer_manager.autres_joueurs[pid]
			snake_renderer.dessiner_autre_joueur(self, joueur, offset_x, offset_y)
			if joueur.has("snake") and joueur.snake.size() > 0:
				snake_renderer.dessiner_pseudo(self, joueur.snake[0], joueur.get("playerName", "Joueur"), Color(1.0, 0.5, 0.3), offset_x, offset_y)
	
	snake_renderer.dessiner_serpent(self, serpent, direction, offset_x, offset_y)
	
	if serpent.size() > 0:
		snake_renderer.dessiner_pseudo(self, serpent[0], Global.username, Color(0.3, 0.5, 1.0), offset_x, offset_y)

func _on_item_spawned(item_type: String):
	match item_type:
		"speedboost_spawn":
			if jeu_en_cours and item_manager.speedboost_pos == Vector2(-1, -1):
				item_manager.generer_speedboost(serpent, serpent2)
				if Global.mode_jeu == "en_ligne" and Global.is_host:
					multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
		"bombe_spawn":
			if jeu_en_cours and item_manager.bombe_pos == Vector2(-1, -1):
				item_manager.generer_bombe(serpent, serpent2)
				if Global.mode_jeu == "en_ligne" and Global.is_host:
					multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
		"poison_spawn":
			if jeu_en_cours and item_manager.poison_pos == Vector2(-1, -1):
				item_manager.generer_poison(serpent, serpent2)
				if Global.mode_jeu == "en_ligne" and Global.is_host:
					multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
	queue_redraw()

func _on_item_collected(item_type: String):
	queue_redraw()

func _on_speedboost_effect_ended():
	if not item_manager.poison_actif:
		timer.wait_time = item_manager.vitesse_normale

func _on_speedboost2_effect_ended():
	if not item_manager.poison2_actif:
		timer2.wait_time = item_manager.vitesse_normale

func _on_poison_effect_ended():
	if item_manager.speedboost_actif:
		timer.wait_time = item_manager.vitesse_boost
	else:
		timer.wait_time = item_manager.vitesse_normale

func _on_poison2_effect_ended():
	if item_manager.speedboost2_actif:
		timer2.wait_time = item_manager.vitesse_boost
	else:
		timer2.wait_time = item_manager.vitesse_normale

func _on_round_started(round_num: int):
	pass

func _on_round_ended(winner: String):
	pass

func _on_match_ended(winner: String):
	pass

func _on_player_moved(pid: int, snake_array: Array):
	if Global.is_host and snake_array.size() > 0:
		var tete_autre = snake_array[0]
		
		if tete_autre == item_manager.nourriture_pos:
			item_manager.generer_nourriture(serpent, serpent2)
			multiplayer_manager.envoyer_position_pomme(item_manager.nourriture_pos)
		
		if tete_autre == item_manager.speedboost_pos:
			item_manager.speedboost_pos = Vector2(-1, -1)
			multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
		
		if tete_autre == item_manager.bombe_pos:
			item_manager.bombe_pos = Vector2(-1, -1)
			multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
		
		if tete_autre == item_manager.poison_pos:
			item_manager.poison_pos = Vector2(-1, -1)
			multiplayer_manager.envoyer_items_state(item_manager.speedboost_pos, item_manager.bombe_pos, item_manager.poison_pos)
	
	queue_redraw()

func _on_game_state_updated(nourriture_pos: Vector2):
	if nourriture_pos.x >= 0:
		item_manager.nourriture_pos = nourriture_pos
	queue_redraw()

func _on_player_left(pid: int):
	queue_redraw()

func _on_items_synced(speedboost_pos: Vector2, bombe_pos: Vector2, poison_pos: Vector2):
	item_manager.set_items_state(speedboost_pos, bombe_pos, poison_pos)
	queue_redraw()

func _on_item_was_collected(item_type: String):
	match item_type:
		"speedboost":
			item_manager.speedboost_pos = Vector2(-1, -1)
		"bombe":
			item_manager.bombe_pos = Vector2(-1, -1)
		"poison":
			item_manager.poison_pos = Vector2(-1, -1)
	queue_redraw()

func _on_rejouer_pressed():
	if round_manager.est_match_termine():
		round_manager.reinitialiser()
	initialiser_jeu()

func _on_menu_pressed():
	round_manager.reinitialiser()
	if Global.mode_jeu == "en_ligne":
		get_tree().change_scene_to_file("res://scenes/lobby_en_ligne.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")

func toggle_pause():
	if not jeu_en_cours:
		return
	
	jeu_pause = not jeu_pause
	pause_overlay.visible = jeu_pause
	
	if jeu_pause:
		timer.paused = true
		if serpent2_actif:
			timer2.paused = true
	else:
		timer.paused = false
		if serpent2_actif:
			timer2.paused = false

func _on_reprendre_pressed():
	toggle_pause()

func _on_menu_pause_pressed():
	get_tree().paused = false
	round_manager.reinitialiser()
	if Global.mode_jeu == "en_ligne":
		get_tree().change_scene_to_file("res://scenes/lobby_en_ligne.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
