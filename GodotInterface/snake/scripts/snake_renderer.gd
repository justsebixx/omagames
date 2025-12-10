extends Node

const TAILLE_CELLULE = 40

var offset_x: float = 0.0
var offset_y: float = 0.0

var tex_head_up: Texture2D
var tex_head_down: Texture2D
var tex_head_left: Texture2D
var tex_head_right: Texture2D
var tex_tail_up: Texture2D
var tex_tail_down: Texture2D
var tex_tail_left: Texture2D
var tex_tail_right: Texture2D
var tex_body_horizontal: Texture2D
var tex_body_vertical: Texture2D
var tex_body_topleft: Texture2D
var tex_body_topright: Texture2D
var tex_body_bottomleft: Texture2D
var tex_body_bottomright: Texture2D

func _ready():
	charger_textures()

func set_offset(ox: float, oy: float):
	offset_x = ox
	offset_y = oy

func charger_textures():
	tex_head_up = load("res://assets/head_up.png")
	tex_head_down = load("res://assets/head_down.png")
	tex_head_left = load("res://assets/head_left.png")
	tex_head_right = load("res://assets/head_right.png")
	
	tex_tail_up = load("res://assets/tail_up.png")
	tex_tail_down = load("res://assets/tail_down.png")
	tex_tail_left = load("res://assets/tail_left.png")
	tex_tail_right = load("res://assets/tail_right.png")
	
	tex_body_horizontal = load("res://assets/body_horizontal.png")
	tex_body_vertical = load("res://assets/body_vertical.png")
	tex_body_topleft = load("res://assets/body_topleft.png")
	tex_body_topright = load("res://assets/body_topright.png")
	tex_body_bottomleft = load("res://assets/body_bottomleft.png")
	tex_body_bottomright = load("res://assets/body_bottomright.png")

func dessiner_serpent(canvas: CanvasItem, serpent: Array, direction: Vector2, ox: float = 0.0, oy: float = 0.0):
	for i in range(serpent.size()):
		var pos = serpent[i]
		var texture: Texture2D
		
		if i == 0:
			texture = obtenir_texture_tete(direction)
		elif i == serpent.size() - 1:
			texture = obtenir_texture_queue(serpent, i)
		else:
			texture = obtenir_texture_corps(serpent, i)
		
		if texture:
			var draw_pos = Vector2(ox + pos.x * TAILLE_CELLULE, oy + pos.y * TAILLE_CELLULE)
			canvas.draw_texture_rect(texture, Rect2(draw_pos, Vector2(TAILLE_CELLULE, TAILLE_CELLULE)), false)

func dessiner_autre_joueur(canvas: CanvasItem, joueur: Dictionary, ox: float = 0.0, oy: float = 0.0):
	if not joueur.has("snake") or joueur.snake.size() == 0:
		return
	
	var serpent = joueur.snake
	var direction = joueur.get("direction", Vector2.RIGHT)
	
	for i in range(serpent.size()):
		var pos = serpent[i]
		var texture: Texture2D
		
		if i == 0:
			texture = obtenir_texture_tete(direction)
		elif i == serpent.size() - 1:
			texture = obtenir_texture_queue(serpent, i)
		else:
			texture = obtenir_texture_corps(serpent, i)
		
		if texture:
			var draw_pos = Vector2(ox + pos.x * TAILLE_CELLULE, oy + pos.y * TAILLE_CELLULE)
			canvas.draw_texture_rect(texture, Rect2(draw_pos, Vector2(TAILLE_CELLULE, TAILLE_CELLULE)), false)

func dessiner_pseudo(canvas: CanvasItem, head_pos: Vector2, pseudo: String, couleur: Color, ox: float = 0.0, oy: float = 0.0):
	var font = ThemeDB.fallback_font
	var font_size = 14
	
	var text_size = font.get_string_size(pseudo, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var text_x = ox + head_pos.x * TAILLE_CELLULE + (TAILLE_CELLULE - text_size.x) / 2
	var text_y = oy + head_pos.y * TAILLE_CELLULE - 8
	var text_pos = Vector2(text_x, text_y)
	
	canvas.draw_string(font, text_pos + Vector2(1, 1), pseudo, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.BLACK)
	canvas.draw_string(font, text_pos, pseudo, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, couleur)

func obtenir_texture_tete(dir: Vector2) -> Texture2D:
	if dir == Vector2.UP:
		return tex_head_up
	elif dir == Vector2.DOWN:
		return tex_head_down
	elif dir == Vector2.LEFT:
		return tex_head_left
	elif dir == Vector2.RIGHT:
		return tex_head_right
	return null

func obtenir_texture_queue(snake: Array, index: int) -> Texture2D:
	if index == 0 or index >= snake.size():
		return null
	
	var pos_actuelle = snake[index]
	var pos_precedente = snake[index - 1]
	var dir_queue = pos_precedente - pos_actuelle
	
	if dir_queue == Vector2.UP:
		return tex_tail_down
	elif dir_queue == Vector2.DOWN:
		return tex_tail_up
	elif dir_queue == Vector2.LEFT:
		return tex_tail_right
	elif dir_queue == Vector2.RIGHT:
		return tex_tail_left
	return null

func obtenir_texture_corps(snake: Array, index: int) -> Texture2D:
	if index == 0 or index >= snake.size() - 1:
		return null
	
	var pos_avant = snake[index - 1]
	var pos_actuelle = snake[index]
	var pos_apres = snake[index + 1]
	
	var dir_avant = pos_avant - pos_actuelle
	var dir_apres = pos_apres - pos_actuelle
	
	if (dir_avant == Vector2.UP and dir_apres == Vector2.DOWN) or (dir_avant == Vector2.DOWN and dir_apres == Vector2.UP):
		return tex_body_vertical
	elif (dir_avant == Vector2.LEFT and dir_apres == Vector2.RIGHT) or (dir_avant == Vector2.RIGHT and dir_apres == Vector2.LEFT):
		return tex_body_horizontal
	elif (dir_avant == Vector2.UP and dir_apres == Vector2.LEFT) or (dir_avant == Vector2.LEFT and dir_apres == Vector2.UP):
		return tex_body_topleft
	elif (dir_avant == Vector2.UP and dir_apres == Vector2.RIGHT) or (dir_avant == Vector2.RIGHT and dir_apres == Vector2.UP):
		return tex_body_topright
	elif (dir_avant == Vector2.DOWN and dir_apres == Vector2.LEFT) or (dir_avant == Vector2.LEFT and dir_apres == Vector2.DOWN):
		return tex_body_bottomleft
	elif (dir_avant == Vector2.DOWN and dir_apres == Vector2.RIGHT) or (dir_avant == Vector2.RIGHT and dir_apres == Vector2.DOWN):
		return tex_body_bottomright
	
	return tex_body_horizontal
