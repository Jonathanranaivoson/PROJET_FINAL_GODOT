extends Node
## Sons et musiques (autoload « Sons »). Point d'accroche pour les assets de Youssi :
## déposer un fichier dans res://assets/audio/ (ex. degat.ogg, absorption.wav,
## musique_foret.ogg) suffit : le jeu le jouera sans autre modification.
##   Sons.jouer("degat")           effet sonore
##   Sons.jouer("tic", 1.2)        idem, plus aigu (1.0 = normal)
##   Sons.musique("musique_foret") musique en boucle ("" = silence)
## Un nom sans fichier correspondant est simplement ignoré.

## Volume des musiques (dB). 0 = aussi fort que les effets ; -80 = silence.
const VOLUME_MUSIQUE := -9.0
const DUREE_FONDU := 0.8
const EXTENSIONS := ["ogg", "wav", "mp3"]

var _lecteurs: Array[AudioStreamPlayer] = []
var _musique: AudioStreamPlayer
var _ancienne: AudioStreamPlayer   # piste précédente, pendant le fondu enchaîné
var _fondu: Tween
var _piste := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 6:
		var l := AudioStreamPlayer.new()
		add_child(l)
		_lecteurs.append(l)
	_musique = AudioStreamPlayer.new()
	add_child(_musique)
	_ancienne = AudioStreamPlayer.new()
	add_child(_ancienne)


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


## Change de musique avec un fondu enchaîné. La même piste demandée deux fois continue
## sans coupure (par exemple quand une épreuve est relancée après un échec).
func musique(nom: String) -> void:
	if nom == _piste:
		return
	_piste = nom
	if _fondu:
		_fondu.kill()
	_ancienne.stop()
	var ancien := _musique
	_musique = _ancienne
	_ancienne = ancien
	var flux: AudioStream = _flux(nom) if nom != "" else null
	_fondu = create_tween().set_parallel()
	if _ancienne.playing:
		_fondu.tween_property(_ancienne, "volume_db", -50.0, DUREE_FONDU)
	else:
		_fondu.tween_interval(DUREE_FONDU)
	if flux != null:
		if flux is AudioStreamOggVorbis or flux is AudioStreamMP3:
			flux.loop = true
		elif flux is AudioStreamWAV:
			flux.loop_mode = AudioStreamWAV.LOOP_FORWARD
			flux.loop_end = int(flux.get_length() * flux.mix_rate)
		_musique.stream = flux
		_musique.volume_db = -30.0
		_musique.play()
		_fondu.tween_property(_musique, "volume_db", VOLUME_MUSIQUE, DUREE_FONDU * 0.6)
	_fondu.chain().tween_callback(_ancienne.stop)


## Baisse la musique un instant, pour laisser entendre un son important (réussite, échec).
func attenuer(duree := 1.2) -> void:
	if not _musique.playing:
		return
	if _fondu:
		_fondu.kill()
	_ancienne.stop()
	_fondu = create_tween()
	_fondu.tween_property(_musique, "volume_db", VOLUME_MUSIQUE - 10.0, 0.12)
	_fondu.tween_interval(duree)
	_fondu.tween_property(_musique, "volume_db", VOLUME_MUSIQUE, 0.5)
