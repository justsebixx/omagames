extends Node

# MultiplayerManager côté SERVEUR dédié
# Autoload nommé "MultiplayerManager" — même chemin que le client (/root/MultiplayerManager)
# Contient les MÊMES signatures RPC que multiplayer_manager_enet.gd (client).
# Godot relaye automatiquement les RPCs aux autres clients.

# Variables minimales pour éviter les erreurs
var is_multiplayer_active: bool = false
var remote_players: Dictionary = {}
var remote_players_data: Dictionary = {}
var player_scores: Dictionary = {}
var finished_players: Dictionary = {}

func _ready():
	print("[Server] MultiplayerManager serveur initialisé")

# ==================== RPCs — MÊMES SIGNATURES QUE LE CLIENT ====================
# Le serveur reçoit ces RPCs et les relaye aux autres clients.
# L'implémentation côté serveur fait juste du logging.

@rpc("any_peer", "unreliable")
func _sync_player_state(pos: Vector2, vel: Vector2, anim: String, flip_h: bool, is_on_floor: bool, coins: Array, fruits: Array, blocks: Array):
	"""Reçoit l'état d'un joueur — relayé automatiquement aux autres clients"""
	# Le serveur ne fait rien, Godot relaye tout seul
	pass

@rpc("any_peer", "reliable")
func _player_damaged(life: int, damage: int):
	"""Reçoit un événement de dégâts — relayé aux autres clients"""
	var sender_id = multiplayer.get_remote_sender_id()
	print("[Server] Joueur ", sender_id, " a pris ", damage, " dégâts (vie restante: ", life, ")")

@rpc("any_peer", "reliable")
func _player_died():
	"""Reçoit un événement de mort — relayé aux autres clients"""
	var sender_id = multiplayer.get_remote_sender_id()
	print("[Server] Joueur ", sender_id, " est mort")

@rpc("any_peer", "reliable")
func _player_finish(final_score: int, player_name: String):
	"""Reçoit un événement de fin de niveau — relayé aux autres clients"""
	var sender_id = multiplayer.get_remote_sender_id()
	finished_players[sender_id] = {"name": player_name, "score": final_score}
	player_scores[sender_id] = {"name": player_name, "score": final_score}
	print("[Server] Joueur ", player_name, " (", sender_id, ") a fini avec ", final_score, " points")
