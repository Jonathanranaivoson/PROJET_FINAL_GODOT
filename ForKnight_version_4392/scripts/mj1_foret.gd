extends Minijeu

@export_group("Réglages Forêt")
@export var duree_mj1 := 30.0
@export var vitesse := 100.0
@export var distance_totale := 2000.0
@export_range(4.0, 30.0, 0.5) var reactivite := 16.0
@export var duree_ralentissement := 0.5
@export_group("Voies et positions")
@export var y_haut := 112.0
@export var y_milieu := 180.0
@export var y_bas := 248.0
@export var x_galand := 90.0

const DISTANCE_JUSTESSE := 60.0
const DEBRIS := {
	"ours": [Color("1a1418"), Color("b08860"), Color("ffb400")],
	"racine": [Color("6b4a2a"), Color("c8a878")],
	"arbre": [Color("2e2824"), Color("5a5048"), Color("4a7a50")],
}

var voie = 1              
var distance = 0.0
var ralenti = 0.0
var obstacles_touches = []
var obstacles_froles = []
var deja_gagne = false
var galand_y = 180.0
var en_mouvement = false


func _construire():
	titre_epreuve = "Épreuve 1 : la forêt"
	if consigne == "":
		consigne = "Évite les obstacles avec Haut et Bas.\nAtteins la Porte ancienne avant la fin du temps !"
	if dialogue_avant == "":
		dialogue_avant = "instructeur_aubin"
	if dialogue_apres == "":
		dialogue_apres = "instructeur_aubin_fin"
	temps_restant = duree_mj1
	Sons.musique("musique_foret")

	galand_y = y_milieu
	feel.pieds = Vector2(0, 14)
	$Galand.position = Vector2(x_galand, galand_y)
	$Galand.pause()

	if has_node("Monde/porte"):
		if $Monde/porte.position.x < 500:
			$Monde/porte.position.x = x_galand + distance_totale
		else:
			distance_totale = $Monde/porte.position.x - x_galand
		_habiller_porte()
	_prolonger_sol()

	var effets = Node2D.new()
	effets.name = "Effets"
	effets.draw.connect(func(): impact.dessiner(effets))
	add_child(effets)
	
	var sol_effets = Node2D.new()
	sol_effets.name = "Poussiere"
	sol_effets.draw.connect(func(): feel.dessiner_poussiere(sol_effets))
	add_child(sol_effets)
	move_child(sol_effets, $Galand.get_index())

func _habiller_porte():
	var porte = $Monde/porte
	if porte.has_node("AnimatedSprite2D"):
		var images = porte.get_node("AnimatedSprite2D").sprite_frames
		if images != null and images.has_animation("default") and images.get_frame_count("default") > 0:
			return
	var arche = Sprite2D.new()
	arche.texture = AtlasTexture.new()
	arche.texture.atlas = load("res://assets/Mini-jeu1/Decor/Objects.png")
	arche.texture.region = Rect2(80, 305, 79, 62)
	arche.scale = Vector2(1.7, 1.7)
	arche.position = Vector2(8, y_milieu - porte.position.y - 18)
	porte.add_child(arche)

func _prolonger_sol():
	if not has_node("Monde/Sol"):
		return
	var sol = $Monde/Sol
	var zone = sol.get_used_rect()
	var derniere = zone.end.x - 1
	var fin = int((distance_totale + 700.0) / 16.0)
	for x in range(zone.end.x, fin):
		for y in range(zone.position.y, zone.end.y):
			var modele = Vector2i(derniere - 1, y)
			if sol.get_cell_source_id(modele) >= 0:
				sol.set_cell(Vector2i(x, y), sol.get_cell_source_id(modele), sol.get_cell_atlas_coords(modele))

func _demarrer():
	$Galand.play("run_right")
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

func _voie_obstacle(obs):
	var y = $Monde.position.y + obs.position.y
	var meilleure = 0
	for i in 3:
		if absf(y - _y_voie(i)) < absf(y - _y_voie(meilleure)):
			meilleure = i
	return meilleure

func _changer_voie(sens):
	var nouvelle = clampi(voie + sens, 0, 2)
	if nouvelle == voie:
		feel.rebondir(Vector2(0, sens))
		Sons.jouer("bord")
		return
	_reperer_esquive()
	voie = nouvelle
	en_mouvement = true
	feel.poussiere(Vector2(x_galand, galand_y), Vector2(-1, -sens))
	Sons.jouer("esquive", randf_range(0.94, 1.06))

func _process(delta):
	super._process(delta)
	delta = temps_jeu(delta) 
	_animer_galand(delta)
	$Effets.queue_redraw()
	$Poussiere.queue_redraw()
	distance = distance + _defilement_decor() * delta
	$Monde.position.x = 0 - distance
	if not actif:
		return
	ralenti = maxf(0.0, ralenti - delta)

	verifier_obstacles()
	if not actif:
		return

	temps_restant = temps_restant - delta
	if distance >= distance_totale:
		if not deja_gagne:
			deja_gagne = true
			Sons.jouer("porte")
			terminer(true, vies * 100 + int(temps_restant))
	elif temps_restant <= 0:
		temps_restant = 0
		terminer(false, 0)

func _defilement_decor() -> float:
	if not actif:
		return vitesse * 0.6 * _elan
	return vitesse * (0.5 if ralenti > 0 else 1.0)

func _position_heros() -> Vector2:
	return Vector2(x_galand, galand_y)

func _animer_galand(delta):
	var cible_y = _y_voie(voie)
	var avant = galand_y
	galand_y = lerpf(cible_y, galand_y, exp(-reactivite * delta))
	var vitesse_y = (galand_y - avant) / maxf(delta, 0.0001)
	if en_mouvement and absf(galand_y - cible_y) < 4.0:
		en_mouvement = false
		feel.arriver()
		feel.poussiere(Vector2(x_galand, cible_y), Vector2.LEFT, 3)
	var court = actif or _elan > 0.0
	feel.maj(delta, Vector2(0, vitesse_y), 0.0, _defilement_decor())

	var animation = "run_right"
	if en_mouvement and absf(galand_y - cible_y) > 14.0:
		animation = "run_back" if cible_y < galand_y else "run_front"
	if court:
		$Galand.speed_scale = 1.4 if ralenti > 0 else 2.4
		if $Galand.animation != animation or not $Galand.is_playing():
			$Galand.play(animation)
	else:
		$Galand.pause()
	$Galand.transform = feel.transformation(Vector2(x_galand, galand_y))
	$Galand.modulate = impact.modulation()

func _ecart_x(obs):
	return $Monde.position.x + obs.position.x - x_galand

func _reperer_esquive():
	for obs in $Monde/Obstacle.get_children():
		var ecart = _ecart_x(obs)
		if obs not in obstacles_touches and _voie_obstacle(obs) == voie and ecart > 10.0 and ecart < DISTANCE_JUSTESSE:
			obstacles_froles.append(obs)

func verifier_obstacles():
	for obs in $Monde/Obstacle.get_children():
		if obs in obstacles_touches:
			continue
		var diff_x = _ecart_x(obs)
		if obs in obstacles_froles and diff_x < -25:
			obstacles_froles.erase(obs)
			esquive_juste(Vector2(x_galand, galand_y))

		var diff_y = _y_voie(_voie_obstacle(obs)) - galand_y
		if diff_x > -25 and diff_x < 25 and diff_y > -20 and diff_y < 20:
			obstacles_touches.append(obs)
			obs.visible = false
			ralenti = duree_ralentissement
			var couleurs = DEBRIS["racine"]
			for type in DEBRIS:
				if obs.name.begins_with(type):
					couleurs = DEBRIS[type]
			if perdre_vie(Vector2(x_galand + diff_x, obs.position.y), couleurs):
				terminer(false, 0)
				return

func _dessiner_hud(ci: CanvasItem):
	dessiner_jauge(ci, distance / distance_totale, "TENIR BON !")
	ci.draw_string(ThemeDB.fallback_font, Vector2(0, 350), "Haut / Bas (ou Z / S) : changer de voie", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.55))
