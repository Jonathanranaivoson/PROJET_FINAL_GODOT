extends Lieu
## Intro : le village de Heart et le bord du fleuve (vue de haut, exploration libre).
##
## Déroulement : parler au père (légende, escrime) -> il envoie Galand puiser de l'eau
## à la rivière -> près du buisson, une petite lueur apparaît et le dialogue avec la fée
## démarre tout seul -> annonce royale -> drapeau intro_faite + sauvegarde -> Carte.
## Les drapeaux internes pere_vu et fee_vue ne font pas partie des 9 drapeaux du contrat.

const POSITION_BUISSON := Vector2(478, 180)
const DISTANCE_LUEUR := 60.0

var _annonce_lancee := false
var _fee_declenchee := false
var _label_objectif: Label


func _ready() -> void:
	super._ready()
	GameState.drapeau_pose.connect(_on_drapeau)
	# Obstacles : maison du boulanger et fleuve.
	ajouter_obstacle(Rect2(36, 36, 130, 70))
	ajouter_obstacle(Rect2(500, 0, 140, 360))
	# La fée reste cachée jusqu'à ce que Galand arrive près du buisson.
	var fee: Pnj = $Fee
	fee.visible = false
	fee.monitoring = false
	fee.monitorable = false
	_creer_objectif()
	GameState.drapeau_pose.connect(_maj_objectif)
	_maj_objectif("")


func _creer_objectif() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 10
	add_child(couche)
	var fond := ColorRect.new()
	fond.color = Color(0.05, 0.04, 0.1, 0.75)
	fond.position = Vector2(0, 340)
	fond.size = Vector2(640, 20)
	couche.add_child(fond)
	_label_objectif = Label.new()
	_label_objectif.position = Vector2(0, 342)
	_label_objectif.size = Vector2(640, 16)
	_label_objectif.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_objectif.add_theme_font_size_override("font_size", 10)
	_label_objectif.add_theme_color_override("font_color", Color("e8dcb0"))
	couche.add_child(_label_objectif)


func _maj_objectif(_nom: String) -> void:
	if GameState.a_drapeau("fee_vue"):
		_label_objectif.text = ""
	elif GameState.a_drapeau("pere_vu"):
		_label_objectif.text = "Objectif : puiser de l'eau à la rivière, près du buisson"
	else:
		_label_objectif.text = "Parle à ton père (E)"


func _process(_delta: float) -> void:
	if _fee_declenchee or not GameState.a_drapeau("pere_vu"):
		return
	if Dialogue.actif or Transition.occupe:
		return
	var joueur := get_node_or_null("Joueur")
	if joueur != null and joueur.position.distance_to(POSITION_BUISSON) < DISTANCE_LUEUR:
		_fee_declenchee = true
		_rencontre_fee(joueur)


## Galand arrive près du buisson : la lueur apparaît, puis le dialogue de la fée démarre.
func _rencontre_fee(joueur: Node) -> void:
	joueur.set_physics_process(false)
	joueur.velocity = Vector2.ZERO
	var fee: Pnj = $Fee
	fee.modulate.a = 0.0
	fee.visible = true
	Sons.jouer("lueur")
	var tween := create_tween()
	tween.tween_property(fee, "modulate:a", 1.0, 0.9)
	await tween.finished
	await get_tree().create_timer(0.5).timeout
	joueur.set_physics_process(true)
	await Dialogue.jouer("fee_buisson")       # pose fee_vue -> annonce royale
	fee.visible = false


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
