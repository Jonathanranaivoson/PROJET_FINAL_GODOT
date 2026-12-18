extends Minijeu
## MJ2 — Le Donjon. Le décor, les pièges et Galand sont placés dans MJ2_Donjon.tscn.
## Ce script fait défiler « Monde », déplace Galand entre les trois rangées et gère les pièges.
##
## Pièges (noeud Monde/Dangers) : « fleche… » et « pique… ». Chacun prévient avant de frapper.
## Artefact 1 : le bouclier absorbe un coup, puis se recharge.

# --- Réglages modifiables dans l'Inspecteur ---
@export_group("Réglages Donjon")
@export var duree_mj2 := 30.0
@export var vitesse := 118.0
@export var vitesse_fleche := 380.0
## Temps d'avertissement avant un piège (contrat : 1 s).
@export var avertissement := 1.0
@export var recharge_artefact_1 := 2.0
## Pour tester le donjon seul : donne l'Artefact 1.
@export var forcer_artefact_1 := false
## Vivacité du changement de rangée : plus c'est grand, plus Galand arrive vite.
@export_range(4.0, 30.0, 0.5) var reactivite := 18.5

@export_group("Rangées et positions")
@export var y_haut := 112.0
@export var y_milieu := 180.0
@export var y_bas := 248.0
@export var x_galand := 90.0

const BLEU := Color("6ab8ff")
const ROUGE := Color("ff6b6b")
const DEBRIS_FLECHE := [Color("6b4a2a"), Color("d0d0e0"), Color("e04848")]
const DEBRIS_PIQUE := [Color("d0d0e0"), Color("8a8aa0")]

# --- Variables du mini-jeu ---
var voie = 1              # 0 = haut, 1 = milieu, 2 = bas
var distance = 0.0
var distance_totale = 3000.0
var galand_y = 180.0
var en_mouvement = false
var a_artefact_1 = false
var recharge_restante = 0.0
var dangers_touches = []
var dangers_froles = []


func _construire():
	titre_epreuve = "Épreuve 2 : le donjon"
	if consigne == "":
		consigne = "Change de rangée (haut / bas). Les pièges clignotent\nune seconde avant de frapper.\nAtteins l'autel au fond du donjon !"
	temps_restant = duree_mj2
	distance_totale = $Monde/Autel.position.x - x_galand - 40
	Sons.musique("musique_donjon")

	a_artefact_1 = forcer_artefact_1 or GameState.a_drapeau("artefact_1")
	$Bouclier.visible = a_artefact_1

	# Les pièges sont visibles dans l'éditeur, mais cachés au début de la partie
	for danger in $Monde/Dangers.get_children():
		danger.get_node("Image").visible = false

	$Poussiere.draw.connect(func(): feel.dessiner_poussiere($Poussiere))
	$Effets.draw.connect(func(): impact.dessiner($Effets))


func _demarrer():
	var sens = voie_memorisee()
	if sens != 0:
		_changer_voie(sens)


func _unhandled_input(event):
	super._unhandled_input(event)
	var sens = 0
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


func _y_voie(numero):
	return [y_haut, y_milieu, y_bas][numero]


func _changer_voie(sens):
	var nouvelle = clampi(voie + sens, 0, 2)
	if nouvelle == voie:
		# Déjà au bord : petit rebond, pour que la touche ait toujours une réponse
		feel.rebondir(Vector2(0, sens))
		Sons.jouer("bord")
		return
	_reperer_esquive()
	voie = nouvelle
	en_mouvement = true
	feel.poussiere(_position_heros(), Vector2(-1, -sens))
	Sons.jouer("esquive", randf_range(0.94, 1.06))


func _process(delta):
	super._process(delta)
	delta = temps_jeu(delta)   # 0 pendant une micro-pause d'impact
	_animer_galand(delta)
	$Poussiere.queue_redraw()
	$Effets.queue_redraw()

	# Défilement du décor vers la gauche (au ralenti juste après la victoire)
	distance = distance + _defilement_decor() * delta
	$Monde.position.x = 0 - distance
	if not actif:
		return

	# Recharge du bouclier
	if recharge_restante > 0:
		recharge_restante = maxf(0.0, recharge_restante - delta)
		if recharge_restante == 0 and a_artefact_1:
			$Bouclier.play("intact")
			impact.onde(_position_heros(), BLEU, 46, 17)
			Sons.jouer("bouclier_pret")

	_gerer_dangers()
	if not actif:
		return

	# Chrono et victoire
	temps_restant = temps_restant - delta
	if distance >= distance_totale:
		Sons.jouer("porte")
		terminer(true, vies * 100 + int(temps_restant))
	elif temps_restant <= 0:
		temps_restant = 0
		terminer(false, 0)


func _defilement_decor() -> float:
	if not actif:
		return vitesse * 0.15 * _elan
	return vitesse


func _position_heros() -> Vector2:
	return Vector2(x_galand, galand_y)


func _debut_victoire():
	$Monde/Dangers.visible = false


func _animer_galand(delta):
	var cible_y = _y_voie(voie)
	var avant = galand_y
	galand_y = lerpf(cible_y, galand_y, exp(-reactivite * delta))
	var vitesse_y = (galand_y - avant) / maxf(delta, 0.0001)
	if en_mouvement and absf(galand_y - cible_y) < 4:
		en_mouvement = false
		feel.arriver()
		feel.poussiere(_position_heros(), Vector2.LEFT, 3)
	feel.maj(delta, Vector2(0, vitesse_y), 0.0, _defilement_decor())

	# De dos ou de face pendant le changement de rangée, de profil sinon
	var marche = Vector2(0, vitesse_y) if absf(vitesse_y) > 150 else Vector2.ZERO
	$Galand.animer(marche, actif or _elan > 0)
	$Galand.transform = feel.transformation(_position_heros())
	$Galand.modulate = impact.modulation()
	$Bouclier.position = Vector2(x_galand, galand_y - 5)


# --- Pièges ---

## Distance entre Galand et l'endroit où le piège va le frapper.
func _ecart_x(danger):
	return danger.position.x - distance - x_galand


## Marque les pièges tout proches sur la rangée que Galand est en train de quitter.
func _reperer_esquive():
	for danger in $Monde/Dangers.get_children():
		var ecart = _ecart_x(danger)
		if danger.position.y == _y_voie(voie) and ecart > 0 and ecart < 50 and danger not in dangers_touches:
			dangers_froles.append(danger)


func _gerer_dangers():
	# Une flèche va plus vite que le décor : elle part du bord droit et arrive sur Galand pile au bon moment
	var rapport = vitesse_fleche / vitesse

	for danger in $Monde/Dangers.get_children():
		if danger in dangers_touches:
			continue
		var ecart = _ecart_x(danger)
		var fleche = danger.name.begins_with("fleche")
		var image = danger.get_node("Image")
		var alerte = danger.get_node("Alerte")

		# 1) D'abord l'alerte clignote, puis le piège frappe
		var debut = 570 / rapport if fleche else vitesse * 0.25
		alerte.visible = ecart > debut and ecart < debut + vitesse * avertissement
		alerte.modulate.a = 1.0 if int(distance / 12) % 2 == 0 else 0.45
		image.visible = ecart <= debut and ecart > -65

		# 2) Position à l'écran
		var distance_galand = ecart
		if fleche:
			distance_galand = ecart * rapport
			image.position.x = distance_galand - ecart
			alerte.position.x = 0 - x_galand - ecart   # la bande rouge reste fixe à l'écran

		# 3) Esquive de justesse
		if danger in dangers_froles and ecart < -25:
			dangers_froles.erase(danger)
			esquive_juste(_position_heros())

		# 4) Collision
		var hauteur = 12 if fleche else 21
		if image.visible and absf(distance_galand) < 25 and absf(danger.position.y - galand_y) < hauteur:
			dangers_touches.append(danger)
			image.visible = not fleche   # la flèche se brise
			_toucher(DEBRIS_FLECHE if fleche else DEBRIS_PIQUE)
			if not actif:
				return


func _toucher(couleurs):
	var heros = _position_heros()
	if a_artefact_1 and recharge_restante == 0:
		# Le bouclier absorbe le coup
		recharge_restante = recharge_artefact_1
		_pause_impact = 0.04
		$Bouclier.play("brise")
		impact.secouer(0.5)
		impact.flasher(Color("bfe4ff"))
		impact.onde(heros, BLEU, 17, 62)
		impact.onde(heros, Color.WHITE, 12, 38)
		impact.debris(heros, [BLEU, Color.WHITE] + couleurs, 18, 190)
		impact.texte(heros + Vector2(0, -26), "absorbé !", BLEU)
		Sons.jouer("absorption")
		return
	impact.texte(heros + Vector2(0, -26), "-1 vie", ROUGE)
	if perdre_vie(heros, couleurs):
		terminer(false, 0)


func _dessiner_hud(ci: CanvasItem):
	var texte = "Artefact 1 : prêt"
	var couleur = BLEU
	if not a_artefact_1:
		texte = "Artefact 1 : absent"
		couleur = Color.GRAY
	elif recharge_restante > 0:
		texte = "Artefact 1 : %.1f s" % recharge_restante
		couleur = Color.GRAY
	ci.draw_string(ThemeDB.fallback_font, Vector2(46, 20), texte, HORIZONTAL_ALIGNMENT_LEFT, 200, 10, couleur)
	dessiner_jauge(ci, distance / distance_totale, "VERS L'AUTEL")
	ci.draw_string(ThemeDB.fallback_font, Vector2(0, 352), "Haut / Bas (ou Z / S) : changer de rangée", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.6))
