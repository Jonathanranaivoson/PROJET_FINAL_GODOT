class_name Joueur
extends CharacterBody2D
## Personnage contrôlé par le joueur (vue de dessus) : Galand.
## Déplacement : flèches ou ZQSD. Interaction : E ou Entrée.
## Remplacer le dessin (_draw) par un AnimatedSprite2D pour habiller le personnage.

@export var vitesse := 95.0

@export_group("Game feel")
## Durée (s) pour atteindre la pleine vitesse, puis pour s'arrêter. 0 = instantané.
@export_range(0.0, 0.3, 0.01) var duree_acceleration := 0.08
@export_range(0.0, 0.3, 0.01) var duree_freinage := 0.06
## Un appui sur E un peu trop tôt (en arrivant vers un PNJ) reste valable ce temps-là (s).
@export_range(0.0, 0.4, 0.01) var memoire_touche := 0.15
## 0 = aucun effet visuel, 1 = normal, 2 = très cartoon.
@export_range(0.0, 2.0, 0.1) var intensite_feel := 1.0

var _feel := GalandFeel.new()
var _memoire_interagir := 0.0
var _prochain_pas := 0.0


func _ready() -> void:
	add_to_group("joueur")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var zone: Area2D = $ZoneInteraction
	zone.area_entered.connect(_on_zone_area_entered)
	zone.area_exited.connect(_on_zone_area_exited)


func _physics_process(delta: float) -> void:
	if Dialogue.actif or Transition.occupe:
		velocity = Vector2.ZERO
		_memoire_interagir = 0.0
	else:
		var voulue := Input.get_vector("gauche", "droite", "haut", "bas") * vitesse
		velocity = accelerer(velocity, voulue, vitesse, duree_acceleration, duree_freinage, delta)
		if _memoire_interagir > 0.0:
			_memoire_interagir -= delta
			if _essayer_interagir():
				_memoire_interagir = 0.0
	move_and_slide()
	_animer(delta)


## Rapproche la vitesse actuelle de la vitesse voulue (partagé avec la salle du trône).
static func accelerer(actuelle: Vector2, voulue: Vector2, maximum: float, t_accel: float, t_frein: float, delta: float) -> Vector2:
	var duree := t_frein if voulue == Vector2.ZERO else t_accel
	if duree <= 0.0:
		return voulue
	return actuelle.move_toward(voulue, maximum / duree * delta)


func _animer(delta: float) -> void:
	var allure := clampf(velocity.length() / vitesse, 0.0, 1.0)
	_feel.intensite = intensite_feel
	_feel.maj(delta, Vector2.ZERO, allure, 0.0, velocity.x / vitesse * 0.14)
	_prochain_pas -= delta
	if allure > 0.8 and _prochain_pas <= 0.0:
		_prochain_pas = 0.24
		_feel.poussiere(global_position, -velocity.normalized(), 2)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if Dialogue.actif or Transition.occupe:
		return
	if event.is_action_pressed("interagir"):
		if _essayer_interagir():
			get_viewport().set_input_as_handled()
		else:
			_memoire_interagir = memoire_touche


## Interagit avec le premier objet à portée. Faux s'il n'y en a pas.
func _essayer_interagir() -> bool:
	var zone: Area2D = $ZoneInteraction
	for cible in zone.get_overlapping_areas():
		if cible.has_method("interagir"):
			cible.interagir()
			return true
	return false


func _on_zone_area_entered(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(true)


func _on_zone_area_exited(cible: Area2D) -> void:
	if cible.has_method("set_proche"):
		cible.set_proche(false)


func _draw() -> void:
	_feel.dessiner_poussiere(self, global_position)
	draw_set_transform_matrix(_feel.transformation(Vector2.ZERO))
	draw_rect(Rect2(-5, -4, 10, 12), Color("3a6ea5"))
	draw_circle(Vector2(0, -8), 5, Color("f1c27d"))
	draw_rect(Rect2(-5, -13, 10, 3), Color("6b3e1f"))
	draw_set_transform_matrix(Transform2D.IDENTITY)
