extends Node

# Scène principale du serveur dédié
# La logique réseau est gérée par l'autoload Lobby

func _ready():
	print("[ServerMain] Scène principale chargée")
	print("[ServerMain] Le serveur ENet est géré par l'autoload Lobby")

func _process(_delta):
	pass
