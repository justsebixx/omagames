extends Node

signal round_started(round_num: int)
signal round_ended(winner: String)
signal match_ended(winner: String)

var round_actuel: int = 1
var victoires_joueur1: int = 0
var victoires_joueur2: int = 0
var max_rounds: int = 3

var label_round_info: Label
var label_victoires: Label

func creer_labels(parent: Node):
	label_round_info = Label.new()
	label_round_info.name = "LabelRoundInfo"
	label_round_info.position = Vector2(10, 10)
	label_round_info.text = "Round 1/3"
	label_round_info.add_theme_font_size_override("font_size", 24)
	label_round_info.add_theme_color_override("font_color", Color.WHITE)
	label_round_info.visible = false
	parent.add_child(label_round_info)
	
	label_victoires = Label.new()
	label_victoires.name = "LabelVictoires"
	label_victoires.position = Vector2(10, 40)
	label_victoires.text = "J1: 0 - J2: 0"
	label_victoires.add_theme_font_size_override("font_size", 20)
	label_victoires.add_theme_color_override("font_color", Color.WHITE)
	label_victoires.visible = false
	parent.add_child(label_victoires)

func initialiser():
	round_actuel = 1
	victoires_joueur1 = 0
	victoires_joueur2 = 0
	if label_round_info:
		label_round_info.visible = true
		label_victoires.visible = true
		mettre_a_jour_affichage()

func demarrer_round():
	round_started.emit(round_actuel)
	if label_round_info:
		mettre_a_jour_affichage()

func mettre_a_jour_affichage():
	if label_round_info:
		label_round_info.text = "Round " + str(round_actuel) + "/" + str(max_rounds)
	if label_victoires:
		label_victoires.text = "J1: " + str(victoires_joueur1) + " - J2: " + str(victoires_joueur2)

func enregistrer_victoire(joueur: int) -> bool:
	if joueur == 1:
		victoires_joueur1 += 1
	else:
		victoires_joueur2 += 1
	
	mettre_a_jour_affichage()
	
	if round_actuel < max_rounds:
		round_actuel += 1
		round_ended.emit("Joueur " + str(joueur))
		return false
	else:
		var vainqueur_final = "Joueur 1" if victoires_joueur1 > victoires_joueur2 else "Joueur 2"
		match_ended.emit(vainqueur_final)
		return true

func obtenir_vainqueur() -> String:
	if victoires_joueur1 > victoires_joueur2:
		return "Joueur 1"
	elif victoires_joueur2 > victoires_joueur1:
		return "Joueur 2"
	else:
		return "Égalité"

func est_match_termine() -> bool:
	return round_actuel > max_rounds or victoires_joueur1 > max_rounds / 2 or victoires_joueur2 > max_rounds / 2

func reinitialiser():
	round_actuel = 1
	victoires_joueur1 = 0
	victoires_joueur2 = 0
	mettre_a_jour_affichage()

func masquer_labels():
	if label_round_info:
		label_round_info.visible = false
	if label_victoires:
		label_victoires.visible = false
