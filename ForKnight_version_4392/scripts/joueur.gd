class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus) : Galand.
## Déplacement : flèches ou ZQSD. Interaction : E ou Entrée.
## Remplacer le dessin (_draw) par un AnimatedSprite2D pour habiller le personnage.

@export var vitesse := 95.0


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


func _physics_process(_delta: float) -> void:
	if Dialogue.actif or Transition.occupe:
		velocity = Vector2.ZERO
	else:
		velocity = Input.get_vector("gauche", "droite", "haut", "bas") * vitesse
	move_and_slide()


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe:
		return
	if event.is_action_pressed("interagir"):
		var zone: Area2D = $ZoneInteraction
		for cible in zone.get_overlapping_areas():
			if cible.has_method("interagir"):
				get_viewport().set_input_as_handled()
				cible.interagir()
				return


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)


func _draw() -> void:
	draw_rect(Rect2(-5, -4, 10, 12), Color("3a6ea5"))
	draw_circle(Vector2(0, -8), 5, Color("f1c27d"))
	draw_rect(Rect2(-5, -13, 10, 3), Color("6b3e1f"))
