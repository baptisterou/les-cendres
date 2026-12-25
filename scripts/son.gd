class_name Son
extends Node
## Bruitages et musiques (synthétisés par tools/gen_sons.py).

const MATIERES := ["pierre", "bois", "metal", "glace", "gomme", "neige"]

var volume_sons := 1.0
var volume_musique := 0.8
var _flux := {}
var _voix: Array = []
var _pistes: Array = []
var _vent: AudioStreamPlayer
var _racle: AudioStreamPlayer
var _piste := 0
var piste := -1               # musique du monde, sinon elle suit l'altitude
var _dernier := {}


func _ready() -> void:
	for f in ["pierre", "bois", "metal", "glace", "gomme", "neige", "corps", "zone", "clic", "vague", "fin", "bond", "bulle", "pique", "lanterne"]:
		_flux[f] = load("res://assets/sfx/%s.wav" % f)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voix.append(p)
	for f in ["plage", "hauteurs", "ciel", "recif", "foret", "ville", "volcan"]:
		var p := AudioStreamPlayer.new()
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % f)
		s.loop = true
		p.stream = s
		p.volume_db = -60.0
		add_child(p)
		_pistes.append(p)
	_vent = _boucle("vent")
	_racle = _boucle("racle")


func _boucle(f: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s: AudioStreamWAV = load("res://assets/sfx/%s.wav" % f)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.volume_db = -60.0
	add_child(p)
	p.play()
	return p


func jouer(f: String, vol := 1.0, hauteur := 1.0, delai_min := 0.05) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	if volume_sons <= 0.01 or t - _dernier.get(f, -9.0) < delai_min:
		return
	_dernier[f] = t
	for p in _voix:
		if not p.playing:
			p.stream = _flux[f]
			p.volume_db = linear_to_db(clampf(vol, 0.02, 1.2) * volume_sons)
			p.pitch_scale = hauteur
			p.play()
			return


func ambiance(alt: float, vitesse: float, racle: float, dt: float) -> void:
	var v := clampf(0.07 + alt * 0.0012 + vitesse * vitesse * 0.0018, 0.0, 0.7) * volume_sons
	_vent.volume_db = linear_to_db(maxf(v, 0.001))
	_vent.pitch_scale = 0.8 + clampf(vitesse * 0.025, 0.0, 0.6)
	var r := clampf(racle * 0.08, 0.0, 0.4) * volume_sons
	_racle.volume_db = linear_to_db(maxf(lerpf(db_to_linear(_racle.volume_db), r, 0.35), 0.001))
	_piste = piste if piste >= 0 else (0 if alt < 36.0 else (1 if alt < 86.0 else 2))
	for i in _pistes.size():
		var p: AudioStreamPlayer = _pistes[i]
		var cible := 0.55 * volume_musique if i == _piste else 0.0
		var x := move_toward(db_to_linear(p.volume_db), cible, dt * 0.25)
		p.volume_db = linear_to_db(maxf(x, 0.001))
		if x > 0.002 and not p.playing:
			p.play()
		elif x <= 0.0011 and p.playing and i != _piste:
			p.stop()
