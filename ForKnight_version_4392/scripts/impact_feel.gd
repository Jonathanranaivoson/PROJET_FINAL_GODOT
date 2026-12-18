class_name ImpactFeel
extends RefCounted
## Sensations d'impact (game feel, étape 2) : purement VISUEL, sans effet sur les règles.
##
## Tremblement de l'écran, débris, ondes et flash sur Galand. La classe Minijeu en possède
## une pour la scène (« impact ») et une pour l'interface (« impact_hud »).
##
##   impact.secouer(1.0)                          0 = rien, 1 = coup fort
##   impact.debris(position, [couleurs], nombre)
##   impact.onde(position, couleur, rayon_debut, rayon_fin)
##   impact.flasher(Color.WHITE)                  puis impact.teinte(c) en dessinant Galand
##   impact.dessiner(self)                        dans _draw(), par-dessus Galand

## Décalage maximal de l'écran (pixels).
const AMPLITUDE := 7.0
const DUREE_DEBRIS := 0.55
const DUREE_ONDE := 0.35
const DUREE_TEXTE := 0.6
const DUREE_FLASH := 0.16

## 0 = pas de tremblement (confort / accessibilité), 1 = normal.
var tremblement := 1.0

var _choc := 0.0
var _t := 0.0
var _flash := 0.0
var _couleur_flash := Color.WHITE
var _debris: Array[Dictionary] = []
var _ondes: Array[Dictionary] = []
var _textes: Array[Dictionary] = []


## defilement : vitesse du décor (px/s), pour que les débris restent dans le décor.
func maj(delta: float, defilement := 0.0) -> void:
	_t += delta
	_choc = maxf(0.0, _choc - delta * 2.8)
	_flash = maxf(0.0, _flash - delta)
	for d in _debris:
		d["t"] += delta
		d["v"] += Vector2(0, 420) * delta
		d["p"] += (d["v"] - Vector2(defilement, 0)) * delta
		d["a"] += d["va"] * delta
	_debris = _debris.filter(func(d): return d["t"] < DUREE_DEBRIS)
	for o in _ondes:
		o["t"] += delta
	_ondes = _ondes.filter(func(o): return o["t"] < DUREE_ONDE)
	for x in _textes:
		x["t"] += delta
	_textes = _textes.filter(func(x): return x["t"] < DUREE_TEXTE)


func secouer(force: float) -> void:
	_choc = maxf(_choc, force)


func flasher(couleur: Color) -> void:
	_flash = DUREE_FLASH
	_couleur_flash = couleur


func flash_actif() -> bool:
	return _flash > 0.0


func debris(position: Vector2, couleurs: Array, nombre := 12, vitesse := 150.0) -> void:
	for i in nombre:
		var direction := Vector2.from_angle(randf() * TAU)
		_debris.append({"p": position + direction * randf_range(2, 9),
				"v": direction * randf_range(0.4, 1.0) * vitesse + Vector2(0, -70),
				"a": randf() * TAU, "va": randf_range(-14, 14), "taille": randf_range(2.5, 5.5),
				"c": couleurs[i % couleurs.size()], "t": 0.0})


func onde(position: Vector2, couleur: Color, rayon_debut: float, rayon_fin: float) -> void:
	_ondes.append({"p": position, "c": couleur, "r0": rayon_debut, "r1": rayon_fin, "t": 0.0})


## Petit mot qui monte et s'efface (« Ouf ! »).
func texte(position: Vector2, mot: String, couleur: Color) -> void:
	_textes.append({"p": position, "mot": mot, "c": couleur, "t": 0.0})


## Couleur à utiliser pour dessiner Galand : `c`, ou la couleur du flash juste après un impact.
func teinte(c: Color) -> Color:
	return c.lerp(_couleur_flash, 0.95 * minf(1.0, _flash / DUREE_FLASH * 2.0))


## Même chose pour une image : à donner à « modulate » (plus lumineux que le blanc = flash).
func modulation() -> Color:
	var force := minf(1.0, _flash / DUREE_FLASH * 2.0)
	var vif := Color(_couleur_flash.r * 5.0, _couleur_flash.g * 5.0, _couleur_flash.b * 5.0)
	return Color.WHITE.lerp(vif, force)


## Position et échelle à donner à la scène. Le léger zoom évite de montrer les bords vides.
func transformation_ecran(taille: Vector2) -> Transform2D:
	var a := AMPLITUDE * _choc * _choc * tremblement
	if a < 0.05:
		return Transform2D.IDENTITY
	var zoom := 1.0 + a * 2.0 / minf(taille.x, taille.y)
	var decalage := Vector2(sin(_t * 71.0), sin(_t * 93.0 + 1.7)) * a
	return Transform2D(0.0, Vector2(zoom, zoom), 0.0, taille / 2.0 * (1.0 - zoom) + decalage)


func dessiner(ci: CanvasItem) -> void:
	for d in _debris:
		var reste := 1.0 - float(d["t"]) / DUREE_DEBRIS
		var c: Color = d["c"]
		c.a *= minf(1.0, reste * 2.0)
		var cote: float = d["taille"] * (0.5 + 0.5 * reste)
		ci.draw_set_transform(d["p"], d["a"])
		ci.draw_rect(Rect2(-cote / 2.0, -cote / 2.0, cote, cote), c)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)
	for o in _ondes:
		var k := float(o["t"]) / DUREE_ONDE
		var lisse := 1.0 - (1.0 - k) * (1.0 - k)
		var c: Color = o["c"]
		c.a *= 1.0 - k
		ci.draw_arc(o["p"], lerpf(o["r0"], o["r1"], lisse), 0.0, TAU, 40, c, 1.0 + 4.0 * (1.0 - k))
	for x in _textes:
		var k := float(x["t"]) / DUREE_TEXTE
		var c: Color = x["c"]
		c.a *= minf(1.0, 2.0 - k * 2.0)
		ci.draw_string(ThemeDB.fallback_font, x["p"] + Vector2(-40, -14.0 * k), x["mot"],
				HORIZONTAL_ALIGNMENT_CENTER, 80, 11, c)
