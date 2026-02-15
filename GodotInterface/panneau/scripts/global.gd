extends Node

var player_id: String = ""
var username: String = ""
var user_id: String = ""
var auth_token: String = ""
var user_email: String = ""
var first_name: String = ""
var last_name: String = ""

# Variables pour le profil ami
var ami_user_id: String = ""
var ami_username: String = ""

var inscription_nom: String = ""
var inscription_prenom: String = ""
var inscription_date_naissance: String = ""
var inscription_telephone: String = ""
var inscription_localisation: String = ""
var inscription_pseudo: String = ""
var inscription_email: String = ""
var inscription_email_confirm: String = ""
var inscription_password: String = ""
var inscription_password_confirm: String = ""
var inscription_country_iso: String = ""  # pour restaurer l'UI (OptionButton)


func _ready():
	pass


func clear_inscription_data():
	inscription_nom = ""
	inscription_prenom = ""
	inscription_date_naissance = ""
	inscription_telephone = ""
	inscription_localisation = ""
	inscription_pseudo = ""
	inscription_email = ""
	inscription_email_confirm = ""
	inscription_password = ""
	inscription_password_confirm = ""
	inscription_country_iso = ""


func logout():
	player_id = ""
	username = ""
	user_id = ""
	auth_token = ""
	user_email = ""
	first_name = ""
	last_name = ""
	ApiClient.set_auth_token("")


func is_logged_in() -> bool:
	return auth_token != "" and user_id != ""
