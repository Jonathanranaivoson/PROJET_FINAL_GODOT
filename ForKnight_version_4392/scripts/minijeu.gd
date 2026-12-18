class_name Minijeu
extends Node2D
## Classe de base des trois mini-jeux (MJ1 Forêt, MJ2 Donjon, MJ3 Trône).
##
## Ce que la base gère (règles communes du contrat) :
##   - 3 vies (vies_max) et chronomètre (chaque mini-jeu fixe sa durée en @export) ;
##   - dialogue de l'instructeur avant l'épreuve (une fois par session) ;
##   - décompte « Prêt ? », interface (cœurs, chrono) ;
##   - fin : réussite -> dialogue de récompense, drapeaux du contrat + sauvegarde
##     automatique, puis étape suivante ; échec -> relance immédiate de l'épreuve.
##
## Un mini-jeu redéfinit : _construire(), _demarrer(), _dessiner_hud(ci), et appelle
## terminer(reussi, score). Pour le tester seul : ouvrir sa scène et F6.

signal fini(reussi: bool, score: int)

## Numéro de l'épreuve (1 = forêt, 2 = donjon, 3 = trône) : sert à poser les drapeaux.
@export_range(1, 3) var id_mj := 1
@export var titre_epreuve := "Épreuve"
@export_multiline var consigne := ""
## Nombre de vies au départ (contrat : 3).
@export var vies_max := 3
## Dialogues (identifiants de dialogues.json) joués avant et après l'épreuve.
@export var dialogue_avant := ""
@export var dialogue_apres := ""

## Vrai pendant que le joueur peut jouer.
var actif := false
var vies := 3
var temps_restant := 0.0
## Mis à vrai par les scripts de test : un robot joue à la place du joueur.
var bot_test := false

var _termine := false
var _couche_texte: CanvasLayer
var _label_titre: Label
var _label_centre: Label
var _flash := 0.0


func _ready() -> void:
	vies = vies_max
	Dialogue.auto_avance = bot_test
	RenderingServer.set_default_clear_color(Color("0d0b17"))
	_creer_interface()
	_construire()
	_sequence_depart()


## À redéfinir : construire la scène du mini-jeu (fixer aussi temps_restant).
func _construire() -> void:
	pass


## À redéfinir : appelée quand le jeu démarre (après dialogue et décompte).
func _demarrer() -> void:
	pass


## À redéfinir : dessiner l'interface sur le Control `ci` (vies et chrono ci-dessous).
func _dessiner_hud(_ci: CanvasItem) -> void:
	pass


## À redéfinir si besoin : scène avant le décompte (ex. cinématique 1 du boss).
func _avant_decompte() -> void:
	pass


## À redéfinir si besoin : scène après la victoire, avant la récompense (ex. cinématique 2).
func _apres_victoire() -> void:
	pass


func _creer_interface() -> void:
	var couche := CanvasLayer.new()
	couche.layer = 5
	add_child(couche)
	var hud := Control.new()
	hud.set_script(preload("res://scripts/hud_dessin.gd"))
	hud.set("dessiner", Callable(self, "_hud_commun"))
	couche.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_meta("hud", hud)

	_couche_texte = CanvasLayer.new()
	_couche_texte.layer = 20
	add_child(_couche_texte)
	_label_titre = _creer_label(20, Color("e8c25a"), 80)
	_label_centre = _creer_label(11, Color.WHITE, 112)
	_label_centre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_centre.offset_left = 40
	_label_centre.offset_right = -40


func _creer_label(taille: int, couleur: Color, y: float) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", couleur)
	l.add_theme_color_override("font_outline_color", Color("0d0b17"))
	l.add_theme_constant_override("outline_size", 4)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_couche_texte.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = y
	return l


func _hud_commun(ci: CanvasItem) -> void:
	ci.draw_rect(Rect2(0, 0, 640, 30), Color(0.05, 0.04, 0.1, 0.75))
	dessiner_coeurs(ci, Vector2(8, 8), vies, vies_max)
	dessiner_chrono(ci, Vector2(290, 6), temps_restant)
	_dessiner_hud(ci)
	if _flash > 0.0:
		ci.draw_rect(Rect2(0, 0, 640, 360), Color(0.9, 0.1, 0.1, 0.3 * _flash))


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 3.0)
	if has_meta("hud"):
		(get_meta("hud") as Control).queue_redraw()
	queue_redraw()


func _sequence_depart() -> void:
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	await _avant_decompte()
	if dialogue_avant != "" and not GameState.dialogues_vus.has(dialogue_avant):
		GameState.dialogues_vus[dialogue_avant] = true
		await Dialogue.jouer(dialogue_avant)
	_label_titre.text = titre_epreuve
	_label_centre.text = consigne + "\n\nPrêt ?"
	await get_tree().create_timer(0.3 if bot_test else 2.4).timeout
	_label_centre.text = ""
	_label_titre.text = "Partez !"
	await get_tree().create_timer(0.1 if bot_test else 0.6).timeout
	_label_titre.text = ""
	actif = true
	_demarrer()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not Transition.occupe and not Dialogue.actif:
		Transition.aller_vers(GameState.SCENE_TITRE)


## Perd une vie (retour visuel inclus). Retourne vrai si le mini-jeu est perdu.
func perdre_vie() -> bool:
	vies -= 1
	_flash = 1.0
	Sons.jouer("degat")
	if vies <= 0:
		vies = 0
		return true
	return false


## À appeler à la fin du mini-jeu.
func terminer(reussi: bool, score: int) -> void:
	if _termine:
		return
	_termine = true
	actif = false
	fini.emit(reussi, score)
	if reussi:
		await _apres_victoire()
		Sons.jouer("reussite")
		_afficher_resultat(true)
		await get_tree().create_timer(0.3 if bot_test else 1.6).timeout
		if dialogue_apres != "":
			await Dialogue.jouer(dialogue_apres)
		GameState.valider_mj(id_mj, score)   # drapeaux du contrat + sauvegarde auto
		if not bot_test:
			GameState.aller_etape_actuelle()
	else:
		Sons.jouer("echec")
		_afficher_resultat(false)
		await get_tree().create_timer(0.3 if bot_test else 1.6).timeout
		# Échec : relance immédiate de l'épreuve.
		if not bot_test:
			Transition.aller_vers(scene_file_path)


func _afficher_resultat(reussi: bool) -> void:
	var fond := ColorRect.new()
	fond.color = Color(0.08, 0.16, 0.12, 0.85) if reussi else Color(0.3, 0.06, 0.08, 0.86)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_couche_texte.add_child(fond)
	fond.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label_centre.text = ""
	_label_titre.text = "Épreuve réussie !" if reussi else "Épreuve ratée…"
	_label_titre.add_theme_color_override("font_color", Color("e8c25a") if reussi else Color("ff6b6b"))
	_label_centre.text = "" if reussi else "On recommence tout de suite !"
	_couche_texte.move_child(fond, 0)


# --- Aides de dessin pour l'interface ----------------------------------------

static func dessiner_coeurs(ci: CanvasItem, pos: Vector2, nb: int, maximum: int) -> void:
	for i in maximum:
		var c := Color("e04848") if i < nb else Color(0.3, 0.3, 0.35)
		var p := pos + Vector2(i * 16, 0)
		ci.draw_circle(p + Vector2(4, 4), 4, c)
		ci.draw_circle(p + Vector2(10, 4), 4, c)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 6), p + Vector2(14, 6), p + Vector2(7, 14)]), c)


static func dessiner_chrono(ci: CanvasItem, pos: Vector2, restant: float) -> void:
	var s := int(ceil(maxf(restant, 0.0)))
	var c := Color.WHITE if restant > 10.0 else Color("ff6b6b")
	ci.draw_string(ThemeDB.fallback_font, pos + Vector2(0, 16), "%d s" % s, HORIZONTAL_ALIGNMENT_CENTER, 60, 16, c)
