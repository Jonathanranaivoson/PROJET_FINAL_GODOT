extends Minijeu

@export_group("Réglages Donjon")
@export var duree_mj2 := 30.0
@export var vitesse := 118.0
@export var vitesse_fleche := 380.0
@export var avertissement := 1.0
@export var recharge_artefact_1 := 2.0
@export var forcer_artefact_1 := false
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

var voie = 1              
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
	delta = temps_jeu(delta)   
	_animer_galand(delta)
	$Poussiere.queue_redraw()
	$Effets.queue_redraw()
	distance = distance + _defilement_decor() * delta
	$Monde.position.x = 0 - distance
	if not actif:
		return

	if recharge_restante > 0:
		recharge_restante = maxf(0.0, recharge_restante - delta)
		if recharge_restante == 0 and a_artefact_1:
			$Bouclier.play("intact")
			impact.onde(_position_heros(), BLEU, 46, 17)
			Sons.jouer("bouclier_pret")

	_gerer_dangers()
	if not actif:
		return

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

	var marche = Vector2(0, vitesse_y) if absf(vitesse_y) > 150 else Vector2.ZERO
	$Galand.animer(marche, actif or _elan > 0)
	$Galand.transform = feel.transformation(_position_heros())
	$Galand.modulate = impact.modulation()
	$Bouclier.position = Vector2(x_galand, galand_y - 5)

func _ecart_x(danger):
	return danger.position.x - distance - x_galand

func _reperer_esquive():
	for danger in $Monde/Dangers.get_children():
		var ecart = _ecart_x(danger)
		if danger.position.y == _y_voie(voie) and ecart > 0 and ecart < 50 and danger not in dangers_touches:
			dangers_froles.append(danger)

func _gerer_dangers():
	var rapport = vitesse_fleche / vitesse
	for danger in $Monde/Dangers.get_children():
		if danger in dangers_touches:
			continue
		var ecart = _ecart_x(danger)
		var fleche = danger.name.begins_with("fleche")
		var image = danger.get_node("Image")
		var alerte = danger.get_node("Alerte")
		var debut = 570 / rapport if fleche else vitesse * 0.25
		alerte.visible = ecart > debut and ecart < debut + vitesse * avertissement
		alerte.modulate.a = 1.0 if int(distance / 12) % 2 == 0 else 0.45
		image.visible = ecart <= debut and ecart > -65

		var distance_galand = ecart
		if fleche:
			distance_galand = ecart * rapport
			image.position.x = distance_galand - ecart
			alerte.position.x = 0 - x_galand - ecart   # la bande rouge reste fixe à l'écran

		if danger in dangers_froles and ecart < -25:
			dangers_froles.erase(danger)
			esquive_juste(_position_heros())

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
