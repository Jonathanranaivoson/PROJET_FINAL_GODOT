extends Minijeu
## MJ1 — La Forêt (vue de haut, runner / esquive). Instructeur : Frère Aubin.
##
## Le décor défile ; Galand garde sa position et change de voie (haut / bas) pour éviter
## les ours, les racines et les arbres. Objectif : atteindre la Porte ancienne.
## Défaite : 3 vies perdues, ou chrono à 0 avant la porte.
## Victoire : drapeaux mj1_reussi + artefact_1 (posés par la base Minijeu).
##
## Équilibrage (Harena) : duree_mj1, la vitesse déduite de la durée, la densité des obstacles.

@export var duree_mj1 := 30.0
## Longueur du parcours (pixels). La vitesse de défilement en est déduite pour qu'il faille
## environ 82 % de la durée pour atteindre la porte : atteignable, mais tendu.
@export var longueur_parcours := 2800.0
@export_range(0.5, 1.0) var part_du_temps := 0.82
## Ralentissement (0..1) et durée (s) après avoir heurté un obstacle.
@export var ralentissement := 0.5
@export var duree_ralentissement := 0.6

const LIGNES_Y := [112.0, 180.0, 248.0]
const X_HEROS := 90.0
const CRIS := ["Argh !", "Ahhhhhh !", "Sauvez-moiiiiii !", "Je veux pas mourir !"]

var voie := 1
var _y := 180.0
var _d := 0.0                    # distance parcourue
var _vitesse := 100.0
var _ralenti := 0.0
var _obstacles: Array[Dictionary] = []
var _cris: Array[Dictionary] = []
var _prochain_cri := 3.0
var _t := 0.0
var _rng := RandomNumberGenerator.new()
var _arrive := false


func _construire() -> void:
	titre_epreuve = "Épreuve 1 : la forêt"
	if consigne == "":
		consigne = "Change de voie (haut / bas) pour éviter les ours,\nles racines et les arbres.\nAtteins la Porte ancienne avant la fin du temps !"
	temps_restant = duree_mj1
	_vitesse = longueur_parcours / (duree_mj1 * part_du_temps)
	_rng.seed = 11
	_generer_obstacles()


func _generer_obstacles() -> void:
	var types := ["ours", "racine", "arbre"]
	var x := 420.0
	var libres_avant: Array = [0, 1, 2]
	var i := 0
	while x < longueur_parcours - 260.0:
		var nb := 2 if (i >= 4 and _rng.randf() < 0.42) else 1
		var bloquees: Array = []
		var libres: Array = []
		for essai in 30:
			bloquees = []
			var lignes := [0, 1, 2]
			lignes.shuffle()
			for k in nb:
				bloquees.append(lignes[k])
			libres = [0, 1, 2].filter(func(l): return not (l in bloquees))
			if _voies_accessibles(libres_avant, libres):
				break
		for l in bloquees:
			_obstacles.append({"x": x, "voie": l, "type": types[_rng.randi() % 3], "touche": false})
		libres_avant = libres
		x += lerpf(175.0, 105.0, minf(1.0, float(i) / 18.0))
		i += 1


## Vrai si on peut passer d'une voie libre de la colonne précédente à une voie libre de la suivante.
func _voies_accessibles(avant: Array, apres: Array) -> bool:
	for a in avant:
		for b in apres:
			if absi(a - b) <= 1:
				return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	if not actif:
		return
	if event.is_action_pressed("haut"):
		_changer_voie(-1)
	elif event.is_action_pressed("bas"):
		_changer_voie(1)


func _changer_voie(delta_voie: int) -> void:
	var n := clampi(voie + delta_voie, 0, 2)
	if n != voie:
		voie = n
		Sons.jouer("esquive")


func _process(delta: float) -> void:
	super._process(delta)
	_t += delta
	_y = lerpf(_y, LIGNES_Y[voie], minf(1.0, delta * 16.0))
	_mettre_a_jour_cris(delta)
	if not actif:
		return
	if bot_test:
		_bot()
	_ralenti = maxf(0.0, _ralenti - delta)
	var v := _vitesse * (ralentissement if _ralenti > 0.0 else 1.0)
	_d += v * delta
	temps_restant -= delta
	_verifier_collisions()
	if not actif:
		return
	if _d >= longueur_parcours - 12.0 and not _arrive:
		_arrive = true
		Sons.jouer("porte")
		terminer(true, vies * 100 + int(temps_restant))
	elif temps_restant <= 0.0:
		temps_restant = 0.0
		terminer(false, 0)


func _rect_obstacle(o: Dictionary) -> Rect2:
	var ecran: float = X_HEROS + o["x"] - _d
	var y: float = LIGNES_Y[o["voie"]]
	match o["type"]:
		"ours":
			return Rect2(ecran - 14, y - 11, 28, 22)
		"racine":
			return Rect2(ecran - 20, y - 6, 40, 12)
	return Rect2(ecran - 11, y - 13, 22, 26)


func _verifier_collisions() -> void:
	var hero := Rect2(X_HEROS - 8, _y - 9, 16, 18)
	for o in _obstacles:
		if o["touche"]:
			continue
		var r := _rect_obstacle(o)
		if r.end.x < 0.0 or r.position.x > 640.0:
			continue
		if r.intersects(hero):
			o["touche"] = true
			_ralenti = duree_ralentissement
			if perdre_vie():
				terminer(false, 0)
				return


func _mettre_a_jour_cris(delta: float) -> void:
	_prochain_cri -= delta
	if _prochain_cri <= 0.0 and actif:
		_prochain_cri = _rng.randf_range(2.2, 4.0)
		var haut := _rng.randf() < 0.5
		_cris.append({"texte": CRIS[_rng.randi() % CRIS.size()],
				"pos": Vector2(_rng.randf_range(260.0, 540.0), 52.0 if haut else 318.0), "t": 0.0})
		Sons.jouer("cri")
	for c in _cris:
		c["t"] += delta
	_cris = _cris.filter(func(c): return c["t"] < 2.2)


func _bot() -> void:
	# Choisit la voie libre la plus proche dans les prochaines colonnes d'obstacles.
	var bloquees := {}
	var x_colonne := -1.0
	for o in _obstacles:
		var ecran: float = X_HEROS + o["x"] - _d
		if ecran < X_HEROS - 22.0:
			continue
		if x_colonne < 0.0:
			x_colonne = ecran
		if absf(ecran - x_colonne) < 4.0:
			bloquees[o["voie"]] = true
		else:
			break
	if bloquees.is_empty() or not bloquees.has(voie):
		return
	var meilleure := voie
	var meilleure_d := 9
	for l in 3:
		if not bloquees.has(l) and absi(l - voie) < meilleure_d:
			meilleure = l
			meilleure_d = absi(l - voie)
	if meilleure != voie:
		_changer_voie(signi(meilleure - voie))


# --- Dessin (visuels provisoires, à remplacer par les assets de Youssi) -------------

func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("1f3a24"))
	# Sol de forêt : bandes qui défilent
	var decal := fmod(_d, 64.0)
	for k in range(-1, 12):
		draw_rect(Rect2(k * 64 - decal, 30, 32, 330), Color(0.13, 0.25, 0.16))
	# Chemin des trois voies
	draw_rect(Rect2(0, 78, 640, 204), Color("3b4a2a"))
	for y in LIGNES_Y:
		for xx in range(-16, 656, 32):
			draw_rect(Rect2(xx - fmod(_d, 32.0), y + 18, 14, 2), Color(1, 1, 1, 0.07))
	# Arbres des bords
	for k in range(-1, 14):
		var tx := k * 56.0 - fmod(_d * 1.0, 56.0)
		draw_circle(Vector2(tx, 56), 24, Color("14301a"))
		draw_circle(Vector2(tx + 6, 54), 18, Color("1c4524"))
		draw_circle(Vector2(tx + 20, 316), 26, Color("14301a"))
		draw_circle(Vector2(tx + 26, 314), 19, Color("1c4524"))
	# Porte ancienne
	var porte := X_HEROS + longueur_parcours - _d
	if porte < 700.0:
		_dessiner_porte(porte)
	# Obstacles
	for o in _obstacles:
		if o["touche"]:
			continue
		var r := _rect_obstacle(o)
		if r.end.x < -10.0 or r.position.x > 650.0:
			continue
		match o["type"]:
			"ours":
				draw_rect(r, Color("5a3a22"))
				draw_circle(r.position + Vector2(5, 2), 5, Color("5a3a22"))
				draw_circle(r.position + Vector2(r.size.x - 5, 2), 5, Color("5a3a22"))
				draw_circle(r.position + Vector2(r.size.x - 6, r.size.y * 0.5), 2, Color("f2e3b5"))
			"racine":
				draw_rect(r, Color("6b4a2a"))
				draw_rect(Rect2(r.position + Vector2(4, -3), Vector2(8, 4)), Color("6b4a2a"))
				draw_rect(Rect2(r.position + Vector2(24, 10), Vector2(10, 4)), Color("6b4a2a"))
			_:
				draw_rect(r, Color("3a2614"))
				draw_circle(r.get_center() + Vector2(0, -4), 12, Color("2a6a30"))
	# Galand (provisoire)
	draw_rect(Rect2(X_HEROS - 6, _y - 4, 12, 13), Color("3a6ea5"))
	draw_circle(Vector2(X_HEROS, _y - 8), 5, Color("f1c27d"))
	draw_rect(Rect2(X_HEROS + 5, _y - 2, 9, 2), Color("c9c6d8"))
	# Cris de fond (candidats)
	for c in _cris:
		var a := clampf(1.0 - float(c["t"]) / 2.2, 0.0, 1.0) * 0.8
		var pos: Vector2 = c["pos"]
		draw_string(ThemeDB.fallback_font, pos - Vector2(70, float(c["t"]) * 6.0), c["texte"], HORIZONTAL_ALIGNMENT_CENTER, 140, 12, Color(1.0, 0.45, 0.45, a))


func _dessiner_porte(x: float) -> void:
	draw_rect(Rect2(x, 78, 56, 204), Color("2a2838"))
	draw_rect(Rect2(x, 78, 8, 204), Color("5a5870"))
	draw_rect(Rect2(x + 8, 96, 40, 168), Color("0d0b17"))
	draw_rect(Rect2(x + 8, 96, 40, 6), Color("c9a23c"))
	draw_string(ThemeDB.fallback_font, Vector2(x - 20, 70), "Porte ancienne", HORIZONTAL_ALIGNMENT_CENTER, 100, 10, Color("e8c25a"))


func _dessiner_hud(ci: CanvasItem) -> void:
	var ratio := clampf(_d / longueur_parcours, 0.0, 1.0)
	ci.draw_string(ThemeDB.fallback_font, Vector2(430, 12), "Porte ancienne", HORIZONTAL_ALIGNMENT_RIGHT, 200, 9, Color("d8d4c0"))
	ci.draw_rect(Rect2(470, 16, 150, 6), Color(0.2, 0.2, 0.25))
	ci.draw_rect(Rect2(470, 16, 150.0 * ratio, 6), Color("c9a23c"))
	ci.draw_string(ThemeDB.fallback_font, Vector2(0, 352), "Haut / Bas (ou Z / S) : changer de voie", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.5))
