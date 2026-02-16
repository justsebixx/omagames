extends Node

# Variables de session utilisateur
var player_id: String = ""
var username: String = ""
var user_id: String = ""
var auth_token: String = ""
var user_email: String = ""
var first_name: String = ""
var last_name: String = ""

var launched_from_panneau: bool = false

func _ready():
	_parse_command_line_args()

func _parse_command_line_args():
	var args = OS.get_cmdline_args()
	var user_args = OS.get_cmdline_user_args()
	
	print("[Platform] Arguments cmdline: ", args)
	print("[Platform] Arguments user: ", user_args)
	
	var all_args = args + user_args
	
	for arg in all_args:
		if arg.begins_with("--token="):
			auth_token = arg.substr(8)
			launched_from_panneau = true
			print("[Platform] Token reçu depuis panneau: ", auth_token.substr(0, 20) + "...")
		elif arg.begins_with("--user_id="):
			user_id = arg.substr(10)
			print("[Platform] User ID reçu: ", user_id)
		elif arg.begins_with("--username="):
			username = arg.substr(11)
			print("[Platform] Username reçu: ", username)
		elif arg.begins_with("--email="):
			user_email = arg.substr(8)
		elif arg.begins_with("--first_name="):
			first_name = arg.substr(13)
		elif arg.begins_with("--last_name="):
			last_name = arg.substr(12)
	
	if auth_token != "":
		ApiClient.set_auth_token(auth_token)
		if username == "":
			username = first_name if first_name != "" else user_email.split("@")[0]
		print("[Platform] SESSION PANNEAU CHARGEE")
		print("[Platform] Username: ", username)
		print("[Platform] User ID: ", user_id)
		print("[Platform] Token présent: ", auth_token != "")
		
		# Récupérer le player_id dès le démarrage
		_fetch_player_id()

func _fetch_player_id():
	"""Récupère le player_id depuis l'API en utilisant le user_id"""
	if user_id == "":
		return
	
	ApiClient.recuperer_joueur_par_userid(user_id, func(succes: bool, data: Variant):
		if succes and data is Dictionary:
			var player_data: Dictionary = data
			player_id = str(player_data.get("playerId", ""))
			print("[Platform] Player ID récupéré: ", player_id)
		else:
			print("[Platform] Erreur lors de la récupération du player_id")
	)

func is_logged_in() -> bool:
	return auth_token != "" and user_id != ""
