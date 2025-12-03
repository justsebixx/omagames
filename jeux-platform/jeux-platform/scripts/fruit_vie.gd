extends Area2D

@onready var animation_player = $AnimationPlayer
@onready var game_manager = %GameManager


func _ready():
	add_to_group("fruits")


func _on_body_entered(body: Node2D) -> void:
	print("pickup")
	game_manager.add_life()
	
	# Notifier le serveur de la collecte
	if WebSocketClientPlatform.is_ws_connected():
		var fruit_id = str(get_instance_id())
		WebSocketClientPlatform.send_fruit_collected(fruit_id, game_manager.get_life())
	
	animation_player.play("pickup")
	queue_free()


func _on_AnimationPlayer_animation_finished(anim_name: String) -> void:
	if anim_name == "pickup":
		queue_free()
