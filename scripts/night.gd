## La nuit : les Calcinés descendent trois couloirs vers le Foyer.
## Le Veilleur tire tout seul ; on le glisse de gauche à droite et on choisit ses portes de braise.
extends Node2D

signal finished(won: bool, report: Dictionary)

const Pal = preload("res://scripts/pal.gd")
const Story = preload("res://scripts/story.gd")
const Subtitle = preload("res://scripts/subtitle.gd")
const Ash = preload("res://scripts/ash.gd")
const Campaign = preload("res://scripts/campaign.gd")

const W := 720.0
const LANE_X := [150.0, 360.0, 570.0]
const LANE_W := 196.0
# Positions verticales calées sur le bas de l'écran (tous formats de téléphone).
var PLAYER_Y := 1035.0
var PALISADE_Y := 960.0
var FOYER_Y := 1185.0
var TURRET_Y := 1110.0

var H := 1280.0
var player_x := 360.0
var target_x := 360.0
var shots := 1
var cadence := 1.0
var pierce := 0
var turret_boost := 0
var fire_t := 0.0
var turret_t := [0.0, 0.0, 0.0]

var bullets: Array = []
var enemies: Array = []
var gates: Array = []
var sparks: Array = []
var floaters: Array = []
var drops: Array = []

var spawn_plan: Array = []
var elapsed := 0.0
var gate_t := 4.0
var shake := 0.0
var flash := 0.0
var palisade_hp := [0.0, 0.0, 0.0]
var kills := 0
var braises := 0
var echo_line := ""
var ended := false
var voice_cd := 0.0
var combo := 0
var combo_t := 0.0
var enemy_mult := 1.0
var gate_bonus := 0
var boss := {}
var boss_phase := 1
var boss_move_t := 5.0
var boss_intro := 0.0
var slowmo := 0.0
var fox_x := 300.0
var fox_bite := 0.0
var fox_ph := 0.0
var shot_count := 0
var uid_counter := 0
var turret_off := [0.0, 0.0, 0.0]
var spits: Array = []
var dark: ColorRect
var wrecks: Array = []
var boss_spawn_t := 0.0

var glow_tex: Texture2D
var big_glow: Texture2D
var glow_layer: Node2D
var subtitle: Control
var hud: Control


func setup(mods: Dictionary) -> void:
	enemy_mult = mods.get("enemies", 1.0)
	gate_bonus = mods.get("gates", 0)


func _ready() -> void:
	H = get_viewport_rect().size.y
	FOYER_Y = H - 95.0
	TURRET_Y = H - 170.0
	PLAYER_Y = H - 245.0
	PALISADE_Y = H - 320.0
	glow_tex = Pal.radial(128, Color(1, 1, 1, 1), 0.25)
	big_glow = Pal.radial(512, Color(1, 1, 1, 1), 0.15)
	shots = 1 + (1 if GS.has_relic("salve") else 0)
	cadence = 1.3 if GS.has_relic("cadence") else 1.0
	pierce = 1 if GS.has_relic("perce") else 0
	if GS.has_relic("portes"):
		gate_bonus += 1
	for i in 3:
		palisade_hp[i] = 40.0 * GS.palisades[i]

	# L'obscurité de la nuit, percée par le Foyer et la lanterne.
	dark = Pal.shader_rect("res://shaders/light.gdshader", {"darkness": 0.66, "lantern_radius": 260.0})
	dark.position = Vector2(-40, -40)
	dark.size = Vector2(W + 80, H + 80)
	add_child(dark)
	var em := Pal.embers(60, 50.0)
	em.position = Vector2(360, FOYER_Y + 10)
	add_child(em)
	for i in 10:
		wrecks.append({"side": i % 2, "y": randf_range(150, H - 300), "w": randf_range(30, 46), "rot": randf_range(-0.4, 0.4)})
	var fog_layer := CanvasLayer.new()
	add_child(fog_layer)
	var fog := Pal.shader_rect("res://shaders/fog.gdshader", {"noise": Pal.noise_tex(256, 0.008, 5), "density": 0.16, "drift": Vector2(0.004, -0.03)})
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog_layer.add_child(fog)
	glow_layer = Node2D.new()
	glow_layer.material = Pal.add_material()
	glow_layer.draw.connect(_draw_glow)
	add_child(glow_layer)

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var ash := Ash.new()
	ash.embers = true
	ash.count = 90
	layer.add_child(ash)
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)
	subtitle = Subtitle.new()
	subtitle.y_ratio = 0.60
	layer.add_child(subtitle)

	_plan_waves()
	if GS.is_campaign() and Campaign.step().get("type", "") == "boss":
		_spawn_boss()
	subtitle.say(GS.random_colonist(), Story.voice("night_start"), Pal.MOSS)


func _plan_waves() -> void:
	var n := GS.night
	var gentle := 0.75 if GS.story_mode else 1.0
	var total := int((14 + 7 * n) * enemy_mult * gentle)
	if GS.is_campaign():
		total = int((14 + 6 * n) * enemy_mult * gentle)
	var duration := 55.0 + 6.0 * n
	var t := 3.0
	for i in total:
		var kind := "rodeur"
		var r := randf()
		if n >= 2 and r < 0.18:
			kind = "coureur"
		elif n >= 3 and r < 0.26:
			kind = "carcasse"
		elif n >= 3 and r < 0.34:
			kind = "souffle"
		elif n >= 4 and r < 0.42:
			kind = "rampant"
		elif n >= 5 and r < 0.50:
			kind = "cracheur"
		spawn_plan.append({"t": t, "kind": kind, "lane": randi() % 3})
		t += duration / total * randf_range(0.5, 1.5)
	# Une ruée : tout un couloir d'un coup, vers le milieu de la nuit.
	var rush_lane := randi() % 3
	for i in 4 + n:
		spawn_plan.append({"t": duration * 0.55 + i * 0.35, "kind": "rodeur", "lane": rush_lane})
	if n >= 4:
		spawn_plan.append({"t": duration * 0.85, "kind": "carcasse", "lane": 1})
	spawn_plan.sort_custom(func(a, b): return a.t < b.t)


func _spawn(kind: String, lane: int) -> void:
	var hp_scale := 1.0 + 0.22 * (GS.night - 1)
	uid_counter += 1
	var e := {"uid": uid_counter, "kind": kind, "lane": lane, "x": LANE_X[lane] + randf_range(-55, 55), "y": -40.0, "hit": 0.0, "ph": randf() * TAU, "atk": 0.0}
	match kind:
		"rodeur":
			e.hp = 3.0 * hp_scale; e.speed = 62.0; e.r = 24.0; e.dmg = 8.0
		"coureur":
			e.hp = 2.0 * hp_scale; e.speed = 125.0; e.r = 19.0; e.dmg = 6.0
		"souffle":
			e.hp = 4.0 * hp_scale; e.speed = 55.0; e.r = 26.0; e.dmg = 5.0
		"rampant":
			e.hp = 3.0 * hp_scale; e.speed = 80.0; e.r = 20.0; e.dmg = 10.0
		"cracheur":
			e.hp = 6.0 * hp_scale; e.speed = 45.0; e.r = 28.0; e.dmg = 6.0
		"carcasse":
			e.hp = 16.0 * hp_scale; e.speed = 34.0; e.r = 44.0; e.dmg = 22.0
			if voice_cd <= 0.0:
				subtitle.say(GS.random_colonist(), Story.voice("big"), Pal.MOSS)
				voice_cd = 6.0
	if GS.has_relic("givre"):
		e.speed *= 0.85
	e.max_hp = e.hp
	enemies.append(e)


func _spawn_boss() -> void:
	_spawn("carcasse", 1)
	boss = enemies[-1]
	boss.kind = "boss"
	boss.hp = 70.0 if GS.story_mode else 110.0
	boss.max_hp = boss.hp
	boss.r = 78.0
	boss.speed = 22.0
	boss.dmg = 45.0
	boss.x = LANE_X[1]
	boss.y = -120.0
	boss_intro = 3.5


func _update_boss(delta: float) -> void:
	if boss.is_empty() or boss.hp <= 0:
		return
	var ratio: float = boss.hp / boss.max_hp
	# Phase 2 : elle hurle, la palissade tremble, elle change de couloir.
	if boss_phase == 1 and ratio < 0.6:
		boss_phase = 2
		flash = 1.0
		shake = 26.0
		for i in 3:
			palisade_hp[i] *= 0.5
		subtitle.say("Vieux Tobin", "Elle hurle... Bouchez-vous les oreilles !", Pal.MOSS, true)
	# Phase 3 : ses enfants se détachent d'elle, et elle avance.
	if boss_phase == 2 and ratio < 0.25:
		boss_phase = 3
		flash = 0.8
		shake = 20.0
		for lane in 3:
			for k in 3:
				_spawn("coureur", lane)
				enemies[-1].y = boss.y - k * 40
				enemies[-1].r = 13.0
		subtitle.say("Maëlle", "Les petits... ce sont des enfants. Ne flanche pas !", Pal.MOSS, true)
	var hold := PALISADE_Y - (360.0 if boss_phase < 3 else 200.0)
	if boss_phase >= 2:
		boss_move_t -= delta
		if boss_move_t <= 0:
			boss_move_t = 5.0
			boss.lane = randi() % 3
		boss.x = move_toward(boss.x, LANE_X[boss.lane], 90.0 * delta)
	if boss.y >= hold:
		boss.y = hold
		boss.atk -= delta
		if boss.atk <= 0:
			boss.atk = 3.0 if boss_phase < 3 else 2.0
			GS.foyer_hp = maxf(0.0, GS.foyer_hp - (4.0 if GS.story_mode else 6.0))
			shake = 10.0
			_burst(Vector2(360, FOYER_Y - 20), Pal.BLOOD_EMBER, 20)
	boss_spawn_t -= delta
	if boss_spawn_t <= 0 and boss.y > 60:
		boss_spawn_t = 3.2 if boss_phase == 1 else 2.4
		# La Mère-Cendre lâche ses enfants dans les couloirs voisins.
		for lane in [0, 2]:
			_spawn("coureur" if randf() < 0.3 else "rodeur", lane)
			enemies[-1].y = boss.y


func _spawn_gate() -> void:
	var lane := randi() % 3
	var kinds := ["TIRS", "TIRS", "CADENCE", "CADENCE", "TOURELLES", "PERCE", "FEU"]
	var kind: String = kinds[randi() % kinds.size()]
	var g := {"kind": kind, "lane": lane, "y": -60.0, "hits": 0}
	match kind:
		"TIRS": g.value = float(randi_range(-3, 1) + gate_bonus); g.step = 0.2
		"CADENCE": g.value = float(randi_range(-35, 15) + gate_bonus * 10); g.step = 3.0
		"TOURELLES": g.value = float(randi_range(0, 1) + gate_bonus); g.step = 0.15
		"PERCE": g.value = 1.0 + gate_bonus; g.step = 0.0
		"FEU": g.value = float(randi_range(5, 15) + gate_bonus * 5); g.step = 2.0
	gates.append(g)
	# Parfois une seconde porte dans un autre couloir : il faut choisir.
	if randf() < 0.5:
		var other := (lane + 1 + randi() % 2) % 3
		var g2 := {"kind": "TIRS" if kind != "TIRS" else "CADENCE", "lane": other, "y": -60.0, "hits": 0}
		g2.value = 1.0 + gate_bonus if g2.kind == "TIRS" else 15.0 + gate_bonus * 10
		g2.step = 0.25 if g2.kind == "TIRS" else 4.0
		gates.append(g2)


func _gate_cap(kind: String) -> float:
	match kind:
		"TIRS": return 3.0 + gate_bonus
		"CADENCE": return 50.0 + gate_bonus * 10
		"TOURELLES": return 2.0 + gate_bonus
		"FEU": return 40.0
	return 99.0


func _gate_label(g: Dictionary) -> String:
	var v: int = int(floor(g.value))
	match g.kind:
		"TIRS": return ("%+d TIR" % v) + ("S" if abs(v) > 1 else "")
		"CADENCE": return "CADENCE %+d%%" % v
		"TOURELLES": return "TOURELLES %+d" % v
		"PERCE": return "PERÇANT +%d" % v
		"FEU": return "FOYER %+d" % v
	return "?"


func _apply_gate(g: Dictionary) -> void:
	var v: int = int(floor(g.value))
	var good := v > 0
	match g.kind:
		"TIRS": shots = clampi(shots + v, 1, 9)
		"CADENCE": cadence = clampf(cadence * (1.0 + v / 100.0), 0.5, 4.0)
		"TOURELLES": turret_boost = maxi(0, turret_boost + v)
		"PERCE": pierce = mini(pierce + v, 4)
		"FEU": GS.foyer_hp = clampf(GS.foyer_hp + v, 0.0, GS.foyer_max())
	_float(Vector2(player_x, PLAYER_Y - 80), _gate_label(g), Pal.EMBER_HOT if good else Pal.BLOOD_EMBER, 40)
	_burst(Vector2(LANE_X[g.lane], PLAYER_Y), Pal.EMBER if good else Pal.BLOOD_EMBER, 26)
	flash = 0.25 if good else 0.0
	shake = maxf(shake, 6.0 if good else 12.0)
	if voice_cd <= 0.0:
		subtitle.say(GS.random_colonist(), Story.voice("gate_good" if good else "gate_bad"), Pal.MOSS)
		voice_cd = 5.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		target_x = clampf(target_x + event.relative.x * 1.25, 70.0, W - 70.0)
	elif event is InputEventScreenTouch and event.pressed and event.double_tap:
		pass


func _process(delta: float) -> void:
	if ended:
		return
	if slowmo > 0:
		slowmo -= delta / maxf(Engine.time_scale, 0.01)
		if slowmo <= 0:
			Engine.time_scale = 1.0
	if boss_intro > 0:
		boss_intro -= delta
		boss.y += 40.0 * delta
		elapsed += delta * 0.2
		queue_redraw()
		glow_layer.queue_redraw()
		hud.size = get_viewport_rect().size
		hud.queue_redraw()
		return
	elapsed += delta
	voice_cd -= delta
	combo_t -= delta
	if combo_t <= 0.0:
		combo = 0
	if GS.autoplay:
		_autopilot()
	var kb := Input.get_axis("ui_left", "ui_right")
	if kb != 0.0:
		target_x = clampf(target_x + kb * 700.0 * delta, 70.0, W - 70.0)
	player_x = lerpf(player_x, target_x, minf(1.0, delta * 18.0))

	while not spawn_plan.is_empty() and spawn_plan[0].t <= elapsed:
		var s: Dictionary = spawn_plan.pop_front()
		_spawn(s.kind, s.lane)

	gate_t -= delta
	if gate_t <= 0.0 and not spawn_plan.is_empty():
		_spawn_gate()
		gate_t = randf_range(7.0, 10.0)

	_update_boss(delta)
	_update_fox(delta)
	_update_fire(delta)
	_update_bullets(delta)
	_update_enemies(delta)
	_update_gates(delta)
	_update_spits(delta)
	_update_fx(delta)

	shake = maxf(0.0, shake - delta * 30.0)
	flash = maxf(0.0, flash - delta)
	position = Vector2(randf_range(-shake, shake), randf_range(-shake, shake)) if shake > 0.1 else Vector2.ZERO

	if GS.foyer_hp <= 0.0:
		_end(false)
	elif spawn_plan.is_empty() and enemies.is_empty():
		_end(true)
	var dm: ShaderMaterial = dark.material
	var hpr := clampf(GS.foyer_hp / GS.foyer_max(), 0.0, 1.0)
	dm.set_shader_parameter("foyer", Vector2(360, FOYER_Y + 40))
	dm.set_shader_parameter("foyer_radius", 700.0 + 450.0 * hpr)
	dm.set_shader_parameter("lantern", Vector2(player_x, PLAYER_Y))
	dm.set_shader_parameter("flicker", 0.95 + sin(elapsed * 9.0) * 0.04 + sin(elapsed * 23.0) * 0.02)
	queue_redraw()
	glow_layer.queue_redraw()
	hud.size = get_viewport_rect().size
	hud.queue_redraw()


func _autopilot() -> void:
	var best = null
	for e in enemies:
		if best == null or e.y > best.y:
			best = e
	for g in gates:
		if g.value > 0 and g.y > 500 and g.y < PLAYER_Y:
			target_x = LANE_X[g.lane]
			return
	if best != null:
		target_x = clampf(best.x, 70.0, W - 70.0)


func _update_fire(delta: float) -> void:
	fire_t -= delta
	if fire_t <= 0.0:
		var w: Dictionary = GS.WEAPONS[GS.weapon]
		var lvl: int = GS.weapons.get(GS.weapon, 1)
		fire_t = w.interval / cadence
		var spread: float = w.spread
		var flame: bool = GS.weapon == "flammes"
		var bl := GS.braiseuse_level()
		var n_shots := shots + (1 if bl >= 2 else 0)
		shot_count += 1
		if bl >= 5 and shot_count % 12 == 0:
			bullets.append({"p": Vector2(player_x, PLAYER_Y - 30), "v": Vector2(0, -900), "pierce": 0, "turret": false,
				"dmg": 4.0, "life": 2.0, "flame": false, "hitset": {}, "boom": true})
		for i in n_shots:
			var off := (i - (n_shots - 1) / 2.0) * spread
			var v := Vector2(off * 0.6, -w.speed)
			if flame:
				v = v.rotated(randf_range(-0.18, 0.18))
			bullets.append({"p": Vector2(player_x + off, PLAYER_Y - 30), "v": v, "pierce": pierce + w.pierce, "turret": false,
				"dmg": w.dmg * (1.0 + 0.25 * (lvl - 1)), "life": w.life, "flame": flame, "hitset": {},
				"burn": bl >= 3})
			if bl >= 4:
				bullets[-1].pierce += 1
	var mecano := (1.4 if GS.has_relic("mecano") else 1.0) * (1.0 + 0.2 * GS.guards())
	for lane in 3:
		var lvl: int = GS.turrets[lane] + turret_boost
		turret_off[lane] = maxf(0.0, turret_off[lane] - delta)
		if lvl <= 0 or turret_off[lane] > 0:
			continue
		turret_t[lane] -= delta
		if turret_t[lane] <= 0.0:
			turret_t[lane] = 1.1 / (lvl * mecano)
			# La tourelle vise le Calciné le plus proche dans son couloir.
			var tx: float = LANE_X[lane]
			var best_y := -999.0
			for e in enemies:
				if e.lane == lane and e.y > best_y and e.y > 0:
					best_y = e.y
					tx = e.x
			if best_y > 0:
				var from := Vector2(LANE_X[lane], TURRET_Y - 20)
				var dir := (Vector2(tx, best_y) - from).normalized()
				bullets.append({"p": from, "v": dir * 900.0, "pierce": 0, "turret": true, "dmg": 1.0, "life": 2.0, "flame": false, "hitset": {}})


func _update_bullets(delta: float) -> void:
	for b in bullets:
		b.p += b.v * delta
		b.life -= delta
		if b.life <= 0:
			b.dead = true
			continue
		for e in enemies:
			if e.hp <= 0 or b.hitset.has(e.uid):
				continue
			if b.p.distance_to(Vector2(e.x, e.y)) < e.r + (18.0 if b.flame else 6.0):
				b.hitset[e.uid] = true
				e.hp -= b.dmg
				if b.get("burn", false):
					e.burn = 2.0
				if b.get("boom", false):
					_burst(b.p, Pal.EMBER_HOT, 40)
					shake = maxf(shake, 8.0)
					for o in enemies:
						if o != e and o.hp > 0 and b.p.distance_to(Vector2(o.x, o.y)) < 130:
							o.hp -= 3.0
							if o.hp <= 0:
								_kill(o)
				e.hit = 0.12
				_burst(b.p, Pal.EMBER, 3)
				if e.hp <= 0:
					_kill(e)
				if b.pierce > 0:
					b.pierce -= 1
				else:
					b.dead = true
				break
		if b.get("dead", false):
			continue
		for g in gates:
			if g.step > 0 and absf(b.p.x - LANE_X[g.lane]) < LANE_W / 2 and absf(b.p.y - g.y) < 30:
				g.value = minf(g.value + g.step, _gate_cap(g.kind))
				g.hits += 1
				b.dead = true
				break
	bullets = bullets.filter(func(b): return not b.get("dead", false) and b.p.y > -40 and b.p.x > -20 and b.p.x < W + 20)


func _kill(e: Dictionary) -> void:
	kills += 1
	GS.stats.kills = GS.stats.get("kills", 0) + 1
	combo += 1
	combo_t = 1.6
	_burst(Vector2(e.x, e.y), Pal.BLOOD_EMBER, 18 if e.kind != "carcasse" else 50)
	# Il se désagrège en cendre qui remonte vers le ciel.
	for i in (14 if e.kind != "carcasse" else 40):
		sparks.append({"p": Vector2(e.x + randf_range(-e.r, e.r), e.y + randf_range(-e.r, e.r)), "v": Vector2(randf_range(-30, 30), randf_range(-90, -30)), "t": randf_range(0.8, 1.8), "c": Pal.ASH_LIGHT, "r": randf_range(2.0, 4.5), "ash": true})
	shake = maxf(shake, 3.0 if e.kind != "carcasse" else 14.0)
	if e.kind == "boss":
		shake = 30.0
		flash = 1.0
		Engine.time_scale = 0.3
		slowmo = 1.6
		for i in 120:
			sparks.append({"p": Vector2(e.x + randf_range(-e.r, e.r), e.y + randf_range(-e.r, e.r)), "v": Vector2(randf_range(-60, 60), randf_range(-160, -40)), "t": randf_range(1.5, 3.0), "c": Pal.ASH_LIGHT, "r": randf_range(2.0, 6.0), "ash": true})
		_burst(Vector2(e.x, e.y), Pal.EMBER_HOT, 120)
		subtitle.say("Maëlle", "Elle tombe ! ELLE TOMBE !", Pal.MOSS, true)
		for k in 6:
			drops.append({"p": Vector2(e.x, e.y), "v": Vector2(randf_range(-200, 200), -200), "t": 0.0})
	var drop_chance := 0.22 * (2.0 if GS.has_relic("aimant") else 1.0)
	if e.kind == "carcasse":
		drop_chance = 1.0
	if randf() < drop_chance:
		drops.append({"p": Vector2(e.x, e.y), "v": Vector2(randf_range(-80, 80), -120), "t": 0.0})
	# Un Écho : la phrase de celui qu'il était.
	if echo_line == "" and randf() < 0.12 or (e.kind == "carcasse" and randf() < 0.5):
		var line := _next_echo()
		if line != "":
			echo_line = line
			subtitle.say("Écho", line, Pal.EMBER_HOT, true)


func _next_echo() -> String:
	for line in Story.ECHOES:
		if not line in GS.echoes_found:
			GS.echoes_found.append(line)
			return line
	return ""


func _update_enemies(delta: float) -> void:
	for e in enemies:
		e.hit = maxf(0.0, e.hit - delta)
		if e.get("burn", 0.0) > 0:
			e.burn -= delta
			e.hp -= 1.2 * delta
			if randf() < 0.3:
				sparks.append({"p": Vector2(e.x + randf_range(-e.r, e.r) * 0.6, e.y), "v": Vector2(0, -80), "t": 0.4, "c": Pal.EMBER, "r": 3.0})
			if e.hp <= 0:
				_kill(e)
				continue
		e.ph += delta * (e.speed / 18.0)
		var lane: int = e.lane
		if e.kind == "souffle" and e.y > 300:
			# Son souffle glacé éteint la tourelle de son couloir.
			turret_off[lane] = 0.5
		if e.kind == "cracheur" and e.y >= 520:
			e.y = 520
			e.atk -= delta
			if e.atk <= 0:
				e.atk = 2.6
				spits.append({"p": Vector2(e.x, e.y + 20), "lane": lane})
			continue
		if palisade_hp[lane] > 0 and e.y >= PALISADE_Y - e.r and e.kind != "rampant":
			e.y = PALISADE_Y - e.r
			e.atk -= delta
			if e.atk <= 0:
				e.atk = 0.8
				palisade_hp[lane] -= e.dmg * 0.6
				_burst(Vector2(e.x, PALISADE_Y), Pal.WOOD, 6)
			continue
		e.y += e.speed * delta
		e.x += sin(e.ph * 0.5) * 12.0 * delta
		if e.y >= FOYER_Y - 40:
			var dmg: float = e.dmg * (0.6 if GS.story_mode else 1.0)
			GS.foyer_hp = maxf(0.0, GS.foyer_hp - dmg)
			e.hp = -1
			e.gone = true
			shake = 16.0
			flash = 0.0
			_burst(Vector2(e.x, FOYER_Y - 30), Pal.BLOOD_EMBER, 30)
			if voice_cd <= 0.0:
				subtitle.say(GS.random_colonist(), Story.voice("foyer_hit"), Pal.MOSS, true)
				voice_cd = 5.0
	enemies = enemies.filter(func(e): return e.hp > 0)


func _update_gates(delta: float) -> void:
	for g in gates:
		g.y += 150.0 * delta
		if g.y >= PLAYER_Y and not g.get("done", false):
			g.done = true
			if absf(player_x - LANE_X[g.lane]) < LANE_W / 2 + 10:
				_apply_gate(g)
				g.taken = true
	gates = gates.filter(func(g): return not g.get("taken", false) and g.y < H + 60)


func _update_spits(delta: float) -> void:
	for sp in spits:
		sp.p.y += 420 * delta
		var lane: int = sp.lane
		if palisade_hp[lane] > 0 and sp.p.y >= PALISADE_Y:
			palisade_hp[lane] -= 8
			sp.dead = true
			_burst(sp.p, Pal.BLOOD_EMBER, 10)
		elif sp.p.y >= FOYER_Y - 30:
			GS.foyer_hp = maxf(0.0, GS.foyer_hp - 5)
			sp.dead = true
			shake = 8.0
			_burst(sp.p, Pal.BLOOD_EMBER, 14)
		elif absf(sp.p.x - player_x) < 30 and absf(sp.p.y - PLAYER_Y) < 30:
			# Le Veilleur peut intercepter les crachats avec son corps.
			sp.dead = true
			_burst(sp.p, Pal.BONE, 10)
	spits = spits.filter(func(sp): return not sp.get("dead", false))


func _update_fx(delta: float) -> void:
	for s in sparks:
		s.p += s.v * delta
		s.v *= 0.99 if s.get("ash", false) else 0.92
		s.t -= delta
	sparks = sparks.filter(func(s): return s.t > 0)
	for f in floaters:
		f.p.y -= 60 * delta
		f.t -= delta
	floaters = floaters.filter(func(f): return f.t > 0)
	for d in drops:
		d.t += delta
		if d.t < 0.4:
			d.p += d.v * delta
		else:
			var target := Vector2(640, 60)
			d.p = d.p.lerp(target, minf(1.0, delta * 6.0))
			if d.p.distance_to(target) < 20:
				d.done = true
				braises += 1
	drops = drops.filter(func(d): return not d.get("done", false))


func _burst(p: Vector2, c: Color, n: int) -> void:
	for i in n:
		var a := randf() * TAU
		sparks.append({"p": p, "v": Vector2(cos(a), sin(a)) * randf_range(60, 380), "t": randf_range(0.25, 0.7), "c": c, "r": randf_range(1.5, 4.0)})


func _float(p: Vector2, text: String, c: Color, size := 30) -> void:
	floaters.append({"p": p, "text": text, "t": 1.4, "c": c, "s": size})


func _end(won: bool) -> void:
	ended = true
	Engine.time_scale = 1.0
	var bonus: int = braises
	GS.add_res("braise", bonus)
	finished.emit(won, {"kills": kills, "braises": bonus, "echo": echo_line})


# ---------------------------------------------------------------- dessin

func _draw() -> void:
	# Ciel noir qui s'éclaircit vers le Foyer.
	draw_rect(Rect2(-20, -20, W + 40, H + 40), Pal.VOID)
	for i in 12:
		var y := H - i * 110.0
		draw_rect(Rect2(-20, y - 110, W + 40, 112), Color(Pal.ASH_DARK, 0.06 * (12 - i) / 12.0 * 4.0))
	# Couloirs : chaussée fissurée.
	for lane in 3:
		var x: float = LANE_X[lane]
		draw_rect(Rect2(x - LANE_W / 2 + 4, 0, LANE_W - 8, H), Color(Pal.ASH_DARK, 0.55))
		for k in 14:
			var yy := fmod(k * 97.0 + lane * 41.0, H)
			draw_line(Vector2(x - 40 + fmod(k * 31.0, 80.0), yy), Vector2(x - 20 + fmod(k * 53.0, 60.0), yy + 30), Color(Pal.CHAR, 0.6), 2.0)
	for i in 4:
		var bx := 360.0 - 1.5 * LANE_W + i * LANE_W
		draw_line(Vector2(bx, 0), Vector2(bx, H), Color(Pal.EMBER, 0.12), 3.0)
	# Le pont : garde-fous rouillés au-dessus du vide.
	for side in 2:
		var ex := 52.0 if side == 0 else W - 52.0
		var out := -1.0 if side == 0 else 1.0
		draw_rect(Rect2(ex if side == 1 else -20, -20, 72, H + 40), Color(0, 0, 0, 0.9))
		draw_line(Vector2(ex, 0), Vector2(ex, H), Pal.RUST, 6.0)
		var y := 0.0
		while y < H:
			draw_line(Vector2(ex, y), Vector2(ex + out * 14, y + 8), Pal.RUST, 3.0)
			y += 64.0
	# Épaves de voitures abandonnées sur le pont.
	for wk in wrecks:
		var wx := 82.0 if wk.side == 0 else W - 82.0
		draw_set_transform(Vector2(wx, wk.y), wk.rot)
		draw_rect(Rect2(-wk.w / 2, -40, wk.w, 80), Color(Pal.CHAR, 0.95))
		draw_rect(Rect2(-wk.w / 2 + 5, -22, wk.w - 10, 22), Color(Pal.STEEL, 0.35))
		draw_set_transform(Vector2.ZERO, 0.0)
	# Horizon : la ville morte, d'où ils descendent.
	var sx := 0.0
	var bk := 0
	while sx < W:
		var bw := 30.0 + fmod(bk * 41.0, 60.0)
		var bh := 40.0 + fmod(bk * 67.0, 110.0)
		draw_rect(Rect2(sx, 0, bw - 4, bh), Color(0.05, 0.045, 0.05))
		if bk % 3 == 0:
			draw_rect(Rect2(sx + bw * 0.4, bh - 30, 5, 7), Color(Pal.EMBER, 0.5 + 0.3 * sin(elapsed * 2.0 + bk)))
		sx += bw
		bk += 1
	# Palissades.
	for lane in 3:
		if palisade_hp[lane] > 0:
			var x: float = LANE_X[lane]
			for k in 7:
				var px := x - 78 + k * 26.0
				draw_rect(Rect2(px, PALISADE_Y - 6, 16, 34), Pal.WOOD)
				draw_colored_polygon(PackedVector2Array([Vector2(px, PALISADE_Y - 6), Vector2(px + 8, PALISADE_Y - 22), Vector2(px + 16, PALISADE_Y - 6)]), Pal.WOOD)
	# Portes de braise.
	var font := ThemeDB.fallback_font
	for g in gates:
		var good: bool = g.value > 0 or g.kind == "PERCE"
		var c: Color = Pal.EMBER if good else Pal.BLOOD_EMBER
		var r := Rect2(LANE_X[g.lane] - LANE_W / 2 + 8, g.y - 32, LANE_W - 16, 64)
		draw_rect(r, Color(c, 0.22))
		draw_rect(r, Color(c, 0.9), false, 3.0)
		draw_string(font, Vector2(r.position.x, g.y + 11), _gate_label(g), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, Pal.BONE)
	# Calcinés.
	for e in enemies:
		_draw_calcine(e)
	# Tourelles.
	for lane in 3:
		var lvl: int = GS.turrets[lane] + turret_boost
		if lvl > 0:
			_draw_turret(Vector2(LANE_X[lane], TURRET_Y), lvl)
			if turret_off[lane] > 0:
				draw_circle(Vector2(LANE_X[lane], TURRET_Y - 12), 26, Color(0.7, 0.85, 1.0, 0.35))
	# Foyer.
	_draw_foyer(Vector2(360, FOYER_Y + 40))
	# Veilleur et Braise.
	_draw_fox_night(Vector2(fox_x, PLAYER_Y + 40))
	_draw_veilleur(Vector2(player_x, PLAYER_Y))
	# Projectiles et étincelles.
	for b in bullets:
		if b.flame:
			var k: float = 1.0 - b.life / 0.42
			draw_circle(b.p, 8.0 + 22.0 * k, Color(Pal.EMBER_HOT.lerp(Pal.BLOOD_EMBER, k), 0.75 * (1.0 - k)))
			continue
		var tail: Vector2 = b.p - b.v.normalized() * (34.0 if GS.weapon == "arbalete" and not b.turret else 22.0)
		draw_line(tail, b.p, Pal.EMBER_HOT if not b.turret else Pal.MOSS, 4.0)
	for sp in spits:
		draw_circle(sp.p, 11, Pal.BLOOD_EMBER)
		draw_circle(sp.p, 6, Pal.EMBER_HOT)
	for s in sparks:
		draw_circle(s.p, s.r, Color(s.c, clampf(s.t * 2.0, 0.0, 1.0)))
	for d in drops:
		draw_circle(d.p, 7, Pal.EMBER_HOT)
	for f in floaters:
		draw_string(font, f.p - Vector2(200, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 400, f.s, Color(f.c, clampf(f.t, 0.0, 1.0)))


func _draw_glow() -> void:
	var fl := 0.9 + sin(elapsed * 9.0) * 0.05 + sin(elapsed * 23.0) * 0.03
	var hp_ratio := GS.foyer_hp / GS.foyer_max()
	var fr := (380.0 + 120.0 * hp_ratio) * fl
	glow_layer.draw_texture_rect(big_glow, Rect2(360 - fr, FOYER_Y + 40 - fr, fr * 2, fr * 2), false, Color(Pal.EMBER, 0.55 * (0.4 + 0.6 * hp_ratio)))
	glow_layer.draw_texture_rect(glow_tex, Rect2(player_x - 70, PLAYER_Y - 70, 140, 140), false, Color(Pal.EMBER, 0.35))
	glow_layer.draw_texture_rect(glow_tex, Rect2(fox_x - 60, PLAYER_Y - 20, 120, 120), false, Color(Pal.EMBER_HOT, 0.2 + 0.5 * GS.fox_glow))
	for b in bullets:
		glow_layer.draw_texture_rect(glow_tex, Rect2(b.p - Vector2(18, 18), Vector2(36, 36)), false, Color(Pal.EMBER if not b.turret else Pal.MOSS, 0.5))
	for e in enemies:
		glow_layer.draw_texture_rect(glow_tex, Rect2(Vector2(e.x, e.y - e.r * 0.3) - Vector2(e.r, e.r), Vector2(e.r, e.r) * 2), false, Color(Pal.BLOOD_EMBER, 0.25 + e.hit * 3.0))
	if not boss.is_empty() and boss.hp > 0:
		glow_layer.draw_texture_rect(big_glow, Rect2(Vector2(boss.x, boss.y) - Vector2(220, 220), Vector2(440, 440)), false, Color(Pal.BLOOD_EMBER, 0.45 + 0.15 * sin(elapsed * 4.0)))
	for g in gates:
		var good: bool = g.value > 0 or g.kind == "PERCE"
		glow_layer.draw_texture_rect(glow_tex, Rect2(LANE_X[g.lane] - 120, g.y - 70, 240, 140), false, Color(Pal.EMBER if good else Pal.BLOOD_EMBER, 0.3))
	for d in drops:
		glow_layer.draw_texture_rect(glow_tex, Rect2(d.p - Vector2(22, 22), Vector2(44, 44)), false, Color(Pal.EMBER, 0.8))
	if flash > 0:
		glow_layer.draw_rect(Rect2(-20, -20, W + 40, H + 40), Color(Pal.EMBER, flash * 0.35))


func _draw_calcine(e: Dictionary) -> void:
	var p := Vector2(e.x, e.y)
	var r: float = e.r
	match e.kind:
		"souffle":
			# Un voile pâle qui ondule : le froid fait chair.
			for k in 4:
				var q := p + Vector2(sin(e.ph + k) * r * 0.4, -k * r * 0.35)
				draw_circle(q, r * (0.9 - k * 0.18), Color(0.75, 0.85, 0.95, 0.22 + e.hit * 2.0))
			draw_circle(p + Vector2(-r * 0.2, -r * 0.5), r * 0.08, Color("9fd8ff"))
			draw_circle(p + Vector2(r * 0.2, -r * 0.5), r * 0.08, Color("9fd8ff"))
			return
		"rampant":
			var body := Pal.CHAR if e.hit <= 0 else Pal.BONE
			draw_set_transform(p, 0.0, Vector2(1.6, 0.55))
			draw_circle(Vector2.ZERO, r, body)
			draw_set_transform(Vector2.ZERO, 0.0)
			for k in 4:
				var lx := -r * 1.2 + k * r * 0.8
				draw_line(p + Vector2(lx, 0), p + Vector2(lx + sin(e.ph * 2 + k) * 8, r * 0.7), body, 4)
			draw_circle(p + Vector2(0, -r * 0.2), r * 0.12, Pal.EMBER_HOT)
			return
		"cracheur":
			var body2 := Pal.CHAR if e.hit <= 0 else Pal.BONE
			draw_circle(p, r, body2)
			draw_circle(p + Vector2(0, -r * 0.9), r * 0.45, body2)
			var glow := 0.5 + 0.5 * sin(e.ph * 3.0)
			draw_circle(p + Vector2(0, r * 0.1), r * 0.35, Pal.BLOOD_EMBER.lerp(Pal.EMBER_HOT, glow))
			draw_circle(p + Vector2(-r * 0.15, -r * 1.0), r * 0.08, Pal.EMBER_HOT)
			draw_circle(p + Vector2(r * 0.15, -r * 1.0), r * 0.08, Pal.EMBER_HOT)
			return
	var sway := sin(e.ph) * r * 0.12
	var body := Pal.CHAR if e.hit <= 0 else Pal.BONE
	# Silhouette voûtée faite de cendre.
	var pts := PackedVector2Array([
		p + Vector2(-r * 0.75, r), p + Vector2(-r * 0.9 + sway, 0), p + Vector2(-r * 0.45, -r * 0.8),
		p + Vector2(0, -r * 1.05), p + Vector2(r * 0.5, -r * 0.75), p + Vector2(r * 0.85 - sway, r * 0.05), p + Vector2(r * 0.7, r),
	])
	draw_colored_polygon(pts, body)
	# Bras qui pendent.
	draw_line(p + Vector2(-r * 0.8, -r * 0.2), p + Vector2(-r * 1.15, r * 0.6 + sway), body, r * 0.18)
	draw_line(p + Vector2(r * 0.8, -r * 0.2), p + Vector2(r * 1.15, r * 0.6 - sway), body, r * 0.18)
	# Fissures de braise.
	var crack := Pal.BLOOD_EMBER.lerp(Pal.EMBER_HOT, 0.5 + 0.5 * sin(e.ph * 2.0))
	draw_line(p + Vector2(-r * 0.3, -r * 0.4), p + Vector2(r * 0.1, r * 0.1), crack, 2.5)
	draw_line(p + Vector2(r * 0.1, r * 0.1), p + Vector2(-r * 0.1, r * 0.7), crack, 2.0)
	draw_line(p + Vector2(r * 0.1, r * 0.1), p + Vector2(r * 0.45, r * 0.35), crack, 2.0)
	# Yeux.
	draw_circle(p + Vector2(-r * 0.2, -r * 0.62), r * 0.09, Pal.EMBER_HOT)
	draw_circle(p + Vector2(r * 0.18, -r * 0.62), r * 0.09, Pal.EMBER_HOT)
	if e.kind == "boss":
		for k in 5:
			var cp := p + Vector2(-r * 0.6 + k * r * 0.3, r * 0.15 + sin(e.ph + k) * 4.0)
			draw_circle(cp, r * 0.11, Pal.CHAR)
			draw_circle(cp + Vector2(0, -r * 0.02), r * 0.025, Pal.EMBER_HOT)
	if e.kind == "carcasse":
		var w := r * 2.0
		draw_rect(Rect2(p.x - w / 2, p.y - r * 1.4, w, 6), Color(Pal.CHAR, 0.8))
		draw_rect(Rect2(p.x - w / 2, p.y - r * 1.4, w * e.hp / e.max_hp, 6), Pal.BLOOD_EMBER)


func _draw_turret(p: Vector2, lvl: int) -> void:
	draw_rect(Rect2(p.x - 26, p.y - 10, 52, 30), Pal.STEEL)
	draw_rect(Rect2(p.x - 26, p.y + 12, 52, 8), Pal.RUST)
	draw_circle(p + Vector2(0, -12), 16, Pal.ASH_LIGHT)
	draw_line(p + Vector2(0, -12), p + Vector2(0, -44), Pal.STEEL, 8.0)
	for i in lvl:
		draw_circle(p + Vector2(-16 + i * 11, 4), 3, Pal.MOSS)


func _draw_foyer(p: Vector2) -> void:
	for i in 9:
		var a := PI + i * PI / 8.0
		draw_circle(p + Vector2(cos(a), sin(a)) * 70, 18, Pal.ASH)
	var hp_ratio := GS.foyer_hp / GS.foyer_max()
	var t := elapsed
	for k in 3:
		var s := (1.0 - k * 0.28) * (0.5 + 0.5 * hp_ratio)
		var col: Color = [Pal.BLOOD_EMBER, Pal.EMBER, Pal.EMBER_HOT][k]
		var pts := PackedVector2Array()
		for j in 9:
			var x := -55.0 + j * 13.75
			var h := 0.0 if j == 0 or j == 8 else (60.0 + 40.0 * sin(t * 7.0 + j * 1.7 + k)) * (1.0 - absf(j - 4) / 5.0)
			pts.append(p + Vector2(x * s, -h * s))
		pts.append(p + Vector2(0, 10))
		draw_colored_polygon(pts, col)


func _draw_veilleur(p: Vector2) -> void:
	# Cape, capuche, lanterne au flanc.
	var cape := PackedVector2Array([p + Vector2(-26, 30), p + Vector2(-14, -18), p + Vector2(14, -18), p + Vector2(26, 30)])
	draw_colored_polygon(cape, Pal.BONE)
	draw_circle(p + Vector2(0, -26), 15, Pal.BONE)
	draw_circle(p + Vector2(0, -24), 9, Pal.CHAR)
	draw_line(p + Vector2(0, -10), p + Vector2(0, -52), Pal.STEEL, 7.0)
	draw_circle(p + Vector2(22, 12), 6, Pal.EMBER_HOT)


func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var hp_ratio := clampf(GS.foyer_hp / GS.foyer_max(), 0.0, 1.0)
	hud.draw_rect(Rect2(30, 30, 420, 22), Color(Pal.CHAR, 0.85))
	hud.draw_rect(Rect2(30, 30, 420 * hp_ratio, 22), Pal.EMBER.lerp(Pal.BLOOD_EMBER, 1.0 - hp_ratio))
	hud.draw_string(font, Vector2(30, 88), "FOYER  ·  NUIT %d" % GS.night, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Pal.BONE)
	hud.draw_string(font, Vector2(470, 50), "BRAISES +%d" % braises, HORIZONTAL_ALIGNMENT_RIGHT, 220, 26, Pal.EMBER_HOT)
	var stats := "%s · %d TIR%s · CADENCE ×%.1f" % [GS.WEAPONS[GS.weapon].name.to_upper(), shots, "S" if shots > 1 else "", cadence]
	if pierce > 0:
		stats += " · PERÇANT %d" % pierce
	hud.draw_string(font, Vector2(30, 124), stats, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Pal.BONE, 0.7))
	var left := spawn_plan.size() + enemies.size()
	hud.draw_string(font, Vector2(470, 88), "%d CALCINÉS" % left, HORIZONTAL_ALIGNMENT_RIGHT, 220, 22, Color(Pal.BONE, 0.7))
	if boss_intro > 0:
		var a := clampf(minf(3.5 - boss_intro, boss_intro) * 1.5, 0.0, 1.0)
		var sz := hud.size
		hud.draw_rect(Rect2(0, 0, sz.x, 110 * a), Color.BLACK)
		hud.draw_rect(Rect2(0, sz.y - 110 * a, sz.x, 110 * a), Color.BLACK)
		hud.draw_string(font, Vector2(0, sz.y * 0.46), "LA MÈRE-CENDRE", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 64, Color(Pal.BLOOD_EMBER, a))
		hud.draw_string(font, Vector2(0, sz.y * 0.46 + 52), "Elle porte les enfants que la cendre a pris.", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 26, Color(Pal.BONE, a * 0.85))
		return
	if not boss.is_empty() and boss.hp > 0:
		hud.draw_string(font, Vector2(0, 175), "LA MÈRE-CENDRE" + ["", "", " · II", " · III"][boss_phase], HORIZONTAL_ALIGNMENT_CENTER, W, 30, Pal.BLOOD_EMBER)
		hud.draw_rect(Rect2(110, 190, 500, 16), Color(Pal.CHAR, 0.9))
		hud.draw_rect(Rect2(110, 190, 500 * boss.hp / boss.max_hp, 16), Pal.BLOOD_EMBER)
	if combo >= 5:
		hud.draw_string(font, Vector2(0, 220), "×%d" % combo, HORIZONTAL_ALIGNMENT_CENTER, W, 60 + mini(combo, 30), Color(Pal.EMBER_HOT, clampf(combo_t, 0.0, 1.0)))
	if elapsed < 3.0:
		var a := clampf(3.0 - elapsed, 0.0, 1.0)
		hud.draw_string(font, Vector2(0, 560), "NUIT %d" % GS.night, HORIZONTAL_ALIGNMENT_CENTER, W, 96, Color(Pal.BONE, a))
		hud.draw_string(font, Vector2(0, 620), "Glisse ton doigt pour bouger. Traverse les portes de braise.", HORIZONTAL_ALIGNMENT_CENTER, W, 24, Color(Pal.BONE, a * 0.8))


# ---------------------------------------------------------------- Braise, le renard

func _update_fox(delta: float) -> void:
	fox_bite -= delta
	fox_ph += delta * 10.0
	# Il chasse le Calciné le plus proche du Foyer.
	var prey = null
	for e in enemies:
		if e.hp > 0 and e.y > PALISADE_Y - 260 and (prey == null or e.y > prey.y):
			prey = e
	var tx := player_x - 70.0 if prey == null else float(prey.x)
	fox_x = move_toward(fox_x, clampf(tx, 70.0, W - 70.0), (420.0 * (0.4 + 0.6 * GS.fox_glow)) * delta)
	if prey != null and absf(prey.x - fox_x) < 40 and fox_bite <= 0 and GS.fox_glow > 0.15:
		fox_bite = 1.1
		prey.hp -= 1.5 + 1.5 * GS.fox_glow
		prey.hit = 0.15
		GS.fox_glow = maxf(0.15, GS.fox_glow - 0.03)
		_burst(Vector2(prey.x, prey.y + prey.r), Pal.EMBER_HOT, 10)
		if prey.hp <= 0:
			_kill(prey)


func _draw_fox_night(p: Vector2) -> void:
	var fur := Pal.EMBER.lerp(Pal.ASH_LIGHT, 1.0 - GS.fox_glow)
	var bob := sin(fox_ph) * 2.0
	draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 2), p + Vector2(-30, 10 + sin(elapsed * 5.0) * 5), p + Vector2(-12, 10)]), fur)
	draw_set_transform(p + Vector2(0, bob), 0.0, Vector2(1.5, 0.8))
	draw_circle(Vector2.ZERO, 11, fur)
	draw_set_transform(Vector2.ZERO, 0.0)
	var h := p + Vector2(0, -12 + bob)
	draw_circle(h, 8, fur)
	draw_colored_polygon(PackedVector2Array([h + Vector2(-7, -3), h + Vector2(-6, -14), h + Vector2(-1, -6)]), fur)
	draw_colored_polygon(PackedVector2Array([h + Vector2(1, -6), h + Vector2(6, -14), h + Vector2(7, -3)]), fur)
