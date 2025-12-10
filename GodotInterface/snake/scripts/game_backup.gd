extends Node2D

const TAILLE_CELLULE = 40
const COLONNES = 20
const LIGNES = 15
const LARGEUR_JEU = COLONNES * TAILLE_CELLULE
const HAUTEUR_JEU = LIGNES * TAILLE_CELLULE

const COULEUR_CLAIRE = Color("#AAD751")
const COULEUR_FONCEE = Color("#A2D149")
const COULEUR_BORDURE = Color("#578A34")

var tex_head_up: Texture2D
var tex_head_down: Texture2D
var tex_head_left: Texture2D
var tex_head_right: Texture2D
var tex_tail_up: Texture2D
var tex_tail_down: Texture2D
var tex_tail_left: Texture2D
var tex_tail_right: Texture2D
var tex_body_horizontal: Texture2D
var tex_body_vertical: Texture2D
var tex_body_topleft: Texture2D
var tex_body_topright: Texture2D
var tex_body_bottomleft: Texture2D
var tex_body_bottomright: Texture2D
var tex_apple: Texture2D
var tex_speedboost: Texture2D
var tex_bombe: Texture2D
var tex_poison: Texture2D

var speedboost_pos: Vector2 = Vector2(-1, -1)
var speedboost_actif: bool = false
var speedboost2_actif: bool = false
var speedboost_despawn_timer: Timer
var speedboost_spawn_timer: Timer
var speedboost_effect_timer: Timer
var speedboost2_effect_timer: Timer
var vitesse_normale: float = 0.12
var vitesse_boost: float = 0.06
var speedboost_sound: AudioStreamPlayer

var bombe_pos: Vector2 = Vector2(-1, -1)
var bombe_spawn_timer: Timer
var bombe_despawn_timer: Timer
var bombe_sound: AudioStreamPlayer

var poison_pos: Vector2 = Vector2(-1, -1)
var poison_spawn_timer: Timer
var poison_despawn_timer: Timer
var poison_effect_timer: Timer
var poison2_effect_timer: Timer
var poison_actif: bool = false
var poison2_actif: bool = false
var poison_sound: AudioStreamPlayer
var vitesse_poison: float = 0.25

var serpent: Array = []
var direction: Vector2 = Vector2.RIGHT
var prochaine_direction: Vector2 = Vector2.RIGHT

var serpent2: Array = []
var direction2: Vector2 = Vector2.LEFT
var prochaine_direction2: Vector2 = Vector2.LEFT
var serpent2_actif: bool = false

var nourriture_pos: Vector2 = Vector2.ZERO

var score: int = 0
var score2: int = 0

var round_actuel: int = 1
var victoires_joueur1: int = 0
var victoires_joueur2: int = 0
var max_rounds: int = 3

var jeu_en_cours: bool = false
var jeu_pause: bool = false

var timer: Timer
var timer2: Timer
var vitesse: float = 0.12
var vitesse2: float = 0.12

var label_fin_jeu: Label
var label_round_info: Label
var label_victoires: Label
var btn_rejouer: Button
var btn_menu: Button

var redis_client = null
var ws_client = null
var autres_joueurs: Dictionary = {}
var mon_player_id: String = ""
var est_en_ligne: bool = false

func _ready():
	randomize()
	charger_textures()
	creer_ui()
	
	est_en_ligne = (Global.mode_jeu == "en_ligne")
	if est_en_ligne:
		redis_client = get_node("/root/RedisClient")
		ws_client = get_node("/root/WebSocketClient")
		mon_player_id = redis_client.session_id_actuel if redis_client.session_id_actuel else Global.user_id
		
		ws_client.player_move.connect(_on_ws_player_move)
		ws_client.game_state.connect(_on_ws_game_state)
		ws_client.player_left.connect(_on_ws_player_left)
		ws_client.game_end.connect(_on_ws_game_end)
		ws_client.items_state.connect(_on_ws_items_state)
		ws_client.item_collected.connect(_on_ws_item_collected)
	
		var player_id = mon_player_id
		
		await ws_client.connect_to_server()
		if ws_client.connected:
			ws_client.join_room(Global.current_room_id, redis_client.session_id_actuel, player_id, Global.username)
	
	initialiser_jeu()

func charger_textures():
	tex_head_up = load("res://assets/head_up.png")
	tex_head_down = load("res://assets/head_down.png")
	tex_head_left = load("res://assets/head_left.png")
	tex_head_right = load("res://assets/head_right.png")
	
	tex_tail_up = load("res://assets/tail_up.png")
	tex_tail_down = load("res://assets/tail_down.png")
	tex_tail_left = load("res://assets/tail_left.png")
	tex_tail_right = load("res://assets/tail_right.png")
	
	tex_body_horizontal = load("res://assets/body_horizontal.png")
	tex_body_vertical = load("res://assets/body_vertical.png")
	tex_body_topleft = load("res://assets/body_topleft.png")
	tex_body_topright = load("res://assets/body_topright.png")
	tex_body_bottomleft = load("res://assets/body_bottomleft.png")
	tex_body_bottomright = load("res://assets/body_bottomright.png")
	
	tex_apple = load("res://assets/apple.png")
	tex_speedboost = load("res://assets/speedboost.png")
	tex_bombe = load("res://assets/bombe.png")
	tex_poison = load("res://assets/poison.png")

func creer_ui():
	label_round_info = Label.new()
	label_round_info.name = "LabelRoundInfo"
	label_round_info.position = Vector2(10, 10)
	label_round_info.text = "Round 1/3"
	label_round_info.add_theme_font_size_override("font_size", 24)
	label_round_info.add_theme_color_override("font_color", Color.WHITE)
	label_round_info.visible = false
	add_child(label_round_info)
	
	label_victoires = Label.new()
	label_victoires.name = "LabelVictoires"
	label_victoires.position = Vector2(10, 40)
	label_victoires.text = "J1: 0 - J2: 0"
	label_victoires.add_theme_font_size_override("font_size", 20)
	label_victoires.add_theme_color_override("font_color", Color.WHITE)
	label_victoires.visible = false
	add_child(label_victoires)
	
	label_fin_jeu = Label.new()
	label_fin_jeu.name = "LabelFinJeu"
	label_fin_jeu.position = Vector2(250, 200)
	label_fin_jeu.text = "Fin du jeu"
	label_fin_jeu.add_theme_font_size_override("font_size", 64)
	label_fin_jeu.add_theme_color_override("font_color", Color.WHITE)
	label_fin_jeu.visible = false
	add_child(label_fin_jeu)
	
	btn_rejouer = Button.new()
	btn_rejouer.text = "REJOUER"
	btn_rejouer.position = Vector2(280, 350)
	btn_rejouer.size = Vector2(120, 50)
	btn_rejouer.pressed.connect(_on_rejouer_pressed)
	btn_rejouer.visible = false
	add_child(btn_rejouer)
	
	btn_menu = Button.new()
	btn_menu.text = "MENU"
	btn_menu.position = Vector2(420, 350)
	btn_menu.size = Vector2(120, 50)
	btn_menu.pressed.connect(_on_menu_pressed)
	btn_menu.visible = false
	add_child(btn_menu)
	
	timer = Timer.new()
	timer.wait_time = vitesse
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
	
	timer2 = Timer.new()
	timer2.wait_time = vitesse2
	timer2.timeout.connect(_on_timer2_timeout)
	add_child(timer2)
	
	speedboost_despawn_timer = Timer.new()
	speedboost_despawn_timer.wait_time = 5.0
	speedboost_despawn_timer.one_shot = true
	speedboost_despawn_timer.timeout.connect(_on_speedboost_despawn)
	add_child(speedboost_despawn_timer)
	
	speedboost_spawn_timer = Timer.new()
	speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
	speedboost_spawn_timer.one_shot = true
	speedboost_spawn_timer.timeout.connect(_on_speedboost_spawn)
	add_child(speedboost_spawn_timer)
	
	speedboost_effect_timer = Timer.new()
	speedboost_effect_timer.wait_time = 3.0
	speedboost_effect_timer.one_shot = true
	speedboost_effect_timer.timeout.connect(_on_speedboost_effect_end)
	add_child(speedboost_effect_timer)
	
	speedboost2_effect_timer = Timer.new()
	speedboost2_effect_timer.wait_time = 3.0
	speedboost2_effect_timer.one_shot = true
	speedboost2_effect_timer.timeout.connect(_on_speedboost2_effect_end)
	add_child(speedboost2_effect_timer)
	
	speedboost_sound = AudioStreamPlayer.new()
	speedboost_sound.volume_db = 0.0
	add_child(speedboost_sound)
	
	for ext in ["mp3", "ogg", "wav"]:
		var sound_path = "res://audio/speedboost." + ext
		if ResourceLoader.exists(sound_path):
			speedboost_sound.stream = load(sound_path)
			break
	
	bombe_spawn_timer = Timer.new()
	bombe_spawn_timer.wait_time = randf_range(8.0, 15.0)
	bombe_spawn_timer.one_shot = true
	bombe_spawn_timer.timeout.connect(_on_bombe_spawn)
	add_child(bombe_spawn_timer)
	
	bombe_despawn_timer = Timer.new()
	bombe_despawn_timer.wait_time = 7.0
	bombe_despawn_timer.one_shot = true
	bombe_despawn_timer.timeout.connect(_on_bombe_despawn)
	add_child(bombe_despawn_timer)
	
	bombe_sound = AudioStreamPlayer.new()
	bombe_sound.volume_db = 0.0
	add_child(bombe_sound)
	
	for ext in ["mp3", "ogg", "wav"]:
		var sound_path = "res://audio/explosion." + ext
		if ResourceLoader.exists(sound_path):
			bombe_sound.stream = load(sound_path)
			break
	
	poison_spawn_timer = Timer.new()
	poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
	poison_spawn_timer.one_shot = true
	poison_spawn_timer.timeout.connect(_on_poison_spawn)
	add_child(poison_spawn_timer)
	
	poison_despawn_timer = Timer.new()
	poison_despawn_timer.wait_time = 6.0
	poison_despawn_timer.one_shot = true
	poison_despawn_timer.timeout.connect(_on_poison_despawn)
	add_child(poison_despawn_timer)
	
	poison_effect_timer = Timer.new()
	poison_effect_timer.wait_time = 5.0
	poison_effect_timer.one_shot = true
	poison_effect_timer.timeout.connect(_on_poison_effect_end)
	add_child(poison_effect_timer)
	
	poison2_effect_timer = Timer.new()
	poison2_effect_timer.wait_time = 5.0
	poison2_effect_timer.one_shot = true
	poison2_effect_timer.timeout.connect(_on_poison2_effect_end)
	add_child(poison2_effect_timer)
	
	poison_sound = AudioStreamPlayer.new()
	poison_sound.volume_db = 0.0
	add_child(poison_sound)
	
	for ext in ["mp3", "ogg", "wav"]:
		var sound_path = "res://audio/poison." + ext
		if ResourceLoader.exists(sound_path):
			poison_sound.stream = load(sound_path)
			break

func initialiser_jeu():
	score = 0
	score2 = 0
	autres_joueurs.clear()
	
	serpent = [
		Vector2(6, 7),
		Vector2(5, 7),
		Vector2(4, 7)
	]
	direction = Vector2.RIGHT
	prochaine_direction = Vector2.RIGHT
	
	serpent2_actif = (Global.mode_jeu == "multi")
	if serpent2_actif:
		serpent2 = [
			Vector2(13, 7),
			Vector2(14, 7),
			Vector2(15, 7)
		]
		direction2 = Vector2.LEFT
		prochaine_direction2 = Vector2.LEFT
	else:
		serpent2 = []
	
	if est_en_ligne:
		if Global.is_host:
			generer_nourriture()
			await get_tree().create_timer(0.3).timeout
			envoyer_etat_jeu_ws()
		else:
			nourriture_pos = Vector2(-1, -1)
	else:
		generer_nourriture()
	
	speedboost_pos = Vector2(-1, -1)
	speedboost_actif = false
	speedboost2_actif = false
	vitesse = vitesse_normale
	vitesse2 = vitesse_normale
	timer.wait_time = vitesse
	timer2.wait_time = vitesse2
	speedboost_despawn_timer.stop()
	speedboost_effect_timer.stop()
	speedboost2_effect_timer.stop()
	
	if not est_en_ligne or Global.is_host:
		speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
		speedboost_spawn_timer.start()
	
	bombe_pos = Vector2(-1, -1)
	bombe_despawn_timer.stop()
	
	if not est_en_ligne or Global.is_host:
		bombe_spawn_timer.wait_time = randf_range(8.0, 15.0)
		bombe_spawn_timer.start()
	
	poison_pos = Vector2(-1, -1)
	poison_actif = false
	poison2_actif = false
	poison_despawn_timer.stop()
	poison_effect_timer.stop()
	poison2_effect_timer.stop()
	
	if not est_en_ligne or Global.is_host:
		poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
		poison_spawn_timer.start()
	
	jeu_en_cours = true
	jeu_pause = false
	label_fin_jeu.visible = false
	btn_rejouer.visible = false
	btn_menu.visible = false
	
	if serpent2_actif or est_en_ligne:
		label_round_info.visible = true
		label_victoires.visible = true
		mettre_a_jour_affichage_rounds()
	
	timer.start()
	if serpent2_actif:
		timer2.start()
	
	queue_redraw()

func mettre_a_jour_affichage_rounds():
	if serpent2_actif:
		label_round_info.text = "Round " + str(round_actuel) + "/" + str(max_rounds)
		label_victoires.text = "J1: " + str(victoires_joueur1) + " - J2: " + str(victoires_joueur2)
	elif est_en_ligne:
		label_round_info.text = "Round " + str(round_actuel) + "/" + str(max_rounds)
		label_victoires.text = "Victoires: " + str(victoires_joueur1)

func _input(event):
	if not jeu_en_cours:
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
				KEY_Q:
					if direction2 != Vector2.RIGHT:
						prochaine_direction2 = Vector2.LEFT
				KEY_Z:
					if direction2 != Vector2.DOWN:
						prochaine_direction2 = Vector2.UP
				KEY_S:
					if direction2 != Vector2.UP:
						prochaine_direction2 = Vector2.DOWN
	
	if event.is_action_pressed("ui_cancel"):
		jeu_pause = !jeu_pause
		if jeu_pause:
			timer.stop()
			if serpent2_actif:
				timer2.stop()
		else:
			timer.start()
			if serpent2_actif:
				timer2.start()

func _on_timer_timeout():
	if not jeu_en_cours or jeu_pause:
		return
	
	if poison_actif and randf() < 0.45:
		var directions_possibles = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		var direction_opposee = -direction
		directions_possibles.erase(direction_opposee)
		prochaine_direction = directions_possibles[randi() % directions_possibles.size()]
	
	direction = prochaine_direction
	var nouvelle_tete = serpent[0] + direction
	
	if nouvelle_tete.x < 0 or nouvelle_tete.x >= COLONNES or \
	   nouvelle_tete.y < 0 or nouvelle_tete.y >= LIGNES:
		fin_de_partie()
		return
	
	if nouvelle_tete in serpent:
		fin_de_partie()
		return
	
	if serpent2_actif and nouvelle_tete in serpent2:
		fin_de_partie()
		return

	if est_en_ligne:
		for pid in autres_joueurs:
			var autre_snake = autres_joueurs[pid].get("snake", [])
			if nouvelle_tete in autre_snake:
				fin_de_partie()
				return
	
	serpent.insert(0, nouvelle_tete)
	
	if nouvelle_tete == nourriture_pos:
		score += 1
		if est_en_ligne and Global.is_host:
			generer_nourriture()
			envoyer_position_pomme()
		elif not est_en_ligne:
			generer_nourriture()
		if timer.wait_time > 0.05 and not speedboost_actif:
			timer.wait_time -= 0.002
	else:
		serpent.pop_back()
	
	if nouvelle_tete == speedboost_pos:
		activer_speedboost()
	
	if nouvelle_tete == bombe_pos:
		declencher_bombe()
		return
	
	if nouvelle_tete == poison_pos:
		activer_poison()
	
	if est_en_ligne:
		envoyer_mouvement_ws()
	
	queue_redraw()

func _on_timer2_timeout():
	if not jeu_en_cours or jeu_pause or not serpent2_actif:
		return
	
	if poison2_actif and randf() < 0.45:
		var directions_possibles = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		var direction_opposee = -direction2
		directions_possibles.erase(direction_opposee)
		prochaine_direction2 = directions_possibles[randi() % directions_possibles.size()]
	
	direction2 = prochaine_direction2
	var nouvelle_tete2 = serpent2[0] + direction2
	
	if nouvelle_tete2.x < 0 or nouvelle_tete2.x >= COLONNES or \
	   nouvelle_tete2.y < 0 or nouvelle_tete2.y >= LIGNES:
		fin_de_partie()
		return
	
	if nouvelle_tete2 in serpent2:
		fin_de_partie()
		return
	
	if nouvelle_tete2 in serpent:
		fin_de_partie()
		return
	
	serpent2.insert(0, nouvelle_tete2)
	
	if nouvelle_tete2 == nourriture_pos:
		score2 += 1
		generer_nourriture()
		if timer2.wait_time > 0.05 and not speedboost2_actif:
			timer2.wait_time -= 0.002
	else:
		serpent2.pop_back()
	
	if nouvelle_tete2 == speedboost_pos:
		activer_speedboost2()
	
	if nouvelle_tete2 == bombe_pos:
		declencher_bombe()
		return
	
	if nouvelle_tete2 == poison_pos:
		activer_poison2()
	
	queue_redraw()

func generer_nourriture():
	var positions_libres = []
	
	for x in range(COLONNES):
		for y in range(LIGNES):
			var pos = Vector2(x, y)
			if pos not in serpent and (not serpent2_actif or pos not in serpent2) and pos != speedboost_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		nourriture_pos = positions_libres[randi() % positions_libres.size()]

func generer_speedboost():
	var positions_libres = []
	
	for x in range(COLONNES):
		for y in range(LIGNES):
			var pos = Vector2(x, y)
			if pos not in serpent and (not serpent2_actif or pos not in serpent2) and pos != nourriture_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		speedboost_pos = positions_libres[randi() % positions_libres.size()]
		speedboost_despawn_timer.start()
		if est_en_ligne and Global.is_host:
			envoyer_items_state()
		queue_redraw()

func _on_speedboost_spawn():
	if jeu_en_cours and speedboost_pos == Vector2(-1, -1):
		generer_speedboost()

func _on_speedboost_despawn():
	speedboost_pos = Vector2(-1, -1)
	speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
	speedboost_spawn_timer.start()
	queue_redraw()

func activer_speedboost():
	if speedboost_sound.stream:
		speedboost_sound.play()
	
	speedboost_actif = true
	timer.wait_time = vitesse_boost
	
	speedboost_pos = Vector2(-1, -1)
	speedboost_despawn_timer.stop()
	
	if est_en_ligne:
		ws_client.send_item_collected("speedboost")
	
	speedboost_effect_timer.start()
	
	queue_redraw()

func _on_speedboost_effect_end():
	speedboost_actif = false
	if not poison_actif:
		timer.wait_time = vitesse_normale
	
	speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
	speedboost_spawn_timer.start()

func activer_speedboost2():
	if speedboost_sound.stream:
		speedboost_sound.play()
	
	speedboost2_actif = true
	timer2.wait_time = vitesse_boost
	
	speedboost_pos = Vector2(-1, -1)
	speedboost_despawn_timer.stop()
	
	speedboost2_effect_timer.start()
	
	queue_redraw()

func _on_speedboost2_effect_end():
	speedboost2_actif = false
	if not poison2_actif:
		timer2.wait_time = vitesse_normale
	
	speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
	speedboost_spawn_timer.start()

func generer_poison():
	var positions_libres = []
	
	for x in range(COLONNES):
		for y in range(LIGNES):
			var pos = Vector2(x, y)
			if pos not in serpent and (not serpent2_actif or pos not in serpent2) and pos != nourriture_pos and pos != speedboost_pos and pos != bombe_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		poison_pos = positions_libres[randi() % positions_libres.size()]
		poison_despawn_timer.start()
		if est_en_ligne and Global.is_host:
			envoyer_items_state()
		queue_redraw()

func _on_poison_spawn():
	if jeu_en_cours and poison_pos == Vector2(-1, -1):
		generer_poison()

func _on_poison_despawn():
	poison_pos = Vector2(-1, -1)
	poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
	poison_spawn_timer.start()
	queue_redraw()

func activer_poison():
	if poison_sound.stream:
		poison_sound.play()
	
	poison_actif = true
	timer.wait_time = vitesse_poison
	
	poison_pos = Vector2(-1, -1)
	poison_despawn_timer.stop()
	
	if est_en_ligne:
		ws_client.send_item_collected("poison")
	
	poison_effect_timer.start()
	
	queue_redraw()

func _on_poison_effect_end():
	poison_actif = false
	if speedboost_actif:
		timer.wait_time = vitesse_boost
	else:
		timer.wait_time = vitesse_normale
	
	poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
	poison_spawn_timer.start()

func activer_poison2():
	if poison_sound.stream:
		poison_sound.play()
	
	poison2_actif = true
	timer2.wait_time = vitesse_poison
	
	poison_pos = Vector2(-1, -1)
	poison_despawn_timer.stop()
	
	poison2_effect_timer.start()
	
	queue_redraw()

func _on_poison2_effect_end():
	poison2_actif = false
	if speedboost2_actif:
		timer2.wait_time = vitesse_boost
	else:
		timer2.wait_time = vitesse_normale
	
	poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
	poison_spawn_timer.start()

func generer_bombe():
	var positions_libres = []
	
	for x in range(COLONNES):
		for y in range(LIGNES):
			var pos = Vector2(x, y)
			if pos not in serpent and (not serpent2_actif or pos not in serpent2) and pos != nourriture_pos and pos != speedboost_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		bombe_pos = positions_libres[randi() % positions_libres.size()]
		bombe_despawn_timer.start()
		if est_en_ligne and Global.is_host:
			envoyer_items_state()
		queue_redraw()

func _on_bombe_spawn():
	if jeu_en_cours and bombe_pos == Vector2(-1, -1):
		generer_bombe()

func _on_bombe_despawn():
	bombe_pos = Vector2(-1, -1)
	bombe_spawn_timer.wait_time = randf_range(8.0, 15.0)
	bombe_spawn_timer.start()
	queue_redraw()

func declencher_bombe():
	if bombe_sound.stream:
		bombe_sound.play()
	
	bombe_pos = Vector2(-1, -1)
	bombe_despawn_timer.stop()
	
	if est_en_ligne:
		ws_client.send_item_collected("bombe")
	
	fin_de_partie()

func fin_de_partie():
	jeu_en_cours = false
	timer.stop()
	timer2.stop()
	
	var vainqueur_round = ""
	
	if serpent2_actif:
		if score > score2:
			victoires_joueur1 += 1
			vainqueur_round = "Joueur 1"
		elif score2 > score:
			victoires_joueur2 += 1
			vainqueur_round = "Joueur 2"
		else:
			vainqueur_round = "Égalité"
		
		round_actuel += 1
		
		if round_actuel > max_rounds:
			afficher_ecran_fin_partie()
		else:
			afficher_ecran_fin_round(vainqueur_round)
	elif est_en_ligne:
		victoires_joueur1 += 1
		round_actuel += 1
		
		if round_actuel > max_rounds:
			afficher_ecran_fin_partie()
		else:
			afficher_ecran_fin_round("Round terminé")
	else:
		label_fin_jeu.text = "Fin du jeu"
		label_fin_jeu.visible = true
		btn_rejouer.visible = true
		btn_menu.visible = true
	
	if est_en_ligne and ws_client:
		ws_client.send_game_end()
	
	Global.score_joueur1 = score
	Global.save_best_score()
	
	if Global.mode_jeu == "en_ligne":
		var api_client = get_node("/root/ApiClient")
		var redis_client_local = get_node("/root/RedisClient")
		if api_client.joueur_actuel:
			var player_id = api_client.joueur_actuel.get("playerId", "")
			var player_name = api_client.joueur_actuel.get("playerName", "Joueur")
			if player_id != "":
				redis_client_local.mettre_a_jour_score("snake", player_id, score, player_name)

func afficher_ecran_fin_round(vainqueur: String):
	label_fin_jeu.text = vainqueur + " gagne!"
	label_fin_jeu.position = Vector2(200, 250)
	label_fin_jeu.visible = true
	btn_rejouer.text = "ROUND SUIVANT"
	btn_rejouer.visible = true
	btn_menu.visible = true
	mettre_a_jour_affichage_rounds()

func afficher_ecran_fin_partie():
	var vainqueur_final = ""
	
	if serpent2_actif:
		if victoires_joueur1 > victoires_joueur2:
			vainqueur_final = "Joueur 1 remporte la partie!"
		elif victoires_joueur2 > victoires_joueur1:
			vainqueur_final = "Joueur 2 remporte la partie!"
		else:
			vainqueur_final = "Match nul!"
	else:
		vainqueur_final = "Partie terminée!"
	
	label_fin_jeu.text = vainqueur_final
	label_fin_jeu.position = Vector2(150, 250)
	label_fin_jeu.visible = true
	btn_rejouer.text = "NOUVELLE PARTIE"
	btn_rejouer.visible = true
	btn_menu.visible = true
	label_round_info.visible = false
	label_victoires.visible = false

func _draw():
	for x in range(COLONNES):
		for y in range(LIGNES):
			var couleur: Color
			if (x + y) % 2 == 0:
				couleur = COULEUR_CLAIRE
			else:
				couleur = COULEUR_FONCEE
			
			var rect = Rect2(
				x * TAILLE_CELLULE,
				y * TAILLE_CELLULE,
				TAILLE_CELLULE,
				TAILLE_CELLULE
			)
			draw_rect(rect, couleur)
	
	if tex_apple and nourriture_pos.x >= 0 and nourriture_pos.y >= 0:
		var pos_pomme = Vector2(
			nourriture_pos.x * TAILLE_CELLULE,
			nourriture_pos.y * TAILLE_CELLULE
		)
		draw_texture(tex_apple, pos_pomme)
	
	if tex_speedboost and speedboost_pos.x >= 0 and speedboost_pos.y >= 0:
		var pos_boost = Vector2(
			speedboost_pos.x * TAILLE_CELLULE,
			speedboost_pos.y * TAILLE_CELLULE
		)
		var dest_rect = Rect2(pos_boost, Vector2(40, 40))
		draw_texture_rect(tex_speedboost, dest_rect, false)
	
	if tex_bombe and bombe_pos.x >= 0 and bombe_pos.y >= 0:
		var pos_bombe = Vector2(
			bombe_pos.x * TAILLE_CELLULE,
			bombe_pos.y * TAILLE_CELLULE
		)
		var dest_rect_bombe = Rect2(pos_bombe, Vector2(40, 40))
		draw_texture_rect(tex_bombe, dest_rect_bombe, false)
	
	if tex_poison and poison_pos.x >= 0 and poison_pos.y >= 0:
		var pos_poison = Vector2(
			poison_pos.x * TAILLE_CELLULE,
			poison_pos.y * TAILLE_CELLULE
		)
		var dest_rect_poison = Rect2(pos_poison, Vector2(40, 40))
		draw_texture_rect(tex_poison, dest_rect_poison, false)
	
	if serpent2_actif:
		dessiner_serpent2()
	
	if est_en_ligne:
		for pid in autres_joueurs:
			var joueur = autres_joueurs[pid]
			dessiner_autre_joueur(joueur)
	
	dessiner_serpent()
	
	if serpent.size() > 0:
		dessiner_pseudo(serpent[0], Global.username, Color(0.3, 0.5, 1.0))

func dessiner_autre_joueur(joueur: Dictionary):
	var snake = joueur.get("snake", [])
	var dir = joueur.get("direction", Vector2.RIGHT)
	var player_name = joueur.get("playerName", "Joueur")
	
	if snake.size() == 0:
		return
	
	for i in range(snake.size()):
		var pos = snake[i]
		var texture: Texture2D = null
		
		var draw_pos = Vector2(
			pos.x * TAILLE_CELLULE - 12,
			pos.y * TAILLE_CELLULE - 12
		)
		
		if i == 0:
			texture = obtenir_texture_tete(dir)
		elif i == snake.size() - 1:
			texture = obtenir_texture_queue(snake, i)
		else:
			texture = obtenir_texture_corps(snake, i)
		
		if texture:
			draw_texture_rect(texture, Rect2(draw_pos, Vector2(64, 64)), false, Color(1.0, 0.6, 0.6, 1.0))
	
	dessiner_pseudo(snake[0], player_name, Color(1.0, 0.4, 0.4))

func dessiner_pseudo(head_pos: Vector2, pseudo: String, couleur: Color):
	var pos = Vector2(
		head_pos.x * TAILLE_CELLULE + TAILLE_CELLULE / 2,
		head_pos.y * TAILLE_CELLULE - 10
	)
	
	var font = ThemeDB.fallback_font
	var font_size = 14
	var text_size = font.get_string_size(pseudo, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
	
	var bg_rect = Rect2(
		pos.x - text_size.x / 2 - 4,
		pos.y - text_size.y / 2 - 2,
		text_size.x + 8,
		text_size.y + 4
	)
	draw_rect(bg_rect, Color(0, 0, 0, 0.6))
	
	draw_string(font, Vector2(pos.x - text_size.x / 2, pos.y + text_size.y / 4), pseudo, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, couleur)

func dessiner_serpent():
	if serpent.size() == 0:
		return
	
	for i in range(serpent.size()):
		var pos = serpent[i]
		var texture: Texture2D = null
		
		var draw_pos = Vector2(
			pos.x * TAILLE_CELLULE - 12,
			pos.y * TAILLE_CELLULE - 12
		)
		
		if i == 0:
			texture = obtenir_texture_tete(direction)
		elif i == serpent.size() - 1:
			texture = obtenir_texture_queue(serpent, i)
		else:
			texture = obtenir_texture_corps(serpent, i)
		
		if texture:
			draw_texture_rect(texture, Rect2(draw_pos, Vector2(64, 64)), false)

func dessiner_serpent2():
	if serpent2.size() == 0:
		return
	
	for i in range(serpent2.size()):
		var pos = serpent2[i]
		var texture: Texture2D = null
		
		var draw_pos = Vector2(
			pos.x * TAILLE_CELLULE - 12,
			pos.y * TAILLE_CELLULE - 12
		)
		
		if i == 0:
			texture = obtenir_texture_tete(direction2)
		elif i == serpent2.size() - 1:
			texture = obtenir_texture_queue(serpent2, i)
		else:
			texture = obtenir_texture_corps(serpent2, i)
		
		if texture:
			draw_texture_rect(texture, Rect2(draw_pos, Vector2(64, 64)), false, Color(1, 1, 1, 0.6))

func obtenir_texture_tete(dir: Vector2) -> Texture2D:
	match dir:
		Vector2.UP:
			return tex_head_up
		Vector2.DOWN:
			return tex_head_down
		Vector2.LEFT:
			return tex_head_left
		Vector2.RIGHT:
			return tex_head_right
	return tex_head_right

func obtenir_texture_queue(snake: Array, index: int) -> Texture2D:
	var queue_pos = snake[index]
	var avant_queue_pos = snake[index - 1]
	
	var direction_queue = avant_queue_pos - queue_pos
	
	match direction_queue:
		Vector2.UP:
			return tex_tail_down
		Vector2.DOWN:
			return tex_tail_up
		Vector2.LEFT:
			return tex_tail_right
		Vector2.RIGHT:
			return tex_tail_left
	return tex_tail_left

func obtenir_texture_corps(snake: Array, index: int) -> Texture2D:
	var segment_actuel = snake[index]
	var segment_precedent = snake[index - 1]
	var segment_suivant = snake[index + 1]
	
	var dir_vers_tete = segment_precedent - segment_actuel
	var dir_vers_queue = segment_suivant - segment_actuel
	
	if dir_vers_tete.y == 0 and dir_vers_queue.y == 0:
		return tex_body_horizontal
	
	if dir_vers_tete.x == 0 and dir_vers_queue.x == 0:
		return tex_body_vertical
	
	if (dir_vers_tete == Vector2.UP and dir_vers_queue == Vector2.RIGHT) or \
	   (dir_vers_tete == Vector2.RIGHT and dir_vers_queue == Vector2.UP):
		return tex_body_bottomleft
	
	if (dir_vers_tete == Vector2.UP and dir_vers_queue == Vector2.LEFT) or \
	   (dir_vers_tete == Vector2.LEFT and dir_vers_queue == Vector2.UP):
		return tex_body_bottomright
	
	if (dir_vers_tete == Vector2.DOWN and dir_vers_queue == Vector2.RIGHT) or \
	   (dir_vers_tete == Vector2.RIGHT and dir_vers_queue == Vector2.DOWN):
		return tex_body_topleft
	
	if (dir_vers_tete == Vector2.DOWN and dir_vers_queue == Vector2.LEFT) or \
	   (dir_vers_tete == Vector2.LEFT and dir_vers_queue == Vector2.DOWN):
		return tex_body_topright
	
	return tex_body_horizontal

func envoyer_etat_jeu_ws():
	if not ws_client or Global.current_room_id == "":
		return
	
	var snake_array = []
	for pos in serpent:
		snake_array.append([int(pos.x), int(pos.y)])
	
	var data = {
		"playerId": mon_player_id,
		"playerName": Global.username,
		"snake": snake_array,
		"direction": [int(direction.x), int(direction.y)],
		"score": score
	}
	
	if Global.is_host:
		data["food"] = [int(nourriture_pos.x), int(nourriture_pos.y)]
	
	ws_client.send_game_state(data)

func envoyer_mouvement_ws():
	if not ws_client or Global.current_room_id == "":
		return
	
	var snake_array = []
	for pos in serpent:
		snake_array.append([int(pos.x), int(pos.y)])
	
	ws_client.send_move(snake_array, [int(direction.x), int(direction.y)], score)

func envoyer_position_pomme():
	if not ws_client or Global.current_room_id == "" or not Global.is_host:
		return
	
	var data = {
		"food": [int(nourriture_pos.x), int(nourriture_pos.y)]
	}
	ws_client.send_game_state(data)

func _on_ws_player_move(data: Dictionary):
	if not is_inside_tree() or not jeu_en_cours:
		return
	
	var pid = data.get("playerId", "")
	if pid == "" or pid == mon_player_id:
		return
	
	var snake_data = data.get("snake_body", [])
	var snake_array = []
	if snake_data is Array:
		for pos in snake_data:
			if pos is Dictionary:
				snake_array.append(Vector2(pos.get("x", 0), pos.get("y", 0)))
			elif pos is Array and pos.size() >= 2:
				snake_array.append(Vector2(pos[0], pos[1]))
	
	var dir_vec = Vector2.RIGHT
	var dir_data = data.get("direction", "right")
	if dir_data is String:
		match dir_data:
			"up": dir_vec = Vector2.UP
			"down": dir_vec = Vector2.DOWN
			"left": dir_vec = Vector2.LEFT
			"right": dir_vec = Vector2.RIGHT
	elif dir_data is Array and dir_data.size() >= 2:
		dir_vec = Vector2(dir_data[0], dir_data[1])
	
	autres_joueurs[pid] = {
		"snake": snake_array,
		"direction": dir_vec,
		"playerName": data.get("playerName", "Joueur"),
		"score": data.get("score", 0)
	}
	
	if Global.is_host and snake_array.size() > 0:
		var tete_autre = snake_array[0]
		
		if tete_autre == nourriture_pos:
			generer_nourriture()
			envoyer_position_pomme()
		
		if tete_autre == speedboost_pos:
			speedboost_pos = Vector2(-1, -1)
			speedboost_despawn_timer.stop()
			speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
			speedboost_spawn_timer.start()
			envoyer_items_state()
			if speedboost_sound.stream:
				speedboost_sound.play()
		
		if tete_autre == bombe_pos:
			bombe_pos = Vector2(-1, -1)
			bombe_despawn_timer.stop()
			bombe_spawn_timer.wait_time = randf_range(8.0, 15.0)
			bombe_spawn_timer.start()
			envoyer_items_state()
			if bombe_sound.stream:
				bombe_sound.play()
		
		if tete_autre == poison_pos:
			poison_pos = Vector2(-1, -1)
			poison_despawn_timer.stop()
			poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
			poison_spawn_timer.start()
			envoyer_items_state()
			if poison_sound.stream:
				poison_sound.play()
	
	queue_redraw()

func _on_ws_game_state(data: Dictionary):
	if not is_inside_tree():
		return
	
	if not Global.is_host and data.has("food") and data.get("food") != null:
		var food_data = data.get("food")
		if food_data is Array and food_data.size() >= 2:
			nourriture_pos = Vector2(food_data[0], food_data[1])

	var pid = data.get("playerId", "")
	if pid != "" and pid != mon_player_id:
		var snake_data = data.get("snake", [])
		var snake_array = []
		if snake_data is Array:
			for pos in snake_data:
				if pos is Array and pos.size() >= 2:
					snake_array.append(Vector2(pos[0], pos[1]))
		
		var dir_data = data.get("direction", [1, 0])
		var dir_vec = Vector2.RIGHT
		if dir_data is Array and dir_data.size() >= 2:
			dir_vec = Vector2(dir_data[0], dir_data[1])
		
		autres_joueurs[pid] = {
			"snake": snake_array,
			"direction": dir_vec,
			"playerName": data.get("playerName", "Joueur"),
			"score": data.get("score", 0)
		}
		
		if Global.is_host and snake_array.size() > 0:
			var tete_autre = snake_array[0]
			
			if tete_autre == nourriture_pos:
				generer_nourriture()
				envoyer_position_pomme()
			
			if tete_autre == speedboost_pos:
				speedboost_pos = Vector2(-1, -1)
				speedboost_despawn_timer.stop()
				speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
				speedboost_spawn_timer.start()
				envoyer_items_state()
				if speedboost_sound.stream:
					speedboost_sound.play()
			
			if tete_autre == bombe_pos:
				bombe_pos = Vector2(-1, -1)
				bombe_despawn_timer.stop()
				bombe_spawn_timer.wait_time = randf_range(8.0, 15.0)
				bombe_spawn_timer.start()
				envoyer_items_state()
				if bombe_sound.stream:
					bombe_sound.play()
			
			if tete_autre == poison_pos:
				poison_pos = Vector2(-1, -1)
				poison_despawn_timer.stop()
				poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
				poison_spawn_timer.start()
				envoyer_items_state()
				if poison_sound.stream:
					poison_sound.play()
	
	queue_redraw()

func _on_ws_player_left(data: Dictionary):
	var pid = data.get("playerId", "")
	if pid != "" and pid in autres_joueurs:
		autres_joueurs.erase(pid)
		queue_redraw()

func _on_ws_game_end(_data: Dictionary):
	if jeu_en_cours:
		fin_de_partie()

func _on_ws_items_state(data: Dictionary):
	if not is_inside_tree() or Global.is_host:
		return
	
	if data.has("speedboost"):
		var sb = data.get("speedboost")
		if sb is Array and sb.size() >= 2:
			speedboost_pos = Vector2(sb[0], sb[1])
		else:
			speedboost_pos = Vector2(-1, -1)
	
	if data.has("bombe"):
		var b = data.get("bombe")
		if b is Array and b.size() >= 2:
			bombe_pos = Vector2(b[0], b[1])
		else:
			bombe_pos = Vector2(-1, -1)
	
	if data.has("poison"):
		var p = data.get("poison")
		if p is Array and p.size() >= 2:
			poison_pos = Vector2(p[0], p[1])
		else:
			poison_pos = Vector2(-1, -1)
	
	queue_redraw()

func _on_ws_item_collected(data: Dictionary):
	if not is_inside_tree():
		return
	
	var item_type = data.get("itemType", "")
	var pid = data.get("playerId", "")
	
	if pid == mon_player_id:
		return
	
	match item_type:
		"speedboost":
			speedboost_pos = Vector2(-1, -1)
			if speedboost_sound.stream:
				speedboost_sound.play()
		"bombe":
			bombe_pos = Vector2(-1, -1)
			if bombe_sound.stream:
				bombe_sound.play()
		"poison":
			poison_pos = Vector2(-1, -1)
			if poison_sound.stream:
				poison_sound.play()
	
	queue_redraw()

func envoyer_items_state():
	if not ws_client or not est_en_ligne or not Global.is_host:
		return
	
	var sb = [-1, -1]
	if speedboost_pos.x >= 0:
		sb = [int(speedboost_pos.x), int(speedboost_pos.y)]
	
	var b = [-1, -1]
	if bombe_pos.x >= 0:
		b = [int(bombe_pos.x), int(bombe_pos.y)]
	
	var p = [-1, -1]
	if poison_pos.x >= 0:
		p = [int(poison_pos.x), int(poison_pos.y)]
	
	ws_client.send_items_state(sb, b, p)

func _on_rejouer_pressed():
	if round_actuel > max_rounds:
		round_actuel = 1
		victoires_joueur1 = 0
		victoires_joueur2 = 0
	
	timer.wait_time = vitesse
	timer2.wait_time = vitesse2
	initialiser_jeu()

func _on_menu_pressed():
	round_actuel = 1
	victoires_joueur1 = 0
	victoires_joueur2 = 0
	
	if Global.mode_jeu == "en_ligne":
		get_tree().change_scene_to_file("res://scenes/lobby_en_ligne.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
