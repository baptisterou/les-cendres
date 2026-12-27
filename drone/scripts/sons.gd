class_name Sons
extends Node
## Bruitages, moteurs, ambiance et musique en couches.

var _banque := {}
var _voix: Array[AudioStreamPlayer] = []
var _i := 0
var moteur: AudioStreamPlayer
var sifflet: AudioStreamPlayer
var vent: AudioStreamPlayer
var frole: AudioStreamPlayer
var parasite: AudioStreamPlayer
var traqueur: AudioStreamPlayer
var ambiance: AudioStreamPlayer
var musique: AudioStreamPlayer
var _sync: AudioStreamSynchronized
var niveaux := [0.0, 0.0, 0.0]
var vise := [1.0, 0.0, 0.0]
var _reverb: AudioEffectReverb
var _basse: AudioEffectLowPassFilter
var _prochain := 6.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in ["Musique", "Sons", "Espace"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	AudioServer.set_bus_send(AudioServer.get_bus_index("Espace"), "Sons")
	_reverb = AudioEffectReverb.new()
	_reverb.wet = 0.15; _reverb.dry = 1.0; _reverb.room_size = 0.6; _reverb.damping = 0.5
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Espace"), _reverb)
	_basse = AudioEffectLowPassFilter.new()
	_basse.cutoff_hz = 20000
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Musique"), _basse)
	var lim := AudioEffectHardLimiter.new()
	AudioServer.add_bus_effect(0, lim)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Espace"
		add_child(p)
		_voix.append(p)
	moteur = _boucle("moteur"); sifflet = _boucle("sifflement"); vent = _boucle("vent"); frole = _boucle("frole")
	parasite = _boucle("parasite"); traqueur = _boucle("traqueur")
	ambiance = AudioStreamPlayer.new(); ambiance.bus = "Sons"; add_child(ambiance)
	musique = AudioStreamPlayer.new(); musique.bus = "Musique"; add_child(musique)
	volumes()

func volumes() -> void:
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Musique"), linear_to_db(maxf(0.0001, Carnet.r("musique") * 0.75)))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Sons"), linear_to_db(maxf(0.0001, Carnet.r("sons"))))

func _son(nom: String) -> AudioStream:
	if not _banque.has(nom):
		_banque[nom] = load("res://assets/sfx/%s.wav" % nom)
	return _banque[nom]

func _boucle(nom: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	var s := (_son(nom) as AudioStreamWAV).duplicate() as AudioStreamWAV
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	p.stream = s
	p.volume_db = -80
	p.bus = "Espace"
	add_child(p)
	p.play()
	return p

func joue(nom: String, vol := 1.0, hauteur := 1.0) -> void:
	var p := _voix[_i]
	_i = (_i + 1) % _voix.size()
	p.stream = _son(nom)
	p.volume_db = linear_to_db(maxf(vol, 0.001))
	p.pitch_scale = hauteur
	p.play()

func change_musique(nom: String, amb: String) -> void:
	_sync = AudioStreamSynchronized.new()
	_sync.stream_count = 3
	for i in 3:
		var s: AudioStreamOggVorbis = load("res://assets/music/%s_%d.ogg" % [nom, i + 1])
		s.loop = true
		_sync.set_sync_stream(i, s)
		_sync.set_sync_stream_volume(i, -60.0)
	niveaux = [0.0, 0.0, 0.0]
	musique.stream = _sync
	musique.play()
	var a: AudioStreamOggVorbis = load("res://assets/sfx/%s.ogg" % amb)
	a.loop = true
	ambiance.stream = a
	ambiance.volume_db = -9
	ambiance.play()

func couches(a: float, b: float, c: float) -> void:
	vise = [a, b, c]

func etouffe(oui: bool) -> void:
	_basse.cutoff_hz = 700.0 if oui else 20000.0

func _process(dt: float) -> void:
	if _sync:
		for i in 3:
			niveaux[i] = move_toward(niveaux[i], vise[i], dt * (1.6 if vise[i] > niveaux[i] else 0.7))
			_sync.set_sync_stream_volume(i, linear_to_db(maxf(0.0005, niveaux[i])))

func _db(p: AudioStreamPlayer, v: float) -> void:
	p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(v, 0.0001)), 0.35)

func vole(d: Drone, dt: float, chasse := 0.0) -> void:
	var al := d.velocity.length()
	var actif := 1.0 if d.vivant() and not d.fige else 0.0
	var ext := 1.35 if d.vue_poursuite else 1.0
	_db(moteur, (0.10 + d.tours * 0.17) * actif * ext)
	moteur.pitch_scale = (0.62 + d.tours * 0.95) / pow(float(d.spec.taille), 0.6)
	_db(sifflet, (0.004 + d.tours * 0.035) * actif)
	sifflet.pitch_scale = 0.7 + d.tours * 0.9
	_db(vent, clampf((al - 4.0) / 24.0, 0.0, 1.0) * 0.55 * actif)
	vent.pitch_scale = 0.7 + al * 0.025
	_db(frole, (clampf(1.0 - d.pres.min / 1.1, 0.0, 1.0) * clampf((al - 6.0) / 14.0, 0.0, 1.0)) * 0.7 * actif)
	frole.pitch_scale = 0.7 + al * 0.02
	_db(parasite, 0.0 if d.vivant() else 0.5)
	_db(traqueur, chasse * 0.8)
	traqueur.pitch_scale = 0.8 + chasse * 0.6
	# l'espace autour règle la réverbération
	var pr := d.pres
	var clos := clampf((9.0 - float(pr.h)) / 8.0, 0.0, 1.0)
	_reverb.wet = lerpf(_reverb.wet, 0.05 + 0.26 * clos, dt * 2.0)
	_reverb.room_size = lerpf(_reverb.room_size, clampf((pr.g + pr.d + pr.h) / 18.0, 0.25, 0.9), dt * 2.0)
	_prochain -= dt
	if _prochain < 0.0:
		_prochain = randf_range(5.0, 14.0)
		if clos > 0.3:
			joue(["goutte0", "goutte1", "grince"].pick_random(), randf_range(0.1, 0.3), randf_range(0.8, 1.2))

func vibre(ms: int, force := 0.5) -> void:
	if Carnet.r("vibre"):
		Input.vibrate_handheld(ms, force)
