class_name Pnj
extends Interactif
## Personnage non joueur. Une pression sur E ou Entrée lance son dialogue.
##
## dialogue_id    : dialogue joué par défaut (identifiant dans dialogues.json)
## dialogue_apres : dialogue joué quand le drapeau « drapeau_apres » est posé
## drapeau_requis : drapeau à posséder avant de pouvoir lui parler (facultatif)
## message_bloque : réplique affichée tant que le drapeau requis manque

@export var nom_affiche := "PNJ"
@export var dialogue_id := ""
@export var dialogue_apres := ""
@export var drapeau_apres := ""
@export var drapeau_requis := ""
@export var message_bloque := ""
@export var couleur := Color("e4572e")
@export var lumineux := false


func interagir() -> void:
	if drapeau_requis != "" and not GameState.a_drapeau(drapeau_requis):
		if message_bloque != "":
			await Dialogue.dire(nom_affiche, message_bloque)
		return
	var id := dialogue_id
	if dialogue_apres != "" and GameState.a_drapeau(drapeau_apres):
		id = dialogue_apres
	if id != "":
		await Dialogue.jouer(id)


func _draw() -> void:
	if has_node("Image"):
		_dessiner_texte(nom_affiche, Vector2(0, 19))
		_dessiner_invite()
		return
	if lumineux:
		draw_circle(Vector2.ZERO, 14, Color(1.0, 0.95, 0.5, 0.18))
		draw_circle(Vector2.ZERO, 8, Color(1.0, 0.95, 0.6, 0.35))
		draw_circle(Vector2.ZERO, 4, couleur)
	else:
		draw_rect(Rect2(-5, -4, 10, 12), couleur)
		draw_circle(Vector2(0, -8), 5, Color("e0b080"))
	_dessiner_texte(nom_affiche, Vector2(0, -16))
	_dessiner_invite()
