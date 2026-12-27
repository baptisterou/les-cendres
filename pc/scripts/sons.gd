class_name Sons
extends Node
## Bruitages, moteurs, voix sans mots, ambiances fondues selon le lieu, musique en trois couches.

const AMB := ["amb_mer", "amb_ville", "amb_foret", "amb_nuit", "amb_pluie", "amb_usine"]

var _banque := {}
var _voix: Array[AudioStreamPlayer] = []
var _loin: Array[AudioStreamPlayer3D] = []
var _i := 0
var _j := 0
var moteur: AudioStreamPlayer
var sifflet: AudioStreamPlayer
var vent: AudioStreamPlayer
var frole: AudioStreamPlayer
var parasite: AudioStreamPlayer
var parole: AudioStreamPlayer
var radio: AudioStreamPlayer
var musique: AudioStreamPlayer
var _sync: AudioStreamSynchronized
var morceau := ""
var _suivant := ""
var niveaux := [0.0, 0.0, 0.0]
var vise := [1.0, 0.0, 0.0]
var amb := {}
var amb_vise := {}
var _reverb: AudioEffectReverb
var _basse: AudioEffectLowPassFilter
var _prochain := 6.0
var _phrase := 0.0            # temps de parole restant
var _qui := ""
var _syl := 0.0
var _hauteur := 1.0
var _baisse := 1.0            # la musique s'efface sous les voix
var silence_radio := true

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for n in ["Musique", "Sons", "Espace", "Voix"]:
		if AudioServer.get_bus_index(n) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, n)
	AudioServer.set_bus_send(AudioServer.get_bus_index("Espace"), "Sons")
	_reverb = AudioEffectReverb.new()
	_reverb.wet = 0.1; _reverb.dry = 1.0; _reverb.room_size = 0.6; _reverb.damping = 0.5
	_basse = AudioEffectLowPassFilter.new()
	_basse.cutoff_hz = 20000
	if AudioServer.get_bus_effect_count(AudioServer.get_bus_index("Espace")) == 0:
		AudioServer.add_bus_effect(AudioServer.get_bus_index("Espace"), _reverb)
		AudioServer.add_bus_effect(AudioServer.get_bus_index("Musique"), _basse)
		AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in 18:
		var p := AudioStreamPlayer.new()
		p.bus = "Espace"
		add_child(p)
		_voix.append(p)
	for i in 14:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Espace"
		p.unit_size = 14.0
		p.max_distance = 1200.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_loin.append(p)
	moteur = _boucle("moteur"); sifflet = _boucle("sifflement"); vent = _boucle("vent"); frole = _boucle("frole"); parasite = _boucle("parasite")
	parole = AudioStreamPlayer.new(); parole.bus = "Voix"; add_child(parole)
	musique = AudioStreamPlayer.new(); musique.bus = "Musique"; add_child(musique)
	radio = AudioStreamPlayer.new(); radio.bus = "Musique"; radio.volume_db = -80; add_child(radio)
	for a in AMB:
		var s: AudioStreamOggVorbis = load("res://assets/sfx/%s.ogg" % a)
		s.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = s; p.volume_db = -80; p.bus = "Sons"
		add_child(p)
		p.play(randf() * 8.0)
		amb[a] = p
		amb_vise[a] = 0.0
	volumes()

func volumes() -> void:
	for b in [["Musique", "musique", 0.75], ["Sons", "sons", 1.0], ["Voix", "voix", 0.8]]:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(b[0]), linear_to_db(maxf(0.0001, float(Etat.r[b[1]]) * b[2])))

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

func joue_la(nom: String, ou: Vector3, vol := 1.0, hauteur := 1.0, taille := 14.0) -> void:
	var p := _loin[_j]
	_j = (_j + 1) % _loin.size()
	p.stream = _son(nom)
	p.global_position = ou
	p.unit_size = taille
	p.volume_db = linear_to_db(maxf(vol, 0.001))
	p.pitch_scale = hauteur
	p.play()

func change_musique(nom: String) -> void:
	if nom != morceau:
		_suivant = nom

func _lance(nom: String) -> void:
	morceau = nom
	_suivant = ""
	if nom == "":
		musique.stop()
		_sync = null
		return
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

func couches(a: float, b: float, c: float) -> void:
	vise = [a, b, c]

func etouffe(oui: bool) -> void:
	_basse.cutoff_hz = 700.0 if oui else 20000.0

## Une phrase parlée : des syllabes sans mot, au timbre du personnage. Rend sa durée.
func dit(qui: String, texte: String) -> float:
	_qui = qui
	_phrase = clampf(texte.length() * 0.047, 0.7, 6.5)
	_syl = 0.0
	_hauteur = 1.0
	return _phrase

func tais() -> void:
	_phrase = 0.0

func _process(dt: float) -> void:
	if _suivant != "" or morceau == "":
		var fini := true
		for i in 3:
			niveaux[i] = move_toward(niveaux[i], 0.0, dt * 0.8)
			fini = fini and niveaux[i] <= 0.001
		if fini and _suivant != "":
			_lance(_suivant)
	else:
		for i in 3:
			niveaux[i] = move_toward(niveaux[i], vise[i], dt * (0.6 if vise[i] > niveaux[i] else 0.35))
	_baisse = lerpf(_baisse, 0.45 if _phrase > 0.0 else 1.0, dt * 3.0)
	var ra := 0.0 if silence_radio else 1.0
	if _sync:
		for i in 3:
			_sync.set_sync_stream_volume(i, linear_to_db(maxf(0.0005, niveaux[i] * _baisse * (1.0 - 0.95 * ra))))
	if not silence_radio and radio.stream == null:
		var s: AudioStreamOggVorbis = load("res://assets/music/radio_valse.ogg")
		s.loop = true
		radio.stream = s
	if not silence_radio and not radio.playing:
		radio.play(randf() * 40.0)
	radio.volume_db = lerpf(radio.volume_db, linear_to_db(maxf(0.0005, 0.7 * ra * _baisse)), 0.1)
	if silence_radio and radio.playing and radio.volume_db < -60.0:
		radio.stop()
	for a in amb:
		_db(amb[a], amb_vise[a] * 0.5, 0.03)
	if _phrase > 0.0:
		_phrase -= dt
		_syl -= dt
		if _syl <= 0.0 and _phrase > 0.05:
			_syl = randf_range(0.085, 0.15) * (1.35 if _qui in ["basile", "odette"] else 1.0)
			if randf() < 0.86:
				_hauteur = clampf(_hauteur + randf_range(-0.06, 0.05), 0.88, 1.14)
				parole.stream = _son("voix_%s%d" % [_qui, randi() % 8])
				parole.pitch_scale = _hauteur
				parole.volume_db = -7.0
				parole.play()

func _db(p: AudioStreamPlayer, v: float, vit := 0.35) -> void:
	p.volume_db = lerpf(p.volume_db, linear_to_db(maxf(v, 0.0001)), vit)

func vole(d: Drone, dt: float) -> void:
	var al := d.velocity.length()
	var actif := 1.0 if d.vivant() and not d.fige else 0.0
	var ext := 1.35 if d.vue_poursuite else 1.0
	_db(moteur, (0.07 + d.tours * 0.13) * actif * ext)
	moteur.pitch_scale = (0.62 + d.tours * 0.95) / pow(float(d.spec.taille), 0.6)
	_db(sifflet, (0.003 + d.tours * 0.026) * actif)
	sifflet.pitch_scale = 0.7 + d.tours * 0.9
	_db(vent, clampf((al - 4.0) / 30.0, 0.0, 1.0) * 0.55 * actif)
	vent.pitch_scale = 0.7 + al * 0.018
	_db(frole, (clampf(1.0 - d.pres.min / 1.1, 0.0, 1.0) * clampf((al - 6.0) / 14.0, 0.0, 1.0)) * 0.7 * actif)
	frole.pitch_scale = 0.7 + al * 0.02
	_db(parasite, 0.0 if d.vivant() else 0.5)
	var pr := d.pres
	var clos := 1.0 - d.ouverture
	_reverb.wet = lerpf(_reverb.wet, 0.04 + 0.26 * clos, dt * 2.0)
	_reverb.room_size = lerpf(_reverb.room_size, clampf((pr.g + pr.d + pr.h) / 18.0, 0.25, 0.9), dt * 2.0)
	_prochain -= dt
	if _prochain < 0.0:
		_prochain = randf_range(5.0, 14.0)
		if clos > 0.55:
			joue(["goutte0", "goutte1", "grince"].pick_random(), randf_range(0.1, 0.3), randf_range(0.8, 1.2))

## Quelle ambiance ici : distance à la mer, forêt, ville, nuit, pluie, sous un toit.
func ambiance(p: Vector3, nuit: float, pluie: float, clos: float) -> void:
	var m := Relief.masque(p.x, p.z)
	var h := Relief.hauteur(p.x, p.z)
	var haut := clampf(1.0 - (p.y - maxf(h, 0.0)) / 160.0, 0.15, 1.0)
	var mer_ := 0.0
	for o in [Vector2.ZERO, Vector2(-160, 0), Vector2(0, 160), Vector2(-120, 120), Vector2(120, 120)]:
		if Relief.hauteur(p.x + o.x, p.z + o.y) < 0.2:
			mer_ += 0.3
	mer_ = minf(mer_, 1.0) * (1.0 - 0.6 * clos)
	var foret := clampf(m.r * 1.3, 0.0, 1.0)
	amb_vise.amb_mer = mer_ * haut
	amb_vise.amb_foret = foret * (1.0 - nuit) * haut * (1.0 - clos) * (1.0 - pluie * 0.7)
	amb_vise.amb_nuit = nuit * haut * (0.35 + 0.65 * foret) * (1.0 - clos) * (1.0 - pluie)
	amb_vise.amb_pluie = pluie * lerpf(1.2, 0.5, clos)
	amb_vise.amb_usine = clos * 0.35
	amb_vise.amb_ville = (1.0 - foret) * (1.0 - mer_ * 0.6) * haut * (1.0 - 0.6 * clos) * 0.8

func vibre(ms: int, force := 0.5) -> void:
	if Etat.r.vibre:
		Input.start_joy_vibration(0, force * 0.7, force, ms * 0.001)
