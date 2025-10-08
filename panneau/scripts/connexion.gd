# connexion.gd (attaché au Control racine de connexion.tscn)
extends Control

const SIGNUP_SCENE := "res://scenes/inscription-page1.tscn"  # adapte le chemin exact

@onready var btn_inscription: Button = $connexionFrame/ButtonInscription

func _ready() -> void:
	btn_inscription.pressed.connect(_on_inscription_pressed)
	btn_inscription.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _on_inscription_pressed() -> void:
	var err := get_tree().change_scene_to_file(SIGNUP_SCENE)
	if err != OK:
		push_error("change_scene error: %s" % err)
