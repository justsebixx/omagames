extends PanelContainer

# Signaux pour communiquer avec la liste d'amis
signal delete_requested(friendship_id, username)
signal profile_requested(user_id, username)
signal accept_requested(friendship_id, username)

# Références au contenu visible
@onready var username_lbl = $BaseContent/VBoxContainer/Username
@onready var status_lbl = $BaseContent/VBoxContainer/StatusLabel
@onready var avatar_rect = $BaseContent/VBoxContainer/TopLayout/Avatar
@onready var status_indicator = $BaseContent/VBoxContainer/TopLayout/Avatar/StatusIndicator
@onready var btn_menu_open = $BaseContent/VBoxContainer/TopLayout/BtnMenu

# Références au Menu "Gérer" (Overlay)
# IMPORTANT: Assure-toi que ces noeuds existent et sont bien nommés dans ta scène
@onready var menu_overlay = $MenuOverlay
@onready var btn_retour = $MenuOverlay/MarginContainer/VBoxContainer/Header/BtnRetour
@onready var btn_profil = $MenuOverlay/MarginContainer/VBoxContainer/BtnProfil
@onready var btn_infos = $MenuOverlay/MarginContainer/VBoxContainer/BtnInfos
@onready var btn_supprimer = $MenuOverlay/MarginContainer/VBoxContainer/BtnSupprimer
@onready var request_actions = $BaseContent/VBoxContainer/RequestActions
@onready var btn_accept = $BaseContent/VBoxContainer/RequestActions/BtnAccept
@onready var btn_refuse = $BaseContent/VBoxContainer/RequestActions/BtnRefuse

# Données stockées
var _friendship_id = ""
var _user_id = ""
var _username = ""

func _ready():
	# Cacher le menu au départ
	menu_overlay.visible = false
	
	# Ouvrir / Fermer le menu
	btn_menu_open.pressed.connect(func(): menu_overlay.visible = true)
	btn_retour.pressed.connect(func(): menu_overlay.visible = false)
	
	# Actions du menu
	btn_profil.pressed.connect(_on_profil_click)
	btn_infos.pressed.connect(_on_infos_click)
	btn_supprimer.pressed.connect(_on_supprimer_click)
	btn_accept.pressed.connect(_on_accept_click)
	btn_refuse.pressed.connect(_on_delete_click)
	
	# Curseurs main
	btn_menu_open.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_retour.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_profil.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_infos.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_supprimer.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func setup_card(p_username: String, p_status: String, is_online: bool, p_user_id: String, p_friendship_id: String, p_avatar_url: String):
	_username = p_username
	_user_id = p_user_id
	_friendship_id = p_friendship_id
	
	username_lbl.text = "@" + p_username
	status_lbl.text = p_status
	
	# Couleur du point (Vert / Rouge)
	var style = status_indicator.get_theme_stylebox("panel").duplicate()
	style.bg_color = Color("2ecc71") if is_online else Color("e74c3c")
	status_indicator.add_theme_stylebox_override("panel", style)
	request_actions.visible = false
	
	if p_avatar_url != "":
		ApiClient.charger_image_url(p_avatar_url, avatar_rect)

func setup_request_card(p_username: String, p_user_id: String, p_friendship_id: String, p_avatar_url: String):
	_init_common(p_username, "Souhaite être votre ami", false, p_user_id, p_friendship_id, p_avatar_url)
	
	btn_menu_open.visible = false
	request_actions.visible = true
	
	var style = status_indicator.get_theme_stylebox("panel").duplicate()
	style.bg_color = Color.GRAY
	status_indicator.add_theme_stylebox_override("panel", style)
	
func _init_common(p_username, p_status, is_online, p_user_id, p_friendship_id, p_avatar_url):
	_username = p_username
	_user_id = p_user_id
	_friendship_id = p_friendship_id
	username_lbl.text = "@" + p_username
	status_lbl.text = p_status
	
	if request_actions.visible == false: # Si on n'est pas en mode demande
		var style = status_indicator.get_theme_stylebox("panel").duplicate()
		style.bg_color = Color("2ecc71") if is_online else Color("e74c3c")
		status_indicator.add_theme_stylebox_override("panel", style)

	if p_avatar_url != "":
		ApiClient.charger_image_url(p_avatar_url, avatar_rect)
		
func _on_accept_click():
	emit_signal("accept_requested", _friendship_id, _username)

func _on_delete_click():
	emit_signal("delete_requested", _friendship_id, _username)
	menu_overlay.visible = false

func _on_profil_click():
	emit_signal("profile_requested", _user_id, _username)
	menu_overlay.visible = false

func _on_infos_click():
	# Affiche le profil de l'ami (même action que Profil)
	emit_signal("profile_requested", _user_id, _username)
	menu_overlay.visible = false
	
func _on_supprimer_click():
	# On envoie l'ID de l'amitié pour la suppression API
	emit_signal("delete_requested", _friendship_id, _username)
	menu_overlay.visible = false
