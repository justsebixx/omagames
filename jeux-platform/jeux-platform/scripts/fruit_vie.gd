extends Area2D

@onready var animation_player = $AnimationPlayer
@onready var game_manager = %GameManager



func _on_body_entered(body: Node2D) -> void:
	print("pickup")
	game_manager.add_life()
	animation_player.play("pickup")
	queue_free()


func _on_AnimationPlayer_animation_finished(anim_name: String) -> void:
	if anim_name == "pickup":
		queue_free()
