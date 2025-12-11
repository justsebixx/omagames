extends Node2D

@onready var sprite = $AnimatedSprite2D
@onready var static_body = $StaticBody2D
@onready var trigger = $supressionbloc

var activated = false
var block_id: String = ""

func _ready():
	trigger.body_entered.connect(_on_trigger_body_entered)
	add_to_group("blocks")
	# Générer un ID unique basé sur la position (stable entre clients)
	block_id = "block_" + str(int(global_position.x)) + "_" + str(int(global_position.y))

func _on_trigger_body_entered(body):
	if activated:
		return
	
	if body.name == "Player" or body.is_in_group("players"):
		activated = true
		
		# Notifier le serveur
		if WebSocketClientPlatform.is_ws_connected():
			MultiplayerManager.notify_block_destroyed(block_id)
		
		start_fall_sequence()

func destroy_by_remote():
	"""Appelé quand un autre joueur a activé ce bloc"""
	if activated:
		return
	activated = true
	start_fall_sequence()

func start_fall_sequence():
	await get_tree().create_timer(0.2).timeout

	static_body.collision_layer = 0
	static_body.collision_mask = 0

	queue_free()
