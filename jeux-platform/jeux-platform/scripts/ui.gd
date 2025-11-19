extends CanvasLayer


func _ready():
	add_to_group("ui")

func update_life(value):
	# cacher tous les coeurs
	print("coucou")
	for heart in $PointDeVie.get_children():
		heart.visible = false

	# afficher les coeurs nécessaires
	for i in range(value):
		$PointDeVie.get_child(i).visible = true
