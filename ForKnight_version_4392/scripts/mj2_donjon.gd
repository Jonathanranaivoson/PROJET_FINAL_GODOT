extends Minijeu
## MJ2 — Le Donjon (vue de haut, 3 rangées). Instructrice : Dame Ysandre.
##
## Galand avance dans un couloir ; le joueur choisit sa rangée (haut / bas). Deux dangers :
##   - les FLÈCHES partent du mur de droite le long d'une rangée ;
##   - les PIÈGES À PIQUES sortent du sol.
## Chaque danger prévient 1 seconde avant de frapper (zone rouge clignotante). Une colonne
## peut contenir deux dangers (« doubles projectiles »), jamais trois : il reste une rangée sûre.
##
## ARTEFACT 1 : s'il est prêt, il absorbe 1 coup, devient inactif `recharge_artefact_1`
## secondes (2,0), puis se réactive. Pas d'invulnérabilité après un dégât.
## Victoire : atteindre l'autel (mj2_reussi + artefact_2). Défaite : 3 vies perdues ou chrono à 0.

@export var duree_mj2 := 30.0
@export var recharge_artefact_1 := 2.0
@export var longueur_parcours := 3000.0
@export_range(0.5, 1.0) var part_du_temps := 0.85
## Avertissement avant un tir ou une sortie de piques (contrat : 1 s).
@export var avertissement := 1.0
@export var vitesse_fleche := 380.0
## Pour tester le donjon seul : simule la possession de l'Artefact 1.
@export var forcer_artefact_1 := false
## Micro-pause (s) quand le bouclier absorbe un coup (plus légère que pour un vrai coup).
@export_range(0.0, 0.2, 0.01) var pause_bouclier := 0.04

const LIGNES_Y := [112.0, 180.0, 248.0]
const X_HEROS := 90.0
## Esquive « de justesse » : le danger aurait frappé dans moins de ce temps (s).
const DELAI_JUSTESSE := 0.38
const BLEU := Color("6ab8ff")
## Couleurs des débris selon le danger.
const DEBRIS := {
	"fleche": [Color("6b4a2a"), Color("d0d0e0"), Color("e04848")],
	"pique": [Color("d0d0e0"), Color("8a8aa0")],
}
## Vivacité du changement de voie (18,6 = même vitesse que l'ancien réglage à 60 images/s).
const REACTIVITE := 18.6
const FOND := preload("res://assets/Mini-jeu2/donjon_fond.png")
const IMAGE_AUTEL := preload("res://assets/Mini-jeu2/autel.png")
const IMAGE_PIQUES := preload("res://assets/Mini-jeu2/piques.png")
const IMAGE_FLECHE := preload("res://assets/Mini-jeu2/fleche.png")
## Bouclier intact (image 1), puis brisé (images 2 à 6).
const IMAGES_BOUCLIER := [
	preload("res://assets/bouclier/bouclier_animation1.png"), preload("res://assets/bouclier/bouclier_animation2.png"),
	preload("res://assets/bouclier/bouclier_animation3.png"), preload("res://assets/bouclier/bouclier_animation4.png"),
	preload("res://assets/bouclier/bouclier_animation5.png"), preload("res://assets/bouclier/bouclier_animation6.png"),
]
const DUREE_BRIS := 0.4
const X_FLECHE_DEPART := 660.0

var voie := 1
var a_artefact_1 := false
var recharge_restante := 0.0

var _galand := GalandSprite.new()
var _bris := DUREE_BRIS          # temps écoulé depuis que le bouclier s'est brisé

var _y := 180.0
var _en_mouvement := false        # vrai pendant le passage d'une voie à l'autre
var _t := 0.0
var _d := 0.0
var _vitesse := 100.0
var _evenements: Array[Dictionary] = []
var _flottants: Array[Dictionary] = []
var _rng := RandomNumberGenerator.new()
var _arrive := false


func _construire() -> void:
	titre_epreuve = "Épreuve 2 : le donjon"
	if consigne == "":
		consigne = "Change de rangée (haut / bas). Les pièges clignotent\nune seconde avant de frapper.\nAtteins l'autel au fond du donjon !"
	temps_restant = duree_mj2
	Sons.musique("musique_donjon")
	a_artefact_1 = forcer_artefact_1 or GameState.a_drapeau("artefact_1")
	_vitesse = longueur_parcours / (duree_mj2 * part_du_temps)
	_rng.seed = 7
	_generer_niveau()


func _generer_niveau() -> void:
	var x := 460.0
	var libres_avant: Array = [0, 1, 2]
	var i := 0
	var vol := (X_FLECHE_DEPART - X_HEROS) / vitesse_fleche   # durée de vol d'une flèche
	while x < longueur_parcours - 280.0:
		var motif: String = "fleche" if i < 2 else ["fleche", "pique", "mixte", "doubles_fleches", "doubles_piques"][_rng.randi() % 5]
		var nb := 1 if motif in ["fleche", "pique"] else 2
		var essais_ok := false
		var choix: Array = []
		var libres: Array = []
		for essai in 40:
			var lignes := [0, 1, 2]
			lignes.shuffle()
			choix = lignes.slice(0, nb)
			libres = [0, 1, 2].filter(func(l): return not (l in choix))
			if _voies_accessibles(libres_avant, libres):
				essais_ok = true
				break
		if not essais_ok:
			motif = "fleche"
			choix = [choix[0]]
			libres = [0, 1, 2].filter(func(l): return l != choix[0])
		var t_col := x / _vitesse
		for k in choix.size():
			var type := "fleche"
			if motif == "pique" or motif == "doubles_piques" or (motif == "mixte" and k == 1):
				type = "pique"
			if type == "fleche":
				var t_tir := t_col - vol
				_evenements.append({"type": "fleche", "voie": choix[k], "t_tir": t_tir, "t_choc": t_col, "touche": false, "x": x})
			else:
				var t_act := t_col - 0.25
				_evenements.append({"type": "pique", "voie": choix[k], "t_tir": t_act, "t_fin": t_act + 0.8, "touche": false, "x": x})
		libres_avant = libres
		x += lerpf(185.0, 125.0, minf(1.0, float(i) / 16.0))
		i += 1


func _voies_accessibles(avant: Array, apres: Array) -> bool:
	for a in avant:
		for b in apres:
			if absi(a - b) <= 1:
				return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	super._unhandled_input(event)
	var sens := 0
	if event.is_action_pressed("haut"):
		sens = -1
	elif event.is_action_pressed("bas"):
		sens = 1
	if sens == 0:
		return
	if actif:
		_changer_voie(sens)
	elif not Dialogue.actif:
		memoriser_voie(sens)


func _demarrer() -> void:
	var sens := voie_memorisee()
	if sens != 0:
		_changer_voie(sens)


func _changer_voie(delta_voie: int) -> void:
	var n := clampi(voie + delta_voie, 0, 2)
	if n != voie:
		_reperer_esquive()   # avant de quitter la voie
		voie = n
		_en_mouvement = true
		feel.poussiere(Vector2(X_HEROS, _y), Vector2(-1.0, -delta_voie))
		Sons.jouer("esquive", randf_range(0.94, 1.06))
	else:
		# Déjà au bord : petit rebond, pour que la touche ait toujours une réponse.
		feel.rebondir(Vector2(0, delta_voie))
		Sons.jouer("bord")


func _position_heros() -> Vector2:
	return Vector2(X_HEROS, _y)


## Fait glisser Galand vers sa voie. Même durée quel que soit le nombre d'images par seconde.
func _glisser(delta: float, defilement: float) -> void:
	var avant := _y
	_y = lerpf(LIGNES_Y[voie], _y, exp(-REACTIVITE * delta))
	var vy := (_y - avant) / maxf(delta, 0.0001)
	if _en_mouvement and absf(_y - LIGNES_Y[voie]) < 4.0:
		_en_mouvement = false
		feel.arriver()
		feel.poussiere(Vector2(X_HEROS, LIGNES_Y[voie]), Vector2.LEFT, 3)
	var court := actif or _elan > 0.0
	feel.maj(delta, Vector2(0, vy), 0.0, defilement)
	# De dos ou de face pendant le changement de rangée, de profil sinon.
	_galand.maj(delta, Vector2(0, vy) if court and absf(vy) > 150.0 else Vector2.ZERO, court)
	_bris += delta


func _process(delta: float) -> void:
	super._process(delta)
	delta = temps_jeu(delta)   # 0 pendant une micro-pause d'impact
	_glisser(delta, _defilement_decor())
	for f in _flottants:
		f["t"] += delta
	_flottants = _flottants.filter(func(f): return f["t"] < 0.9)
	if not actif:
		_d += _defilement_decor() * delta
		return
	_t += delta
	_d = _vitesse * _t
	temps_restant -= delta
	if recharge_restante > 0.0:
		recharge_restante = maxf(0.0, recharge_restante - delta)
		if recharge_restante <= 0.0:
			_bouclier_pret()
	if bot_test:
		_bot()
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


## Phase d'un danger : "attente", "alerte", "actif", "fini".
func _phase(e: Dictionary) -> String:
	if e["type"] == "pique":
		if _t < e["t_tir"] - avertissement:
			return "attente"
		if _t < e["t_tir"]:
			return "alerte"
		if _t < e["t_fin"]:
			return "actif"
		return "fini"
	if _t < e["t_tir"] - avertissement:
		return "attente"
	if _t < e["t_tir"]:
		return "alerte"
	var vol := (X_FLECHE_DEPART - X_HEROS) / vitesse_fleche
	if _t < e["t_tir"] + vol + 0.6:
		return "actif"
	return "fini"


func _rect_danger(e: Dictionary) -> Rect2:
	var y: float = LIGNES_Y[e["voie"]]
	if e["type"] == "pique":
		var ecran: float = X_HEROS + e["x"] - _d
		return Rect2(ecran - 16, y - 12, 32, 24)
	var x: float = X_FLECHE_DEPART - vitesse_fleche * (_t - e["t_tir"])
	return Rect2(x - 18, y - 3, 36, 6)


## Instant où le danger commence à toucher la position de Galand.
func _instant_choc(e: Dictionary) -> float:
	if e["type"] == "pique":
		return e["x"] / _vitesse - 0.2
	return e["t_choc"] - 0.07


## Marque les dangers imminents sur la rangée que Galand est en train de quitter.
func _reperer_esquive() -> void:
	for e in _evenements:
		var reste := _instant_choc(e) - _t
		if e["voie"] == voie and not e["touche"] and reste > -0.05 and reste < DELAI_JUSTESSE:
			e["frole"] = true


func _verifier_collisions() -> void:
	var hero := Rect2(X_HEROS - 8, _y - 9, 16, 18)
	for e in _evenements:
		if e.get("frole", false) and not e["touche"] and _t > _instant_choc(e) + (0.42 if e["type"] == "pique" else 0.16):
			e["frole"] = false
			esquive_juste(Vector2(X_HEROS, _y))
		if e["touche"] or _phase(e) != "actif":
			continue
		if _rect_danger(e).intersects(hero):
			e["touche"] = true
			_toucher(e)
			if not actif:
				return


func _defilement_decor() -> float:
	return _vitesse if actif else _vitesse * 0.15 * _elan   # victoire : fin de course au ralenti


## Le bouclier absorbe : onde et éclats bleus, choc léger. Doit rester agréable.
func _absorber(e: Dictionary) -> void:
	var centre := Vector2(X_HEROS, _y)
	_pause_impact = pause_bouclier
	_bris = 0.0
	impact.secouer(0.5)
	impact.flasher(Color("bfe4ff"))
	impact.onde(centre, BLEU, 17.0, 62.0)
	impact.onde(centre, Color.WHITE, 12.0, 38.0)
	impact.debris(centre + Vector2(14, 0), [BLEU, Color.WHITE, Color("3a88d0")], 14, 190.0)
	if e["type"] == "fleche":
		impact.debris(centre + Vector2(18, 0), DEBRIS["fleche"], 6)


## Le bouclier est rechargé : un anneau se referme sur Galand.
func _bouclier_pret() -> void:
	if not a_artefact_1:
		return
	impact.onde(Vector2(X_HEROS, _y), BLEU, 46.0, 17.0)
	Sons.jouer("bouclier_pret")


func _toucher(e: Dictionary) -> void:
	if a_artefact_1 and recharge_restante <= 0.0:
		recharge_restante = recharge_artefact_1
		_absorber(e)
		Sons.jouer("absorption")
		_flottants.append({"pos": Vector2(X_HEROS, _y - 26), "texte": "absorbé !", "c": Color("6ab8ff"), "t": 0.0})
		return
	_flottants.append({"pos": Vector2(X_HEROS, _y - 26), "texte": "-1 vie", "c": Color("ff6b6b"), "t": 0.0})
	if perdre_vie(Vector2(X_HEROS + 6, _y), DEBRIS[e["type"]]):
		terminer(false, 0)


func _bot() -> void:
	var bloquees := {}
	for e in _evenements:
		var debut: float
		var fin: float
		if e["type"] == "pique":
			debut = e["t_tir"] - 0.2
			fin = e["t_fin"] + 0.1
		else:
			debut = e["t_choc"] - 0.2
			fin = e["t_choc"] + 0.2
		if fin >= _t and debut <= _t + 0.7:
			bloquees[e["voie"]] = true
	if not bloquees.has(voie):
		return
	var meilleure := voie
	var meilleure_d := 9
	for l in 3:
		if not bloquees.has(l) and absi(l - voie) < meilleure_d:
			meilleure = l
			meilleure_d = absi(l - voie)
	if meilleure != voie:
		_changer_voie(signi(meilleure - voie))


# --- Dessin -------------------------------------------------------------------------

func _draw() -> void:
	# Le fond fait 1280 px et se raccorde avec lui-même.
	var decal := fmod(_d, 1280.0)
	draw_texture(FOND, Vector2(-decal, 0))
	if decal > 640.0:
		draw_texture(FOND, Vector2(1280.0 - decal, 0))
	# Torches : la flamme vacille
	var temps := Time.get_ticks_msec() * 0.001
	for k in range(-1, 6):
		var tx := k * 160.0 + 120.0 - fmod(_d, 160.0)
		var v := sin(temps * 9.0 + k * 2.0) * 0.5 + sin(temps * 14.0 + k) * 0.5
		draw_circle(Vector2(tx, 62), 30 + v * 3.0, Color(1.0, 0.6, 0.2, 0.07))
		draw_circle(Vector2(tx, 62), 15 + v * 2.0, Color(1.0, 0.6, 0.2, 0.13))
		draw_rect(Rect2(tx - 2, 64, 4, 12), Color("5a3a22"))
		draw_circle(Vector2(tx, 61), 5.0 + v * 0.6, Color("e8641e"))
		draw_circle(Vector2(tx, 62), 3.0 + v * 0.4, Color("ffd060"))
	# Autel
	var autel := X_HEROS + longueur_parcours - _d
	if autel < 720.0:
		var lueur := 0.5 + 0.5 * sin(temps * 3.0)
		draw_circle(Vector2(autel + 34, 158), 46 + lueur * 5.0, Color(0.4, 0.6, 1.0, 0.10))
		draw_circle(Vector2(autel + 34, 158), 30 + lueur * 3.0, Color(0.5, 0.7, 1.0, 0.14))
		draw_texture(IMAGE_AUTEL, Vector2(autel + 4, 122))
		draw_string(ThemeDB.fallback_font, Vector2(autel - 6, 112), "Autel", HORIZONTAL_ALIGNMENT_CENTER, 80, 11, Color("e8c25a"))
	# Dangers
	for e in _evenements:
		var phase := _phase(e)
		if phase == "attente" or phase == "fini":
			continue
		# Une flèche qui a touché s'est brisée : elle ne traverse pas Galand.
		if e["type"] == "fleche" and e["touche"]:
			continue
		var y: float = LIGNES_Y[e["voie"]]
		var clignote := int(_t * 10.0) % 2 == 0
		if e["type"] == "pique":
			var ecran: float = X_HEROS + e["x"] - _d
			var r := Rect2(ecran - 16, y - 12, 32, 24)
			if phase == "alerte":
				draw_rect(r, Color(1, 0.2, 0.2, 0.45 if clignote else 0.2))
				draw_rect(r, Color(1, 0.4, 0.4, 0.8), false, 1.0)
			else:
				draw_texture(IMAGE_PIQUES, Vector2(r.position.x, r.position.y - 4))
		else:
			if phase == "alerte":
				draw_rect(Rect2(0, y - 10, 640, 20), Color(1, 0.2, 0.2, 0.16 if clignote else 0.07))
				draw_string(ThemeDB.fallback_font, Vector2(610, y + 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 20, 20, Color("ff6b6b") if clignote else Color("ffffff"))
			else:
				var r2 := _rect_danger(e)
				draw_texture(IMAGE_FLECHE, Vector2(r2.position.x, y - 4))
	# Galand + bouclier de l'Artefact 1
	feel.dessiner_poussiere(self)
	_galand.dessiner(self, feel.transformation(Vector2(X_HEROS, _y)), impact.modulation())
	_dessiner_bouclier()
	impact.dessiner(self)
	for f in _flottants:
		var pos: Vector2 = f["pos"] + Vector2(0, -float(f["t"]) * 20.0)
		var c: Color = f["c"]
		c.a = clampf(1.6 - float(f["t"]) * 1.7, 0.0, 1.0)
		draw_string(ThemeDB.fallback_font, pos - Vector2(50, 0), f["texte"], HORIZONTAL_ALIGNMENT_CENTER, 100, 11, c)


func _dessiner_hud(ci: CanvasItem) -> void:
	# Artefact 1 : prêt ou en recharge
	var etat := "Artefact 1 : prêt"
	var c := Color("6ab8ff")
	if not a_artefact_1:
		etat = "Artefact 1 : absent"
		c = Color(0.5, 0.5, 0.55)
	elif recharge_restante > 0.0:
		etat = "Artefact 1 : %.1f s" % recharge_restante
		c = Color(0.6, 0.6, 0.7)
	ci.draw_string(ThemeDB.fallback_font, Vector2(46, 20), etat, HORIZONTAL_ALIGNMENT_LEFT, 200, 10, c)
	dessiner_jauge(ci, _d / longueur_parcours, "VERS L'AUTEL")
	ci.draw_string(ThemeDB.fallback_font, Vector2(0, 352), "Haut / Bas (ou Z / S) : changer de rangée", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.6))


## Bouclier de l'Artefact 1 : intact quand il est prêt, brisé juste après une absorption.
func _dessiner_bouclier() -> void:
	if not a_artefact_1:
		return
	var image: Texture2D = null
	var cote := 46.0
	var couleur := Color(0.75, 0.92, 1.0, 0.85)
	if recharge_restante <= 0.0:
		image = IMAGES_BOUCLIER[0]
		cote += sin(Time.get_ticks_msec() * 0.005) * 1.5
	elif _bris < DUREE_BRIS:
		image = IMAGES_BOUCLIER[1 + int(_bris / DUREE_BRIS * 5.0)]
	if image != null:
		draw_texture_rect(image, Rect2(X_HEROS - cote / 2.0, _y - 5.0 - cote / 2.0, cote, cote), false, couleur)
