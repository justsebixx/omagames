extends Area2D

@onready var animation_player = $AnimationPlayer
@onready var game_manager = %GameManager
@onready var collision_shape = $CollisionShape2D

var fruit_id: String = ""
var is_collected: bool = false

func _ready():
	add_to_group("fruits")
	# Générer un ID unique basé sur la position (stable entre clients)
	fruit_id = "fruit_" + str(int(global_position.x)) + "_" + str(int(global_position.y))
	# Connecter le signal animation_finished
	if animation_player:
		animation_player.animation_finished.connect(_on_animation_finished)


func _on_body_entered(body: Node2D) -> void:
	if is_collected:
		return
	
	is_collected = true
	
	# Désactiver la collision immédiatement
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	print("pickup fruit")
	game_manager.add_life()
	
	# Notifier le serveur de la collecte
	if WebSocketClientPlatform.is_ws_connected():
		MultiplayerManager.notify_fruit_collected(fruit_id)
	
	# Jouer l'animation et supprimer après
	if animation_player and animation_player.has_animation("pickup"):
		animation_player.play("pickup")
		await animation_player.animation_finished
	queue_free()


func collect_by_remote():
	"""Appelé quand un autre joueur a collecté ce fruit"""
	if is_collected:
		return
	is_collected = true
	
	# Désactiver la collision
	if collision_shape:
		collision_shape.set_deferred("disabled", true)
	
	# Jouer l'animation et supprimer
	if animation_player and animation_player.has_animation("pickup"):
		animation_player.play("pickup")
		await animation_player.animation_finished
	queue_free()


func _on_animation_finished(anim_name: String) -> void:
	pass  # Géré par await maintenant
