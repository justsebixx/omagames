extends Node2D

@onready var sprite = $AnimatedSprite2D
@onready var static_body = $StaticBody2D
@onready var trigger = $supressionbloc

var activated = false

func _ready():
	trigger.body_entered.connect(_on_trigger_body_entered)

func _on_trigger_body_entered(body):
	if activated:
		return
	
	if body.name == "Player":
		activated = true
		start_fall_sequence()

func start_fall_sequence():
	await get_tree().create_timer(0.2).timeout

	

	static_body.collision_layer = 0
	static_body.collision_mask = 0

	

	queue_free()
