extends Node2D
var _items: Array[String] = []
var _choix := 0
var _temps := 0.0
var _libre := false

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("0d0b17"))
	$plan.show_behind_parent = true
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
	draw_rect(Rect2(0, 250, 640, 110), Color(0.05, 0.04, 0.1, 0.72))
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
