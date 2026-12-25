class_name Murs
extends RefCounted
## Ce qui se dresse juste derrière le chemin : il reçoit les ombres et donne l'échelle.

var decor: Decor


func batir(monde: int, d: Decor) -> void:
	decor = d
	match monde:
		0:
			_montagne()
			_accessoires()
		1: _recif()
		2: _foret()
		3: _ville()
		4: _volcan()


func _profil_montagne(y: float) -> Vector2:
	# bords gauche et droit de la montagne derrière le chemin
	# une arche s'ouvre sur le ciel au-dessus de la plage
	var g := lerpf(-15.0, -10.5, clampf(y / 66.0, 0, 1)) + sin(y * 0.31) * 0.9
	g = lerpf(13.5 - y * 0.12 + sin(y * 0.9) * 0.6, g, smoothstep(15.0, 25.0, y))
	var d := 0.0
	if y < 34.0:
		d = 30.0 + sin(y * 0.4) * 0.8
	elif y < 52.0:
		d = lerpf(30.0, 17.0, (y - 34.0) / 18.0) + sin(y * 0.7) * 0.9
	else:
		d = lerpf(17.0, 8.0, clampf((y - 52.0) / 13.0, 0, 1)) + sin(y * 0.9) * 0.5
	return Vector2(g, d)


func _montagne() -> void:
	var m := Maille.new(77)
	var ny := 48
	var nx := 26
	var hmax := 66.0
	var pts := []
	for j in ny + 1:
		var y := -1.0 + hmax * j / ny
		var b := _profil_montagne(y)
		var l := []
		for i in nx + 1:
			var u := float(i) / nx
			var x := lerpf(b.x, b.y, u)
			var bord := pow(absf(u * 2.0 - 1.0), 5.0)
			var z := -3.6 - bord * 9.0 - m.alea.randf() * 1.5 - 1.1 * sin(x * 0.55 + y * 0.2) - 0.7 * sin(y * 0.8)
			l.append(Vector3(x + m.alea.randf_range(-0.4, 0.4), y + m.alea.randf_range(-0.35, 0.35), minf(z, -3.0)))
		pts.append(l)
	for j in ny:
		for i in nx:
			var a: Vector3 = pts[j][i]
			var b: Vector3 = pts[j][i + 1]
			var d: Vector3 = pts[j + 1][i + 1]
			var e: Vector3 = pts[j + 1][i]
			for t in [[a, b, d], [a, d, e]]:
				var g: Vector3 = (t[0] + t[1] + t[2]) / 3.0
				var s := decor.habits._strates(g.y + sin(g.x * 0.3) * 1.5)
				var cc: Color = m._strate(s, Vector2(g.x, g.y), 2.1)
				m.tri(t[0], t[1], t[2], m.varie(cc.lerp(Color("c6a6c0"), 0.64), 0.02), Vector3.BACK)
	# sommet de la montagne
	for i in nx:
		var a: Vector3 = pts[ny][i]
		var b: Vector3 = pts[ny][i + 1]
		m.quad(a, b, b + Vector3(0, 0.8, -14), a + Vector3(0, 0.8, -14), m.varie(Color("cfdce6"), 0.03), Vector3.UP)
	decor.poser(m)
	# pic glacé derrière les glaces
	var k := Maille.new(5)
	for q in [[9.0, 64.0, -13.0, 9.0, 24.0], [1.0, 64.0, -16.0, 8.0, 19.0], [16.0, 60.0, -18.0, 8.0, 22.0], [-6.0, 63.0, -15.0, 6.0, 12.0]]:
		decor.ambiance.fond.pic(k, Vector3(q[0], q[1], q[2]), q[3], q[4], [Color("a3a3d6"), Color("b2b0de"), Color("9897cf")], Color("e4e2f8"), 14, 9)
	decor.poser(k)


func _accessoires() -> void:
	var a := Maille.new(8)
	var cols := [Color("ffd166"), Color("ff8f6b"), Color("7fd1c0"), Color("ff9fb0")]
	for g in [[Vector3(15.8, 11.0, -1.6), Vector3(23.0, 11.6, -1.9), 9], [Vector3(-8.0, 27.0, -2.0), Vector3(1.8, 25.6, -1.6), 11], [Vector3(-7.4, 43.0, -2.2), Vector3(6.4, 43.4, -2.0), 13], [Vector3(-6.2, 63.6, -2.0), Vector3(-2.4, 66.0, -1.9), 6]]:
		var q: Vector3 = g[0]
		for i in g[2]:
			var u: float = (i + 1.0) / g[2]
			var q2: Vector3 = g[0].lerp(g[1], u) - Vector3(0, sin(u * PI) * 1.1, 0)
			a.cylindre(q, q2, 0.02, 0.02, Color("6b4a4a"), 4)
			var cc: Color = cols[i % 4]
			a.sphere(q2 - Vector3(0, 0.16, 0), Vector3(0.13, 0.16, 0.13), Color(cc.r, cc.g, cc.b, 0.25), 8, 6)
			q = q2
	decor.poser(a)
	# pancarte : par là, la Lune
	var w := Maille.new(14)
	w.cylindre(Vector3(2.0, -0.2, -1.5), Vector3(1.95, 1.75, -1.5), 0.07, 0.06, Habits.BOIS[3], 7)
	w.extrude(PackedVector2Array([Vector2(1.2, 1.15), Vector2(2.6, 1.2), Vector2(3.0, 1.52), Vector2(2.6, 1.85), Vector2(1.2, 1.8)]), -1.35, -1.47, Habits.BOIS[2], Color(0, 0, 0, 0), 0.03)
	for i in 14:
		var t := deg_to_rad(120.0 + i * 200.0 / 13.0)
		var ep := 0.05 * sin(PI * (i + 0.5) / 14.0) + 0.012
		w.sphere(Vector3(1.95 + cos(t) * 0.2, 1.5 + sin(t) * 0.2, -1.33), Vector3(ep, ep, 0.02), Color(1.0, 0.97, 0.85, 0.7), 8, 5)
	decor.poser(w, null, true)
	# faisceau du phare
	var f := Maille.new(9)
	for s in [-1.0, 1.0]:
		for k in 3:
			f.voile(Vector3(s * 11.0, 0.1 * k, k * 0.2), 22.0, 2.2 + k * 1.6, 0.0, Color(1.0, 0.86, 0.5, 0.22))
	var fi := decor.poser(f, decor.ambiance.lueur())
	fi.position = Vector3(0, 65.4, -2.6)
	decor.animes.append([fi, func(q: Node3D, t: float): q.rotation.y = t * 0.45])


## Grande colonne irrégulière : tronc, pilier de corail ou de roche. col(u, angle, y) donne sa couleur.
func colonne(m: Maille, x: float, z: float, y0: float, y1: float, r: float, cotes: int, pas: float, rugueux: float, penche: float, col: Callable) -> void:
	var ny := int((y1 - y0) / pas)
	var bruit := []
	for i in cotes:
		bruit.append(m.alea.randf_range(-1, 1))
	var g := []
	for j in ny + 1:
		var u := float(j) / ny
		var l := []
		for i in cotes:
			var a := PI * i / (cotes - 1.0)
			var rr: float = r * (1.0 + 0.45 * pow(1.0 - u, 6.0)) * (1.0 + rugueux * (0.6 * bruit[i] + 0.4 * m.alea.randf_range(-1, 1)))
			l.append(Vector3(x + penche * sin(u * 5.0 + x) - cos(a) * rr, y0 + (y1 - y0) * u + m.alea.randf_range(-0.2, 0.2) * pas, z + sin(a) * rr * 0.75))
		g.append(l)
	for j in ny:
		for i in cotes - 1:
			var a := PI * (i + 0.5) / (cotes - 1.0)
			var y: float = y0 + (y1 - y0) * (j + 0.5) / ny
			var d := Vector3(-cos(a), 0, sin(a))
			m.tri(g[j][i], g[j][i + 1], g[j + 1][i + 1], m.varie(col.call(i, y), 0.025), d)
			m.tri(g[j][i], g[j + 1][i + 1], g[j + 1][i], m.varie(col.call(i, y), 0.025), d)


# ---------- le Grand Récif ----------

func _recif() -> void:
	var m := Maille.new(61)
	var teintes := [Color("6a94ac"), Color("7490b4"), Color("649ca8"), Color("7c98b0")]
	var col := func(i: int, y: float) -> Color:
		return teintes[posmod(int(y * 0.45 + sin(i * 0.9) * 1.6), 4)].lerp(Color("70b8b0"), clampf(y / 110.0, 0, 1))
	for q in [[-9.5, -6.5, 74.0, 3.4], [21.5, -6.0, 70.0, 3.6], [3.0, -9.0, 31.0, 2.6], [15.0, -9.5, 52.0, 2.4], [-1.5, -8.5, 60.0, 2.0]]:
		colonne(m, q[0], q[1], -3.0, q[2], q[3], 15, 1.5, 0.22, 0.9, col)
		# coraux et anémones accrochés au pilier
		for i in int(q[2] * 0.9):
			var a := m.alea.randf_range(0.5, 2.6)
			var y := m.alea.randf_range(0.5, q[2] - 1.0)
			var o := Vector3(q[0] + 0.9 * sin((y + 3.0) / (q[2] + 3.0) * 5.0 + q[0]) - cos(a) * q[3], y, q[1] + sin(a) * q[3] * 0.72)
			var c: Color = HabitsMondes.CORAUX[m.alea.randi() % 4]
			match i % 4:
				0: HabitsMondes.branchu(m, o, m.alea.randf_range(0.6, 1.5), c, 4)
				1:
					# éventail
					m.souple(o.y, 0.04, func():
						for k in 7:
							var b := deg_to_rad(35.0 + k * 18.0)
							var d := Vector3(cos(b), sin(b), 0.15) * m.alea.randf_range(0.8, 1.3)
							m.cylindre(o, o + d, 0.05, 0.015, c, 5)
							m.sphere(o + d * 0.7, Vector3(0.20, 0.20, 0.03), c.lightened(0.12), 7, 4))
				2: m.sphere(o, Vector3(0.7, 0.32, 0.55) * m.alea.randf_range(0.6, 1.3), c.lerp(Color("70a8b8"), 0.3), 10, 6, false)
				_:
					for k in 5:
						HabitsMondes.herbe(m, o + Vector3(k * 0.12, 0, 0.1), m.alea.randf_range(0.6, 1.8), 0.05, m.varie(Color("4fb08c"), 0.07))
	decor.poser(m)
	# le galion couché contre les piliers
	var g := Maille.new(62)
	for i in 13:
		var y := 35.0 + i * 1.05
		var c := g.varie(Color("a08478") if i % 2 else Color("b49684"), 0.03)
		var u := i / 12.0
		var x0 := lerpf(1.0, -2.6, u) + sin(i * 1.3) * 0.4
		var x1 := lerpf(13.0, 17.4, u) + cos(i * 1.9) * 0.6
		if i in [5, 6]:
			g.boite(Transform3D(Basis(), Vector3((x0 + 5.2) * 0.5, y, -4.6 - 0.12 * i)), Vector3(5.2 - x0, 0.98, 0.5), c)
			g.boite(Transform3D(Basis(), Vector3((x1 + 8.4) * 0.5, y, -4.6 - 0.12 * i)), Vector3(x1 - 8.4, 0.98, 0.5), c)
		else:
			g.boite(Transform3D(Basis(), Vector3((x0 + x1) * 0.5, y, -4.6 - 0.12 * i)), Vector3(x1 - x0, 0.98, 0.5), c)
	for i in 7:
		var x := 1.8 + i * 2.1
		g.cylindre(Vector3(x, 34.6, -4.2), Vector3(x + (x - 7.5) * 0.25, 48.4, -5.6), 0.22, 0.18, Color("8a6c62"), 8)
	for x in [2.6, 11.4]:
		HabitsMondes.fenetre(g, Vector3(x, 45.0, -5.0), 1.0, 1.0, x > 5.0)
	g.cylindre(Vector3(8.0, 47.0, -5.6), Vector3(4.0, 66.0, -7.0), 0.36, 0.18, Color("a4887a"), 10)
	g.cylindre(Vector3(0.4, 58.6, -6.4), Vector3(10.6, 60.2, -6.4), 0.16, 0.12, Color("a4887a"), 8)
	for i in 9:
		var x := 0.8 + i * 1.05
		var h := 3.4 + sin(i * 2.1) * 1.4
		g.souple(58.8 + i * 0.16, 0.05, func():
			g.quad(Vector3(x, 58.6 + i * 0.16, -6.3), Vector3(x + 1.0, 58.76 + i * 0.16, -6.3), Vector3(x + 0.9, 58.7 - h, -5.9), Vector3(x + 0.1, 58.6 - h - 0.4, -5.9), g.varie(Color("c8ccc4"), 0.03), Vector3.BACK))
	decor.poser(g)


# ---------- la forêt des champignons ----------

func _foret() -> void:
	var m := Maille.new(71)
	var ecorces := [Color("94705c"), Color("8a6856"), Color("9e7a62")]
	for q in [[-8.6, -4.8, 92.0, 2.7], [4.6, -6.6, 92.0, 2.4], [20.0, -5.0, 78.0, 2.9], [12.6, -9.0, 88.0, 2.0]]:
		var x: float = q[0]
		colonne(m, x, q[1], -2.0, q[2], q[3], 27, 1.3, 0.09, 0.7, func(i: int, y: float) -> Color:
			var c: Color = ecorces[i % 3]
			return c.lerp(Color("7ca858"), 0.75) if i < 9 + int(3.0 * sin(y * 0.3 + x)) and int(y * 0.7 + i) % 4 != 0 else c)
		# consoles, lianes, feuillage
		for i in int(q[2] * 0.62):
			var a := m.alea.randf_range(0.3, 2.8)
			var y := m.alea.randf_range(1.0, q[2] - 2.0)
			var o := Vector3(x + 0.7 * sin((y + 2.0) / (q[2] + 2.0) * 5.0 + x) - cos(a) * q[3], y, q[1] + sin(a) * q[3] * 0.73)
			match i % 3:
				0:
					var c: Color = [Color(1.0, 0.72, 0.42, 0.75), Color(0.52, 0.96, 0.86, 0.45), Color(1.0, 0.55, 0.45, 0.85)][m.alea.randi() % 3]
					for k in 3:
						m.sphere(o + Vector3(k * 0.45 - 0.4, k * 0.4, 0.15), Vector3(0.55, 0.13, 0.45) * (1.2 - k * 0.22), c, 13, 6)
				1:
					m.souple(o.y, 0.035, func():
						var h := m.alea.randf_range(2.0, 6.0)
						var p := o + Vector3(0, 0, 0.2)
						for k in 7:
							var p2 := p + Vector3(sin(k * 1.4) * 0.1, -h / 7.0, 0)
							m.cylindre(p, p2, 0.03, 0.03, Color("6c9450"), 4)
							for s in [-1.0, 1.0]:
								m.tri(p2, p2 + Vector3(s * 0.30, 0.10, 0.05), p2 + Vector3(s * 0.20, -0.16, 0.05), m.varie(Color("90c864"), 0.05), Vector3.BACK)
							p = p2)
				_:
					if y > 22.0:
						m.souple(o.y - 1.0, 0.012, func(): HabitsMondes.feuillage(m, o + Vector3(0, 0, 0.2), Vector3(m.alea.randf_range(1.0, 2.0), 0.8, 0.9), m.varie(Color("5ca464"), 0.06), 60, 0.42))
	decor.poser(m)
	_lucioles()


## Lueurs qui flottent près des troncs.
func _lucioles() -> void:
	var m := Maille.new(4)
	for i in 70:
		var o := Vector3(m.alea.randf_range(-8, 20), m.alea.randf_range(1, 52), m.alea.randf_range(-3.2, -1.6))
		m.voile(o, 0.55, 0.55, 0.0, Color(1.0, 0.92, 0.45, 0.8) if i % 3 else Color(0.5, 1.0, 0.85, 0.7))
	var ml := decor.ambiance.lueur({"rond": 1.0})
	var n := decor.poser(m, ml)
	decor.animes.append([n, func(q: Node3D, t: float):
		q.position = Vector3(sin(t * 0.5) * 0.4, sin(t * 0.8) * 0.3, 0)
		ml.set_shader_parameter("force", 0.75 + 0.35 * sin(t * 2.2))])


# ---------- la ville-horloge ----------

func _ville() -> void:
	var m := Maille.new(81)
	var briques := Color("b8a0a4")
	# la tour, du pavé au beffroi
	m.boite(Transform3D(Basis(), Vector3(5.0, 41.0, -6.4)), Vector3(17.0, 88.0, 5.0), briques)
	for i in 760:
		var x := m.alea.randf_range(-3.2, 13.2)
		var y := floorf(m.alea.randf_range(0, 283)) * 0.30
		if Vector2(x - 7.4, y - 59.4).length() > 7.6:
			m.boite(Transform3D(Basis(), Vector3(x, y, -3.88)), Vector3(0.6, 0.25, 0.10), m.varie(briques.lightened(0.10 * m.alea.randf()), 0.03))
	for s in [-1.0, 1.0]:
		for i in 44:
			m.boite(Transform3D(Basis(), Vector3(5.0 + s * 8.4, i * 2.0 + 0.5, -3.9)), Vector3(1.0 if i % 2 else 1.4, 0.96, 0.5), m.varie(Color("c0a8b8"), 0.02))
	for y in [15.2, 33.4, 52.4, 68.2, 84.6]:
		m.boite(Transform3D(Basis(), Vector3(5.0, y, -3.7)), Vector3(18.0, 0.5, 0.9), Color("c8b0bc"))
		m.boite(Transform3D(Basis(), Vector3(5.0, y + 0.36, -3.6)), Vector3(18.4, 0.22, 1.2), Color("dcc8c8"))
	for y in [5.0, 10.0, 20.0, 25.5, 38.5, 43.5, 48.0, 72.5, 77.5]:
		for x in [-1.4, 3.0, 7.4, 11.6]:
			if m.alea.randf() < 0.8:
				HabitsMondes.fenetre(m, Vector3(x, y, -3.86), 1.1, 1.9, m.alea.randf() < 0.65)
	# maisons de chaque côté
	for q in [[-11.0, 19.0, Color("6c5c90")], [19.6, 24.0, Color("946c88")]]:
		m.boite(Transform3D(Basis(), Vector3(q[0], q[1] * 0.5 - 1.0, -7.2)), Vector3(10.0, q[1] + 2.0, 5.0), q[2])
		var a := [Vector3(q[0] - 5.6, q[1], -4.2), Vector3(q[0] + 5.6, q[1], -4.2), Vector3(q[0] + 3.4, q[1] + 4.6, -7.0), Vector3(q[0] - 3.4, q[1] + 4.6, -7.0)]
		m.quad(a[0], a[1], a[2], a[3], Color("5c5090"), Vector3(0, 0.6, 1))
		for y in 5:
			for x in 3:
				HabitsMondes.fenetre(m, Vector3(q[0] - 3.0 + x * 3.0, 3.0 + y * 3.8, -4.66), 1.2, 1.7, m.alea.randf() < 0.6)
	# tuyaux
	for q in [[-2.6, 14.0, 52.0], [12.6, 2.0, 33.0], [12.9, 69.0, 84.0]]:
		m.cylindre(Vector3(q[0], q[1], -3.5), Vector3(q[0], q[2], -3.5), 0.16, 0.16, HabitsMondes.CUIVRE, 10)
		for k in int((q[2] - q[1]) / 3.0):
			m.cylindre(Vector3(q[0], q[1] + k * 3.0, -3.5), Vector3(q[0], q[1] + k * 3.0 + 0.22, -3.5), 0.23, 0.23, HabitsMondes.LAITON, 10)
	# flèche
	m.cylindre(Vector3(5.0, 84.0, -17.0), Vector3(5.0, 104.0, -17.0), 11.0, 0.0, Color("7c78ac"), 8)
	decor.poser(m)
	# le grand cadran
	var c := Maille.new(82)
	var t := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(7.4, 59.4, -3.9))
	c.tour(t, [Vector2(6.6, 0.30), Vector2(0, 0.30)], Color(0.96, 0.88, 0.72, 0.93), 64, false)
	c.tour(t, [Vector2(7.4, 0.0), Vector2(7.2, 0.62), Vector2(6.6, 0.62), Vector2(6.5, 0.28)], HabitsMondes.LAITON, 64)
	for i in 60:
		var a := TAU * i / 60.0
		var grand := i % 5 == 0
		c.boite(Transform3D(Basis(Vector3.BACK, a), Vector3(7.4, 59.4, -3.54) + Vector3(cos(a), sin(a), 0) * (5.7 if grand else 6.15)), Vector3(1.0 if grand else 0.3, 0.26 if grand else 0.08, 0.06), Color("3c3868"))
	decor.poser(c)
	for q in [[4.2, 0.34, 0.0145, 0.0], [5.4, 0.22, 0.10, 1.2]]:
		var a := Maille.new(1)
		a.extrude(PackedVector2Array([Vector2(-0.9, -q[1] * 0.5), Vector2(q[0] * 0.8, -q[1]), Vector2(q[0], 0), Vector2(q[0] * 0.8, q[1]), Vector2(-0.9, q[1] * 0.5)]), 0.06, -0.06, Color("3c3868"), Color(0, 0, 0, 0), 0.03)
		var n := decor.poser(a, null, true)
		n.position = Vector3(7.4, 59.4, -3.4 + q[3] * 0.08)
		decor.animes.append([n, func(e: Node3D, tps: float): e.rotation.z = PI * 0.5 + q[3] - tps * q[2]])
	# rouages qui tournent dans des niches
	for q in [[1.5, 29.5, 2.1, 0.4], [4.6, 27.8, 1.3, -0.65], [8.5, 23.0, 1.9, -0.35], [10.2, 36.0, 1.8, 0.45], [7.4, 38.0, 1.2, -0.68], [9.8, 74.6, 1.7, 0.4], [7.2, 73.2, 1.1, -0.62]]:
		var r := Maille.new(3)
		Fond.roue(r, q[2], Color("8c6c70"), 0.4, int(q[2] * 10.0))
		var n := decor.poser(r, decor.mat_metal)
		n.position = Vector3(q[0], q[1], -3.45)
		decor.animes.append([n, func(e: Node3D, tps: float): e.rotation.z = tps * q[3]])
	# halos des réverbères et du cadran
	var h := Maille.new(2)
	for x in [-9.0, 14.5, 21.5]:
		h.voile(Vector3(x, 4.25, -1.9), 4.4, 4.4, 0.0, Color(1.0, 0.70, 0.34, 0.65))
	h.voile(Vector3(7.4, 59.4, -3.2), 21.0, 21.0, 0.0, Color(1.0, 0.72, 0.40, 0.28))
	decor.poser(h, decor.ambiance.lueur({"rond": 1.0}))


# ---------- le volcan qui ronfle ----------

func _volcan() -> void:
	var m := Maille.new(91)
	var c := Color("a48c9c")
	# orgues de basalte de chaque côté, plus bas au centre pour laisser voir les coulées
	for j in 3:
		for i in 34:
			var x := -14.0 + i * 1.18 + (0.59 if j % 2 else 0.0)
			var z := -3.8 - j * 1.4
			var bord := clampf(absf(x - 5.5) / 13.0, 0.0, 1.0)
			var h := lerpf(3.0, 66.0, pow(bord, 1.7)) + m.alea.randf_range(-3, 5) + j * 3.5
			HabitsMondes.hexa(m, Vector3(x, h, z), 0.70, h + 4.0, m.varie(c.lerp(Color("7c4a50"), j * 0.2), 0.035))
	# le cône : deux flancs qui montent jusqu'au cratère
	var strates := [Color("846c80"), Color("786274"), Color("90788a")]
	for q in [[-9.5, -6.8, 90.0, 4.4], [21.0, -6.6, 90.0, 4.6]]:
		colonne(m, q[0], q[1], -3.0, q[2], q[3], 15, 1.8, 0.20, 1.2, func(i: int, y: float) -> Color:
			if (i * 7 + int(y * 0.55)) % 23 == 0:
				return Color(1.0, 0.42, 0.10, 0.1)
			return strates[posmod(int(y * 0.5 + sin(i * 1.3)), 3)])
	# rebord du cratère derrière l'arrivée
	for i in 26:
		var x := -8.0 + i * 1.0
		var h := 85.0 + absf(x - 4.6) * 0.55 + m.alea.randf_range(-0.8, 1.2)
		HabitsMondes.hexa(m, Vector3(x, h, -6.4), 0.66, 11.0, m.varie(c, 0.04))
	decor.poser(m)
	# rideaux de lave entre les orgues
	var ml := ShaderMaterial.new()
	ml.shader = load("res://shaders/lave.gdshader")
	ml.set_shader_parameter("grain", decor.ambiance.grain)
	ml.set_shader_parameter("coule", Vector2(0.004, 0.045))
	ml.set_shader_parameter("vagues", 0.3)
	ml.set_shader_parameter("eclat", 0.45)
	var l := Maille.new(5)
	for q in [[-3.4, 26.0, -8.6, 1.5], [14.8, 40.0, -8.8, 1.7], [5.4, 84.0, -9.6, 1.5]]:
		for k in 56:
			var y: float = q[1] - k * 1.7
			if y < -3.0:
				break
			var w: float = q[3] * (0.8 + 0.25 * sin(k * 1.7))
			var w2: float = q[3] * (0.8 + 0.25 * sin((k + 1) * 1.7))
			l.quad(Vector3(q[0] - w, y, q[2]), Vector3(q[0] + w, y, q[2]), Vector3(q[0] + w2, y - 1.7, q[2]), Vector3(q[0] - w2, y - 1.7, q[2]), Color.WHITE, Vector3.BACK)
	decor.poser(l, ml)
	var h := Maille.new(2)
	for q in [[-3.4, 14.0, 26.0], [14.8, 27.0, 28.0], [5.4, 71.0, 28.0]]:
		h.voile(Vector3(q[0], q[1], -7.6), 12.0, q[2] + 8.0, 0.0, Color(1.0, 0.36, 0.10, 0.45))
	decor.poser(h, decor.ambiance.lueur({"voile": 0.3, "defile": Vector2(0, -0.05), "maille": Vector2(0.3, 0.1)}))
