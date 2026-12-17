extends Node2D
## Épilogue : le vrai roi est retrouvé, Galand est nommé chevalier, un fragment reste en lui.
## Pose chevalier_nomme (via le dialogue epilogue_roi) puis affiche la fin du jeu.
## Si le jeu est déjà terminé (Continuer après la fin), on revoit directement la fin.

var _temps := 0.0
var _fin_affichee := false
var _libre := false
var _fragment := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("0d0b17"))
	_sequence()


func _sequence() -> void:
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	if not GameState.a_drapeau("chevalier_nomme"):
		await Dialogue.jouer("epilogue_roi")   # pose chevalier_nomme + sauvegarde
		_fragment = true
		await get_tree().create_timer(1.8).timeout
	_fin_affichee = true
	await get_tree().create_timer(0.8).timeout
	_libre = true


func _process(delta: float) -> void:
	_temps += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _libre and not Transition.occupe and (event.is_action_pressed("interagir") or event.is_action_pressed("pause")):
		Transition.aller_vers(GameState.SCENE_TITRE)


func _draw() -> void:
	# Salle du trône
	draw_rect(Rect2(0, 0, 640, 360), Color("231f36"))
	draw_rect(Rect2(0, 0, 640, 70), Color("3b3956"))
	draw_rect(Rect2(280, 70, 80, 290), Color("5a1f2b"))
	draw_rect(Rect2(296, 20, 48, 52), Color("7a1f2b"))
	draw_rect(Rect2(292, 14, 56, 8), Color("c9a23c"))
	for cx in [90.0, 190.0, 450.0, 550.0]:
		draw_rect(Rect2(cx - 8, 110, 16, 150), Color("3b3956"))
	# Le vrai roi (ligoté tant que la cérémonie n'a pas eu lieu)
	draw_rect(Rect2(312, 100, 16, 26), Color("b8323f"))
	draw_circle(Vector2(320, 94), 7, Color("f1c27d"))
	draw_rect(Rect2(313, 84, 14, 4), Color("c9a23c"))
	if not _fin_affichee and not GameState.a_drapeau("chevalier_nomme"):
		draw_rect(Rect2(310, 106, 20, 3), Color("a08060"))
		draw_rect(Rect2(310, 114, 20, 3), Color("a08060"))
	# Galand à genoux
	draw_rect(Rect2(314, 200, 12, 12), Color("3a6ea5"))
	draw_circle(Vector2(320, 196), 5, Color("f1c27d"))
	if _fragment or _fin_affichee:
		var p := 0.5 + 0.5 * sin(_temps * 3.0)
		draw_circle(Vector2(320, 206), 14.0, Color(0.5, 0.8, 1.0, 0.12 + 0.12 * p))
		draw_circle(Vector2(320, 206), 3.0, Color(0.8, 0.95, 1.0, 0.9))
	if _fin_affichee:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.05, 0.04, 0.1, 0.78))
		draw_string(ThemeDB.fallback_font, Vector2(0, 90), "Galand, chevalier du royaume de Spade", HORIZONTAL_ALIGNMENT_CENTER, 640, 18, Color("e8c25a"))
		draw_string(ThemeDB.fallback_font, Vector2(0, 125), "Un fragment d'artefact est resté en lui…", HORIZONTAL_ALIGNMENT_CENTER, 640, 12, Color("c9d8ff"))
		draw_string(ThemeDB.fallback_font, Vector2(0, 175), "FOR KNIGHT", HORIZONTAL_ALIGNMENT_CENTER, 640, 36, Color("e8c25a"))
		draw_string(ThemeDB.fallback_font, Vector2(0, 200), "À suivre : For Knight 2", HORIZONTAL_ALIGNMENT_CENTER, 640, 12, Color("c080ff"))
		draw_string(ThemeDB.fallback_font, Vector2(0, 250), "Rajo - direction et narration   Jonathan - programmation", HORIZONTAL_ALIGNMENT_CENTER, 640, 10, Color("d8d4c0"))
		draw_string(ThemeDB.fallback_font, Vector2(0, 266), "Harena - mini-jeux et game feel   Youssi - graphisme, interface et son", HORIZONTAL_ALIGNMENT_CENTER, 640, 10, Color("d8d4c0"))
		if _libre and int(_temps * 2.0) % 2 == 0:
			draw_string(ThemeDB.fallback_font, Vector2(0, 330), "E ou Entrée : retour à l'écran titre", HORIZONTAL_ALIGNMENT_CENTER, 640, 10, Color("e8c25a"))
