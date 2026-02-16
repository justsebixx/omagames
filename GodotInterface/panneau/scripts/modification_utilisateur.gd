extends Control

const BASE := "ScrollContainer/MarginContainer/VBoxContainer/Panel/"
const PROFIL_UTILISATEUR_SCENE := "res://scenes/ModificationUtilisateur.tscn"
const PARAMETRES := "res://scenes/parametres.tscn"
const HOME := "res://scenes/home.tscn"
const JEUX := "res://scenes/liste_jeux.tscn"
const BOUTIQUE = "res://scenes/boutique.tscn"
const AMIS = "res://scenes/amis.tscn"
const PANIER = "res://scenes/panier.tscn"
const ACTUALITE = "res://scenes/actualite.tscn"
const PROFIL_JOUEUR_SCENE := "res://scenes/ProfilJoueur.tscn"
const CONNEXION := "res://scenes/connexion.tscn"


@onready var button_sauvegarde: Button = \
	get_node_or_null(BASE + "ButtonSauvegarderinfos") as Button

@onready var required_fields: Array[LineEdit] = [
	get_node_or_null(BASE + "LineEditMail") as LineEdit,
	get_node_or_null(BASE + "LineEditPseudo") as LineEdit,
	get_node_or_null(BASE + "LineEditTelephone") as LineEdit,
	get_node_or_null(BASE + "LineEditPrénom") as LineEdit,
	get_node_or_null(BASE + "LineEditNom") as LineEdit,
	get_node_or_null(BASE + "LineEditAdresse") as LineEdit,
	get_node_or_null(BASE + "LineCodePostal") as LineEdit,
	get_node_or_null(BASE + "LineEditVille") as LineEdit,
]

var _field_labels := {
	"LineEditMail": "E-mail",
	"LineEditPseudo": "Pseudo",
	"LineEditTelephone": "Téléphone",
	"LineEditPrénom": "Prénom",
	"LineEditNom": "Nom",
	"LineEditAdresse": "Adresse",
	"LineCodePostal": "Code postal",
	"LineEditVille": "Ville",
}
const HOME_SCENE := "res://scenes/home.tscn"  # adapte le chemin exact
var _orig_normal: Dictionary = {}
var _orig_focus:  Dictionary = {}
@onready var btn_panier: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonPanier") as Button
@onready var btn_accueil: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAccueil
@onready var btn_actualite: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonActualites") as Button
@onready var btn_profils: TextureButton = $ScrollContainer/MarginContainer/VBoxContainer/Panel/TextureButtonProfil
@onready var btn_jeux: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonJeux
@onready var btn_boutique: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonBoutique
@onready var btn_amis: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAmis
@onready var btn_profiljoueur: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonProfilJoueur
@onready var btn_parametres: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonParamètres
@onready var btn_deconnexion: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonDeconnexion") as Button
@onready var btn_supprimer_compte: Button = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonSupprimerCompte") as Button
@onready var label_alerte: Label = get_node_or_null(BASE + "LabelAlerte") as Label
@onready var option_pays: OptionButton = get_node_or_null(BASE + "OptionButtonPays") as OptionButton

# Avatar upload
var avatar_preview: TextureRect = null
var btn_changer_photo: Button = null
var file_dialog: FileDialog = null
var avatar_status_label: Label = null

# Liste des pays disponibles
const PAYS_LIST := ["France", "Belgique", "Suisse", "Canada", "Luxembourg", "Monaco", "Maroc", "Tunisie", "Algérie", "Sénégal", "Côte d'Ivoire", "Allemagne", "Espagne", "Italie", "Portugal", "Royaume-Uni", "États-Unis", "Autre"]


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

	if button_sauvegarde == null:
		push_error("Introuvable: " + BASE + "ButtonSauvegarderinfos")
		return

	for le in required_fields:
		if le == null:
			push_error("Un LineEdit requis est introuvable sous " + BASE + " (vérifie les noms).")
			return

	_ensure_warning_label()
	_initialiser_option_pays()
	_creer_bouton_avatar()
	_charger_donnees_profil()
	ApiClient.afficher_mon_avatar(btn_profils)	
	label_alerte.visible = false 

	btn_profils.pressed.connect(_on_profils_pressed)
	btn_jeux.pressed.connect(_on_jeux_pressed)
	btn_boutique.pressed.connect(_on_boutique_pressed)
	btn_amis.pressed.connect(_on_amis_pressed)
	btn_parametres.pressed.connect(_on_parametres_pressed)
	btn_accueil.pressed.connect(_on_accueil_pressed)
	if btn_deconnexion:
		btn_deconnexion.pressed.connect(_on_deconnexion_pressed)
	if btn_supprimer_compte:
		btn_supprimer_compte.pressed.connect(_on_supprimer_compte_pressed)
	
	btn_profils.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_jeux.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_boutique.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_amis.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_parametres.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_accueil.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if btn_deconnexion:
		btn_deconnexion.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND



	button_sauvegarde.pressed.connect(_on_save_pressed)
	for le in required_fields:
		var n := le.get_theme_stylebox("normal")
		var f := le.get_theme_stylebox("focus")
		_orig_normal[le] = n if n == null else n.duplicate()
		_orig_focus[le]  = f if f == null else f.duplicate()
		le.text_changed.connect(_on_field_changed.bind(le))

func _on_save_pressed() -> void:
	var missing: Array[String] = []
	var all_ok := true

	for le in required_fields:
		var t := le.text.strip_edges()
		var ok := t != ""

		if le.name == "LineCodePostal":
			ok = ok and _is_valid_cp(t)
			if not ok and t != "":
				missing.append("Code postal (4-10 chiffres)")

		if not ok:
			missing.append(_field_labels.get(le.name, le.name))

		_mark_error(le, not ok)
		if not ok:
			all_ok = false

	if all_ok:
		label_alerte.visible = false
		label_alerte.text = ""
		print("Tous les champs requis sont remplis. → Procéder à la sauvegarde.")
		_sauvegarder_donnees_profil()
	else:
		label_alerte.visible = true
		label_alerte.text = "Veuillez remplir: " + ", ".join(missing) + "."

# ——— Sauvegarde des données ———
var _save_pending := 0
var _save_errors: Array[String] = []

func _sauvegarder_donnees_profil() -> void:
	var user = ApiClient.utilisateur_actuel
	# Utiliser Global.user_id qui est fiable (défini à la connexion)
	var user_id = Global.user_id
	if user_id == "" or user_id == "null":
		user_id = str(user.get("userId", ""))
	var joueur = ApiClient.joueur_actuel
	
	print("[Save] user_id: ", user_id, " joueur: ", joueur)
	
	if user_id == "" or user_id == "null":
		label_alerte.visible = true
		label_alerte.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
		label_alerte.text = "❌ Erreur: session invalide, veuillez vous reconnecter."
		return
	
	# Récupérer les valeurs des champs
	var email = get_node(BASE + "LineEditMail").text.strip_edges()
	var prenom = get_node(BASE + "LineEditPrénom").text.strip_edges()
	var nom = get_node(BASE + "LineEditNom").text.strip_edges()
	var telephone = get_node(BASE + "LineEditTelephone").text.strip_edges()
	var pseudo = get_node(BASE + "LineEditPseudo").text.strip_edges()
	var adresse = get_node(BASE + "LineEditAdresse").text.strip_edges()
	var code_postal = get_node(BASE + "LineCodePostal").text.strip_edges()
	var ville = get_node(BASE + "LineEditVille").text.strip_edges()
	
	# Réinitialiser le compteur de sauvegardes en attente
	_save_pending = 3  # 3 appels API: utilisateur, joueur, adresse
	_save_errors = []
	
	# Désactiver le bouton pendant la sauvegarde
	button_sauvegarde.disabled = true
	button_sauvegarde.text = "Sauvegarde..."
	
	# 1. Mettre à jour l'utilisateur (email, prénom, nom, téléphone)
	var user_data = {
		"email": email,
		"firstName": prenom,
		"lastName": nom,
		"phone": telephone
	}
	
	ApiClient.mettre_a_jour_utilisateur(user_id, user_data, func(succes, data):
		if succes:
			print("✅ Utilisateur mis à jour avec succès")
			# Mettre à jour le cache local
			ApiClient.utilisateur_actuel["email"] = email
			ApiClient.utilisateur_actuel["firstName"] = prenom
			ApiClient.utilisateur_actuel["lastName"] = nom
		else:
			print("❌ Erreur lors de la mise à jour de l'utilisateur")
			_save_errors.append("utilisateur")
		_on_save_complete()
	)
	
	# 2. Mettre à jour le joueur (pseudo) ou le créer s'il n'existe pas
	if joueur != null and joueur.has("playerId"):
		var player_id = str(joueur.get("playerId"))
		var player_data = {
			"username": pseudo
		}
		
		ApiClient.mettre_a_jour_joueur(player_id, player_data, func(succes, data):
			if succes:
				print("✅ Joueur mis à jour avec succès")
				ApiClient.joueur_actuel["username"] = pseudo
			else:
				print("❌ Erreur lors de la mise à jour du joueur")
				_save_errors.append("pseudo")
			_on_save_complete()
		)
	else:
		# Créer le joueur s'il n'existe pas
		print("📝 Création du joueur...")
		ApiClient.creer_joueur(pseudo, user_id, func(succes, data):
			if succes:
				print("✅ Joueur créé avec succès")
				ApiClient.joueur_actuel = data
			else:
				print("❌ Erreur lors de la création du joueur")
				_save_errors.append("pseudo")
			_on_save_complete()
		)
	
	# 3. Mettre à jour l'adresse (utilise POST avec l'ID existant si disponible)
	var pays_selectionne = PAYS_LIST[option_pays.selected] if option_pays != null and option_pays.selected >= 0 else "France"
	var existing_address_id: int = -1
	if ApiClient.adresse_actuelle != null and ApiClient.adresse_actuelle.has("addressId"):
		existing_address_id = int(ApiClient.adresse_actuelle.get("addressId"))
	
	ApiClient.ajouter_adresse(user_id, adresse, ville, code_postal, pays_selectionne, func(succes, data):
		if succes:
			print("✅ Adresse mise à jour avec succès")
			ApiClient.adresse_actuelle = data
		else:
			print("❌ Erreur lors de la mise à jour de l'adresse")
			_save_errors.append("adresse")
		_on_save_complete()
	, existing_address_id)

func _on_save_complete() -> void:
	_save_pending -= 1
	
	if _save_pending <= 0:
		# Toutes les sauvegardes sont terminées
		button_sauvegarde.disabled = false
		button_sauvegarde.text = "Sauvegarder"
		
		if _save_errors.size() == 0:
			label_alerte.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))  # Vert
			label_alerte.text = "✅ Profil sauvegardé avec succès !"
			label_alerte.visible = true
			
			# Masquer le message après 3 secondes
			await get_tree().create_timer(3.0).timeout
			if is_instance_valid(label_alerte):
				label_alerte.visible = false
				label_alerte.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))  # Rouge
		else:
			label_alerte.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))  # Rouge
			label_alerte.text = "❌ Erreur: " + ", ".join(_save_errors)
			label_alerte.visible = true

# ——— Bouton Avatar Upload ———
func _creer_bouton_avatar() -> void:
	var panel = get_node(BASE.trim_suffix("/"))
	if panel == null:
		push_warning("Panel introuvable pour le bouton avatar")
		return
	
	# Conteneur horizontal pour aperçu + bouton
	var hbox = HBoxContainer.new()
	hbox.name = "AvatarContainer"
	hbox.position = Vector2(537, 340)
	hbox.set("theme_override_constants/separation", 16)
	panel.add_child(hbox)
	
	# Aperçu de l'avatar (rond avec clip)
	avatar_preview = TextureRect.new()
	avatar_preview.name = "AvatarPreview"
	avatar_preview.custom_minimum_size = Vector2(80, 80)
	avatar_preview.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	avatar_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	
	# Style arrondi pour l'aperçu
	var clip_style = StyleBoxFlat.new()
	clip_style.bg_color = Color(0.18, 0.18, 0.18)
	clip_style.set_corner_radius_all(40)
	avatar_preview.add_theme_stylebox_override("panel", clip_style)
	hbox.add_child(avatar_preview)
	
	# Conteneur vertical pour bouton + label status
	var vbox = VBoxContainer.new()
	vbox.set("theme_override_constants/separation", 6)
	hbox.add_child(vbox)
	
	# Bouton stylisé "Changer la photo"
	btn_changer_photo = Button.new()
	btn_changer_photo.name = "ButtonChangerPhoto"
	btn_changer_photo.text = "  📷  Changer la photo"
	btn_changer_photo.custom_minimum_size = Vector2(200, 40)
	btn_changer_photo.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	# Style normal — gradient bleu-violet premium
	var style_normal = StyleBoxFlat.new()
	style_normal.bg_color = Color(0.25, 0.45, 0.85)
	style_normal.set_corner_radius_all(12)
	style_normal.set_border_width_all(0)
	style_normal.content_margin_left = 16.0
	style_normal.content_margin_right = 16.0
	style_normal.content_margin_top = 8.0
	style_normal.content_margin_bottom = 8.0
	btn_changer_photo.add_theme_stylebox_override("normal", style_normal)
	
	# Style hover — plus lumineux
	var style_hover = StyleBoxFlat.new()
	style_hover.bg_color = Color(0.35, 0.55, 0.95)
	style_hover.set_corner_radius_all(12)
	style_hover.content_margin_left = 16.0
	style_hover.content_margin_right = 16.0
	style_hover.content_margin_top = 8.0
	style_hover.content_margin_bottom = 8.0
	btn_changer_photo.add_theme_stylebox_override("hover", style_hover)
	
	# Style pressed — plus sombre
	var style_pressed = StyleBoxFlat.new()
	style_pressed.bg_color = Color(0.18, 0.35, 0.7)
	style_pressed.set_corner_radius_all(12)
	style_pressed.content_margin_left = 16.0
	style_pressed.content_margin_right = 16.0
	style_pressed.content_margin_top = 8.0
	style_pressed.content_margin_bottom = 8.0
	btn_changer_photo.add_theme_stylebox_override("pressed", style_pressed)
	
	# Style focus
	var style_focus = StyleBoxFlat.new()
	style_focus.bg_color = Color(0.25, 0.45, 0.85)
	style_focus.set_corner_radius_all(12)
	style_focus.set_border_width_all(2)
	style_focus.border_color = Color(0.5, 0.7, 1.0)
	style_focus.content_margin_left = 16.0
	style_focus.content_margin_right = 16.0
	style_focus.content_margin_top = 8.0
	style_focus.content_margin_bottom = 8.0
	btn_changer_photo.add_theme_stylebox_override("focus", style_focus)
	
	btn_changer_photo.add_theme_font_size_override("font_size", 14)
	btn_changer_photo.add_theme_color_override("font_color", Color(1, 1, 1))
	btn_changer_photo.add_theme_color_override("font_hover_color", Color(1, 1, 1))
	btn_changer_photo.add_theme_color_override("font_pressed_color", Color(0.85, 0.85, 0.85))
	
	btn_changer_photo.pressed.connect(_on_changer_photo_pressed)
	vbox.add_child(btn_changer_photo)
	
	# Label de statut (sous le bouton)
	avatar_status_label = Label.new()
	avatar_status_label.name = "AvatarStatusLabel"
	avatar_status_label.add_theme_font_size_override("font_size", 11)
	avatar_status_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	avatar_status_label.text = "PNG, JPG ou WEBP · 5 Mo max"
	vbox.add_child(avatar_status_label)
	
	# FileDialog (caché, s'ouvre au clic)
	file_dialog = FileDialog.new()
	file_dialog.name = "FileDialogAvatar"
	file_dialog.title = "Choisir une photo de profil"
	file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	file_dialog.filters = PackedStringArray(["*.png ; Images PNG", "*.jpg ; Images JPG", "*.jpeg ; Images JPEG", "*.webp ; Images WebP"])
	file_dialog.size = Vector2(700, 500)
	file_dialog.file_selected.connect(_on_photo_selectionnee)
	add_child(file_dialog)
	
	# Charger l'aperçu de l'avatar existant
	_charger_apercu_avatar()

func _on_changer_photo_pressed() -> void:
	file_dialog.popup_centered()

func _on_photo_selectionnee(path: String) -> void:
	if path == "":
		return
	
	# Afficher le chargement
	avatar_status_label.add_theme_color_override("font_color", Color(0.8, 0.7, 0.2))
	avatar_status_label.text = "⏳ Téléversement en cours..."
	btn_changer_photo.disabled = true
	
	var user = ApiClient.utilisateur_actuel
	if user == null:
		avatar_status_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
		avatar_status_label.text = "❌ Non connecté"
		btn_changer_photo.disabled = false
		return
	
	var user_id = str(user.get("userId"))
	
	ApiClient.televerser_avatar(user_id, path, func(succes, _data):
		btn_changer_photo.disabled = false
		if succes:
			avatar_status_label.add_theme_color_override("font_color", Color(0.2, 0.8, 0.2))
			avatar_status_label.text = "✅ Photo mise à jour !"
			
			# Rafraîchir l'aperçu
			_charger_apercu_avatar()
			ApiClient.afficher_mon_avatar(btn_profils)
			
			# Remettre le texte par défaut après 3s
			await get_tree().create_timer(3.0).timeout
			if is_instance_valid(avatar_status_label):
				avatar_status_label.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
				avatar_status_label.text = "PNG, JPG ou WEBP · 5 Mo max"
		else:
			avatar_status_label.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
			avatar_status_label.text = "❌ Erreur lors du téléversement"
	)

func _charger_apercu_avatar() -> void:
	if avatar_preview == null:
		return
	var user = ApiClient.utilisateur_actuel
	if user == null:
		return
	ApiClient.afficher_mon_avatar(avatar_preview)

# ——— Initialisation du bouton pays ———
func _initialiser_option_pays() -> void:
	if option_pays == null:
		push_warning("OptionButtonPays introuvable")
		return
	
	option_pays.clear()
	for pays in PAYS_LIST:
		option_pays.add_item(pays)
	
	# Sélectionner France par défaut
	option_pays.select(0)

# Convertit un code pays ISO en nom complet
func _get_country_name_from_code(code: String) -> String:
	var names = {
		"FR": "France",
		"BE": "Belgique",
		"CH": "Suisse",
		"CA": "Canada",
		"LU": "Luxembourg",
		"MC": "Monaco",
		"MA": "Maroc",
		"TN": "Tunisie",
		"DZ": "Algérie",
		"SN": "Sénégal",
		"CI": "Côte d'Ivoire",
		"DE": "Allemagne",
		"ES": "Espagne",
		"IT": "Italie",
		"PT": "Portugal",
		"GB": "Royaume-Uni",
		"US": "États-Unis",
		"XX": "Autre"
	}
	return names.get(code, "Autre")

func _charger_donnees_profil() -> void:
	var user = ApiClient.utilisateur_actuel
	
	# Vérifier que l'utilisateur est bien chargé
	if user == null:
		push_warning("Utilisateur non connecté, redirection vers connexion...")
		get_tree().change_scene_to_file("res://scenes/connexion.tscn")
		return
	
	var user_id = str(user.get("userId"))
	
	print("📥 Chargement initial du profil pour : ", user_id)
	
	# ÉTAPE 1 : Charger immédiatement les données depuis le cache (affichage instantané)
	if user.has("email"):
		get_node(BASE + "LineEditMail").text = user["email"]
	if user.has("firstName"):
		get_node(BASE + "LineEditPrénom").text = user["firstName"]
	if user.has("lastName"):
		get_node(BASE + "LineEditNom").text = user["lastName"]
	if user.has("phone"):
		get_node(BASE + "LineEditTelephone").text = user["phone"]
	
	# Si le joueur est en cache, charger le pseudo
	var joueur = ApiClient.joueur_actuel
	if joueur != null and joueur.has("username"):
		get_node(BASE + "LineEditPseudo").text = joueur["username"]
	
	# Si l'adresse est en cache, la charger
	var adresse = ApiClient.adresse_actuelle
	if adresse != null:
		if adresse.get("path"):
			get_node(BASE + "LineEditAdresse").text = adresse["path"]
		elif adresse.get("street"):
			get_node(BASE + "LineEditAdresse").text = adresse["street"]
		
		if adresse.get("zipCode"):
			get_node(BASE + "LineCodePostal").text = adresse["zipCode"]
		elif adresse.get("postalCode"):
			get_node(BASE + "LineCodePostal").text = adresse["postalCode"]
			
		if adresse.get("city"):
			get_node(BASE + "LineEditVille").text = adresse["city"]
		
		if adresse.get("country") and option_pays != null:
			var country_code = adresse["country"]
			var country_name = _get_country_name_from_code(country_code)
			for i in range(PAYS_LIST.size()):
				if PAYS_LIST[i] == country_name:
					option_pays.select(i)
					break
	
	print("✅ Données initiales affichées depuis le cache")
	
	# ÉTAPE 2 : Rafraîchir depuis l'API pour avoir les données les plus récentes
	print("🔄 Rafraîchissement depuis la base de données...")
	
	# 1. Rafraîchir les données utilisateur depuis l'API
	ApiClient.recuperer_utilisateur(user_id, func(succes, data):
		if succes and data is Dictionary:
			print("✅ Données utilisateur rafraîchies depuis l'API")
			print("[API] Réponse utilisateur: ", data)
			
			# Vérifier si la réponse est wrappée dans un champ "data"
			var user_data = data
			if data.has("data") and data["data"] is Dictionary:
				user_data = data["data"]
			
			# Mettre à jour le cache sans perdre le userId
			if user_data.has("userId"):
				ApiClient.utilisateur_actuel = user_data
			else:
				# Fusionner avec le cache existant
				for key in user_data.keys():
					ApiClient.utilisateur_actuel[key] = user_data[key]
			
			# Mettre à jour les champs
			if user_data.get("email"):
				get_node(BASE + "LineEditMail").text = user_data["email"]
			if user_data.get("firstName"):
				get_node(BASE + "LineEditPrénom").text = user_data["firstName"]
			if user_data.get("lastName"):
				get_node(BASE + "LineEditNom").text = user_data["lastName"]
			if user_data.get("phone"):
				get_node(BASE + "LineEditTelephone").text = user_data["phone"]
		else:
			print("⚠️ Impossible de rafraîchir les données utilisateur (cache utilisé)")
	)

	# 2. Rafraîchir les données du joueur (pseudo) depuis l'API
	ApiClient.recuperer_joueur_par_userid(user_id, func(succes, data):
		if succes and data is Dictionary:
			print("✅ Données joueur rafraîchies depuis l'API")
			print("[API] Réponse joueur: ", data)
			
			# Vérifier si la réponse est wrappée
			var player_data = data
			if data.has("data") and data["data"] is Dictionary:
				player_data = data["data"]
			
			# Mettre à jour le cache
			ApiClient.joueur_actuel = player_data
			
			# Mettre à jour le champ pseudo
			if player_data.get("username"):
				get_node(BASE + "LineEditPseudo").text = player_data["username"]
				print("📝 Pseudo rafraîchi : ", player_data["username"])
		else:
			print("⚠️ Aucun profil joueur trouvé (sera créé à la sauvegarde)")
			ApiClient.joueur_actuel = null
	)

	# 3. Rafraîchir l'adresse depuis l'API
	ApiClient.recuperer_adresse(user_id, func(succes, data):
		if succes and data:
			print("✅ Adresse rafraîchie depuis l'API")
			# Stocker l'adresse
			ApiClient.adresse_actuelle = data
			
			# Mettre à jour les champs d'adresse
			if data.get("path"):
				get_node(BASE + "LineEditAdresse").text = data["path"]
			elif data.get("street"):
				get_node(BASE + "LineEditAdresse").text = data["street"]
			
			if data.get("zipCode"):
				get_node(BASE + "LineCodePostal").text = data["zipCode"]
			elif data.get("postalCode"):
				get_node(BASE + "LineCodePostal").text = data["postalCode"]
				
			if data.get("city"):
				get_node(BASE + "LineEditVille").text = data["city"]
			
			# Charger le pays dans le OptionButton (convertir code ISO -> nom)
			if data.get("country") and option_pays != null:
				var country_code = data["country"]
				var country_name = _get_country_name_from_code(country_code)
				for i in range(PAYS_LIST.size()):
					if PAYS_LIST[i] == country_name:
						option_pays.select(i)
						break
		else:
			print("⚠️ Aucune adresse trouvée (sera créée à la sauvegarde)")
			# Pas d'adresse existante
			ApiClient.adresse_actuelle = null
	)
	
func _on_actualite_pressed() -> void:
	var err = get_tree().change_scene_to_file(ACTUALITE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_profils_pressed() -> void:
	var err = get_tree().change_scene_to_file(PROFIL_UTILISATEUR_SCENE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_accueil_pressed() -> void:
	var err = get_tree().change_scene_to_file(HOME)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_jeux_pressed() -> void:
	var err = get_tree().change_scene_to_file(JEUX)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_parametres_pressed() -> void:
	var err = get_tree().change_scene_to_file(PARAMETRES)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_deconnexion_pressed() -> void:
	Global.logout()
	var err = get_tree().change_scene_to_file(CONNEXION)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_supprimer_compte_pressed() -> void:
	# Créer une boîte de dialogue de confirmation
	var dialog = ConfirmationDialog.new()
	dialog.dialog_text = "⚠️ ATTENTION !\n\nVoulez-vous vraiment supprimer votre compte ?\n\nCette action est IRRÉVERSIBLE et supprimera :\n• Toutes vos données personnelles\n• Votre profil joueur\n• Vos statistiques et scores\n• Votre inventaire\n\nÊtes-vous absolument sûr(e) ?"
	dialog.title = "Confirmation de suppression"
	dialog.ok_button_text = "OUI, SUPPRIMER MON COMPTE"
	dialog.cancel_button_text = "Annuler"
	dialog.dialog_autowrap = true
	
	# Connecter le signal de confirmation
	dialog.confirmed.connect(func():
		_executer_suppression_compte()
		dialog.queue_free()
	)
	
	# Connecter le signal d'annulation
	dialog.canceled.connect(func():
		print("Suppression de compte annulée")
		dialog.queue_free()
	)
	
	add_child(dialog)
	dialog.popup_centered(Vector2(500, 300))

func _executer_suppression_compte() -> void:
	var user = ApiClient.utilisateur_actuel
	if user == null:
		push_warning("Utilisateur non connecté")
		return
	
	var user_id = str(user.get("userId"))
	
	# Désactiver les boutons pendant la suppression
	if btn_supprimer_compte:
		btn_supprimer_compte.disabled = true
		btn_supprimer_compte.text = "Suppression en cours..."
	
	if button_sauvegarde:
		button_sauvegarde.disabled = true
	
	print("🗑️ Suppression du compte utilisateur : ", user_id)
	
	# Appeler l'API pour supprimer l'utilisateur
	ApiClient.supprimer_utilisateur(user_id, func(succes, data):
		if succes:
			print("✅ Compte supprimé avec succès")
			
			# Afficher un message de confirmation
			var confirmation = AcceptDialog.new()
			confirmation.dialog_text = "✅ Votre compte a été supprimé avec succès.\n\nVous allez être redirigé vers la page de connexion."
			confirmation.title = "Compte supprimé"
			confirmation.ok_button_text = "OK"
			
			confirmation.confirmed.connect(func():
				# Déconnecter et rediriger vers la page de connexion
				Global.logout()
				get_tree().change_scene_to_file(CONNEXION)
				confirmation.queue_free()
			)
			
			add_child(confirmation)
			confirmation.popup_centered()
		else:
			print("❌ Erreur lors de la suppression du compte")
			
			# Afficher un message d'erreur
			var erreur = AcceptDialog.new()
			erreur.dialog_text = "❌ Une erreur est survenue lors de la suppression de votre compte.\n\nVeuillez réessayer plus tard ou contacter le support."
			erreur.title = "Erreur"
			erreur.ok_button_text = "OK"
			
			erreur.confirmed.connect(func():
				# Réactiver les boutons
				if btn_supprimer_compte:
					btn_supprimer_compte.disabled = false
					btn_supprimer_compte.text = "Supprimer le compte"
				if button_sauvegarde:
					button_sauvegarde.disabled = false
				erreur.queue_free()
			)
			
			add_child(erreur)
			erreur.popup_centered()
	)

func _on_boutique_pressed() -> void:
	var err = get_tree().change_scene_to_file(BOUTIQUE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_panier_pressed() -> void:
	var err = get_tree().change_scene_to_file(PANIER)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)

func _on_amis_pressed() -> void:
	var err = get_tree().change_scene_to_file(AMIS)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)
		
func _on_profiljoueur_pressed() -> void:
	var err = get_tree().change_scene_to_file(PROFIL_JOUEUR_SCENE)
	if err != OK:
		push_error("Erreur lors du changement de scène: %s" % err)
		
		
# Fonctions pour les effets visuels des boutons
func _on_any_button_pressed(button: Button) -> void:
	button.modulate = Color(0.8, 0.8, 0.8)
	print("Bouton pressé :", button.name)

func _on_any_button_up(button: Button) -> void:
	button.modulate = Color(1, 1, 1)
	

func _on_field_changed(_new_text: String, le: LineEdit) -> void:
	var t := le.text.strip_edges()
	var ok := t != ""
	if le.name == "LineCodePostal":
		ok = ok and _is_valid_cp(t)
	_mark_error(le, not ok)

func _mark_error(le: LineEdit, is_error: bool) -> void:
	if is_error:
		var sb := StyleBoxFlat.new()
		sb.bg_color = le.get_theme_color("background_color")
		sb.border_color = Color(1.0, 0.2, 0.2)  # rouge
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(4)
		le.add_theme_stylebox_override("normal", sb)
		le.add_theme_stylebox_override("focus", sb)
	else:
		var n := _orig_normal.get(le) as StyleBox
		var f := _orig_focus.get(le)  as StyleBox
		if n != null:
			le.add_theme_stylebox_override("normal", n)
		else:
			le.remove_theme_stylebox_override("normal")
		if f != null:
			le.add_theme_stylebox_override("focus", f)
		else:
			le.remove_theme_stylebox_override("focus")

# ——— Helpers ———

func _ensure_warning_label() -> void:
	if label_alerte != null:
		_configure_label_style(label_alerte)
		label_alerte.visible = false
		return

	var parent := button_sauvegarde.get_parent()
	if parent == null:
		return
	label_alerte = Label.new()
	label_alerte.name = "LabelAlerte"
	_configure_label_style(label_alerte)
	label_alerte.visible = false
	parent.add_child(label_alerte)

	if parent is Container:
		var idx := (parent as Node).get_children().find(button_sauvegarde)
		if idx >= 0:
			(parent as Container).move_child(label_alerte, idx)

func _configure_label_style(l: Label) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2)) # rouge

func _is_valid_cp(cp: String) -> bool:
	# Accepter les codes postaux de 4 à 10 chiffres (FR: 5, BE: 4, etc.)
	if cp.length() < 4 or cp.length() > 10:
		return false
	for ch in cp:
		if ch < "0" or ch > "9":
			return false
	return true
