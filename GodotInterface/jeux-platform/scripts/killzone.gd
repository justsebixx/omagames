extends Area2D

@onready var timer = $Timer

func _on_body_entered(body: Node2D) -> void:
	print("you died")
	Engine.time_scale = 0.5

	# Si le body possède une méthode die()
	if body.has_method("die"):
		body.get_node("CollisionShape2D").queue_free()
		body.die()
		

	timer.start()


func _on_timer_timeout() -> void:
	Engine.time_scale = 1.0
	get_tree().reload_current_scene()
