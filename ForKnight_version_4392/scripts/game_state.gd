extends Node
## État global du jeu (autoload « GameState ») : machine à états, drapeaux, sauvegarde, touches.
##
## MACHINE À ÉTATS (linéaire) :
##   Intro -> [Carte] Forêt (MJ1) -> [Carte] Donjon (MJ2) -> [Carte] Salle du trône (MJ3)
##   -> Épilogue -> Fin
## La Carte est le pivot : on y revient après chaque épreuve réussie ; seul le lieu de
## l'étape courante est ouvert, les autres sont verrouillés (ou déjà réussis).
## L'étape courante se déduit des drapeaux (voir etape_actuelle) : la sauvegarde ne
## stocke donc que les drapeaux et « Continuer » reprend toujours au bon endroit.

signal drapeau_pose(nom: String)
signal objet_ajoute(nom: String)

const SAUVEGARDE := "user://for_knight_sauvegarde.json"

## Drapeaux officiels du contrat technique (fichier 07).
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
## Carte du royaume : écran-pivot entre les trois épreuves (exigence du brief).
const SCENE_CARTE := "res://scenes/Carte.tscn"

## Drapeaux : informations vrai/faux (les 9 du contrat + quelques drapeaux internes).
var drapeaux: Dictionary = {}
## Objets collectés (utilisé par l'effet « donne_objet » des dialogues).
var inventaire: Array[String] = []
## Meilleurs scores : nom -> int
var scores: Dictionary = {}

## Dialogues déjà joués pendant cette session (non sauvegardé : sert à ne pas
## rejouer les consignes d'un instructeur à chaque relance d'un mini-jeu).
var dialogues_vus: Dictionary = {}

## Repère (Marker2D) où le joueur apparaît dans la prochaine scène.
var point_arrivee := ""


func _ready() -> void:
	_creer_actions()


# --- Drapeaux ---------------------------------------------------------------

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


# --- Machine à états --------------------------------------------------------

## Étape à jouer maintenant, déduite des drapeaux.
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


## Va à l'étape courante (appelée après chaque étape terminée, et par « Continuer »).
## Quand la prochaine étape est une épreuve (Forêt, Donjon, Salle du trône), on passe
## par la Carte : c'est elle qui lance l'épreuve quand le joueur s'y rend.
func aller_etape_actuelle() -> void:
	if etape_actuelle() in [Etape.FORET, Etape.DONJON, Etape.TRONE]:
		Transition.aller_vers(SCENE_CARTE)
	else:
		Transition.aller_vers(scene_etape_actuelle())


## Lance directement l'épreuve courante (appelée par la Carte).
func aller_epreuve() -> void:
	Transition.aller_vers(scene_etape_actuelle())


func nom_etape(e: Etape) -> String:
	return ["Intro", "Forêt", "Donjon", "Salle du trône", "Épilogue", "Fin"][e]


## Appelée à la réussite d'un mini-jeu (1, 2 ou 3) : pose les drapeaux du contrat
## et déclenche la sauvegarde automatique.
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


# --- Sauvegarde automatique -------------------------------------------------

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


## Touches du contrat : flèches + ZQSD (touches physiques : valable en AZERTY et
## QWERTY), E ou Entrée pour interagir et valider un dialogue, Échap pour quitter
## vers l'écran titre.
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
