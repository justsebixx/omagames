extends Node

signal item_spawned(item_type: String)
signal item_collected(item_type: String)
signal speedboost_effect_ended
signal speedboost2_effect_ended
signal poison_effect_ended
signal poison2_effect_ended

const TAILLE_CELLULE = 40

# Dimensions dynamiques (mises à jour par game.gd)
var colonnes: int = 20
var lignes: int = 15

var tex_apple: Texture2D
var tex_speedboost: Texture2D
var tex_bombe: Texture2D
var tex_poison: Texture2D

var nourriture_pos: Vector2 = Vector2.ZERO
var speedboost_pos: Vector2 = Vector2(-1, -1)
var bombe_pos: Vector2 = Vector2(-1, -1)
var poison_pos: Vector2 = Vector2(-1, -1)

var speedboost_actif: bool = false
var speedboost2_actif: bool = false
var poison_actif: bool = false
var poison2_actif: bool = false

var speedboost_despawn_timer: Timer
var speedboost_spawn_timer: Timer
var speedboost_effect_timer: Timer
var speedboost2_effect_timer: Timer

var bombe_spawn_timer: Timer
var bombe_despawn_timer: Timer

var poison_spawn_timer: Timer
var poison_despawn_timer: Timer
var poison_effect_timer: Timer
var poison2_effect_timer: Timer

var speedboost_sound: AudioStreamPlayer
var bombe_sound: AudioStreamPlayer
var poison_sound: AudioStreamPlayer

var vitesse_normale: float = 0.12
var vitesse_boost: float = 0.06
var vitesse_poison: float = 0.25

func _ready():
	charger_textures()
	creer_timers()
	creer_sons()

func set_dimensions(cols: int, rows: int):
	colonnes = cols
	lignes = rows

func charger_textures():
	tex_apple = load("res://assets/apple.png")
	tex_speedboost = load("res://assets/speedboost.png")
	tex_bombe = load("res://assets/bombe.png")
	tex_poison = load("res://assets/poison.png")

func creer_timers():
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

func creer_sons():
	speedboost_sound = AudioStreamPlayer.new()
	speedboost_sound.volume_db = 0.0
	add_child(speedboost_sound)
	for ext in ["mp3", "ogg", "wav"]:
		var sound_path = "res://audio/speedboost." + ext
		if ResourceLoader.exists(sound_path):
			speedboost_sound.stream = load(sound_path)
			break
	
	bombe_sound = AudioStreamPlayer.new()
	bombe_sound.volume_db = 0.0
	add_child(bombe_sound)
	for ext in ["mp3", "ogg", "wav"]:
		var sound_path = "res://audio/explosion." + ext
		if ResourceLoader.exists(sound_path):
			bombe_sound.stream = load(sound_path)
			break
	
	poison_sound = AudioStreamPlayer.new()
	poison_sound.volume_db = 0.0
	add_child(poison_sound)
	for ext in ["mp3", "ogg", "wav"]:
		var sound_path = "res://audio/poison." + ext
		if ResourceLoader.exists(sound_path):
			poison_sound.stream = load(sound_path)
			break

func initialiser(est_host: bool):
	nourriture_pos = Vector2.ZERO
	speedboost_pos = Vector2(-1, -1)
	bombe_pos = Vector2(-1, -1)
	poison_pos = Vector2(-1, -1)
	
	speedboost_actif = false
	speedboost2_actif = false
	poison_actif = false
	poison2_actif = false
	
	speedboost_despawn_timer.stop()
	speedboost_effect_timer.stop()
	speedboost2_effect_timer.stop()
	bombe_despawn_timer.stop()
	poison_despawn_timer.stop()
	poison_effect_timer.stop()
	poison2_effect_timer.stop()
	
	if est_host:
		speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
		speedboost_spawn_timer.start()
		bombe_spawn_timer.wait_time = randf_range(8.0, 15.0)
		bombe_spawn_timer.start()
		poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
		poison_spawn_timer.start()

func generer_nourriture(serpent: Array, serpent2: Array = []):
	var positions_libres = []
	
	for x in range(colonnes):
		for y in range(lignes):
			var pos = Vector2(x, y)
			if pos not in serpent and pos not in serpent2 and pos != speedboost_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		nourriture_pos = positions_libres[randi() % positions_libres.size()]

func generer_speedboost(serpent: Array, serpent2: Array = []):
	var positions_libres = []
	
	for x in range(colonnes):
		for y in range(lignes):
			var pos = Vector2(x, y)
			if pos not in serpent and pos not in serpent2 and pos != nourriture_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		speedboost_pos = positions_libres[randi() % positions_libres.size()]
		speedboost_despawn_timer.start()
		item_spawned.emit("speedboost")

func generer_bombe(serpent: Array, serpent2: Array = []):
	var positions_libres = []
	
	for x in range(colonnes):
		for y in range(lignes):
			var pos = Vector2(x, y)
			if pos not in serpent and pos not in serpent2 and pos != nourriture_pos and pos != speedboost_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		bombe_pos = positions_libres[randi() % positions_libres.size()]
		bombe_despawn_timer.start()
		item_spawned.emit("bombe")

func generer_poison(serpent: Array, serpent2: Array = []):
	var positions_libres = []
	
	for x in range(colonnes):
		for y in range(lignes):
			var pos = Vector2(x, y)
			if pos not in serpent and pos not in serpent2 and pos != nourriture_pos and pos != speedboost_pos and pos != bombe_pos:
				positions_libres.append(pos)
	
	if positions_libres.size() > 0:
		poison_pos = positions_libres[randi() % positions_libres.size()]
		poison_despawn_timer.start()
		item_spawned.emit("poison")

func activer_speedboost(joueur: int = 1):
	if speedboost_sound.stream:
		speedboost_sound.play()
	
	speedboost_pos = Vector2(-1, -1)
	speedboost_despawn_timer.stop()
	
	if joueur == 1:
		speedboost_actif = true
		speedboost_effect_timer.start()
	else:
		speedboost2_actif = true
		speedboost2_effect_timer.start()
	
	item_collected.emit("speedboost")

func activer_bombe():
	if bombe_sound.stream:
		bombe_sound.play()
	
	bombe_pos = Vector2(-1, -1)
	bombe_despawn_timer.stop()
	item_collected.emit("bombe")

func activer_poison(joueur: int = 1):
	if poison_sound.stream:
		poison_sound.play()
	
	poison_pos = Vector2(-1, -1)
	poison_despawn_timer.stop()
	
	if joueur == 1:
		poison_actif = true
		poison_effect_timer.start()
	else:
		poison2_actif = true
		poison2_effect_timer.start()
	
	item_collected.emit("poison")

func dessiner_items(canvas: CanvasItem, ox: float = 0.0, oy: float = 0.0):
	if nourriture_pos != Vector2(-1, -1):
		var draw_pos = Vector2(ox + nourriture_pos.x * TAILLE_CELLULE, oy + nourriture_pos.y * TAILLE_CELLULE)
		canvas.draw_texture_rect(tex_apple, Rect2(draw_pos, Vector2(TAILLE_CELLULE, TAILLE_CELLULE)), false)
	
	if speedboost_pos != Vector2(-1, -1):
		var draw_pos = Vector2(ox + speedboost_pos.x * TAILLE_CELLULE - 12, oy + speedboost_pos.y * TAILLE_CELLULE - 12)
		canvas.draw_texture_rect(tex_speedboost, Rect2(draw_pos, Vector2(64, 64)), false)
	
	if bombe_pos != Vector2(-1, -1):
		var draw_pos = Vector2(ox + bombe_pos.x * TAILLE_CELLULE - 12, oy + bombe_pos.y * TAILLE_CELLULE - 12)
		canvas.draw_texture_rect(tex_bombe, Rect2(draw_pos, Vector2(64, 64)), false)
	
	if poison_pos != Vector2(-1, -1):
		var draw_pos = Vector2(ox + poison_pos.x * TAILLE_CELLULE - 12, oy + poison_pos.y * TAILLE_CELLULE - 12)
		canvas.draw_texture_rect(tex_poison, Rect2(draw_pos, Vector2(64, 64)), false)

func _on_speedboost_spawn():
	item_spawned.emit("speedboost_spawn")

func _on_speedboost_despawn():
	speedboost_pos = Vector2(-1, -1)
	speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
	speedboost_spawn_timer.start()

func _on_speedboost_effect_end():
	speedboost_actif = false
	speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
	speedboost_spawn_timer.start()
	speedboost_effect_ended.emit()

func _on_speedboost2_effect_end():
	speedboost2_actif = false
	speedboost_spawn_timer.wait_time = randf_range(10.0, 20.0)
	speedboost_spawn_timer.start()
	speedboost2_effect_ended.emit()

func _on_bombe_spawn():
	item_spawned.emit("bombe_spawn")

func _on_bombe_despawn():
	bombe_pos = Vector2(-1, -1)
	bombe_spawn_timer.wait_time = randf_range(8.0, 15.0)
	bombe_spawn_timer.start()

func _on_poison_spawn():
	item_spawned.emit("poison_spawn")

func _on_poison_despawn():
	poison_pos = Vector2(-1, -1)
	poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
	poison_spawn_timer.start()

func _on_poison_effect_end():
	poison_actif = false
	poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
	poison_spawn_timer.start()
	poison_effect_ended.emit()

func _on_poison2_effect_end():
	poison2_actif = false
	poison_spawn_timer.wait_time = randf_range(12.0, 25.0)
	poison_spawn_timer.start()
	poison2_effect_ended.emit()

func set_items_state(speedboost: Vector2, bombe: Vector2, poison: Vector2):
	speedboost_pos = speedboost
	bombe_pos = bombe
	poison_pos = poison

func get_items_state() -> Dictionary:
	return {
		"speedboost": speedboost_pos,
		"bombe": bombe_pos,
		"poison": poison_pos
	}
