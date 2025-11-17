extends Control

@onready var slider_music = $ScrollContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer/HSlider
@onready var slider_sfx = $ScrollContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer2/HSlider
@onready var slider_collect = $ScrollContainer/MarginContainer/VBoxContainer/Panel/HBoxContainer3/HSlider


func _ready():
	_load_audio_settings()

	# Valeurs initiales
	slider_music.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music"))
	slider_sfx.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX"))
	slider_collect.value = AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Collectibles"))

	slider_music.connect("value_changed", _on_music_changed)
	slider_sfx.connect("value_changed", _on_sfx_changed)
	slider_collect.connect("value_changed", _on_collect_changed)


func _on_music_changed(value):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), value)
	_save_audio_settings()

func _on_sfx_changed(value):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), value)
	_save_audio_settings()

func _on_collect_changed(value):
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Collectibles"), value)
	_save_audio_settings()


func _save_audio_settings():
	var cfg = ConfigFile.new()

	cfg.set_value("audio", "Music", slider_music.value)
	cfg.set_value("audio", "SFX", slider_sfx.value)
	cfg.set_value("audio", "Collectibles", slider_collect.value)

	cfg.save("user://settings.cfg")


func _load_audio_settings():
	var cfg = ConfigFile.new()
	if cfg.load("user://settings.cfg") != OK:
		return

	if cfg.has_section_key("audio", "Music"):
		slider_music.value = cfg.get_value("audio", "Music")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), slider_music.value)

	if cfg.has_section_key("audio", "SFX"):
		slider_sfx.value = cfg.get_value("audio", "SFX")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), slider_sfx.value)

	if cfg.has_section_key("audio", "Collectibles"):
		slider_collect.value = cfg.get_value("audio", "Collectibles")
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Collectibles"), slider_collect.value)
