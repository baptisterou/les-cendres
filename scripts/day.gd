## Le jour : explorer la cendre, remplir son sac, rentrer au Foyer, construire.
extends Node2D

signal finished

const Pal = preload("res://scripts/pal.gd")
const Story = preload("res://scripts/story.gd")
const Subtitle = preload("res://scripts/subtitle.gd")
const Ash = preload("res://scripts/ash.gd")
const UI = preload("res://scripts/ui.gd")
const Campaign = preload("res://scripts/campaign.gd")

const WORLD := 3400.0
const CENTER := Vector2(1700, 1700)
const DEPOSIT_R := 150.0
const DAY_LEN := 150.0

var rng := RandomNumberGenerator.new()
var player := CENTER + Vector2(0, 170)
var facing := Vector2.DOWN
var walk_ph := 0.0
var nodes: Array = []
var decor: Array = []
var ruins: Array = []
var moss_spots: Array = []
var agents: Array = []
var bag := {"ferraille": 0, "bois": 0, "braise": 0, "vivres": 0}
var bag_cap := 20
var cold := 0.0
var time_left := DAY_LEN
var harvest_t := 0.0
var harvest_node = null
var floaters: Array = []
var beacon := Vector2.ZERO
var beacon_done := false
var t := 0.0
var voice_cd := 4.0
var cold_warned := false
var full_warned := false
var paused := false
var fox := {"p": Vector2.ZERO, "ph": 0.0, "sniff": 0.0, "target": null, "yip": 6.0}
var steps: Array = []
var last_step := Vector2.ZERO
var ground: ColorRect
var dark: ColorRect
var fog: ColorRect
var follower := {}  # compagnon à escorter
var banner := ""
var banner_t := 0.0

var joy_id := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO

var cam: Camera2D
var glow_layer: Node2D
var modulate_node: CanvasModulate
var hud: Control
var subtitle: Control
var res_label: Label
var build_panel: PanelContainer
var build_box: VBoxContainer
var glow_tex: Texture2D
var big_glow: Texture2D


func setup(mods: Dictionary) -> void:
	if mods.get("short_day", false):
		time_left = DAY_LEN - 40.0


func _ready() -> void:
	rng.seed = GS.world_seed + GS.night * 7919
	bag_cap = 20 + (10 if GS.has_relic("glaneur") else 0)
	glow_tex = Pal.radial(128, Color.WHITE, 0.25)
	big_glow = Pal.radial(512, Color.WHITE, 0.2)
	_generate()

	modulate_node = CanvasModulate.new()
	add_child(modulate_node)
	var noise := Pal.noise_tex(256, 0.012, GS.world_seed % 1000)
	ground = Pal.shader_rect("res://shaders/ground.gdshader", {"noise": noise, "center": CENTER, "moss_radius": GS.light_radius() * clampf(0.25 + GS.moss * 1.2, 0.0, 1.0)})
	ground.size = Vector2(WORLD, WORLD)
	ground.z_index = -10
	add_child(ground)
	dark = Pal.shader_rect("res://shaders/light.gdshader", {"foyer": CENTER, "foyer_radius": GS.light_radius() * 1.3})
	dark.size = Vector2(WORLD, WORLD)
	dark.z_index = 4
	add_child(dark)
	var em := Pal.embers(50, 35.0)
	em.position = CENTER + Vector2(0, -10)
	em.z_index = 6
	add_child(em)
	var fog_layer := CanvasLayer.new()
	fog_layer.layer = 1
	add_child(fog_layer)
	fog = Pal.shader_rect("res://shaders/fog.gdshader", {"noise": Pal.noise_tex(256, 0.008, 3), "density": 0.18})
	fog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fog_layer.add_child(fog)
	glow_layer = Node2D.new()
	glow_layer.material = Pal.add_material()
	glow_layer.z_index = 5
	glow_layer.draw.connect(_draw_glow)
	add_child(glow_layer)
	fox.p = player + Vector2(-50, 30)
	cam = Camera2D.new()
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.position = player
	add_child(cam)
	cam.make_current()

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	layer.add_child(Ash.new())
	hud = Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)
	subtitle = Subtitle.new()
	layer.add_child(subtitle)
	_build_ui(layer)
	GS.changed.connect(_refresh_ui)
	_refresh_ui()
	if "--build" in OS.get_cmdline_user_args():
		_toggle_build()


	if GS.is_campaign():
		GS.quest_event.connect(_on_quest)
		_start_campaign_day()
	elif GS.radio_chapter < Story.RADIO.size():
		subtitle.say(GS.random_colonist(), Story.voice("day_start"), Pal.MOSS)
	else:
		subtitle.say(GS.random_colonist(), "La radio s'est tue. Il ne reste que nous.", Pal.MOSS)


func _generate() -> void:
	var lr := GS.light_radius()
	for i in 90:
		var a := rng.randf() * TAU
		var d := rng.randf_range(lr * 0.75, WORLD * 0.48)
		var p := CENTER + Vector2(cos(a), sin(a)) * d
		var roll := rng.randf()
		var kind := "ferraille" if roll < 0.38 else ("bois" if roll < 0.75 else "vivres")
		if d > 750 and rng.randf() < 0.35:
			kind = "braise"
		var amt := rng.randi_range(3, 6)
		nodes.append({"p": p, "kind": kind, "amt": amt, "max": amt, "rot": rng.randf() * TAU, "seed": rng.randi()})
	for i in 260:
		decor.append({"p": Vector2(rng.randf() * WORLD, rng.randf() * WORLD), "r": rng.randf_range(30, 160), "c": rng.randf_range(-0.04, 0.05)})
	for i in 28:
		var a := rng.randf() * TAU
		var d := rng.randf_range(lr + 80, WORLD * 0.47)
		ruins.append({"p": CENTER + Vector2(cos(a), sin(a)) * d, "w": rng.randf_range(90, 220), "h": rng.randf_range(70, 180), "rot": rng.randf_range(-0.3, 0.3), "gap": rng.randi() % 4})
	for i in int(GS.moss * 90) + 4 * GS.night:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * lr * 0.95
		moss_spots.append({"p": CENTER + Vector2(cos(a), sin(a)) * d, "r": rng.randf_range(10, 34)})
	for n in GS.colonists:
		agents.append({"name": n, "p": CENTER + Vector2(rng.randf_range(-120, 120), rng.randf_range(-120, 120)), "to": CENTER, "wait": rng.randf() * 3})
	var a := rng.randf() * TAU
	beacon = CENTER + Vector2(cos(a), sin(a)) * rng.randf_range(1000, 1350)
	beacon_done = GS.radio_chapter >= Story.RADIO.size() or GS.is_campaign()


func _build_ui(layer: CanvasLayer) -> void:
	res_label = UI.label("", 26)
	res_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	res_label.position = Vector2(30, 70)
	res_label.size = Vector2(660, 40)
	layer.add_child(res_label)

	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -120
	bar.offset_bottom = -26
	bar.offset_left = 30
	bar.offset_right = -30
	bar.add_theme_constant_override("separation", 20)
	layer.add_child(bar)
	var b1 := UI.button("CONSTRUIRE", _toggle_build, 30)
	b1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(b1)
	var b2 := UI.button("AFFRONTER LA NUIT", _end_day, 30)
	b2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(b2)

	# Panneau plein écran (avec marges) et défilant : il tient sur tous les formats d'écran.
	build_panel = PanelContainer.new()
	build_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	build_panel.offset_left = 24
	build_panel.offset_right = -24
	build_panel.offset_top = 90
	build_panel.offset_bottom = -140
	build_panel.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.05, 0.05, 0.96)
	sb.border_color = Color(Pal.EMBER, 0.5)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(8)
	sb.set_content_margin_all(18)
	build_panel.add_theme_stylebox_override("panel", sb)
	layer.add_child(build_panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	build_panel.add_child(scroll)
	build_box = VBoxContainer.new()
	build_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	build_box.add_theme_constant_override("separation", 12)
	scroll.add_child(build_box)


func _toggle_build() -> void:
	build_panel.visible = not build_panel.visible
	paused = build_panel.visible
	_refresh_ui()


func _refresh_ui() -> void:
	if res_label == null:
		return
	res_label.text = "FERRAILLE %d  BOIS %d  BRAISES %d  VIVRES %d" % [GS.res.ferraille, GS.res.bois, GS.res.braise, GS.res.get("vivres", 0)]
	if not build_panel.visible:
		return
	for c in build_box.get_children():
		c.queue_free()
	build_box.add_child(UI.label("LE FOYER", 36, Pal.EMBER))
	var lanes := ["GAUCHE", "CENTRE", "DROITE"]
	_add_build("Nourrir le Foyer (niv. %d → %d)" % [GS.foyer_level, GS.foyer_level + 1], GS.feed_cost(), func():
		if GS.pay(GS.feed_cost()):
			GS.foyer_level += 1
			GS.foyer_hp = GS.foyer_max()
			subtitle.say(GS.random_colonist(), "Le cercle s'agrandit. On respire mieux.", Pal.MOSS)
			GS.quest_notify("build", {"what": "feed"})
	)
	for i in 3:
		var lane := i
		_add_build("Tourelle %s (niv. %d)" % [lanes[i], GS.turrets[i]], GS.turret_cost(i), func():
			if GS.pay(GS.turret_cost(lane)):
				GS.turrets[lane] += 1
				GS.quest_notify("build", {"what": "turret"})
		)
	for i in 3:
		var lane := i
		_add_build("Palissade %s (niv. %d)" % [lanes[i], GS.palisades[i]], GS.palisade_cost(i), func():
			if GS.pay(GS.palisade_cost(lane)):
				GS.palisades[lane] += 1
				GS.quest_notify("build", {"what": "palisade"})
		)
	_add_build("Récupérateur (%d) : ressources à l'aube" % GS.collectors, GS.collector_cost(), func():
		if GS.pay(GS.collector_cost()):
			GS.collectors += 1
			GS.quest_notify("build", {"what": "collector"})
	)
	build_box.add_child(UI.label("L'ÉTABLI", 36, Pal.EMBER))
	for id in GS.WEAPONS:
		var wid: String = id
		var w: Dictionary = GS.WEAPONS[id]
		if GS.weapons.has(wid):
			var lvl: int = GS.weapons[wid]
			var eq := " · ÉQUIPÉE" if GS.weapon == wid else ""
			var b := UI.button("%s niv. %d%s\n%s" % [w.name, lvl, eq, w.desc], func():
				GS.weapon = wid
				_refresh_ui()
			, 22)
			b.custom_minimum_size = Vector2(0, 92)
			build_box.add_child(b)
			var up_label := "Améliorer %s (dégâts +25 %%)" % w.name
			if wid == "braiseuse":
				up_label = "Nourrir la Braiseuse : " + GS.BRAISEUSE_LEVELS.get(lvl + 1, "dégâts +25 %")
			_add_build(up_label, GS.weapon_upgrade_cost(wid), func():
				if GS.pay(GS.weapon_upgrade_cost(wid)):
					GS.weapons[wid] += 1
					GS.quest_notify("build", {"what": "upgrade"})
			)
		elif not w.get("story", false):
			_add_build("Fabriquer : %s" % w.name, w.cost, func():
				if GS.pay(w.cost):
					GS.weapons[wid] = 1
					GS.weapon = wid
					subtitle.say(GS.random_colonist(), "Ça, ça va leur faire mal.", Pal.MOSS)
					GS.quest_notify("build", {"what": "weapon"})
			)
	build_box.add_child(UI.label("LES COLONS", 36, Pal.MOSS))
	build_box.add_child(UI.label("Chacun mange 1 vivre par aube. Touche un colon pour changer son métier.", 20, Color(Pal.BONE, 0.6)))
	for n in GS.colonists:
		var who: String = n
		var job: String = GS.jobs.get(who, "repos")
		var b := UI.button("%s : %s" % [who, GS.JOBS[job].label], func():
			GS.cycle_job(who)
			_refresh_ui()
		, 24)
		b.custom_minimum_size = Vector2(0, 64)
		build_box.add_child(b)
	build_box.add_child(UI.button("FERMER", _toggle_build, 28))


func _add_build(title: String, cost: Dictionary, cb: Callable) -> void:
	var b := UI.button("%s\n%s" % [title, UI.cost_text(cost)], func():
		cb.call()
		_refresh_ui()
	, 24)
	b.custom_minimum_size = Vector2(0, 92)
	b.disabled = not GS.can_pay(cost)
	build_box.add_child(b)


func _end_day() -> void:
	if paused and build_panel.visible:
		_toggle_build()
	_deposit()
	finished.emit()


# ---------------------------------------------------------------- entrées

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and joy_id == -1:
			joy_id = event.index
			joy_origin = event.position
			joy_vec = Vector2.ZERO
		elif not event.pressed and event.index == joy_id:
			joy_id = -1
			joy_vec = Vector2.ZERO
	elif event is InputEventScreenDrag and event.index == joy_id:
		var d: Vector2 = event.position - joy_origin
		if d.length() > 90:
			joy_origin = event.position - d.normalized() * 90
			d = d.normalized() * 90
		joy_vec = d / 90.0


func _process(delta: float) -> void:
	t += delta
	voice_cd -= delta
	if paused:
		_update_agents(delta)
		queue_redraw()
		glow_layer.queue_redraw()
		hud.size = get_viewport_rect().size
		hud.queue_redraw()
		return
	time_left -= delta
	var dir := joy_vec
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb != Vector2.ZERO:
		dir = kb
	if GS.autoplay:
		dir = _autopilot()
	if dir.length() > 0.1:
		facing = dir.normalized()
		walk_ph += delta * 10.0
	player += dir * 320.0 * delta
	player = player.clamp(Vector2(60, 60), Vector2(WORLD - 60, WORLD - 60))
	cam.position = player

	_update_fox(delta)
	_update_harvest(delta)
	_update_cold(delta)
	_update_agents(delta)
	_update_beacon()
	if GS.is_campaign():
		_update_quest(delta)
	if player.distance_to(CENTER) < DEPOSIT_R:
		_deposit()

	for f in floaters:
		f.p.y -= 50 * delta
		f.t -= delta
	floaters = floaters.filter(func(f): return f.t > 0)

	var dusk := clampf(1.0 - time_left / DAY_LEN, 0.0, 1.0)
	modulate_node.color = Color(1, 0.98, 0.96).lerp(Color(0.75, 0.7, 0.85), dusk * dusk)
	if player.distance_to(last_step) > 26:
		last_step = player
		steps.append({"p": player + Vector2(6 * (1 if steps.size() % 2 == 0 else -1), 22), "a": facing.angle()})
		if steps.size() > 50:
			steps.pop_front()
	var dm: ShaderMaterial = dark.material
	dm.set_shader_parameter("lantern", player)
	dm.set_shader_parameter("fox", fox.p)
	dm.set_shader_parameter("fox_radius", 60.0 + 200.0 * GS.fox_glow)
	dm.set_shader_parameter("darkness", 0.22 + 0.5 * dusk * dusk)
	dm.set_shader_parameter("flicker", 0.96 + sin(t * 9.0) * 0.03 + sin(t * 23.0) * 0.015)
	(fog.material as ShaderMaterial).set_shader_parameter("offset", player / 900.0)
	if time_left <= 0:
		_end_day()
	queue_redraw()
	glow_layer.queue_redraw()
	hud.size = get_viewport_rect().size
	hud.queue_redraw()


func _autopilot() -> Vector2:
	if _bag_total() >= bag_cap or time_left < 20:
		return (CENTER - player).normalized() if player.distance_to(CENTER) > 60 else Vector2.ZERO
	var best = null
	var bd := 1e9
	for n in nodes:
		if n.amt > 0 and player.distance_to(n.p) < bd:
			bd = player.distance_to(n.p)
			best = n
	if best == null or bd < 50:
		return Vector2.ZERO
	return (best.p - player).normalized()


func _bag_total() -> int:
	return bag.ferraille + bag.bois + bag.braise + bag.vivres


func _update_harvest(delta: float) -> void:
	harvest_node = null
	if _bag_total() >= bag_cap:
		if not full_warned:
			full_warned = true
			subtitle.say(GS.random_colonist(), Story.voice("bag_full"), Pal.MOSS)
		return
	full_warned = false
	for n in nodes:
		if n.amt > 0 and player.distance_to(n.p) < 85:
			harvest_node = n
			break
	if harvest_node == null:
		harvest_t = 0.0
		return
	harvest_t += delta * (1.5 if GS.has_relic("glaneur") else 1.0)
	if harvest_t >= 0.45:
		harvest_t = 0.0
		harvest_node.amt -= 1
		var k: String = harvest_node.kind
		bag[k] += 1
		floaters.append({"p": harvest_node.p + Vector2(0, -40), "text": "+1 %s" % k, "t": 1.0, "c": Pal.EMBER_HOT if k == "braise" else Pal.BONE})
		if k == "braise" and voice_cd <= 0:
			subtitle.say(GS.random_colonist(), Story.voice("braise"), Pal.MOSS)
			voice_cd = 12.0


func _update_cold(delta: float) -> void:
	var lr := GS.light_radius()
	if player.distance_to(CENTER) > lr:
		cold += delta / (44.0 if GS.has_relic("chaleur") else 26.0)
		if cold > 0.6 and not cold_warned:
			cold_warned = true
			subtitle.say(GS.random_colonist(), Story.voice("cold"), Pal.MOSS, true)
	else:
		cold = maxf(0.0, cold - delta / 3.0)
		cold_warned = false
	if cold >= 1.0:
		cold = 0.0
		var lost := _bag_total()
		bag = {"ferraille": 0, "bois": 0, "braise": 0, "vivres": 0}
		player = CENTER + Vector2(0, 120)
		cam.reset_smoothing()
		time_left -= 10.0
		subtitle.say("Maëlle", "On t'a ramené gelé. Ton sac est resté là-bas." if lost > 0 else "On t'a ramené gelé. Fais attention.", Pal.MOSS, true)


func _deposit() -> void:
	var total := _bag_total()
	if total == 0:
		return
	for k in bag:
		if bag[k] > 0:
			GS.add_res(k, bag[k])
	floaters.append({"p": CENTER + Vector2(0, -90), "text": "+%d au Foyer" % total, "t": 1.4, "c": Pal.EMBER_HOT})
	var given := bag.duplicate()
	bag = {"ferraille": 0, "bois": 0, "braise": 0, "vivres": 0}
	GS.quest_notify("deposit", given)


func _update_agents(delta: float) -> void:
	for a in agents:
		a.wait -= delta
		if a.wait <= 0:
			var ang := randf() * TAU
			a.to = CENTER + Vector2(cos(ang), sin(ang)) * randf_range(90, GS.light_radius() * 0.7)
			a.wait = randf_range(3, 7)
		a.p = a.p.move_toward(a.to, 50 * delta)


func _update_beacon() -> void:
	if beacon_done or player.distance_to(beacon) > 90:
		return
	beacon_done = true
	var lines: Array = Story.RADIO[GS.radio_chapter]
	GS.radio_chapter += 1
	subtitle.say(GS.random_colonist(), Story.voice("radio"), Pal.MOSS, true)
	for l in lines:
		subtitle.say("Radio", l, Pal.EMBER_HOT)
	bag.braise += 3
	GS.add_res("ferraille", 6)
	floaters.append({"p": beacon + Vector2(0, -60), "text": "Cache radio : +3 braises, +6 ferraille", "t": 2.5, "c": Pal.EMBER_HOT})


# ---------------------------------------------------------------- dessin

func _draw() -> void:
	var view := Rect2(player - Vector2(600, 1000), Vector2(1200, 2000))
	var lr := GS.light_radius()
	_draw_light_ring(lr)
	# Traces de pas dans la cendre.
	for i in steps.size():
		var s: Dictionary = steps[i]
		var a := 0.28 * float(i) / steps.size()
		draw_set_transform(s.p, s.a, Vector2(1.0, 0.55))
		draw_circle(Vector2.ZERO, 6, Color(0, 0, 0, a))
		draw_set_transform(Vector2.ZERO, 0.0)
	for r in ruins:
		if view.grow(200).has_point(r.p):
			_draw_ruin(r)
	for n in nodes:
		if n.amt > 0 and view.grow(100).has_point(n.p):
			_draw_node(n)
	if not beacon_done:
		_draw_beacon()
	if GS.is_campaign():
		_draw_pois()
	_draw_base()
	if not follower.is_empty():
		if follower.who == "Cendrillon":
			draw_circle(follower.p, 12, Pal.ASH_LIGHT)
			draw_circle(follower.p + Vector2(10, -8), 8, Pal.ASH_LIGHT)
		else:
			_draw_person(follower.p, Pal.MOSS, 0.75, Vector2.DOWN, t * 8.0)
	for a in agents:
		_draw_person(a.p, Pal.MOSS, 0.8, Vector2.DOWN, a.p.x)
	_draw_fox(fox.p, fox.ph, GS.fox_glow)
	_draw_person(player, Pal.BONE, 1.0, facing, walk_ph)
	if harvest_node != null:
		draw_arc(harvest_node.p, 60, -PI / 2, -PI / 2 + TAU * harvest_t / 0.45, 32, Pal.EMBER_HOT, 5.0)
	var font := ThemeDB.fallback_font
	for f in floaters:
		draw_string(font, f.p - Vector2(250, 0), f.text, HORIZONTAL_ALIGNMENT_CENTER, 500, 26, Color(f.c, clampf(f.t, 0.0, 1.0)))


func _draw_light_ring(lr: float) -> void:
	var segs := 48
	for i in segs:
		if i % 2 == 0:
			var a0 := TAU * i / segs + t * 0.05
			draw_arc(CENTER, lr, a0, a0 + TAU / segs, 6, Color(Pal.EMBER, 0.35), 3.0)


func _draw_ruin(r: Dictionary) -> void:
	draw_set_transform(r.p, r.rot)
	var w: float = r.w
	var h: float = r.h
	var c := Color(Pal.CHAR, 0.75)
	if r.gap != 0:
		draw_rect(Rect2(-w / 2, -h / 2, w, 14), c)
	if r.gap != 1:
		draw_rect(Rect2(-w / 2, h / 2 - 14, w * 0.6, 14), c)
	if r.gap != 2:
		draw_rect(Rect2(-w / 2, -h / 2, 14, h), c)
	if r.gap != 3:
		draw_rect(Rect2(w / 2 - 14, -h / 2, 14, h * 0.7), c)
	draw_set_transform(Vector2.ZERO, 0.0)


func _shadow(p: Vector2, w: float) -> void:
	draw_set_transform(p, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, w, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0)


func _draw_node(n: Dictionary) -> void:
	var p: Vector2 = n.p
	_shadow(p + Vector2(8, 26), 34)
	var s: float = 0.6 + 0.4 * float(n.amt) / n.max
	match n.kind:
		"ferraille":
			for i in 4:
				var a: float = n.rot + i * 1.7
				var off := Vector2(cos(a), sin(a)) * 18 * s
				draw_set_transform(p + off, a)
				draw_rect(Rect2(-22 * s, -9 * s, 44 * s, 18 * s), Pal.STEEL if i % 2 == 0 else Pal.RUST)
			draw_set_transform(Vector2.ZERO, 0.0)
		"bois":
			var base := p + Vector2(0, 30)
			draw_line(base, p + Vector2(0, -40 * s), Pal.WOOD, 9)
			draw_line(p + Vector2(0, -10 * s), p + Vector2(-30 * s, -50 * s), Pal.WOOD, 5)
			draw_line(p + Vector2(0, -22 * s), p + Vector2(28 * s, -56 * s), Pal.WOOD, 5)
			draw_line(p + Vector2(-18 * s, -32 * s), p + Vector2(-34 * s, -36 * s), Pal.WOOD, 3)
		"vivres":
			# Conserves rouillées et racines bleu-vert : la seule nourriture du monde.
			for i in 3:
				var q := p + Vector2(-16 + i * 16, 6 - (i % 2) * 10) * s
				draw_rect(Rect2(q - Vector2(7, 10) * s, Vector2(14, 20) * s), Pal.RUST)
				draw_rect(Rect2(q - Vector2(7, 3) * s, Vector2(14, 5) * s), Pal.STEEL)
			draw_circle(p + Vector2(20, 18) * s, 9 * s, Pal.MOSS_DARK)
			draw_circle(p + Vector2(24, 14) * s, 5 * s, Pal.MOSS)
		"braise":
			var pts := PackedVector2Array()
			for i in 7:
				var a: float = TAU * i / 7.0 + n.rot
				pts.append(p + Vector2(cos(a), sin(a)) * (26 + (i % 3) * 8) * s)
			draw_colored_polygon(pts, Pal.CHAR)
			var pulse: float = 0.6 + 0.4 * sin(t * 3.0 + n.rot)
			draw_line(p + Vector2(-14, -8) * s, p + Vector2(10, 6) * s, Color(Pal.EMBER, pulse), 3)
			draw_line(p + Vector2(10, 6) * s, p + Vector2(2, 20) * s, Color(Pal.EMBER, pulse), 3)


func _draw_beacon() -> void:
	draw_line(beacon + Vector2(0, 30), beacon + Vector2(0, -70), Pal.STEEL, 6)
	draw_line(beacon + Vector2(-22, 30), beacon + Vector2(0, -20), Pal.STEEL, 4)
	draw_line(beacon + Vector2(22, 30), beacon + Vector2(0, -20), Pal.STEEL, 4)
	var k := fmod(t, 1.6) / 1.6
	draw_arc(beacon + Vector2(0, -70), 20 + 70 * k, 0, TAU, 32, Color(Pal.EMBER_HOT, 1.0 - k), 3)


func _draw_base() -> void:
	# Bâtiments autour du Foyer : tourelles au nord (vers les couloirs de la nuit), palissades, récupérateurs.
	var angles := [-PI / 2 - 0.6, -PI / 2, -PI / 2 + 0.6]
	for i in 3:
		var dir := Vector2(cos(angles[i]), sin(angles[i]))
		if GS.palisades[i] > 0:
			draw_arc(CENTER, 240, angles[i] - 0.22, angles[i] + 0.22, 12, Pal.WOOD, 14.0)
		if GS.turrets[i] > 0:
			var p := CENTER + dir * 170
			draw_rect(Rect2(p - Vector2(20, 14), Vector2(40, 28)), Pal.STEEL)
			draw_line(p, p + dir * 36, Pal.ASH_LIGHT, 7)
	for i in GS.collectors:
		var a := PI / 2 + (i - (GS.collectors - 1) / 2.0) * 0.45
		var p := CENTER + Vector2(cos(a), sin(a)) * 180
		draw_rect(Rect2(p - Vector2(22, 22), Vector2(44, 44)), Pal.RUST)
		draw_circle(p, 10, Pal.STEEL)
		draw_line(p, p + Vector2(cos(t * 3 + i), sin(t * 3 + i)) * 18, Pal.BONE, 3)
	for i in 10:
		var a := TAU * i / 10.0
		draw_circle(CENTER + Vector2(cos(a), sin(a)) * 62, 15, Pal.ASH)
	for k in 3:
		var col: Color = [Pal.BLOOD_EMBER, Pal.EMBER, Pal.EMBER_HOT][k]
		var s := 1.0 - k * 0.3
		var pts := PackedVector2Array()
		for j in 7:
			var x := -40.0 + j * 13.3
			var h := 0.0 if j == 0 or j == 6 else (50.0 + 30.0 * sin(t * 7.0 + j * 1.9 + k)) * (1.0 - absf(j - 3) / 4.0)
			pts.append(CENTER + Vector2(x * s, 15 - h * s))
		pts.append(CENTER + Vector2(0, 25))
		draw_colored_polygon(pts, col)


func _draw_person(p: Vector2, c: Color, sc: float, dir: Vector2, ph: float) -> void:
	var bob := sin(ph) * 3.0
	_shadow(p + Vector2(6, 22) * sc, 20 * sc)
	# Écharpe qui flotte au vent.
	var wind := Vector2(-1.0, 0.2).rotated(sin(t * 2.0 + ph) * 0.3)
	draw_line(p + Vector2(4, -8) * sc, p + (Vector2(4, -8) + wind * 26) * sc, Color(Pal.BLOOD_EMBER, 0.9), 5 * sc)
	var body := PackedVector2Array([p + Vector2(-18, 22) * sc, p + Vector2(-10, -12) * sc, p + Vector2(10, -12) * sc, p + Vector2(18, 22) * sc])
	draw_colored_polygon(body, c)
	draw_circle(p + Vector2(0, -20 + bob) * sc, 11 * sc, c)
	draw_circle(p + (Vector2(0, -20 + bob) + dir * 4) * sc, 6 * sc, Pal.CHAR)


func _draw_glow() -> void:
	var fl := 0.92 + sin(t * 8.0) * 0.04
	var lr := GS.light_radius() * 1.35 * fl
	glow_layer.draw_texture_rect(big_glow, Rect2(CENTER - Vector2(lr, lr), Vector2(lr, lr) * 2), false, Color(Pal.EMBER, 0.38))
	glow_layer.draw_texture_rect(glow_tex, Rect2(CENTER - Vector2(120, 140), Vector2(240, 240)), false, Color(Pal.EMBER_HOT, 0.7))
	glow_layer.draw_texture_rect(glow_tex, Rect2(player - Vector2(60, 60), Vector2(120, 120)), false, Color(Pal.EMBER, 0.25))
	var fg := 0.2 + 0.6 * GS.fox_glow
	glow_layer.draw_texture_rect(glow_tex, Rect2(fox.p - Vector2(70, 70), Vector2(140, 140)), false, Color(Pal.EMBER_HOT, fg * (0.85 + 0.15 * sin(t * 5.0))))
	if fox.target != null:
		var tp: Vector2 = fox.target
		var k := fmod(t, 1.2) / 1.2
		glow_layer.draw_texture_rect(glow_tex, Rect2(tp - Vector2(40, 40) * (1 + k), Vector2(80, 80) * (1 + k)), false, Color(Pal.EMBER_HOT, 0.5 * (1.0 - k)))
	var view := Rect2(player - Vector2(600, 900), Vector2(1200, 1800))
	for n in nodes:
		if n.kind == "braise" and n.amt > 0 and view.has_point(n.p):
			glow_layer.draw_texture_rect(glow_tex, Rect2(n.p - Vector2(50, 50), Vector2(100, 100)), false, Color(Pal.EMBER, 0.45))
	if not beacon_done:
		glow_layer.draw_texture_rect(glow_tex, Rect2(beacon - Vector2(70, 140), Vector2(140, 140)), false, Color(Pal.EMBER_HOT, 0.6))


func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var sz := hud.size
	# Temps restant avant la nuit.
	var ratio := clampf(time_left / DAY_LEN, 0.0, 1.0)
	hud.draw_rect(Rect2(30, 26, sz.x - 60, 14), Color(Pal.CHAR, 0.8))
	hud.draw_rect(Rect2(30, 26, (sz.x - 60) * ratio, 14), Pal.BONE.lerp(Pal.BLOOD_EMBER, 1.0 - ratio))
	hud.draw_string(font, Vector2(30, 140), "JOUR %d · SAC %d/%d" % [GS.night, _bag_total(), bag_cap], HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Pal.BONE, 0.8))
	if cold > 0.02:
		hud.draw_rect(Rect2(30, 156, 300, 12), Color(Pal.CHAR, 0.8))
		hud.draw_rect(Rect2(30, 156, 300 * cold, 12), Color("9fd8ff"))
		hud.draw_string(font, Vector2(340, 170), "FROID", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("9fd8ff"))
	# Flèche vers le signal radio.
	if not beacon_done:
		var to := beacon - player
		if to.length() > 500:
			var dir := to.normalized()
			var c := sz / 2
			var p := c + dir * minf(sz.x, sz.y) * 0.4
			var tri := PackedVector2Array([p + dir * 22, p + dir.orthogonal() * 14, p - dir.orthogonal() * 14])
			hud.draw_colored_polygon(tri, Pal.EMBER_HOT)
			hud.draw_string(font, p + Vector2(-100, 44), "SIGNAL %dm" % int(to.length() / 10), HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Pal.EMBER_HOT)
	if GS.is_campaign():
		_draw_objectives(font, sz)
	# Flèche vers le Foyer quand on est loin.
	var tf := CENTER - player
	if tf.length() > GS.light_radius():
		var dir := tf.normalized()
		var p := sz / 2 + dir * minf(sz.x, sz.y) * 0.32
		hud.draw_circle(p, 10, Pal.EMBER)
	# Joystick.
	if joy_id != -1:
		hud.draw_circle(joy_origin, 90, Color(Pal.BONE, 0.08))
		hud.draw_arc(joy_origin, 90, 0, TAU, 40, Color(Pal.BONE, 0.3), 3)
		hud.draw_circle(joy_origin + joy_vec * 90, 34, Color(Pal.BONE, 0.35))
	if t < 4.0 and GS.night == 1 and not GS.is_campaign():
		hud.draw_string(font, Vector2(0, sz.y * 0.32), "Pose le doigt et glisse pour marcher.", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 28, Color(Pal.BONE, clampf(4.0 - t, 0.0, 1.0)))
		hud.draw_string(font, Vector2(0, sz.y * 0.32 + 40), "Récolte, puis rentre vider ton sac au feu.", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 28, Color(Pal.BONE, clampf(4.0 - t, 0.0, 1.0)))


# ---------------------------------------------------------------- campagne

func _start_campaign_day() -> void:
	var st := Campaign.step()
	if not st.is_empty():
		_play(st.get("say", []))
		_maybe_spawn_follower(st, true)
	var q := Campaign.offer_side()
	if not q.is_empty():
		subtitle.say(q.giver, "J'ai un service à te demander...", Pal.MOSS)
		_play(q.steps[0].get("say", []))
	elif not Campaign.side().is_empty():
		_maybe_spawn_follower(Campaign.side_step(), true)


func _play(lines: Array) -> void:
	for l in lines:
		var col := Pal.EMBER_HOT if l[0] in ["Radio", "Lettre"] else Pal.MOSS
		subtitle.say(l[0], l[1], col)


func _on_quest(kind: String, data: Dictionary) -> void:
	match kind:
		"step", "side_step":
			_play(data.get("say", []))
			_maybe_spawn_follower(data, false)
		"mission_done":
			banner = "MISSION ACCOMPLIE\n" + data.title.to_upper()
			banner_t = 3.5
			follower = {}
		"side_done":
			banner = "QUÊTE TERMINÉE\n" + data.title.to_upper()
			banner_t = 3.5
			follower = {}
			_play(data.get("say", []))


func _maybe_spawn_follower(st: Dictionary, at_poi: bool) -> void:
	if st.get("type", "") != "escort":
		return
	var p := player
	if at_poi:
		# Le compagnon attend là où on l'a trouvé.
		var m := Campaign.mission() if Campaign.step() == st else Campaign.side()
		var idx: int = (GS.camp.step if Campaign.step() == st else GS.camp.side_step) - 1
		if idx >= 0:
			p = Campaign.poi_pos(m.steps[idx].get("poi", ""), CENTER)
	follower = {"who": st.who, "p": p + Vector2(40, 20), "following": not at_poi}


func _objective_target(st: Dictionary) -> Variant:
	match st.get("type", ""):
		"reach":
			return Campaign.poi_pos(st.poi, CENTER)
		"escort":
			if not follower.is_empty() and not follower.following:
				return follower.p
			return CENTER
		"bring":
			return null
	return null


func _update_quest(delta: float) -> void:
	banner_t -= delta
	for st in [Campaign.step(), Campaign.side_step()]:
		if st.get("type", "") == "reach" and player.distance_to(Campaign.poi_pos(st.poi, CENTER)) < 110:
			GS.quest_notify("reach", {"poi": st.poi})
	if not follower.is_empty():
		if not follower.following and player.distance_to(follower.p) < 120:
			follower.following = true
			subtitle.say(follower.who, "Je te suis !" if follower.who != "Cendrillon" else "Ouaf ouaf !", Pal.MOSS)
		if follower.following:
			var target := player - facing * 60
			follower.p = follower.p.move_toward(target, 330 * delta)
			if follower.p.distance_to(CENTER) < DEPOSIT_R:
				var who: String = follower.who
				follower = {}
				if who != "Cendrillon" and not who in GS.colonists:
					GS.colonists.append(who)
					agents.append({"name": who, "p": CENTER, "to": CENTER, "wait": 1.0})
				GS.quest_notify("escort", {"who": who})


func _draw_pois() -> void:
	var font := ThemeDB.fallback_font
	var targets: Array = []
	for st in [Campaign.step(), Campaign.side_step()]:
		if st.get("type", "") == "reach":
			targets.append(st.poi)
	var pois: Dictionary = Campaign.chapter().pois
	for id in pois:
		var p := Campaign.poi_pos(id, CENTER)
		# Chaque lieu est une grande ruine reconnaissable.
		draw_rect(Rect2(p - Vector2(90, 60), Vector2(180, 120)), Color(Pal.CHAR, 0.85), false, 14.0)
		draw_rect(Rect2(p - Vector2(60, 100), Vector2(30, 50)), Color(Pal.CHAR, 0.85))
		if id in targets:
			var k := fmod(t, 1.4) / 1.4
			var main: bool = Campaign.step().get("poi", "") == id
			var c: Color = Pal.EMBER_HOT if main else Pal.MOSS
			draw_arc(p, 60 + 80 * k, 0, TAU, 40, Color(c, 1.0 - k), 4.0)
			draw_string(font, p + Vector2(-200, -120), pois[id].name.to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 400, 26, c)


func _draw_objectives(font: Font, sz: Vector2) -> void:
	var y := 200.0
	var m := Campaign.mission()
	var st := Campaign.step()
	if not st.is_empty():
		var txt: String = st.goal
		if st.type == "bring":
			var parts: Array = []
			for k in st.res:
				parts.append("%d/%d" % [mini(GS.camp.progress.get(k, 0), st.res[k]), st.res[k]])
			txt += "  (" + ", ".join(parts) + ")"
		hud.draw_rect(Rect2(20, y - 30, sz.x - 40, 74), Color(0.04, 0.035, 0.035, 0.7))
		hud.draw_string(font, Vector2(36, y - 4), m.title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Pal.EMBER)
		hud.draw_string(font, Vector2(36, y + 30), txt, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 72, 26, Pal.BONE)
		y += 84
		_draw_target_arrow(font, sz, _objective_target(st), Pal.EMBER_HOT)
	var ss := Campaign.side_step()
	if not ss.is_empty():
		hud.draw_string(font, Vector2(36, y + 6), "◇ " + ss.goal, HORIZONTAL_ALIGNMENT_LEFT, sz.x - 72, 22, Pal.MOSS)
		_draw_target_arrow(font, sz, _objective_target(ss), Pal.MOSS)
	if banner_t > 0:
		var a := clampf(banner_t, 0.0, 1.0)
		hud.draw_rect(Rect2(0, sz.y * 0.42, sz.x, 130), Color(0, 0, 0, 0.6 * a))
		hud.draw_multiline_string(font, Vector2(0, sz.y * 0.42 + 50), banner, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 38, 2, Color(Pal.EMBER_HOT, a))


func _draw_target_arrow(font: Font, sz: Vector2, target: Variant, c: Color) -> void:
	if target == null:
		return
	var to: Vector2 = target - player
	if to.length() < 400:
		return
	var dir := to.normalized()
	var p := sz / 2 + dir * minf(sz.x, sz.y) * 0.42
	hud.draw_colored_polygon(PackedVector2Array([p + dir * 24, p + dir.orthogonal() * 15, p - dir.orthogonal() * 15]), c)
	hud.draw_string(font, p + Vector2(-100, 46), "%dm" % int(to.length() / 10), HORIZONTAL_ALIGNMENT_CENTER, 200, 20, c)


# ---------------------------------------------------------------- Braise, le renard

func _update_fox(delta: float) -> void:
	var target := player + Vector2(-45, 35)
	var speed := 300.0 * (0.4 + 0.6 * GS.fox_glow)
	if fox.p.distance_to(target) > 30:
		fox.p = fox.p.move_toward(target, speed * delta)
		fox.ph += delta * 12.0
	# La cendre éteint sa fourrure hors de la lumière ; le Foyer la ranime.
	if fox.p.distance_to(CENTER) > GS.light_radius():
		GS.fox_glow = maxf(0.15, GS.fox_glow - delta / 90.0)
	elif fox.p.distance_to(CENTER) < DEPOSIT_R * 1.3:
		GS.fox_glow = minf(1.0, GS.fox_glow + delta / 4.0)
	# Il flaire la ressource la plus proche, en priorité les braises.
	fox.sniff -= delta
	if fox.sniff <= 0:
		fox.sniff = 1.5
		fox.target = null
		var bd := 650.0 * (0.5 + 0.5 * GS.fox_glow)
		for n in nodes:
			if n.amt <= 0:
				continue
			var d := player.distance_to(n.p) * (0.6 if n.kind == "braise" else 1.0)
			if d < bd and d > 90:
				bd = d
				fox.target = n.p
	fox.yip -= delta
	if fox.yip <= 0 and fox.target != null and voice_cd <= 0:
		fox.yip = 25.0
		subtitle.say("Braise", "* le renard tend le museau et jappe *", Pal.EMBER_HOT)
	if GS.fox_glow < 0.3 and fox.yip <= 0:
		fox.yip = 30.0
		subtitle.say("Maëlle", "La lueur de Braise faiblit. Ramène-le au feu.", Pal.MOSS)


func _draw_fox(p: Vector2, ph: float, glow: float) -> void:
	var fur := Pal.EMBER.lerp(Pal.ASH_LIGHT, 1.0 - glow)
	var bob := sin(ph) * 2.0
	_shadow(p + Vector2(4, 14), 18)
	# Queue en panache, qui ondule.
	var tail := PackedVector2Array([p + Vector2(-14, 2), p + Vector2(-34, -6 + sin(t * 4.0) * 6), p + Vector2(-40, 4 + sin(t * 4.0) * 6), p + Vector2(-16, 8)])
	draw_colored_polygon(tail, fur)
	draw_circle(p + Vector2(-38, 1 + sin(t * 4.0) * 6), 4, Pal.BONE)
	# Corps et tête.
	draw_set_transform(p + Vector2(0, bob), 0.0, Vector2(1.5, 0.8))
	draw_circle(Vector2.ZERO, 11, fur)
	draw_set_transform(Vector2.ZERO, 0.0)
	var h := p + Vector2(16, -6 + bob)
	draw_circle(h, 8, fur)
	draw_colored_polygon(PackedVector2Array([h + Vector2(-5, -5), h + Vector2(-2, -15), h + Vector2(1, -5)]), fur)
	draw_colored_polygon(PackedVector2Array([h + Vector2(1, -5), h + Vector2(5, -14), h + Vector2(7, -3)]), fur)
	draw_colored_polygon(PackedVector2Array([h + Vector2(5, -2), h + Vector2(14, 2), h + Vector2(5, 4)]), fur)
	draw_circle(h + Vector2(3, -2), 1.6, Pal.CHAR)
	for k in 4:
		draw_line(p + Vector2(-8 + k * 6, 6 + bob), p + Vector2(-8 + k * 6 + sin(ph + k) * 3, 15), fur, 3)
