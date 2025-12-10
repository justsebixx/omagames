extends CharacterBody2D

# Script pour afficher un joueur distant (contrôlé par le réseau)

var remote_player_id: String = ""
var remote_player_name: String = ""
var target_position: Vector2 = Vector2.ZERO
var target_velocity: Vector2 = Vector2.ZERO
var current_animation: String = "idle"
var current_flip_h: bool = false
var interpolation_speed: float = 15.0
var is_ready: bool = false

@onready var animated_sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var name_label: Label = $NameLabel

func _ready():
	animated_sprite.play("idle")
	# Désactiver les collisions pour le joueur distant
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	is_ready = true
	
	# Appliquer le nom si déjà défini
	if name_label and remote_player_name != "":
		name_label.text = remote_player_name

func _physics_process(delta: float) -> void:
	if not is_ready:
		return
	
	# Ne pas bouger si on n'a pas encore reçu de position valide
	if target_position == Vector2.ZERO:
		return
	
	# Si la distance est trop grande (téléportation), aller directement à la cible
	var distance = position.distance_to(target_position)
	if distance > 500:  # Seuil de téléportation
		position = target_position
	else:
		# Interpoler vers la position cible pour un mouvement fluide
		position = position.lerp(target_position, interpolation_speed * delta)
	
	velocity = target_velocity
	
	# Appliquer le flip
	if animated_sprite:
		animated_sprite.flip_h = current_flip_h
		
		# Jouer l'animation reçue
		if animated_sprite.animation != current_animation:
			animated_sprite.play(current_animation)

func setup(p_player_id: String, p_player_name: String):
	remote_player_id = p_player_id
	remote_player_name = p_player_name
	# Initialiser la target_position à la position actuelle pour éviter les téléportations
	target_position = position
	if name_label and is_ready:
		name_label.text = p_player_name

func update_state(pos: Vector2, vel: Vector2, anim: String, flip_h: bool):
	# Première mise à jour : téléporter directement
	if target_position == Vector2.ZERO:
		position = pos
		print("[RemotePlayer] Première position reçue pour ", remote_player_name, ": ", pos)
	
	target_position = pos
	target_velocity = vel
	current_animation = anim
	current_flip_h = flip_h

func play_hurt():
	if animated_sprite:
		animated_sprite.play("hurt")

func play_died():
	if animated_sprite:
		animated_sprite.play("died")
