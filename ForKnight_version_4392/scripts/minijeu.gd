class_name Minijeu
extends Node2D
## Classe de base des trois mini-jeux (MJ1 Forêt, MJ2 Donjon, MJ3 Trône).
##
## Ce que la base gère (règles communes du contrat) :
##   - 3 vies (vies_max) et chronomètre (chaque mini-jeu fixe sa durée en @export) ;
##   - dialogue de l'instructeur avant l'épreuve (une fois par session) ;
##   - décompte « Prêt ? », interface (cœurs, chrono) ;
##   - fin : réussite -> dialogue de récompense, drapeaux du contrat + sauvegarde
##     automatique, puis étape suivante ; échec -> relance rapide de l'épreuve (sans
##     réafficher la consigne).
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

@export_group("Game feel")
## Micro-pause (s) du jeu quand Galand prend un coup. 0 = aucune. Le chrono s'arrête aussi.
@export_range(0.0, 0.2, 0.01) var pause_coup := 0.06
## Tremblement de l'écran : 0 = aucun, 1 = normal.
@export_range(0.0, 2.0, 0.1) var intensite_tremblement := 1.0
## Dernier coup : temps (s) où la scène reste figée, pour voir ce qui nous a battus.
@export_range(0.0, 1.0, 0.05) var duree_coup_fatal := 0.25
## Victoire : durée (s) du ralenti doré avant « Épreuve réussie ! ».
@export_range(0.0, 2.0, 0.05) var duree_victoire := 0.9
## Le chrono bat et fait « tic » pendant les dernières secondes. 0 = jamais.
@export_range(0, 10) var secondes_tension := 5
## Après un échec : durée (s) de l'écran « Épreuve ratée », de chaque fondu, puis du « Partez ! ».
## Total avec les valeurs par défaut : environ 1,5 s avant de rejouer.
@export_range(0.2, 2.0, 0.05) var duree_echec := 0.5
@export_range(0.05, 0.5, 0.05) var duree_fondu_relance := 0.2
@export_range(0.0, 1.0, 0.05) var duree_partez_relance := 0.35
## Un changement de voie demandé juste avant le départ reste valable ce temps-là (s).
@export_range(0.0, 0.4, 0.01) var memoire_touche := 0.2
## 0 = aucun effet visuel sur Galand, 1 = normal, 2 = très cartoon.
@export_range(0.0, 2.0, 0.1) var intensite_feel := 1.0

## Vrai pendant que le joueur peut jouer.
var actif := false
var vies := 3
var temps_restant := 0.0
## Mis à vrai par les scripts de test : un robot joue à la place du joueur.
var bot_test := false

## Images des vies (dossier « Vie Elu ») : de 0 à 3 vies restantes.
const IMAGES_VIES := [
	preload("res://assets/Vie Elu/vieELu4.png"), preload("res://assets/Vie Elu/vieELu3.png"),
	preload("res://assets/Vie Elu/vieELu2.png"), preload("res://assets/Vie Elu/vieELu1.png"),
]
## Centre de chaque triangle dans l'image, dans l'ordre vie 1, vie 2, vie 3.
const CENTRES_VIES := [Vector2(16, 8), Vector2(23, 24), Vector2(8, 24)]
const COIN_VIES := Vector2(8, 1)

## Scène à relancer en version courte après un échec ("" = départ normal).
static var _relance := ""

## Animation de Galand (voir galand_feel.gd).
var feel := GalandFeel.new()
## Impacts dans la scène et dans l'interface (voir impact_feel.gd).
var impact := ImpactFeel.new()
var impact_hud := ImpactFeel.new()

var _pause_impact := 0.0
var _coeur_perdu := -1
## Vrai si la fin du chrono est une bonne nouvelle (MJ3 : il faut tenir jusqu'au bout).
var chrono_favorable := false
var _elan := 0.0                 # 1 -> 0 pendant le ralenti de victoire
var _battement := 0.0            # 1 -> 0 à chaque « tic » du chrono
var _derniere_seconde := -1
var _t_coeur := 1.0

var _voie_memorisee := 0
var _instant_memorise := -1000000
var _termine := false
var _couche_texte: CanvasLayer
var _label_titre: Label
var _label_centre: Label
var _flash := 0.0


func _ready() -> void:
	vies = vies_max
	feel.intensite = intensite_feel
	impact.tremblement = intensite_tremblement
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
	_dessiner_vies(ci)
	_dessiner_chrono_vivant(ci)
	_dessiner_hud(ci)
	if _flash > 0.0:
		ci.draw_rect(Rect2(0, 0, 640, 360), Color(0.9, 0.1, 0.1, 0.3 * _flash))


func _process(delta: float) -> void:
	_flash = maxf(0.0, _flash - delta * 3.0)
	_t_coeur = minf(1.0, _t_coeur + delta * 3.0)
	_pause_impact = maxf(0.0, _pause_impact - delta)
	_elan = maxf(0.0, _elan - delta / maxf(duree_victoire, 0.01))
	_battement = maxf(0.0, _battement - delta * 3.5)
	_surveiller_chrono()
	# Pendant le ralenti de victoire, les particules tombent deux fois moins vite.
	impact.maj(temps_jeu(delta) * (0.5 if _elan > 0.0 else 1.0), _defilement_decor())
	impact_hud.maj(delta)
	transform = impact.transformation_ecran(Vector2(640, 360))
	if has_meta("hud"):
		(get_meta("hud") as Control).queue_redraw()
	queue_redraw()


## À redéfinir si le décor défile : vitesse (px/s), pour que les débris le suivent.
func _defilement_decor() -> float:
	return 0.0


## Temps à utiliser dans la logique du mini-jeu : 0 pendant une micro-pause d'impact.
func temps_jeu(delta: float) -> float:
	return 0.0 if _pause_impact > 0.0 else delta


## Un « tic » par seconde à la fin du chrono. Plus aigu quand la fin approche.
func _surveiller_chrono() -> void:
	if not actif:
		return
	var s := int(ceil(temps_restant))
	if s != _derniere_seconde and s >= 1 and s <= secondes_tension:
		_battement = 1.0
		Sons.jouer("tic", 1.0 + 0.08 * (secondes_tension - s))
	_derniere_seconde = s


func _dessiner_chrono_vivant(ci: CanvasItem) -> void:
	var centre := Vector2(320, 15)
	var zoom := 1.0 + 0.45 * _battement * _battement
	ci.draw_set_transform(centre, 0.0, Vector2(zoom, zoom))
	dessiner_chrono(ci, Vector2(290, 6) - centre, temps_restant, Color("e8c25a") if chrono_favorable else Color("ff6b6b"))
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


## Esquive de justesse : petit retour agréable, sans effet sur le score.
func esquive_juste(position_heros: Vector2) -> void:
	impact.onde(position_heros, Color("ffe9a8"), 10.0, 30.0)
	impact.texte(position_heros + Vector2(0, -20), "Ouf !", Color("ffe9a8"))
	Sons.jouer("frole", randf_range(0.95, 1.08))


## À redéfinir : position de Galand à l'écran (centre de la fête de victoire).
func _position_heros() -> Vector2:
	return Vector2(320, 180)


## À redéfinir si besoin : au moment exact de la victoire.
func _debut_victoire() -> void:
	pass


## Victoire : onde et éclats dorés, au ralenti.
func _feter() -> void:
	var centre := _position_heros()
	var ors := [Color("e8c25a"), Color("fff2c0"), Color("c9a23c")]
	_elan = 1.0
	impact.secouer(0.45)
	impact.flasher(Color("fff2c0"))
	impact.onde(centre, ors[0], 14.0, 110.0)
	impact.onde(centre, ors[1], 8.0, 60.0)
	impact.debris(centre, ors, 36, 240.0)
	_debut_victoire()


## Vies : le symbole de l'Élu, dont un triangle s'éteint à chaque vie perdue.
## (Des coeurs prennent le relais si vies_max n'est pas 3.)
func _dessiner_vies(ci: CanvasItem) -> void:
	if vies_max == 3:
		var secousse := Vector2(sin(_t_coeur * 60.0) * 3.0 * (1.0 - _t_coeur), 0.0)
		ci.draw_texture(IMAGES_VIES[clampi(vies, 0, 3)], COIN_VIES + secousse)
	else:
		dessiner_coeurs(ci, Vector2(8, 8), vies, vies_max)
	if _t_coeur < 1.0:
		var c := _centre_coeur(_coeur_perdu)
		ci.draw_circle(c, 5.0 + 16.0 * _t_coeur, Color(1.0, 0.97, 0.6, 0.7 * (1.0 - _t_coeur)))
	impact_hud.dessiner(ci)


func _centre_coeur(i: int) -> Vector2:
	if vies_max == 3:
		return COIN_VIES + CENTRES_VIES[clampi(i, 0, 2)]
	return Vector2(8 + i * 16 + 7, 15)


func _sequence_depart() -> void:
	var rapide := _relance != "" and _relance == scene_file_path
	_relance = ""
	await get_tree().process_frame
	while Transition.occupe:
		await get_tree().process_frame
	await _avant_decompte()
	if dialogue_avant != "" and not GameState.dialogues_vus.has(dialogue_avant):
		GameState.dialogues_vus[dialogue_avant] = true
		await Dialogue.jouer(dialogue_avant)
	if not rapide:
		_label_titre.text = titre_epreuve
		_label_centre.text = consigne + "\n\nPrêt ?"
		await get_tree().create_timer(0.3 if bot_test else 2.4).timeout
	_label_centre.text = ""
	_label_titre.text = "Partez !"
	await get_tree().create_timer(0.1 if bot_test else (duree_partez_relance if rapide else 0.6)).timeout
	_label_titre.text = ""
	actif = true
	_demarrer()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not Transition.occupe and not Dialogue.actif:
		Transition.aller_vers(GameState.SCENE_TITRE)


## Garde en mémoire un changement de voie demandé trop tôt (avant « actif »).
func memoriser_voie(sens: int) -> void:
	_voie_memorisee = sens
	_instant_memorise = Time.get_ticks_msec()


## Rend le changement de voie mémorisé (-1 ou 1), ou 0 s'il est absent ou trop ancien.
func voie_memorisee() -> int:
	var recent := Time.get_ticks_msec() - _instant_memorise <= int(memoire_touche * 1000.0)
	_instant_memorise = -1000000
	return _voie_memorisee if recent else 0


## Perd une vie (retour visuel inclus). Retourne vrai si le mini-jeu est perdu.
## position : endroit du choc ; couleurs : débris de ce qui a frappé ; recul : sens du coup.
func perdre_vie(position_choc := Vector2.INF, couleurs: Array = [], recul := Vector2.LEFT) -> bool:
	vies -= 1
	_flash = 1.0
	_pause_impact = pause_coup
	impact.secouer(1.0)
	impact.flasher(Color.WHITE)
	feel.encaisser(recul)
	if position_choc.is_finite() and not couleurs.is_empty():
		impact.debris(position_choc, couleurs, 14)
	_coeur_perdu = maxi(vies, 0)
	_t_coeur = 0.0
	impact_hud.debris(_centre_coeur(_coeur_perdu), [Color("fff566"), Color("c8b030"), Color.WHITE], 10, 75.0)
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
		_feter()
		await get_tree().create_timer(0.1 if bot_test else duree_victoire).timeout
		await _apres_victoire()
		Sons.attenuer()
		Sons.jouer("reussite")
		_afficher_resultat(true)
		await get_tree().create_timer(0.3 if bot_test else 1.2).timeout
		if dialogue_apres != "":
			await Dialogue.jouer(dialogue_apres)
		GameState.valider_mj(id_mj, score)   # drapeaux du contrat + sauvegarde auto
		if not bot_test:
			GameState.aller_etape_actuelle()
	else:
		# Après le coup fatal, la scène reste figée un instant avant l'écran d'échec.
		if vies <= 0 and not bot_test:
			await get_tree().create_timer(duree_coup_fatal).timeout
		Sons.attenuer(0.6)
		Sons.jouer("echec")
		_afficher_resultat(false)
		await get_tree().create_timer(0.3 if bot_test else duree_echec).timeout
		# Échec : relance rapide (sauf si le joueur est déjà en train de quitter avec Échap).
		if not bot_test and not Transition.occupe:
			_relance = scene_file_path
			Transition.aller_vers(scene_file_path, duree_fondu_relance)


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
	# Le titre « claque » : il arrive gros puis se pose.
	_label_titre.pivot_offset = _label_titre.size / 2.0
	_label_titre.scale = Vector2.ONE * (1.7 if reussi else 1.25)
	create_tween().tween_property(_label_titre, "scale", Vector2.ONE, 0.35 if reussi else 0.15) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Jauge médiévale commune aux trois épreuves. ratio : 0 = vide, 1 = pleine.
func dessiner_jauge(ci: CanvasItem, ratio: float, texte: String, couleur := Color("b8892d")) -> void:
	ratio = clampf(ratio, 0.0, 1.0)
	var x := 430.0
	var y := 14.0
	var largeur := 170.0
	var hauteur := 14.0
	ci.draw_string(ThemeDB.fallback_font, Vector2(x + 1, y - 2), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.9))
	ci.draw_string(ThemeDB.fallback_font, Vector2(x, y - 3), texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("e8c25a"))
	# Cadre en pierre sombre + bordure dorée
	ci.draw_rect(Rect2(x - 3, y - 3, largeur + 6, hauteur + 6), Color("1a171c"))
	ci.draw_rect(Rect2(x - 2, y - 2, largeur + 4, hauteur + 4), Color("5c4a2e"))
	ci.draw_rect(Rect2(x, y, largeur, hauteur), Color("0e0c10"))
	# Remplissage avec reflet clair
	var remplie := largeur * ratio
	if remplie > 0.0:
		ci.draw_rect(Rect2(x, y, remplie, hauteur), couleur)
		ci.draw_rect(Rect2(x, y + 2, remplie, 4), couleur.lightened(0.3))
		ci.draw_rect(Rect2(x, y, remplie, 2), couleur.lightened(0.7))
	for i in range(1, 5):
		ci.draw_rect(Rect2(x + largeur / 5.0 * i, y, 1, hauteur), Color(0, 0, 0, 0.45))
	# Ornements en losange aux deux bouts
	for cx in [x - 1.0, x + largeur + 1.0]:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(cx - 4, y + hauteur / 2.0), Vector2(cx, y - 2),
				Vector2(cx + 4, y + hauteur / 2.0), Vector2(cx, y + hauteur + 2)]), Color("c9a23c"))


# --- Aides de dessin pour l'interface ----------------------------------------

static func dessiner_coeurs(ci: CanvasItem, pos: Vector2, nb: int, maximum: int) -> void:
	for i in maximum:
		var c := Color("e04848") if i < nb else Color(0.3, 0.3, 0.35)
		_dessiner_un_coeur(ci, pos + Vector2(i * 16, 0), c)


static func _dessiner_un_coeur(ci: CanvasItem, p: Vector2, c: Color) -> void:
	ci.draw_circle(p + Vector2(4, 4), 4, c)
	ci.draw_circle(p + Vector2(10, 4), 4, c)
	ci.draw_colored_polygon(PackedVector2Array([p + Vector2(0, 6), p + Vector2(14, 6), p + Vector2(7, 14)]), c)


static func dessiner_chrono(ci: CanvasItem, pos: Vector2, restant: float, couleur_fin := Color("ff6b6b")) -> void:
	var s := int(ceil(maxf(restant, 0.0)))
	var c := Color.WHITE if restant > 10.0 else couleur_fin
	ci.draw_string(ThemeDB.fallback_font, pos + Vector2(0, 16), "%d s" % s, HORIZONTAL_ALIGNMENT_CENTER, 60, 16, c)
