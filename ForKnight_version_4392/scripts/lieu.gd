class_name Lieu
extends Node2D
## Scène de base d'un lieu explorable : un écran fixe de 640 x 360.
##
## Le script gère :
##   - les murs autour de l'écran ;
##   - le placement du joueur (repère « Depart » ou celui demandé par la scène précédente) ;
##   - un dialogue d'arrivée joué une seule fois ;
##   - une petite barre d'information (titre du lieu).
##
## Repères attendus dans la scène (noeuds nommés) :
##   Joueur  : instance de joueur.tscn
##   Depart  : Marker2D, position par défaut du joueur

@export var nom_lieu := "lieu"
@export var titre := "Lieu"
@export var couleur_fond := Color("1f3a24")
@export var dialogue_arrivee := ""
@export var taille_ecran := Vector2(640, 360)

var _label_hud: Label


func _ready() -> void:
	RenderingServer.set_default_clear_color(couleur_fond)
	_creer_murs()
	_creer_hud()
	_placer_joueur()
	_sequence_arrivee()


## À redéfinir : suite de la séquence d'arrivée.
func _apres_arrivee() -> void:
	pass


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not Transition.occupe and not Dialogue.actif:
		Transition.aller_vers(GameState.SCENE_TITRE)


func _sequence_arrivee() -> void:
	# Attend la fin du fondu d'ouverture avant de commencer.
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	if dialogue_arrivee != "" and not GameState.a_drapeau("vu_" + nom_lieu):
		GameState.poser_drapeau("vu_" + nom_lieu)
		await Dialogue.jouer(dialogue_arrivee)
	_apres_arrivee()


func _placer_joueur() -> void:
	var joueur := get_node_or_null("Joueur")
	if joueur == null:
		push_warning("Aucun noeud « Joueur » dans ce lieu.")
		return
	var repere := GameState.point_arrivee
	if repere != "" and has_node(repere):
		joueur.position = get_node(repere).position
	elif has_node("Depart"):
		joueur.position = get_node("Depart").position
	GameState.point_arrivee = ""


func _creer_murs() -> void:
	var murs := StaticBody2D.new()
	murs.name = "Murs"
	add_child(murs)
	var e := 30.0
	var l := taille_ecran.x
	var h := taille_ecran.y
	var definitions := [
		[Vector2(l / 2.0, -e / 2.0), Vector2(l + 2 * e, e)],
		[Vector2(l / 2.0, h + e / 2.0), Vector2(l + 2 * e, e)],
		[Vector2(-e / 2.0, h / 2.0), Vector2(e, h)],
		[Vector2(l + e / 2.0, h / 2.0), Vector2(e, h)],
	]
	for d in definitions:
		var forme := CollisionShape2D.new()
		var rectangle := RectangleShape2D.new()
		rectangle.size = d[1]
		forme.shape = rectangle
		forme.position = d[0]
		murs.add_child(forme)


## Rectangle invisible qui bloque le joueur (eau, mur de bâtiment...).
func ajouter_obstacle(zone: Rect2) -> void:
	var corps := StaticBody2D.new()
	var forme := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = zone.size
	forme.shape = r
	forme.position = zone.position + zone.size / 2.0
	corps.add_child(forme)
	add_child(corps)


func _creer_hud() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 10
	add_child(couche)
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.04, 0.1, 0.75)
	fond.position = Vector2(4, 4)
	fond.size = Vector2(maxf(60.0, titre.length() * 6.0 + 14.0), 16)
	couche.add_child(fond)
	_label_hud = Label.new()
	_label_hud.position = Vector2(9, 4)
	_label_hud.add_theme_font_size_override("font_size", 10)
	_label_hud.add_theme_color_override("font_color", Color("e8dcb0"))
	_label_hud.text = titre
	couche.add_child(_label_hud)
