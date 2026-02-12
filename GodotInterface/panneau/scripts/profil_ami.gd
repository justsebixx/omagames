extends Control

const AMIS := "res://scenes/amis.tscn"

@onready var label_pseudo = $MarginContainer/VBoxContainer/ContentPanel/VBoxContainer/HeaderSection/InfoSection/LabelPseudo
@onready var label_status = $MarginContainer/VBoxContainer/ContentPanel/VBoxContainer/HeaderSection/InfoSection/LabelStatus
@onready var avatar_rect = $MarginContainer/VBoxContainer/ContentPanel/VBoxContainer/HeaderSection/AvatarContainer/Avatar
@onready var btn_retour = $MarginContainer/VBoxContainer/HeaderPanel/HBoxContainer/BtnRetour
@onready var label_user_tag = $MarginContainer/VBoxContainer/ContentPanel/VBoxContainer/HeaderSection/InfoSection/LabelUserTag

var _user_id: String = ""
var _username: String = ""

func _ready() -> void:
	btn_retour.pressed.connect(_on_retour)
	btn_retour.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	# Récupérer les données passées via Global
	if Global.ami_user_id != "":
		_user_id = Global.ami_user_id
		_username = Global.ami_username
		_charger_profil_ami()

func setup(user_id: String, username: String) -> void:
	_user_id = user_id
	_username = username
	_charger_profil_ami()

func _charger_profil_ami() -> void:
	if _user_id == "":
		return
	
	# Récupérer les infos du joueur
	ApiClient.recuperer_joueur_par_userid(_user_id, func(ok, player_data):
		if ok and player_data:
			var pseudo = player_data.get("username", "Inconnu")
			var user_tag = player_data.get("userTag", "")
			var avatar_url = player_data.get("avatar", "")
			
			label_pseudo.text = pseudo
			label_user_tag.text = user_tag if user_tag != "" else "@" + pseudo
			label_status.text = "Hors ligne"
			
			if avatar_url != null and avatar_url != "":
				ApiClient.charger_image_url(str(avatar_url), avatar_rect)
		else:
			label_pseudo.text = "Erreur"
			label_status.text = "Impossible de charger le profil"
	)

func _on_retour() -> void:
	get_tree().change_scene_to_file(AMIS)
