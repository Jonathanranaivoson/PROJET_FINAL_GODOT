extends Node
## Sons et musiques (autoload « Sons »). Point d'accroche pour les assets de Youssi :
## déposer un fichier dans res://assets/audio/ (ex. degat.ogg, absorption.wav,
## musique_foret.ogg) suffit : le jeu le jouera sans autre modification.
##   Sons.jouer("degat")           effet sonore
##   Sons.jouer("tic", 1.2)        idem, plus aigu (1.0 = normal)
##   Sons.musique("musique_foret") musique en boucle ("" = silence)
## Un nom sans fichier correspondant est simplement ignoré.

const EXTENSIONS := ["ogg", "wav", "mp3"]

var _lecteurs: Array[AudioStreamPlayer] = []
var _musique: AudioStreamPlayer
var _piste := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var l := AudioStreamPlayer.new()
		add_child(l)
		_lecteurs.append(l)
	_musique = AudioStreamPlayer.new()
	add_child(_musique)


func _flux(nom: String) -> AudioStream:
	for ext in EXTENSIONS:
		var chemin := "res://assets/audio/%s.%s" % [nom, ext]
		if ResourceLoader.exists(chemin):
			return load(chemin)
	return null


func jouer(nom: String, hauteur := 1.0) -> void:
	var flux := _flux(nom)
	if flux == null:
		return
	for l in _lecteurs:
		if not l.playing:
			l.stream = flux
			l.pitch_scale = hauteur
			l.play()
			return


func musique(nom: String) -> void:
	if nom == _piste:
		return
	_piste = nom
	_musique.stop()
	if nom == "":
		return
	var flux := _flux(nom)
	if flux == null:
		return
	if flux is AudioStreamOggVorbis:
		flux.loop = true
	elif flux is AudioStreamWAV:
		flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_musique.stream = flux
	_musique.play()
