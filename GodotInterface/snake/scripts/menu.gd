extends Control

var music_player: AudioStreamPlayer

func _ready():
	setup_music()
	connect_buttons()

func setup_music():
	music_player = AudioStreamPlayer.new()
	music_player.name = "MusicPlayer"
	music_player.volume_db = -15.0 
	music_player.autoplay = false
	add_child(music_player)
	
	var music_path = "res://audio/menu.mp3"
	if ResourceLoader.exists(music_path):
		music_player.stream = load(music_path)
		music_player.play()
	else:
		for ext in ["ogg", "wav"]:
			var alt_path = "res://audio/menu." + ext
			if ResourceLoader.exists(alt_path):
				music_player.stream = load(alt_path)
				music_player.play()
				break

func connect_buttons():
	$Panel/ButtonJouer.pressed.connect(_on_jouer_pressed)
	$Panel/ButtonParamètres.pressed.connect(_on_parametres_pressed)
	$Panel/ButtonQuitter.pressed.connect(_on_quitter_pressed)
	
	$PanelModes/ButtonSolo.pressed.connect(_on_solo_pressed)
	$PanelModes/ButtonMultilocal.pressed.connect(_on_multi_local_pressed)
	$PanelModes/ButtonEnLigne.pressed.connect(_on_multi_en_ligne_pressed)
	$PanelModes/ButtonRetour.pressed.connect(_on_retour_pressed)
	
	$PanelParametres/HSlider.value_changed.connect(_on_volume_changed)
	$PanelParametres/ButtonRetourParam.pressed.connect(_on_retour_parametres_pressed)
	
	$PanelParametres/HSlider.value = db_to_linear(AudioServer.get_bus_volume_db(0)) * 100

func _on_jouer_pressed():
	$PanelModes.visible = true
	$Panel/ButtonJouer.visible = false
	$Panel/ButtonParamètres.visible = false
	$Panel/ButtonQuitter.visible = false

func _on_solo_pressed():
	Global.mode_jeu = "solo"
	Global.game_mode = "solo"
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_multi_local_pressed():
	Global.mode_jeu = "multi"
	Global.game_mode = "multi"
	get_tree().change_scene_to_file("res://scenes/game.tscn")

func _on_multi_en_ligne_pressed():
	get_tree().change_scene_to_file("res://scenes/lobby_en_ligne.tscn")

func _on_retour_pressed():
	$PanelModes.visible = false
	$Panel/ButtonJouer.visible = true
	$Panel/ButtonParamètres.visible = true
	$Panel/ButtonQuitter.visible = true

func _on_parametres_pressed():
	$PanelParametres.visible = true
	$Panel/ButtonJouer.visible = false
	$Panel/ButtonParamètres.visible = false
	$Panel/ButtonQuitter.visible = false

func _on_retour_parametres_pressed():
	$PanelParametres.visible = false
	$Panel/ButtonJouer.visible = true
	$Panel/ButtonParamètres.visible = true
	$Panel/ButtonQuitter.visible = true

func _on_volume_changed(value: float):
	var volume_db = linear_to_db(value / 100.0)
	AudioServer.set_bus_volume_db(0, volume_db)
	
	if music_player:
		music_player.volume_db = volume_db

func _on_quitter_pressed():
	get_tree().quit()
