## Un morceau de ville moderne (4 × 4 pâtés), généré à partir de la graine et de sa position.
## La même graine redonne toujours la même ville ; chaque quartier a son caractère.
extends Node2D

const BLOCK := 640.0
const ROAD := 170.0
const SIZE := 4
const WALK := 30.0
const SEA_Y := 19     # à partir de cette rangée de pâtés : la mer
const BEACH_Y := 16   # plage ou port
const FARM_Y := -28   # au nord de cette rangée : la campagne

const NAMES := {
	"centre": "Centre-ville", "vieux": "Vieille Ville", "residentiel": "Les Tilleuls", "chic": "Les Hauts de Belvue",
	"plage": "La Plage", "port": "Le Port", "industriel": "Zone des Docks", "parc": "Parc Central", "campagne": "La Campagne", "mer": "La Baie",
}

## Lieux fixes près du départ (toujours au même endroit).
const FIXED := {
	Vector2i(0, 0): "maison",
	Vector2i(1, 1): "pizzeria",
	Vector2i(-2, 1): "kiosque",
	Vector2i(2, -2): "depot_taxi",
	Vector2i(-3, -2): "garage",
	Vector2i(4, 2): "hopital",
	Vector2i(-4, 3): "commissariat",
	Vector2i(3, 4): "concession",
	Vector2i(-1, -3): "boutique",
	Vector2i(5, -1): "agence",
	Vector2i(-6, -5): "planque",
	Vector2i(0, 3): "cafe",
	Vector2i(6, 5): "club",
	Vector2i(-5, 6): "hotel",
	Vector2i(-1, 2): "logement",
	Vector2i(3, -3): "logement",
	Vector2i(-7, 15): "logement",
	Vector2i(9, -7): "logement",
	Vector2i(1, -1): "logement",
}
## Lieux qu'on trouve ailleurs dans la ville, par quartier.
const POI_BY_DISTRICT := {
	"centre": ["pizzeria", "hopital", "commissariat", "boutique", "cafe", "hotel", "club", "concession", "agence", "superette", "banque"],
	"vieux": ["pizzeria", "cafe", "kiosque", "boutique", "superette", "club"],
	"residentiel": ["pizzeria", "kiosque", "superette", "cafe", "garage"],
	"chic": ["concession", "boutique", "hotel", "cafe", "agence"],
	"plage": ["cafe", "hotel", "club"],
	"port": ["planque", "garage", "depot_taxi"],
	"industriel": ["garage", "planque", "depot_taxi", "superette"],
	"parc": ["cafe", "kiosque"],
	"campagne": ["garage"],
}
const POI_SIGN := {
	"pizzeria": ["PIZZA BELLA", "#e8463a"], "kiosque": ["JOURNAUX", "#2f8f6f"], "depot_taxi": ["TAXIS", "#e8b830"],
	"garage": ["DÉPANNAGE", "#ff8a1a"], "hopital": ["HÔPITAL", "#e23b3b"], "commissariat": ["POLICE", "#1f3a6a"],
	"concession": ["AUTOS", "#2f7fd8"], "boutique": ["MODE", "#d86a9a"], "agence": ["IMMOBILIER", "#3fae6a"],
	"planque": ["ENTREPÔT", "#5a5f66"], "cafe": ["CAFÉ", "#8a5a3a"], "club": ["CLUB NUIT", "#8a5ad8"],
	"hotel": ["HÔTEL", "#c8963a"], "superette": ["SUPÉRETTE", "#3f9a64"], "banque": ["BANQUE", "#1f4a8a"], "maison": ["", "#ffffff"], "logement": ["À VENDRE", "#3fae6a"],
}

const FACADES := {
	"centre": ["#9fb7c9", "#c9d3da", "#7f9bb0", "#d9cfc0", "#a8b8c0"],
	"vieux": ["#c46a4a", "#d9b48a", "#b85a3a", "#e3cfa8", "#a8503a"],
	"residentiel": ["#f2e3c6", "#e8d0c0", "#d8e4ec", "#f4e8b8", "#e0ecd8", "#f0d0c8"],
	"chic": ["#f8f4ec", "#f2ece0", "#e8f0f4"],
	"plage": ["#ffe0b0", "#bfe8f0", "#ffd0d8", "#d8f0c8", "#fff2c0"],
	"port": ["#8a9aa8", "#b08a6a", "#7a8a96"],
	"industriel": ["#a8a49c", "#8a96a0", "#b8a890"],
	"parc": ["#e8dcc0"],
	"campagne": ["#f0e4c8", "#e8d8b8"],
}
const ROOFS := {
	"centre": ["roof_gravel", "roof_dark", "roof_glass", "roof_gravel"],
	"vieux": ["roof_red", "roof_slate", "roof_brown", "roof_zinc"],
	"residentiel": ["roof_red", "roof_brown", "roof_slate"],
	"chic": ["roof_slate", "roof_gravel", "roof_red"],
	"plage": ["roof_red", "roof_zinc", "roof_gravel"],
	"port": ["roof_shed", "roof_zinc", "roof_dark"],
	"industriel": ["roof_shed", "roof_zinc", "roof_gravel"],
	"parc": ["roof_red"],
	"campagne": ["roof_red", "roof_brown"],
}

static var _noise: FastNoiseLite

var cx := 0
var cy := 0
var seed := 0
var tex := {}
var buildings: Array = []
var solids: Array = []
var sprites: Array = []
var pois: Array = []        # {kind, p, door, id, district}
var doors: Array = []       # points de livraison devant les maisons et commerces
var spawn_cars: Array = []  # voitures garées
var lights: Array = []
var pools: Array = []
var ground: Array = []      # {r, tex} sols particuliers (pelouse, sable...)
var district_of := {}
var top: Node2D


static func district_at(s: int, bx: int, by: int) -> String:
	if by >= SEA_Y:
		return "mer"
	if by >= BEACH_Y:
		return "port" if posmod(bx, 14) < 4 else "plage"
	if by <= FARM_Y:
		return "campagne"
	if absi(bx) <= 3 and absi(by) <= 3:
		return "centre" if absi(bx) <= 1 and absi(by) <= 1 else ("vieux" if bx < 0 else "residentiel")
	if _noise == null or _noise.seed != s:
		_noise = FastNoiseLite.new()
		_noise.seed = s
		_noise.frequency = 0.07
		_noise.noise_type = FastNoiseLite.TYPE_CELLULAR
		_noise.cellular_return_type = FastNoiseLite.RETURN_CELL_VALUE
	var v := _noise.get_noise_2d(bx, by) * 0.5 + 0.5
	var order := ["centre", "vieux", "residentiel", "residentiel", "chic", "industriel", "parc", "residentiel", "vieux"]
	return order[clampi(int(v * order.size()), 0, order.size() - 1)]


static func poi_at(s: int, bx: int, by: int) -> String:
	var key := Vector2i(bx, by)
	if FIXED.has(key):
		return FIXED[key]
	var dist := district_at(s, bx, by)
	if dist == "mer" or (absi(bx) <= 6 and absi(by) <= 6):
		return ""
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector4i(s, bx, by, 99))
	if r.randf() >= 0.08:
		return ""
	var choices: Array = POI_BY_DISTRICT.get(dist, [])
	if choices.is_empty():
		return ""
	return choices[r.randi() % choices.size()]


func setup(_cx: int, _cy: int, _seed: int, textures: Dictionary) -> void:
	cx = _cx
	cy = _cy
	seed = _seed
	tex = textures
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	top = Node2D.new()
	top.z_index = 3
	top.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	top.draw.connect(_draw_top)
	add_child(top)
	for i in SIZE:
		for j in SIZE:
			_gen_block(cx * SIZE + i, cy * SIZE + j)


static func sea_rect(bx: int, by: int) -> Rect2:
	var top_y := by * BLOCK + (ROAD / 2 if by == SEA_Y else -ROAD / 2)
	return Rect2(Vector2(bx * BLOCK - ROAD / 2, top_y), Vector2(BLOCK, (by + 1) * BLOCK - ROAD / 2 - top_y + (ROAD if by == SEA_Y else 0.0)))


func _rng(bx: int, by: int, salt := 0) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector4i(seed, bx, by, salt))
	return r


func _lot(bx: int, by: int) -> Rect2:
	return Rect2(Vector2(bx, by) * BLOCK + Vector2(ROAD / 2, ROAD / 2), Vector2(BLOCK - ROAD, BLOCK - ROAD))


func _gen_block(bx: int, by: int) -> void:
	var r := _rng(bx, by)
	var dist := district_at(seed, bx, by)
	district_of[Vector2i(bx, by)] = dist
	var lot := _lot(bx, by)
	var inner := lot.grow(-WALK)
	if dist == "mer":
		# La mer : on ne passe pas, mais des bateaux y dorment.
		solids.append(sea_rect(bx, by))
		if r.randf() < 0.25:
			sprites.append({"tex": "boat", "p": lot.get_center() + Vector2(r.randf_range(-150, 150), r.randf_range(-100, 100)), "rot": r.randf_range(-0.4, 0.4), "s": 0.7, "low": true})
		return
	# Voitures garées le long des trottoirs.
	if dist != "campagne" and dist != "parc":
		for k in r.randi_range(1, 3):
			var side := r.randi() % 2
			var p := Vector2(lot.position.x + r.randf_range(60, lot.size.x - 60), lot.position.y - 26) if side == 0 else Vector2(lot.position.x - 26, lot.position.y + r.randf_range(60, lot.size.y - 60))
			spawn_cars.append({"p": p, "a": 0.0 if side == 0 else PI / 2, "pick": r.randi()})
	# Lampadaire et poubelle.
	lights.append({"p": lot.position + Vector2(-10, -10), "r": 110.0, "c": Color("ffd890")})
	sprites.append({"tex": "lamp", "p": lot.position + Vector2(-6, -6), "rot": -PI * 0.75, "s": 0.8})
	if r.randf() < 0.5:
		sprites.append({"tex": ["bin", "hydrant", "mailbox"][r.randi() % 3], "p": lot.position + Vector2(r.randf_range(40, lot.size.x - 40), 12), "rot": 0.0, "s": 0.7, "low": true})
	var kind := poi_at(seed, bx, by)
	if kind != "":
		_gen_poi(kind, bx, by, inner, r, dist)
		return
	match dist:
		"centre":
			if r.randf() < 0.12:
				_gen_plaza(inner, r)
			else:
				_gen_towers(inner, r, dist)
		"vieux":
			_gen_rows(inner, r, dist, 3, 5, 30.0, 52.0)
		"residentiel":
			_gen_houses(inner, r, dist, false)
		"chic":
			_gen_houses(inner, r, dist, true)
		"plage":
			_gen_beach(bx, by, inner, r)
		"port":
			_gen_port(bx, by, inner, r)
		"industriel":
			_gen_sheds(inner, r, dist)
		"parc":
			_gen_park(inner, r)
		"campagne":
			_gen_farm(inner, r)


func _add_building(b: Rect2, dist: String, r: RandomNumberGenerator, h: float, kind := "") -> Dictionary:
	var facades: Array = FACADES[dist]
	var roofs: Array = ROOFS[dist]
	var bd := {"r": b, "h": h, "facade": Color(facades[r.randi() % facades.size()]), "roof": roofs[r.randi() % roofs.size()],
		"seed": r.randi(), "kind": kind, "sign": "", "sign_col": Color.WHITE, "awning": -1}
	buildings.append(bd)
	doors.append(Vector2(b.get_center().x, b.end.y + 18))
	return bd


func _gen_towers(inner: Rect2, r: RandomNumberGenerator, dist: String) -> void:
	var n := r.randi_range(1, 2)
	var w := inner.size.x / n
	for i in n:
		var cell := Rect2(inner.position + Vector2(i * w, 0), Vector2(w, inner.size.y)).grow(-14)
		if r.randf() < 0.5:
			var hh := cell.size.y * 0.5
			var b1 := _add_building(Rect2(cell.position, Vector2(cell.size.x, hh - 8)), dist, r, r.randf_range(60, 110), "tower")
			var b2 := _add_building(Rect2(cell.position + Vector2(0, hh + 8), Vector2(cell.size.x, hh - 8)), dist, r, r.randf_range(40, 70), "tower")
			_shop(b2, r)
			b1.roof = ["roof_gravel", "roof_dark", "roof_glass"][r.randi() % 3]
		else:
			var b := _add_building(cell, dist, r, r.randf_range(70, 120), "tower")
			_shop(b, r)
	# Arbres d'alignement.
	for k in 3:
		sprites.append({"tex": "tree_%d" % (r.randi() % 4), "p": inner.position + Vector2(40 + k * (inner.size.x - 80) / 2.0, inner.size.y + WALK * 0.5), "rot": r.randf() * TAU, "s": 0.55})


func _shop(b: Dictionary, r: RandomNumberGenerator) -> void:
	var names := ["BOULANGERIE", "FLEURS", "LIBRAIRIE", "OPTIQUE", "SUSHI", "BURGER", "CAFÉ", "TABAC", "FROMAGES", "GLACES", "SPORT", "COIFFURE"]
	var cols := ["#e8463a", "#2f7fd8", "#3fae6a", "#ffb23a", "#8a5ad8", "#d86a9a", "#2ab0b0"]
	b.sign = names[r.randi() % names.size()]
	b.sign_col = Color(cols[r.randi() % cols.size()])
	b.awning = r.randi() % cols.size()


func _gen_rows(inner: Rect2, r: RandomNumberGenerator, dist: String, mn: int, mx: int, h0: float, h1: float) -> void:
	# Maisons de ville mitoyennes, cour intérieure arborée.
	var n := r.randi_range(mn, mx)
	var w := inner.size.x / n
	var depth := inner.size.y * 0.42
	for row in 2:
		for i in n:
			var cell := Rect2(inner.position + Vector2(i * w, 0 if row == 0 else inner.size.y - depth), Vector2(w, depth)).grow(-3)
			var b := _add_building(cell, dist, r, r.randf_range(h0, h1), "row")
			if row == 1 and r.randf() < 0.45:
				_shop(b, r)
	ground.append({"r": Rect2(inner.position + Vector2(0, depth), Vector2(inner.size.x, inner.size.y - depth * 2)), "tex": "grass"})
	for k in r.randi_range(1, 3):
		sprites.append({"tex": ["tree_blossom", "tree_0", "tree_2"][r.randi() % 3], "p": inner.position + Vector2(r.randf_range(60, inner.size.x - 60), inner.size.y * 0.5), "rot": r.randf() * TAU, "s": 0.5})
	if r.randf() < 0.5:
		for k in 3:
			sprites.append({"tex": "cafe_table", "p": inner.position + Vector2(50 + k * 70, inner.size.y + WALK * 0.5), "rot": 0.0, "s": 0.45, "low": true})


func _gen_houses(inner: Rect2, r: RandomNumberGenerator, dist: String, chic: bool) -> void:
	ground.append({"r": inner, "tex": "lawn" if chic else "grass"})
	var nx := 1 if chic else 2
	var ny := 1 if chic else 2
	var cw := inner.size.x / nx
	var chh := inner.size.y / ny
	for i in nx:
		for j in ny:
			var cell := Rect2(inner.position + Vector2(i * cw, j * chh), Vector2(cw, chh)).grow(-10)
			# Haie autour du terrain.
			if chic or r.randf() < 0.5:
				for k in int(cell.size.x / 40):
					sprites.append({"tex": "bush_0", "p": cell.position + Vector2(20 + k * 40, 6), "rot": 0.0, "s": 0.55, "low": true})
			var hs := Vector2(cell.size.x * r.randf_range(0.45, 0.6), cell.size.y * r.randf_range(0.38, 0.5))
			var hp := cell.position + Vector2(r.randf_range(14, cell.size.x - hs.x - 14), 30)
			_add_building(Rect2(hp, hs), dist, r, r.randf_range(18, 30) if not chic else r.randf_range(24, 34), "house")
			# Piscine, terrasse, jardin.
			if r.randf() < (0.75 if chic else 0.28):
				var ps := Vector2(cell.size.x * 0.4, cell.size.y * 0.2)
				var pp := Rect2(cell.position + Vector2(r.randf_range(10, cell.size.x - ps.x - 10), cell.size.y - ps.y - 22), ps)
				pools.append(pp)
				solids.append(pp)
				if chic:
					sprites.append({"tex": "umbrella_beach", "p": pp.position + Vector2(-20, -20), "rot": 0.0, "s": 0.5, "low": true})
			for k in r.randi_range(1, 3):
				var tn: String = (["palm_0", "palm_1", "tree_3"] if chic else ["tree_0", "tree_1", "tree_2", "tree_blossom", "conifer_0"])[r.randi() % (3 if chic else 5)]
				sprites.append({"tex": tn, "p": cell.position + Vector2(r.randf_range(20, cell.size.x - 20), r.randf_range(cell.size.y * 0.55, cell.size.y - 20)), "rot": r.randf() * TAU, "s": 0.5})
			for k in r.randi_range(1, 3):
				sprites.append({"tex": "bush_%d" % (r.randi() % 5), "p": cell.position + Vector2(r.randf_range(10, cell.size.x - 10), r.randf_range(cell.size.y * 0.5, cell.size.y - 10)), "rot": 0.0, "s": 0.5, "low": true})


func _gen_plaza(inner: Rect2, r: RandomNumberGenerator) -> void:
	ground.append({"r": inner, "tex": "pavers"})
	sprites.append({"tex": "fountain", "p": inner.get_center(), "rot": 0.0, "s": 0.9, "low": true})
	solids.append(Rect2(inner.get_center() - Vector2(44, 44), Vector2(88, 88)))
	for k in 8:
		var a := k * TAU / 8
		sprites.append({"tex": "tree_%d" % (k % 4), "p": inner.get_center() + Vector2(cos(a), sin(a)) * 180, "rot": a, "s": 0.5})
	for k in 4:
		sprites.append({"tex": "bench", "p": inner.get_center() + Vector2(cos(k * PI / 2 + PI / 4), sin(k * PI / 2 + PI / 4)) * 110, "rot": k * PI / 2 + PI * 0.75, "s": 0.6, "low": true})
	sprites.append({"tex": "food_truck", "p": inner.position + Vector2(90, inner.size.y - 50), "rot": 0.0, "s": 0.7, "low": true})


func _gen_park(inner: Rect2, r: RandomNumberGenerator) -> void:
	ground.append({"r": inner.grow(WALK), "tex": "grass"})
	if r.randf() < 0.5:
		var pond := Rect2(inner.get_center() - Vector2(110, 80), Vector2(220, 160))
		pools.append(pond)
		solids.append(pond)
	else:
		sprites.append({"tex": "fountain", "p": inner.get_center(), "rot": 0.0, "s": 0.8, "low": true})
	for k in r.randi_range(8, 14):
		var p := inner.position + Vector2(r.randf() * inner.size.x, r.randf() * inner.size.y)
		if p.distance_to(inner.get_center()) < 150:
			continue
		sprites.append({"tex": ["tree_0", "tree_1", "tree_2", "tree_3", "tree_blossom", "tree_autumn", "conifer_0"][r.randi() % 7], "p": p, "rot": r.randf() * TAU, "s": 0.55})
	for k in r.randi_range(3, 6):
		sprites.append({"tex": "bush_%d" % (r.randi() % 5), "p": inner.position + Vector2(r.randf() * inner.size.x, r.randf() * inner.size.y), "rot": 0.0, "s": 0.55, "low": true})
	for k in 3:
		sprites.append({"tex": "bench", "p": inner.position + Vector2(80 + k * 140, inner.size.y - 30), "rot": 0.0, "s": 0.6, "low": true})


func _gen_beach(bx: int, by: int, inner: Rect2, r: RandomNumberGenerator) -> void:
	ground.append({"r": inner.grow(WALK), "tex": "sand" if by > BEACH_Y else "deck"})
	if by == BEACH_Y:
		# Front de mer : hôtels et glaciers colorés.
		for i in 3:
			var b := _add_building(Rect2(inner.position + Vector2(10 + i * inner.size.x / 3.0, 10), Vector2(inner.size.x / 3.0 - 20, inner.size.y * 0.5)), "plage", r, r.randf_range(26, 44), "row")
			if r.randf() < 0.6:
				_shop(b, r)
		for k in 4:
			sprites.append({"tex": "palm_%d" % (k % 2), "p": inner.position + Vector2(40 + k * 130, inner.size.y - 40), "rot": r.randf() * TAU, "s": 0.6})
		return
	for k in r.randi_range(6, 12):
		var p := inner.position + Vector2(r.randf() * inner.size.x, r.randf() * inner.size.y)
		sprites.append({"tex": "umbrella_beach", "p": p, "rot": r.randf() * TAU, "s": 0.55, "low": true})
		sprites.append({"tex": "towel", "p": p + Vector2(26, 18), "rot": r.randf_range(-0.3, 0.3), "s": 0.6, "low": true})
	for k in 2:
		sprites.append({"tex": "palm_%d" % k, "p": inner.position + Vector2(r.randf() * inner.size.x, 20), "rot": r.randf() * TAU, "s": 0.6})


func _gen_port(bx: int, by: int, inner: Rect2, r: RandomNumberGenerator) -> void:
	ground.append({"r": inner.grow(WALK), "tex": "roof_gravel"})
	for j in 3:
		for i in 3:
			if r.randf() < 0.75:
				var p := inner.position + Vector2(40 + i * 140, 40 + j * 130)
				for k in r.randi_range(1, 3):
					sprites.append({"tex": ["container_blue", "container_red", "container_green"][r.randi() % 3], "p": p + Vector2(65, 27 + k * 0.0) + Vector2(0, -k * 4), "rot": 0.0, "s": 0.5, "low": true})
				solids.append(Rect2(p, Vector2(130, 54)))
	if by == SEA_Y - 1:
		for k in 2:
			sprites.append({"tex": "boat", "p": inner.position + Vector2(100 + k * 220, inner.size.y + 80), "rot": 0.0, "s": 0.8, "low": true})


func _gen_sheds(inner: Rect2, r: RandomNumberGenerator, dist: String) -> void:
	ground.append({"r": inner, "tex": "roof_gravel"})
	var b := _add_building(Rect2(inner.position + Vector2(10, 10), Vector2(inner.size.x - 20, inner.size.y * 0.55)), dist, r, r.randf_range(26, 40), "shed")
	b.roof = "roof_shed" if r.randf() < 0.6 else "roof_zinc"
	for k in r.randi_range(2, 4):
		spawn_cars.append({"p": inner.position + Vector2(60 + k * 100, inner.size.y * 0.8), "a": PI / 2, "pick": r.randi()})


func _gen_farm(inner: Rect2, r: RandomNumberGenerator) -> void:
	var fields := ["field_wheat", "field_green", "field_lavender"]
	ground.append({"r": inner.grow(WALK), "tex": fields[r.randi() % 3]})
	if r.randf() < 0.35:
		var b := _add_building(Rect2(inner.position + Vector2(30, 30), Vector2(160, 110)), "campagne", r, 24, "house")
		b.roof = "roof_red"
		for k in 4:
			sprites.append({"tex": "tree_%d" % (k % 4), "p": inner.position + Vector2(240 + k * 50, 60), "rot": 0.0, "s": 0.5})


func _gen_poi(kind: String, bx: int, by: int, inner: Rect2, r: RandomNumberGenerator, dist: String) -> void:
	var sign: Array = POI_SIGN.get(kind, ["", "#ffffff"])
	var c := inner.get_center()
	var b: Dictionary
	match kind:
		"maison":
			ground.append({"r": inner, "tex": "grass"})
			b = _add_building(Rect2(inner.position + Vector2(40, 20), Vector2(inner.size.x - 80, inner.size.y * 0.48)), "vieux", r, 40, "row")
			b.facade = Color("e3cfa8")
			b.roof = "roof_red"
			sprites.append({"tex": "tree_blossom", "p": inner.position + Vector2(70, inner.size.y - 70), "rot": 0.0, "s": 0.6})
			sprites.append({"tex": "bench", "p": c + Vector2(0, 120), "rot": 0.0, "s": 0.6, "low": true})
		"hopital", "commissariat", "hotel", "banque":
			ground.append({"r": inner, "tex": "pavers"})
			b = _add_building(Rect2(inner.position + Vector2(20, 10), Vector2(inner.size.x - 40, inner.size.y * 0.58)), dist if dist != "mer" else "centre", r, 70, "tower")
			b.facade = Color("f2f2ee") if kind == "hopital" else (Color("c9d3da") if kind == "commissariat" else Color("e8dcc0"))
			b.roof = "roof_gravel"
			if kind == "hopital":
				b.helipad = true
		"concession":
			ground.append({"r": inner, "tex": "pavers"})
			b = _add_building(Rect2(inner.position + Vector2(20, 10), Vector2(inner.size.x - 40, inner.size.y * 0.4)), "centre", r, 30, "shop")
			b.facade = Color("e8f0f4")
			b.roof = "roof_glass"
			for k in 4:
				spawn_cars.append({"p": inner.position + Vector2(70 + k * 105, inner.size.y * 0.72), "a": -PI / 2, "pick": r.randi(), "show": true})
		"garage", "depot_taxi", "planque":
			ground.append({"r": inner, "tex": "roof_gravel"})
			b = _add_building(Rect2(inner.position + Vector2(20, 10), Vector2(inner.size.x - 40, inner.size.y * 0.45)), "industriel", r, 32, "shed")
			b.roof = "roof_shed"
			if kind == "planque":
				b.facade = Color("5a5f66")
				for k in 3:
					sprites.append({"tex": "container_red", "p": inner.position + Vector2(80 + k * 140, inner.size.y - 60), "rot": 0.0, "s": 0.5, "low": true})
		"club":
			b = _add_building(Rect2(inner.position + Vector2(30, 20), Vector2(inner.size.x - 60, inner.size.y * 0.55)), "centre", r, 46, "shop")
			b.facade = Color("2a2440")
			b.roof = "roof_dark"
			lights.append({"p": Vector2(c.x, b.r.end.y + 10), "r": 200.0, "c": Color("c060ff")})
		_:
			ground.append({"r": inner, "tex": "pavers" if dist != "residentiel" else "grass"})
			b = _add_building(Rect2(inner.position + Vector2(40, 20), Vector2(inner.size.x - 80, inner.size.y * 0.5)), dist if FACADES.has(dist) else "vieux", r, r.randf_range(30, 46), "shop")
			if kind == "cafe":
				for k in 4:
					sprites.append({"tex": "cafe_table", "p": inner.position + Vector2(70 + k * 90, inner.size.y * 0.72), "rot": 0.0, "s": 0.5, "low": true})
			if kind == "kiosque":
				sprites.append({"tex": "kiosk", "p": c + Vector2(0, 120), "rot": 0.0, "s": 1.0, "low": true})
			if kind == "pizzeria":
				for k in 3:
					spawn_cars.append({"p": inner.position + Vector2(90 + k * 90, inner.size.y * 0.78), "a": -PI / 2, "pick": 7 * k, "scooter": true})
	b.sign = sign[0]
	b.sign_col = Color(sign[1])
	b.awning = r.randi() % 7
	b.poi = kind
	var door := Vector2(b.r.get_center().x, b.r.end.y + 30)
	pois.append({"kind": kind, "p": door, "id": "%d_%d" % [bx, by], "district": dist, "block": Vector2i(bx, by)})
	lights.append({"p": door, "r": 130.0, "c": Color("ffe0a0")})


# ---------------------------------------------------------------- dessin

func _t(n: String) -> Texture2D:
	return tex.get(n)


func _draw() -> void:
	var o := Vector2(cx, cy) * BLOCK * SIZE
	var full := Rect2(o - Vector2(ROAD / 2, ROAD / 2), Vector2(BLOCK * SIZE, BLOCK * SIZE))
	draw_texture_rect(_t("asphalt"), full, true)
	for i in SIZE:
		for j in SIZE:
			_draw_block(cx * SIZE + i, cy * SIZE + j)
	for g in ground:
		draw_texture_rect(_t(g.tex), g.r, true)
	for p in pools:
		draw_rect(p.grow(8), Color("e8e2d4"))
		draw_texture_rect(_t("pool"), p, true)
		draw_rect(p, Color(1, 1, 1, 0.35), false, 3.0)
	for b in buildings:
		draw_rect(b.r.grow(14), Color(0.04, 0.06, 0.1, 0.07))
		draw_rect(b.r.grow(6), Color(0.04, 0.06, 0.1, 0.09))
		var rr: Rect2 = b.r
		var h: float = b.h
		var off := Vector2(h * 0.9, h * 0.75)
		var tr := rr.position + Vector2(rr.size.x, 0)
		var bl := rr.position + Vector2(0, rr.size.y)
		draw_colored_polygon(PackedVector2Array([rr.position, tr, tr + off, rr.end + off, bl + off, bl]), Color(0.08, 0.1, 0.2, 0.26))
	for s in sprites:
		if s.get("low", false):
			_sprite_on(self, s)


func _draw_block(bx: int, by: int) -> void:
	var dist: String = district_of.get(Vector2i(bx, by), "centre")
	var lot := _lot(bx, by)
	if dist == "mer":
		var sr := sea_rect(bx, by)
		draw_texture_rect(_t("sea"), sr, true)
		if by == SEA_Y:
			draw_rect(Rect2(sr.position, Vector2(sr.size.x, 10)), Color(1, 1, 1, 0.6))
		return
	if dist == "campagne":
		draw_texture_rect(_t("grass"), lot, true)
	else:
		draw_texture_rect(_t("pavers" if dist == "vieux" else "sidewalk"), lot, true)
		draw_rect(lot, Color(0.62, 0.62, 0.6), false, 4.0)
	# Marquages : lignes blanches, passages piétons.
	var y := by * BLOCK
	var x := lot.position.x
	while x < lot.end.x:
		draw_rect(Rect2(x, y - 2, 40, 4), Color(1, 1, 1, 0.75))
		x += 90
	var xx := bx * BLOCK
	var yy := lot.position.y
	while yy < lot.end.y:
		draw_rect(Rect2(xx - 2, yy, 4, 40), Color(1, 1, 1, 0.75))
		yy += 90
	for k in 7:
		draw_rect(Rect2(lot.position.x - ROAD / 2 + 12 + k * 22, lot.position.y - 30, 12, 26), Color(1, 1, 1, 0.8))
		draw_rect(Rect2(lot.position.x - 30, lot.position.y - ROAD / 2 + 12 + k * 22, 26, 12), Color(1, 1, 1, 0.8))


func _draw_top() -> void:
	for b in buildings:
		_draw_building(b)
	for s in sprites:
		if not s.get("low", false):
			_sprite_on(top, s)


func _sprite_on(ci: CanvasItem, s: Dictionary) -> void:
	var t := _t(s.tex)
	if t == null:
		return
	var sz: Vector2 = t.get_size() * s.s
	ci.draw_set_transform(s.p, s.rot)
	ci.draw_texture_rect(t, Rect2(-sz / 2, sz), false)
	ci.draw_set_transform(Vector2.ZERO, 0.0)


const AWNING_COLS := ["#e8463a", "#2f7fd8", "#3fae6a", "#ffb23a", "#8a5ad8", "#d86a9a", "#2ab0b0"]


func _draw_building(b: Dictionary) -> void:
	var r: Rect2 = b.r
	var h: float = b.h
	var rr := RandomNumberGenerator.new()
	rr.seed = b.seed
	var facade: Color = b.facade
	var face := Rect2(Vector2(r.position.x, r.end.y - h), Vector2(r.size.x, h))
	# Façade : dégradé vertical, fenêtres, rez-de-chaussée.
	top.draw_rect(face, facade.darkened(0.12))
	top.draw_rect(Rect2(face.position, Vector2(face.size.x, h * 0.35)), Color(facade.lightened(0.1), 0.5))
	var tower: bool = b.kind == "tower"
	var cols := maxi(1, int(r.size.x / (22.0 if tower else 30.0)))
	var rows := maxi(1, int((h - 20) / (16.0 if tower else 24.0)))
	var gw := r.size.x / cols
	for i in cols:
		for j in rows:
			var wp := face.position + Vector2(i * gw + gw * 0.2, 6 + j * (16.0 if tower else 24.0))
			if wp.y + 10 > face.end.y - 18:
				continue
			var lit := rr.randf() < 0.12
			var wc := Color("ffe2a0") if lit else (Color("5d8fae") if tower else Color("3b5566"))
			top.draw_rect(Rect2(wp, Vector2(gw * 0.6, 10)), wc)
			top.draw_rect(Rect2(wp, Vector2(gw * 0.6, 3)), Color(1, 1, 1, 0.3))
			if lit:
				lights.append({"p": wp + Vector2(gw * 0.3, 8), "r": 40.0, "c": Color("ffd98a")})
	# Rez-de-chaussée : vitrine, auvent rayé, enseigne.
	if b.sign != "" or b.awning >= 0:
		var shop := Rect2(Vector2(r.position.x + 6, r.end.y - 18), Vector2(r.size.x - 12, 16))
		top.draw_rect(shop, Color("2a3a48"))
		top.draw_rect(Rect2(shop.position, Vector2(shop.size.x, 4)), Color(1, 1, 1, 0.25))
		if b.awning >= 0:
			var ac := Color(AWNING_COLS[b.awning % AWNING_COLS.size()])
			var aw := Rect2(Vector2(r.position.x + 4, r.end.y - 4), Vector2(r.size.x - 8, 12))
			var k := 0
			var sx := aw.position.x
			while sx < aw.end.x:
				top.draw_rect(Rect2(sx, aw.position.y, minf(12.0, aw.end.x - sx), aw.size.y), ac if k % 2 == 0 else Color.WHITE)
				sx += 12
				k += 1
			top.draw_rect(Rect2(aw.position + Vector2(0, aw.size.y), Vector2(aw.size.x, 3)), Color(0, 0, 0, 0.2))
		if b.sign != "":
			var sw := minf(r.size.x - 20, 14.0 + b.sign.length() * 10.0)
			var sp := Vector2(r.get_center().x - sw / 2, r.end.y - h + 4 if h < 40 else r.end.y - 40)
			top.draw_rect(Rect2(sp, Vector2(sw, 18)), b.sign_col)
			top.draw_rect(Rect2(sp, Vector2(sw, 18)), Color(1, 1, 1, 0.5), false, 1.5)
			top.draw_string(ThemeDB.fallback_font, sp + Vector2(0, 14), b.sign, HORIZONTAL_ALIGNMENT_CENTER, sw, 13, Color.WHITE)
			lights.append({"p": sp + Vector2(sw / 2, 10), "r": 60.0, "c": b.sign_col.lightened(0.3)})
	# Toit.
	var roof := Rect2(r.position - Vector2(0, h), r.size)
	top.draw_texture_rect(_t(b.roof), roof, true)
	var pitched: bool = b.roof in ["roof_red", "roof_brown", "roof_slate"]
	if pitched:
		if roof.size.x >= roof.size.y:
			top.draw_rect(Rect2(roof.position + Vector2(0, roof.size.y * 0.5), Vector2(roof.size.x, roof.size.y * 0.5)), Color(0.12, 0.05, 0.15, 0.2))
			top.draw_line(roof.position + Vector2(4, roof.size.y * 0.5), roof.position + Vector2(roof.size.x - 4, roof.size.y * 0.5), Color(1, 0.95, 0.85, 0.5), 3.0)
		else:
			top.draw_rect(Rect2(roof.position + Vector2(roof.size.x * 0.5, 0), Vector2(roof.size.x * 0.5, roof.size.y)), Color(0.12, 0.05, 0.15, 0.2))
			top.draw_line(roof.position + Vector2(roof.size.x * 0.5, 4), roof.position + Vector2(roof.size.x * 0.5, roof.size.y - 4), Color(1, 0.95, 0.85, 0.5), 3.0)
		var chp := roof.position + Vector2(rr.randf_range(0.2, 0.7) * roof.size.x, rr.randf_range(0.12, 0.3) * roof.size.y)
		top.draw_rect(Rect2(chp + Vector2(3, 3), Vector2(16, 16)), Color(0, 0, 0, 0.3))
		top.draw_rect(Rect2(chp, Vector2(16, 16)), Color("b0705a"))
		top.draw_rect(Rect2(chp + Vector2(3, 3), Vector2(10, 10)), Color("4a3a36"))
	else:
		# Acrotère (petit muret de toit-terrasse).
		top.draw_rect(roof, Color(facade.darkened(0.25), 1.0), false, 6.0)
		top.draw_rect(roof.grow(-3), Color(1, 1, 1, 0.25), false, 1.5)
		if b.get("helipad", false):
			var hp: Texture2D = _t("helipad")
			var hs := minf(roof.size.x, roof.size.y) * 0.7
			top.draw_texture_rect(hp, Rect2(roof.get_center() - Vector2(hs, hs) / 2, Vector2(hs, hs)), false)
		elif b.roof != "roof_glass" and b.roof != "roof_shed":
			var props := ["roof_ac", "roof_ac", "roof_tank", "roof_solar", "roof_skylight"]
			for k in rr.randi_range(1, 4):
				var pt: Texture2D = _t(props[rr.randi() % props.size()])
				var ps := pt.get_size() * 0.5
				if roof.size.x < ps.x + 24 or roof.size.y < ps.y + 24:
					continue
				var pp := roof.position + Vector2(rr.randf_range(12, roof.size.x - ps.x - 12), rr.randf_range(12, roof.size.y - ps.y - 12))
				top.draw_texture_rect(pt, Rect2(pp, ps), false)
	top.draw_rect(Rect2(roof.position, Vector2(roof.size.x, 3)), Color(1, 0.98, 0.9, 0.4))
	top.draw_rect(Rect2(roof.position, Vector2(3, roof.size.y)), Color(1, 0.98, 0.9, 0.3))
	top.draw_rect(Rect2(roof.position + Vector2(0, roof.size.y - 3), Vector2(roof.size.x, 3)), Color(0.05, 0.04, 0.1, 0.3))
	top.draw_rect(Rect2(roof.position + Vector2(roof.size.x - 3, 0), Vector2(3, roof.size.y)), Color(0.05, 0.04, 0.1, 0.3))
