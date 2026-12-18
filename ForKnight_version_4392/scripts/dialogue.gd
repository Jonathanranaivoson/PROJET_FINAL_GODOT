extends CanvasLayer
## Boîte de dialogue globale (autoload « Dialogue »).


signal dialogue_fini

const FICHIER := "res://dialogues/dialogues.json"
const PORTRAITS := {
	"Galand": preload("res://assets/Dialogue icon/perso_principale.png"),
	"Le père": preload("res://assets/Dialogue icon/Papa_boulanger.png"),
	"Frère Aubin": preload("res://assets/Dialogue icon/instructeur_mj1.png"),
	"Dame Ysandre": preload("res://assets/Dialogue icon/instructrice_mj2.png"),
	"Chambellan Aldric": preload("res://assets/Dialogue icon/instructeur_roi.png"),
	"Le Faux Roi": preload("res://assets/Dialogue icon/faux_roi.png"),
	"Le Sorcier": preload("res://assets/Dialogue icon/faux_roi.png"),
	"Le vrai roi": preload("res://assets/Dialogue icon/vrai_roi.png"),
}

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
var _portrait_gauche: TextureRect
var _portrait_droite: TextureRect
var _espace_gauche: Control
var _espace_droite: Control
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
	_mettre_a_jour_portrait(nom)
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


func _mettre_a_jour_portrait(nom: String) -> void:
	var portrait: Texture2D = PORTRAITS.get(nom)
	_portrait_gauche.texture = portrait if nom == "Galand" else null
	_portrait_gauche.visible = nom == "Galand" and portrait != null
	_espace_gauche.visible = _portrait_gauche.visible
	_portrait_droite.texture = portrait if nom != "Galand" else null
	_portrait_droite.visible = nom != "Galand" and portrait != null
	_espace_droite.visible = _portrait_droite.visible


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
	_panneau.offset_top = -112
	_panneau.offset_bottom = -10
	_panneau.grow_vertical = Control.GROW_DIRECTION_BEGIN

	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 3)
	_panneau.add_child(boite)

	var ligne := HBoxContainer.new()
	ligne.add_theme_constant_override("separation", 8)
	boite.add_child(ligne)

	_espace_gauche = _creer_espace_portrait()
	ligne.add_child(_espace_gauche)

	var texte_boite := VBoxContainer.new()
	texte_boite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	texte_boite.add_theme_constant_override("separation", 3)
	ligne.add_child(texte_boite)

	_label_nom = Label.new()
	_label_nom.add_theme_font_size_override("font_size", 11)
	_label_nom.add_theme_color_override("font_color", Color("e8c25a"))
	texte_boite.add_child(_label_nom)

	_label_texte = Label.new()
	_label_texte.add_theme_font_size_override("font_size", 12)
	_label_texte.add_theme_color_override("font_color", Color.WHITE)
	_label_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_label_texte.custom_minimum_size = Vector2(0, 34)
	texte_boite.add_child(_label_texte)

	_espace_droite = _creer_espace_portrait()
	ligne.add_child(_espace_droite)

	var aide := Label.new()
	aide.text = "E / Entrée"
	aide.add_theme_font_size_override("font_size", 9)
	aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
	aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boite.add_child(aide)

	_portrait_gauche = _creer_portrait(true)
	_portrait_droite = _creer_portrait(false)


func _creer_espace_portrait() -> Control:
	var espace := Control.new()
	espace.custom_minimum_size = Vector2(180, 0)
	espace.visible = false
	return espace


func _creer_portrait(a_gauche: bool) -> TextureRect:
	var portrait := TextureRect.new()
	portrait.set_anchors_and_offsets_preset(
		Control.PRESET_BOTTOM_LEFT if a_gauche else Control.PRESET_BOTTOM_RIGHT
	)
	portrait.offset_left = 12 if a_gauche else -192
	portrait.offset_right = 192 if a_gauche else -12
	portrait.offset_top = -200
	portrait.offset_bottom = 0
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.z_index = 1
	portrait.visible = false
	add_child(portrait)
	return portrait
