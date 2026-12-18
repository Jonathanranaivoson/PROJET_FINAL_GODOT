extends Control
var dessiner: Callable
func _draw() -> void:
	if dessiner.is_valid():
		dessiner.call(self)
