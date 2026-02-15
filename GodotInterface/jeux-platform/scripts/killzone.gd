extends Area2D

@onready var timer = $Timer

func _on_body_entered(body: Node2D) -> void:
	print("you died")
	# Ne pas modifier Engine.time_scale ici : sinon il peut rester ralenti après un reload.
	# Le comportement (reload en solo/didacticiel, respawn en multi) est géré dans player.die().
	if body.has_method("die"):
		body.die()


func _on_timer_timeout() -> void:
	pass
