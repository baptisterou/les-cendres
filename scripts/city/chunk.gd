## Un morceau de ville (4 × 4 pâtés). Généré à partir de la graine et de sa position :
## la même graine redonne toujours la même ville, mais chaque partie a la sienne.
extends Node2D

const Districts = preload("res://scripts/city/districts.gd")
const Pal = preload("res://scripts/pal.gd")

const BLOCK := 640.0
const ROAD := 170.0
const SIZE := 4  # pâtés par côté
const WALK := 26.0  # largeur du trottoir

const FACADES := {
	"faubourgs": [Color("e8c9a0"), Color("cfe0c8"), Color("f0d6c8"), Color("d8e4ec"), Color("f2e3b6")],
	"vieille_ville": [Color("e0a878"), Color("d9b88a"), Color("c9876a"), Color("e8cfa0"), Color("b8a088")],
	"centre": [Color("9fb4c4"), Color("b8c4cc"), Color("8aa0b0"), Color("c8d0d4")],
	"docks": [Color("8a9aa0"), Color("a08a70"), Color("7a8a8a"), Color("b09a7a")],
	"fourneaux": [Color("7a6a60"), Color("8a7060"), Color("6a5a52")],
	"noyee": [Color("8ab8b0"), Color("a0c4bc"), Color("7aa8a0"), Color("c0d8d0")],
	"parc": [Color("d8c8a8")],
}
const ROOFS := {
	"faubourgs": ["roof_terracotta", "roof_slate", "roof_moss"],
	"vieille_ville": ["roof_terracotta", "roof_terracotta", "roof_moss"],
	"centre": ["roof_gravel", "roof_gravel_warm", "roof_metal_grey"],
	"docks": ["roof_metal_teal", "roof_metal_grey", "roof_gravel"],
	"fourneaux": ["roof_metal_grey", "roof_gravel", "roof_metal_teal"],
	"noyee": ["roof_moss", "roof_slate", "roof_gravel"],
	"parc": ["roof_moss"],
}

## Lieux d'intérêt possibles, par quartier.
const POI_BY_DISTRICT := {
	"faubourgs": ["camp", "pharmacie", "jardin", "station", "nid", "convoi"],
	"vieille_ville": ["marche", "pharmacie", "camp", "eglise", "nid"],
	"centre": ["relais", "pharmacie", "nid", "convoi", "planque"],
	"docks": ["planque", "convoi", "station", "camp", "nid"],
	"fourneaux": ["nid", "planque", "station", "relais"],
	"noyee": ["camp", "nid", "jardin", "convoi"],
	"parc": ["jardin", "camp", "nid"],
}

var cx := 0
var cy := 0
var seed := 0
var tex := {}
var buildings: Array = []   # Rect2 au sol (collisions)
var solids: Array = []      # autres obstacles (Rect2)
var sprites: Array = []     # {tex, p, rot, scale}
var pois: Array = []        # {kind, p, block, id, district}
var spawn_cars: Array = []  # {p, a, kind_tex, spec}
var spawn_walkers: Array = []
var lights: Array = []      # points lumineux (fenêtres, lampadaires)
var water: Array = []
var district_of := {}
var top: Node2D


func setup(_cx: int, _cy: int, _seed: int, textures: Dictionary) -> void:
	cx = _cx
	cy = _cy
	seed = _seed
	tex = textures
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	position = Vector2.ZERO
	top = Node2D.new()
	top.z_index = 3
	top.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	top.draw.connect(_draw_top)
	add_child(top)
	for i in SIZE:
		for j in SIZE:
			_gen_block(cx * SIZE + i, cy * SIZE + j)


## Lieux fixes de l'histoire (toujours au même endroit, quelle que soit la graine).
const STORY := {
	Vector2i(0, 0): "foyer",
	Vector2i(5, -3): "garage",
	Vector2i(-7, 6): "relais_aube",
	Vector2i(11, 9): "bastion",
	Vector2i(-3, -12): "hopital",
}


## Le lieu d'intérêt d'un pâté, calculé sans générer le morceau (pour la carte et les quêtes).
static func poi_at(s: int, bx: int, by: int) -> String:
	var key := Vector2i(bx, by)
	if STORY.has(key):
		return STORY[key]
	if absi(bx) <= 1 and absi(by) <= 1:
		return ""
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector4i(s, bx, by, 99))
	if r.randf() >= 0.10:
		return ""
	var choices: Array = POI_BY_DISTRICT[Districts.at_block(s, bx, by)]
	return choices[r.randi() % choices.size()]


func origin() -> Vector2:
	return Vector2(cx, cy) * BLOCK * SIZE


func _rng(bx: int, by: int, salt := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector4i(seed, bx, by, salt))
	return r


func _gen_block(bx: int, by: int) -> void:
	var r := _rng(bx, by)
	var dist := Districts.at_block(seed, bx, by)
	district_of[Vector2i(bx, by)] = dist
	var d: Dictionary = Districts.D[dist]
	var lot := Rect2(Vector2(bx, by) * BLOCK + Vector2(ROAD / 2, ROAD / 2), Vector2(BLOCK - ROAD, BLOCK - ROAD))
	var inner := lot.grow(-WALK)
	# Voitures abandonnées et passants dans les rues autour du pâté.
	for k in r.randi_range(0, 2):
		var horiz := r.randf() < 0.5
		var p := Vector2(lot.position.x + r.randf_range(0, lot.size.x), by * BLOCK + r.randf_range(-40, 40)) if horiz else Vector2(bx * BLOCK + r.randf_range(-40, 40), lot.position.y + r.randf_range(0, lot.size.y))
		spawn_cars.append({"p": p, "a": (0.0 if horiz else PI / 2) + (PI if r.randf() < 0.5 else 0.0), "pick": r.randi()})
	for k in r.randi_range(0, 3):
		spawn_walkers.append({"p": lot.position + Vector2(r.randf_range(0, lot.size.x), -ROAD * 0.3), "pick": r.randi()})
	# Lampadaires aux coins.
	lights.append({"p": lot.position + Vector2(-8, -8), "r": 90.0, "c": Color("ffc978")})
	sprites.append({"tex": "lamp", "p": lot.position + Vector2(-8, -8), "rot": 0.0, "s": 0.6})

	var kind := poi_at(seed, bx, by)
	if kind == "foyer":
		pois.append({"kind": "foyer", "p": inner.get_center(), "block": Vector2i(bx, by), "id": "foyer", "district": dist})
		_gen_plaza(inner, r, true)
		return
	if kind != "":
		pois.append({"kind": kind, "p": inner.get_center(), "block": Vector2i(bx, by), "id": "%d_%d" % [bx, by], "district": dist})
		_gen_poi(kind, inner, r, dist)
		return
	if d.kind == "parc" or r.randf() < 0.06:
		_gen_plaza(inner, r, false)
		return
	if d.kind == "noyee" and r.randf() < 0.35:
		water.append(inner)
		for k in r.randi_range(1, 3):
			var b := Rect2(inner.position + Vector2(r.randf_range(0, inner.size.x * 0.5), r.randf_range(0, inner.size.y * 0.5)), Vector2(r.randf_range(90, 160), r.randf_range(90, 160)))
			_add_building(b, dist, r)
		return
	_gen_buildings(inner, r, dist, d)


func _gen_buildings(inner: Rect2, r: RandomNumberGenerator, dist: String, d: Dictionary) -> void:
	var sp: Array = d.split
	var nx := r.randi_range(sp[0], sp[1])
	var ny := r.randi_range(1, 2)
	var cw := inner.size.x / nx
	var ch := inner.size.y / ny
	for i in nx:
		for j in ny:
			var cell := Rect2(inner.position + Vector2(i * cw, j * ch), Vector2(cw, ch)).grow(-10)
			var roll := r.randf()
			if roll < 0.12:
				# Jardin ou cour : la nature reprend.
				for k in r.randi_range(2, 5):
					sprites.append({"tex": "tree_%d_%d" % [r.randi() % 6, r.randi() % 2], "p": cell.position + Vector2(r.randf() * cell.size.x, r.randf() * cell.size.y), "rot": r.randf() * TAU, "s": 0.5})
				continue
			if d.kind == "entrepots" and roll < 0.35:
				# Parc de conteneurs.
				for k in r.randi_range(2, 5):
					var cpos := cell.position + Vector2(10, 10 + k * 60)
					if cpos.y + 54 > cell.end.y:
						break
					sprites.append({"tex": ["container_blue", "container_orange", "container_green"][r.randi() % 3], "p": cpos + Vector2(65, 27), "rot": 0.0, "s": 0.5})
					solids.append(Rect2(cpos, Vector2(130, 54)))
				continue
			var b := cell.grow(-r.randf_range(0, 18))
			_add_building(b, dist, r)
	# Végétation sur les trottoirs.
	for k in r.randi_range(1, 4):
		var side := r.randi() % 4
		var p := inner.position
		match side:
			0: p += Vector2(r.randf() * inner.size.x, -WALK * 0.5)
			1: p += Vector2(r.randf() * inner.size.x, inner.size.y + WALK * 0.5)
			2: p += Vector2(-WALK * 0.5, r.randf() * inner.size.y)
			3: p += Vector2(inner.size.x + WALK * 0.5, r.randf() * inner.size.y)
		sprites.append({"tex": "bush_%d" % (r.randi() % 5), "p": p, "rot": 0.0, "s": 0.5})


func _add_building(b: Rect2, dist: String, r: RandomNumberGenerator) -> void:
	var d: Dictionary = Districts.D[dist]
	var hr: Array = d.h
	var facades: Array = FACADES[dist]
	var roofs: Array = ROOFS[dist]
	buildings.append({
		"r": b, "h": r.randf_range(hr[0], hr[1]), "facade": facades[r.randi() % facades.size()],
		"roof": roofs[r.randi() % roofs.size()], "ruin": r.randf() < d.ruin, "seed": r.randi(),
		"garden": r.randf() < 0.3, "vines": r.randf() < 0.45,
	})


func _gen_plaza(inner: Rect2, r: RandomNumberGenerator, foyer: bool) -> void:
	# Une place ou un parc : herbe, arbres, fontaine.
	water.append(Rect2())  # rien : garde l'ordre des tirages
	if not foyer:
		sprites.append({"tex": "fountain", "p": inner.get_center(), "rot": 0.0, "s": 0.7})
	else:
		# Le Foyer : le grand feu, les tentes, les caisses de la communauté.
		var c := inner.get_center()
		sprites.append({"tex": "campfire", "p": c, "rot": 0.0, "s": 1.2})
		lights.append({"p": c, "r": 320.0, "c": Color("ff9a3c")})
		for k in 5:
			var a := -PI / 2 + (k - 2) * 0.55
			sprites.append({"tex": ["tent_yellow", "tent_teal"][k % 2], "p": c + Vector2(cos(a), sin(a)) * 190, "rot": 0.0, "s": 0.9})
		for k in 4:
			sprites.append({"tex": ["crate", "barrel_blue", "crate", "barrel_red"][k], "p": c + Vector2(-140 + k * 90, 160), "rot": 0.0, "s": 0.6})
	for k in r.randi_range(6, 12):
		var p := inner.position + Vector2(r.randf() * inner.size.x, r.randf() * inner.size.y)
		if p.distance_to(inner.get_center()) < (240 if foyer else 110):
			continue
		sprites.append({"tex": "tree_%d_%d" % [r.randi() % 6, r.randi() % 2], "p": p, "rot": r.randf() * TAU, "s": 0.55})
	for k in 4:
		sprites.append({"tex": "bench", "p": inner.get_center() + Vector2(cos(k * PI / 2), sin(k * PI / 2)) * 150, "rot": k * PI / 2 + PI / 2, "s": 0.6})
	for k in r.randi_range(3, 8):
		sprites.append({"tex": "bush_%d" % (r.randi() % 5), "p": inner.position + Vector2(r.randf() * inner.size.x, r.randf() * inner.size.y), "rot": 0.0, "s": 0.55})


func _gen_poi(kind: String, inner: Rect2, r: RandomNumberGenerator, dist: String) -> void:
	var c := inner.get_center()
	match kind:
		"camp", "eglise", "marche":
			sprites.append({"tex": "campfire", "p": c, "rot": 0.0, "s": 0.8})
			lights.append({"p": c, "r": 260.0, "c": Color("ff9a3c")})
			for k in r.randi_range(3, 6):
				var a := k * TAU / 6 + r.randf() * 0.4
				sprites.append({"tex": ["tent_yellow", "tent_teal"][r.randi() % 2], "p": c + Vector2(cos(a), sin(a)) * r.randf_range(110, 170), "rot": 0.0, "s": 0.8})
			for k in 4:
				sprites.append({"tex": "crate", "p": c + Vector2(r.randf_range(-170, 170), r.randf_range(120, 180)), "rot": r.randf(), "s": 0.6})
			if kind == "eglise":
				_add_building(Rect2(c + Vector2(-90, -200), Vector2(180, 120)), dist, r)
			if kind == "marche":
				for k in 6:
					sprites.append({"tex": "barrel_%s" % ["blue", "red"][k % 2], "p": c + Vector2(-150 + k * 60, -150), "rot": 0.0, "s": 0.6})
		"pharmacie", "station":
			var b := Rect2(c - Vector2(120, 100), Vector2(240, 150))
			_add_building(b, dist, r)
			buildings[-1].sign = "PHARMACIE" if kind == "pharmacie" else "STATION"
			buildings[-1].facade = Color("c8f0d8") if kind == "pharmacie" else Color("f0d878")
			for k in 3:
				sprites.append({"tex": "barrel_red" if kind == "station" else "crate", "p": c + Vector2(-80 + k * 80, 110), "rot": 0.0, "s": 0.6})
		"jardin":
			for k in 14:
				sprites.append({"tex": "bush_%d" % (r.randi() % 5), "p": c + Vector2(-180 + (k % 7) * 60, -60 + (k / 7) * 120), "rot": 0.0, "s": 0.6})
			sprites.append({"tex": "barrel_blue", "p": c + Vector2(0, 170), "rot": 0.0, "s": 0.6})
		"nid":
			for k in 10:
				sprites.append({"tex": "crate", "p": c + Vector2(r.randf_range(-180, 180), r.randf_range(-180, 180)), "rot": r.randf() * TAU, "s": 0.5})
		"convoi":
			for k in 4:
				spawn_cars.append({"p": c + Vector2(-150 + k * 100, r.randf_range(-60, 60)), "a": r.randf() * TAU, "pick": r.randi(), "wreck": true})
			for k in 5:
				sprites.append({"tex": "crate", "p": c + Vector2(r.randf_range(-170, 170), r.randf_range(60, 170)), "rot": r.randf(), "s": 0.6})
		"garage":
			var bg := Rect2(c - Vector2(150, 150), Vector2(300, 140))
			_add_building(bg, dist, r)
			buildings[-1].sign = "GARAGE JOSS"
			buildings[-1].facade = Color("f0b860")
			for k in 3:
				spawn_cars.append({"p": c + Vector2(-120 + k * 120, 90), "a": PI / 2, "pick": r.randi()})
			lights.append({"p": c + Vector2(0, 0), "r": 220.0, "c": Color("ffcf7a")})
		"bastion":
			for k in 8:
				sprites.append({"tex": ["container_blue", "container_orange", "container_green"][k % 3], "p": c + Vector2(cos(k * TAU / 8), sin(k * TAU / 8)) * 170, "rot": k * TAU / 8 + PI / 2, "s": 0.5})
			sprites.append({"tex": "campfire", "p": c, "rot": 0.0, "s": 0.9})
			lights.append({"p": c, "r": 280.0, "c": Color("ff6a3c")})
		"hopital":
			var bh := Rect2(c - Vector2(190, 270), Vector2(380, 200))
			_add_building(bh, dist, r)
			buildings[-1].sign = "HÔPITAL"
			buildings[-1].facade = Color("e8f0f0")
			buildings[-1].ruin = true
		"relais_aube":
			sprites.append({"tex": "radio_relay", "p": c, "rot": 0.0, "s": 1.4})
			sprites.append({"tex": "tent_teal", "p": c + Vector2(140, 80), "rot": 0.0, "s": 0.9})
			lights.append({"p": c + Vector2(0, -30), "r": 200.0, "c": Color("4fd1b5")})
		"relais":
			sprites.append({"tex": "radio_relay", "p": c, "rot": 0.0, "s": 1.0})
			lights.append({"p": c + Vector2(0, -25), "r": 120.0, "c": Color("ff5a4a")})
		"planque":
			var b2 := Rect2(c - Vector2(140, 110), Vector2(280, 170))
			_add_building(b2, dist, r)
			buildings[-1].facade = Color("5a5f64")
			for k in 6:
				sprites.append({"tex": "barrel_red", "p": c + Vector2(-150 + k * 60, 120), "rot": 0.0, "s": 0.6})


# ---------------------------------------------------------------- dessin (une seule fois)

func _t(name: String) -> Texture2D:
	return tex.get(name)


func _draw() -> void:
	var o := origin()
	var full := Rect2(o - Vector2(ROAD / 2, ROAD / 2), Vector2(BLOCK * SIZE, BLOCK * SIZE))
	draw_texture_rect(_t("asphalt"), full, true)
	for i in SIZE:
		for j in SIZE:
			_draw_block(cx * SIZE + i, cy * SIZE + j)
	for w in water:
		if w.size.x > 0:
			draw_texture_rect(_t("water"), w, true)
			draw_rect(w, Color(1, 1, 1, 0.08), false, 4.0)
	for b in buildings:
		# Occlusion douce au pied des murs.
		draw_rect(b.r.grow(16), Color(0.05, 0.07, 0.1, 0.07))
		draw_rect(b.r.grow(8), Color(0.05, 0.07, 0.1, 0.09))
	for b in buildings:
		_draw_building_shadow(b)
	for s in sprites:
		if s.tex.begins_with("bush") or s.tex == "bench" or s.tex.begins_with("container") or s.tex == "crate" or s.tex.begins_with("barrel") or s.tex == "fountain" or s.tex == "campfire" or s.tex.begins_with("tent") or s.tex == "radio_relay":
			_sprite(s)


## Toits et arbres : dessinés au-dessus des personnages et des véhicules.
func _draw_top() -> void:
	for b in buildings:
		_draw_building(b)
	for s in sprites:
		if s.tex.begins_with("tree") or s.tex == "lamp":
			_sprite_on(top, s)


func _sprite(s: Dictionary) -> void:
	_sprite_on(self, s)


func _sprite_on(ci: CanvasItem, s: Dictionary) -> void:
	var t := _t(s.tex)
	if t == null:
		return
	var sz: Vector2 = t.get_size() * s.s
	ci.draw_set_transform(s.p, s.rot)
	ci.draw_texture_rect(t, Rect2(-sz / 2, sz), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0)


func _draw_block(bx: int, by: int) -> void:
	var dist: String = district_of.get(Vector2i(bx, by), "faubourgs")
	var lot := Rect2(Vector2(bx, by) * BLOCK + Vector2(ROAD / 2, ROAD / 2), Vector2(BLOCK - ROAD, BLOCK - ROAD))
	# Trottoir pavé, puis le sol du pâté (herbe, terre ou cendre).
	draw_texture_rect(_t("pavers"), lot, true, Color(1, 0.98, 0.95))
	var ground := "grass"
	match dist:
		"docks", "fourneaux":
			ground = "dirt"
		"centre", "vieille_ville":
			ground = "pavers"
	var r := _rng(bx, by, 7)
	if r.randf() < 0.12:
		ground = "ash"
	draw_texture_rect(_t(ground), lot.grow(-WALK), true)
	# Bordure de trottoir.
	draw_rect(lot, Color(0.85, 0.82, 0.76), false, 3.0)
	# Marquage routier : pointillés jaunes au milieu des rues.
	var y := by * BLOCK
	var x := lot.position.x
	while x < lot.end.x:
		draw_rect(Rect2(x, y - 3, 38, 6), Color("e8c45a"))
		x += 80
	var xx := bx * BLOCK
	var yy := lot.position.y
	while yy < lot.end.y:
		draw_rect(Rect2(xx - 3, yy, 6, 38), Color("e8c45a"))
		yy += 80
	# Passages piétons aux carrefours.
	for k in 6:
		draw_rect(Rect2(lot.position.x - ROAD / 2 + 14 + k * 24, lot.position.y - 22, 14, 18), Color(0.95, 0.93, 0.88, 0.75))
	pass


func _draw_building_shadow(b: Dictionary) -> void:
	var r: Rect2 = b.r
	var h: float = b.h
	var o := Vector2(h * 1.1, h * 0.9)
	var tr := r.position + Vector2(r.size.x, 0)
	var bl := r.position + Vector2(0, r.size.y)
	draw_colored_polygon(PackedVector2Array([r.position, tr, tr + o, r.end + o, bl + o, bl]), Color(0.05, 0.08, 0.12, 0.28))


func _draw_building(b: Dictionary) -> void:
	var r: Rect2 = b.r
	var h: float = b.h
	var rr := RandomNumberGenerator.new()
	rr.seed = b.seed
	var facade: Color = b.facade
	# Façade sud visible (vue de dessus légèrement inclinée).
	var face := Rect2(Vector2(r.position.x, r.end.y - h), Vector2(r.size.x, h))
	top.draw_rect(face, facade.darkened(0.18))
	var cols := int(r.size.x / 28.0)
	var rows := maxi(1, int(h / 22.0))
	for i in cols:
		for j in rows:
			var wp := face.position + Vector2(10 + i * 28, 6 + j * 22)
			if wp.x + 12 > face.end.x:
				continue
			var lit := rr.randf() < 0.08
			top.draw_rect(Rect2(wp, Vector2(12, 12)), Color("ffd98a") if lit else Color("2f4a58"))
			top.draw_rect(Rect2(wp, Vector2(12, 3)), Color(1, 1, 1, 0.25))
			if lit:
				lights.append({"p": wp + Vector2(6, 8), "r": 50.0, "c": Color("ffd98a")})
	if b.get("sign", "") != "":
		top.draw_rect(Rect2(face.position + Vector2(r.size.x * 0.2, 2), Vector2(r.size.x * 0.6, 16)), Color("2f8f6a") if b.sign == "PHARMACIE" else Color("c9442f"))
		top.draw_string(ThemeDB.fallback_font, face.position + Vector2(r.size.x * 0.2, 15), b.sign, HORIZONTAL_ALIGNMENT_CENTER, r.size.x * 0.6, 13, Color.WHITE)
	# Lierre qui grimpe.
	if b.vines:
		var vx := r.position.x + rr.randf() * r.size.x * 0.7
		for k in 9:
			top.draw_circle(Vector2(vx + rr.randf_range(-12, 12), r.end.y - rr.randf() * h), rr.randf_range(4, 9), Color("5fae5a").darkened(rr.randf() * 0.3))
	# Toit.
	var roof := Rect2(r.position - Vector2(0, h), r.size - Vector2(0, 0))
	roof.size.y = r.size.y - 0.0
	roof = Rect2(r.position - Vector2(0, h), Vector2(r.size.x, r.size.y))
	top.draw_texture_rect(_t(b.roof), roof, true)
	if b.roof in ["roof_terracotta", "roof_slate", "roof_moss"]:
		# Toit à deux pans : un côté à l'ombre, une arête de faîtage.
		if roof.size.x >= roof.size.y:
			top.draw_rect(Rect2(roof.position + Vector2(0, roof.size.y * 0.5), Vector2(roof.size.x, roof.size.y * 0.5)), Color(0.1, 0.05, 0.12, 0.22))
			top.draw_line(roof.position + Vector2(6, roof.size.y * 0.5), roof.position + Vector2(roof.size.x - 6, roof.size.y * 0.5), Color(1, 0.95, 0.85, 0.35), 4.0)
		else:
			top.draw_rect(Rect2(roof.position + Vector2(roof.size.x * 0.5, 0), Vector2(roof.size.x * 0.5, roof.size.y)), Color(0.1, 0.05, 0.12, 0.22))
			top.draw_line(roof.position + Vector2(roof.size.x * 0.5, 6), roof.position + Vector2(roof.size.x * 0.5, roof.size.y - 6), Color(1, 0.95, 0.85, 0.35), 4.0)
		# Cheminée.
		var chp := roof.position + Vector2(rr.randf_range(0.2, 0.8) * roof.size.x, rr.randf_range(0.15, 0.35) * roof.size.y)
		top.draw_rect(Rect2(chp + Vector2(4, 4), Vector2(18, 18)), Color(0, 0, 0, 0.3))
		top.draw_rect(Rect2(chp, Vector2(18, 18)), Color("a0624a"))
		top.draw_rect(Rect2(chp + Vector2(3, 3), Vector2(12, 12)), Color("3a2a26"))
	# Arêtes : lumière en haut à gauche, ombre en bas à droite.
	top.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 4)), Color(1, 0.97, 0.88, 0.35))
	top.draw_rect(Rect2(roof.position, Vector2(4, roof.size.y)), Color(1, 0.97, 0.88, 0.25))
	top.draw_rect(Rect2(roof.position + Vector2(0, roof.size.y - 5), Vector2(roof.size.x, 5)), Color(0.05, 0.04, 0.1, 0.35))
	top.draw_rect(Rect2(roof.position + Vector2(roof.size.x - 5, 0), Vector2(5, roof.size.y)), Color(0.05, 0.04, 0.1, 0.3))
	top.draw_rect(roof, Color(0.08, 0.06, 0.1, 0.5), false, 2.0)
	if b.ruin:
		# Toit effondré : trou, gravats, arbre qui pousse dedans.
		var hc := roof.position + Vector2(rr.randf_range(0.3, 0.7) * roof.size.x, rr.randf_range(0.3, 0.7) * roof.size.y)
		var hr := minf(roof.size.x, roof.size.y) * 0.25
		top.draw_circle(hc, hr, Color("2a2522"))
		top.draw_circle(hc + Vector2(4, 4), hr * 0.7, Color("3a4a32"))
		var tt := _t("tree_%d_%d" % [rr.randi() % 4, 0])
		top.draw_texture_rect(tt, Rect2(hc - tt.get_size() * 0.22, tt.get_size() * 0.44), false)
	else:
		# Équipements de toit.
		for k in (0 if b.roof in ["roof_terracotta", "roof_slate", "roof_moss"] else rr.randi_range(1, 3)):
			var p := roof.position + Vector2(rr.randf_range(16, roof.size.x - 46), rr.randf_range(16, roof.size.y - 40))
			top.draw_rect(Rect2(p + Vector2(4, 4), Vector2(30, 24)), Color(0, 0, 0, 0.25))
			top.draw_rect(Rect2(p, Vector2(30, 24)), Color("b8bcbc"))
			top.draw_circle(p + Vector2(15, 12), 8, Color("8a9090"))
		if b.garden and not b.roof in ["roof_terracotta", "roof_slate"] and roof.size.x > 80 and roof.size.y > 80:
			# Potager sur le toit : les survivants cultivent là-haut.
			for k in 3:
				var gp := roof.position + Vector2(14 + k * (roof.size.x - 28) / 3.0, roof.size.y - 40)
				top.draw_rect(Rect2(gp, Vector2((roof.size.x - 40) / 3.0, 26)), Color("7a5236"))
				for m in 4:
					top.draw_circle(gp + Vector2(8 + m * ((roof.size.x - 40) / 12.0), 13), 6, Color("6ac46a").lightened(rr.randf() * 0.2))


## Les lumières se dessinent à part, en mode additif, pour la nuit.
func draw_lights(target: CanvasItem, glow: Texture2D, strength: float) -> void:
	for l in lights:
		var rad: float = l.r
		target.draw_texture_rect(glow, Rect2(l.p - Vector2(rad, rad), Vector2(rad, rad) * 2), false, Color(l.c, strength))
