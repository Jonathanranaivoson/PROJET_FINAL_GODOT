extends Node
signal drapeau_pose(nom: String)
signal objet_ajoute(nom: String)

const SAUVEGARDE := "user://for_knight_sauvegarde.json"
const DRAPEAUX_CONTRAT := [
	"intro_faite", "mj1_reussi", "artefact_1", "mj2_reussi", "artefact_2",
	"mj3_termine", "artefact_3", "twist_decouvert", "chevalier_nomme",
]

enum Etape { INTRO, FORET, DONJON, TRONE, EPILOGUE, FIN }

const SCENES := {
	Etape.INTRO: "res://scenes/Intro.tscn",
	Etape.FORET: "res://scenes/MJ1_Foret.tscn",
	Etape.DONJON: "res://scenes/MJ2_Donjon.tscn",
	Etape.TRONE: "res://scenes/MJ3_Trone.tscn",
	Etape.EPILOGUE: "res://scenes/Epilogue.tscn",
	Etape.FIN: "res://scenes/Epilogue.tscn",
}

const SCENE_TITRE := "res://scenes/Main.tscn"
const SCENE_CARTE := "res://scenes/Carte.tscn"

var drapeaux: Dictionary = {}
var inventaire: Array[String] = []
var scores: Dictionary = {}
var dialogues_vus: Dictionary = {}
var point_arrivee := ""

func _ready() -> void:
	_creer_actions()

func poser_drapeau(nom: String, valeur: bool = true) -> void:
	drapeaux[nom] = valeur
	drapeau_pose.emit(nom)

func a_drapeau(nom: String) -> bool:
	return drapeaux.get(nom, false)

func ajouter_objet(nom: String) -> void:
	if nom in inventaire:
		return
	inventaire.append(nom)
	objet_ajoute.emit(nom)

func a_objet(nom: String) -> bool:
	return nom in inventaire

func etape_actuelle() -> Etape:
	if a_drapeau("chevalier_nomme"):
		return Etape.FIN
	if a_drapeau("mj3_termine") and a_drapeau("twist_decouvert"):
		return Etape.EPILOGUE
	if a_drapeau("mj2_reussi") and a_drapeau("artefact_2"):
		return Etape.TRONE
	if a_drapeau("mj1_reussi") and a_drapeau("artefact_1"):
		return Etape.DONJON
	if a_drapeau("intro_faite"):
		return Etape.FORET
	return Etape.INTRO


func scene_etape_actuelle() -> String:
	return SCENES[etape_actuelle()]

func aller_etape_actuelle() -> void:
	if etape_actuelle() in [Etape.FORET, Etape.DONJON, Etape.TRONE]:
		Transition.aller_vers(SCENE_CARTE)
	else:
		Transition.aller_vers(scene_etape_actuelle())

func aller_epreuve() -> void:
	Transition.aller_vers(scene_etape_actuelle())

func nom_etape(e: Etape) -> String:
	return ["Intro", "Forêt", "Donjon", "Salle du trône", "Épilogue", "Fin"][e]

func valider_mj(numero: int, score: int = 0) -> void:
	match numero:
		1:
			poser_drapeau("mj1_reussi")
			poser_drapeau("artefact_1")
		2:
			poser_drapeau("mj2_reussi")
			poser_drapeau("artefact_2")
		3:
			poser_drapeau("mj3_termine")
			poser_drapeau("artefact_3")
			poser_drapeau("twist_decouvert")
	scores["mj%d" % numero] = maxi(score, int(scores.get("mj%d" % numero, 0)))
	sauvegarder()

func sauvegarder() -> void:
	var donnees := {
		"version": 2,
		"drapeaux": drapeaux,
		"inventaire": inventaire,
		"scores": scores,
	}
	var fichier := FileAccess.open(SAUVEGARDE, FileAccess.WRITE)
	if fichier == null:
		push_warning("Sauvegarde impossible : " + str(FileAccess.get_open_error()))
		return
	fichier.store_string(JSON.stringify(donnees))

func a_sauvegarde() -> bool:
	return FileAccess.file_exists(SAUVEGARDE)

func charger() -> bool:
	if not a_sauvegarde():
		return false
	var fichier := FileAccess.open(SAUVEGARDE, FileAccess.READ)
	if fichier == null:
		return false
	var donnees = JSON.parse_string(fichier.get_as_text())
	if not (donnees is Dictionary):
		return false
	reinitialiser()
	var d: Dictionary = donnees.get("drapeaux", {})
	for cle in d:
		drapeaux[str(cle)] = bool(d[cle])
	for objet in donnees.get("inventaire", []):
		inventaire.append(str(objet))
	var s: Dictionary = donnees.get("scores", {})
	for cle in s:
		scores[str(cle)] = int(s[cle])
	return true


func supprimer_sauvegarde() -> void:
	if a_sauvegarde():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAUVEGARDE))

func nouvelle_partie() -> void:
	reinitialiser()
	supprimer_sauvegarde()
	aller_etape_actuelle()

func continuer() -> bool:
	if not charger():
		return false
	aller_etape_actuelle()
	return true

func reinitialiser() -> void:
	drapeaux.clear()
	inventaire.clear()
	scores.clear()
	dialogues_vus.clear()
	point_arrivee = ""

func _creer_actions() -> void:
	var touches := {
		"haut": [KEY_UP, KEY_W],
		"bas": [KEY_DOWN, KEY_S],
		"gauche": [KEY_LEFT, KEY_A],
		"droite": [KEY_RIGHT, KEY_D],
		"interagir": [KEY_E, KEY_ENTER, KEY_KP_ENTER],
		"pause": [KEY_ESCAPE],
	}
	for action in touches:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for code in touches[action]:
			var evenement := InputEventKey.new()
			evenement.physical_keycode = code as Key
			InputMap.action_add_event(action, evenement)
