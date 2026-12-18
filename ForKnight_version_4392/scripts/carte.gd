extends Lieu
## Carte du royaume de Spade : écran-pivot du jeu (exigence du brief : « 3 lieux reliés
## par une carte »).
##
## Galand marche sur la carte jusqu'à l'entrée d'un lieu et appuie sur E.
##   - Heart (village)        : point de départ, sans épreuve ;
##   - Forêt / Donjon / Trône : une épreuve chacune, ouvertes dans l'ordre.
## Seul le lieu de l'étape courante (GameState.etape_actuelle) est ouvert ; les lieux
## suivants sont verrouillés, les précédents sont marqués « réussi ».

const POSITIONS := {
	"heart": Vector2(90, 290),
	"foret": Vector2(190, 130),
	"donjon": Vector2(370, 230),
	"trone": Vector2(530, 90),
}
const ETAPE_DU_LIEU := {
	"foret": GameState.Etape.FORET,
	"donjon": GameState.Etape.DONJON,
	"trone": GameState.Etape.TRONE,
}
const NOMS := {
	"heart": "Heart", "foret": "Forêt", "donjon": "Donjon", "trone": "Salle du trône",
}

var _temps := 0.0
var _pastilles: Dictionary = {}


## Pastille cliquable d'un lieu de la carte (zone d'interaction + dessin).
class PastilleLieu extends Interactif:
	var cle := ""
	var etat := "ouvert"   # ouvert | verrouille | reussi | village

	func interagir() -> void:
		active.emit()

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		var base := Color("c9a23c")
		match etat:
			"verrouille": base = Color("5a5870")
			"reussi": base = Color("4ea35a")
			"village": base = Color("b8323f")
		if etat == "ouvert":
			draw_circle(Vector2.ZERO, 17.0 + sin(t * 4.0) * 2.5, Color(1.0, 0.9, 0.4, 0.28))
		draw_circle(Vector2.ZERO, 11, Color("0d0b17"))
		draw_circle(Vector2.ZERO, 9, base)
		var police := ThemeDB.fallback_font
		match etat:
			"verrouille":
				draw_rect(Rect2(-4, -2, 8, 6), Color("d8d4c0"))
				draw_arc(Vector2(0, -2), 3.0, PI, TAU, 8, Color("d8d4c0"), 1.5)
			"reussi":
				draw_polyline(PackedVector2Array([Vector2(-4, 0), Vector2(-1, 3), Vector2(4, -3)]), Color.WHITE, 2.0)
			"village":
				draw_rect(Rect2(-4, -1, 8, 5), Color("e8d6a8"))
				draw_colored_polygon(PackedVector2Array([Vector2(-6, -1), Vector2(0, -6), Vector2(6, -1)]), Color("f0ead0"))
			_:
				draw_string(police, Vector2(-5, 4), "!", HORIZONTAL_ALIGNMENT_CENTER, 10, 12, Color("0d0b17"))
		_dessiner_texte(libelle, Vector2(0, 26))
		_dessiner_invite()


func _ready() -> void:
	couleur_fond = Color("2c4a2a")
	# Galand apparaît sur le lieu qu'il vient de quitter.
	var depart := POSITIONS["heart"]
	match GameState.etape_actuelle():
		GameState.Etape.DONJON: depart = POSITIONS["foret"]
		GameState.Etape.TRONE: depart = POSITIONS["donjon"]
	$Depart.position = depart + Vector2(0, 34)
	super._ready()
	# Obstacles : lac et montagnes décoratives.
	ajouter_obstacle(Rect2(250, 40, 90, 60))
	ajouter_obstacle(Rect2(20, 150, 70, 60))
	for cle in POSITIONS:
		_creer_pastille(cle)


func _creer_pastille(cle: String) -> void:
	var p := PastilleLieu.new()
	p.cle = cle
	p.libelle = NOMS[cle]
	p.position = POSITIONS[cle]
	var forme := CollisionShape2D.new()
	var cercle := CircleShape2D.new()
	cercle.radius = 12.0
	forme.shape = cercle
	p.add_child(forme)
	add_child(p)
	_pastilles[cle] = p
	p.active.connect(_on_lieu.bind(cle))
	_rafraichir(cle)


func _rafraichir(cle: String) -> void:
	var p: PastilleLieu = _pastilles[cle]
	if cle == "heart":
		p.etat = "village"
		return
	var etape: int = ETAPE_DU_LIEU[cle]
	var courante: int = GameState.etape_actuelle()
	if courante == etape:
		p.etat = "ouvert"
	elif courante > etape:
		p.etat = "reussi"
	else:
		p.etat = "verrouille"


func _on_lieu(cle: String) -> void:
	if Transition.occupe or Dialogue.actif:
		return
	var p: PastilleLieu = _pastilles[cle]
	match p.etat:
		"village":
			await Dialogue.dire("Galand", "Heart, mon village. Je n'y reviendrai qu'en chevalier.")
		"verrouille":
			await Dialogue.dire("Galand", "Ce lieu est trop dangereux pour l'instant. Finissons d'abord l'épreuve précédente.")
		"reussi":
			await Dialogue.dire("Galand", "Cette épreuve est derrière moi. Direction la suivante !")
		_:
			Sons.jouer("valide")
			GameState.aller_epreuve()


func _process(delta: float) -> void:
	_temps += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("4a7a3a"))
	for i in 70:
		draw_rect(Rect2(fposmod(i * 89.0, 640.0), fposmod(i * 61.0, 360.0), 3, 2), Color("5a9048"))
	# Chemin Heart -> Forêt -> Donjon -> Trône
	var chemin := PackedVector2Array([POSITIONS["heart"], Vector2(120, 200), POSITIONS["foret"],
			Vector2(270, 190), POSITIONS["donjon"], Vector2(470, 170), POSITIONS["trone"]])
	draw_polyline(chemin, Color("c9a66b"), 10.0)
	# Lac
	draw_rect(Rect2(250, 40, 90, 60), Color("2e6fb0"))
	draw_rect(Rect2(246, 44, 98, 52), Color("2e6fb0"))
	# Montagnes
	for k in 3:
		var x := 22.0 + k * 22.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 210), Vector2(x + 16, 160), Vector2(x + 32, 210)]), Color("7a7488"))
	# Forêt (arbres autour du lieu)
	for d in [Vector2(-34, -18), Vector2(30, -22), Vector2(-26, 24), Vector2(36, 18)]:
		var c: Vector2 = POSITIONS["foret"] + d
		draw_circle(c, 13, Color("1f4a26"))
		draw_circle(c + Vector2(3, -2), 8, Color("2a6a30"))
	# Donjon (tour sombre)
	var dj: Vector2 = POSITIONS["donjon"]
	draw_rect(Rect2(dj.x - 30, dj.y - 22, 14, 26), Color("3a3848"))
	draw_rect(Rect2(dj.x + 16, dj.y - 22, 14, 26), Color("3a3848"))
	# Château
	var ch: Vector2 = POSITIONS["trone"]
	draw_rect(Rect2(ch.x - 34, ch.y - 30, 68, 20), Color("8a8aa0"))
	draw_rect(Rect2(ch.x - 40, ch.y - 44, 14, 34), Color("9a9ab0"))
	draw_rect(Rect2(ch.x + 26, ch.y - 44, 14, 34), Color("9a9ab0"))
	# Village
	var h: Vector2 = POSITIONS["heart"]
	draw_rect(Rect2(h.x - 40, h.y - 24, 24, 16), Color("e8d6a8"))
	draw_rect(Rect2(h.x - 42, h.y - 30, 28, 8), Color("b8323f"))
	draw_rect(Rect2(h.x + 20, h.y - 20, 22, 14), Color("e8d6a8"))
	draw_rect(Rect2(h.x + 18, h.y - 26, 26, 8), Color("b8323f"))
	# Bandeau : prochaine épreuve
	var police := ThemeDB.fallback_font
	var etape := GameState.etape_actuelle()
	var texte := "Rends-toi au lieu qui brille, puis appuie sur E"
	if etape in [GameState.Etape.FORET, GameState.Etape.DONJON, GameState.Etape.TRONE]:
		texte = "Prochaine épreuve : %s   (marche jusqu'au lieu, puis E)" % GameState.nom_etape(etape)
	draw_rect(Rect2(0, 336, 640, 24), Color(0.05, 0.04, 0.1, 0.8))
	draw_string(police, Vector2(0, 352), texte, HORIZONTAL_ALIGNMENT_CENTER, 640, 11, Color("e8dcb0"))
