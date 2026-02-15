extends Control

const PROFIL_UTILISATEUR_SCENE := "res://scenes/ModificationUtilisateur.tscn"
const PARAMETRES := "res://scenes/parametres.tscn"
const HOME := "res://scenes/home.tscn"
const JEUX := "res://scenes/liste_jeux.tscn"
const BOUTIQUE = "res://scenes/boutique.tscn"
const AMIS = "res://scenes/amis.tscn"
const PANIER = "res://scenes/panier.tscn"
const ACTUALITE = "res://scenes/actualite.tscn"
const PROFIL_JOUEUR_SCENE := "res://scenes/ProfilJoueur.tscn"

@onready var btn_panier: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonPanier
@onready var btn_accueil: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAccueil
@onready
var btn_actualite: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonActualites
@onready
var btn_profils: TextureButton = $ScrollContainer/MarginContainer/VBoxContainer/Panel/TextureButtonProfil
@onready var btn_jeux: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonJeux
@onready
var btn_boutique: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonBoutique
@onready var btn_amis: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonAmis
@onready
var btn_profiljoueur: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonProfilJoueur
@onready
var btn_parametres: Button = $ScrollContainer/MarginContainer/VBoxContainer/Panel/ButtonParamètres

# Labels pour affichage des points (optionnels - créés dynamiquement si absents)
var label_total_points: Label = null
var label_message: Label = null
var skins_container: VBoxContainer = null

# Skins disponibles à l'achat (correspondant à item.i_name dans la BDD)
var available_skins = [
	{"name": "Knight Rose", "item_name": "knightrose", "item_id": 1, "price": 200},
	{"name": "Knight Bleu", "item_name": "knightbleu", "item_id": 2, "price": 500},
	{"name": "Knight Vert", "item_name": "knightvert", "item_id": 3, "price": 1000}
]

var player_inventory: Array = []
var total_points: int = 0
var _owned_skin_ids_cache: Array = ["default"]


func _shared_dir_abs() -> String:
	var panneau_root := ProjectSettings.globalize_path("res://")
	# panneau/.. -> GodotInterface
	return panneau_root.path_join("..").path_join("shared")


func _shared_owned_skins_file_abs() -> String:
	return _shared_dir_abs().path_join("owned_skins.cfg")


func _get_platform_sprite_file(item_name: String) -> String:
	# Chemin absolu vers le sprite du projet jeux-platform (hors res:// du panneau)
	var panneau_root := ProjectSettings.globalize_path("res://")
	return panneau_root.path_join("..").path_join("jeux-platform").path_join("assets").path_join("sprites").path_join("%s.png" % item_name)


func _load_texture_from_file(file_path: String) -> Texture2D:
	var img := Image.new()
	var err := img.load(file_path)
	if err != OK:
		return null
	return ImageTexture.create_from_image(img)


func _ready() -> void:
	# Connexion du bouton profil à sa fonction dédiée

	ApiClient.afficher_mon_avatar(btn_profils)
	btn_panier.pressed.connect(_on_panier_pressed)
	btn_profils.pressed.connect(_on_profils_pressed)
	btn_jeux.pressed.connect(_on_jeux_pressed)
	btn_boutique.pressed.connect(_on_boutique_pressed)
	btn_amis.pressed.connect(_on_amis_pressed)
	btn_profiljoueur.pressed.connect(_on_profiljoueur_pressed)
	btn_parametres.pressed.connect(_on_parametres_pressed)
	btn_accueil.pressed.connect(_on_accueil_pressed)
	btn_actualite.pressed.connect(_on_actualite_pressed)

	btn_panier.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_profils.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_jeux.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_boutique.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_amis.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_profiljoueur.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_parametres.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_accueil.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn_actualite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	
	# Initialiser les composants de la boutique
	_init_shop_components()
	_load_owned_skins_file_cache()
	
	# Charger les données du joueur
	_load_player_data()


func _load_owned_skins_file_cache() -> void:
	# Stockage partagé entre projets (panneau + jeux-platform)
	var dir := _shared_dir_abs()
	DirAccess.make_dir_recursive_absolute(dir)

	var config := ConfigFile.new()
	var err := config.load(_shared_owned_skins_file_abs())
	if err == OK:
		var loaded = config.get_value("skins", "owned", ["default"])
		_owned_skin_ids_cache = loaded if loaded is Array else ["default"]
		if not "default" in _owned_skin_ids_cache:
			_owned_skin_ids_cache.append("default")
	else:
		_owned_skin_ids_cache = ["default"]


func _init_shop_components():
	"""Initialise ou récupère les composants de la boutique"""
	# Chercher le Panel2 ou créer les composants ailleurs
	var panel2 = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel2")
	
	if not panel2:
		# Si Panel2 n'existe pas, créer les composants dans Panel
		var panel = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel")
		if panel:
			# Créer un container vertical pour la boutique
			var shop_container = VBoxContainer.new()
			shop_container.name = "ShopContainer"
			# Zone contenu (à droite du menu)
			# Décalé sous le titre "Boutique" de la scène
			shop_container.position = Vector2(230, 210)
			shop_container.custom_minimum_size = Vector2(650, 600)
			shop_container.add_theme_constant_override("separation", 15)
			panel.add_child(shop_container)
			
			# Créer le label pour les points
			label_total_points = Label.new()
			label_total_points.name = "LabelTotalPoints"
			label_total_points.text = "Points disponibles: ..."
			label_total_points.add_theme_font_size_override("font_size", 24)
			label_total_points.add_theme_color_override("font_color", Color(1, 0.8, 0, 1))
			shop_container.add_child(label_total_points)
			
			# Label de message (succès/erreur)
			label_message = Label.new()
			label_message.name = "LabelMessage"
			label_message.visible = false
			label_message.add_theme_font_size_override("font_size", 18)
			shop_container.add_child(label_message)
			
			# Ajouter un espace
			var spacer = Control.new()
			spacer.custom_minimum_size = Vector2(0, 20)
			shop_container.add_child(spacer)
			
			# Créer le titre de la section skins
			var title = Label.new()
			title.text = "Skins disponibles"
			title.add_theme_font_size_override("font_size", 20)
			title.add_theme_color_override("font_color", Color(0.8, 0.8, 1, 1))
			shop_container.add_child(title)
			
			# Ajouter un espace
			var spacer2 = Control.new()
			spacer2.custom_minimum_size = Vector2(0, 10)
			shop_container.add_child(spacer2)
			
			# Créer le container pour les skins
			skins_container = VBoxContainer.new()
			skins_container.name = "SkinsContainer"
			skins_container.add_theme_constant_override("separation", 12)
			shop_container.add_child(skins_container)
			
			print("[Boutique] Composants créés dynamiquement")
	else:
		# Chercher les composants existants
		label_total_points = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel2/LabelTotalPoints")
		label_message = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel2/LabelMessage")
		skins_container = get_node_or_null("ScrollContainer/MarginContainer/VBoxContainer/Panel2/SkinsContainer")


# Fonction appelée quand on clique sur le bouton profil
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


# ==================== BOUTIQUE DE SKINS ====================

func _load_player_data():
	"""Charge les données du joueur (points et inventaire)"""
	if not Global.is_logged_in():
		# Mode démo
		push_warning("Joueur non connecté - affichage en mode démo")
		total_points = 1000
		player_inventory = []
		if label_total_points:
			label_total_points.text = "Points disponibles: " + str(total_points)
		_display_skins()
		return

	# Connecté: afficher un état de chargement puis charger depuis l'API
	if label_total_points:
		label_total_points.text = "Points disponibles: ..."
	player_inventory = []
	_display_skins()

	# S'assurer qu'on a un player_id (sinon, le récupérer depuis user_id)
	if Global.player_id.strip_edges().is_empty():
		ApiClient.recuperer_joueur_par_userid(Global.user_id, func(succes: bool, data: Variant):
			if succes and data is Dictionary:
				var d: Dictionary = data
				var player_data: Dictionary = d.get("data", d) as Dictionary
				Global.player_id = str(player_data.get("playerId", ""))
				if Global.player_id.strip_edges().is_empty():
					push_warning("[Boutique] player_id introuvable pour cet utilisateur")
					return
				ApiClient.recuperer_joueur(Global.player_id, _on_player_loaded)
				ApiClient.get_player_inventory(Global.player_id, _on_inventory_loaded)
			else:
				push_warning("[Boutique] Impossible de récupérer le player_id")
		)
		return

	ApiClient.recuperer_joueur(Global.player_id, _on_player_loaded)
	ApiClient.get_player_inventory(Global.player_id, _on_inventory_loaded)


func _get_inv_item_id(inv_item: Variant) -> int:
	if inv_item is int:
		return int(inv_item)
	if inv_item is String:
		return int(inv_item)
	if inv_item is Dictionary:
		var d := inv_item as Dictionary
		if d.has("itemId"):
			return int(d.get("itemId", 0))
		if d.has("item_id"):
			return int(d.get("item_id", 0))
		if d.has("id"):
			return int(d.get("id", 0))
	return 0


func _on_player_loaded(succes: bool, data: Variant):
	"""Callback après récupération des données joueur"""
	if succes and data is Dictionary:
		var d: Dictionary = data
		var player_data: Dictionary = d.get("data", d) as Dictionary
		var points_raw: Variant = 0
		if player_data.has("pTotalPoints"):
			var v = player_data.get("pTotalPoints")
			if v != null: points_raw = v
		elif player_data.has("totalPoints"):
			var v = player_data.get("totalPoints")
			if v != null: points_raw = v
		elif player_data.has("p_total_points"):
			var v = player_data.get("p_total_points")
			if v != null: points_raw = v
		elif player_data.has("pTotal_points"):
			var v = player_data.get("pTotal_points")
			if v != null: points_raw = v
		
		total_points = int(points_raw)
		
		# Fallback: total_score handling
		var score_raw: Variant = 0
		if player_data.has("totalScore"):
			var v = player_data.get("totalScore")
			if v != null: score_raw = v
		elif player_data.has("p_total_score"):
			var v = player_data.get("p_total_score")
			if v != null: score_raw = v
		# ... (logic for score if needed later)
		
		if label_total_points:
			label_total_points.text = "Points disponibles: " + str(total_points)
		
		# Rafraîchir l'affichage avec les vraies données
		_display_skins()
	else:
		push_warning("Impossible de charger les points - utilisation du mode démo")


func _on_inventory_loaded(succes: bool, data: Variant):
	"""Callback après récupération de l'inventaire"""
	if succes:
		if data is Dictionary:
			var d: Dictionary = data
			var inv_data: Variant = d.get("data", [])
			player_inventory = inv_data if inv_data is Array else []
		elif data is Array:
			player_inventory = data
		else:
			player_inventory = []
	else:
		player_inventory = []

	_sync_owned_skins_file()
	_display_skins()


func _display_skins():
	"""Affiche les skins disponibles à l'achat"""
	if not skins_container:
		print("[Boutique] SkinsContainer non disponible - ajoutez un VBoxContainer nommé 'SkinsContainer' dans Panel2")
		return
	
	# Nettoyer les items existants
	for child in skins_container.get_children():
		child.queue_free()
	
	# Créer une carte pour chaque skin
	for skin in available_skins:
		var skin_card = _create_skin_card(skin)
		skins_container.add_child(skin_card)


func _create_skin_card(skin: Dictionary) -> Panel:
	"""Crée une carte d'affichage pour un skin"""
	# Créer un panel pour le fond
	var card_panel = Panel.new()
	card_panel.custom_minimum_size = Vector2(0, 120)
	
	# Style du panel
	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.15, 0.15, 0.18, 1)
	panel_style.border_color = Color(0.3, 0.3, 0.35, 1)
	panel_style.set_border_width_all(2)
	panel_style.corner_radius_top_left = 10
	panel_style.corner_radius_top_right = 10
	panel_style.corner_radius_bottom_left = 10
	panel_style.corner_radius_bottom_right = 10
	card_panel.add_theme_stylebox_override("panel", panel_style)
	
	# Container horizontal à l'intérieur du panel
	var card = HBoxContainer.new()
	card.position = Vector2(10, 10)
	card.custom_minimum_size = Vector2(630, 100)
	card.add_theme_constant_override("separation", 20)
	card_panel.add_child(card)
	
	# Aperçu du skin (sprite)
	var sprite_preview = TextureRect.new()
	sprite_preview.custom_minimum_size = Vector2(96, 96)  # Taille augmentée pour meilleure visibilité
	sprite_preview.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
	sprite_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	sprite_preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	
	# Charger le sprite depuis le jeu platform (fichier externe)
	var sprite_file := _get_platform_sprite_file(str(skin.get("item_name", "")))
	if FileAccess.file_exists(sprite_file):
		var tex := _load_texture_from_file(sprite_file)
		if tex:
			var atlas := AtlasTexture.new()
			atlas.atlas = tex
			atlas.region = Rect2(0, 0, 32, 32)  # Première frame du knight
			sprite_preview.texture = atlas
	
	card.add_child(sprite_preview)
	
	# Container pour nom et prix (alignés verticalement)
	var info_container = VBoxContainer.new()
	info_container.custom_minimum_size = Vector2(260, 0)
	info_container.add_theme_constant_override("separation", 5)
	info_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	# Nom du skin
	var name_label = Label.new()
	name_label.text = skin["name"]
	name_label.add_theme_font_size_override("font_size", 20)
	name_label.add_theme_color_override("font_color", Color(0.9, 0.9, 1, 1))
	info_container.add_child(name_label)
	
	# Prix
	var price_label = Label.new()
	price_label.text = str(skin["price"]) + " points"
	price_label.add_theme_font_size_override("font_size", 16)
	price_label.add_theme_color_override("font_color", Color(1, 0.8, 0, 1))
	info_container.add_child(price_label)
	
	card.add_child(info_container)
	
	# Bouton d'achat/possédé
	var button = Button.new()
	button.custom_minimum_size = Vector2(140, 45)
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_horizontal = Control.SIZE_SHRINK_END
	
	# Style du bouton
	var btn_style = StyleBoxFlat.new()
	btn_style.corner_radius_top_left = 8
	btn_style.corner_radius_top_right = 8
	btn_style.corner_radius_bottom_left = 8
	btn_style.corner_radius_bottom_right = 8

	# Style de focus (contour blanc) avec même border-radius
	var btn_style_focus = btn_style.duplicate()
	btn_style_focus.draw_center = false
	btn_style_focus.anti_aliasing = true
	btn_style_focus.border_color = Color(1, 1, 1, 1)
	btn_style_focus.set_border_width_all(2)
	button.add_theme_stylebox_override("focus", btn_style_focus)
	
	# Vérifier si le joueur possède déjà cet item
	var owns_item = _player_owns_item(skin["item_id"])
	
	if owns_item:
		button.text = "Possédé ✓"
		button.disabled = true
		btn_style.bg_color = Color(0.3, 0.6, 0.3, 1)
		button.add_theme_stylebox_override("normal", btn_style)
		button.add_theme_stylebox_override("disabled", btn_style)
	else:
		button.text = "Acheter"
		btn_style.bg_color = Color(0.2, 0.6, 0.8, 1)
		button.add_theme_stylebox_override("normal", btn_style)
		
		var btn_style_hover = btn_style.duplicate()
		btn_style_hover.bg_color = Color(0.3, 0.7, 0.9, 1)
		button.add_theme_stylebox_override("hover", btn_style_hover)
		
		var btn_style_pressed = btn_style.duplicate()
		btn_style_pressed.bg_color = Color(0.15, 0.5, 0.7, 1)
		button.add_theme_stylebox_override("pressed", btn_style_pressed)
		
		button.pressed.connect(_on_buy_skin.bind(skin, button))
	
	button.add_theme_font_size_override("font_size", 16)
	card.add_child(button)
	
	return card_panel


func _player_owns_item(item_id: int) -> bool:
	"""Vérifie si le joueur possède un item dans son inventaire"""
	# Fallback local (même si l'API inventaire est KO)
	var local_map := {
		1: "rose",
		2: "bleu",
		3: "vert"
	}
	if local_map.has(item_id) and local_map[item_id] in _owned_skin_ids_cache:
		return true

	for inv_item in player_inventory:
		if _get_inv_item_id(inv_item) == item_id:
			return true
	return false


func _on_buy_skin(skin: Dictionary, button: Button):
	"""Achète un skin"""
	if total_points < skin["price"]:
		_show_message("Points insuffisants! Il vous manque " + str(skin["price"] - total_points) + " points.", true)
		return

	# UI: éviter double clic
	if is_instance_valid(button):
		button.disabled = true
		button.text = "Achat..."

	# Mode démo: achat local
	if not Global.is_logged_in():
		total_points -= int(skin["price"])
		if label_total_points:
			label_total_points.text = "Points disponibles: " + str(total_points)
		# Ajouter à l'inventaire local (minimal: itemId)
		var already := _player_owns_item(int(skin["item_id"]))
		if not already:
			player_inventory.append({"itemId": int(skin["item_id"])})
		_sync_owned_skins_file()
		_display_skins()
		_show_message(skin["name"] + " acheté (démo)!")
		return

	if Global.player_id.strip_edges().is_empty():
		_show_message("Impossible d'acheter: joueur non initialisé.", true)
		if is_instance_valid(button):
			button.disabled = false
			button.text = "Acheter"
		return

	# Backend: 1) ajouter à l'inventaire 2) déduire les points (avec rollback si besoin)
	ApiClient.add_item_to_inventory(Global.player_id, int(skin["item_id"]), func(succes_add: bool, rep_add: Variant):
		if not succes_add:
			var msg := "Erreur lors de l'achat"
			if rep_add is Dictionary:
				msg = (rep_add as Dictionary).get("message", msg)
			# BUG BACKEND connu: player_id UUID trop long pour varchar(25)
			if ("value too long for type character varying(25)" in str(msg)):
				_show_message("Serveur inventaire indisponible: achat enregistré localement.")
				ApiClient.deduct_points(Global.player_id, int(skin["price"]), func(succes_deduct2: bool, rep_deduct2: Variant):
					if not succes_deduct2:
						var msg_d := "Impossible de déduire les points"
						if rep_deduct2 is Dictionary:
							msg_d = (rep_deduct2 as Dictionary).get("message", msg_d)
						_show_message("Erreur: " + msg_d, true)
						if is_instance_valid(button):
							button.disabled = false
							button.text = "Acheter"
						return

					total_points -= int(skin["price"])
					if label_total_points:
						label_total_points.text = "Points disponibles: " + str(total_points)
					if not _player_owns_item(int(skin["item_id"])):
						player_inventory.append({"itemId": int(skin["item_id"])})
					_sync_owned_skins_file()
					_display_skins()
					_show_message(skin["name"] + " acheté avec succès!")
				, total_points)
				return

			_show_message("Erreur: " + msg, true)
			if is_instance_valid(button):
				button.disabled = false
				button.text = "Acheter"
			return

		ApiClient.deduct_points(Global.player_id, int(skin["price"]), func(succes_deduct: bool, rep_deduct: Variant):
			if not succes_deduct:
				# Rollback inventaire si possible
				ApiClient.remove_item_from_inventory(Global.player_id, int(skin["item_id"]), func(_ok: bool, _rep: Variant):
					pass
				)
				var msg2 := "Impossible de déduire les points"
				if rep_deduct is Dictionary:
					msg2 = (rep_deduct as Dictionary).get("message", msg2)
				_show_message("Erreur: " + msg2, true)
				if is_instance_valid(button):
					button.disabled = false
					button.text = "Acheter"
				# Rafraîchir depuis le serveur (état cohérent)
				_load_player_data()
				return

			# Succès: mise à jour locale + refresh serveur
			total_points -= int(skin["price"])
			if label_total_points:
				label_total_points.text = "Points disponibles: " + str(total_points)
			if not _player_owns_item(int(skin["item_id"])):
				player_inventory.append({"itemId": int(skin["item_id"])})
			_sync_owned_skins_file()
			_display_skins()
			_show_message(skin["name"] + " acheté avec succès!")

			# Recharger les valeurs réelles (points + inventaire)
			ApiClient.recuperer_joueur(Global.player_id, _on_player_loaded)
			ApiClient.get_player_inventory(Global.player_id, _on_inventory_loaded)
		, total_points)
	)


func _show_message(message: String, is_error: bool = false):
	"""Affiche un message à l'utilisateur"""
	print(message)
	if label_message:
		label_message.text = message
		label_message.add_theme_color_override(
			"font_color",
			Color(1, 0.4, 0.4) if is_error else Color(0.4, 1, 0.4)
		)
		label_message.visible = true
		# Auto-hide après 2s
		call_deferred("_hide_message_later")


func _hide_message_later():
	await get_tree().create_timer(2.0).timeout
	if label_message:
		label_message.visible = false


func _sync_owned_skins_file():
	"""Synchronise le fichier owned_skins.cfg pour le jeu platform"""
	# Mapper les item_id aux skin_id
	var skin_id_map = {
		1: "rose",    # knightrose
		2: "bleu",    # knightbleu
		3: "vert"     # knightvert
	}
	
	# Commencer par ce qu'on sait déjà localement (évite de perdre les achats si backend inventaire KO)
	var owned_set: Dictionary = {}
	for s in _owned_skin_ids_cache:
		owned_set[str(s)] = true
	owned_set["default"] = true
	
	# Convertir l'inventaire en liste de skin_id
	for inv_item in player_inventory:
		var item_id = _get_inv_item_id(inv_item)
		if skin_id_map.has(item_id):
			owned_set[str(skin_id_map[item_id])] = true

	var owned_skin_ids: Array = []
	for k in owned_set.keys():
		owned_skin_ids.append(k)
	
	# Écrire dans le fichier partagé
	var dir := _shared_dir_abs()
	DirAccess.make_dir_recursive_absolute(dir)
	var config = ConfigFile.new()
	config.set_value("skins", "owned", owned_skin_ids)
	var err = config.save(_shared_owned_skins_file_abs())
	
	if err == OK:
		print("[Boutique] Skins synchronisés: ", owned_skin_ids)
		_owned_skin_ids_cache = owned_skin_ids
	else:
		push_error("[Boutique] Erreur lors de la synchronisation des skins")
