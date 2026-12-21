## Le son de Grisaille : effets, moteur, ambiance jour/nuit et musique.
## Tous les sons sont synthétisés par tools/gen_sounds.py.
extends Node

const ONE_SHOTS := ["shot", "hit", "foe_die", "growl", "crash", "pickup", "click", "quest_start", "quest_done", "quest_fail", "hurt", "yip", "nest_die"]

var streams := {}
var pool: Array = []
var engine: AudioStreamPlayer
var day: AudioStreamPlayer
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
	day = _loop("amb_day", -12.0)
	night = _loop("amb_night", -60.0)
	music = _loop("music", -11.0)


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


## Joue un effet. `gap` évite qu'un même son se répète trop vite.
func play(n: String, db := 0.0, pitch := 1.0, gap := 0.04) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - last.get(n, -10.0) < gap:
		return
	last[n] = now
	for p in pool:
		if not p.playing:
			p.stream = streams[n]
			p.volume_db = db
			p.pitch_scale = pitch * randf_range(0.94, 1.06)
			p.play()
			return


## Mise à jour continue : moteur selon la vitesse, fondu entre le jour et la nuit.
func update(speed: float, driving: bool, night_amt: float, danger: float) -> void:
	var target := -60.0
	if driving:
		target = lerpf(-16.0, -7.0, clampf(speed / 700.0, 0.0, 1.0))
		engine.pitch_scale = lerpf(0.8, 2.3, clampf(speed / 700.0, 0.0, 1.0))
	engine.volume_db = lerpf(engine.volume_db, target, 0.1)
	day.volume_db = linear_to_db(maxf(0.001, (1.0 - night_amt) * 0.3))
	night.volume_db = linear_to_db(maxf(0.001, night_amt * 0.35))
	music.volume_db = lerpf(music.volume_db, -11.0 - danger * 8.0, 0.02)
