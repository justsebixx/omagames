extends CharacterBody2D

var is_dead = false
var invincible = false
var max_life = 3
var life = max_life
var is_hurt=false
const SPEED = 100.0
const JUMP_VELOCITY = -300.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D


func _ready():
	$AnimatedSprite2D.play("idle")


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	if is_hurt:
		return
	
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle jump.
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Get input direction 0 1
	var direction := Input.get_axis("move_left", "move_right")
	#flip the sprite
	if direction > 0 :
		animated_sprite.flip_h = false
	elif direction < 0 :
		animated_sprite.flip_h = true
		
	if is_on_floor():
		if direction == 0 :
			animated_sprite.play("idle")
		else :
			animated_sprite.play("run")
	else :
		animated_sprite.play("jump")
	
	
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
	
func die():
	if is_dead:
		return
	is_dead = true

	animated_sprite.play("died")
	velocity = Vector2.ZERO

	await get_tree().create_timer(1.0).timeout
	get_tree().change_scene_to_file("res://scenes/game.tscn")

	

func take_damage(amount: int = 1):
	$HurtSound.play()
	if is_dead or invincible:
		return

	life -= amount

	if life <= 0:
		die()
		get_tree().call_group("ui", "update_life", life+1)
		return
	
	# On devient invincible un court moment
	invincible = true
	is_hurt = true

	animated_sprite.play("hurt")
	velocity = Vector2.ZERO

	# Temps pour voir l'animation + empêcher les dégâts multiples
	await get_tree().create_timer(0.3).timeout

	is_hurt = false

	# Fin des invincibilités
	invincible = false

	get_tree().call_group("ui", "update_life", life+1)
