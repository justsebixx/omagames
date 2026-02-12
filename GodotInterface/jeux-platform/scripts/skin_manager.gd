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

# Stockage des skins des autres joueurs (pour le multijoueur)
# Clé: player_id, Valeur: skin_id
var player_skins: Dictionary = {}


func _ready():
	# Charger le skin sauvegardé si disponible
	_load_saved_skin()


func get_selected_skin() -> Dictionary:
	"""Retourne les infos du skin sélectionné"""
	for skin in available_skins:
		if skin["id"] == selected_skin_id:
			return skin
	# Par défaut, retourner le premier skin
	return available_skins[0]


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
	"""Charge le skin sauvegardé"""
	var config = ConfigFile.new()
	var err = config.load("user://skin_settings.cfg")
	
	if err == OK:
		selected_skin_id = config.get_value("player", "skin", "default")
		print("[SkinManager] Skin chargé: ", selected_skin_id)
	else:
		selected_skin_id = "default"
