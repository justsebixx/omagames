extends Node

# Gestionnaire de skins pour les joueurs
# Ce singleton stocke le skin sélectionné par le joueur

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


func _ready():
	# Charger les skins possédés depuis le fichier partagé
	_load_owned_skins()
	# Charger le skin sauvegardé si disponible
	_load_saved_skin()


func get_selected_skin() -> Dictionary:
	"""Retourne les infos du skin sélectionné"""
	for skin in available_skins:
		if skin["id"] == selected_skin_id:
			return skin
	# Par défaut, retourner le premier skin
	return available_skins[0]


func get_available_skins_for_player() -> Array:
	"""Retourne seulement les skin (seulement si possédé)"""
	# Vérifier que le joueur possède ce skin
	if not player_owns_skin(skin_id):
		print("[SkinManager] Le joueur ne possède pas ce skin: ", skin_id)
		return
	ue le joueur possède"""
	var accessible_skins = []
	for skin in available_skins:
		if skin["id"] in owned_skins:
			accessible_skins.append(skin)
	return accessible_skins


func player_owns_skin(skin_id: String) -> bool:
	"""Vérifie si le joueur possède un skin"""
	return skin_id in owned_skins


func set_selected_skin(skin_id: String) -> void:
	"""Définit le skin sélectionné"""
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
	config.save("user://skin_settings.cfg")


func _load_saved_skin() -> void:
	"var loaded_skin = config.get_value("player", "skin", "default")
		# Vérifier que le joueur possède toujours ce skin
		if player_owns_skin(loaded_skin):
			selected_skin_id = loaded_skin
		else:
			selected_skin_id = "default"
		print("[SkinManager] Skin chargé: ", selected_skin_id)
	else:
		selected_skin_id = "default"


func _load_owned_skins() -> void:
	"""Charge les skins possédés depuis le fichier partagé"""
	var config = ConfigFile.new()
	var err = config.load("user://owned_skins.cfg")
	
	if err == OK:
		owned_skins = config.get_value("skins", "owned", ["default"])
		print("[SkinManager] Skins possédés chargés: ", owned_skins)
	else:
		owned_skins = ["default"]
		print("[SkinManager] Aucun fichier de skins possédés, utilisation du défaut")


func sync_owned_skins(skins_list: Array) -> void:
	"""Synchronise les skins possédés (appelé après achat)"""
	owned_skins = skins_list
	if not "default" in owned_skins:
		owned_skins.append("default")
	
	# Sauvegarder
	var config = ConfigFile.new()
	config.set_value("skins", "owned", owned_skins)
	config.save("user://owned_skins.cfg")
	print("[SkinManager] Skins possédés synchronisés: ", owned_skins)
	if err == OK:
		selected_skin_id = config.get_value("player", "skin", "default")
		print("[SkinManager] Skin chargé: ", selected_skin_id)
	else:
		selected_skin_id = "default"
