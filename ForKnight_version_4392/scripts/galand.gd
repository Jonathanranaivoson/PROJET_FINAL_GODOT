class_name Galand
extends AnimatedSprite2D
@export var image_repos := 5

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
