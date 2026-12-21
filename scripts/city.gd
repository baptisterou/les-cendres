## Grisaille, la ville ouverte. Une ville immense générée morceau par morceau autour du joueur :
## la même graine redonne la même ville, et on ne peut jamais tout en voir.
## À pied ou en véhicule, on fouille, on aide (ou pas) les survivants, on brûle les nids de Calcinés.
extends Node2D

const Pal = preload("res://scripts/pal.gd")
const UI = preload("res://scripts/ui.gd")
const Ash = preload("res://scripts/ash.gd")
const Subtitle = preload("res://scripts/subtitle.gd")
const Chunk = preload("res://scripts/city/chunk.gd")
const Districts = preload("res://scripts/city/districts.gd")
const Quests = preload("res://scripts/city/quests.gd")
const Sfx = preload("res://scripts/city/sfx.gd")

const BLOCK := 640.0
const CH := BLOCK * 4.0
const LIMIT := 40           # morceaux de chaque côté : 320 × 320 pâtés de maisons
const CYCLE := 480.0        # durée d'une journée complète, en secondes
const SAVE_PATH := "user://grisaille.save"

const ASSETS := ["ash", "asphalt", "barrel_blue", "barrel_red", "bench", "bush_0", "bush_1", "bush_2", "bush_3", "bush_4",
	"calcine", "calcine_big", "campfire", "car_moto_0", "car_moto_1", "car_pompiers_0", "container_blue", "container_green",
	"container_orange", "crate", "dirt", "fountain", "fox", "grass", "lamp", "milice", "pavers", "player", "puddle0", "puddle1",
	"puddle2", "radio_relay", "roof_gravel", "roof_gravel_warm", "roof_metal_grey", "roof_metal_teal", "roof_moss", "roof_slate",
	"roof_terracotta", "survivor_0", "survivor_1", "survivor_2", "survivor_3", "survivor_4", "survivor_5", "tent_teal",
	"tent_yellow", "water"]

## Véhicules : vitesse max, accélération, maniabilité, nombre de variantes de couleur, solidité.
const CARS := {
	"berline": {"name": "Berline", "max": 620.0, "acc": 460.0, "turn": 2.7, "n": 5, "hp": 100.0},
	"buggy": {"name": "Buggy", "max": 680.0, "acc": 580.0, "turn": 3.3, "n": 5, "hp": 80.0},
	"pickup": {"name": "Pick-up", "max": 580.0, "acc": 400.0, "turn": 2.3, "n": 5, "hp": 140.0},
	"van": {"name": "Fourgon", "max": 520.0, "acc": 330.0, "turn": 2.0, "n": 5, "hp": 160.0},
	"moto": {"name": "Moto", "max": 800.0, "acc": 740.0, "turn": 4.2, "n": 2, "hp": 50.0},
	"pompiers": {"name": "Camion de pompiers", "max": 480.0, "acc": 280.0, "turn": 1.8, "n": 1, "hp": 260.0},
}
const CAR_PICK := ["berline", "berline", "buggy", "pickup", "van", "moto", "pickup", "berline", "buggy", "van"]

## Butin de chaque lieu fouillable.
const LOOT := {
	"pharmacie": {"medicaments": 2, "ferraille": 2},
	"station": {"carburant": 2, "ferraille": 3},
	"jardin": {"conserves": 2, "vivres": 3},
	"convoi": {"ferraille": 8, "carburant": 1},
	"planque": {"ferraille": 12, "braise": 2},
	"relais": {"braise": 1},
}
const GIVER_KINDS := ["camp", "marche", "eglise"]
const POI_NAMES := {
	"foyer": "Le Foyer", "camp": "Camp de survivants", "marche": "Marché", "eglise": "Église-refuge", "pharmacie": "Pharmacie",
	"station": "Station-service", "jardin": "Jardin sauvage", "nid": "Nid de Calcinés", "convoi": "Convoi abandonné",
	"relais": "Relais radio", "planque": "Planque de la Milice", "garage": "Garage de Joss", "relais_aube": "Relais de l'Aube",
	"bastion": "Bastion de la Milice", "hopital": "Hôpital Saint-Brasier",
}
const INV_NAMES := {"ferraille": "ferraille", "braise": "braise", "vivres": "vivres", "medicaments": "médicaments", "carburant": "essence", "conserves": "conserves"}

## L'histoire principale : chaque étape a un lieu et un objectif.
const MAIN_TITLES := ["Le réveil", "Le garage de Joss", "L'hôpital assiégé", "Retour au Foyer", "Une voix dans la radio", "Le péage de la Milice", "Fin du chapitre"]
const MAIN := [
	{"goal": "Écoute Maëlle, au Foyer", "at": Vector2i(0, 0)},
	{"goal": "Va au garage de Joss", "at": Vector2i(5, -3)},
	{"goal": "Sauve les survivants de l'hôpital", "at": Vector2i(-3, -12)},
	{"goal": "Rentre au Foyer", "at": Vector2i(0, 0)},
	{"goal": "Écoute le relais radio", "at": Vector2i(-7, 6)},
	{"goal": "Affronte la Milice au Bastion", "at": Vector2i(11, 9)},
	{"goal": "Chapitre 1 terminé. Grisaille t'appartient", "at": Vector2i(999, 999)},
]

var seed := 7331
var tex := {}
var glow_tex: Texture2D
var chunks := {}            # Vector2i -> morceau
var solid_index := {}       # Vector2i (pâté) -> Array de Rect2
var water_index := {}
var poi_cache := {}
var cars: Array = []
var walkers: Array = []
var foes: Array = []
var nests := {}             # id -> {p, hp, t}
var shots: Array = []
var fx: Array = []
var npcs: Array = []        # survivants autour des feux de camp

var player := Vector2(320, 40)
var facing := Vector2.DOWN
var walk_ph := 0.0
var hp := 100.0
var hurt_t := 0.0
var in_car = null
var fox := Vector2(280, 60)
var fox_face := Vector2.RIGHT
var follower = null         # survivant qu'on raccompagne
var inv := {"ferraille": 5, "braise": 0, "vivres": 2, "medicaments": 0, "carburant": 0, "conserves": 0}
var gun_lv := 1
var looted := {}
var cleared := {}
var quests: Array = []
var given := {}             # id du lieu -> nombre de quêtes déjà données
var main_step := 0
var flags := {}
var clock := 0.3            # 0 minuit · 0.5 midi
var kills := 0
var t := 0.0
var shoot_cd := 0.0
var spawn_cd := 0.0
var save_cd := 10.0
var district := ""
var district_t := 0.0
var banner := {"title": "", "sub": "", "t": 0.0}
var paused := false
var intro_done := false
var tut := 0                # étape du début guidé (4 = terminé)
var tut_walk := 0.0
var buggy = null
var tracked := "main"         # mission suivie : "main" ou id d'une quête
var journal: PanelContainer
var journal_btn: Button
var quest_seq := 0

var joy_id := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var brake_held := false

var cam: Camera2D
var ents: Node2D
var marks: Node2D
var sfx: Node
var clouds: ColorRect
var glow: Node2D
var sky: CanvasModulate
var hud: Control
var subtitle: Control
var action_btn: Button
var brake_btn: Button
var choice_box: PanelContainer
var action_kind := ""
var action_target = null


## Étalonnage plus lumineux que le reste du jeu : Grisaille est une ville où la vie revient.
func post_params() -> Dictionary:
	return {"vignette": 0.3, "grain": 0.012, "warmth": 0.9, "aberration": 0.0, "saturation": 1.28}


func _ready() -> void:
	for n in ASSETS:
		tex[n] = load("res://assets/city/%s.png" % n)
	for k in ["berline", "buggy", "pickup", "van"]:
		for i in 5:
			tex["car_%s_%d" % [k, i]] = load("res://assets/city/car_%s_%d.png" % [k, i])
	for i in 6:
		for j in 2:
			tex["tree_%d_%d" % [i, j]] = load("res://assets/city/tree_%d_%d.png" % [i, j])
	glow_tex = Pal.radial(128, Color.WHITE, 0.0)
	_load()
	sfx = Sfx.new()
	add_child(sfx)

	sky = CanvasModulate.new()
	add_child(sky)
	ents = Node2D.new()
	ents.z_index = 1
	ents.draw.connect(_draw_ents)
	add_child(ents)
	marks = Node2D.new()
	marks.z_index = 6
	marks.draw.connect(_draw_marks)
	add_child(marks)
	var cloud_layer := CanvasLayer.new()
	cloud_layer.layer = 1
	add_child(cloud_layer)
	clouds = Pal.shader_rect("res://shaders/clouds.gdshader", {"noise": Pal.noise_tex(256, 0.01, 21)})
	clouds.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clouds.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cloud_layer.add_child(clouds)
	var glow_layer := CanvasLayer.new()
	glow_layer.layer = 1
	glow_layer.follow_viewport_enabled = true
	add_child(glow_layer)
	glow = Node2D.new()
	glow.material = Pal.add_material()
	glow.draw.connect(_draw_glow)
	glow_layer.add_child(glow)
	cam = Camera2D.new()
	cam.position = player
	cam.position_smoothing_enabled = true
	cam.position_smoothing_speed = 6.0
	cam.zoom = Vector2(1.05, 1.05)
	add_child(cam)
	cam.make_current()

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	var ash := Ash.new()
	ash.count = 22
	ash.tint = Color(1.0, 0.86, 0.92, 0.7)  # pollen et pétales plutôt que cendre
	layer.add_child(ash)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)
	subtitle = Subtitle.new()
	subtitle.y_ratio = 0.66
	layer.add_child(subtitle)

	action_btn = UI.button("MONTER", _action, 28)
	action_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action_btn.offset_left = -270
	action_btn.offset_top = -250
	action_btn.offset_right = -30
	action_btn.offset_bottom = -160
	layer.add_child(action_btn)
	brake_btn = UI.button("FREIN", func(): pass, 28)
	brake_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	brake_btn.offset_left = -270
	brake_btn.offset_top = -140
	brake_btn.offset_right = -30
	brake_btn.offset_bottom = -50
	brake_btn.button_down.connect(func(): brake_held = true)
	brake_btn.button_up.connect(func(): brake_held = false)
	layer.add_child(brake_btn)
	journal_btn = UI.button("MISSIONS", _toggle_journal, 22)
	journal_btn.custom_minimum_size = Vector2(0, 60)
	journal_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	journal_btn.offset_left = -228
	journal_btn.offset_right = -14
	journal_btn.offset_top = 232
	journal_btn.offset_bottom = 292
	layer.add_child(journal_btn)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.08, 0.1, 0.97)
	sb.border_color = Color(1, 0.83, 0.45, 0.7)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(26)
	journal = PanelContainer.new()
	journal.add_theme_stylebox_override("panel", sb)
	journal.visible = false
	layer.add_child(journal)
	choice_box = PanelContainer.new()
	choice_box.add_theme_stylebox_override("panel", sb)
	choice_box.visible = false
	layer.add_child(choice_box)

	var args := OS.get_cmdline_user_args()
	if "--late" in args:
		clock = 0.8
	_stream_chunks(true)
	if main_step == 0 and not intro_done:
		# Un buggy attend devant le Foyer.
		var bp := player + Vector2(170, 0)
		cars = cars.filter(func(c): return c.p.distance_to(bp) > 170)
		buggy = _make_car(bp, 0.0, "buggy", 2, "free")
		cars.append(buggy)
		_intro()
	if "--horde" in args:
		for i in 8:
			_spawn_foe(player + Vector2(randf_range(-500, 500), randf_range(-700, -300)), i == 0)


# ---------------------------------------------------------------- monde par morceaux

func _chunk_key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CH), floori(p.y / CH))


func _stream_chunks(all := false) -> void:
	var pk := _chunk_key(player)
	var made := 0
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k := pk + Vector2i(dx, dy)
			if chunks.has(k) or absi(k.x) > LIMIT or absi(k.y) > LIMIT:
				continue
			if made > 0 and not all:
				return  # un morceau par image : pas d'à-coup
			_load_chunk(k)
			made += 1
	for k in chunks.keys():
		if absi(k.x - pk.x) > 2 or absi(k.y - pk.y) > 2:
			_unload_chunk(k)


func _load_chunk(k: Vector2i) -> void:
	var c := Chunk.new()
	c.setup(k.x, k.y, seed, tex)
	chunks[k] = c
	add_child(c)
	for b in c.buildings:
		_index(solid_index, b.r)
	for r in c.solids:
		_index(solid_index, r)
	for w in c.water:
		if w.size.x > 0:
			_index(water_index, w)
	for s in c.spawn_cars:
		var pick: int = s.pick
		var kind: String = CAR_PICK[pick % CAR_PICK.size()]
		if pick % 53 == 0:
			kind = "pompiers"
		var car := _make_car(s.p, s.a, kind, (pick / 7) % int(CARS[kind].n), k)
		if s.get("wreck", false):
			car.hp = 0.0
		if pick % 2 == 0 and not _solid(car.p, 30):
			cars.append(car)
	for w in c.spawn_walkers:
		var wp: int = w.pick
		if wp % 3 != 0:
			continue
		walkers.append({"p": w.p, "d": Vector2.RIGHT if wp % 2 == 0 else Vector2.LEFT, "ph": randf() * TAU, "tex": "survivor_%d" % (wp % 6), "chunk": k})
	for poi in c.pois:
		if poi.kind == "nid" and not cleared.has(poi.id):
			nests[poi.id] = {"p": poi.p, "hp": 40.0, "t": 0.0, "chunk": k}
		if poi.kind in GIVER_KINDS or poi.kind == "foyer" or poi.kind == "garage":
			var n := 3 if poi.kind != "foyer" else 2
			for i in n:
				var a := i * TAU / n + 0.6
				var dir := Vector2(cos(a), sin(a))
				npcs.append({"p": poi.p + dir * 80.0, "face": -dir, "tex": "survivor_%d" % ((int(poi.p.x) / 7 + i) % 6), "chunk": k})


func _unload_chunk(k: Vector2i) -> void:
	var c: Node2D = chunks[k]
	for b in c.buildings:
		_unindex(solid_index, b.r)
	for r in c.solids:
		_unindex(solid_index, r)
	for w in c.water:
		if w.size.x > 0:
			_unindex(water_index, w)
	cars = cars.filter(func(car): return car == in_car or not (typeof(car.owner) == TYPE_VECTOR2I and car.owner == k))
	walkers = walkers.filter(func(w): return w.chunk != k)
	npcs = npcs.filter(func(n): return n.chunk != k)
	for id in nests.keys():
		if nests[id].chunk == k:
			nests.erase(id)
	chunks.erase(k)
	c.queue_free()


func _index(idx: Dictionary, r: Rect2) -> void:
	var a := Vector2i(floori(r.position.x / BLOCK), floori(r.position.y / BLOCK))
	var b := Vector2i(floori(r.end.x / BLOCK), floori(r.end.y / BLOCK))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var key := Vector2i(x, y)
			if not idx.has(key):
				idx[key] = []
			idx[key].append(r)


func _unindex(idx: Dictionary, r: Rect2) -> void:
	var a := Vector2i(floori(r.position.x / BLOCK), floori(r.position.y / BLOCK))
	var b := Vector2i(floori(r.end.x / BLOCK), floori(r.end.y / BLOCK))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			idx.erase(Vector2i(x, y))


func _solid(p: Vector2, rad: float) -> bool:
	var lim := LIMIT * CH
	if absf(p.x) > lim or absf(p.y) > lim:
		return true
	var key := Vector2i(floori(p.x / BLOCK), floori(p.y / BLOCK))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for r in solid_index.get(key + Vector2i(dx, dy), []):
				if r.grow(rad).has_point(p):
					return true
	return false


func _in_water(p: Vector2) -> bool:
	for r in water_index.get(Vector2i(floori(p.x / BLOCK), floori(p.y / BLOCK)), []):
		if r.has_point(p):
			return true
	return false


func _poi_kind(b: Vector2i) -> String:
	if not poi_cache.has(b):
		poi_cache[b] = Chunk.poi_at(seed, b.x, b.y)
	return poi_cache[b]


static func block_center(b: Vector2i) -> Vector2:
	return Vector2(b) * BLOCK + Vector2(BLOCK, BLOCK) * 0.5


func _block_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / BLOCK), floori(p.y / BLOCK))


## Le lieu d'un type donné le plus proche (cherché sans charger la ville).
func _nearest_poi(kind: String, from: Vector2, radius := 14) -> Vector2i:
	var c := _block_of(from)
	var best := Vector2i(9999, 9999)
	var bd := INF
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			var b := c + Vector2i(dx, dy)
			var id := "%d_%d" % [b.x, b.y]
			if _poi_kind(b) == kind and not cleared.has(id) and not looted.has(id):
				var d := Vector2(dx, dy).length()
				if d < bd:
					bd = d
					best = b
	return best


func _make_car(p: Vector2, a: float, kind: String, variant: int, owner) -> Dictionary:
	return {"p": p, "a": a, "v": 0.0, "kind": kind, "tex": "car_%s_%d" % [kind, variant], "hp": CARS[kind].hp, "owner": owner}


func _car_size(c: Dictionary) -> Vector2:
	var tx: Texture2D = tex.get(c.tex)
	return tx.get_size() * 0.5 if tx else Vector2(130, 70)


# ---------------------------------------------------------------- commandes

func _unhandled_input(event: InputEvent) -> void:
	if paused:
		return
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


func _find_action() -> void:
	action_kind = ""
	action_target = null
	if in_car != null:
		action_kind = "DESCENDRE"
		return
	var best := 9999.0
	if tut < 2:
		return
	for k in chunks:
		for poi in chunks[k].pois:
			var d: float = player.distance_to(poi.p)
			if d > 230 or d > best:
				continue
			var kind: String = poi.kind
			if kind == "foyer":
				best = d
				action_kind = "AMÉLIORER"
				action_target = poi
			elif kind in GIVER_KINDS and _quest_from(poi.id) == null and given.get(poi.id, 0) < 3:
				best = d
				action_kind = "PARLER"
				action_target = poi
			elif LOOT.has(kind) and not looted.has(poi.id):
				best = d
				action_kind = "FOUILLER"
				action_target = poi
			elif kind == "garage" and main_step > 1:
				best = d
				action_kind = "RÉPARER"
				action_target = poi
	for c in cars:
		var dc: float = player.distance_to(c.p) - _car_size(c).x * 0.3
		if dc < 70 and dc < best - 60 and c.hp > 0:
			best = dc
			action_kind = "MONTER"
			action_target = c


func _action() -> void:
	if paused:
		return
	match action_kind:
		"DESCENDRE":
			var side := Vector2.RIGHT.rotated(in_car.a + PI / 2) * (_car_size(in_car).y * 0.5 + 26)
			player = in_car.p + side if not _solid(in_car.p + side, 14) else in_car.p - side
			in_car.v *= 0.3
			in_car.owner = "free"
			in_car = null
			fox = player + Vector2(-30, 20)
		"MONTER":
			sfx.play("yip", -6.0)
			in_car = action_target
			in_car.owner = "free"
		"PARLER":
			_give_quest(action_target)
		"FOUILLER":
			_loot(action_target)
		"AMÉLIORER":
			var cost := 15 * gun_lv
			hp = 100.0
			if inv.ferraille >= cost and gun_lv < 6:
				inv.ferraille -= cost
				gun_lv += 1
				_banner("BRAISEUSE NIVEAU %d" % gun_lv, "Plus de dégâts, cadence plus rapide")
				_save()
			elif gun_lv >= 6:
				subtitle.say("Maëlle", "Ta Braiseuse est au maximum. Repose-toi un peu.", Pal.MOSS)
			else:
				subtitle.say("Maëlle", "Repose-toi. Pour améliorer la Braiseuse, il me faut %d ferraille." % cost, Pal.MOSS)
		"RÉPARER":
			var near = null
			for c in cars:
				if c.p.distance_to(player) < 400:
					near = c
			if near != null and inv.ferraille >= 5:
				inv.ferraille -= 5
				near.hp = CARS[near.kind].hp
				subtitle.say("Joss", "Et voilà, comme neuve. Enfin, comme avant.", Pal.EMBER_HOT)
			else:
				subtitle.say("Joss", "Amène-moi une caisse et 5 ferraille.", Pal.EMBER_HOT)


# ---------------------------------------------------------------- boucle

func _process(delta: float) -> void:
	t += delta
	hud.size = get_viewport_rect().size
	subtitle.visible = not paused
	if paused:
		hud.queue_redraw()
		return
	clock = fposmod(clock + delta / CYCLE, 1.0)
	var input := joy_vec
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb != Vector2.ZERO:
		input = kb
	if GS.autoplay:
		input = _autopilot()
		_ui_test()
		if "--storytest" in OS.get_cmdline_user_args():
			_story_test()
	if in_car != null:
		_drive(in_car, input, delta)
		player = in_car.p
		if in_car.hp <= 0:
			subtitle.say("Toi", "Elle a rendu l'âme. Je continue à pied.", Pal.BONE)
			action_kind = "DESCENDRE"
			_action()
	else:
		_walk(input, delta)
		_shoot(delta)
	_stream_chunks()
	_update_cars(delta)
	_update_walkers(delta)
	_update_foes(delta)
	_update_nests(delta)
	_update_shots(delta)
	_update_fox(delta)
	_update_quests(delta)
	if tut < 4:
		_update_tut(delta)
	_check_story()
	_find_action()
	if tut < 3 and action_kind != "MONTER":
		action_kind = ""
	hurt_t = maxf(0.0, hurt_t - delta)
	if hp <= 0.0:
		_die()
	elif _nearest_foe(450.0) == null:
		hp = minf(100.0, hp + delta * 4.0)
	var pb := _block_of(player)
	var dname: String = Districts.D[Districts.at_block(seed, pb.x, pb.y)].name
	if dname != district:
		district = dname
		district_t = 3.0
	save_cd -= delta
	if save_cd <= 0:
		save_cd = 15.0
		_save()

	action_btn.visible = action_kind != ""
	action_btn.text = action_kind
	brake_btn.visible = in_car != null
	sky.color = _sky_color()
	sfx.update(speed_now(), in_car != null, night_amount(), 1.0 if _nearest_foe(500) != null else 0.0)
	cam.position = player
	var vsz := get_viewport_rect().size
	clouds.material.set_shader_parameter("cam", cam.get_screen_center_position())
	clouds.material.set_shader_parameter("view", vsz / cam.zoom)
	clouds.material.set_shader_parameter("strength", 0.24 * (1.0 - night_amount()))
	var speed: float = absf(in_car.v) if in_car != null else 0.0
	var z := lerpf(1.05, 0.66, clampf(speed / 700.0, 0.0, 1.0))
	cam.zoom = cam.zoom.lerp(Vector2(z, z), delta * 1.5)
	banner.t = maxf(0.0, banner.t - delta)
	district_t = maxf(0.0, district_t - delta)
	ents.queue_redraw()
	marks.queue_redraw()
	glow.queue_redraw()
	hud.queue_redraw()


func _story_test() -> void:
	if fmod(t, 3.0) < 0.02 and main_step < MAIN.size() - 1:
		in_car = null
		player = block_center(MAIN[main_step].at) + Vector2(0, -200)
		print("story step ", main_step, " flags ", flags)
	if flags.get("horde", false):
		for f in foes:
			f.hp -= 1.0
	if main_step == 6 and fmod(t, 2.0) < 0.02:
		if quests.is_empty():
			# Cherche un donneur de quête dans le monde chargé.
			for k in chunks:
				for poi in chunks[k].pois:
					if poi.kind in GIVER_KINDS and given.get(poi.id, 0) < 3 and quests.size() < 3:
						_give_quest(poi)
			if quests.is_empty():
				player += Vector2(CH, 0)
			for q in quests:
				print("quest ", q.type, " ", q.goal)
		else:
			var q: Dictionary = quests[0]
			var tg = _quest_target(q)
			if q.type == "race" and in_car == null:
				in_car = _make_car(player, 0.0, "buggy", 0, "free")
				cars.append(in_car)
			if q.type == "hunt":
				for i in 3:
					_notify("kill")
			if tg != null:
				player = tg
				if in_car != null:
					in_car.p = tg
			if q.type == "fetch" and fmod(t, 4.0) < 0.05:
				inv[q.item] = inv.get(q.item, 0) + 1
			if q.type == "clear" and nests.has(q.nest):
				nests[q.nest].hp = 0
			print("quest ", q.type, " left ", quests.size(), " inv ", inv)
	if fmod(t, 5.0) < 0.02 and action_kind != "":
		print("action ", action_kind)
		_action()


func _ui_test() -> void:
	var args := OS.get_cmdline_user_args()
	if "--offer" in args and t > 2.0 and not flags.has("t_offer"):
		flags.t_offer = true
		for k in chunks:
			for poi in chunks[k].pois:
				if poi.kind in GIVER_KINDS and not flags.has("t_given"):
					flags.t_given = true
					player = poi.p + Vector2(0, 300)
					_give_quest(poi)
	if "--journal" in args and t > 5.0 and not flags.has("t_j"):
		flags.t_j = true
		_toggle_journal()


func _autopilot() -> Vector2:
	if t > 1.0 and in_car == null and action_kind == "MONTER" and t < 20.0 and not "--foot" in OS.get_cmdline_user_args():
		_action()
	return Vector2(sin(t * 0.25), -cos(t * 0.17)).normalized() * 0.9


## 0 en plein jour, 1 au cœur de la nuit.
func speed_now() -> float:
	return absf(in_car.v) if in_car != null else 0.0


func night_amount() -> float:
	var d := absf(clock - 0.5) * 2.0
	return smoothstep(0.45, 0.62, d)


func _sky_color() -> Color:
	var keys := [
		[0.0, Color(0.30, 0.34, 0.58)], [0.2, Color(0.36, 0.38, 0.62)], [0.27, Color(1.0, 0.80, 0.76)],
		[0.35, Color(1.0, 0.97, 0.92)], [0.65, Color(1.0, 1.0, 0.98)], [0.74, Color(1.0, 0.78, 0.6)],
		[0.8, Color(0.42, 0.40, 0.64)], [1.0, Color(0.30, 0.34, 0.58)]]
	for i in keys.size() - 1:
		var a: Array = keys[i]
		var b: Array = keys[i + 1]
		if clock >= a[0] and clock <= b[0]:
			var c: Color = a[1]
			return c.lerp(b[1], (clock - a[0]) / (b[0] - a[0]))
	return Color.WHITE


func _walk(input: Vector2, delta: float) -> void:
	if input.length() > 0.1:
		facing = input.normalized()
		walk_ph += delta * 11.0
		var sp := 250.0 if not _in_water(player) else 120.0
		var step := input * sp * delta
		if not _solid(player + Vector2(step.x, 0), 14):
			player.x += step.x
		if not _solid(player + Vector2(0, step.y), 14):
			player.y += step.y


## Conduite arcade : le véhicule tourne vers la direction du joystick et accélère selon son inclinaison.
func _drive(c: Dictionary, input: Vector2, delta: float) -> void:
	var spec: Dictionary = CARS[c.kind]
	if input.length() > 0.2:
		var want := input.angle()
		var diff := wrapf(want - c.a, -PI, PI)
		var reverse: bool = absf(diff) > 2.4 and c.v < 60.0
		if reverse:
			c.v = move_toward(c.v, -spec.max * 0.35, spec.acc * delta)
		else:
			var steer: float = clampf(diff * 1.6, -1.0, 1.0) * spec.turn * clampf(absf(c.v) / 160.0, 0.0, 1.0)
			c.a += steer * delta
			var top: float = spec.max * input.length() * (1.0 - absf(diff) / PI * 0.6)
			if _in_water(c.p):
				top *= 0.35
			c.v = move_toward(c.v, top, spec.acc * delta)
	else:
		c.v = move_toward(c.v, 0.0, 300.0 * delta)
	if brake_held:
		c.v = move_toward(c.v, 0.0, 1200.0 * delta)


func _update_cars(delta: float) -> void:
	for c in cars:
		if c.v == 0.0:
			continue
		var fwd := Vector2.RIGHT.rotated(c.a)
		var sz := _car_size(c)
		var next: Vector2 = c.p + fwd * c.v * delta
		var nose: Vector2 = next + fwd * signf(c.v) * sz.x * 0.4
		if _solid(nose, sz.y * 0.35) or _solid(next, sz.y * 0.4):
			if absf(c.v) > 250:
				c.hp -= absf(c.v) * 0.025
				_burst(nose, Color("ffd27a"), 8)
				if c == in_car:
					sfx.play("crash", -4.0, 1.0, 0.3)
			c.v = -c.v * 0.25
		else:
			c.p = next
		for o in cars:
			if o != c and o.p.distance_to(c.p) < sz.y * 0.9 + 10:
				var push: Vector2 = (o.p - c.p).normalized()
				if not _solid(o.p + push * 4.0, 20):
					o.p += push * 4.0
				if fwd.dot(push) * signf(c.v) > 0.3:
					if not _solid(o.p + push * absf(c.v) * delta, 20):
						o.p += push * absf(c.v) * delta * 0.9
					if absf(c.v) > 250:
						c.hp -= 0.5
					c.v *= 0.97
		if c != in_car:
			c.v = move_toward(c.v, 0.0, 400.0 * delta)
	# On oublie les voitures abandonnées très loin.
	cars = cars.filter(func(c): return c == in_car or typeof(c.owner) == TYPE_VECTOR2I or c.p.distance_to(player) < 9000)


func _update_walkers(delta: float) -> void:
	for w in walkers:
		w.ph += delta * 6.0
		var threat = _nearest_foe_to(w.p, 300.0)
		var sp := 60.0
		if threat != null:
			w.d = (w.p - threat.p).normalized()
			sp = 170.0
		var next: Vector2 = w.p + w.d * sp * delta
		if _solid(next, 10) or randf() < 0.002:
			w.d = w.d.rotated(PI / 2 * (1 if randf() < 0.5 else -1))
		else:
			w.p = next
		if in_car != null and absf(in_car.v) > 150 and w.p.distance_to(in_car.p) < 120:
			w.p += (w.p - in_car.p).normalized() * 320.0 * delta


# ---------------------------------------------------------------- Calcinés et Milice

func _nearest_foe(r: float):
	return _nearest_foe_to(player, r)


func _nearest_foe_to(p: Vector2, r: float):
	var best = null
	var bd := r
	for f in foes:
		var d: float = f.p.distance_to(p)
		if d < bd:
			bd = d
			best = f
	return best


func _horde_left() -> int:
	var n := 0
	for f in foes:
		if f.get("horde", false):
			n += 1
	return n


func _spawn_foe(p: Vector2, big := false, kind := "calcine") -> Dictionary:
	var life := 6.0
	if kind == "calcine":
		life = 14.0 if big else 3.0
	var f := {"p": p, "hp": life, "big": big, "kind": kind, "ph": randf() * TAU, "v": Vector2.ZERO, "flash": 0.0, "cd": 1.0, "horde": false}
	foes.append(f)
	return f


func _update_foes(delta: float) -> void:
	var n := night_amount()
	spawn_cd -= delta
	var cap := int(lerpf(3.0, 16.0, n))
	if spawn_cd <= 0.0 and foes.size() < cap and tut >= 4:
		spawn_cd = lerpf(5.0, 1.2, n)
		var a := randf() * TAU
		var p := player + Vector2(cos(a), sin(a)) * randf_range(850, 1100)
		if not _solid(p, 20) and _block_of(p) != Vector2i.ZERO:
			_spawn_foe(p, randf() < 0.08 + n * 0.1)
	var chase := lerpf(560.0, 1000.0, n)
	if randf() < 0.01 and _nearest_foe(450) != null:
		sfx.play("growl", -12.0, randf_range(0.8, 1.2), 1.5)
	for f in foes:
		f.ph += delta * 5.0
		f.flash = maxf(0.0, f.flash - delta * 4.0)
		var to: Vector2 = player - f.p
		var d := to.length()
		var sp: float = (85.0 if f.big else 120.0) * (1.0 + n * 0.35)
		if f.kind == "milice":
			sp = 140.0
		var dir := Vector2.ZERO
		if (d < chase or f.horde) and d > 1.0:
			dir = to / d
			if f.kind == "milice" and d < 320:
				dir = dir.orthogonal()  # tourne autour et tire
		else:
			dir = Vector2.RIGHT.rotated(sin(f.ph * 0.1) * 3.0)
			sp *= 0.3
		var step: Vector2 = dir * sp * delta
		if not _solid(f.p + Vector2(step.x, 0), 16):
			f.p.x += step.x
		if not _solid(f.p + Vector2(0, step.y), 16):
			f.p.y += step.y
		f.v = dir
		# Écrasé par un véhicule lancé.
		if in_car != null and absf(in_car.v) > 180 and f.p.distance_to(in_car.p) < _car_size(in_car).x * 0.45:
			f.hp -= absf(in_car.v) * 0.03
			in_car.hp -= 2.0 if not f.big else 8.0
			f.flash = 1.0
			f.p += Vector2.RIGHT.rotated(in_car.a) * 30.0
			_burst(f.p, Pal.EMBER, 10)
		elif d < (46.0 if f.big else 32.0):
			if in_car != null:
				in_car.hp -= delta * 6.0
			else:
				hp -= delta * (34.0 if f.big else 18.0)
				if hurt_t <= 0.0:
					sfx.play("hurt", -6.0, 1.0, 0.5)
				hurt_t = 0.3
		if f.kind == "milice":
			f.cd -= delta
			if f.cd <= 0.0 and d < 500:
				f.cd = 1.4
				shots.append({"p": f.p, "v": to.normalized() * 700.0, "life": 0.9, "foe": true})
	for f in foes.duplicate():
		if f.hp <= 0:
			foes.erase(f)
			kills += 1
			_burst(f.p, Color("ffb45a"), 22)
			sfx.play("foe_die", -4.0 if f.big else -8.0, 0.8 if f.big else 1.0, 0.05)
			if f.big:
				inv.braise += 1
			if f.kind == "milice":
				inv.ferraille += 2
			_notify("kill")
		elif f.p.distance_to(player) > 1900 and not f.horde:
			foes.erase(f)


func _update_nests(delta: float) -> void:
	for id in nests.keys():
		var ne: Dictionary = nests[id]
		var d: float = ne.p.distance_to(player)
		if d < 900:
			ne.t -= delta
			if ne.t <= 0.0:
				ne.t = 3.5
				var near := 0
				for f in foes:
					if f.p.distance_to(ne.p) < 500:
						near += 1
				if near < 6:
					_spawn_foe(ne.p + Vector2(randf_range(-80, 80), randf_range(-80, 80)), randf() < 0.15)
		if ne.hp <= 0:
			nests.erase(id)
			cleared[id] = true
			inv.braise += 3
			_burst(ne.p, Pal.EMBER_HOT, 60)
			_banner("NID DÉTRUIT", "+3 braise · la rue respire")
			sfx.play("nest_die")
			_notify("nest", id)


## La Braiseuse vise toute seule le Calciné (ou le nid) le plus proche.
func _shoot(delta: float) -> void:
	shoot_cd -= delta
	if shoot_cd > 0.0:
		return
	var reach := 430.0 + gun_lv * 15.0
	var target = null
	var f = _nearest_foe(reach)
	if f != null:
		target = f.p
	else:
		for id in nests:
			if nests[id].p.distance_to(player) < reach:
				target = nests[id].p
	if target == null:
		return
	shoot_cd = maxf(0.14, 0.36 - gun_lv * 0.035)
	var dir: Vector2 = (target - player).normalized()
	facing = dir
	shots.append({"p": player + dir * 22.0, "v": dir * 1150.0, "life": 0.5, "foe": false})
	sfx.play("shot", -6.0)


func _update_shots(delta: float) -> void:
	var dmg := 0.8 + gun_lv * 0.45
	for s in shots.duplicate():
		s.p += s.v * delta
		s.life -= delta
		var hit := false
		if s.foe:
			if in_car == null and s.p.distance_to(player) < 22:
				hp -= 9.0
				hurt_t = 0.3
				hit = true
			elif in_car != null and s.p.distance_to(in_car.p) < 50:
				in_car.hp -= 4.0
				hit = true
		else:
			for f in foes:
				if f.p.distance_to(s.p) < (40.0 if f.big else 26.0):
					f.hp -= dmg
					f.flash = 1.0
					f.p += s.v.normalized() * 8.0
					hit = true
					break
			if not hit:
				for id in nests:
					if nests[id].p.distance_to(s.p) < 70:
						nests[id].hp -= dmg
						hit = true
		if hit or s.life <= 0 or _solid(s.p, 0):
			shots.erase(s)
			if hit:
				_burst(s.p, Pal.EMBER_HOT, 5)
				sfx.play("hit", -8.0, 1.0, 0.06)
	for p in fx.duplicate():
		p.p += p.v * delta
		p.v *= 0.92
		p.life -= delta
		if p.life <= 0:
			fx.erase(p)


func _burst(p: Vector2, c: Color, n: int) -> void:
	if fx.size() > 300:
		return
	for i in n:
		fx.append({"p": p, "v": Vector2(randf_range(60, 380), 0).rotated(randf() * TAU), "life": randf_range(0.3, 0.8), "c": c})


func _update_fox(delta: float) -> void:
	if in_car != null:
		fox = in_car.p
		return
	var want := player - facing * 46.0 + facing.orthogonal() * 26.0
	var d := fox.distance_to(want)
	if d > 400:
		fox = want
	elif d > 20:
		var dir := (want - fox).normalized()
		fox += dir * minf(d * 4.0, 330.0) * delta
		fox_face = dir
	if randf() < 0.0004 and _nearest_foe(500) != null:
		subtitle.say("Braise", "* grogne, le poil hérissé *", Pal.EMBER_HOT)
		sfx.play("growl", -8.0)


func _die() -> void:
	hp = 100.0
	in_car = null
	player = block_center(Vector2i.ZERO) + Vector2(0, -280)
	fox = player + Vector2(-40, 0)
	inv.ferraille = int(inv.ferraille / 2)
	foes.clear()
	follower = null
	_banner("TU T'ES EFFONDRÉ", "Braise t'a traîné jusqu'au Foyer. La moitié de ta ferraille est perdue.")
	subtitle.say("Maëlle", "Tu reviens de loin. Ne refais jamais ça.", Pal.MOSS, true)


# ---------------------------------------------------------------- quêtes libres

func _quest_from(id: String):
	for q in quests:
		if q.from == id:
			return q
	return null


func _give_quest(poi: Dictionary) -> void:
	if quests.size() >= 3:
		subtitle.say("Survivant", "Tu as déjà trois missions en cours. Termine-en une d'abord.", Pal.MOSS)
		return
	var r := RandomNumberGenerator.new()
	r.seed = hash([seed, poi.id, given.get(poi.id, 0)])
	var q: Dictionary = Quests.make(r, poi.p, poi)
	if q.type == "clear":
		var b := _nearest_poi("nid", poi.p)
		if b.x == 9999:
			q.type = "hunt"
			q.n = 10
			q.count = 0
			q.title = "Chasse de nuit"
			q.goal = "Abats 10 Calcinés"
		else:
			q.target = block_center(b)
			q.nest = "%d_%d" % [b.x, b.y]
	elif q.type in ["deliver", "rescue"]:
		q.target = Vector2(roundf(q.target.x / BLOCK) * BLOCK, roundf(q.target.y / BLOCK) * BLOCK)
	elif q.type == "race":
		q.idx = 0
	quest_seq += 1
	q.id = "%s#%d" % [poi.id, quest_seq]
	var accept := func():
		given[poi.id] = given.get(poi.id, 0) + 1
		quests.append(q)
		tracked = q.id
		_banner("MISSION SUIVIE", q.title)
	sfx.play("quest_start")
	_card("MISSION · %s" % q.giver.to_upper(), q.title, "« %s »" % q.line,
		"Objectif : %s\nRécompense : %d ferraille, %d braise" % [q.goal, q.reward.ferraille, q.reward.braise],
		[["ACCEPTER", accept], ["PLUS TARD", func(): pass]], Pal.MOSS)


## Ce qu'il faut faire maintenant, en une phrase.
func _quest_step(q: Dictionary) -> String:
	match q.type:
		"fetch":
			var have: int = inv.get(q.item, 0)
			if have >= q.n:
				return "Rapporte les %s à %s" % [Quests.ITEMS[q.item].name, q.giver]
			return "Fouille une %s : %d/%d %s" % [POI_NAMES[Quests.ITEMS[q.item].from].to_lower(), have, q.n, Quests.ITEMS[q.item].name]
		"clear":
			return "Approche du nid : ta Braiseuse le vise toute seule"
		"deliver":
			return "Livre le colis avant la fin : %d s" % int(q.time)
		"race":
			if in_car == null:
				return "Monte dans un véhicule ! Reste %d s" % int(q.time)
			return "Point de passage %d/%d · %d s" % [q.idx + 1, q.points.size(), int(q.time)]
		"rescue":
			return "Trouve le survivant perdu" if follower == null else "Ramène-le à %s" % q.giver
		"hunt":
			return "Abats des Calcinés : %d/%d" % [q.count, q.n]
	return q.goal


func _giver_ready(id: String) -> bool:
	return tut >= 4 and _quest_from(id) == null and given.get(id, 0) < 3 and quests.size() < 3


func _tracked_quest():
	for q in quests:
		if q.get("id", "") == tracked:
			return q
	return null


## L'objectif affiché en grand : la mission suivie, sinon l'histoire.
func _objective() -> Dictionary:
	if tut == 1:
		var nf = _nearest_foe(5000.0)
		return {"kind": "", "title": "", "text": "Détruis les Calcinés", "target": nf.p if nf != null else null, "color": Color("ff7a5a")}
	if tut == 0:
		return {"kind": "", "title": "", "text": "Bienvenue à Grisaille", "target": null, "color": Color("ffd35a")}
	if tut == 2:
		return {"kind": "", "title": "", "text": "Monte dans le buggy", "target": buggy.p if buggy != null else null, "color": Color("ffd35a")}
	if flags.get("horde", false) and _horde_left() > 0:
		return {"kind": "COMBAT", "title": "Repousse l'attaque !", "text": "Encore %d ennemis. Ne t'arrête jamais de bouger." % _horde_left(), "target": null, "color": Color("ff7a5a")}
	var q = _tracked_quest()
	if q != null:
		return {"kind": "MISSION", "title": q.title, "text": _quest_step(q), "target": _quest_target(q), "color": Color("7fe8cf")}
	if main_step < MAIN.size() - 1:
		return {"kind": "HISTOIRE · CHAPITRE 1", "title": MAIN_TITLES[main_step], "text": MAIN[main_step].goal, "target": _main_target(), "color": Color("ffd35a")}
	return {"kind": "LIBRE", "title": "Grisaille t'appartient", "text": "Cherche les « ! » : des survivants ont besoin d'aide", "target": null, "color": Color("ffd35a")}


func _quest_target(q: Dictionary):
	match q.type:
		"fetch":
			if inv.get(q.item, 0) >= q.n:
				return q.from_p
			var b := _nearest_poi(Quests.ITEMS[q.item].from, player, 10)
			return block_center(b) if b.x != 9999 else null
		"clear", "deliver":
			return q.target
		"rescue":
			return q.target if follower == null else q.from_p
		"race":
			return q.points[q.idx]
	return null


func _update_quests(delta: float) -> void:
	for q in quests.duplicate():
		match q.type:
			"fetch":
				if inv.get(q.item, 0) >= q.n and player.distance_to(q.from_p) < 220:
					inv[q.item] -= q.n
					_complete(q)
			"deliver":
				q.time -= delta
				if player.distance_to(q.target) < 150:
					_complete(q)
				elif q.time <= 0:
					_fail(q, "Trop tard. Le colis n'aura servi à rien.")
			"race":
				q.time -= delta
				if in_car != null and player.distance_to(q.points[q.idx]) < 170:
					q.idx += 1
					_burst(player, Pal.MOSS, 14)
					if q.idx >= q.points.size():
						_complete(q)
				if q.time <= 0 and quests.has(q):
					_fail(q, "Les Charbonniers rient encore. Retente ta chance.")
			"rescue":
				if follower == null and player.distance_to(q.target) < 200:
					follower = {"p": q.target, "tex": "survivor_%d" % (absi(hash(q.giver)) % 6), "ph": 0.0}
					subtitle.say("Survivant", "Tu es venu... Je croyais que personne ne viendrait.", Pal.MOSS, true)
				if follower != null and player.distance_to(q.from_p) < 220:
					follower = null
					_complete(q)
			"hunt":
				if q.count >= q.n:
					_complete(q)
	if follower != null:
		if in_car != null:
			follower.p = in_car.p
		else:
			var want := player - facing * 40.0
			var d: float = follower.p.distance_to(want)
			if d > 20:
				follower.p += (want - follower.p).normalized() * minf(d * 3.0, 280.0) * delta
				follower.ph += delta * 10.0


func _notify(ev: String, data = null) -> void:
	for q in quests.duplicate():
		if ev == "kill" and q.type == "hunt":
			q.count += 1
		if ev == "nest" and q.type == "clear" and q.nest == data:
			_complete(q)
	if ev == "kill" and flags.get("horde", false):
		flags.horde_left = flags.get("horde_left", 0) - 1


func _complete(q: Dictionary) -> void:
	quests.erase(q)
	for k in q.reward:
		inv[k] = inv.get(k, 0) + q.reward[k]
	if tracked == q.get("id", ""):
		tracked = quests[0].id if not quests.is_empty() else "main"
	_save()
	var thanks: String = ["Merci. Vraiment.", "Tu es quelqu'un de bien. Ça se fait rare.", "Reviens nous voir, on aura peut-être autre chose."][randi() % 3]
	_burst(player, Pal.MOSS, 30)
	sfx.play("quest_done")
	_card("MISSION RÉUSSIE", q.title, "%s : « %s »" % [q.giver, thanks], "+%d ferraille · +%d braise" % [q.reward.ferraille, q.reward.braise], [["CONTINUER", func(): pass]], Pal.MOSS)


func _fail(q: Dictionary, line: String) -> void:
	quests.erase(q)
	if tracked == q.get("id", ""):
		tracked = quests[0].id if not quests.is_empty() else "main"
	given[q.from] = maxi(0, given.get(q.from, 1) - 1)
	sfx.play("quest_fail")
	_card("MISSION ÉCHOUÉE", q.title, "%s : « %s »" % [q.giver, line], "Tu peux la redemander au même endroit.", [["CONTINUER", func(): pass]], Color("ff7a5a"))


func _loot(poi: Dictionary) -> void:
	looted[poi.id] = true
	var parts: Array = []
	var table: Dictionary = LOOT[poi.kind]
	for k in table:
		var n: int = table[k] + randi() % 2
		inv[k] = inv.get(k, 0) + n
		parts.append("+%d %s" % [n, INV_NAMES[k]])
	_banner(POI_NAMES[poi.kind].to_upper(), " · ".join(parts))
	sfx.play("pickup")
	if poi.kind == "relais":
		subtitle.say("Radio", "...kssh... ici Station Aube... si vous m'entendez... gardez vos feux allumés...", Pal.MOSS)
	if poi.kind == "planque":
		for i in 4:
			_spawn_foe(poi.p + Vector2(randf_range(-300, 300), randf_range(-300, 300)), false, "milice")
		subtitle.say("Milice", "Hé ! C'est notre planque, ça !", Color("e05a4a"), true)


# ---------------------------------------------------------------- histoire principale

## Le début guidé : une seule chose à apprendre à la fois.
func _update_tut(delta: float) -> void:
	match tut:
		0:
			if in_car == null and (joy_vec.length() > 0.2 or GS.autoplay):
				tut_walk += delta
			if tut_walk > 1.6:
				tut = 1
				for i in 2:
					var side := -1.0 if i == 0 else 1.0
					var sp := player + Vector2(side * 380.0, 0)
					if _solid(sp, 20):
						sp = player + Vector2(0, side * 380.0)
					var f := _spawn_foe(sp, false)
					f.horde = true
				subtitle.say("Braise", "* grogne *", Pal.EMBER_HOT)
				sfx.play("growl", -4.0)
		1:
			if _horde_left() == 0:
				tut = 2
				subtitle.say("Maëlle", "Bien. Prends le buggy, Joss t'attend.", Pal.MOSS)
		2:
			if in_car != null:
				tut = 3
				subtitle.say("Joss", "(radio) Suis la flèche jusqu'à mon garage !", Pal.EMBER_HOT)
		3:
			if main_step >= 2:
				tut = 4
				_banner("GRISAILLE EST À TOI", "Les « ! » jaunes : des survivants qui ont besoin d'aide")


func _tut_hint() -> String:
	match tut:
		0:
			return "Glisse ton doigt pour marcher"
		1:
			return "Approche-toi : tu tires tout seul"
		2:
			return "Touche MONTER près du buggy"
	return ""


func _intro() -> void:
	intro_done = true
	subtitle.say("Maëlle", "Debout. Grisaille ne dort jamais.", Pal.MOSS)
	main_step = 1
	tut = 0


func _check_story() -> void:
	if main_step >= MAIN.size() - 1:
		return
	var at: Vector2i = MAIN[main_step].at
	var near := player.distance_to(block_center(at)) < 260
	match main_step:
		1:
			if near:
				subtitle.say("Joss", "Te voilà ! Braise t'a adopté, bon signe.", Pal.EMBER_HOT, true)
				subtitle.say("Joss", "Ta Braiseuse est améliorée. Vite : des gens sont piégés à l'hôpital !", Pal.EMBER_HOT)
				gun_lv = maxi(gun_lv, 2)
				_banner("BRAISEUSE NIVEAU 2", "")
				main_step = 2
		2:
			if near and not flags.get("horde", false):
				flags.horde = true
				flags.horde_left = 12
				_banner("HÔPITAL SAINT-BRASIER", "Ils arrivent de partout. Tiens bon !")
				subtitle.say("Nour", "Par ici ! Ils sont dans les couloirs, ils arrivent !", Pal.MOSS, true)
				for i in 11:
					var a := i * TAU / 11.0
					_spawn_foe(player + Vector2(cos(a), sin(a)) * randf_range(500, 700), i % 4 == 0).horde = true
			elif flags.get("horde", false) and _horde_left() == 0 and not flags.get("choice1", false):
				flags.choice1 = true
				flags.horde = false
				var save_nour := func():
					flags.saved = "Nour"
					subtitle.say("Nour", "Basile... pardon. Pardon.", Pal.MOSS, true)
					subtitle.say("Toi", "On ne se retourne pas. On avance.", Pal.BONE)
					main_step = 3
				var save_basile := func():
					flags.saved = "Basile"
					inv.vivres += 8
					inv.medicaments += 3
					subtitle.say("Basile", "Elle m'a dit de partir. Elle me l'a ordonné.", Pal.MOSS, true)
					subtitle.say("Toi", "Je sais. Je l'ai entendue.", Pal.BONE)
					main_step = 3
				_choice("Deux survivants respirent encore. Nour, blessée, ne peut plus marcher. Basile porte les dernières réserves de l'hôpital. La horde revient : tu ne peux en sauver qu'un.",
					"Sauver Nour", save_nour, "Sauver Basile", save_basile)
		3:
			if near:
				var s: String = flags.get("saved", "Nour")
				subtitle.say("Maëlle", "%s est en vie. C'est déjà un miracle." % s, Pal.MOSS, true)
				subtitle.say("Maëlle", "Le relais à l'ouest capte une voix depuis trois nuits. Va voir.", Pal.MOSS)
				_banner("CHAPITRE 1 · LES FAUBOURGS", "Libre à toi d'explorer avant de continuer")
				main_step = 4
				_save()
		4:
			if near:
				subtitle.say("Radio", "...ici Station Aube... nous avons rallumé le ciel... venez vers l'est...", Pal.MOSS, true)
				subtitle.say("Toi", "L'est. Là où la Milice a planté son Bastion.", Pal.BONE)
				main_step = 5
		5:
			if near and not flags.get("bastion", false):
				flags.bastion = true
				var pay := func():
					inv.ferraille = maxi(0, inv.ferraille - 30)
					subtitle.say("Capitaine Varek", "Sage décision. Grisaille récompense les gens raisonnables.", Color("e05a4a"), true)
					_end_chapter()
				var fight := func():
					subtitle.say("Capitaine Varek", "Alors brûle avec tes Calcinés.", Color("e05a4a"), true)
					flags.war = true
					flags.horde = true
					flags.horde_left = 6
					for i in 6:
						_spawn_foe(player + Vector2(randf_range(-500, 500), randf_range(-500, -250)), false, "milice").horde = true
				_choice("Le capitaine Varek exige un tribut pour te laisser passer vers l'est : 30 ferraille. Ses hommes ont déjà le doigt sur la détente.",
					"Payer", pay, "Refuser et se battre", fight)
			elif flags.get("war", false) and _horde_left() == 0:
				flags.war = false
				flags.horde = false
				inv.ferraille += 25
				_end_chapter()


func _end_chapter() -> void:
	main_step = 6
	_banner("FIN DU CHAPITRE 1", "La route de l'est est ouverte. Grisaille reste à toi.")
	subtitle.say("Maëlle", "(radio) Tu as tenu. Reviens quand tu veux, le Foyer t'attend.", Pal.MOSS)
	_save()


func _choice(text: String, a_label: String, a_cb: Callable, b_label: String, b_cb: Callable) -> void:
	_card("UN CHOIX", "", text, "", [[a_label, a_cb], [b_label, b_cb]])


## Une carte au centre de l'écran qui met le jeu en pause : début de mission, réussite, choix.
func _card(kicker: String, title: String, body: String, foot: String, buttons: Array, kicker_color := Pal.EMBER_HOT) -> void:
	paused = true
	joy_id = -1
	joy_vec = Vector2.ZERO
	journal.visible = false
	for ch in choice_box.get_children():
		ch.queue_free()
	var vp := get_viewport_rect().size
	choice_box.custom_minimum_size = Vector2(vp.x - 60, 0)
	choice_box.size = Vector2(vp.x - 60, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	choice_box.add_child(box)
	box.add_child(UI.label(kicker, 24, kicker_color))
	if title != "":
		box.add_child(UI.label(title, 38, Color("fff3dc")))
	if body != "":
		box.add_child(UI.label(body, 27, Color(1, 1, 1, 0.9)))
	if foot != "":
		box.add_child(UI.label(foot, 24, Color("ffd35a")))
	for pair in buttons:
		var cb: Callable = pair[1]
		box.add_child(UI.button(pair[0], func():
			sfx.play("click")
			choice_box.visible = false
			paused = false
			cb.call()
		, 30))
	choice_box.visible = true
	await get_tree().process_frame
	choice_box.position = Vector2(30, (vp.y - choice_box.size.y) * 0.45)
	if GS.autoplay:
		get_tree().create_timer(1.5).timeout.connect(func():
			if choice_box.visible:
				choice_box.visible = false
				paused = false
				var first: Callable = buttons[0][1]
				first.call())


func _banner(title: String, sub: String) -> void:
	banner = {"title": title, "sub": sub, "t": 3.5}


# ---------------------------------------------------------------- sauvegarde

func _save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"v": 1, "seed": seed, "player": player, "hp": hp, "inv": inv, "gun": gun_lv, "looted": looted, "cleared": cleared,
		"quests": quests, "given": given, "main": main_step, "flags": flags, "clock": clock, "kills": kills, "intro": intro_done, "tracked": tracked, "seq": quest_seq, "tut": tut})


func _load() -> void:
	if GS.city_fresh or not FileAccess.file_exists(SAVE_PATH):
		seed = 7331 if GS.autoplay else randi() % 1000000
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = f.get_var()
	if typeof(d) != TYPE_DICTIONARY:
		return
	seed = d.seed
	player = d.player
	fox = player + Vector2(-40, 0)
	hp = maxf(30.0, d.hp)
	inv.merge(d.inv, true)
	gun_lv = d.gun
	looted = d.looted
	cleared = d.cleared
	quests = d.quests
	given = d.given
	main_step = d.main
	flags = d.flags
	clock = d.clock
	kills = d.kills
	intro_done = d.intro
	tracked = d.get("tracked", "main")
	tut = d.get("tut", 4 if main_step >= 2 else 0)
	if tut < 3:
		tut = 4 if main_step >= 2 else 3
	quest_seq = d.get("seq", 100)
	for q in quests:
		if not q.has("id"):
			quest_seq += 1
			q.id = "%s#%d" % [q.from, quest_seq]
	flags.horde = false
	flags.war = false
	if main_step == 2:
		flags.erase("choice1")
	if main_step == 5:
		flags.erase("bastion")


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func _exit_tree() -> void:
	_save()


# ---------------------------------------------------------------- dessin

func _view() -> Rect2:
	var vs := get_viewport_rect().size / cam.zoom
	return Rect2(player - vs * 0.75, vs * 1.5)


func _spr(tn: String, p: Vector2, rot: float, s: float, mod := Color.WHITE) -> void:
	var tx: Texture2D = tex.get(tn)
	if tx == null:
		return
	var sz := tx.get_size() * s
	ents.draw_set_transform(p, rot)
	ents.draw_texture_rect(tx, Rect2(-sz / 2, sz), false, mod)
	ents.draw_set_transform(Vector2.ZERO, 0.0)


func _draw_ents() -> void:
	var view := _view()
	# Repères au sol : objectif principal et points de course.
	for q in quests:
		if q.type == "race":
			for i in range(q.idx, q.points.size()):
				var cp: Vector2 = q.points[i]
				if view.has_point(cp):
					ents.draw_arc(cp, 90, 0, TAU, 40, Color(Pal.MOSS, 0.9 if i == q.idx else 0.3), 8)
	for id in nests:
		var ne: Dictionary = nests[id]
		if view.has_point(ne.p):
			for i in 5:
				var a := t * 0.4 + i * TAU / 5
				ents.draw_circle(ne.p + Vector2(cos(a), sin(a)) * (55 + sin(t * 2 + i) * 6), 26, Color("2a1f1c"))
			ents.draw_circle(ne.p, 60, Color("1d1513"))
			ents.draw_circle(ne.p, 30 + sin(t * 4) * 4, Color("ff6a2a"))
			ents.draw_circle(ne.p, 16, Color("ffd27a"))
			ents.draw_rect(Rect2(ne.p + Vector2(-50, -90), Vector2(100 * ne.hp / 40.0, 8)), Color("ff6a2a"))
	for n in npcs:
		if view.has_point(n.p):
			_spr(n.tex, n.p, n.face.angle(), 0.75)
	for w in walkers:
		if view.has_point(w.p):
			_spr(w.tex, w.p + w.d.orthogonal() * sin(w.ph) * 2.0, w.d.angle(), 0.75)
	for c in cars:
		if view.has_point(c.p):
			var mod := Color.WHITE if c.hp > 0 else Color(0.55, 0.5, 0.48)
			var sz := _car_size(c)
			_spr(c.tex, c.p + Vector2(6, 10), c.a, 0.5, Color(0, 0, 0, 0.3))
			_spr(c.tex, c.p, c.a, 0.5, mod)
			if c == in_car:
				_spr("fox", c.p - Vector2.RIGHT.rotated(c.a) * sz.x * 0.2, c.a, 0.32)
	if follower != null and in_car == null:
		_spr(follower.tex, follower.p, (player - follower.p).angle(), 0.75)
	for f in foes:
		if view.has_point(f.p):
			var tn := "milice" if f.kind == "milice" else ("calcine_big" if f.big else "calcine")
			var fmod := Color(1, 1, 1).lerp(Color(3, 2, 1.5), f.flash)
			_spr(tn, f.p + f.v.orthogonal() * sin(f.ph) * 3.0, f.v.angle() if f.v != Vector2.ZERO else 0.0, 0.8, fmod)
	if in_car == null:
		_spr("fox", fox, fox_face.angle(), 0.6)
		var pmod := Color(1, 0.5, 0.5) if hurt_t > 0 else Color.WHITE
		_spr("player", player + facing.orthogonal() * sin(walk_ph) * 1.5, facing.angle(), 0.8, pmod)
	for s in shots:
		ents.draw_line(s.p, s.p - s.v * 0.03, Color("ff4a3a") if s.foe else Color("ffd27a"), 5.0)
	for p in fx:
		ents.draw_circle(p.p, 4.0 * p.life + 1.0, Color(p.c, p.life))


func _draw_marks() -> void:
	var view := _view()
	var ob := _objective()
	if ob.target != null:
		var tg: Vector2 = ob.target
		var col: Color = ob.color
		if view.has_point(tg):
			marks.draw_circle(tg, 110, Color(col, 0.15))
			marks.draw_arc(tg, 110 + sin(t * 3) * 10, 0, TAU, 48, Color(col, 0.9), 8)
		var d := player.distance_to(tg)
		if d > 260:
			# Flèche de guidage autour du joueur.
			var dir := (tg - player).normalized()
			var base := player + dir * (130.0 + sin(t * 5) * 8)
			marks.draw_colored_polygon(PackedVector2Array([base + dir * 46, base + dir.orthogonal() * 26, base - dir * 6, base - dir.orthogonal() * 26]), Color(0, 0, 0, 0.35))
			marks.draw_colored_polygon(PackedVector2Array([base + dir * 40, base + dir.orthogonal() * 22, base, base - dir.orthogonal() * 22]), col)
	# Les « ! » des survivants qui ont une mission pour toi.
	for k in chunks:
		for poi in chunks[k].pois:
			if poi.kind in GIVER_KINDS and view.has_point(poi.p) and _giver_ready(poi.id):
				var mp: Vector2 = poi.p + Vector2(0, -150 + sin(t * 3) * 10)
				marks.draw_circle(mp + Vector2(4, 6), 34, Color(0, 0, 0, 0.3))
				marks.draw_circle(mp, 34, Color("ffd35a"))
				marks.draw_circle(mp, 34, Color("fff3dc"), false, 4.0)
				marks.draw_string(ThemeDB.fallback_font, mp + Vector2(-34, 16), "!", HORIZONTAL_ALIGNMENT_CENTER, 68, 46, Color("3a2208"))


func _draw_glow() -> void:
	var n := night_amount()
	var view := _view()
	if n > 0.02:
		for k in chunks:
			var c: Node2D = chunks[k]
			for l in c.lights:
				if view.has_point(l.p):
					var rad: float = l.r * 1.4
					glow.draw_texture_rect(glow_tex, Rect2(l.p - Vector2(rad, rad), Vector2(rad, rad) * 2), false, Color(l.c, 0.45 * n))
		for c in cars:
			if c == in_car or (c.hp > 0 and view.has_point(c.p) and typeof(c.owner) == TYPE_STRING):
				var fwd := Vector2.RIGHT.rotated(c.a)
				var sz := _car_size(c)
				var hp2: Vector2 = c.p + fwd * (sz.x * 0.5 + 150)
				glow.draw_texture_rect(glow_tex, Rect2(hp2 - Vector2(190, 150), Vector2(380, 300)), false, Color(1, 0.92, 0.7, 0.4 * n))
		var lp: Vector2 = player if in_car == null else in_car.p
		glow.draw_texture_rect(glow_tex, Rect2(lp - Vector2(220, 220), Vector2(440, 440)), false, Color(Pal.EMBER, 0.35 * n))
		for f in foes:
			if view.has_point(f.p):
				glow.draw_texture_rect(glow_tex, Rect2(f.p - Vector2(50, 50), Vector2(100, 100)), false, Color(1, 0.4, 0.1, 0.4 * n + 0.1))
	for id in nests:
		var ne: Dictionary = nests[id]
		if view.has_point(ne.p):
			glow.draw_texture_rect(glow_tex, Rect2(ne.p - Vector2(200, 200), Vector2(400, 400)), false, Color(1, 0.35, 0.1, 0.35 + 0.4 * n))
	var obj := _objective()
	if obj.target != null and view.has_point(obj.target):
		var bc: Color = obj.color
		glow.draw_texture_rect(glow_tex, Rect2(obj.target - Vector2(220, 220), Vector2(440, 440)), false, Color(bc, 0.35 + 0.15 * sin(t * 3)))
	# Braise, la renarde, brille toujours un peu.
	if in_car == null:
		glow.draw_texture_rect(glow_tex, Rect2(fox - Vector2(70, 70), Vector2(140, 140)), false, Color(Pal.EMBER_HOT, 0.25 + 0.3 * n))
	for s in shots:
		glow.draw_texture_rect(glow_tex, Rect2(s.p - Vector2(30, 30), Vector2(60, 60)), false, Color(1, 0.6, 0.2, 0.6))


func _main_target():
	if main_step >= MAIN.size() - 1:
		return null
	return block_center(MAIN[main_step].at)


func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var sz := hud.size
	var dark := Color(0.04, 0.05, 0.07, 0.7)
	var show_map := tut >= 3
	journal_btn.visible = tut >= 4 and not paused
	if joy_id != -1:
		hud.draw_circle(joy_origin, 90, Color(1, 1, 1, 0.08))
		hud.draw_arc(joy_origin, 90, 0, TAU, 40, Color(1, 1, 1, 0.35), 3)
		hud.draw_circle(joy_origin + joy_vec * 90, 34, Color(1, 1, 1, 0.4))
	# L'objectif : une ligne, une flèche, une distance.
	var ob := _objective()
	var col: Color = ob.color
	var w := sz.x - (270.0 if show_map else 60.0)
	var pill := Rect2(Vector2(30, 34), Vector2(w, 72))
	hud.draw_rect(pill, dark)
	hud.draw_rect(Rect2(pill.position, Vector2(8, pill.size.y)), col)
	var text: String = ob.text
	var right := 30.0
	if ob.target != null:
		var to: Vector2 = ob.target - player
		var ac := pill.position + Vector2(pill.size.x - 34, 36)
		var dir := to.normalized()
		hud.draw_colored_polygon(PackedVector2Array([ac + dir * 22, ac + dir.rotated(2.4) * 16, ac + dir.rotated(-2.4) * 16]), col)
		hud.draw_string(font, pill.position + Vector2(pill.size.x - 140, 45), "%d m" % int(to.length() / 20.0), HORIZONTAL_ALIGNMENT_RIGHT, 80, 20, Color(col, 0.9))
		right = 145.0
	hud.draw_string(font, pill.position + Vector2(24, 46), text, HORIZONTAL_ALIGNMENT_LEFT, pill.size.x - right - 24, 26, Color("fff3dc"))
	if show_map:
		_draw_minimap(Vector2(sz.x - 118, 122), 96.0)
	# Vie : seulement quand on est blessé.
	if hp < 99.0:
		hud.draw_rect(Rect2(30, 116, 220, 12), Color(0, 0, 0, 0.5))
		hud.draw_rect(Rect2(30, 116, 2.2 * maxf(hp, 0.0), 12), Color("ff5a3a").lerp(Color("6fe0a0"), hp / 100.0))
	if in_car != null:
		var car_hp: float = clampf(in_car.hp / CARS[in_car.kind].hp, 0.0, 1.0)
		hud.draw_string(font, Vector2(30, sz.y - 70), "%d km/h" % int(absf(in_car.v) / 6.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("ffd35a"))
		if car_hp < 0.99:
			hud.draw_rect(Rect2(30, sz.y - 56, 160, 10), Color(0, 0, 0, 0.5))
			hud.draw_rect(Rect2(30, sz.y - 56, 160 * car_hp, 10), Color("ffd35a"))
	# Conseil du début guidé, en grand, avec un doigt animé.
	var hint := _tut_hint()
	if hint != "" and not paused:
		var hy := sz.y * 0.8
		var a := 0.75 + 0.25 * sin(t * 4.0)
		hud.draw_rect(Rect2(0, hy - 50, sz.x, 76), Color(0, 0, 0, 0.45))
		hud.draw_string(font, Vector2(0, hy), hint, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 34, Color(1, 0.95, 0.8, a))
		if tut == 0:
			var fx_ := Vector2(sz.x * 0.5 + sin(t * 2.5) * 110, sz.y * 0.9)
			hud.draw_circle(fx_, 34, Color(1, 1, 1, 0.25))
			hud.draw_circle(fx_, 20, Color(1, 1, 1, 0.75))
	# Bannière centrale (rare : changement important).
	if banner.t > 0.0:
		var ba := clampf(banner.t, 0.0, 1.0) * clampf((3.5 - banner.t) * 4.0, 0.0, 1.0)
		var by := sz.y * 0.42
		hud.draw_rect(Rect2(0, by - 56, sz.x, 104), Color(0.05, 0.06, 0.08, 0.6 * ba))
		hud.draw_string(font, Vector2(0, by), banner.title, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 36, Color(1, 0.86, 0.5, ba))
		hud.draw_string(font, Vector2(20, by + 32), banner.sub, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 40, 20, Color(1, 1, 1, 0.85 * ba))
	if hurt_t > 0:
		hud.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.8, 0.1, 0.05, hurt_t * 0.4), false, 30.0)


func _draw_minimap(mc: Vector2, mr: float) -> void:
	var sc := mr / 2200.0
	hud.draw_circle(mc, mr + 5, Color(0.1, 0.12, 0.14, 0.8))
	hud.draw_circle(mc, mr, Color(0.36, 0.5, 0.38, 0.85))
	# Rues.
	var pb := _block_of(player)
	for i in range(-4, 6):
		var wx := (pb.x + i) * BLOCK
		var x := mc.x + (wx - player.x) * sc
		var h := sqrt(maxf(0.0, mr * mr - (x - mc.x) * (x - mc.x)))
		if h > 0:
			hud.draw_line(Vector2(x, mc.y - h), Vector2(x, mc.y + h), Color(0.85, 0.83, 0.78, 0.7), 3.0)
		var wy := (pb.y + i) * BLOCK
		var yy := mc.y + (wy - player.y) * sc
		var w := sqrt(maxf(0.0, mr * mr - (yy - mc.y) * (yy - mc.y)))
		if w > 0:
			hud.draw_line(Vector2(mc.x - w, yy), Vector2(mc.x + w, yy), Color(0.85, 0.83, 0.78, 0.7), 3.0)
	# Lieux autour.
	for dx in range(-4, 5):
		for dy in range(-4, 5):
			var b := pb + Vector2i(dx, dy)
			var kind := _poi_kind(b)
			if kind == "":
				continue
			var rel := (block_center(b) - player) * sc
			if rel.length() > mr - 6:
				continue
			var id := "foyer" if kind == "foyer" else "%d_%d" % [b.x, b.y]
			if kind in GIVER_KINDS:
				if _giver_ready(id):
					hud.draw_circle(mc + rel, 9, Color("ffd35a"))
					hud.draw_string(ThemeDB.fallback_font, mc + rel + Vector2(-4, 7), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("2a1a0a"))
				continue
			var col := Color("ffb45a")
			if kind == "nid":
				if cleared.has(id):
					continue
				col = Color("ff4a2a")
			elif LOOT.has(kind):
				if looted.has(id):
					continue
			elif kind == "foyer":
				col = Color("ff9a3c")
			else:
				continue
			hud.draw_circle(mc + rel, 6, Color(0, 0, 0, 0.5))
			hud.draw_circle(mc + rel, 4, col)
	# Cibles : à l'intérieur, ou flèche au bord.
	var targets: Array = []
	var ob := _objective()
	if ob.target != null:
		targets.append([ob.target, ob.color])
	for tg in targets:
		var rel: Vector2 = (tg[0] - player) * sc
		if rel.length() > mr - 10:
			var dir := rel.normalized()
			var tip := mc + dir * (mr + 2)
			hud.draw_colored_polygon(PackedVector2Array([tip + dir * 16, tip + dir.orthogonal() * 12, tip - dir.orthogonal() * 12]), tg[1])
		else:
			hud.draw_circle(mc + rel, 8, tg[1])
			hud.draw_arc(mc + rel, 12 + sin(t * 5) * 3, 0, TAU, 16, tg[1], 3)
	for f in foes:
		var rel2: Vector2 = (f.p - player) * sc
		if rel2.length() < mr - 4:
			hud.draw_circle(mc + rel2, 3, Color("ff5a3a"))
	var dir2: Vector2 = Vector2.RIGHT.rotated(in_car.a) if in_car != null else facing
	hud.draw_colored_polygon(PackedVector2Array([mc + dir2 * 11, mc + dir2.rotated(2.5) * 8, mc + dir2.rotated(-2.5) * 8]), Color.WHITE)
	hud.draw_arc(mc, mr + 5, 0, TAU, 48, Color(1, 1, 1, 0.5), 2)


# ---------------------------------------------------------------- journal des missions

func _toggle_journal() -> void:
	sfx.play("click")
	if paused and not journal.visible:
		return
	if journal.visible:
		journal.visible = false
		paused = false
		return
	_fill_journal()
	paused = true
	journal.visible = true


func _fill_journal() -> void:
	for ch in journal.get_children():
		ch.queue_free()
	var vp := get_viewport_rect().size
	journal.position = Vector2(24, 90)
	journal.custom_minimum_size = Vector2(vp.x - 48, 0)
	journal.size = Vector2(vp.x - 48, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	journal.add_child(box)
	box.add_child(UI.label("JOURNAL", 34, Pal.EMBER_HOT))
	box.add_child(UI.label("Touche une mission pour la suivre.", 22, Color(1, 1, 1, 0.6)))
	if main_step < MAIN.size() - 1:
		var mb := UI.button(("▶ " if tracked == "main" else "") + "★ " + MAIN_TITLES[main_step], func():
			tracked = "main"
			_toggle_journal(), 24)
		mb.add_theme_color_override("font_color", Color("ffd35a"))
		box.add_child(mb)
		box.add_child(UI.label(MAIN[main_step].goal, 21, Color(1, 1, 1, 0.75)))
	for q in quests:
		var qid: String = q.id
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var b := UI.button(("▶ " if tracked == qid else "") + "◆ " + q.title, func():
			tracked = qid
			_toggle_journal(), 24)
		b.add_theme_color_override("font_color", Color("7fe8cf"))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)
		var x := UI.button("✕", func():
			quests.erase(q)
			if tracked == qid:
				tracked = "main"
			_fill_journal(), 24)
		x.custom_minimum_size = Vector2(80, 84)
		row.add_child(x)
		box.add_child(row)
		box.add_child(UI.label("%s · donnée par %s" % [_quest_step(q), q.giver], 21, Color(1, 1, 1, 0.75)))
	if quests.is_empty():
		box.add_child(UI.label("Aucune mission secondaire. Cherche les « ! » jaunes sur la carte : ce sont des survivants qui ont besoin d'aide.", 22, Color(1, 1, 1, 0.75)))
	var parts: Array = []
	for k in INV_NAMES:
		parts.append("%s %d" % [INV_NAMES[k], inv[k]])
	box.add_child(UI.label("Sac : " + " · ".join(parts), 21, Color("bfe8dc")))
	box.add_child(UI.label("Braiseuse niveau %d · Calcinés abattus : %d" % [gun_lv, kills], 21, Color("bfe8dc")))
	box.add_child(UI.button("FERMER", _toggle_journal, 26))
