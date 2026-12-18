class_name GalandSprite
extends RefCounted

const DOSSIERS := {
	"droite": "res://assets/run_droite/Unarmed_Run_side_right - Copie%d.png",
	"avant": "res://assets/Mini-jeu1/run_front/Unarmed_Run_front - Copie%d.png",
	"arriere": "res://assets/Mini-jeu1/run_back/Unarmed_Run_back - Copie%d.png",
}
const NB_IMAGES := 8
const IMAGES_PAR_SECONDE := 12.0
const IMAGE_REPOS := 5
const COIN := Vector2(-33, -38)

var direction := "droite"
var miroir := false              
var court := false
var _images := {}
var _temps := 0.0


func _init() -> void:
	for d in DOSSIERS:
		var liste: Array[Texture2D] = []
		for i in NB_IMAGES:
			liste.append(load(DOSSIERS[d] % (i + 1)))
		_images[d] = liste

func maj(delta: float, vitesse: Vector2, court_toujours := false) -> void:
	court = court_toujours or vitesse.length() > 8.0
	if vitesse.length() > 8.0:
		if absf(vitesse.x) >= absf(vitesse.y):
			direction = "droite"
			miroir = vitesse.x < 0.0
		else:
			direction = "avant" if vitesse.y > 0.0 else "arriere"
			miroir = false
	elif court_toujours:
		direction = "droite"
		miroir = false
	_temps = fmod(_temps + delta * IMAGES_PAR_SECONDE, float(NB_IMAGES)) if court else 0.0


func dessiner(ci: CanvasItem, transformation: Transform2D, couleur := Color.WHITE) -> void:
	var numero := int(_temps) if court else IMAGE_REPOS
	if miroir:
		transformation = transformation * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO)
	ci.draw_set_transform_matrix(transformation)
	ci.draw_texture(_images[direction][numero], COIN, couleur)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
