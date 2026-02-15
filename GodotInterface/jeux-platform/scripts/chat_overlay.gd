extends CanvasLayer

# Chat overlay réutilisable (lobby + in-game)
# Appuyer sur T pour ouvrir, Entrée pour envoyer, Échap pour fermer

@onready var chat_panel: PanelContainer = $ChatPanel
@onready var chat_log: RichTextLabel = $ChatPanel/ChatVBox/ChatLog
@onready var chat_input: LineEdit = $ChatPanel/ChatVBox/ChatInputContainer/ChatInput

var chat_visible: bool = true

func _ready():
	Lobby.chat_message_received.connect(_on_chat_message_received)
	chat_panel.visible = chat_visible
	# Connecter les signaux de focus pour bloquer/débloquer les inputs du jeu
	chat_input.focus_entered.connect(_on_chat_focus_entered)
	chat_input.focus_exited.connect(_on_chat_focus_exited)

func _unhandled_input(event: InputEvent):
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_T or event.physical_keycode == KEY_T:
			if not chat_input.has_focus():
				chat_input.grab_focus()
				get_viewport().set_input_as_handled()
		if event.keycode == KEY_ESCAPE:
			if chat_input.has_focus():
				chat_input.release_focus()
				get_viewport().set_input_as_handled()

func _on_chat_focus_entered():
	# Empêcher le joueur de bouger quand il tape dans le chat
	get_tree().paused = false # On ne met pas en pause, on absorbe les inputs
	set_process_unhandled_input(true)

func _on_chat_focus_exited():
	pass

func _input(event: InputEvent):
	# Quand le chat a le focus, consommer TOUS les inputs clavier pour empêcher le mouvement
	if chat_input and chat_input.has_focus():
		if event is InputEventKey:
			get_viewport().set_input_as_handled()

func _on_send_chat_pressed():
	_send_chat()

func _on_chat_input_submitted(_text: String):
	_send_chat()

func _send_chat():
	var message = chat_input.text.strip_edges()
	if message.is_empty():
		return
	Lobby.send_chat_message(message)
	chat_input.text = ""
	chat_input.grab_focus()

func _on_chat_message_received(sender_name: String, message: String):
	chat_log.append_text("[b]" + sender_name + ":[/b] " + message + "\n")
