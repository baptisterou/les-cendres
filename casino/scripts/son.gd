class_name Son
extends Node
## Bruitages, rumeur de la salle et jazz (tout est synthétisé par tools/gen_sons.py).

const NOMS := ["clic", "jetons", "slot", "roulette", "carte", "poser", "vendre", "succes", "etoile", "alerte", "erreur", "jackpot", "ouverture", "panne", "repare"]
const VOLUMES := {"clic": 0.5, "jetons": 0.35, "slot": 0.22, "roulette": 0.3, "carte": 0.3, "etoile": 0.9, "panne": 0.5, "repare": 0.5, "alerte": 0.5}
var volume_sons := 1.0
var volume_musique := 0.7
var _flux := {}
var _voix: Array = []
var _pistes: Array = []
var _rumeur: AudioStreamPlayer
var _dernier := {}
var foule := 0.0
var piste := 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for f in NOMS:
		_flux[f] = load("res://assets/sfx/%s.wav" % f)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voix.append(p)
	for f in ["minuit", "velours", "flambeurs"]:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % f)
		s.loop = true
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		_pistes.append(p)
	_rumeur = AudioStreamPlayer.new()
	var r: AudioStreamWAV = load("res://assets/sfx/rumeur.wav")
	r.loop_mode = AudioStreamWAV.LOOP_FORWARD
	r.loop_end = int(r.get_length() * r.mix_rate)
	_rumeur.stream = r
	_rumeur.volume_db = -60.0
	add_child(_rumeur)
	_rumeur.play()


func jouer(f: String, hauteur := 1.0, delai_min := 0.07) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if volume_sons <= 0.01 or not _flux.has(f) or t - _dernier.get(f, -9.0) < delai_min:
		return
	_dernier[f] = t
	for p in _voix:
		if not p.playing:
			p.stream = _flux[f]
			p.volume_db = linear_to_db(maxf(0.01, VOLUMES.get(f, 0.7) * volume_sons))
			p.pitch_scale = hauteur
			p.play()
			return


func _process(dt: float) -> void:
	var r := foule * 0.5 * volume_sons
	_rumeur.volume_db = linear_to_db(maxf(0.001, move_toward(db_to_linear(_rumeur.volume_db), r, dt * 0.3)))
	for i in 3:
		var p: AudioStreamPlayer = _pistes[i]
		var x := move_toward(db_to_linear(p.volume_db), 0.6 * volume_musique if i == piste else 0.0, dt * 0.3)
		p.volume_db = linear_to_db(maxf(x, 0.001))
		if x > 0.002 and not p.playing:
			p.play()
		elif x <= 0.0011 and p.playing and i != piste:
			p.stop()
