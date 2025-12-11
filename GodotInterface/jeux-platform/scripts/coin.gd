extends Area2D
@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var game_manager: Node = %GameManager

var coin_id: String = ""
var is_collected: bool = false

func _ready():
	add_to_group("coins")
	# Générer un ID unique basé sur la position (stable entre clients)
	coin_id = "coin_" + str(int(global_position.x)) + "_" + str(int(global_position.y))


func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	
	is_collected = true
	game_manager.add_point()
	
	# Notifier le serveur de la collecte via le MultiplayerManager
	if WebSocketClientPlatform.is_ws_connected():
		MultiplayerManager.notify_coin_collected(coin_id)
	
	animation_player.play("pickup")


func collect_by_remote():
	"""Appelé quand un autre joueur a collecté cette pièce"""
	if is_collected:
		return
	
	is_collected = true
	# Pas de point pour nous, c'est l'autre joueur qui l'a prise
	animation_player.play("pickup")
