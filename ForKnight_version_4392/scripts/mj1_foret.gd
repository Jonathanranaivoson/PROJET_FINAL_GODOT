extends Minijeu

# --- Réglages modifiables dans l'Inspecteur ---
@export_group("Réglages Forêt")
@export var duree_mj1 := 30.0
@export var vitesse := 100.0
@export var distance_totale := 2000.0
@export var vitesse_verticale := 220.0
@export var duree_ralentissement := 0.5

@export_group("Voies et positions")
@export var y_haut := 112.0
@export var y_milieu := 180.0
@export var y_bas := 248.0
@export var x_galand := 90.0

# --- Variables du mini-jeu ---
var voie = 1              # 0 = haut, 1 = milieu, 2 = bas
var distance = 0.0
var ralenti = 0.0
var obstacles_touches = []
var deja_gagne = false


func _construire():
	titre_epreuve = "Épreuve 1 : la forêt"
	if consigne == "":
		consigne = "Évite les obstacles avec Haut et Bas.\nAtteins la Porte ancienne avant la fin du temps !"
	temps_restant = duree_mj1

	# On place Galand au milieu au départ
	$Galand.position.x = x_galand
	$Galand.position.y = y_milieu

	# Sécurité pour la porte : si elle est restée à X=0 dans l'éditeur,
	# on la place automatiquement au bout du parcours.
	if has_node("Monde/porte"):
		if $Monde/porte.position.x < 500:
			$Monde/porte.position.x = x_galand + distance_totale
		else:
			distance_totale = $Monde/porte.position.x - x_galand


func _unhandled_input(event):
	super._unhandled_input(event)
	if not actif:
		return

	if event.is_action_pressed("haut"):
		if voie > 0:
			voie = voie - 1
			Sons.jouer("esquive")

	if event.is_action_pressed("bas"):
		if voie < 2:
			voie = voie + 1
			Sons.jouer("esquive")


func _process(delta):
	super._process(delta)
	if not actif:
		return

	# 1) Hauteur cible selon la voie
	var cible_y = y_milieu
	if voie == 0:
		cible_y = y_haut
	elif voie == 2:
		cible_y = y_bas

	# 2) Déplacement vertical de Galand + animations
	if $Galand.position.y < cible_y - 2:
		$Galand.position.y = $Galand.position.y + vitesse_verticale * delta
		if $Galand.animation != "down":
			$Galand.play("down")
	elif $Galand.position.y > cible_y + 2:
		$Galand.position.y = $Galand.position.y - vitesse_verticale * delta
		if $Galand.animation != "up":
			$Galand.play("up")
	else:
		$Galand.position.y = cible_y
		if $Galand.animation != "right":
			$Galand.play("right")

	# 3) Défilement du décor vers la gauche
	if ralenti > 0:
		ralenti = ralenti - delta
		distance = distance + (vitesse * 0.5) * delta
	else:
		distance = distance + vitesse * delta

	$Monde.position.x = 0 - distance

	# 4) Collisions avec les obstacles
	verifier_obstacles()

	# 5) Chrono et victoire
	temps_restant = temps_restant - delta
	if distance >= distance_totale:
		if not deja_gagne:
			deja_gagne = true
			Sons.jouer("porte")
			terminer(true, 100)
	elif temps_restant <= 0:
		temps_restant = 0
		terminer(false, 0)


func verifier_obstacles():
	for obs in $Monde/Obstacle.get_children():
		if obs in obstacles_touches:
			continue

		var obs_x = $Monde.position.x + obs.position.x
		var obs_y = $Monde.position.y + obs.position.y

		var diff_x = obs_x - $Galand.position.x
		var diff_y = obs_y - $Galand.position.y

		if diff_x > -25 and diff_x < 25 and diff_y > -20 and diff_y < 20:
			obstacles_touches.append(obs)
			obs.visible = false
			ralenti = duree_ralentissement
			if perdre_vie():
				terminer(false, 0)
				return


# --- Jauge médiévale temporaire (à remplacer plus tard par une image) ---
func _dessiner_hud(ci: CanvasItem):
	var ratio = distance / distance_totale
	if ratio > 1.0:
		ratio = 1.0
	if ratio < 0.0:
		ratio = 0.0

	var x = 430.0
	var y = 14.0
	var largeur = 170.0
	var hauteur = 14.0

	# Texte avec ombre
	ci.draw_string(ThemeDB.fallback_font, Vector2(x + 1, y - 2), "TENIR BON !", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0, 0, 0, 0.9))
	ci.draw_string(ThemeDB.fallback_font, Vector2(x, y - 3), "TENIR BON !", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("e8c25a"))

	# Cadre en pierre sombre + bordure dorée
	ci.draw_rect(Rect2(x - 3, y - 3, largeur + 6, hauteur + 6), Color("1a171c"))
	ci.draw_rect(Rect2(x - 2, y - 2, largeur + 4, hauteur + 4), Color("5c4a2e"))
	ci.draw_rect(Rect2(x, y, largeur, hauteur), Color("0e0c10"))

	# Remplissage doré avec reflet clair
	var largeur_remplie = largeur * ratio
	if largeur_remplie > 0:
		ci.draw_rect(Rect2(x, y, largeur_remplie, hauteur), Color("b8892d"))
		ci.draw_rect(Rect2(x, y + 2, largeur_remplie, 4), Color("e8c25a"))
		ci.draw_rect(Rect2(x, y, largeur_remplie, 2), Color("fff0b3"))

	# Graduations médiévales (petits traits sombres)
	for i in range(1, 5):
		var gx = x + (largeur / 5.0) * i
		ci.draw_rect(Rect2(gx, y, 1, hauteur), Color(0, 0, 0, 0.45))

	# Ornements en losange aux deux bouts
	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(x - 5, y + hauteur / 2.0),
		Vector2(x - 1, y - 2),
		Vector2(x + 3, y + hauteur / 2.0),
		Vector2(x - 1, y + hauteur + 2)
	]), Color("c9a23c"))

	ci.draw_colored_polygon(PackedVector2Array([
		Vector2(x + largeur + 5, y + hauteur / 2.0),
		Vector2(x + largeur + 1, y - 2),
		Vector2(x + largeur - 3, y + hauteur / 2.0),
		Vector2(x + largeur + 1, y + hauteur + 2)
	]), Color("c9a23c"))

	# Petit texte d'aide en bas
	ci.draw_string(ThemeDB.fallback_font, Vector2(0, 350), "Haut / Bas (ou Z / S) : changer de voie", HORIZONTAL_ALIGNMENT_CENTER, 640, 9, Color(1, 1, 1, 0.55))
