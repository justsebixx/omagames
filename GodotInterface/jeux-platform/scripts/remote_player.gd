extends CharacterBody2D

# Script pour afficher un joueur distant (contrôlé par le réseau)

var remote_player_id: String = ""
var remote_player_name: String = ""
var remote_player_skin: String = "default"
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
	
	# Charger le skin si déjà défini
	if remote_player_skin != "default":
		_load_skin(remote_player_skin)

func _physics_process(delta: float) -> void:
	if not is_ready:
		return
	
	# Ignorer les positions invalides (0, 0)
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

func setup(p_player_id: String, p_player_name: String, p_skin_id: String = "default"):
	remote_player_id = p_player_id
	remote_player_name = p_player_name
	remote_player_skin = p_skin_id
	# Initialiser la target_position à la position actuelle pour éviter les téléportations
	target_position = position
	if name_label and is_ready:
		name_label.text = p_player_name
	
	# Charger le skin du joueur distant
	if is_ready:
		_load_skin(p_skin_id)

func update_state(pos: Vector2, vel: Vector2, anim: String, flip_h: bool):
	# Ignorer les positions invalides
	if pos == Vector2.ZERO:
		return
	
	# Première mise à jour : téléporter directement
	if target_position == Vector2.ZERO:
		position = pos
	
	target_position = pos
	target_velocity = vel
	current_animation = anim
	current_flip_h = flip_h

func play_hurt():
	if animated_sprite:


func _load_skin(skin_id: String):
	"""Charge le sprite correspondant au skin du joueur distant"""
	if not animated_sprite:
		return
	
	# Récupérer le chemin du sprite du skin
	var sprite_path = SkinManager.get_skin_sprite_path(skin_id)
	var sprite_texture = load(sprite_path)
	
	if sprite_texture:
		# Mettre à jour toutes les frames de l'AnimatedSprite2D avec le nouveau sprite
		_update_animated_sprite_texture(sprite_texture)
		print("[RemotePlayer] Skin chargé pour ", remote_player_name, ": ", sprite_path)
	else:
		print("[RemotePlayer] Erreur de chargement du skin: ", sprite_path)


func _update_animated_sprite_texture(new_texture: Texture2D):
	"""Met à jour la texture de tous les frames de l'AnimatedSprite2D"""
	if not animated_sprite or not animated_sprite.sprite_frames:
		return
	
	var sprite_frames = animated_sprite.sprite_frames
	var animations = sprite_frames.get_animation_names()
	
	# Parcourir toutes les animations
	for anim_name in animations:
		var frame_count = sprite_frames.get_frame_count(anim_name)
		
		# Pour chaque frame de l'animation
		for i in range(frame_count):
			var old_texture = sprite_frames.get_frame_texture(anim_name, i)
			
			if old_texture and old_texture is AtlasTexture:
				# Créer une nouvelle AtlasTexture avec la même région mais la nouvelle texture
				var new_atlas = AtlasTexture.new()
				new_atlas.atlas = new_texture
				new_atlas.region = old_texture.region
				
				# Remplacer la frame
				sprite_frames.set_frame(anim_name, i, new_atlas)
		animated_sprite.play("hurt")

func play_died():
	if animated_sprite:
		animated_sprite.play("died")
