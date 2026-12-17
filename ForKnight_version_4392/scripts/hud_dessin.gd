extends Control
## Petit Control qui délègue son dessin à une fonction (utilisé par l'interface des mini-jeux).

var dessiner: Callable


func _draw() -> void:
	if dessiner.is_valid():
		dessiner.call(self)
