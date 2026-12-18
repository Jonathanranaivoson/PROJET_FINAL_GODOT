extends Minijeu
## MJ3 — La Salle du trône. La salle et les personnages sont placés dans MJ3_Trone.tscn.
##
##   1. Cinématique 1 : le roi est en fait le Sorcier (jouée une seule fois).
##   2. Combat : esquiver ses attaques jusqu'à la fin du temps, avec au moins 1 vie.
##   3. Cinématique 2 : les artefacts protègent Galand, le Sorcier s'enfuit.
##
## Toutes les attaques sont des rectangles : ils clignotent en rouge, puis frappent en violet.

# --- Réglages modifiables dans l'Inspecteur ---
@export_group("Réglages Trône")
@export var duree_mj3 := 25.0
@export var vitesse_heros := 112.0
## Temps sans danger après un coup reçu.
@export var invulnerabilite := 0.8
## Temps d'avertissement avant chaque attaque.
@export var avertissement := 0.9

const ARENE := Rect2(100, 56, 440, 270)
const POS_SORCIER := Vector2(320, 96)
const ORDRE := ["orbes", "croix", "pluie", "mur", "orbes", "pluie", "croix", "mur"]
const VIOLET := Color("c080ff")
const COULEURS_ARTEFACTS := [Color("6ab8ff"), Color("e8c25a"), Color("c080ff")]

# --- Variables du mini-jeu ---
var pos = Vector2(320, 280)        # position de Galand
var vitesse_actuelle = Vector2.ZERO
var temps = 0.0                    # temps écoulé dans le combat
var attaques = []
var numero_attaque = 0
var prochaine_attaque = 1.0
var invulnerable = 0.0
var prochain_pas = 0.0
var hasard = RandomNumberGenerator.new()

# --- Effets visuels ---
var est_sorcier = false            # faux = roi, vrai = Sorcier
var charge = 0.0                   # 0 à 1 : le Sorcier gonfle avant de frapper
var anneaux = 0.0                  # 0 à 1 : les artefacts autour de Galand
var flash_blanc = 0.0


func _construire():
	titre_epreuve = "Épreuve 3 : le Sorcier"
	if consigne == "":
		consigne = "Déplace-toi dans toutes les directions (flèches / ZQSD).\nEsquive les attaques du Sorcier jusqu'à la fin du temps !"
	temps_restant = duree_mj3
	chrono_favorable = true        # ici, arriver à 0 fait gagner
	hasard.seed = 5

	est_sorcier = GameState.a_drapeau("cine1_vue")
	$Aldric.visible = not est_sorcier
	Sons.musique("musique_trone" if est_sorcier else "")

	$Poussiere.draw.connect(func(): feel.dessiner_poussiere($Poussiere))
	$Attaques.draw.connect(_dessiner_attaques)
	$Effets.draw.connect(_dessiner_effets)


# --- Cinématiques ---

func _avant_decompte():
	if est_sorcier:
		return
	await Dialogue.jouer("chambellan_aldric")
	flash_blanc = 1.0
	est_sorcier = true
	Sons.musique("musique_trone")
	Sons.jouer("revelation")
	await get_tree().create_timer(0.9).timeout
	await Dialogue.jouer("twist_sorcier")
	flash_blanc = 1.0
	anneaux = 0.3                  # le 3e artefact revient à Galand
	await get_tree().create_timer(0.8).timeout
	anneaux = 0.0
	$Aldric.visible = false
	GameState.poser_drapeau("cine1_vue")
	GameState.sauvegarder()


func _debut_victoire():
	attaques.clear()


func _apres_victoire():
	# Les 3 artefacts protègent Galand de l'attaque finale
	flash_blanc = 1.0
	impact.secouer(1.0)
	Sons.jouer("revelation")
	var apparition = create_tween()
	apparition.tween_property(self, "anneaux", 1.0, 0.8)
	await apparition.finished
	await Dialogue.jouer("twist_sorcier_fin")

	# Le Sorcier reprend les artefacts et s'enfuit
	flash_blanc = 1.0
	var fuite = create_tween()
	fuite.tween_property(self, "anneaux", 0.0, 0.5)
	fuite.parallel().tween_property($Sorcier, "modulate:a", 0.0, 0.8)
	await fuite.finished
	await get_tree().create_timer(0.6).timeout


# --- Boucle de jeu ---

func _process(delta):
	super._process(delta)
	flash_blanc = maxf(0.0, flash_blanc - delta * 2)
	delta = temps_jeu(delta)   # 0 pendant une micro-pause d'impact
	if actif:
		_jouer(delta)
	else:
		vitesse_actuelle = Vector2.ZERO
	_animer_galand(delta)
	_animer_sorcier(delta)
	$Poussiere.queue_redraw()
	$Attaques.queue_redraw()
	$Effets.queue_redraw()


func _jouer(delta):
	temps = temps + delta
	temps_restant = temps_restant - delta
	invulnerable = maxf(0.0, invulnerable - delta)
	_deplacer(delta)

	prochaine_attaque = prochaine_attaque - delta
	if prochaine_attaque <= 0:
		_lancer_attaque()

	_gerer_attaques()
	if actif and temps_restant <= 0:
		temps_restant = 0
		terminer(true, vies * 100)


func _deplacer(delta):
	var direction = Input.get_vector("gauche", "droite", "haut", "bas")
	vitesse_actuelle = Joueur.accelerer(vitesse_actuelle, direction * vitesse_heros, vitesse_heros, 0.06, 0.05, delta)
	pos = pos + vitesse_actuelle * delta
	pos = pos.clamp(ARENE.position + Vector2(8, 8), ARENE.end - Vector2(8, 8))

	# Un peu de poussière à chaque pas
	prochain_pas = prochain_pas - delta
	if vitesse_actuelle.length() > 90 and prochain_pas <= 0:
		prochain_pas = 0.2
		feel.poussiere(pos, -vitesse_actuelle.normalized(), 2)


func _position_heros() -> Vector2:
	return pos


# --- Attaques du Sorcier ---

## Ajoute un rectangle dangereux. attente : temps avant de frapper. force : tremblement de l'écran.
func _ajouter(rect, attente, duree, force, deplacement = Vector2.ZERO, orbe = false):
	attaques.append({
		"rect": rect, "debut": temps + attente, "fin": temps + attente + duree,
		"force": force, "deplacement": deplacement, "orbe": orbe,
		"lancee": false, "frole": false,
	})


func _lancer_attaque():
	var nom = ORDRE[numero_attaque % ORDRE.size()]
	numero_attaque = numero_attaque + 1

	if nom == "orbes":
		# 3 orbes qui visent Galand
		for i in 3:
			_ajouter(Rect2(POS_SORCIER - Vector2(6, 6), Vector2(12, 12)), avertissement + i * 0.4, 4.0, 0.25, Vector2.ZERO, true)
		prochaine_attaque = avertissement + 3.5

	elif nom == "croix":
		# Une ligne et une colonne sur Galand
		_ajouter(Rect2(ARENE.position.x, pos.y - 14, ARENE.size.x, 28), avertissement, 0.4, 0.65)
		_ajouter(Rect2(pos.x - 14, ARENE.position.y, 28, ARENE.size.y), avertissement, 0.4, 0.0)
		prochaine_attaque = avertissement + 1.1

	elif nom == "pluie":
		# 7 carrés au hasard, l'un après l'autre
		for i in 7:
			var x = hasard.randf_range(ARENE.position.x, ARENE.end.x - 40)
			var y = hasard.randf_range(ARENE.position.y + 20, ARENE.end.y - 40)
			_ajouter(Rect2(x, y, 40, 40), avertissement + i * 0.18, 0.35, 0.35)
		prochaine_attaque = avertissement + 2.4

	else:
		# Un mur qui traverse la salle, avec un passage de 96 px
		var passage = hasard.randf_range(ARENE.position.y + 20, ARENE.end.y - 116)
		var gauche = ARENE.position.x - 8
		_ajouter(Rect2(gauche, ARENE.position.y, 16, passage - ARENE.position.y), avertissement, 3.0, 0.65, Vector2(150, 0))
		_ajouter(Rect2(gauche, passage + 96, 16, ARENE.end.y - passage - 96), avertissement, 3.0, 0.0, Vector2(150, 0))
		prochaine_attaque = avertissement + 3.6


## Rectangle de l'attaque maintenant (il avance si l'attaque se déplace).
func _rect_actuel(attaque):
	var rect = attaque.rect
	rect.position += attaque.deplacement * maxf(0.0, temps - attaque.debut)
	return rect


func _gerer_attaques():
	for attaque in attaques.duplicate():
		if temps < attaque.debut:
			continue
		if not attaque.lancee:
			_frapper(attaque)

		var rect = _rect_actuel(attaque)
		var finie = temps >= attaque.fin

		# Galand est touché
		if not finie and invulnerable == 0 and rect.grow(5).has_point(pos):
			invulnerable = invulnerabilite
			attaque.frole = false
			if attaque.orbe:
				attaques.erase(attaque)
			var recul = (pos - rect.get_center()).normalized()
			if perdre_vie(pos, [VIOLET, Color.WHITE, Color("7a3ac0")], recul):
				terminer(false, 0)
				return

		# Esquive de justesse : l'attaque est passée tout près sans toucher
		var proche = not finie and invulnerable == 0 and rect.grow(16).has_point(pos)
		if attaque.frole and not proche and invulnerable == 0:
			esquive_juste(pos)
		attaque.frole = proche

		if finie:
			attaques.erase(attaque)


## Le moment où l'attaque part : son, tremblement, et les orbes visent Galand.
func _frapper(attaque):
	attaque.lancee = true
	if attaque.orbe:
		attaque.deplacement = (pos - POS_SORCIER).normalized() * 170
	if attaque.force > 0:
		impact.secouer(attaque.force)
		impact.onde(POS_SORCIER, VIOLET, 12, 60)
		Sons.jouer("attaque", 1.5 - attaque.force)


# --- Affichage ---

func _animer_galand(delta):
	feel.maj(delta, Vector2.ZERO, 0.0, 0.0, vitesse_actuelle.x / vitesse_heros * 0.16)
	$Galand.animer(vitesse_actuelle)
	$Galand.transform = feel.transformation(pos)
	$Galand.modulate = impact.modulation()
	# Il clignote quand il est invulnérable
	$Galand.visible = invulnerable == 0 or impact.flash_actif() or int(temps * 16) % 2 == 0


func _animer_sorcier(delta):
	# Il gonfle tant qu'une attaque se prépare
	var prepare = false
	for attaque in attaques:
		if temps < attaque.debut:
			prepare = true
	charge = move_toward(charge, 1.0 if prepare else 0.0, delta * (1.6 if prepare else 7.0))

	$Sorcier/Corps.scale = Vector2.ONE * (1 + 0.28 * charge)
	$Sorcier/Corps.position = Vector2(randf_range(-1.5, 1.5) * charge, sin(temps * 2) * 3)
	$Sorcier/Corps/Roi.visible = not est_sorcier
	$Sorcier/Corps/Sorcier.visible = est_sorcier
	$Sorcier/Aura.visible = est_sorcier
	$Sorcier/Aura.modulate.a = 0.4 + 0.6 * charge


func _dessiner_attaques():
	var transparence = 0.3 if int(temps * 10) % 2 == 0 else 0.12
	var rouge = Color(1, 0.2, 0.2, transparence)
	for attaque in attaques:
		var rect = _rect_actuel(attaque)
		if temps < attaque.debut:
			if attaque.orbe:
				$Attaques.draw_line(POS_SORCIER, pos, rouge, 2)
			else:
				$Attaques.draw_rect(rect, rouge)
		elif attaque.orbe:
			$Attaques.draw_circle(rect.get_center(), 11, Color(VIOLET, 0.25))
			$Attaques.draw_circle(rect.get_center(), 6, VIOLET)
			$Attaques.draw_circle(rect.get_center(), 3, Color.WHITE)
		else:
			$Attaques.draw_rect(rect, Color(VIOLET, 0.85))


func _dessiner_effets():
	impact.dessiner($Effets)
	# Les 3 artefacts tournent autour de Galand
	for i in 3:
		if anneaux > i / 3.0:
			var angle = Time.get_ticks_msec() * 0.005 + i * TAU / 3
			$Effets.draw_circle(pos + Vector2.from_angle(angle) * 20, 4, COULEURS_ARTEFACTS[i])
	if anneaux == 1:
		$Effets.draw_arc(pos, 26, 0, TAU, 32, Color(0.7, 0.85, 1.0, 0.8), 3)
	if flash_blanc > 0:
		$Effets.draw_rect(Rect2(0, 0, 640, 360), Color(1, 1, 1, 0.8 * flash_blanc))


func _dessiner_hud(ci: CanvasItem):
	dessiner_jauge(ci, 1.0 - temps_restant / duree_mj3, "TENIR BON !", Color("8a48d0"))
	ci.draw_string(ThemeDB.fallback_font, Vector2(0, 352), "Flèches / ZQSD : se déplacer dans les 4 directions", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.5))
