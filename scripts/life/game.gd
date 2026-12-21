## Ma Vie en Ville : une grande ville moderne vue de dessus, où l'on construit sa vie.
## Métiers, voitures, logements, entreprises : on commence livreur de pizzas, on finit magnat (ou caïd).
extends Node2D

const Pal = preload("res://scripts/pal.gd")
const UI = preload("res://scripts/ui.gd")
const Subtitle = preload("res://scripts/subtitle.gd")
const World = preload("res://scripts/life/world.gd")
const Data = preload("res://scripts/life/data.gd")
const Assets = preload("res://scripts/life/assets.gd")
const Sfx = preload("res://scripts/life/sfx.gd")

const BLOCK := 640.0
const CH := BLOCK * 4.0
const LIMIT := 40
const CYCLE := 720.0          # une journée complète, en secondes
const LANE := 42.0
const SAVE_PATH := "user://mavie.save"

var seed := 2026
var tex := {}
var glow_tex: Texture2D
var chunks := {}
var solid_index := {}
var poi_cache := {}
var cars: Array = []          # tous les véhicules : garés, circulation, police, le tien
var peds: Array = []
var fx: Array = []
var flyers: Array = []        # journaux lancés

# Le joueur et sa vie.
var player := Vector2(BLOCK + 320, BLOCK - 10)
var facing := Vector2.RIGHT
var walk_ph := 0.0
var in_car = null
var money := 50
var energy := 100.0
var xp := {}
var owned_houses := ["chambre"]
var home := "chambre"
var owned_biz := {}           # id du lieu -> type
var owned_cars: Array = []    # {kind, v}
var owned_skins := ["player"]
var skin := "player"
var wanted := 0
var wanted_t := 0.0
var heat := 0.0  # petites bêtises : la police ne vient que si ça s'accumule
var busted_t := 0.0
var clock := 0.33
var day := 1
var stats := {"courses": 0, "gagne": 0}
var gps = null                # {p, label}
var hint_done := false
var deliver_cd := 0.0

# Métier en cours.
var job := ""
var task := {}
var tasks_done := 0
var shift_pay := 0
var t := 0.0
var traffic_cd := 0.0
var ped_cd := 0.0
var save_cd := 15.0
var notif := {"text": "", "t": 0.0}
var banner := {"title": "", "sub": "", "t": 0.0}
var paused := false
var district := ""
var district_t := 0.0

var joy_id := -1
var joy_origin := Vector2.ZERO
var joy_vec := Vector2.ZERO
var brake_held := false
var joy_used := 0.0

var cam: Camera2D
var ents: Node2D
var marks: Node2D
var glow: Node2D
var sky: CanvasModulate
var clouds: ColorRect
var hud: Control
var subtitle: Control
var action_btn: Button
var brake_btn: Button
var phone_btn: Button
var panel: PanelContainer
var sb: StyleBoxFlat
var sfx: Node
var action_kind := ""
var action_label := ""
var action_target = null


func post_params() -> Dictionary:
	return {"vignette": 0.25, "grain": 0.0, "warmth": 0.8, "aberration": 0.0, "saturation": 1.18}


func _ready() -> void:
	for n in Assets.NAMES:
		tex[n] = load("res://assets/life/%s.png" % n)
	glow_tex = Pal.radial(128, Color.WHITE, 0.0)
	var fresh := _load() == false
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
	clouds = Pal.shader_rect("res://shaders/clouds.gdshader", {"noise": Pal.noise_tex(256, 0.01, 21), "strength": 0.18})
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
	cam.zoom = Vector2(0.95, 0.95)
	add_child(cam)
	cam.make_current()

	var layer := CanvasLayer.new()
	layer.layer = 2
	add_child(layer)
	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)
	subtitle = Subtitle.new()
	subtitle.y_ratio = 0.66
	layer.add_child(subtitle)
	action_btn = UI.button("", _action, 28)
	action_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	action_btn.offset_left = -300
	action_btn.offset_top = -250
	action_btn.offset_right = -30
	action_btn.offset_bottom = -160
	layer.add_child(action_btn)
	brake_btn = UI.button("FREIN", func(): pass, 28)
	brake_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	brake_btn.offset_left = -300
	brake_btn.offset_top = -140
	brake_btn.offset_right = -30
	brake_btn.offset_bottom = -50
	brake_btn.button_down.connect(func(): brake_held = true)
	brake_btn.button_up.connect(func(): brake_held = false)
	layer.add_child(brake_btn)
	phone_btn = UI.button("TÉLÉPHONE", _open_phone, 24)
	phone_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	phone_btn.offset_left = 30
	phone_btn.offset_right = 250
	phone_btn.offset_top = -140
	phone_btn.offset_bottom = -50
	layer.add_child(phone_btn)
	sb = StyleBoxFlat.new()
	sb.bg_color = Color(0.97, 0.97, 0.96, 0.98)
	sb.border_color = Color(0.2, 0.22, 0.26)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(26)
	sb.set_content_margin_all(26)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", sb)
	panel.visible = false
	layer.add_child(panel)

	if "--night" in OS.get_cmdline_user_args():
		clock = 0.85
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			var xy := a.substr(5).split(",")
			player = Vector2(float(xy[0]), float(xy[1])) * BLOCK + Vector2(BLOCK * 0.5, 0)
			if in_car != null:
				in_car.p = player
			_stream(true)
	if "--buytest" in OS.get_cmdline_user_args():
		money = 2000000
		get_tree().create_timer(2.0).timeout.connect(func(): _buy_house(Data.HOUSES[1]))
		get_tree().create_timer(5.0).timeout.connect(func(): _buy_biz({"kind": "cafe", "id": "0_3"}))
		get_tree().create_timer(8.0).timeout.connect(func():
			_new_day()
			print("BUYTEST money=", money, " houses=", owned_houses, " biz=", owned_biz, " income=", _income()))
		get_tree().create_timer(9.0).timeout.connect(_phone_cars)
		get_tree().create_timer(10.0).timeout.connect(_phone_biz)
		get_tree().create_timer(11.0).timeout.connect(_shop_skins)
		get_tree().create_timer(12.0).timeout.connect(_shop_houses)
		get_tree().create_timer(13.0).timeout.connect(_phone_jobs)
	if "--phone" in OS.get_cmdline_user_args():
		get_tree().create_timer(2.0).timeout.connect(_open_phone)
	_stream(true)
	if fresh:
		# Première seconde : sur le scooter, une commande tombe.
		var sc := _make_car(player, 0.0, "pizza", 0, "mine")
		cars.append(sc)
		in_car = sc
		var first := "pizza"
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--job="):
				first = a.substr(6)
		_start_job(first, true)
		if first == "pizza":
			_notify("PIZZA BELLA : une commande ! Livre-la vite.")
	else:
		hint_done = true


# ---------------------------------------------------------------- monde par morceaux

func _chunk_key(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / CH), floori(p.y / CH))


func _stream(all := false) -> void:
	var pk := _chunk_key(player)
	var made := 0
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var k := pk + Vector2i(dx, dy)
			if chunks.has(k) or absi(k.x) > LIMIT or absi(k.y) > LIMIT:
				continue
			if made > 0 and not all:
				return
			_load_chunk(k)
			made += 1
	for k in chunks.keys():
		if absi(k.x - pk.x) > 2 or absi(k.y - pk.y) > 2:
			_unload_chunk(k)


func _load_chunk(k: Vector2i) -> void:
	var c := World.new()
	c.setup(k.x, k.y, seed, tex)
	chunks[k] = c
	add_child(c)
	for b in c.buildings:
		_index(b.r)
	for r in c.solids:
		_index(r)
	for s in c.spawn_cars:
		var pick: int = s.pick
		var kind: String = Data.TRAFFIC[pick % Data.TRAFFIC.size()]
		if kind == "bus":
			kind = "van"
		if s.get("scooter", false):
			kind = "scooter"
		var car := _make_car(s.p, s.a, kind, pick / 3, k)
		if not _solid(car.p, 20):
			cars.append(car)


func _unload_chunk(k: Vector2i) -> void:
	var c: Node2D = chunks[k]
	for b in c.buildings:
		_unindex(b.r)
	for r in c.solids:
		_unindex(r)
	cars = cars.filter(func(car): return car == in_car or not (typeof(car.owner) == TYPE_VECTOR2I and car.owner == k))
	chunks.erase(k)
	c.queue_free()


func _index(r: Rect2) -> void:
	var a := Vector2i(floori(r.position.x / BLOCK), floori(r.position.y / BLOCK))
	var b := Vector2i(floori(r.end.x / BLOCK), floori(r.end.y / BLOCK))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var key := Vector2i(x, y)
			if not solid_index.has(key):
				solid_index[key] = []
			solid_index[key].append(r)


func _unindex(r: Rect2) -> void:
	var a := Vector2i(floori(r.position.x / BLOCK), floori(r.position.y / BLOCK))
	var b := Vector2i(floori(r.end.x / BLOCK), floori(r.end.y / BLOCK))
	for x in range(a.x, b.x + 1):
		for y in range(a.y, b.y + 1):
			var key := Vector2i(x, y)
			if solid_index.has(key):
				solid_index[key].erase(r)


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


func _poi_kind(b: Vector2i) -> String:
	if not poi_cache.has(b):
		poi_cache[b] = World.poi_at(seed, b.x, b.y)
	return poi_cache[b]


func _block_of(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / BLOCK), floori(p.y / BLOCK))


## Porte d'entrée d'un lieu (devant le bâtiment), calculée comme dans world.gd.
func _poi_door(b: Vector2i) -> Vector2:
	for k in chunks:
		for poi in chunks[k].pois:
			if poi.block == b:
				return poi.p
	return Vector2(b) * BLOCK + Vector2(BLOCK * 0.5, BLOCK * 0.62)


func _nearest_poi(kind: String, from: Vector2, radius := 16, skip := {}) -> Vector2i:
	var c := _block_of(from)
	var best := Vector2i(9999, 9999)
	var bd := INF
	for dx in range(-radius, radius + 1):
		for dy in range(-radius, radius + 1):
			var b := c + Vector2i(dx, dy)
			if _poi_kind(b) == kind and not skip.has("%d_%d" % [b.x, b.y]):
				var d := Vector2(dx, dy).length()
				if d < bd:
					bd = d
					best = b
	return best


func _all_doors() -> Array:
	var out: Array = []
	for k in chunks:
		out.append_array(chunks[k].doors)
	return out


func _random_door(from: Vector2, dmin: float, dmax: float):
	var all := _all_doors()
	all.shuffle()
	for d in all:
		var dd: float = d.distance_to(from)
		if dd > dmin and dd < dmax and not _solid(d, 6):
			return d
	return null


## Un point sur la chaussée, à une certaine distance.
func _road_point(from: Vector2, dmin: float, dmax: float) -> Vector2:
	for i in 20:
		var a := randf() * TAU
		var p := from + Vector2(cos(a), sin(a)) * randf_range(dmin, dmax)
		if randf() < 0.5:
			p.y = roundf(p.y / BLOCK) * BLOCK + (LANE if randf() < 0.5 else -LANE)
		else:
			p.x = roundf(p.x / BLOCK) * BLOCK + (LANE if randf() < 0.5 else -LANE)
		if not _solid(p, 60) and World.district_at(seed, _block_of(p).x, _block_of(p).y) != "mer":
			return p
	var sp := _snap_road(from)
	if _on_vertical(sp):
		sp.x += LANE
	else:
		sp.y += LANE
	return sp


func _make_car(p: Vector2, a: float, kind: String, variant: int, owner) -> Dictionary:
	var spec: Dictionary = Data.CARS[kind]
	var tn := ""
	if spec.has("tex"):
		var arr: Array = spec.tex
		tn = arr[absi(variant) % arr.size()]
	else:
		tn = "car_%s_%d" % [kind, absi(variant) % int(spec.n)]
	return {"p": p, "a": a, "v": 0.0, "kind": kind, "tex": tn, "hp": spec.hp, "owner": owner, "ai": false, "d": Vector2i.ZERO,
		"cop": false, "stuck": 0.0, "hazard": false, "suspect": false, "variant": variant}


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


func _here_poi():
	for k in chunks:
		for poi in chunks[k].pois:
			if player.distance_to(poi.p) < 150:
				return poi
	return null


func _find_action() -> void:
	action_kind = ""
	action_target = null
	if in_car != null:
		action_kind = "out"
		action_label = "DESCENDRE"
		return
	var poi = _here_poi()
	if poi != null:
		var kind: String = poi.kind
		action_target = poi
		for j in Data.JOBS:
			if Data.JOBS[j].poi == kind and job == "":
				action_kind = "job"
				action_label = "TRAVAILLER ICI"
		if kind == "concession":
			action_kind = "cars"
			action_label = "ACHETER UNE VOITURE"
		elif kind == "boutique":
			action_kind = "skins"
			action_label = "TENUES"
		elif kind == "agence":
			action_kind = "houses"
			action_label = "LOGEMENTS"
		elif kind == "logement" or kind == "maison":
			var h = _house_at(poi.block)
			if h != null and h.id in owned_houses:
				action_kind = "sleep"
				action_label = "DORMIR"
			elif h != null:
				action_kind = "buyhouse"
				action_label = "ACHETER %s" % _money_text(h.price)
		elif kind == "cafe" and energy < 90 and action_kind == "":
			action_kind = "eat"
			action_label = "MANGER (8 €)"
		if Data.BUSINESS.has(kind) and not owned_biz.has(poi.id) and action_kind == "":
			action_kind = "buybiz"
			action_label = "RACHETER (%s)" % _money_text(Data.BUSINESS[kind].price)
		elif Data.BUSINESS.has(kind) and not owned_biz.has(poi.id) and job == "" and action_kind == "job":
			pass
		if action_kind != "":
			return
	var best := 9999.0
	for c in cars:
		if c.cop and wanted > 0:
			continue
		var dc: float = player.distance_to(c.p) - _car_size(c).x * 0.3
		if dc < 70 and dc < best and c.hp > 0:
			best = dc
			action_kind = "in"
			action_label = "MONTER"
			action_target = c


func _action() -> void:
	if paused:
		return
	sfx.play("click")
	match action_kind:
		"out":
			var side := Vector2.RIGHT.rotated(in_car.a + PI / 2) * (_car_size(in_car).y * 0.5 + 22)
			player = in_car.p + side if not _solid(in_car.p + side, 12) else in_car.p - side
			in_car.v *= 0.3
			in_car = null
		"in":
			var c: Dictionary = action_target
			if c.ai:
				# On sort le conducteur : la police n'aime pas ça.
				c.ai = false
				c.v = 0.0
				_add_heat(0.7)
				subtitle.say("Conducteur", ["Hé ! C'est ma voiture !", "Au voleur !", "Mais vous êtes fou ?!"][randi() % 3], Color("ff8a6a"))
			c.owner = "free" if typeof(c.owner) != TYPE_STRING else c.owner
			in_car = c
			_on_enter_car(c)
		"job":
			var poi: Dictionary = action_target
			for j in Data.JOBS:
				if Data.JOBS[j].poi == poi.kind:
					_offer_job(j)
		"cars":
			_shop_cars()
		"skins":
			_shop_skins()
		"houses":
			_shop_houses()
		"buyhouse":
			var h = _house_at(action_target.block)
			_buy_house(h)
		"buybiz":
			_buy_biz(action_target)
		"sleep":
			_sleep()
		"eat":
			if money >= 8:
				money -= 8
				energy = minf(100.0, energy + 35.0)
				sfx.play("cash")
				_notify("Un bon repas : +35 énergie")


# ---------------------------------------------------------------- boucle

func _process(delta: float) -> void:
	t += delta
	hud.size = get_viewport_rect().size
	subtitle.visible = not paused
	phone_btn.visible = not paused
	if paused:
		action_btn.visible = false
		brake_btn.visible = false
		hud.queue_redraw()
		return
	var prev_clock := clock
	clock = fposmod(clock + delta / CYCLE, 1.0)
	if prev_clock < 0.27 and clock >= 0.27:
		_new_day()
	energy = maxf(0.0, energy - delta * 0.06)
	var input := joy_vec
	var kb := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if kb != Vector2.ZERO:
		input = kb
	if GS.autoplay:
		input = _autopilot()
		if int(t * 30) % 150 == 0:
			var ob0 := _objective()
			print("T", int(t), " ", ob0.text, " d=", int(player.distance_to(ob0.target)) if ob0.target != null else -1, " car=", in_car.kind if in_car != null else "-", " v=", int(in_car.v) if in_car != null else 0, " p=", Vector2i(player))
		var obt = _objective().target
		if obt != null:
			if action_kind == "in" and action_target is Dictionary and action_target.p.distance_to(obt) < 30:
				_action()
			elif in_car != null and task.get("kind", "") == "steal" and not task.has("taken") and player.distance_to(obt) < 160:
				action_kind = "out"
				_action()
			elif in_car != null and task.get("kind", "") == "rob" and not task.has("loot") and player.distance_to(obt) < 220:
				action_kind = "out"
				_action()
			elif in_car == null and task.get("kind", "") == "rob" and task.has("loot") and action_kind == "in":
				_action()
	if input.length() > 0.2:
		joy_used += delta
	if in_car != null:
		_drive(in_car, input, delta)
		player = in_car.p
		if in_car.hp <= 0:
			var was_job: bool = in_car.owner is String and in_car.owner == "job" and job != "" and in_car.kind == Data.JOBS[job].car
			_notify("Ton véhicule est hors d'usage.")
			action_kind = "out"
			_action()
			if was_job:
				var rp := _road_point(player, 60, 260)
				var nc := _make_car(rp, 0.0, Data.JOBS[job].car, 0, "job")
				cars.append(nc)
				in_car = nc
				player = nc.p
				money = maxi(0, money - 50)
				_notify("Ton patron t'envoie un véhicule neuf (-50 €).")
	else:
		_walk(input, delta)
	_stream()
	_update_traffic(delta)
	_update_cars(delta)
	_update_peds(delta)
	_update_police(delta)
	_update_job(delta)
	_update_fx(delta)
	_find_action()
	var pb := _block_of(player)
	var dn: String = World.NAMES.get(World.district_at(seed, pb.x, pb.y), "")
	if dn != district:
		district = dn
		district_t = 3.0
	district_t = maxf(0.0, district_t - delta)
	notif.t = maxf(0.0, notif.t - delta)
	banner.t = maxf(0.0, banner.t - delta)
	deliver_cd = maxf(0.0, deliver_cd - delta)
	if gps != null and player.distance_to(gps.p) < 160:
		gps = null
	save_cd -= delta
	if save_cd <= 0:
		save_cd = 15.0
		_save()

	action_btn.visible = action_kind != ""
	action_btn.text = action_label
	brake_btn.visible = in_car != null
	sky.color = _sky_color()
	var speed: float = absf(in_car.v) if in_car != null else 0.0
	cam.position = player + (Vector2.RIGHT.rotated(in_car.a) * speed * 0.35 if in_car != null else Vector2.ZERO)
	var z := lerpf(0.95, 0.62, clampf(speed / 750.0, 0.0, 1.0))
	cam.zoom = cam.zoom.lerp(Vector2(z, z), delta * 1.5)
	var vsz := get_viewport_rect().size
	clouds.material.set_shader_parameter("cam", cam.get_screen_center_position())
	clouds.material.set_shader_parameter("view", vsz / cam.zoom)
	clouds.material.set_shader_parameter("strength", 0.2 * (1.0 - night_amount()))
	sfx.update(speed, in_car != null, night_amount(), 1.0 if wanted > 0 else 0.0, in_car != null and Data.CARS[in_car.kind].get("two", false))
	ents.queue_redraw()
	marks.queue_redraw()
	glow.queue_redraw()
	hud.queue_redraw()


func _snap_road(q: Vector2) -> Vector2:
	var cx := roundf(q.x / BLOCK) * BLOCK
	var cy := roundf(q.y / BLOCK) * BLOCK
	if absf(q.x - cx) < absf(q.y - cy):
		return Vector2(cx, q.y)
	return Vector2(q.x, cy)


func _on_vertical(q: Vector2) -> bool:
	return absf(q.x - roundf(q.x / BLOCK) * BLOCK) <= absf(q.y - roundf(q.y / BLOCK) * BLOCK)


func _route(from: Vector2, to: Vector2) -> PackedVector2Array:
	# Itinéraire GPS par les rues (grille).
	var out := PackedVector2Array([from])
	if from.distance_to(to) < 260:
		out.append(to)
		return out
	var s0 := _snap_road(from)
	var e0 := _snap_road(to)
	out.append(s0)
	var sv := _on_vertical(s0)
	var ev := _on_vertical(e0)
	if sv and ev:
		if absf(s0.x - e0.x) > 1.0:
			var yy := roundf(e0.y / BLOCK) * BLOCK
			if absf(yy - s0.y) < 1.0 and false:
				pass
			out.append(Vector2(s0.x, yy))
			out.append(Vector2(e0.x, yy))
	elif not sv and not ev:
		if absf(s0.y - e0.y) > 1.0:
			var xx := roundf(e0.x / BLOCK) * BLOCK
			out.append(Vector2(xx, s0.y))
			out.append(Vector2(xx, e0.y))
	elif sv:
		out.append(Vector2(s0.x, e0.y))
	else:
		out.append(Vector2(e0.x, s0.y))
	out.append(e0)
	out.append(to)
	return out


var ap_stuck := 0.0
var ap_back := 0.0


func _autopilot() -> Vector2:
	# Pilote de démonstration : suit l'itinéraire GPS.
	var dt := get_process_delta_time()
	if ap_back > 0.0 and in_car != null:
		ap_back -= dt
		return -Vector2.RIGHT.rotated(in_car.a).rotated(0.5)
	if in_car != null and absf(in_car.v) < 40.0 and not brake_held:
		ap_stuck += dt
		if ap_stuck > 1.5:
			ap_stuck = 0.0
			ap_back = 1.0
	else:
		ap_stuck = 0.0
	var tg = _objective().target
	if tg == null:
		return Vector2(sin(t * 0.3), cos(t * 0.2)).normalized() * 0.8
	var to: Vector2 = tg - player
	if to.length() < 60:
		brake_held = true
		return Vector2.ZERO
	brake_held = false
	var path := _route(player, tg)
	var aim: Vector2 = tg
	for i in range(1, path.size()):
		if path[i].distance_to(player) > 70.0:
			aim = path[i]
			break
	var dir := (aim - player).normalized()
	for a in [0.0, 0.4, -0.4, 0.9, -0.9, 1.5, -1.5]:
		var d2 := dir.rotated(a)
		if not _solid(player + d2 * 90.0, 24):
			return d2 * (0.6 if to.length() < 300 or player.distance_to(aim) < 200 else 1.0)
	return dir


func night_amount() -> float:
	var d := absf(clock - 0.5) * 2.0
	return smoothstep(0.45, 0.62, d)


func _sky_color() -> Color:
	var keys := [
		[0.0, Color(0.36, 0.40, 0.64)], [0.2, Color(0.42, 0.42, 0.66)], [0.27, Color(1.0, 0.82, 0.78)],
		[0.35, Color(1.0, 0.98, 0.95)], [0.65, Color(1.0, 1.0, 0.98)], [0.74, Color(1.0, 0.8, 0.62)],
		[0.8, Color(0.48, 0.44, 0.68)], [1.0, Color(0.36, 0.40, 0.64)]]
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
		var sp := 260.0 * (0.7 if energy <= 0.0 else 1.0)
		var step := input * sp * delta
		if not _solid(player + Vector2(step.x, 0), 12):
			player.x += step.x
		if not _solid(player + Vector2(0, step.y), 12):
			player.y += step.y


## Conduite arcade : le véhicule tourne vers la direction du joystick, accélère selon l'inclinaison.
func _drive(c: Dictionary, input: Vector2, delta: float) -> void:
	var spec: Dictionary = Data.CARS[c.kind]
	if input.length() > 0.2:
		var want := input.angle()
		var diff := wrapf(want - c.a, -PI, PI)
		var reverse: bool = absf(diff) > 2.4 and c.v < 60.0
		if reverse:
			c.v = move_toward(c.v, -spec.max * 0.35, spec.acc * delta)
		else:
			var steer: float = clampf(diff * 1.8, -1.0, 1.0) * spec.turn * clampf(absf(c.v) / 150.0, 0.0, 1.0)
			c.a += steer * delta
			var top: float = spec.max * input.length() * (1.0 - absf(diff) / PI * 0.6)
			c.v = move_toward(c.v, top, spec.acc * delta)
	else:
		c.v = move_toward(c.v, 0.0, 320.0 * delta)
	if brake_held:
		c.v = move_toward(c.v, 0.0, 1300.0 * delta)


## Déplacement et chocs de tous les véhicules.
func _update_cars(delta: float) -> void:
	for c in cars:
		c.hit_cd = maxf(0.0, c.get("hit_cd", 0.0) - delta)
		# Coincé dans un mur : on le ramène doucement vers la rue.
		if (c == in_car or c.v != 0.0) and _solid(c.p, 14):
			c.p = c.p.move_toward(_snap_road(c.p), 260.0 * delta)
		if c.v == 0.0:
			continue
		var fwd := Vector2.RIGHT.rotated(c.a)
		var sz := _car_size(c)
		var mv: Vector2 = fwd * c.v * delta
		var nose_off: Vector2 = fwd * signf(c.v) * sz.x * 0.42
		var next: Vector2 = c.p + mv
		if _solid(next + nose_off, sz.y * 0.3) or _solid(next, sz.y * 0.38):
			var head_on := true
			# Glisse le long du mur si on l'aborde de biais.
			var comps := [Vector2(mv.x, 0), Vector2(0, mv.y)]
			if absf(mv.y) > absf(mv.x):
				comps.reverse()
			for cm in comps:
				var q: Vector2 = c.p + cm
				if cm.length() > 0.05 and not _solid(q + nose_off, sz.y * 0.3) and not _solid(q, sz.y * 0.38):
					c.p = q
					head_on = cm.length() < mv.length() * 0.5
					c.v *= 0.96
					break
			if head_on:
				if absf(c.v) > 220 and c.hit_cd <= 0.0:
					c.hit_cd = 0.6
					c.hp -= absf(c.v) * 0.012
					_burst(c.p + nose_off, Color("ffe08a"), 8)
					if c == in_car:
						sfx.play("crash", -4.0, 1.0, 0.3)
				c.v = -c.v * 0.25
				c.stuck += 0.3
		else:
			c.p = next
		# Les autres véhicules.
		for o in cars:
			if o == c or o.p.distance_to(c.p) > sz.x * 0.5 + 40:
				continue
			var osz := _car_size(o)
			if o.p.distance_to(c.p) < (sz.y + osz.y) * 0.5 + 6:
				var push: Vector2 = (o.p - c.p).normalized()
				if fwd.dot(push) * signf(c.v) > 0.25:
					var rel := absf(c.v)
					if not _solid(o.p + push * rel * delta, 16):
						o.p += push * rel * delta * 0.9
					if rel > 160 and c.hit_cd <= 0.0:
						c.hit_cd = 0.6
						o.hp -= rel * 0.03
						c.hp -= rel * 0.01
						if c == in_car or o == in_car:
							sfx.play("crash", -6.0, 1.1, 0.3)
							_burst((o.p + c.p) * 0.5, Color("ffe08a"), 10)
						if o.ai and c == in_car:
							o.ai = false
							o.v = c.v * 0.5
							o.a = c.a
							sfx.play("horn", -8.0, randf_range(0.9, 1.1), 0.6)
							_add_heat(0.3)
						if o.suspect and c == in_car:
							o.hp -= rel * 0.06
							_burst(o.p, Color("ffd23a"), 14)
					c.v *= 0.9
		if c != in_car and not c.ai and not c.cop and not c.suspect:
			c.v = move_toward(c.v, 0.0, 420.0 * delta)


# ---------------------------------------------------------------- circulation

func _lane_offset(d: Vector2i) -> Vector2:
	return Vector2(-d.y, d.x) * LANE


func _update_traffic(delta: float) -> void:
	traffic_cd -= delta
	var n_ai := 0
	for c in cars:
		if c.ai:
			n_ai += 1
	var want := int(lerpf(20.0, 9.0, night_amount()))
	if traffic_cd <= 0.0 and n_ai < want:
		traffic_cd = 0.25
		_spawn_traffic()
	for c in cars.duplicate():
		if not c.ai:
			continue
		if c.p.distance_to(player) > 2700:
			cars.erase(c)
			continue
		_ai_drive(c, delta)


func _spawn_traffic() -> void:
	var pb := _block_of(player)
	var cross := Vector2i(pb.x + randi_range(-3, 3), pb.y + randi_range(-3, 3))
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var d: Vector2i = dirs[randi() % 4]
	var p := Vector2(cross) * BLOCK + Vector2(d) * randf_range(120, 480) + _lane_offset(d)
	if p.distance_to(player) < 800 or _solid(p, 30):
		return
	if World.district_at(seed, floori(p.x / BLOCK), floori(p.y / BLOCK)) == "mer" and p.y > World.SEA_Y * BLOCK + 10:
		return
	for o in cars:
		if o.p.distance_to(p) < 160:
			return
	var kind: String = Data.TRAFFIC[randi() % Data.TRAFFIC.size()]
	var c := _make_car(p, Vector2(d).angle(), kind, randi(), "traffic")
	c.ai = true
	c.d = d
	c.v = 0.0
	c.cruise = randf_range(230, 330) if kind != "bus" else 200.0
	c.turn = -1
	cars.append(c)


func _ai_drive(c: Dictionary, delta: float) -> void:
	var dv := Vector2(c.d)
	# Freine s'il y a quelqu'un devant.
	var blocked := false
	var me: Vector2 = c.p
	for o in cars:
		if o == c:
			continue
		var rel: Vector2 = o.p - me
		var ahead := rel.dot(dv)
		if ahead > 0 and ahead < 150 and absf(rel.cross(dv)) < 34:
			blocked = true
			break
	if not blocked:
		var rp: Vector2 = player - me
		var ah := rp.dot(dv)
		if ah > 0 and ah < 140 and absf(rp.cross(dv)) < 40:
			blocked = true
			if randf() < 0.01:
				sfx.play("horn", -12.0, randf_range(0.9, 1.2), 2.0)
	for pd in peds:
		var rp2: Vector2 = pd.p - me
		var ah2 := rp2.dot(dv)
		if ah2 > 0 and ah2 < 110 and absf(rp2.cross(dv)) < 30:
			blocked = true
	if blocked:
		c.stuck += delta
		if c.stuck < 4.0:
			c.v = move_toward(c.v, 0.0, 900.0 * delta)
		else:
			c.v = move_toward(c.v, c.cruise * 0.5, 300.0 * delta)
			if c.stuck > 5.5:
				c.stuck = 0.0
	else:
		c.stuck = 0.0
		c.v = move_toward(c.v, c.cruise, 260.0 * delta)
	# Carrefours : choisit sa direction en approchant, tourne au bon endroit.
	var axis := 0 if c.d.x != 0 else 1
	var pos: float = me.x if axis == 0 else me.y
	var sgn := float(c.d.x + c.d.y)
	var next_idx := (floori((pos + LANE * 1.5) / BLOCK) + 1) if sgn > 0 else (ceili((pos - LANE * 1.5) / BLOCK) - 1)
	if not c.get("has_turn", false):
		var opts: Array = [c.d, Vector2i(-c.d.y, c.d.x), Vector2i(c.d.y, -c.d.x)]
		var cross_block := Vector2i(next_idx, roundi(me.y / BLOCK)) if axis == 0 else Vector2i(roundi(me.x / BLOCK), next_idx)
		var ok: Array = []
		for nd in opts:
			var nb: Vector2i = cross_block + nd
			if nb.y >= World.SEA_Y or (nd.y > 0 and cross_block.y >= World.SEA_Y - 1):
				continue
			ok.append(nd)
		if ok.is_empty():
			ok = [Vector2i(-c.d.x, -c.d.y)]
		c.turn = ok[0] if (randf() < 0.5 and ok[0] == c.d) else ok[randi() % ok.size()]
		c.cross = next_idx * BLOCK
		c.has_turn = true
	var nd2: Vector2i = c.turn
	var cross_f: float = c.cross
	var turn_at: float = cross_f + sgn * LANE * 2.0
	if nd2 != c.d:
		var lo := _lane_offset(nd2)
		turn_at = cross_f + (lo.x if axis == 0 else lo.y)
	var step: float = c.v * delta
	if (pos + sgn * step - turn_at) * sgn >= 0.0:
		if nd2 != c.d:
			if axis == 0:
				me.x = turn_at
			else:
				me.y = turn_at
			c.p = me
			c.v *= 0.75
			c.d = nd2
		c.has_turn = false
	var dv2 := Vector2(c.d)
	c.p = c.p + dv2 * c.v * delta
	# Recale sur sa voie.
	var lane := _lane_offset(c.d)
	if c.d.x != 0:
		c.p.y = lerpf(c.p.y, roundf((c.p.y - lane.y) / BLOCK) * BLOCK + lane.y, 0.2)
	else:
		c.p.x = lerpf(c.p.x, roundf((c.p.x - lane.x) / BLOCK) * BLOCK + lane.x, 0.2)
	c.a = lerp_angle(c.a, dv2.angle(), minf(1.0, delta * 8.0))


# ---------------------------------------------------------------- passants

func _update_peds(delta: float) -> void:
	ped_cd -= delta
	if ped_cd <= 0.0 and peds.size() < 26:
		ped_cd = 0.3
		var pb := _block_of(player) + Vector2i(randi_range(-2, 2), randi_range(-2, 2))
		var dist := World.district_at(seed, pb.x, pb.y)
		if dist != "mer":
			var lot := Rect2(Vector2(pb) * BLOCK + Vector2(85, 85), Vector2(BLOCK - 170, BLOCK - 170)).grow(-12)
			var ped := {"lot": lot, "s": randf() * 2.0 * (lot.size.x + lot.size.y), "dir": 1.0 if randf() < 0.5 else -1.0,
				"sp": randf_range(50, 80), "tex": "ped_%d" % (randi() % 12), "down": 0.0, "ph": randf() * TAU, "p": Vector2.ZERO, "hail": false, "flee": 0.0}
			ped.p = _perim(lot, ped.s)
			if ped.p.distance_to(player) > 500:
				peds.append(ped)
	for pd in peds.duplicate():
		if pd.p.distance_to(player) > 1900 and not pd.hail:
			peds.erase(pd)
			continue
		if pd.down > 0.0:
			pd.down -= delta
			continue
		var L: float = 2.0 * (pd.lot.size.x + pd.lot.size.y)
		var sp: float = pd.sp
		if in_car != null and absf(in_car.v) > 200 and pd.p.distance_to(in_car.p) < 200:
			pd.flee = 1.0
		if pd.flee > 0.0:
			pd.flee -= delta
			sp *= 2.6
		if pd.hail:
			sp = 0.0
		pd.s = fposmod(pd.s + pd.dir * sp * delta, L)
		var np := _perim(pd.lot, pd.s)
		if np != pd.p:
			pd.face = (np - pd.p).normalized()
		pd.p = np
		pd.ph += delta * sp * 0.12
		# Renversé par une voiture lancée.
		if in_car != null and absf(in_car.v) > 170 and pd.p.distance_to(in_car.p) < _car_size(in_car).x * 0.4:
			pd.down = 6.0
			sfx.play("hit", -4.0)
			_burst(pd.p, Color("ffffff"), 8)
			_add_heat(0.55)


func _perim(r: Rect2, s: float) -> Vector2:
	var w := r.size.x
	var h := r.size.y
	if s < w:
		return r.position + Vector2(s, 0)
	s -= w
	if s < h:
		return r.position + Vector2(w, s)
	s -= h
	if s < w:
		return r.position + Vector2(w - s, h)
	s -= w
	return r.position + Vector2(0, h - s)


# ---------------------------------------------------------------- police

func _add_heat(h: float) -> void:
	if job == "policier":
		return
	if wanted > 0:
		wanted_t = 0.0
		return
	heat += h
	if heat >= 1.0:
		heat = 0.0
		_add_wanted(1)
	elif heat > 0.5:
		_notify("Attention, les gens appellent la police...")


func _add_wanted(n: int) -> void:
	if job == "policier":
		return
	var before := wanted
	wanted = clampi(wanted + n, 0, 5)
	wanted_t = 0.0
	if wanted > before:
		sfx.play("siren_hit", -6.0, 1.0, 0.5)


func _update_police(delta: float) -> void:
	var cops: Array = []
	for c in cars:
		if c.cop:
			cops.append(c)
	heat = maxf(0.0, heat - delta * 0.04)
	if wanted == 0:
		for c in cops:
			if c.p.distance_to(player) > 1200:
				cars.erase(c)
			else:
				c.v = move_toward(c.v, 0.0, 300 * delta)
		busted_t = 0.0
		return
	var want := wanted
	if cops.size() < want and randf() < delta * 0.6:
		var p := _road_point(player, 900, 1300)
		var cop := _make_car(p, (player - p).angle(), "police", 0, "cop")
		cop.cop = true
		cars.append(cop)
	var seen := false
	for c in cops:
		var to: Vector2 = player - c.p
		var d := to.length()
		if d < 750:
			seen = true
		_chase_drive(c, to.normalized(), delta, 0.82 + wanted * 0.03)
		if d > 2600:
			cars.erase(c)
	# Perdre la police : rester hors de vue.
	if not seen:
		wanted_t += delta
		if wanted_t > 4.5:
			wanted -= 1
			wanted_t = 0.0
			if wanted == 0:
				_notify("Tu as semé la police.")
	else:
		wanted_t = 0.0
	# Arrestation : quand on est coincé tout près d'une voiture de police.
	var caught := false
	for c in cops:
		if c.p.distance_to(player) < 95 and (in_car == null or absf(in_car.v) < 40):
			caught = true
	busted_t = busted_t + delta if caught else maxf(0.0, busted_t - delta)
	if busted_t > 2.5:
		_busted()


## Conduite de poursuite : vise une direction en contournant les obstacles.
func _chase_drive(c: Dictionary, dir: Vector2, delta: float, power: float) -> void:
	var spec: Dictionary = Data.CARS[c.kind]
	var best := dir
	for a in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4]:
		var d2 := dir.rotated(a)
		if not _solid(c.p + d2 * 140.0, 30):
			best = d2
			break
	if c.stuck > 1.0:
		c.v = -200.0
		c.a += 1.2 * delta
		c.stuck = maxf(0.0, c.stuck - delta * 0.7)
		return
	c.stuck = maxf(0.0, c.stuck - delta * 0.3)
	var diff := wrapf(best.angle() - c.a, -PI, PI)
	c.a += clampf(diff * 2.0, -1.0, 1.0) * spec.turn * delta * clampf(absf(c.v) / 150.0, 0.3, 1.0)
	c.v = move_toward(c.v, spec.max * power * (1.0 - absf(diff) / PI * 0.5), spec.acc * delta)


func _busted() -> void:
	var fine := maxi(50, int(money * 0.1))
	money = maxi(0, money - fine)
	wanted = 0
	busted_t = 0.0
	for c in cars.duplicate():
		if c.cop:
			cars.erase(c)
	if job == "gangster":
		_end_job(false)
	sfx.play("quest_fail")
	_card("ARRÊTÉ !", "Amende : %s" % _money_text(fine), "La prochaine fois, sème-les avant qu'ils te coincent.", "", [["CONTINUER", func(): pass]], Color("2f6bff"))


# ---------------------------------------------------------------- métiers

func _offer_job(j: String) -> void:
	var info: Dictionary = Data.JOBS[j]
	_card("MÉTIER", info.name, info.pitch, "Niveau %d" % _level(j), [["COMMENCER", func(): _start_job(j)], ["PLUS TARD", func(): pass]], Color(info.col))


func _level(j: String) -> int:
	return mini(10, 1 + int(xp.get(j, 0) / 100))


func _start_job(j: String, quiet := false) -> void:
	job = j
	tasks_done = 0
	shift_pay = 0
	var info: Dictionary = Data.JOBS[j]
	# Le véhicule de service apparaît à côté de toi.
	if info.car != "" and (in_car == null or in_car.kind != info.car):
		var p := player + Vector2(0, 70)
		if _solid(p, 60):
			p = _road_point(player, 60, 200)
		var c := _make_car(p, 0.0, info.car, 0, "job")
		cars.append(c)
		# On saute directement dans le véhicule de service.
		if in_car != null:
			in_car.v = 0.0
		in_car = c
		player = c.p
		_on_enter_car(c)
	if not quiet:
		sfx.play("quest_start")
		_banner(info.name.to_upper(), "C'est parti !")
	_next_task()


func _end_job(ok := true) -> void:
	var j := job
	if j == "":
		return
	job = ""
	task = {}
	if ok and tasks_done > 0:
		var lvl_before := _level(j)
		xp[j] = xp.get(j, 0) + 30 * tasks_done
		var up := _level(j) > lvl_before
		sfx.play("quest_done")
		_card("FIN DE SERVICE", Data.JOBS[j].name, "%d mission%s réussie%s" % [tasks_done, "s" if tasks_done > 1 else "", "s" if tasks_done > 1 else ""],
			"+%s%s" % [_money_text(shift_pay), "\nNIVEAU %d ! Tu gagnes plus maintenant." % _level(j) if up else ""],
			[["CONTINUER", func(): pass], ["ENCORE UN SERVICE", func(): _start_job(j)]], Color("3fae6a"))
	_save()


func _pay(base: float) -> int:
	var amount := int(base * (1.0 + 0.15 * (_level(job) - 1)))
	money += amount
	shift_pay += amount
	if GS.autoplay:
		print("PAY ", job, " ", amount, " t=", int(t))
	stats.gagne += amount
	sfx.play("cash")
	_float_text(player, "+%d €" % amount, Color("7fe8a0"))
	return amount


func _next_task() -> void:
	var info: Dictionary = Data.JOBS[job]
	if tasks_done >= info.tasks:
		_end_job()
		return
	match job:
		"pizza":
			var d = _random_door(player, 600 if tasks_done > 0 else 450, 1500 if tasks_done > 0 else 900)
			if d == null:
				d = player + Vector2(600, 0)
			task = {"kind": "deliver", "p": d, "time": player.distance_to(d) / 230.0 + 14.0, "max": 0.0}
			task.max = task.time
		"journaux":
			var pts: Array = []
			var from := player
			for i in 8:
				var d = _random_door(from, 200, 700)
				if d == null:
					break
				var dup := false
				for q in pts:
					if q.distance_to(d) < 150:
						dup = true
				if dup:
					continue
				pts.append(d)
				from = d
			if pts.size() < 3:
				for i in 6:
					var d3 = _random_door(player, 500, 1800)
					if d3 != null:
						pts.append(d3)
			task = {"kind": "route", "pts": pts, "done": 0, "time": 40.0 + pts.size() * 10.0}
		"taxi":
			var cp := _sidewalk_point(player, 350, 800)
			var ped := {"lot": Rect2(cp, Vector2.ONE), "s": 0.0, "dir": 1.0, "sp": 0.0, "tex": "ped_%d" % (randi() % 12), "down": 0.0, "ph": 0.0, "p": cp, "hail": true, "flee": 0.0, "face": Vector2.DOWN}
			peds.append(ped)
			task = {"kind": "pickup", "ped": ped, "p": cp}
		"depanneur":
			var p := _road_point(player, 700, 1400)
			var wreck := _make_car(p, randf() * TAU, Data.TRAFFIC[randi() % 6], randi(), "job")
			wreck.hazard = true
			cars.append(wreck)
			task = {"kind": "tow", "car": wreck, "p": p}
		"ambulancier":
			var p2 := _sidewalk_point(player, 700, 1400)
			var hurt := {"lot": Rect2(p2, Vector2.ONE), "s": 0.0, "dir": 1.0, "sp": 0.0, "tex": "ped_%d" % (randi() % 12), "down": 9999.0, "ph": 0.0, "p": p2, "hail": true, "flee": 0.0, "face": Vector2.DOWN}
			peds.append(hurt)
			task = {"kind": "patient", "ped": hurt, "p": p2, "time": player.distance_to(p2) / 220.0 + 25.0}
		"policier":
			var p3 := _road_point(player, 600, 900)
			var sus := _make_car(p3, randf() * TAU, ["sport", "berline", "suv"][randi() % 3], randi(), "job")
			sus.suspect = true
			sus.hp = 100.0
			cars.append(sus)
			task = {"kind": "chase", "car": sus}
			_notify("Suspect repéré ! Percute-le pour l'arrêter.")
		"gangster":
			var kind := tasks_done % 3
			if kind == 0:
				var p4 := _road_point(player, 700, 1300)
				var target := _make_car(p4, 0.0, ["sport", "suv", "sport"][randi() % 3], randi(), "job")
				cars.append(target)
				task = {"kind": "steal", "car": target}
			elif kind == 1:
				var b := _nearest_poi("superette", player, 12)
				if b.x == 9999:
					b = _nearest_poi("cafe", player, 12)
				task = {"kind": "rob", "p": _poi_door(b) if b.x != 9999 else player + Vector2(500, 0), "hold": 0.0}
			else:
				var d2 = _random_door(player, 1200, 2200)
				task = {"kind": "package", "p": d2 if d2 != null else player + Vector2(1500, 0), "time": 60.0}
				_add_wanted(1)
			subtitle.say("Le Patron", Data.GANG_LINES[kind], Color("c0c4cc"), true)


func _sidewalk_point(from: Vector2, dmin: float, dmax: float) -> Vector2:
	for i in 20:
		var p := _road_point(from, dmin, dmax)
		# Décale sur le trottoir le plus proche.
		var bx := roundf(p.x / BLOCK) * BLOCK
		var by := roundf(p.y / BLOCK) * BLOCK
		var q := p
		if absf(p.x - bx) < absf(p.y - by):
			q.x = bx + (100.0 if p.x > bx else -100.0)
		else:
			q.y = by + (100.0 if p.y > by else -100.0)
		if not _solid(q, 10):
			return q
	return from + Vector2(400, 0)


func _job_vehicle_ok() -> bool:
	var need: String = Data.JOBS[job].car
	if job in ["pizza", "journaux", "gangster"]:
		return true
	return in_car != null and in_car.kind == need


func _stopped() -> bool:
	return in_car == null or absf(in_car.v) < 90.0


func _update_job(delta: float) -> void:
	if job == "" or task.is_empty():
		return
	if not _job_vehicle_ok():
		return
	match task.kind:
		"deliver":
			task.time -= delta
			if player.distance_to(task.p) < 150 and _stopped():
				var tip := maxf(0.0, task.time) * 0.6
				_pay(12.0 + task.max * 0.4 + tip)
				_float_text(task.p, "Merci !", Color.WHITE)
				tasks_done += 1
				stats.courses += 1
				_next_task()
			elif task.time <= -20.0:
				_notify("Trop tard, la pizza est froide... Commande suivante !")
				_next_task()
		"route":
			task.time -= delta
			for i in task.pts.size():
				var p: Vector2 = task.pts[i]
				if p.x < 1e8 and player.distance_to(p) < 190:
					task.pts[i] = Vector2(1e9, 1e9)
					task.done += 1
					flyers.append({"from": player, "to": p, "t": 0.0})
					sfx.play("throw", -4.0)
					_pay(5.0)
			var left := 0
			for p2 in task.pts:
				if p2.x < 1e8:
					left += 1
			if left == 0 or task.time <= 0.0:
				if left == 0:
					_pay(15.0)
					_banner("TOURNÉE COMPLÈTE !", "Bonus de ponctualité")
				tasks_done += 1
				_next_task()
		"pickup":
			if player.distance_to(task.p) < 140 and _stopped():
				peds.erase(task.ped)
				var d = _random_door(player, 900, 2200)
				task = {"kind": "ride", "p": d if d != null else player + Vector2(1200, 0), "from": player, "time": 0.0, "hp": in_car.hp}
				task.time = task.p.distance_to(player) / 260.0 + 12.0
				subtitle.say("Client", ["Bonjour ! Et vite, s'il vous plaît.", "Je suis super en retard...", "Vous pouvez mettre la radio ?"][randi() % 3], Color("bfe8dc"))
		"ride":
			task.time -= delta
			if player.distance_to(task.p) < 130 and _stopped():
				var dist: float = task.p.distance_to(task.from)
				var dmg: float = maxf(0.0, task.hp - in_car.hp)
				_pay(10.0 + dist / 50.0 + maxf(0.0, task.time) * 0.8 - dmg * 0.3)
				tasks_done += 1
				stats.courses += 1
				_next_task()
			elif task.time < -15.0:
				_notify("Le client en a eu marre et descend... Course suivante.")
				_next_task()
		"tow":
			var wr: Dictionary = task.car
			if not task.has("hooked"):
				if player.distance_to(wr.p) < 170 and _stopped():
					task.hooked = true
					var b := _nearest_poi("garage", player, 16)
					task.p = _poi_door(b) if b.x != 9999 else player + Vector2(1000, 0)
					_notify("Voiture accrochée ! Ramène-la au garage.")
					sfx.play("click")
			else:
				var back: Vector2 = in_car.p - Vector2.RIGHT.rotated(in_car.a) * (_car_size(in_car).x * 0.5 + _car_size(wr).x * 0.5 - 6)
				wr.p = wr.p.lerp(back, minf(1.0, delta * 10.0))
				wr.a = lerp_angle(wr.a, in_car.a, minf(1.0, delta * 6.0))
				if player.distance_to(task.p) < 200 and _stopped():
					cars.erase(wr)
					_pay(45.0)
					tasks_done += 1
					_next_task()
		"patient":
			task.time -= delta
			if not task.has("aboard"):
				if player.distance_to(task.p) < 140 and _stopped():
					peds.erase(task.ped)
					task.aboard = true
					var b2 := _nearest_poi("hopital", player, 16)
					task.p = _poi_door(b2) if b2.x != 9999 else player + Vector2(1000, 0)
					task.time = player.distance_to(task.p) / 240.0 + 15.0
					subtitle.say("Blessé", "Aïe... merci d'être venus...", Color("bfe8dc"))
			elif player.distance_to(task.p) < 170 and _stopped():
				_pay(30.0 + maxf(0.0, task.time) * 1.5)
				tasks_done += 1
				_next_task()
			if task.get("kind", "") == "patient" and task.time < -15.0:
				peds.erase(task.ped)
				_notify("Une autre équipe a pris le blessé en charge.")
				_next_task()
		"chase":
			var s: Dictionary = task.car
			if s.hp > 0:
				var away: Vector2 = (s.p - player).normalized()
				_chase_drive(s, away.rotated(sin(t * 0.7) * 0.6), delta, 0.8)
				if s.p.distance_to(player) > 2600:
					cars.erase(s)
					_notify("Le suspect s'est échappé...")
					_next_task()
			else:
				s.suspect = false
				s.v = 0.0
				s.hazard = true
				_pay(70.0)
				_banner("SUSPECT ARRÊTÉ", "Beau travail, agent.")
				tasks_done += 1
				_next_task()
		"steal":
			var tc: Dictionary = task.car
			if tc.hp <= 0 or not cars.has(tc):
				_notify("La voiture est fichue. Le Patron n'est pas content.")
				_next_task()
			elif in_car == tc:
				if not task.has("taken"):
					task.taken = true
					_add_wanted(1)
					var b3 := _nearest_poi("planque", player, 20)
					task.p = _poi_door(b3) if b3.x != 9999 else block_center(Vector2i(-6, -5))
				elif player.distance_to(task.p) < 200 and _stopped():
					cars.erase(tc)
					in_car = null
					_pay(260.0)
					tasks_done += 1
					_next_task()
		"rob":
			if not task.has("loot"):
				if player.distance_to(task.p) < 150 and in_car == null:
					task.hold += delta
					if task.hold > 4.0:
						task.loot = true
						_add_wanted(2)
						_notify("La caisse est à toi ! Sème la police et rentre à la planque.")
						var b4 := _nearest_poi("planque", player, 20)
						task.p = _poi_door(b4) if b4.x != 9999 else block_center(Vector2i(-6, -5))
			elif player.distance_to(task.p) < 180 and wanted == 0:
				_pay(450.0)
				tasks_done += 1
				_next_task()
		"package":
			task.time -= delta
			if player.distance_to(task.p) < 150 and _stopped():
				_pay(200.0 + maxf(0.0, task.time) * 3.0)
				tasks_done += 1
				_next_task()
			elif task.time < -15.0:
				_notify("Le client est parti. Le patron n'est pas content.")
				_next_task()


static func block_center(b: Vector2i) -> Vector2:
	return Vector2(b) * BLOCK + Vector2(BLOCK, BLOCK) * 0.5


func _on_enter_car(c: Dictionary) -> void:
	sfx.play("door", -6.0)


# ---------------------------------------------------------------- objectif

## Ce qu'il faut faire maintenant : une ligne, une cible.
func _objective() -> Dictionary:
	if job != "" and not task.is_empty():
		var info: Dictionary = Data.JOBS[job]
		var col := Color(info.col).lightened(0.2)
		if not _job_vehicle_ok():
			for c in cars:
				if c.kind == info.car and c.owner is String and c.owner == "job":
					return {"text": "Remonte dans ton véhicule", "target": c.p, "col": col}
		match task.kind:
			"deliver":
				return {"text": "Livre la pizza · %d s" % maxi(0, int(task.time)), "target": task.p, "col": col}
			"route":
				var best = null
				var bd := INF
				var left := 0
				for p in task.pts:
					if p.x < 1e8:
						left += 1
						if player.distance_to(p) < bd:
							bd = player.distance_to(p)
							best = p
				return {"text": "Journaux : encore %d · %d s" % [left, maxi(0, int(task.time))], "target": best, "col": col}
			"pickup":
				return {"text": "Prends le client qui fait signe", "target": task.p, "col": col}
			"ride":
				return {"text": "Dépose le client · %d s" % maxi(0, int(task.time)), "target": task.p, "col": col}
			"tow":
				return {"text": "Ramène la voiture au garage" if task.has("hooked") else "Va chercher la voiture en panne", "target": task.p if task.has("hooked") else task.car.p, "col": col}
			"patient":
				return {"text": ("Fonce à l'hôpital · %d s" if task.has("aboard") else "Récupère le blessé · %d s") % maxi(0, int(task.time)), "target": task.p, "col": col}
			"chase":
				return {"text": "Percute le suspect ! %d %%" % int(task.car.hp), "target": task.car.p, "col": col}
			"steal":
				if task.has("taken") and in_car != task.car:
					return {"text": "Remonte dans la voiture volée", "target": task.car.p, "col": col}
				return {"text": "Ramène la voiture à la planque" if task.has("taken") else "Vole la voiture marquée", "target": task.p if task.has("taken") else task.car.p, "col": col}
			"rob":
				if task.has("loot"):
					return {"text": "Sème la police, puis rentre" if wanted > 0 else "Rentre à la planque", "target": task.p, "col": col}
				return {"text": "Entre à pied et reste là · %d %%" % int(task.hold / 4.0 * 100.0) if task.hold > 0 else "Braque la supérette (à pied)", "target": task.p, "col": col}
			"package":
				return {"text": "Livre le colis · %d s" % maxi(0, int(task.time)), "target": task.p, "col": col}
	if gps != null:
		return {"text": gps.label, "target": gps.p, "col": Color("ffd35a")}
	if wanted > 0:
		return {"text": "Sème la police !", "target": null, "col": Color("ff6a5a")}
	if energy < 20:
		var b := _nearest_poi("cafe", player, 10)
		return {"text": "Tu es épuisé : mange un morceau", "target": _poi_door(b) if b.x != 9999 else null, "col": Color("ffb45a")}
	return {"text": _next_goal_text(), "target": null, "col": Color("ffd35a")}


func _next_goal_text() -> String:
	for h in Data.HOUSES:
		if not h.id in owned_houses:
			return "Objectif : %s (%s)" % [h.name, _money_text(h.price)]
	return "Ouvre ton téléphone pour choisir un métier"


# ---------------------------------------------------------------- argent et vie

func _money_text(v: int) -> String:
	var s := str(absi(v))
	var out := ""
	while s.length() > 3:
		out = " " + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if v < 0 else "") + s + out + " €"


func _house_at(b: Vector2i):
	for h in Data.HOUSES:
		if h.at == b:
			return h
	return null


func _buy_house(h) -> void:
	if h == null:
		return
	if money < h.price:
		_notify("Il te manque %s." % _money_text(h.price - money))
		sfx.play("quest_fail", -8.0)
		return
	_card("ACHETER", h.name, "Ce sera ta nouvelle maison : tu y dormiras et y reviendras après une arrestation.", _money_text(h.price),
		[["ACHETER", func():
			money -= h.price
			owned_houses.append(h.id)
			home = h.id
			sfx.play("quest_done")
			_banner("NOUVEAU CHEZ-TOI", h.name)
			_save()], ["NON", func(): pass]], Color("3fae6a"))


func _buy_biz(poi: Dictionary) -> void:
	var b: Dictionary = Data.BUSINESS[poi.kind]
	if money < b.price:
		_notify("Il te manque %s pour racheter ce %s." % [_money_text(b.price - money), b.name.to_lower()])
		sfx.play("quest_fail", -8.0)
		return
	_card("RACHETER", b.name, "Ce commerce te rapportera %s chaque matin, même pendant que tu fais autre chose." % _money_text(b.income), _money_text(b.price),
		[["RACHETER", func():
			money -= b.price
			owned_biz[poi.id] = poi.kind
			sfx.play("quest_done")
			_banner("TU ES PATRON !", "%s : +%s par jour" % [b.name, _money_text(b.income)])
			_save()], ["NON", func(): pass]], Color("ffb23a"))


func _income() -> int:
	var total := 0
	for id in owned_biz:
		total += Data.BUSINESS[owned_biz[id]].income
	return total


func _new_day() -> void:
	day += 1
	var inc := _income()
	if inc > 0:
		money += inc
		sfx.play("cash")
		_banner("JOUR %d" % day, "Tes entreprises t'ont rapporté %s" % _money_text(inc))
	_save()


func _sleep() -> void:
	_card("DORMIR", "Bonne nuit", "Tu te réveilles au petit matin, plein d'énergie.", "", [["DORMIR", func():
		if clock > 0.27:
			_new_day()
		clock = 0.27
		energy = 100.0
		_save()], ["PAS MAINTENANT", func(): pass]], Color("8a9aff"))


func _shop_cars() -> void:
	var rows: Array = []
	for sc in Data.SHOP_CARS:
		var kind: String = sc.kind
		var price: int = sc.price
		rows.append(["%s · %s" % [Data.CARS[kind].name, _money_text(price)], func():
			if money < price:
				_notify("Il te manque %s." % _money_text(price - money))
				return
			money -= price
			var v := randi() % 6
			owned_cars.append({"kind": kind, "v": v})
			var c := _make_car(_road_point(player, 80, 200), 0.0, kind, v, "mine")
			cars.append(c)
			sfx.play("quest_done")
			_banner("NOUVELLE VOITURE", Data.CARS[kind].name)
			_save()])
	_list_panel("CONCESSION", "Ta voiture t'attend dans la rue. Tu pourras la faire livrer avec ton téléphone.", rows)


func _shop_skins() -> void:
	var rows: Array = []
	for sk in Data.SKINS:
		var id: String = sk.id
		var price: int = sk.price
		var owned: bool = id in owned_skins
		rows.append(["%s · %s" % [sk.name, ("PORTÉE" if skin == id else "À TOI") if owned else _money_text(price)], func():
			if not owned:
				if money < price:
					_notify("Il te manque %s." % _money_text(price - money))
					return
				money -= price
				owned_skins.append(id)
				sfx.play("cash")
			skin = id
			_save()])
	_list_panel("BOUTIQUE DE MODE", "Une tenue achetée est à toi pour toujours.", rows)


func _shop_houses() -> void:
	var rows: Array = []
	for h in Data.HOUSES:
		var hh: Dictionary = h
		var owned: bool = hh.id in owned_houses
		rows.append(["%s · %s" % [hh.name, "À TOI" if owned else _money_text(hh.price)], func():
			gps = {"p": _poi_door(hh.at), "label": "Va voir : %s" % hh.name}
			])
	_list_panel("AGENCE IMMOBILIÈRE", "Touche un logement : le GPS t'y emmène. On l'achète sur place.", rows)


# ---------------------------------------------------------------- téléphone

func _open_phone() -> void:
	if paused:
		return
	sfx.play("click")
	var rows: Array = []
	if job != "":
		rows.append(["ARRÊTER : %s" % Data.JOBS[job].name.to_upper(), func(): _end_job()])
	rows.append(["MÉTIERS", _phone_jobs, "#e8463a"])
	rows.append(["MES VOITURES", _phone_cars, "#2f7fd8"])
	rows.append(["IMMOBILIER", func():
		var b := _nearest_poi("agence", player)
		gps = {"p": _poi_door(b), "label": "Va à l'agence immobilière"}, "#3fae6a"])
	rows.append(["RACHETER DES COMMERCES", _phone_biz, "#d9a21a"])
	rows.append(["TENUES", func():
		var b := _nearest_poi("boutique", player)
		gps = {"p": _poi_door(b), "label": "Va à la boutique de mode"}, "#9a5ad8"])
	rows.append(["RENTRER CHEZ MOI", func():
		for h in Data.HOUSES:
			if h.id == home:
				gps = {"p": _poi_door(h.at), "label": "Rentre chez toi"}, "#2aa198"])
	rows.append(["RECOMMENCER UNE NOUVELLE VIE", func():
		_card("NOUVELLE VIE", "Tout recommencer ?", "Tu perds ton argent, tes biens et tes voitures.", "", [["OUI, RECOMMENCER", func():
			DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
			GS.city_fresh = true
			restarting = true
			get_parent().call("_switch", (get_script() as GDScript).new())], ["NON", func(): pass]], Color("e8463a"))])
	var info := "%s · jour %d · revenus %s/jour\nÉnergie %d %% · %d missions" % [_money_text(money), day, _money_text(_income()), int(energy), stats.courses]
	_list_panel("MON TÉLÉPHONE", info, rows)


func _phone_jobs() -> void:
	var rows: Array = []
	for j in Data.JOB_ORDER:
		var jj: String = j
		var info: Dictionary = Data.JOBS[jj]
		rows.append(["%s · niv. %d" % [info.name, _level(jj)], func():
			var b := _nearest_poi(info.poi, player)
			if b.x != 9999:
				gps = {"p": _poi_door(b), "label": "Va t'inscrire : %s" % info.name.to_lower()}])
	_list_panel("MÉTIERS", "Choisis un métier : le GPS t'emmène là où on embauche.", rows)


func _phone_cars() -> void:
	var rows: Array = []
	for oc in owned_cars:
		var o: Dictionary = oc
		rows.append(["FAIRE LIVRER : %s" % Data.CARS[o.kind].name, func():
			if deliver_cd > 0.0:
				_notify("Une livraison est déjà en route.")
				return
			deliver_cd = 20.0
			var c := _make_car(_road_point(player, 80, 220), 0.0, o.kind, o.v, "mine")
			cars.append(c)
			gps = {"p": c.p, "label": "Ta voiture est là"}])
	rows.append(["ACHETER UNE VOITURE", func():
		var b := _nearest_poi("concession", player)
		gps = {"p": _poi_door(b), "label": "Va à la concession"}])
	_list_panel("MES VOITURES", "%d voiture%s" % [owned_cars.size(), "s" if owned_cars.size() > 1 else ""], rows)


func _phone_biz() -> void:
	var rows: Array = []
	for k in Data.BUSINESS:
		var kk: String = k
		var b: Dictionary = Data.BUSINESS[kk]
		var n := 0
		for id in owned_biz:
			if owned_biz[id] == kk:
				n += 1
		rows.append(["%s · %s · +%s/j%s" % [b.name, _money_text(b.price), _money_text(b.income), "  (x%d)" % n if n > 0 else ""], func():
			var bb := _nearest_poi(kk, player, 16, owned_biz)
			if bb.x != 9999:
				gps = {"p": _poi_door(bb), "label": "Va racheter : %s" % b.name.to_lower()}])
	_list_panel("COMMERCES", "Chaque commerce racheté te paie tous les matins.", rows)


func _list_panel(title: String, info: String, rows: Array) -> void:
	paused = true
	joy_id = -1
	joy_vec = Vector2.ZERO
	for ch in panel.get_children():
		ch.queue_free()
	var vp := get_viewport_rect().size
	panel.position = Vector2(26, 60)
	panel.size = Vector2(vp.x - 52, vp.y - 120)
	panel.custom_minimum_size = panel.size
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UI.label(title, 34, Color("1f2a3a")))
	box.add_child(UI.label(info, 22, Color("4a5566")))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for r in rows:
		var cb: Callable = r[1]
		var b := UI.button(r[0], func():
			sfx.play("click")
			_close_panel()
			cb.call(), 23)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if r.size() > 2:
			for st in ["normal", "hover", "pressed", "focus"]:
				var bs := StyleBoxFlat.new()
				bs.bg_color = Color(r[2]).darkened(0.15 if st == "pressed" else 0.0)
				bs.set_corner_radius_all(18)
				bs.set_content_margin_all(18)
				b.add_theme_stylebox_override(st, bs)
			b.add_theme_color_override("font_color", Color.WHITE)
			b.add_theme_color_override("font_hover_color", Color.WHITE)
			b.add_theme_color_override("font_pressed_color", Color.WHITE)
		list.add_child(b)
	box.add_child(UI.button("FERMER", _close_panel, 26))
	panel.visible = true


func _close_panel() -> void:
	panel.visible = false
	paused = false


## Une carte au centre : début de métier, achat, arrestation.
func _card(kicker: String, title: String, body: String, foot: String, buttons: Array, kc := Color("e8463a")) -> void:
	paused = true
	joy_id = -1
	joy_vec = Vector2.ZERO
	for ch in panel.get_children():
		ch.queue_free()
	var vp := get_viewport_rect().size
	panel.custom_minimum_size = Vector2(vp.x - 60, 0)
	panel.size = Vector2(vp.x - 60, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(UI.label(kicker, 24, kc))
	if title != "":
		box.add_child(UI.label(title, 38, Color("1f2a3a")))
	if body != "":
		box.add_child(UI.label(body, 26, Color("3a4556")))
	if foot != "":
		box.add_child(UI.label(foot, 28, Color("2f8a4a")))
	for pair in buttons:
		var cb: Callable = pair[1]
		box.add_child(UI.button(pair[0], func():
			sfx.play("click")
			_close_panel()
			cb.call(), 30))
	panel.visible = true
	await get_tree().process_frame
	panel.position = Vector2(30, (vp.y - panel.size.y) * 0.45)
	if GS.autoplay:
		get_tree().create_timer(1.2).timeout.connect(func():
			if panel.visible:
				_close_panel()
				var first: Callable = buttons[0][1]
				first.call())


func _notify(text: String) -> void:
	notif = {"text": text, "t": 3.5}
	sfx.play("phone", -6.0, 1.0, 0.5)


func _banner(title: String, sub: String) -> void:
	banner = {"title": title, "sub": sub, "t": 3.2}


func _float_text(p: Vector2, text: String, c: Color) -> void:
	fx.append({"p": p, "v": Vector2(0, -60), "life": 1.6, "c": c, "text": text})


func _burst(p: Vector2, c: Color, n: int) -> void:
	if fx.size() > 200:
		return
	for i in n:
		fx.append({"p": p, "v": Vector2(randf_range(60, 300), 0).rotated(randf() * TAU), "life": randf_range(0.3, 0.7), "c": c, "text": ""})


func _update_fx(delta: float) -> void:
	for p in fx.duplicate():
		p.p += p.v * delta
		if p.text == "":
			p.v *= 0.9
		p.life -= delta
		if p.life <= 0:
			fx.erase(p)
	for f in flyers.duplicate():
		f.t += delta * 2.5
		if f.t >= 1.0:
			flyers.erase(f)


# ---------------------------------------------------------------- sauvegarde

func _save() -> void:
	if restarting:
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_var({"v": 1, "seed": seed, "player": player, "money": money, "energy": energy, "xp": xp, "houses": owned_houses, "home": home,
		"biz": owned_biz, "cars": owned_cars, "skins": owned_skins, "skin": skin, "clock": clock, "day": day, "stats": stats})


func _load() -> bool:
	if GS.city_fresh or not FileAccess.file_exists(SAVE_PATH):
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	var d = f.get_var()
	if typeof(d) != TYPE_DICTIONARY:
		return false
	seed = d.seed
	player = d.player
	money = d.money
	energy = d.energy
	xp = d.xp
	owned_houses = d.houses
	home = d.home
	owned_biz = d.biz
	owned_cars = d.cars
	owned_skins = d.skins
	skin = d.skin
	clock = d.clock
	day = d.day
	stats.merge(d.stats, true)
	return true


static func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


var restarting := false


func _exit_tree() -> void:
	_save()


# ---------------------------------------------------------------- dessin

func _view() -> Rect2:
	var vs := get_viewport_rect().size / cam.zoom
	return Rect2(cam.get_screen_center_position() - vs * 0.7, vs * 1.4)


func _spr(ci: CanvasItem, tn: String, p: Vector2, rot: float, s: float, mod := Color.WHITE) -> void:
	var tx: Texture2D = tex.get(tn)
	if tx == null:
		return
	var sz := tx.get_size() * s
	ci.draw_set_transform(p, rot)
	ci.draw_texture_rect(tx, Rect2(-sz / 2, sz), false, mod)
	ci.draw_set_transform(Vector2.ZERO, 0.0)


func _draw_ents() -> void:
	var view := _view()
	var ob := _objective()
	if ob.target != null and player.distance_to(ob.target) > 200:
		var path := _route(player, ob.target)
		path.remove_at(0)
		if path.size() < 2:
			path = PackedVector2Array([player, ob.target])
		var col: Color = ob.col
		ents.draw_polyline(path, Color(0, 0, 0, 0.18), 26.0, true)
		ents.draw_polyline(path, Color(col, 0.55), 16.0, true)
		# Chevrons qui avancent le long du trajet.
		var acc := -fmod(t * 160.0, 90.0)
		for i in range(path.size() - 1):
			var a: Vector2 = path[i]
			var b: Vector2 = path[i + 1]
			var L := a.distance_to(b)
			if L < 1.0:
				continue
			var dd := (b - a) / L
			var u := acc
			while u < L:
				if u > 0:
					var q := a + dd * u
					if view.has_point(q):
						ents.draw_polyline(PackedVector2Array([q - dd * 7 + dd.orthogonal() * 7, q + dd * 2, q - dd * 7 - dd.orthogonal() * 7]), Color(1, 1, 1, 0.9), 3.5)
				u += 90.0
			acc = u - L
	for pd in peds:
		if view.has_point(pd.p):
			if pd.down > 0.0:
				_spr(ents, pd.tex, pd.p, 0.0, 0.55, Color(0.85, 0.85, 0.85))
				ents.draw_circle(pd.p + Vector2(0, -26), 6, Color("ff4a4a") if pd.hail else Color(0, 0, 0, 0))
			else:
				var face: Vector2 = pd.get("face", Vector2.RIGHT)
				_spr(ents, pd.tex, pd.p + face.orthogonal() * sin(pd.ph) * 1.5, face.angle(), 0.55)
	for c in cars:
		if view.has_point(c.p):
			var mod := Color.WHITE if c.hp > 0 else Color(0.5, 0.48, 0.46)
			_spr(ents, c.tex, c.p, c.a, 0.5, mod)
			if c == in_car and Data.CARS[c.kind].get("two", false):
				_spr(ents, skin, c.p - Vector2.RIGHT.rotated(c.a) * 2.0, c.a, 0.5)
	if in_car == null:
		_spr(ents, skin, player + facing.orthogonal() * sin(walk_ph) * 1.5, facing.angle(), 0.6)
	for f in flyers:
		var p: Vector2 = f.from.lerp(f.to, f.t) + Vector2(0, -sin(f.t * PI) * 60.0)
		_spr(ents, "newspaper", p, f.t * 12.0, 0.6)


func _draw_marks() -> void:
	var view := _view()
	var font := ThemeDB.fallback_font
	# Lieux utiles : une pastille lisible au-dessus de la porte.
	for k in chunks:
		for poi in chunks[k].pois:
			if not view.has_point(poi.p):
				continue
			var label := _poi_label(poi)
			if label == "":
				continue
			var mp: Vector2 = poi.p + Vector2(0, -36 + sin(t * 2.5 + poi.p.x) * 4)
			var w := 20.0 + label.length() * 11.0
			var col := _poi_color(poi)
			marks.draw_rect(Rect2(mp - Vector2(w / 2 - 2, 14), Vector2(w, 32)), Color(0, 0, 0, 0.25))
			marks.draw_rect(Rect2(mp - Vector2(w / 2, 18), Vector2(w, 32)), col)
			marks.draw_string(font, mp + Vector2(-w / 2, 5), label, HORIZONTAL_ALIGNMENT_CENTER, w, 18, Color.WHITE)
	# Clients, blessés, cibles.
	for pd in peds:
		if pd.hail and view.has_point(pd.p):
			marks.draw_arc(pd.p, 40 + sin(t * 5) * 5, 0, TAU, 24, Color("ffd35a"), 5)
	for c in cars:
		if (c.hazard or c.suspect) and view.has_point(c.p):
			if fmod(t, 0.6) < 0.3:
				marks.draw_arc(c.p, 70, 0, TAU, 24, Color("ff8a1a") if c.hazard else Color("ff3a3a"), 6)
		if c.cop and wanted > 0 and view.has_point(c.p):
			var blink := fmod(t * 4.0, 2.0) < 1.0
			marks.draw_circle(c.p + Vector2(0, -8), 7, Color("3a7bff") if blink else Color("ff3a3a"))
	if job == "journaux" and task.get("kind", "") == "route":
		for p in task.pts:
			if p.x < 1e8 and view.has_point(p):
				_spr(marks, "mailbox", p, 0.0, 1.0)
				marks.draw_arc(p, 60, 0, TAU, 24, Color("2f8f6f"), 5)
	var ob := _objective()
	if ob.target != null:
		var tg: Vector2 = ob.target
		var col: Color = ob.col
		if view.has_point(tg):
			marks.draw_circle(tg, 90, Color(col, 0.18))
			marks.draw_arc(tg, 90 + sin(t * 4) * 8, 0, TAU, 40, col, 7)
		var d := player.distance_to(tg)
		if d > 240:
			var dir := (tg - player).normalized()
			var base := player + dir * (150.0 + sin(t * 5) * 8)
			marks.draw_colored_polygon(PackedVector2Array([base + dir * 50, base + dir.orthogonal() * 28, base - dir * 6, base - dir.orthogonal() * 28]), Color(0, 0, 0, 0.3))
			marks.draw_colored_polygon(PackedVector2Array([base + dir * 44, base + dir.orthogonal() * 24, base, base - dir.orthogonal() * 24]), col)
	for p in fx:
		if p.text != "":
			marks.draw_string(font, p.p + Vector2(-80, 0), p.text, HORIZONTAL_ALIGNMENT_CENTER, 160, 30, Color(p.c, minf(1.0, p.life)))
		else:
			marks.draw_circle(p.p, 3.5 * p.life + 1.0, Color(p.c, p.life))


func _poi_label(poi: Dictionary) -> String:
	var kind: String = poi.kind
	for j in Data.JOBS:
		if Data.JOBS[j].poi == kind and (job == "" or job == j):
			return Data.JOBS[j].name.split(" ")[0].to_upper()
	match kind:
		"concession":
			return "AUTOS"
		"boutique":
			return "MODE"
		"agence":
			return "IMMOBILIER"
		"maison", "logement":
			var h = _house_at(poi.block)
			if h != null:
				return "CHEZ MOI" if h.id in owned_houses else "À VENDRE"
	if owned_biz.has(poi.id):
		return "À TOI"
	return ""


func _poi_color(poi: Dictionary) -> Color:
	var kind: String = poi.kind
	for j in Data.JOBS:
		if Data.JOBS[j].poi == kind:
			return Color(Data.JOBS[j].col)
	if owned_biz.has(poi.id):
		return Color("3fae6a")
	return Color(World.POI_SIGN.get(kind, ["", "#3a4556"])[1])


func _draw_glow() -> void:
	var n := night_amount()
	var view := _view()
	if n > 0.02:
		for k in chunks:
			for l in chunks[k].lights:
				if view.has_point(l.p):
					var rad: float = l.r * 1.4
					glow.draw_texture_rect(glow_tex, Rect2(l.p - Vector2(rad, rad), Vector2(rad, rad) * 2), false, Color(l.c, 0.36 * n))
		for c in cars:
			if c.hp > 0 and view.has_point(c.p) and (c.ai or c == in_car or c.cop or c.suspect):
				var fwd := Vector2.RIGHT.rotated(c.a)
				var sz := _car_size(c)
				var hp2: Vector2 = c.p + fwd * (sz.x * 0.5 + 120)
				glow.draw_texture_rect(glow_tex, Rect2(hp2 - Vector2(150, 120), Vector2(300, 240)), false, Color(1, 0.95, 0.78, 0.4 * n))
				var tail: Vector2 = c.p - fwd * sz.x * 0.5
				glow.draw_texture_rect(glow_tex, Rect2(tail - Vector2(30, 30), Vector2(60, 60)), false, Color(1, 0.2, 0.15, 0.5 * n))
	for c in cars:
		if c.cop and wanted > 0 and view.has_point(c.p):
			var blink := fmod(t * 4.0, 2.0) < 1.0
			glow.draw_texture_rect(glow_tex, Rect2(c.p - Vector2(110, 110), Vector2(220, 220)), false, Color(0.2, 0.4, 1, 0.5) if blink else Color(1, 0.2, 0.2, 0.5))


func _draw_hud() -> void:
	var font := ThemeDB.fallback_font
	var sz := hud.size
	var dark := Color(0.08, 0.09, 0.12, 0.72)
	if joy_id != -1:
		hud.draw_circle(joy_origin, 90, Color(1, 1, 1, 0.1))
		hud.draw_arc(joy_origin, 90, 0, TAU, 40, Color(1, 1, 1, 0.4), 3)
		hud.draw_circle(joy_origin + joy_vec * 90, 34, Color(1, 1, 1, 0.45))
	# Argent (en haut à gauche) et étoiles de recherche.
	var mtxt := _money_text(money)
	var mw := 40.0 + mtxt.length() * 17.0
	hud.draw_rect(Rect2(24, 24, mw, 56), dark)
	hud.draw_string(font, Vector2(40, 64), mtxt, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color("7fe8a0"))
	if wanted > 0:
		for i in 5:
			var c := Vector2(mw + 60 + i * 38, 52)
			var pts := PackedVector2Array()
			for k in 10:
				var r := 16.0 if k % 2 == 0 else 7.0
				pts.append(c + Vector2.UP.rotated(k * PI / 5) * r)
			hud.draw_colored_polygon(pts, (Color("ffd35a") if wanted_t < 0.3 or fmod(t * 4.0, 1.0) < 0.6 else Color(1, 1, 1, 0.55)) if i < wanted else Color(1, 1, 1, 0.2))
	if energy < 40:
		hud.draw_rect(Rect2(24, 86, 160, 10), Color(0, 0, 0, 0.5))
		hud.draw_rect(Rect2(24, 86, 1.6 * energy, 10), Color("ffb45a"))
	# Objectif : une ligne.
	var ob := _objective()
	var col: Color = ob.col
	var pill := Rect2(Vector2(24, 108), Vector2(sz.x - 270, 64))
	hud.draw_rect(pill, dark)
	hud.draw_rect(Rect2(pill.position, Vector2(8, pill.size.y)), col)
	var right := 20.0
	if ob.target != null:
		var to: Vector2 = ob.target - player
		var ac := pill.position + Vector2(pill.size.x - 32, 32)
		var dir := to.normalized()
		hud.draw_colored_polygon(PackedVector2Array([ac + dir * 20, ac + dir.rotated(2.4) * 15, ac + dir.rotated(-2.4) * 15]), col)
		hud.draw_string(font, pill.position + Vector2(pill.size.x - 140, 41), "%d m" % int(to.length() / 20.0), HORIZONTAL_ALIGNMENT_RIGHT, 84, 20, col)
		right = 125.0
	var avail := pill.size.x - right - 22
	var fsz := 24
	while fsz > 16 and font.get_string_size(ob.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x > avail:
		fsz -= 1
	hud.draw_string(font, pill.position + Vector2(22, 32 + fsz * 0.4), ob.text, HORIZONTAL_ALIGNMENT_LEFT, avail, fsz, Color.WHITE)
	_draw_minimap(Vector2(sz.x - 120, 120), 96.0)
	if district_t > 0.0:
		hud.draw_string(font, Vector2(0, 205), district, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 240, 22, Color(1, 1, 1, clampf(district_t, 0.0, 1.0)))
	if in_car != null:
		hud.draw_string(font, Vector2(270, sz.y - 70), "%d km/h" % int(absf(in_car.v) / 6.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
	# Notification du téléphone (haut de l'écran).
	if notif.t > 0.0:
		var a := clampf(notif.t, 0.0, 1.0) * clampf((3.5 - notif.t) * 5.0, 0.0, 1.0)
		var nr := Rect2(24, 186 - (1.0 - a) * 30.0, sz.x - 48, 64)
		hud.draw_rect(nr, Color(0.97, 0.97, 0.96, 0.95 * a))
		hud.draw_rect(Rect2(nr.position, Vector2(8, nr.size.y)), Color(0.2, 0.7, 0.4, a))
		hud.draw_string(font, nr.position + Vector2(22, 41), notif.text, HORIZONTAL_ALIGNMENT_LEFT, nr.size.x - 40, 22, Color(0.12, 0.15, 0.2, a))
	if banner.t > 0.0:
		var ba := clampf(banner.t, 0.0, 1.0) * clampf((3.2 - banner.t) * 4.0, 0.0, 1.0)
		var by := sz.y * 0.42
		hud.draw_rect(Rect2(0, by - 56, sz.x, 104), Color(0.06, 0.07, 0.1, 0.6 * ba))
		hud.draw_string(font, Vector2(0, by), banner.title, HORIZONTAL_ALIGNMENT_CENTER, sz.x, 38, Color(1, 0.88, 0.45, ba))
		hud.draw_string(font, Vector2(20, by + 32), banner.sub, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 40, 21, Color(1, 1, 1, 0.9 * ba))
	# Premier conseil, une seule fois.
	if not hint_done:
		if joy_used > 1.5:
			hint_done = true
		else:
			var hy := sz.y * 0.8
			hud.draw_rect(Rect2(0, hy - 50, sz.x, 76), Color(0, 0, 0, 0.45))
			hud.draw_string(font, Vector2(0, hy), "Glisse ton doigt pour conduire", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 34, Color(1, 1, 1, 0.8 + 0.2 * sin(t * 4)))
			var fp := Vector2(sz.x * 0.5 + sin(t * 2.5) * 110, sz.y * 0.9)
			hud.draw_circle(fp, 34, Color(1, 1, 1, 0.25))
			hud.draw_circle(fp, 20, Color(1, 1, 1, 0.8))


func _draw_minimap(mc: Vector2, mr: float) -> void:
	var sc := mr / 2000.0
	hud.draw_circle(mc, mr + 5, Color(0.1, 0.12, 0.16, 0.85))
	hud.draw_circle(mc, mr, Color(0.62, 0.78, 0.6, 0.92))
	var pb := _block_of(player)
	for i in range(-4, 6):
		var x := mc.x + ((pb.x + i) * BLOCK - player.x) * sc
		var h := sqrt(maxf(0.0, mr * mr - (x - mc.x) * (x - mc.x)))
		if h > 0:
			hud.draw_line(Vector2(x, mc.y - h), Vector2(x, mc.y + h), Color(1, 1, 1, 0.85), 4.0)
		var yy := mc.y + ((pb.y + i) * BLOCK - player.y) * sc
		var w := sqrt(maxf(0.0, mr * mr - (yy - mc.y) * (yy - mc.y)))
		if w > 0:
			hud.draw_line(Vector2(mc.x - w, yy), Vector2(mc.x + w, yy), Color(1, 1, 1, 0.85), 4.0)
	# Lieux utiles.
	for dx in range(-4, 5):
		for dy in range(-4, 5):
			var b := pb + Vector2i(dx, dy)
			var kind := _poi_kind(b)
			if kind == "":
				continue
			var rel := (block_center(b) - player) * sc
			if rel.length() > mr - 8:
				continue
			var label := _poi_label({"kind": kind, "block": b, "id": "%d_%d" % [b.x, b.y]})
			if label == "":
				continue
			hud.draw_circle(mc + rel, 7, Color(0, 0, 0, 0.4))
			hud.draw_circle(mc + rel, 5.5, _poi_color({"kind": kind, "id": "%d_%d" % [b.x, b.y]}))
	var ob := _objective()
	if ob.target != null:
		var mp := PackedVector2Array()
		for q in _route(player, ob.target):
			var rq := (q - player) * sc
			if rq.length() > mr - 4:
				rq = rq.limit_length(mr - 4)
			mp.append(mc + rq)
		hud.draw_polyline(mp, ob.col, 4.0, true)
		var rel2: Vector2 = (ob.target - player) * sc
		if rel2.length() > mr - 10:
			var dir := rel2.normalized()
			var tip := mc + dir * (mr + 2)
			hud.draw_colored_polygon(PackedVector2Array([tip + dir * 16, tip + dir.orthogonal() * 12, tip - dir.orthogonal() * 12]), ob.col)
		else:
			hud.draw_circle(mc + rel2, 8, ob.col)
	for c in cars:
		if c.cop and wanted > 0:
			var r3: Vector2 = (c.p - player) * sc
			if r3.length() < mr:
				hud.draw_circle(mc + r3, 4, Color("3a6bff"))
	var dir2: Vector2 = Vector2.RIGHT.rotated(in_car.a) if in_car != null else facing
	hud.draw_colored_polygon(PackedVector2Array([mc + dir2 * 12, mc + dir2.rotated(2.5) * 9, mc + dir2.rotated(-2.5) * 9]), Color("1f2a3a"))
	hud.draw_arc(mc, mr + 5, 0, TAU, 48, Color(1, 1, 1, 0.7), 2)
