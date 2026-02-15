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
	# Appliquer le skin sélectionné
	_apply_selected_skin()
	
	$AnimatedSprite2D.play("idle")
	
	# Sauvegarder la position de spawn
	spawn_position = global_position
	
	# Afficher le pseudo du joueur uniquement en partie multijoueur (room join)
	var should_start_multiplayer := is_local_player and Lobby.is_ws_connected() and Lobby.current_room != ""
	if should_start_multiplayer:
		var player_name = Lobby.player_info.get("name", "")
		if player_name != "":
			name_label.text = player_name
		name_label.visible = true
		MultiplayerManager.start_multiplayer(self)
	else:
		# Solo / didacticiel : ne pas activer le multijoueur, éviter RPC + états persistants
		if name_label:
			name_label.visible = false


func _apply_selected_skin():
	"""Applique le skin sélectionné au joueur"""
	var skin_path = SkinManager.get_skin_sprite_path()
	print("[Player] Application du skin: ", skin_path)
	
	# Charger la texture du skin
	var skin_texture = load(skin_path)
	if not skin_texture:
		push_error("[Player] Impossible de charger le skin: " + skin_path)
		return
	
	# Mettre à jour toutes les frames avec la nouvelle texture
	_update_animated_sprite_texture(skin_texture)


func _update_animated_sprite_texture(new_texture: Texture2D):
	"""Met à jour la texture de tous les frames de l'AnimatedSprite2D"""
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	
	var sprite_frames = animated_sprite.sprite_frames
	
	for anim_name in sprite_frames.get_animation_names():
		var frame_count = sprite_frames.get_frame_count(anim_name)
		for i in range(frame_count):
			var frame_texture = sprite_frames.get_frame_texture(anim_name, i)
			if frame_texture is AtlasTexture:
				# Créer un nouveau AtlasTexture avec la même région mais la nouvelle texture
				var new_atlas = AtlasTexture.new()
				new_atlas.atlas = new_texture
				new_atlas.region = frame_texture.region
				sprite_frames.set_frame(anim_name, i, new_atlas)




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
	
	# En mode solo/didacticiel, recharger très vite la scène (comme relancer la partie)
	if not MultiplayerManager.is_multiplayer_active:
		# Sécurité : si une fin de niveau a mis en pause / ralenti le temps, on reset avant reload
		get_tree().paused = false
		Engine.time_scale = 1.0
		# Nettoyer d'éventuels états multi (pièces déjà collectées, etc.)
		MultiplayerManager.stop_multiplayer()
		# Petit délai non affecté par time_scale pour laisser voir l'anim
		await get_tree().create_timer(0.15, false, false, true).timeout
		get_tree().reload_current_scene()
		return
	
	# En multijoueur, gérer différemment
	set_physics_process(false)
	
	# Notifier le serveur de la mort
	if is_local_player and Lobby.is_ws_connected():
		MultiplayerManager.notify_player_died()

	await get_tree().create_timer(1.0).timeout
	_respawn()

	

func take_damage(amount: int = 1):
	$HurtSound.play()
	if is_dead or invincible:
		return

	# Utiliser le GameManager pour gérer les vies
	game_manager.remove_life(amount)
	
	# Notifier le serveur des dégâts
	if is_local_player and Lobby.is_ws_connected():
		MultiplayerManager.notify_player_damaged()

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
	set_physics_process(true)  # Réactiver la physique
	
	# Animation
	animated_sprite.play("idle")
	
	# Resynchroniser les plateformes animées
	if is_local_player and Lobby.is_ws_connected():
		pass  # Les plateformes sont gérées localement en ENet
	
	# Courte invincibilité après respawn
	await get_tree().create_timer(1.0).timeout
	invincible = false
