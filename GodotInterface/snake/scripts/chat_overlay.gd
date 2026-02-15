extends CanvasLayer

# Chat overlay réutilisable (lobby + in-game)
# Appuyer sur T pour ouvrir, Entrée pour envoyer, Échap pour fermer

@onready var chat_panel: PanelContainer = $ChatPanel
@onready var chat_log: RichTextLabel = $ChatPanel/ChatVBox/ChatLog
@onready var chat_input: LineEdit = $ChatPanel/ChatVBox/ChatInputContainer/ChatInput

var chat_visible: bool = true
var is_lobby: bool = false

func _ready():
	# Déterminer si on est dans un lobby ou en jeu
	is_lobby = get_tree().current_scene.name in ["Lobby", "SalleAttente"]
	
	if Lobby.has_signal("chat_message_received"):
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
	# Dans le lobby, on ne met pas en pause
	if not is_lobby:
		get_tree().paused = false
	set_process_unhandled_input(true)

func _on_chat_focus_exited():
	pass

func _on_send_chat_pressed():
	_send_chat()

func _on_chat_input_submitted(_text: String):
	_send_chat()

func _send_chat():
	var message = chat_input.text.strip_edges()
	if message.is_empty():
		return
	print("[Chat] Envoi message: ", message)
	
	# Vérifier si on est connecté au serveur ENet
	var my_id = multiplayer.get_unique_id()
	if my_id == 0 or multiplayer.multiplayer_peer == null or multiplayer.multiplayer_peer is OfflineMultiplayerPeer:
		print("[Chat] ERREUR: Pas connecté au serveur ENet (ID=", my_id, ")")
		# Afficher le message localement seulement
		var player_name = Global.username if Global.username != "" else "Vous"
		_on_chat_message_received(player_name + " (local)", message)
		chat_input.text = ""
		chat_input.grab_focus()
		return
	
	print("[Chat] Lobby connecté: ", Lobby.has_method("send_chat_message"))
	Lobby.send_chat_message(message)
	chat_input.text = ""
	chat_input.grab_focus()

func _on_chat_message_received(sender_name: String, message: String):
	print("[Chat] Message reçu de ", sender_name, ": ", message)
	chat_log.append_text("[b]" + sender_name + ":[/b] " + message + "\n")
