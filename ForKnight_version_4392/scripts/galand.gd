class_name Galand
extends AnimatedSprite2D
## Galand en images (scène galand.tscn). Les animations se modifient dans l'éditeur :
## sélectionner le noeud, puis panneau « SpriteFrames » en bas.
##   run_right (profil), run_front (de face), run_back (de dos)

## Image utilisée à l'arrêt, dans chaque animation.
@export var image_repos := 5


## vitesse : sens de marche (choisit l'animation). toujours_courir : court même sur place (couloir).
func animer(vitesse: Vector2, toujours_courir := false) -> void:
	var nom := animation
	if vitesse.length() > 8.0:
		if absf(vitesse.x) >= absf(vitesse.y):
			nom = &"run_right"
			flip_h = vitesse.x < 0.0
		else:
			nom = &"run_front" if vitesse.y > 0.0 else &"run_back"
			flip_h = false
	elif toujours_courir:
		nom = &"run_right"
		flip_h = false
	else:
		pause()
		frame = image_repos
		return
	if animation != nom or not is_playing():
		play(nom)
