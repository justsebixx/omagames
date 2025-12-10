extends CanvasLayer

# Menu pause - S'affiche quand on appuie sur Échap

@onready var pause_panel: Panel = $PausePanel
@onready var settings_panel: VBoxContainer = $SettingsPanel

# Sliders paramètres
@onready var master_slider: HSlider = $SettingsPanel/MasterContainer/MasterSlider
@onready var master_value: Label = $SettingsPanel/MasterContainer/MasterValue
@onready var music_slider: HSlider = $SettingsPanel/MusicContainer/MusicSlider
@onready var music_value: Label = $SettingsPanel/MusicContainer/MusicValue
@onready var sfx_slider: HSlider = $SettingsPanel/SFXContainer/SFXSlider
@onready var sfx_value: Label = $SettingsPanel/SFXContainer/SFXValue

var is_paused: bool = false

func _ready():
	# Cacher le menu au démarrage
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	_init_audio_settings()

func _input(event):
	if event.is_action_pressed("pause"):
		_toggle_pause()

func _toggle_pause():
	is_paused = !is_paused
	visible = is_paused
	
	# En multijoueur, on ne pause pas le jeu mais on affiche juste le menu
	if not MultiplayerManager.is_multiplayer_active:
		get_tree().paused = is_paused
	
	if is_paused:
		_show_pause_menu()
	else:
		_hide_all()

func _show_pause_menu():
	pause_panel.visible = true
	settings_panel.visible = false

func _show_settings():
	pause_panel.visible = false
	settings_panel.visible = true
	_init_audio_settings()

func _hide_all():
	pause_panel.visible = false
	settings_panel.visible = false

func _init_audio_settings():
	var master_idx = AudioServer.get_bus_index("Master")
	var music_idx = AudioServer.get_bus_index("Music")
	var sfx_idx = AudioServer.get_bus_index("SFX")
	
	if master_idx >= 0:
		master_slider.value = db_to_linear(AudioServer.get_bus_volume_db(master_idx)) * 100
	else:
		master_slider.value = 100
	
	if music_idx >= 0:
		music_slider.value = db_to_linear(AudioServer.get_bus_volume_db(music_idx)) * 100
	else:
		music_slider.value = 100
	
	if sfx_idx >= 0:
		sfx_slider.value = db_to_linear(AudioServer.get_bus_volume_db(sfx_idx)) * 100
	else:
		sfx_slider.value = 100
	
	_update_volume_labels()

func _update_volume_labels():
	master_value.text = str(int(master_slider.value)) + "%"
	music_value.text = str(int(music_slider.value)) + "%"
	sfx_value.text = str(int(sfx_slider.value)) + "%"

# ==================== BOUTONS ====================

func _on_resume_button_pressed():
	_toggle_pause()

func _on_settings_button_pressed():
	_show_settings()

func _on_menu_button_pressed():
	# Retourner au lobby
	get_tree().paused = false
	
	# Déconnecter du serveur si en multijoueur
	if WebSocketClientPlatform.is_ws_connected():
		WebSocketClientPlatform.leave_room()
		WebSocketClientPlatform.disconnect_from_server()
		MultiplayerManager.stop_multiplayer()
	
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")

func _on_quit_button_pressed():
	# Déconnecter proprement avant de quitter
	if WebSocketClientPlatform.is_ws_connected():
		WebSocketClientPlatform.leave_room()
		WebSocketClientPlatform.disconnect_from_server()
	get_tree().quit()

func _on_back_button_pressed():
	_show_pause_menu()

# ==================== PARAMÈTRES AUDIO ====================

func _on_master_slider_changed(value: float):
	var master_idx = AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(value / 100.0))
	master_value.text = str(int(value)) + "%"

func _on_music_slider_changed(value: float):
	var music_idx = AudioServer.get_bus_index("Music")
	if music_idx >= 0:
		AudioServer.set_bus_volume_db(music_idx, linear_to_db(value / 100.0))
	music_value.text = str(int(value)) + "%"

func _on_sfx_slider_changed(value: float):
	var sfx_idx = AudioServer.get_bus_index("SFX")
	if sfx_idx >= 0:
		AudioServer.set_bus_volume_db(sfx_idx, linear_to_db(value / 100.0))
	sfx_value.text = str(int(value)) + "%"
