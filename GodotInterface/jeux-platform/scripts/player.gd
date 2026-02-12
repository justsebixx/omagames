extends CharacterBody2D

var is_dead = false
var invincible = false
var is_hurt = false
var is_local_player: bool = true  # True si c'est le joueur local
var spawn_position: Vector2 = Vector2.ZERO
const SPEED = 100.0
const JUMP_VELOCITY = -300.0

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var game_manager = %GameManager
@onready var name_label: Label = $NameLabel


func _ready():
	$AnimatedSprite2D.play("idle")
	
	# Sauvegarder la position de spawn
	spawn_position = global_position
	
	# Afficher le pseudo du joueur
	if is_local_player and multiplayer.has_multiplayer_peer() and multiplayer.get_unique_id() != 1:
		var p_name = Lobby.player_info.get("name", "")
		if p_name != "":
			name_label.text = p_name
		MultiplayerManager.start_multiplayer(self)
	else:
		# Cacher le label si pas en multijoueur
		if name_label:
			name_label.visible = false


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
	
	# Notifier les autres joueurs de la mort
	if is_local_player and MultiplayerManager.is_multiplayer_active:
		MultiplayerManager.send_player_died()

	await get_tree().create_timer(1.0).timeout
	
	# Respawn au lieu de recharger la scène
	_respawn()

	

func take_damage(amount: int = 1):
	$HurtSound.play()
	if is_dead or invincible:
		return

	# Utiliser le GameManager pour gérer les vies
	game_manager.remove_life(amount)
	
	# Notifier les autres joueurs des dégâts
	if is_local_player and MultiplayerManager.is_multiplayer_active:
		MultiplayerManager.send_player_damaged(game_manager.get_life(), amount)

	if game_manager.is_dead():
		die()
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


func _respawn():
	"""Respawn le joueur à sa position initiale"""
	# Réinitialiser les vies
	game_manager.life = game_manager.max_life
	game_manager.remove_life(0)  # Met à jour l'UI
	
	# Téléporter au spawn
	global_position = spawn_position
	velocity = Vector2.ZERO
	
	# Réinitialiser l'état
	is_dead = false
	invincible = true
	
	# Animation
	animated_sprite.play("idle")
	
	# Resynchroniser les plateformes animées
	if is_local_player and MultiplayerManager.is_multiplayer_active:
		MultiplayerManager.sync_platforms()
	
	# Courte invincibilité après respawn
	await get_tree().create_timer(1.0).timeout
	invincible = false
