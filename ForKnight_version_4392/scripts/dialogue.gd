extends CanvasLayer
## Boîte de dialogue globale (autoload « Dialogue »).
##
## Usage :
##   await Dialogue.jouer("intro_pere")           # lit res://dialogues/dialogues.json
##   await Dialogue.dire("Nom", "Une réplique")   # réplique rapide, sans fichier
##
## Format d'un dialogue dans dialogues.json :
##   "identifiant": {
##       "nom": "Orateur par défaut",
##       "lignes": ["Une réplique", {"nom": "Autre orateur", "texte": "Une autre réplique"}],
##       "pose_drapeau": "nom_du_drapeau",      (facultatif)
##       "donne_objet": "Nom de l'objet",       (facultatif)
##       "sauvegarde": true                     (facultatif : sauvegarde à la fin)
##   }
## Les identifiants n'ont ni accent ni espace. Touche de validation : E ou Entrée.

signal dialogue_fini

const FICHIER := "res://dialogues/dialogues.json"

## Vrai pendant qu'un dialogue est affiché : le joueur ne peut pas bouger.
var actif := false
## Pour les tests automatiques : passe les répliques sans appui de touche.
var auto_avance := false

var _donnees: Dictionary = {}
var _lignes: Array = []
var _index := 0
var _effets: Dictionary = {}
var _nom_defaut := ""
var _panneau: PanelContainer
var _label_nom: Label
var _label_texte: Label
var _tween: Tween


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_charger()
	_construire()
	_panneau.visible = false


func existe(id: String) -> bool:
	return _donnees.has(id)


func nombre_de_dialogues() -> int:
	return _donnees.size()


## Nombre total de répliques dans le fichier (le brief demande environ 60 lignes).
func nombre_de_lignes() -> int:
	var n := 0
	for id in _donnees:
		n += (_donnees[id].get("lignes", []) as Array).size()
	return n


func jouer(id: String) -> void:
	if not _donnees.has(id):
		push_warning("Dialogue introuvable : " + id)
		return
	var d: Dictionary = _donnees[id]
	await _jouer_donnees(d.get("nom", ""), d.get("lignes", []), d)


func dire(nom: String, texte: String) -> void:
	await _jouer_donnees(nom, [texte], {})


func _jouer_donnees(nom: String, lignes: Array, effets: Dictionary) -> void:
	if actif or lignes.is_empty():
		return
	actif = true
	_lignes = lignes
	_effets = effets
	_index = 0
	_nom_defaut = nom
	_panneau.visible = true
	_afficher_ligne()
	await dialogue_fini


func _afficher_ligne() -> void:
	var ligne = _lignes[_index]
	var nom := _nom_defaut
	var texte := ""
	if ligne is Dictionary:
		nom = str(ligne.get("nom", nom))
		texte = str(ligne.get("texte", ""))
	else:
		texte = str(ligne)
	_label_nom.text = nom
	_label_nom.visible = nom != ""
	_label_texte.text = texte
	_label_texte.visible_ratio = 0.0
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_label_texte, "visible_ratio", 1.0, maxf(0.2, texte.length() * 0.02))
	if auto_avance:
		_tween.kill()
		_label_texte.visible_ratio = 1.0
		_avancer_apres_delai()


func _avancer_apres_delai() -> void:
	await get_tree().create_timer(0.05).timeout
	if actif:
		_suivante()


func _input(event: InputEvent) -> void:
	if not actif:
		return
	if event.is_action_pressed("interagir"):
		get_viewport().set_input_as_handled()
		if _label_texte.visible_ratio < 1.0:
			_tween.kill()
			_label_texte.visible_ratio = 1.0
		else:
			_suivante()


func _suivante() -> void:
	_index += 1
	if _index >= _lignes.size():
		_terminer()
	else:
		_afficher_ligne()


func _terminer() -> void:
	_panneau.visible = false
	actif = false
	# Effets facultatifs décrits dans le fichier JSON.
	if _effets.has("pose_drapeau"):
		GameState.poser_drapeau(str(_effets["pose_drapeau"]))
	if _effets.has("donne_objet"):
		GameState.ajouter_objet(str(_effets["donne_objet"]))
	if _effets.get("sauvegarde", false):
		GameState.sauvegarder()
	dialogue_fini.emit()


func _charger() -> void:
	if not FileAccess.file_exists(FICHIER):
		push_warning("Fichier de dialogues introuvable : " + FICHIER)
		return
	var fichier := FileAccess.open(FICHIER, FileAccess.READ)
	var resultat = JSON.parse_string(fichier.get_as_text())
	if resultat is Dictionary:
		_donnees = resultat
	else:
		push_error("dialogues.json est invalide : vérifiez les virgules et les guillemets.")


func _construire() -> void:
	_panneau = PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.06, 0.13, 0.94)
	style.border_color = Color("c9a23c")
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.set_content_margin_all(8)
	_panneau.add_theme_stylebox_override("panel", style)
	add_child(_panneau)
	_panneau.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_panneau.offset_left = 14
	_panneau.offset_right = -14
	_panneau.offset_top = -92
	_panneau.offset_bottom = -10
	_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 3)
	_panneau.add_child(boite)

	_label_nom = Label.new()
	_label_nom.add_theme_font_size_override("font_size", 11)
	_label_nom.add_theme_color_override("font_color", Color("e8c25a"))
	boite.add_child(_label_nom)

	_label_texte = Label.new()
	_label_texte.add_theme_font_size_override("font_size", 12)
	_label_texte.add_theme_color_override("font_color", Color.WHITE)
	_label_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_texte.custom_minimum_size = Vector2(590, 34)
	boite.add_child(_label_texte)

	var aide := Label.new()
	aide.text = "E / Entrée"
	aide.add_theme_font_size_override("font_size", 9)
	aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boite.add_child(aide)
