extends Node

var score: int = 0
var life: int = 3
var max_life: int = 3


func _ready() -> void:
	# Initialiser l'UI avec les vies au démarrage
	get_tree().call_group("ui", "update_life", life)


func add_point() -> void:
	score += 1
	print("Score :", score)
	get_tree().call_group("ui", "update_score", score)


func add_life() -> void:
	if life < max_life:
		life += 1
		print("Vie :", life)
		get_tree().call_group("ui", "update_life", life)


func remove_life(value: int = 1) -> void:
	life -= value
	life = clamp(life, 0, max_life)
	print("Vie :", life)
	get_tree().call_group("ui", "update_life", life)


func get_life() -> int:
	return life


func is_dead() -> bool:
	return life <= 0
