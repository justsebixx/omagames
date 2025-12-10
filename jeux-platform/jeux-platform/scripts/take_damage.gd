extends Area2D

func _on_body_entered(body: Node2D) -> void:
	print("Slime touche :", body)
	if body.has_method("take_damage"):
		body.take_damage(1)
		
