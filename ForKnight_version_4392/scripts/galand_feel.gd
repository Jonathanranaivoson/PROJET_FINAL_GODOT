class_name GalandFeel
extends RefCounted
var pieds := Vector2(0, 9)
const RAIDEUR := 600.0
const AMORTI := 26.0
const VITESSE_MAX_EFFET := 700.0
const ETIREMENT_MAX := 0.28
const INCLINAISON_MAX := 0.24
const DUREE_POUSSIERE := 0.35

var intensite := 1.0
var _etirement := 0.0            
var _v_etirement := 0.0
var _angle := 0.0
var _v_angle := 0.0
var _decalage := Vector2.ZERO    
var _v_decalage := Vector2.ZERO
var _phase := 0.0               
var _allure := 0.0               
var _grains: Array[Dictionary] = []

func maj(delta: float, vitesse: Vector2, allure: float, defilement := 0.0, angle_cible := INF) -> void:
	var dt := minf(delta, 1.0 / 30.0)
	var force := clampf(absf(vitesse.y) / VITESSE_MAX_EFFET, 0.0, 1.0)
	if is_inf(angle_cible):
		angle_cible = signf(vitesse.y) * force * INCLINAISON_MAX
	_v_etirement += ((force * ETIREMENT_MAX - _etirement) * RAIDEUR - _v_etirement * AMORTI) * dt
	_etirement = clampf(_etirement + _v_etirement * dt, -0.35, 0.4)
	_v_angle += ((angle_cible - _angle) * RAIDEUR - _v_angle * AMORTI) * dt
	_angle += _v_angle * dt
	_v_decalage += (-_decalage * RAIDEUR - _v_decalage * AMORTI) * dt
	_decalage += _v_decalage * dt
	_allure = move_toward(_allure, allure, delta * 8.0)
	_phase = fmod(_phase + delta * 13.0, TAU)
	for g in _grains:
		g["t"] += delta
		g["p"] += (g["v"] - Vector2(defilement, 0.0)) * delta
	_grains = _grains.filter(func(g): return g["t"] < DUREE_POUSSIERE)

func arriver() -> void:
	_v_etirement = -8.0

func rebondir(direction: Vector2) -> void:
	_v_decalage = direction * 300.0
	_v_etirement = -4.0


func encaisser(direction: Vector2) -> void:
	_v_decalage = direction * 520.0
	_v_etirement = -9.0

func poussiere(position: Vector2, direction: Vector2, nombre := 5) -> void:
	if intensite <= 0.0:
		return
	for i in nombre:
		_grains.append({"p": position + pieds + Vector2(randf_range(-5, 5), randf_range(-2, 1)),
				"v": direction * randf_range(15, 45) + Vector2(randf_range(-18, 18), randf_range(-10, 6)),
				"r": randf_range(1.5, 3.2), "t": 0.0})


func transformation(position: Vector2) -> Transform2D:
	var e := 1.0 + _etirement * intensite
	var saut := absf(sin(_phase)) * 2.0 * _allure * intensite
	var t := Transform2D(_angle * intensite, Vector2(1.0 / e, e), 0.0,
			position + pieds + _decalage * intensite - Vector2(0, saut))
	return t.translated_local(-pieds)


func dessiner_poussiere(ci: CanvasItem, origine := Vector2.ZERO) -> void:
	for g in _grains:
		var reste := 1.0 - float(g["t"]) / DUREE_POUSSIERE
		ci.draw_circle(g["p"] - origine, float(g["r"]) * (0.4 + 0.6 * reste), Color(0.85, 0.8, 0.68, 0.55 * reste))
