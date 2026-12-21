## Le son de la ville : effets, moteur, ambiance et musique (tout est synthétisé par tools/gen_sounds.py).
extends Node

const ONE_SHOTS := ["hit", "crash", "click", "quest_start", "quest_done", "quest_fail", "horn", "siren_hit", "cash", "phone", "throw", "door"]

var streams := {}
var pool: Array = []
var engine: AudioStreamPlayer
var amb: AudioStreamPlayer
var night: AudioStreamPlayer
var music: AudioStreamPlayer
var last := {}


func _ready() -> void:
	for n in ONE_SHOTS:
		streams[n] = load("res://assets/sfx/%s.wav" % n)
	for i in 10:
		var p := AudioStreamPlayer.new()
		add_child(p)
		pool.append(p)
	engine = _loop("engine", -60.0)
	amb = _loop("amb_city", -14.0)
	night = _loop("amb_night", -60.0)
	music = _loop("music_city", -12.0)


func _loop(n: String, db: float) -> AudioStreamPlayer:
	var s: AudioStreamWAV = load("res://assets/sfx/%s.wav" % n)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_begin = 0
	s.loop_end = int(s.get_length() * s.mix_rate)
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	p.play()
	return p


func play(n: String, db := 0.0, pitch := 1.0, gap := 0.04) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(n, -10.0) < gap:
		return
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = streams[n]
			p.volume_db = db
			p.pitch_scale = pitch * randf_range(0.95, 1.05)
			p.play()
			return


func update(speed: float, driving: bool, night_amt: float, danger: float, two_wheels := false) -> void:
	var k := clampf(speed / 700.0, 0.0, 1.0)
	var target := lerpf(-18.0, -8.0, k) if driving else -60.0
	engine.pitch_scale = lerpf(1.3, 3.0, k) if two_wheels else lerpf(0.75, 2.1, k)
	engine.volume_db = lerpf(engine.volume_db, target, 0.1)
	amb.volume_db = linear_to_db(maxf(0.001, (1.0 - night_amt * 0.6) * 0.25))
	night.volume_db = linear_to_db(maxf(0.001, night_amt * 0.3))
	music.volume_db = lerpf(music.volume_db, -12.0 + danger * 3.0, 0.02)
