extends Node2D
## Écran titre (Main) : Nouvelle partie / Continuer / Quitter.
## « Continuer » reprend à l'étape déduite des drapeaux sauvegardés.

var _items: Array[String] = []
var _choix := 0
var _temps := 0.0
var _libre := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("0d0b17"))
	_items = ["Nouvelle partie"]
	if GameState.a_sauvegarde():
		_items.append("Continuer")
		_choix = 1
	_items.append("Quitter")
	Sons.musique("musique_titre")
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	_libre = true


func _process(delta: float) -> void:
	_temps += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not _libre or Transition.occupe:
		return
	if event.is_action_pressed("haut"):
		_choix = (_choix - 1 + _items.size()) % _items.size()
		Sons.jouer("menu")
	elif event.is_action_pressed("bas"):
		_choix = (_choix + 1) % _items.size()
		Sons.jouer("menu")
	elif event.is_action_pressed("interagir"):
		_valider()


func _valider() -> void:
	Sons.jouer("valide")
	match _items[_choix]:
		"Nouvelle partie":
			GameState.nouvelle_partie()
		"Continuer":
			if not GameState.continuer():
				_items.erase("Continuer")
				_choix = 0
		"Quitter":
			get_tree().quit()


func _draw() -> void:
	var bandes := [Color("0f0d1e"), Color("16142e"), Color("1d1a40"), Color("262256"), Color("302b6a")]
	for i in bandes.size():
		draw_rect(Rect2(0, i * 52, 640, 53), bandes[i])
	for i in 60:
		var x := fposmod(i * 83.0, 640.0)
		var y := fposmod(i * 47.0, 200.0)
		var s := 0.5 + 0.5 * sin(_temps * 2.0 + i)
		draw_rect(Rect2(x, y, 2 if i % 3 == 0 else 1, 2 if i % 3 == 0 else 1), Color(1, 1, 0.9, 0.3 + 0.7 * s))
	draw_rect(Rect2(0, 250, 640, 110), Color("0f0d1e"))
	# Silhouette de château
	draw_rect(Rect2(270, 190, 100, 70), Color("1a1830"))
	for x in [270.0, 340.0]:
		draw_rect(Rect2(x, 165, 30, 95), Color("1a1830"))
		draw_rect(Rect2(x - 2, 160, 34, 8), Color("1a1830"))
	draw_rect(Rect2(310, 225, 20, 35), Color("0d0b17"))
	var police := ThemeDB.fallback_font
	var dec := sin(_temps * 1.6) * 2.0
	draw_string(police, Vector2(2, 78 + dec + 2), "FOR KNIGHT", HORIZONTAL_ALIGNMENT_CENTER, 640, 44, Color("0d0b17"))
	draw_string(police, Vector2(0, 78 + dec), "FOR KNIGHT", HORIZONTAL_ALIGNMENT_CENTER, 640, 44, Color("e8c25a"))
	draw_string(police, Vector2(0, 104), "Le royaume de Spade a besoin d'un Élu", HORIZONTAL_ALIGNMENT_CENTER, 640, 12, Color("d8d4c0"))
	for i in _items.size():
		var y := 262 + i * 22
		var sel := i == _choix
		var c := Color("e8c25a") if sel else Color("d8d4c0")
		draw_string(police, Vector2(0, y), ("> " if sel else "") + _items[i], HORIZONTAL_ALIGNMENT_CENTER, 640, 16, c)
	draw_string(police, Vector2(0, 336), "Haut / Bas : choisir    E ou Entrée : valider", HORIZONTAL_ALIGNMENT_CENTER, 640, 10, Color("9a98b0"))
	draw_string(police, Vector2(0, 350), "Équipe Dev'devy - Godot 4", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color("6a688a"))
