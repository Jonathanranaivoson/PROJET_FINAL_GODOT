extends Lieu
## Intro : le village de Heart et le bord du fleuve (vue de haut, exploration libre).
##
## Déroulement : parler au père (légende, escrime) -> aller voir la fée au fleuve ->
## annonce royale -> drapeau intro_faite + sauvegarde -> passage automatique à la Forêt.
## Les drapeaux internes pere_vu et fee_vue ne font pas partie des 9 drapeaux du contrat.

var _annonce_lancee := false


func _ready() -> void:
	super._ready()
	Sons.musique("musique_village")
	GameState.drapeau_pose.connect(_on_drapeau)
	# Obstacles : maison du boulanger et fleuve.
	ajouter_obstacle(Rect2(36, 36, 130, 70))
	ajouter_obstacle(Rect2(500, 0, 140, 360))


func _on_drapeau(nom: String) -> void:
	if nom == "fee_vue" and not _annonce_lancee:
		_annonce_lancee = true
		_enchainer_annonce()


func _enchainer_annonce() -> void:
	while Dialogue.actif:
		await get_tree().process_frame
	await get_tree().create_timer(0.6).timeout
	await Dialogue.jouer("annonce_royale")     # pose intro_faite et sauvegarde
	GameState.aller_etape_actuelle()           # -> MJ1 Forêt


func _draw() -> void:
	# Herbe, chemin, fleuve
	draw_rect(Rect2(0, 0, 640, 360), Color("4a8a38"))
	for i in 60:
		var x := fposmod(i * 97.0, 500.0)
		var y := fposmod(i * 53.0, 360.0)
		draw_rect(Rect2(x, y, 3, 2), Color("5aa045"))
	draw_rect(Rect2(150, 100, 28, 260), Color("c9a66b"))
	draw_rect(Rect2(150, 215, 350, 28), Color("c9a66b"))
	draw_rect(Rect2(500, 0, 140, 360), Color("2e6fb0"))
	draw_rect(Rect2(494, 0, 8, 360), Color("8a7a4a"))
	for i in 12:
		draw_rect(Rect2(520 + fposmod(i * 37.0, 100.0), fposmod(i * 71.0, 340.0), 18, 2), Color("6aa8e0"))
	# Boulangerie
	draw_rect(Rect2(36, 36, 130, 70), Color("e8d6a8"))
	draw_rect(Rect2(30, 28, 142, 22), Color("b8323f"))
	draw_rect(Rect2(88, 74, 22, 32), Color("5e3a20"))
	draw_string(ThemeDB.fallback_font, Vector2(36, 64), "Boulangerie", HORIZONTAL_ALIGNMENT_CENTER, 130, 10, Color("5e3a20"))
	# Buisson de la fée
	draw_circle(Vector2(478, 180), 16, Color("2a6a30"))
	draw_circle(Vector2(488, 188), 12, Color("215a28"))
	# Arbres
	for p in [Vector2(40, 300), Vector2(90, 330), Vector2(230, 320), Vector2(300, 60), Vector2(420, 90), Vector2(380, 320)]:
		draw_circle(p, 18, Color("1f4a26"))
		draw_circle(p + Vector2(4, -3), 12, Color("2a6a30"))
