extends Control

signal ami_ajoute

@onready var input_pseudo = $PanelContainer/MarginContainer/VBoxContainer/LineEditPseudo
@onready var label_msg = $PanelContainer/MarginContainer/VBoxContainer/LabelMessage
@onready var btn_envoyer = $PanelContainer/MarginContainer/VBoxContainer/HBoxContainer/BtnEnvoyer
@onready var btn_annuler = $PanelContainer/MarginContainer/VBoxContainer/HBoxContainer/BtnAnnuler

func _ready():
	# Connexions
	btn_envoyer.pressed.connect(_on_envoyer_pressed)
	btn_annuler.pressed.connect(_on_annuler_pressed)
	
	# Initialisation
	label_msg.text = ""
	input_pseudo.grab_focus()

func _on_annuler_pressed():
	queue_free() # Ferme la fenêtre

func _on_envoyer_pressed():
	var pseudo = input_pseudo.text.strip_edges()
	
	if pseudo == "":
		afficher_message("Veuillez entrer un pseudo.", Color.RED)
		return
	
	if pseudo == Global.username:
		afficher_message("Vous ne pouvez pas vous ajouter vous-même.", Color.RED)
		return

	# Désactiver le bouton pour éviter le double clic
	btn_envoyer.disabled = true
	afficher_message("Recherche du joueur...", Color.WHITE)

	# 1. Trouver l'ID du joueur via son pseudo
	ApiClient.recuperer_joueur_par_username(pseudo, func(succes, data):
		if succes and data:
			var id_ami = str(data.get("userId")) # On récupère l'UUID
			_envoyer_demande_finale(id_ami)
		else:
			btn_envoyer.disabled = false
			afficher_message("Joueur introuvable.", Color.RED)
	)

func _envoyer_demande_finale(id_receiver: String):
	afficher_message("Envoi de la demande...", Color.WHITE)
	
	# 2. Envoyer la demande d'amitié avec les IDs
	ApiClient.envoyer_demande_ami(Global.user_id, id_receiver, func(succes, reponse):
		btn_envoyer.disabled = false
		
		if succes:
			afficher_message("Demande envoyée !", Color.GREEN)
			emit_signal("ami_ajoute")
			await get_tree().create_timer(1.5).timeout
			queue_free() # Ferme la fenêtre après succès
		else:
			var err = "Erreur lors de l'envoi."
			if reponse and reponse.has("message"):
				err = reponse.get("message")
			afficher_message(err, Color.RED)
	)

func afficher_message(texte: String, couleur: Color):
	label_msg.text = texte
	label_msg.add_theme_color_override("font_color", couleur)
