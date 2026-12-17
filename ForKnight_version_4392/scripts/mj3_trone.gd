extends Minijeu
## MJ3 — La Salle du trône (arène fixe 2D, 4 directions). PNJ : Chambellan Aldric.
##
## Trois temps :
##   1. CINÉMATIQUE 1 (une seule fois, flag interne cine1_vue) : Aldric, révélation du Sorcier,
##      le 3e artefact revient à Galand. Elle ne se rejoue PAS après un échec de l'arène.
##   2. PHASE JOUABLE : esquive des attaques du Sorcier pendant duree_mj3 secondes.
##      - 3 vies perdues -> échec -> relance directe de l'arène (sans la cinématique 1).
##      - chrono à 0 avec au moins 1 vie -> RÉUSSITE de la phase (exception du contrat).
##   3. CINÉMATIQUE 2 : attaque dévastatrice, les 3 artefacts protègent Galand, le Sorcier
##      reprend les artefacts et s'enfuit avec un secret. Puis drapeaux mj3_termine,
##      artefact_3 et twist_decouvert + sauvegarde (via GameState.valider_mj(3)).
##
## Les attaques (orbes visées, croix, pluie, balayage) préviennent toutes avant de frapper.

@export var duree_mj3 := 25.0
@export var vitesse_heros := 112.0
## Court délai d'invulnérabilité après un coup du boss (0 = aucune).
@export var invulnerabilite := 0.8
@export var avertissement := 0.9
## Durée (s) pour atteindre la pleine vitesse, puis pour s'arrêter. 0 = instantané.
@export_range(0.0, 0.3, 0.01) var duree_acceleration := 0.06
@export_range(0.0, 0.3, 0.01) var duree_freinage := 0.05

const ARENE := Rect2(100, 56, 440, 270)
const POS_SORCIER := Vector2(320, 96)
const RAYON_HEROS := 6.0
## Esquive « de justesse » : marge (px) autour de la zone touchée.
const MARGE_JUSTESSE := 10.0
const VIOLET := Color("c080ff")
const ORDRE := ["orbes", "croix", "pluie", "balayage", "orbes", "pluie", "croix", "balayage"]

var pos := Vector2(320, 280)
var _vit := Vector2.ZERO              # vitesse actuelle de Galand
var _prochain_pas := 0.0
var _charge := 0.0                    # 0..1 : le Sorcier se gonfle avant de frapper
var _feel_sorcier := GalandFeel.new()

var _t := 0.0                         # temps de la phase jouable
var _dangers: Array[Dictionary] = []
var _prochaine := 1.0
var _index_attaque := 0
var _invul := 0.0
var _rng := RandomNumberGenerator.new()
var _bot_dir := Vector2.ZERO
var _sorcier_visible := true
var _sorcier_forme := false           # faux roi (false) ou Sorcier (true)
var _aldric_visible := false
var _cine := false
var _anneaux := 0.0                   # 0..1 : les 3 artefacts autour de Galand (cinématique 2)
var _fondu_sorcier := 1.0
var _flash_blanc := 0.0


func _construire() -> void:
	titre_epreuve = "Épreuve 3 : le Sorcier"
	if consigne == "":
		consigne = "Déplace-toi dans toutes les directions (flèches / ZQSD).\nEsquive les attaques du Sorcier jusqu'à la fin du temps !"
	temps_restant = duree_mj3
	chrono_favorable = true
	_feel_sorcier.intensite = intensite_feel
	_rng.seed = 5
	_sorcier_forme = GameState.a_drapeau("cine1_vue")
	_aldric_visible = not _sorcier_forme
	if not _sorcier_forme:
		_cine = true


# --- Cinématique 1 -------------------------------------------------------------

func _avant_decompte() -> void:
	if GameState.a_drapeau("cine1_vue"):
		return
	_cine = true
	_aldric_visible = true
	await Dialogue.jouer("chambellan_aldric")
	_flash_blanc = 1.0
	_sorcier_forme = true
	Sons.jouer("revelation")
	await get_tree().create_timer(0.1 if bot_test else 0.9).timeout
	await Dialogue.jouer("twist_sorcier")
	_flash_blanc = 1.0
	_anneaux = 0.34   # le 3e artefact revient à Galand
	await get_tree().create_timer(0.1 if bot_test else 0.8).timeout
	_anneaux = 0.0
	_aldric_visible = false
	GameState.poser_drapeau("cine1_vue")   # ne se rejoue jamais après un échec
	GameState.sauvegarder()
	_cine = false


func _demarrer() -> void:
	_aldric_visible = false
	_cine = false


# --- Cinématique 2 -------------------------------------------------------------

func _apres_victoire() -> void:
	_cine = true
	# Attaque dévastatrice : Galand est frappé mais les 3 artefacts le protègent.
	_flash_blanc = 1.0
	impact.secouer(1.0)
	Sons.jouer("revelation")
	var t := create_tween()
	t.tween_property(self, "_anneaux", 1.0, 0.8)
	await t.finished
	await Dialogue.jouer("twist_sorcier_fin")
	# Le Sorcier reprend les artefacts et s'enfuit.
	_flash_blanc = 1.0
	var t2 := create_tween()
	t2.tween_property(self, "_anneaux", 0.0, 0.5)
	t2.parallel().tween_property(self, "_fondu_sorcier", 0.0, 0.8)
	await t2.finished
	await get_tree().create_timer(0.1 if bot_test else 0.6).timeout


# --- Boucle de jeu --------------------------------------------------------------

func _process(delta: float) -> void:
	super._process(delta)
	delta = temps_jeu(delta)   # 0 pendant une micro-pause d'impact
	_flash_blanc = maxf(0.0, _flash_blanc - delta * 2.0)
	if not actif:
		_vit = Vector2.ZERO
	_animer_heros(delta)
	_animer_sorcier(delta)
	if not actif:
		return
	_t += delta
	temps_restant -= delta
	_invul = maxf(0.0, _invul - delta)
	_deplacer(delta)
	_programmer_attaques(delta)
	_lancer_frappes()
	_dangers = _dangers.filter(func(d): return _t < _fin_danger(d))
	if _invul <= 0.0 and _touche_en(pos, RAYON_HEROS, _t):
		_invul = invulnerabilite
		var orbe := _briser_orbes()
		var recul := (pos - orbe).normalized() if orbe.is_finite() else Vector2.DOWN
		if perdre_vie(pos, [Color("c080ff"), Color("e8d0ff"), Color("7a3ac0")], recul):
			terminer(false, 0)
			return
	_reperer_esquives()
	# Exception du contrat : chrono à 0 avec au moins 1 vie = victoire de la phase.
	if temps_restant <= 0.0 and vies > 0:
		temps_restant = 0.0
		terminer(true, vies * 100)


func _deplacer(delta: float) -> void:
	var dir := Input.get_vector("gauche", "droite", "haut", "bas")
	if bot_test:
		_bot()
		dir = _bot_dir
	_vit = Joueur.accelerer(_vit, dir * vitesse_heros, vitesse_heros, duree_acceleration, duree_freinage, delta)
	var voulue := pos + _vit * delta
	pos.x = clampf(voulue.x, ARENE.position.x + 8, ARENE.end.x - 8)
	pos.y = clampf(voulue.y, ARENE.position.y + 8, ARENE.end.y - 8)
	# Contre un mur, la vitesse retombe à zéro : on repart sans retard dans l'autre sens.
	if pos.x != voulue.x:
		_vit.x = 0.0
	if pos.y != voulue.y:
		_vit.y = 0.0


func _animer_heros(delta: float) -> void:
	var allure := clampf(_vit.length() / vitesse_heros, 0.0, 1.0)
	feel.maj(delta, Vector2.ZERO, allure, 0.0, _vit.x / vitesse_heros * 0.16)
	_prochain_pas -= delta
	if allure > 0.8 and _prochain_pas <= 0.0:
		_prochain_pas = 0.2
		feel.poussiere(pos, -_vit.normalized(), 2)


func _position_heros() -> Vector2:
	return pos


## Victoire : les attaques encore présentes se dispersent.
func _debut_victoire() -> void:
	for d in _dangers:
		if d["k"] == "orbe" and _t >= d["t0"]:
			impact.debris(_orbe_pos(d, _t), [VIOLET, Color.WHITE], 6, 90.0)
	_dangers.clear()


func _debut_frappe(d: Dictionary) -> float:
	return d["t0"] if d["k"] == "orbe" else d["t_debut"]


## Le Sorcier gonfle et tremble pendant l'avertissement, puis se relâche en frappant.
func _animer_sorcier(delta: float) -> void:
	var prepare := false
	if actif:
		for d in _dangers:
			if _t >= d["t_alerte"] and _t < _debut_frappe(d):
				prepare = true
	_charge = move_toward(_charge, 1.0 if prepare else 0.0, delta * (1.6 if prepare else 7.0))
	_feel_sorcier.maj(delta, Vector2.ZERO, 0.0)


## Au moment où chaque attaque part : choc dosé selon sa force.
func _lancer_frappes() -> void:
	for d in _dangers:
		if d.get("partie", false) or _t < _debut_frappe(d):
			continue
		d["partie"] = true
		_feel_sorcier.arriver()
		if d["k"] == "orbe":
			impact.secouer(0.25)
			impact.onde(POS_SORCIER, VIOLET, 12.0, 34.0)
			Sons.jouer("attaque", 1.35)
		elif d.get("rond", false):
			var centre := (d["rects"][0] as Rect2).get_center()
			impact.secouer(0.35)
			impact.onde(centre, VIOLET, 14.0, 34.0)
			Sons.jouer("attaque", randf_range(1.1, 1.25))
		else:
			impact.secouer(0.65)
			impact.onde(POS_SORCIER, VIOLET, 14.0, 60.0)
			Sons.jouer("attaque", 0.8)


## Orbe ou zone passée tout près sans toucher (rien pendant l'invulnérabilité).
func _reperer_esquives() -> void:
	if _invul > 0.0:
		return
	for d in _dangers:
		if d.get("frole", false) or _t < _debut_frappe(d):
			continue
		if d["k"] == "orbe":
			var ecart := _orbe_pos(d, _t).distance_to(pos)
			# L'orbe s'éloigne après être passée au plus près.
			if ecart > d.get("ecart", INF) and d["ecart"] < RAYON_HEROS + 6.0 + MARGE_JUSTESSE:
				d["frole"] = true
				esquive_juste(pos)
			d["ecart"] = minf(ecart, d.get("ecart", INF))
		elif d["k"] == "zone":
			d["frole"] = true   # vérifié une seule fois, au moment de la frappe
			for rc in d["rects"]:
				if (rc as Rect2).grow(RAYON_HEROS + MARGE_JUSTESSE).has_point(pos):
					esquive_juste(pos)
					break


# --- Attaques du Sorcier ----------------------------------------------------------

func _programmer_attaques(delta: float) -> void:
	_prochaine -= delta
	if _prochaine > 0.0:
		return
	var motif: String = ORDRE[_index_attaque % ORDRE.size()]
	_index_attaque += 1
	var duree := 0.0
	match motif:
		"orbes":
			duree = _attaque_orbes()
		"croix":
			duree = _attaque_croix()
		"pluie":
			duree = _attaque_pluie()
		_:
			duree = _attaque_balayage()
	_prochaine = duree + 0.7


func _attaque_orbes() -> float:
	for k in 3:
		var t_lance := _t + avertissement + k * 0.4
		# La cible est figée au moment du lancer : on voit venir la trajectoire.
		_dangers.append({"k": "orbe", "t_alerte": _t, "t0": t_lance, "p0": POS_SORCIER, "v": Vector2.ZERO, "vise": true})
	return avertissement + 3 * 0.4 + 1.6


func _attaque_croix() -> float:
	var c := pos
	var t0 := _t + avertissement
	_dangers.append({"k": "zone", "t_alerte": _t, "t_debut": t0, "t_fin": t0 + 0.4,
			"rects": [Rect2(ARENE.position.x, c.y - 14, ARENE.size.x, 28), Rect2(c.x - 14, ARENE.position.y, 28, ARENE.size.y)]})
	return avertissement + 0.4


func _attaque_pluie() -> float:
	for k in 7:
		var c := Vector2(_rng.randf_range(ARENE.position.x + 20, ARENE.end.x - 20), _rng.randf_range(ARENE.position.y + 40, ARENE.end.y - 20))
		var t0 := _t + avertissement + k * 0.18
		_dangers.append({"k": "zone", "t_alerte": _t + k * 0.18, "t_debut": t0, "t_fin": t0 + 0.35,
				"rects": [Rect2(c.x - 20, c.y - 20, 40, 40)], "rond": true})
	return avertissement + 7 * 0.18 + 0.4


func _attaque_balayage() -> float:
	var gap_h := 96.0
	var gap_y := _rng.randf_range(ARENE.position.y + 20, ARENE.end.y - gap_h - 20)
	var t0 := _t + avertissement
	var vit := 150.0
	_dangers.append({"k": "mur", "t_alerte": _t, "t_debut": t0, "t_fin": t0 + ARENE.size.x / vit + 0.1,
			"x0": ARENE.position.x, "vit": vit, "gap_y": gap_y, "gap_h": gap_h})
	return avertissement + ARENE.size.x / vit


func _fin_danger(d: Dictionary) -> float:
	match d["k"]:
		"orbe":
			return d["t0"] + 4.0
		_:
			return d["t_fin"]


## Position d'une orbe à l'instant tt (la direction est fixée au lancer).
func _orbe_pos(d: Dictionary, tt: float) -> Vector2:
	if tt < d["t0"]:
		return d["p0"]
	if d["v"] == Vector2.ZERO:
		d["v"] = (pos - d["p0"]).normalized() * 170.0
	return (d["p0"] as Vector2) + (d["v"] as Vector2) * (tt - d["t0"])


func _rects_mur(d: Dictionary, tt: float) -> Array:
	var x: float = d["x0"] + d["vit"] * (tt - d["t_debut"])
	var gap_y: float = d["gap_y"]
	var gap_h: float = d["gap_h"]
	return [Rect2(x - 8, ARENE.position.y, 16, gap_y - ARENE.position.y),
			Rect2(x - 8, gap_y + gap_h, 16, ARENE.end.y - gap_y - gap_h)]


## Vrai si un disque (centre p, rayon r) est touché à l'instant tt.
func _touche_en(p: Vector2, r: float, tt: float) -> bool:
	for d in _dangers:
		match d["k"]:
			"orbe":
				if tt >= d["t0"] and tt < d["t0"] + 4.0:
					if _orbe_pos(d, tt).distance_to(p) < r + 6.0:
						return true
			"zone":
				if tt >= d["t_debut"] and tt <= d["t_fin"]:
					for rc in d["rects"]:
						if (rc as Rect2).grow(r - 1.0).has_point(p):
							return true
			"mur":
				if tt >= d["t_debut"] and tt <= d["t_fin"]:
					for rc in _rects_mur(d, tt):
						if (rc as Rect2).grow(r - 1.0).has_point(p):
							return true
	return false


## Les orbes qui viennent de toucher Galand éclatent. Retourne la position de l'une d'elles.
func _briser_orbes() -> Vector2:
	var trouvee := Vector2.INF
	for d in _dangers:
		if d["k"] == "orbe" and _t >= d["t0"] and _orbe_pos(d, _t).distance_to(pos) < RAYON_HEROS + 6.0:
			trouvee = _orbe_pos(d, _t)
			d["brisee"] = true
	_dangers = _dangers.filter(func(d): return not d.get("brisee", false))
	return trouvee


func _bot() -> void:
	var meilleur := Vector2.ZERO
	var meilleur_score := 1.0e9
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			var dir := Vector2(dx, dy).normalized() if (dx != 0 or dy != 0) else Vector2.ZERO
			var score := 0.0
			for dt in [0.1, 0.2, 0.3, 0.45]:
				var p: Vector2 = pos + dir * vitesse_heros * dt
				p.x = clampf(p.x, ARENE.position.x + 8, ARENE.end.x - 8)
				p.y = clampf(p.y, ARENE.position.y + 8, ARENE.end.y - 8)
				if _touche_en(p, RAYON_HEROS + 4.0, _t + dt):
					score += 100.0
			score += pos.distance_to(Vector2(320, 230)) * 0.02 + (0.5 if dir != Vector2.ZERO else 0.0)
			if score < meilleur_score:
				meilleur_score = score
				meilleur = dir
	_bot_dir = meilleur


# --- Dessin (visuels provisoires, à remplacer par les assets de Youssi) -------------

func _draw() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("0d0b17"))
	# Salle du trône : sol, tapis, colonnes
	draw_rect(Rect2(60, 36, 520, 310), Color("231f36"))
	draw_rect(ARENE, Color("2d2945"))
	for x in range(int(ARENE.position.x), int(ARENE.end.x), 44):
		draw_rect(Rect2(x, ARENE.position.y, 1, ARENE.size.y), Color("262239"))
	for y in range(int(ARENE.position.y), int(ARENE.end.y), 45):
		draw_rect(Rect2(ARENE.position.x, y, ARENE.size.x, 1), Color("262239"))
	draw_rect(Rect2(296, 56, 48, 270), Color("5a1f2b"))
	draw_rect(ARENE, Color("c9a23c"), false, 2.0)
	for cx in [76.0, 564.0]:
		for cy in [70.0, 190.0, 300.0]:
			draw_rect(Rect2(cx - 8, cy - 8, 16, 16), Color("3b3956"))
	# Trône
	draw_rect(Rect2(300, 46, 40, 40), Color("7a1f2b"))
	draw_rect(Rect2(296, 40, 48, 8), Color("c9a23c"))
	# Dangers : avertissements puis attaques
	for d in _dangers:
		_dessiner_danger(d)
	# Sorcier / faux roi
	if _sorcier_visible and _fondu_sorcier > 0.0:
		var bob := sin(_t * 2.0) * 3.0
		var a := _fondu_sorcier
		var robe := Color("5a2a9a") if _sorcier_forme else Color("b8323f")
		var gonfle := 1.0 + 0.28 * _charge * intensite_feel
		var fremit := Vector2(sin(Time.get_ticks_msec() * 0.07) * 1.5 * _charge * intensite_feel, bob)
		draw_set_transform_matrix(Transform2D(0.0, POS_SORCIER + fremit) * _feel_sorcier.transformation(Vector2.ZERO).scaled_local(Vector2(gonfle, gonfle)))
		draw_rect(Rect2(-12, -12, 24, 32), Color(robe.r, robe.g, robe.b, a))
		draw_circle(Vector2(0, -18), 8, Color(0.82, 0.74, 0.85, a) if _sorcier_forme else Color(0.95, 0.76, 0.49, a))
		draw_rect(Rect2(-8, -29, 16, 5), Color(0.9, 0.75, 0.25, a))
		if _sorcier_forme:
			draw_circle(Vector2(0, 4), 22 + 8 * _charge, Color(0.6, 0.3, 1.0, (0.12 + 0.2 * _charge) * a))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	if _aldric_visible:
		draw_rect(Rect2(150, 150, 14, 26), Color("2a5a3a"))
		draw_circle(Vector2(157, 144), 6, Color("e0b080"))
		draw_string(ThemeDB.fallback_font, Vector2(112, 140), "Chambellan Aldric", HORIZONTAL_ALIGNMENT_CENTER, 90, 9, Color("e0e0e0"))
	# Galand
	var visible_h := _invul <= 0.0 or impact.flash_actif() or int(_t * 16.0) % 2 == 0
	feel.dessiner_poussiere(self)
	if visible_h:
		draw_set_transform_matrix(feel.transformation(pos))
		draw_rect(Rect2(-6, -4, 12, 13), impact.teinte(Color("3a6ea5")))
		draw_circle(Vector2(0, -8), 5, impact.teinte(Color("f1c27d")))
		draw_set_transform_matrix(Transform2D.IDENTITY)
	impact.dessiner(self)
	for k in 3:
		if _anneaux > float(k) / 3.0 * 0.99 and _anneaux > 0.0:
			var ang := _t * 3.0 + float(k) * TAU / 3.0 + Time.get_ticks_msec() * 0.003
			var c := Color("6ab8ff") if k == 0 else (Color("e8c25a") if k == 1 else Color("c080ff"))
			draw_circle(pos + Vector2(cos(ang), sin(ang)) * 20.0, 4, c)
	if _anneaux >= 0.99:
		draw_arc(pos, 26, 0, TAU, 32, Color(0.7, 0.85, 1.0, 0.8), 3.0)
	if _flash_blanc > 0.0:
		draw_rect(Rect2(0, 0, 640, 360), Color(1, 1, 1, 0.8 * _flash_blanc))


func _dessiner_danger(d: Dictionary) -> void:
	var clignote := int(_t * 10.0) % 2 == 0
	match d["k"]:
		"orbe":
			if _t < d["t0"]:
				var cible: Vector2 = pos if d["v"] == Vector2.ZERO else d["p0"] + d["v"] * 0.5
				draw_line(d["p0"], pos, Color(1, 0.3, 0.3, 0.25 if clignote else 0.1), 2.0)
			else:
				var p := _orbe_pos(d, _t)
				draw_circle(p, 6, Color("c080ff"))
				draw_circle(p, 3, Color.WHITE)
		"zone":
			for rc in d["rects"]:
				if _t < d["t_debut"]:
					if _t >= d["t_alerte"]:
						draw_rect(rc, Color(1, 0.2, 0.2, 0.28 if clignote else 0.12))
				else:
					draw_rect(rc, Color(0.8, 0.5, 1.0, 0.85))
		"mur":
			if _t < d["t_debut"]:
				var gy: float = d["gap_y"]
				var gh: float = d["gap_h"]
				draw_rect(Rect2(ARENE.position.x, ARENE.position.y, 16, gy - ARENE.position.y), Color(1, 0.2, 0.2, 0.3 if clignote else 0.12))
				draw_rect(Rect2(ARENE.position.x, gy + gh, 16, ARENE.end.y - gy - gh), Color(1, 0.2, 0.2, 0.3 if clignote else 0.12))
			else:
				for rc in _rects_mur(d, _t):
					draw_rect(rc, Color(0.8, 0.5, 1.0, 0.85))


func _dessiner_hud(ci: CanvasItem) -> void:
	ci.draw_string(ThemeDB.fallback_font, Vector2(0, 352), "Flèches / ZQSD : se déplacer dans les 4 directions", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.5))
	var ratio := clampf(1.0 - temps_restant / duree_mj3, 0.0, 1.0)
	ci.draw_string(ThemeDB.fallback_font, Vector2(430, 12), "Tenir bon", HORIZONTAL_ALIGNMENT_RIGHT, 200, 9, Color("d8d4c0"))
	ci.draw_rect(Rect2(470, 16, 150, 6), Color(0.2, 0.2, 0.25))
	ci.draw_rect(Rect2(470, 16, 150.0 * ratio, 6), Color("c080ff"))
