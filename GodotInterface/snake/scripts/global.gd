extends Node

var mode_jeu: String = "solo" 
var game_mode: String = "solo"  


var player_id: String = ""
var username: String = ""
var user_id: String = ""
var auth_token: String = ""
var user_email: String = ""
var first_name: String = ""
var last_name: String = ""
var current_room_id: String = ""
var is_host: bool = false

var launched_from_panneau: bool = false

var taille_grille: int = 20
var taille_cellule: int = 20
var vitesse_serpent: float = 0.15

var score_joueur1: int = 0
var score_joueur2: int = 0
var meilleur_score: int = 0

func _ready():
	load_best_score()
	_parse_command_line_args()

func _parse_command_line_args():
	var args = OS.get_cmdline_args()
	var user_args = OS.get_cmdline_user_args()
	
	print("Arguments cmdline: ", args)
	print("Arguments user: ", user_args)
	
	var all_args = args + user_args
	
	for arg in all_args:
		if arg.begins_with("--token="):
			auth_token = arg.substr(8)
			launched_from_panneau = true
			print("Token reçu depuis panneau: ", auth_token.substr(0, 20) + "...")
		elif arg.begins_with("--user_id="):
			user_id = arg.substr(10)
			print("User ID reçu: ", user_id)
		elif arg.begins_with("--username="):
			username = arg.substr(11)
			print("Username reçu: ", username)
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
		print("SESSION PANNEAU CHARGEE")
		print("Username: ", username)
		print("User ID: ", user_id)
		print("launched_from_panneau: ", launched_from_panneau)
		print("**************************************************")

func is_logged_in() -> bool:
	return auth_token != "" and user_id != ""

func reset_scores():
	score_joueur1 = 0
	score_joueur2 = 0

func save_best_score():
	if score_joueur1 > meilleur_score:
		meilleur_score = score_joueur1
		var file = FileAccess.open("user://best_score.dat", FileAccess.WRITE)
		if file:
			file.store_32(meilleur_score)
			file.close()

func load_best_score():
	if FileAccess.file_exists("user://best_score.dat"):
		var file = FileAccess.open("user://best_score.dat", FileAccess.READ)
		if file:
			meilleur_score = file.get_32()
			file.close()
