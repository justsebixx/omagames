extends Node

# Gestionnaire de skins pour les joueurs
# Ce singleton stocke le skin sélectionné par le joueur

# Signal émis quand les skins possédés sont chargés depuis la BD
signal skins_loaded

# Liste des skins disponibles
var available_skins: Array = [
	{
		"id": "default",
		"name": "Knight Original",
		"sprite_path": "res://assets/sprites/knight.png"
	},
	{
		"id": "vert",
		"name": "Knight Vert",
		"sprite_path": "res://assets/sprites/knightvert.png"
	},
	{
		"id": "bleu",
		"name": "Knight Bleu",
		"sprite_path": "res://assets/sprites/knightbleu.png"
	},
	{
		"id": "rose",
		"name": "Knight Rose",
		"sprite_path": "res://assets/sprites/knightrose.png"
	}
]

# Skin actuellement sélectionné par le joueur local
var selected_skin_id: String = "default"

# Skins possédés par le joueur (synchronisé avec l'inventaire du panneau)
var owned_skins: Array = ["default"]  # Le skin par défaut est toujours possédé

# Stockage des skins des autres joueurs (pour le multijoueur)
# Clé: player_id, Valeur: skin_id
var player_skins: Dictionary = {}

const SKIN_SETTINGS_FILE := "user://skin_settings.cfg"


func _ready():
	# Charger le skin sauvegardé si disponible
	_load_saved_skin()
	# Charger les skins possédés depuis la BD si connecté
	_load_owned_skins_from_db()


func get_selected_skin() -> Dictionary:
	"""Retourne les infos du skin sélectionné"""
	for skin in available_skins:
		if skin["id"] == selected_skin_id:
			return skin
	# Par défaut, retourner le premier skin
	return available_skins[0]


func get_available_skins_for_player() -> Array:
	"""Retourne la liste de skins accessibles (possédés)."""
	var accessible_skins: Array = []
	for skin in available_skins:
		if skin is Dictionary and (skin as Dictionary).get("id", "") in owned_skins:
			accessible_skins.append(skin)
	return accessible_skins


func player_owns_skin(skin_id: String) -> bool:
	"""Vérifie si le joueur possède un skin"""
	return skin_id in owned_skins


func set_selected_skin(skin_id: String) -> void:
	"""Définit le skin sélectionné"""
	if not player_owns_skin(skin_id):
		print("[SkinManager] Skin non possédé: ", skin_id)
		return

	# Vérifier que le skin existe
	for skin in available_skins:
		if skin["id"] == skin_id:
			selected_skin_id = skin_id
			_save_skin()
			print("[SkinManager] Skin sélectionné: ", skin_id)
			return
	
	print("[SkinManager] Skin non trouvé: ", skin_id)


func get_skin_sprite_path(skin_id: String = "") -> String:
	"""Retourne le chemin du sprite pour un skin donné"""
	if skin_id.is_empty():
		skin_id = selected_skin_id
	
	for skin in available_skins:
		if skin["id"] == skin_id:
			return skin["sprite_path"]
	
	# Par défaut
	return available_skins[0]["sprite_path"]


func set_player_skin(player_id: String, skin_id: String) -> void:
	"""Stocke le skin d'un autre joueur (pour le multijoueur)"""
	player_skins[player_id] = skin_id


func get_player_skin(player_id: String) -> String:
	"""Récupère le skin d'un joueur"""
	return player_skins.get(player_id, "default")


func _save_skin() -> void:
	"""Sauvegarde le skin sélectionné"""
	var config = ConfigFile.new()
	config.set_value("player", "skin", selected_skin_id)
	config.save(SKIN_SETTINGS_FILE)


func _load_saved_skin() -> void:
	"""Charge le skin sélectionné depuis le disque."""
	var config = ConfigFile.new()
	var err := config.load(SKIN_SETTINGS_FILE)
	if err == OK:
		var loaded_skin := str(config.get_value("player", "skin", "default"))
		if player_owns_skin(loaded_skin):
			selected_skin_id = loaded_skin
		else:
			selected_skin_id = "default"
	else:
		selected_skin_id = "default"

	print("[SkinManager] Skin chargé: ", selected_skin_id)


func _load_owned_skins_from_db() -> void:
	"""Charge les skins possédés depuis la BD"""
	if not Global.is_logged_in():
		print("[SkinManager] Non connecté, skins par défaut")
		skins_loaded.emit()
		return
	
	# Récupérer le player_id si nécessaire
	if Global.player_id == "":
		ApiClient.recuperer_joueur_par_userid(Global.user_id, func(succes: bool, data: Variant):
			if succes and data is Dictionary:
				var player_data: Dictionary = data
				Global.player_id = str(player_data.get("playerId", ""))
				if Global.player_id != "":
					_fetch_inventory()
				else:
					print("[SkinManager] player_id introuvable")
					skins_loaded.emit()
			else:
				print("[SkinManager] Impossible de récupérer le player_id")
				skins_loaded.emit()
		)
	else:
		_fetch_inventory()


func _fetch_inventory() -> void:
	"""Récupère l'inventaire et met à jour les skins possédés"""
	ApiClient.get_player_inventory(Global.player_id, func(succes: bool, data: Variant):
		if succes:
			var inventory: Array = []
			if data is Dictionary:
				var inv_data: Variant = data.get("data", [])
				inventory = inv_data if inv_data is Array else []
			elif data is Array:
				inventory = data
			
			# Mapper les item_id aux skin_id
			var skin_id_map = {
				1: "rose",    # knightrose
				2: "bleu",    # knightbleu
				3: "vert"     # knightvert
			}
			
			var skins_list: Array = ["default"]
			for inv_item in inventory:
				var item_id = _get_inv_item_id(inv_item)
				if skin_id_map.has(item_id):
					var skin_id = skin_id_map[item_id]
					if not skin_id in skins_list:
						skins_list.append(skin_id)
			
			sync_owned_skins(skins_list)
			skins_loaded.emit()
		else:
			print("[SkinManager] Erreur lors de la récupération de l'inventaire")
			skins_loaded.emit()
	)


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


func sync_owned_skins(skins_list: Array) -> void:
	"""Synchronise les skins possédés (appelé avec les données de la BD)"""
	owned_skins = skins_list
	if not "default" in owned_skins:
		owned_skins.append("default")
	
	print("[SkinManager] Skins possédés synchronisés: ", owned_skins)
	# Si le skin sélectionné n'est plus possédé, retour au défaut
	if not player_owns_skin(selected_skin_id):
		selected_skin_id = "default"
		_save_skin()

