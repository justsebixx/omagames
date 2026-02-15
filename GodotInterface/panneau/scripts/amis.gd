extends Control

const PROFIL_UTILISATEUR_SCENE := "res://scenes/ModificationUtilisateur.tscn"
const PARAMETRES := "res://scenes/parametres.tscn"
const HOME := "res://scenes/home.tscn"
const JEUX := "res://scenes/liste_jeux.tscn"
const BOUTIQUE := "res://scenes/boutique.tscn"
const PANIER := "res://scenes/panier.tscn"
const ACTUALITE := "res://scenes/actualite.tscn"
const PROFIL_JOUEUR_SCENE := "res://scenes/ProfilJoueur.tscn"
const PROFIL_AMI_SCENE := "res://scenes/ProfilAmi.tscn"
const AJOUT_AMI_SCENE = preload("res://scenes/AjoutAmi.tscn")

const FRIEND_CARD_SCENE = preload("res://scenes/friend_card.tscn")

@onready var friends_grid = $ScrollContainer/MarginContainer/VBoxContainer/Panel/FriendGrid
@onready var requests_grid = $ScrollContainer/MarginContainer/VBoxContainer/Panel/RequestsGrid
@onready var btn_profils = $ScrollContainer/MarginContainer/VBoxContainer/Panel/TextureButtonProfil

@onready var btn_panier: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonPanier") as Button
@onready var btn_accueil = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAccueil
@onready var btn_actualite: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonActualites") as Button
@onready var btn_jeux = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonJeux
@onready var btn_boutique = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonBoutique
@onready var btn_amis = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAmis
@onready var btn_profiljoueur = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonProfilJoueur
@onready var btn_parametres = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonParamètres
@onready var btn_ajouter = $ScrollContainer/MarginContainer/VBoxContainer/Panel/BtnAjouter


func _hide_panier_actualite_search() -> void:
	var panel := get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel")
	if panel == null:
		return

	for node_name in ["ButtonPanier", "Shoppingcart", "ButtonActualites", "LogoActualités", "LineEditRechercher"]:
		var n := (panel as Node).get_node_or_null(node_name)
		if n == null:
			continue
		if n is CanvasItem:
			(n as CanvasItem).visible = false
		if n is Control:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	_hide_panier_actualite_search()
	ApiClient.afficher_mon_avatar(btn_profils)
	_setup_navigation()
	_charger_liste_amis()
	btn_ajouter.pressed.connect(_on_ajouter_ami_pressed)
	btn_ajouter.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _charger_liste_amis() -> void:
	print("Chargement des amis...")
	
	if Global.user_id == "":
		print("Utilisateur non connecté.")
		return
	
	# Utiliser pending au lieu de received pour n'avoir que les demandes en attente (status=0)
	ApiClient.recuperer_demandes_en_attente(Global.user_id, func(succes, data):
		if succes and data is Array:
			_remplir_demandes(data)
	)


	ApiClient.recuperer_amis(Global.user_id, func(succes, data):
		if succes and data is Array:
			_remplir_grille(data)
		else:
			print("Erreur récupération amis : ", data)
	)

func _remplir_demandes(liste: Array) -> void:
	for child in requests_grid.get_children(): child.queue_free()
	
	for data in liste:
		var card = FRIEND_CARD_SCENE.instantiate()
		requests_grid.add_child(card)
		
		var friendship_id = str(int(data.get("idFriendship")))
		var requester_id = str(data.get("userIdRequester"))
		
		# Connecter les signaux AVANT l'appel API pour éviter les problèmes de timing
		card.accept_requested.connect(_on_accepter_ami)
		card.delete_requested.connect(_on_refuser_ami)
		
		ApiClient.recuperer_joueur_par_userid(requester_id, func(ok, p_data):
			if ok and p_data:
				var pseudo = p_data.get("username", "Inconnu")
				var raw_avatar = p_data.get("avatar")
				var avatar = str(raw_avatar) if raw_avatar != null else ""
				if is_instance_valid(card):
					card.setup_request_card(pseudo, requester_id, friendship_id, avatar)
		)

func _remplir_grille(liste_amis: Array) -> void:
	for child in friends_grid.get_children():
		child.queue_free()
	
	for ami_data in liste_amis:
		var card = FRIEND_CARD_SCENE.instantiate()
		friends_grid.add_child(card)
		
		var friendship_id = str(int(ami_data.get("idFriendship")))
		var id_req = str(ami_data.get("userIdRequester", ""))
		var id_rec = str(ami_data.get("userIdReceiver", ""))
		
		var ami_id = ""
		if id_req != "" and id_req != Global.user_id:
			ami_id = id_req
		elif id_rec != "" and id_rec != Global.user_id:
			ami_id = id_rec
			
	
		card.setup_card("Chargement...", "Hors ligne", false, ami_id, friendship_id, "")
		
		card.delete_requested.connect(_on_supprimer_ami)
		card.profile_requested.connect(_on_voir_profil)
		
		if ami_id != "":
			ApiClient.recuperer_joueur_par_userid(ami_id, func(ok, player_data):
				_on_joueur_recu(ok, player_data, card, ami_id, friendship_id)
			)

func _on_joueur_recu(ok: bool, player_data, card: Control, ami_id: String, f_id: String):
	if ok and player_data:
		var pseudo = player_data.get("username", "Inconnu")
		# On s'assure que l'avatar n'est pas "null" (Nil)
		var raw_avatar = player_data.get("avatar")
		var avatar = str(raw_avatar) if raw_avatar != null else ""
		
		if avatar == "":
			ApiClient.recuperer_utilisateur(ami_id, func(ok_u, user_data):
				var final_avatar = ""
				if ok_u and user_data:
					var u_avatar = user_data.get("avatar")
					final_avatar = str(u_avatar) if u_avatar != null else ""
				if is_instance_valid(card):
					card.setup_card(pseudo, "Hors ligne", false, ami_id, f_id, final_avatar)
			)
		else:
			if is_instance_valid(card):
				card.setup_card(pseudo, "Hors ligne", false, ami_id, f_id, avatar)


func _on_accepter_ami(friendship_id: String, username: String):
	print("Acceptation de : ", username)
	ApiClient.accepter_demande_ami(friendship_id, func(succes, rep):
		if succes:
			print("Ami accepté !")
			_charger_liste_amis()
	)

func _on_refuser_ami(friendship_id: String, username: String):
	print("Refus de : ", username)
	_on_supprimer_ami(friendship_id, username)
	
func _on_supprimer_ami(friendship_id: String, username: String):
	print("Suppression de l'amitié : ", friendship_id)
	ApiClient.supprimer_amitie(friendship_id, func(succes, _rep):
		if succes:
			print("Ami supprimé.")
			_charger_liste_amis() # Rafraîchir
	)

func _on_voir_profil(user_id: String, username: String):
	print("Voir profil : ", username)
	Global.ami_user_id = user_id
	Global.ami_username = username
	get_tree().change_scene_to_file(PROFIL_AMI_SCENE)

func _setup_navigation() -> void:
	if btn_panier:
		btn_panier.pressed.connect(func(): _nav(PANIER))
	btn_profils.pressed.connect(func(): _nav(PROFIL_UTILISATEUR_SCENE))
	btn_jeux.pressed.connect(func(): _nav(JEUX))
	btn_boutique.pressed.connect(func(): _nav(BOUTIQUE))
	btn_amis.pressed.connect(func(): _charger_liste_amis())
	btn_profiljoueur.pressed.connect(func(): _nav(PROFIL_JOUEUR_SCENE))
	btn_parametres.pressed.connect(func(): _nav(PARAMETRES))
	btn_accueil.pressed.connect(func(): _nav(HOME))
	if btn_actualite:
		btn_actualite.pressed.connect(func(): _nav(ACTUALITE))
	
	var btns = [btn_profils, btn_jeux, btn_boutique, btn_amis, btn_profiljoueur, btn_parametres, btn_accueil]
	for b in btns:
		if b:
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

func _nav(path: String):
	get_tree().change_scene_to_file(path)
	
	
func _on_ajouter_ami_pressed() -> void:
	var popup = AJOUT_AMI_SCENE.instantiate()
	add_child(popup)
