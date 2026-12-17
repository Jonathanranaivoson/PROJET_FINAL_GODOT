class_name Interactif
extends Area2D
## Objet avec lequel le joueur interagit en appuyant sur E ou Entrée.
## Le signal « active » permet de brancher n'importe quelle action.

signal active

@export var libelle := "Objet"

## Vrai quand le joueur est à portée (mis à jour par le joueur).
var proche := false


func interagir() -> void:
	active.emit()


func set_proche(valeur: bool) -> void:
	proche = valeur
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(-9, -9, 18, 18), Color("c9a23c"))
	draw_rect(Rect2(-9, -9, 18, 18), Color("0d0b17"), false, 1.0)
	_dessiner_texte(libelle, Vector2(0, -16))
	_dessiner_invite()


func _dessiner_texte(texte: String, position_texte: Vector2) -> void:
	draw_string(ThemeDB.fallback_font, position_texte - Vector2(50, 0), texte,
			HORIZONTAL_ALIGNMENT_CENTER, 100, 9, Color("f0ead0"))


func _dessiner_invite() -> void:
	if proche:
		draw_circle(Vector2(0, -34), 7, Color("0d0b17"))
		draw_string(ThemeDB.fallback_font, Vector2(-7, -30), "E",
				HORIZONTAL_ALIGNMENT_CENTER, 14, 10, Color.WHITE)
