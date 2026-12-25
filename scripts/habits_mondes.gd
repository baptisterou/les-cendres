class_name HabitsMondes
extends Habits
## Habillage des pièces du récif, de la forêt, de la ville-horloge et du volcan.

const CORAUX := [Color("ff7d8c"), Color("ff9d58"), Color("a87ce4"), Color("ffcf5c")]
const LAITON := Color("d9a648")
const CUIVRE := Color("c4744c")


## Un sol vallonné, du chemin jusqu'au loin.
func _plaine(m: Maille, p: Dictionary, col: Color, var_ := 0.025) -> void:
	var nx := 60
	var nz := 22
	var g := []
	for i in nx + 1:
		var l := []
		for j in nz + 1:
			var x := -44.0 + 98.0 * i / nx
			var z := 7.0 - 40.0 * pow(float(j) / nz, 1.6)
			var y := 0.0
			y = _haut(p.pts, clampf(x, -14.9, 24.9))
			var loin := clampf((absf(z) - 1.6) / 6.0, 0.0, 1.0)
			y += loin * (sin(x * 0.27 + z * 0.35) * 0.6 + sin(x * 0.13 - z * 0.21) * 0.8 - 0.7) - 0.04
			if z > 0.6:
				y -= (z - 0.6) * 0.14
			l.append(Vector3(x, y, z))
		g.append(l)
	for i in nx:
		for j in nz:
			m.tri(g[i][j], g[i + 1][j], g[i + 1][j + 1], m.varie(col, var_), Vector3.UP)
			m.tri(g[i][j], g[i + 1][j + 1], g[i][j + 1], m.varie(col, var_), Vector3.UP)
	m.quad(Vector3(-44, -1.0, 7), Vector3(54, -1.0, 7), Vector3(54, -30, 9), Vector3(-44, -30, 9), col.darkened(0.2), Vector3.BACK)


## Brins, herbes et varechs : ils se balancent.
static func herbe(m: Maille, o: Vector3, h: float, w: float, c: Color, penche := 0.3) -> void:
	var d := Vector3(m.alea.randf_range(-penche, penche), 1.0, m.alea.randf_range(-penche, penche) * 0.6) * h
	m.souple(o.y, 0.10, func():
		var mi := o + d * 0.55 + Vector3(0, h * 0.06, 0)
		m.quad(o + Vector3(-w, 0, 0), o + Vector3(w, 0, 0), mi + Vector3(w * 0.7, 0, 0), mi + Vector3(-w * 0.7, 0, 0), c.darkened(0.10), Vector3.BACK)
		m.tri(mi + Vector3(-w * 0.7, 0, 0), mi + Vector3(w * 0.7, 0, 0), o + d, c, Vector3.BACK))


## Bouquet de feuilles autour d'une boule.
static func feuillage(m: Maille, o: Vector3, r: Vector3, c: Color, n: int, l := 0.34) -> void:
	m.sphere(o, r * 0.86, c.darkened(0.10), 12, 8)
	for i in n:
		var d := Vector3(m.alea.randfn(), m.alea.randfn() + 0.25, m.alea.randfn() + 0.35).normalized()
		var p := o + d * r
		var t := d.cross(Vector3(m.alea.randf_range(-1, 1), 1, 0.2)).normalized()
		var b := t.cross(d).normalized()
		var k := l * m.alea.randf_range(0.7, 1.3)
		var cc := m.varie(c.lightened(0.16 * maxf(d.y, 0.0)), 0.05)
		var bout := p + (d * 0.45 + b * 0.9) * k
		m.tri(p - t * k * 0.42, p + t * k * 0.42, bout, cc, d)


## Corail branchu.
static func branchu(m: Maille, o: Vector3, h: float, c: Color, n := 5) -> void:
	for i in n:
		var a := TAU * i / n + m.alea.randf()
		var q := o
		var d := Vector3(cos(a) * 0.45, 1.0, sin(a) * 0.35)
		var r := h * 0.10
		for k in 3:
			var q2 := q + d * h * 0.33
			m.cylindre(q, q2, r, r * 0.72, m.varie(c.lightened(0.10 * k), 0.03), 6)
			q = q2
			r *= 0.72
			d = Vector3(d.x + m.alea.randf_range(-0.4, 0.4), 1.0, d.z)
		m.sphere(q, r * 1.5, Color(c.lightened(0.45), 0.72), 7, 5)


# ---------- le Grand Récif ----------

func _h_fond(m: Maille, p: Dictionary) -> void:
	_plaine(m, p, Color("d8d2a4"))
	for i in 70:
		var x := m.alea.randf_range(-14, 24)
		var z := m.alea.randf_range(-8.0, -1.5) if i % 4 else m.alea.randf_range(0.9, 2.6)
		var o := Vector3(x, -0.1 if z > 0 else 0.0, z)
		match i % 5:
			0: branchu(m, o, m.alea.randf_range(0.5, 1.3), CORAUX[i % 4])
			1: _etoile(m, o + Vector3(0, 0.08, 0), 0.24, m.varie(Color("ff8a5c"), 0.06))
			2: m.sphere(o, Vector3(0.4, 0.26, 0.34) * m.alea.randf_range(0.6, 1.5), m.varie(Color("7a9ca4"), 0.05), 9, 5, false)
			_:
				for k in 6:
					herbe(m, o + Vector3(k * 0.10, 0, 0), m.alea.randf_range(0.6, 2.2), 0.05, m.varie(Color("4fb487"), 0.07))


func _h_recif(m: Maille, p: Dictionary) -> void:
	m.roche(p.pts, ZAV, ZAR, [Color("6c8ca4"), Color("5c7c98"), Color("7c98a8")], Color("8cc4a0"))
	for i in 9:
		branchu(m, Vector3(m.alea.randf_range(4.6, 7.0), 1.5, m.alea.randf_range(-1.7, -0.8)), m.alea.randf_range(0.4, 0.9), CORAUX[i % 4])


func _h_corail(m: Maille, p: Dictionary) -> void:
	var c: Color = CORAUX[p.teinte]
	var l: float = p.taille.x
	var r := _rep(p)
	m.roche(p.pts, ZAV, ZAR, [c.lerp(Color("9c94b8"), 0.35), c.lerp(Color("8ca4b8"), 0.25)], c.lightened(0.12), 0.5)
	# dessous : la roche s'effile
	for i in 7:
		var x := (i - 3.0) / 3.4 * l * 0.5
		var h := (1.0 - absf(i - 3.0) / 4.0) * m.alea.randf_range(0.7, 1.5)
		var o := r * Vector3(x, -p.taille.y * 0.5 + 0.1, -0.75)
		m.cylindre(o - Vector3(0, h, 0.2), o, 0.05, l * 0.13, m.varie(c.lerp(Color("7494b0"), 0.6), 0.03), 8)
	# jardin derrière le passage, frange devant
	for i in int(l * 3.0):
		var o := r * Vector3(m.alea.randf_range(-0.48, 0.48) * l, p.taille.y * 0.5 - 0.05, m.alea.randf_range(-1.75, -0.75))
		var k := i % 4
		if k == 0:
			branchu(m, o, m.alea.randf_range(0.45, 1.0), CORAUX[(p.teinte + 1 + i / 4) % 4], 4)
		elif k == 1:
			# éponge tubulaire
			var h := m.alea.randf_range(0.3, 0.8)
			m.cylindre(o, o + Vector3(0, h, 0), 0.09, 0.14, c.lightened(0.18), 9)
			m.cylindre(o + Vector3(0, h, 0), o + Vector3(0, h + 0.01, 0), 0.09, 0.09, c.darkened(0.5), 9)
		else:
			for j in 4:
				herbe(m, o + Vector3(j * 0.07, 0, 0), m.alea.randf_range(0.4, 1.2), 0.035, m.varie(Color("56c094"), 0.08))
	for i in int(l * 5.0):
		var o := r * Vector3(m.alea.randf_range(-0.5, 0.5) * l, -p.taille.y * 0.5 + m.alea.randf_range(0.0, 0.35), ZAV)
		m.sphere(o, m.alea.randf_range(0.05, 0.13), Color(CORAUX[(p.teinte + i) % 4].lightened(0.25), 0.88), 7, 5)


func _h_epave(m: Maille, p: Dictionary) -> void:
	_planches(m, p, [Color("c49c7c"), Color("b48c70"), Color("d4ac88"), Color("a88068")])
	var r := _rep(p)
	var l: float = p.taille.x
	for i in 10:
		var o := r * Vector3(m.alea.randf_range(-0.5, 0.5) * l, -p.taille.y * 0.5, m.alea.randf_range(-1.6, 0.5))
		m.souple(o.y, 0.09, func():
			var h := m.alea.randf_range(0.4, 1.3)
			m.quad(o + Vector3(-0.05, 0, 0), o + Vector3(0.05, 0, 0), o + Vector3(0.03, -h, 0), o + Vector3(-0.02, -h, 0), m.varie(Color("4c9c7c"), 0.05), Vector3.BACK))
	for i in 5:
		m.sphere(r * Vector3(m.alea.randf_range(-0.5, 0.5) * l, m.alea.randf_range(-0.2, 0.0), ZAV + 0.06), 0.07, Color("e8dcc4"), 7, 4)
	# canon ou coffre
	if int(absf(p.centre.x) * 10.0) % 3 == 0:
		var o := r * Vector3(l * 0.22, p.taille.y * 0.5 + 0.26, -1.35)
		m.cylindre(o, o + Vector3(-1.1, 0.12, 0), 0.24, 0.17, Color("4c5668"), 12)
		m.cylindre(o + Vector3(-1.1, 0.12, 0), o + Vector3(-1.11, 0.12, 0), 0.11, 0.11, Color("1c2030"), 10)
	else:
		m.bloc(r, -l * 0.2, p.taille.y * 0.5 + 0.26, -1.35, 0.8, 0.5, 0.55, Color("a4683c"))
		m.bloc(r, -l * 0.2, p.taille.y * 0.5 + 0.56, -1.35, 0.86, 0.14, 0.6, Color("b87c48"))
		for i in 7:
			m.sphere(r * Vector3(-l * 0.2 + m.alea.randf_range(-0.3, 0.3), p.taille.y * 0.5 + 0.5, -1.02), 0.07, Color(1.0, 0.82, 0.32, 0.7), 7, 4)


func _h_tortue(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var v := Color("4f9c74")
	m.sphere(Vector3(0, -0.12, -0.55), Vector3(l * 0.47, 0.5, 1.25), Color("5c8c64"), 26, 14)
	# écailles
	for i in 26:
		var a := i * 2.39996
		var q := sqrt((i + 0.5) / 26.0) * 0.86
		var x := cos(a) * q
		var z := sin(a) * q
		var y := sqrt(maxf(0.0, 1.0 - x * x - z * z))
		m.sphere(Vector3(x * l * 0.46, -0.12 + y * 0.5, -0.55 + z * 1.22), Vector3(0.24, 0.05, 0.22), m.varie(Color("86b85c") if i % 2 else Color("a4c868"), 0.03), 7, 4, false)
	m.sphere(Vector3(0, -0.32, -0.55), Vector3(l * 0.44, 0.22, 1.1), Color("f0dca4"), 20, 8)
	# tête et nageoires
	m.sphere(Vector3(l * 0.60, 0.02, -0.4), Vector3(0.38, 0.27, 0.28), v, 14, 8)
	for s in [-1.0, 1.0]:
		m.sphere(Vector3(l * 0.70, 0.10, -0.4 + s * 0.2), 0.065, Color("1d1626"), 8, 5)
		m.sphere(Vector3(l * 0.71, 0.13, -0.4 + s * 0.23), 0.022, Color(1, 1, 1, 0.3), 6, 4)
		m.sphere(Vector3(l * 0.28, -0.32, -0.55 + s * 1.35), Vector3(0.62, 0.08, 0.34), v, 12, 6)
		m.sphere(Vector3(-l * 0.36, -0.32, -0.55 + s * 1.05), Vector3(0.34, 0.07, 0.24), v, 10, 6)


func _h_baleine(m: Maille, p: Dictionary) -> void:
	var c := Color("4a6ca4")
	# le dos que l'on foule, puis tout le corps derrière
	m.extrude(p.pts, ZAV - 0.05, ZAR, c, c.lightened(0.10), 0.3)
	m.sphere(Vector3(9.6, 69.2, -4.2), Vector3(7.6, 3.4, 3.6), c, 34, 18)
	m.sphere(Vector3(9.9, 67.9, -3.8), Vector3(6.8, 2.5, 3.3), Color("dce8f0"), 30, 14)
	for i in 9:
		m.cylindre(Vector3(5.0 + i * 0.35, 66.4 + i * 0.03, -1.0 + 0.02 * i), Vector3(10.5, 65.7 + i * 0.16, -0.9), 0.03, 0.05, Color("a4b8cc"), 5)
	# queue
	m.cylindre(Vector3(16.0, 69.8, -4.2), Vector3(19.6, 72.6, -4.6), 1.5, 0.5, c, 16)
	for s in [-1.0, 1.0]:
		m.sphere(Vector3(20.4 + s * 0.2, 73.3 + s * 0.3, -4.6 + s * 1.5), Vector3(0.8, 0.26, 1.7), c.darkened(0.06), 14, 8)
	# nageoire
	m.sphere(Vector3(8.4, 66.6, -0.4), Vector3(1.6, 0.26, 0.8), c.darkened(0.08), 16, 8)
	for i in 14:
		m.sphere(Vector3(m.alea.randf_range(4.5, 14.5), 71.0 - m.alea.randf() * 1.5, -0.6), 0.09, Color("c4d8e4"), 7, 4)
	# l'œil s'ouvre à la fin
	var o := Vector3(4.3, 68.9, -1.45)
	m.sphere(o, Vector3(0.42, 0.42, 0.24), Color(1, 1, 1, 0.9), 16, 10)
	m.sphere(o + Vector3(-0.05, 0.02, 0.16), Vector3(0.24, 0.26, 0.12), Color("1d1626"), 12, 8)
	m.sphere(o + Vector3(-0.12, 0.12, 0.26), 0.055, Color(1, 1, 1, 0.2), 8, 5)
	var k := Maille.new(3)
	k.sphere(Vector3.ZERO, Vector3(0.50, 0.50, 0.32), c.darkened(0.04), 16, 10)
	var n := decor.poser(k)
	decor.animes.append([n, func(q: Node3D, _t: float): q.position = o + Vector3(0, decor.reveil * 0.52, 0.06 - decor.reveil * 0.18)])


# ---------- la forêt des champignons ----------

func _h_sousbois(m: Maille, p: Dictionary) -> void:
	_plaine(m, p, Color("7cb464"), 0.035)
	for i in 420:
		var x := m.alea.randf_range(-15, 25)
		var z := m.alea.randf_range(-9.0, -0.9) if i % 5 else m.alea.randf_range(0.7, 2.4)
		var y := _haut(p.pts, clampf(x, -14.9, 24.9)) - (0.08 if z < 0 else 0.22)
		herbe(m, Vector3(x, y, z), m.alea.randf_range(0.25, 0.8), 0.045, m.varie(Color("8cc86c"), 0.08))
	for i in 26:
		var x := m.alea.randf_range(-14, 24)
		var z := m.alea.randf_range(-7.0, -1.6)
		_champi(m, Vector3(x, _haut(p.pts, x) - 0.05, z), m.alea.randf_range(0.25, 0.9), [Color("ff7a5c"), Color("ffc45c"), Color("7ce0d0")][i % 3])


static func _champi(m: Maille, o: Vector3, h: float, c: Color) -> void:
	m.cylindre(o, o + Vector3(0, h, 0), h * 0.16, h * 0.12, Color("fbeed4"), 9)
	var t := Transform3D(Basis(), o + Vector3(0, h * 0.85, 0))
	m.tour(t, [Vector2(h * 0.12, 0.0), Vector2(h * 0.52, -0.02), Vector2(h * 0.56, h * 0.08), Vector2(h * 0.42, h * 0.32), Vector2(h * 0.18, h * 0.44), Vector2(0, h * 0.46)], Color(c, 0.86), 16)


func _h_souche(m: Maille, p: Dictionary) -> void:
	var o := Vector3(p.centre.x, p.centre.y - p.taille.y * 0.5, -0.65)
	var h: float = p.taille.y
	var n := 26
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var ra: float = p.taille.x * 0.5 * (1.0 if i % 2 else 0.95)
		var rb: float = p.taille.x * 0.5 * (0.95 if i % 2 else 1.0)
		var pa := Vector3(cos(a), 0, sin(a))
		var pb := Vector3(cos(b), 0, sin(b))
		m.quad(o + pa * ra * 1.18, o + pb * rb * 1.18, o + pb * rb + Vector3(0, h, 0), o + pa * ra + Vector3(0, h, 0), m.varie(Color("8a5f45"), 0.04), pa + pb)
		for k in 4:
			var r0 := k / 4.0
			var r1 := (k + 1) / 4.0
			m.quad(o + pa * ra * r0 + Vector3(0, h, 0), o + pb * rb * r0 + Vector3(0, h, 0), o + pb * rb * r1 + Vector3(0, h, 0), o + pa * ra * r1 + Vector3(0, h, 0), Color("e0b884") if k % 2 else Color("cc9c68"), Vector3.UP)
	_champi(m, Vector3(p.centre.x + 1.35, 0, 0.1), 0.6, Color("ff7a5c"))


func _h_champignon(m: Maille, p: Dictionary) -> void:
	var c: Color = [Color("ff6a58"), Color("ffb648"), Color("58d0c4")][p.teinte]
	var l: float = p.taille.x * 0.5
	var h: float = p.taille.y
	var o := Vector3(p.centre.x, p.centre.y, -0.55)
	# chapeau bombé dont le dessus suit la surface de rebond
	var t := Transform3D(Basis.from_scale(Vector3(1, 1, 0.85)), o)
	m.tour(t, [Vector2(0.18, -h * 0.42), Vector2(l * 0.94, -h * 0.50), Vector2(l * 1.02, -h * 0.30), Vector2(l * 1.0, h * 0.10), Vector2(l * 0.90, h * 0.40), Vector2(l * 0.62, h * 0.56), Vector2(0, h * 0.60)], Color(c, 0.90), 36)
	for i in 30:
		var a := TAU * i / 30.0
		m.tri(o + Vector3(cos(a) * 0.2, -h * 0.44, sin(a) * 0.17), o + Vector3(cos(a) * l * 0.93, -h * 0.52, sin(a) * l * 0.79), o + Vector3(cos(a) * l * 0.5, -h * 0.72, sin(a) * l * 0.42), Color("ffe8c8"), Vector3(-sin(a), -0.3, cos(a)))
	for q in [[0.0, 0.95, 0.24], [0.62, 0.35, 0.17], [-0.60, 0.45, 0.20], [0.30, 0.72, 0.12], [-0.28, 0.20, 0.13], [0.86, 0.75, 0.10], [-0.88, 0.80, 0.11]]:
		var x: float = q[0]
		var z: float = q[1]
		var y := h * (0.60 - 0.42 * pow(x * x + (z - 0.4) * (z - 0.4) * 0.6, 1.6))
		m.sphere(o + Vector3(x * l, y - 0.02, z * l * 0.80), Vector3(q[2], q[2] * 0.30, q[2]) * l, Color("fff8e6"), 11, 6)
	# pied : il descend jusqu'à son support
	var pied: float = p.pied
	var q := o + Vector3(0, -h * 0.35, 0)
	for k in 4:
		var q2 := q + Vector3(0.05 * sin(k * 2.0), -pied * 0.28, -0.12 * k)
		m.cylindre(q2, q, 0.24 + 0.03 * k, 0.21 + 0.03 * k, Color("fbeed4"), 14)
		q = q2
	m.tour(Transform3D(Basis(), o + Vector3(0, -h * 0.95, -0.05)), [Vector2(0.24, 0.10), Vector2(0.44, -0.06), Vector2(0.40, -0.10), Vector2(0.22, 0.0)], Color("ffe8c8"), 16)


func _h_branche(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	var l: float = p.taille.x
	var h: float = p.taille.y
	var n := 14
	var cotes := 12
	var ec := Color("7a553f")
	var g := []
	for i in n + 1:
		var u := float(i) / n
		var ep := 1.0 - 0.16 * pow(absf(u * 2.0 - 1.0), 3.0)
		var q := []
		for k in cotes:
			var a := TAU * k / cotes
			var y := sin(a)
			var bosse := 1.0 + (0.05 if (k + i) % 3 == 0 else 0.0)
			# dessus aplati : on marche là
			q.append(r * Vector3((u - 0.5) * l, clampf(y * h * 0.62 * ep, -h * 0.62, h * 0.5 * (0.97 + 0.03 * ep)), -0.55 + cos(a) * 0.95 * ep * bosse))
		g.append(q)
	for i in n:
		for k in cotes:
			var k2 := (k + 1) % cotes
			var a := TAU * (k + 0.5) / cotes
			var haut := sin(a) > 0.55
			m.quad(g[i][k], g[i + 1][k], g[i + 1][k2], g[i][k2], m.varie(Color("86b45c") if haut else ec.lightened(0.08 * (k % 2)), 0.045), Vector3(0, sin(a), cos(a)))
	for s in [0, n]:
		var o := r * Vector3((float(s) / n - 0.5) * l, 0, -0.55)
		for k in cotes:
			m.tri(o, g[s][k], g[s][(k + 1) % cotes], Color("d8a878") if k % 2 else Color("cc9a68"), Vector3(-1 if s == 0 else 1, 0, 0))
	# mousse qui retombe, herbe, rameaux feuillus derrière
	for i in int(l * 7.0):
		var x := m.alea.randf_range(-0.47, 0.47) * l
		var o := r * Vector3(x, h * 0.46, 0.30)
		var w := m.alea.randf_range(0.06, 0.14)
		m.tri(o + Vector3(-w, 0, 0.06), o + Vector3(w, 0, 0.06), o + Vector3(0, -m.alea.randf_range(0.12, 0.40), 0.13), m.varie(Color("9ccc68"), 0.05), Vector3.BACK)
		herbe(m, r * Vector3(x, h * 0.48, m.alea.randf_range(-1.3, -0.7)), m.alea.randf_range(0.14, 0.38), 0.03, m.varie(Color("a4d470"), 0.06))
	for s in [-1.0, 1.0]:
		var o := r * Vector3(s * l * 0.36, 0.0, -1.3)
		var b := o + Vector3(s * 0.9, 0.75, -0.8)
		m.cylindre(o, b, 0.12, 0.06, ec, 7)
		m.souple(o.y, 0.05, func(): feuillage(m, b, Vector3(0.95, 0.6, 0.7), m.varie(Color("6cb468"), 0.05), 110, 0.5))
	if int(absf(p.centre.x * 7.0)) % 2 == 0:
		_champi(m, r * Vector3(l * 0.32, h * 0.44, -1.15), 0.42, Color("ffc45c"))


func _h_feuille(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var c := Color("a8d85c")
	var n := 12
	for s in [-1.0, 1.0]:
		for i in n:
			var u0 := float(i) / n
			var u1 := float(i + 1) / n
			var f := func(u: float) -> float: return pow(sin(PI * clampf(u * 0.94 + 0.03, 0, 1)), 0.7) * 1.15
			var x0 := (u0 - 0.5) * l * 1.08
			var x1 := (u1 - 0.5) * l * 1.08
			var y0 := 0.14 - 0.22 * pow(u0 * 2.0 - 1.0, 2.0)
			var y1 := 0.14 - 0.22 * pow(u1 * 2.0 - 1.0, 2.0)
			var a := Vector3(x0, y0, -0.55)
			var b := Vector3(x1, y1, -0.55)
			var d := Vector3(x1 - 0.05, y1 - 0.12, -0.55 + s * f.call(u1))
			var e := Vector3(x0 - 0.05, y0 - 0.12, -0.55 + s * f.call(u0))
			m.quad(a, b, d, e, m.varie(c if i % 2 else c.lightened(0.07), 0.02), Vector3(0, 1, s * 0.3))
			m.quad(a - Vector3(0, 0.08, 0), b - Vector3(0, 0.08, 0), d - Vector3(0, 0.05, 0), e - Vector3(0, 0.05, 0), c.darkened(0.24), Vector3(0, -1, 0))
			m.quad(d, e, e - Vector3(0, 0.05, 0), d - Vector3(0, 0.05, 0), c.lightened(0.2), Vector3(0, 0, s))
	m.cylindre(Vector3(-l * 0.54, -0.10, -0.55), Vector3(l * 0.5, 0.0, -0.55), 0.06, 0.02, Color("e0f0a0"), 6)
	m.cylindre(Vector3(-l * 0.54, -0.10, -0.55), Vector3(-l * 0.5 - 1.0, 0.7, -2.6), 0.06, 0.09, Color("7a9c4c"), 6)
	# gouttes de rosée
	for i in 4:
		m.sphere(Vector3(m.alea.randf_range(-0.4, 0.4) * l, 0.13, m.alea.randf_range(-0.9, 0.1)), Vector3(0.07, 0.045, 0.07), Color(0.88, 1.0, 1.0, 0.6), 8, 5)


func _h_nid(m: Maille, p: Dictionary) -> void:
	m.extrude(Maille.rentrer(p.pts, 0.10), ZAV - 0.2, ZAR + 0.2, Color("8a6444"), Color("a87c50"), 0.1)
	for i in 300:
		var x := m.alea.randf_range(-1.1, 5.9)
		var u := absf(x - 2.4) / 3.5
		var y := 79.5 + u * u * 1.5 + m.alea.randf_range(0.0, 1.2) * (0.55 + 0.45 * u)
		var z := m.alea.randf_range(ZAV - 0.25, ZAV + 0.10) if i % 3 else m.alea.randf_range(-2.0, 0.3)
		var a := m.alea.randf_range(-0.5, 0.5)
		var d := Vector3(cos(a), sin(a) + (x - 2.4) * 0.08, m.alea.randf_range(-0.15, 0.15)) * m.alea.randf_range(0.4, 0.95)
		m.cylindre(Vector3(x, y, z) - d * 0.5, Vector3(x, y, z) + d * 0.5, 0.035, 0.02, m.varie([Color("c49a64"), Color("9a7048"), Color("e0bc80")][i % 3], 0.05), 4)
	# Grand-Vent, la chouette, dort derrière
	var o := Vector3(2.4, 82.4, -3.0)
	var pl := Color("8c7ca8")
	m.sphere(o, Vector3(1.75, 2.1, 1.3), pl, 28, 16)
	m.sphere(o + Vector3(0, -0.35, 0.5), Vector3(1.25, 1.5, 0.95), Color("e4d8ec"), 24, 14)
	for i in 30:
		m.sphere(o + Vector3((i % 6 - 2.5) * 0.36, 0.55 - (i / 6) * 0.38, 1.36 - absf(i % 6 - 2.5) * 0.10 - (i / 6) * 0.02), Vector3(0.15, 0.08, 0.07), Color("b8a8d0"), 7, 4)
	m.sphere(o + Vector3(0, 1.75, 0.15), Vector3(1.35, 1.1, 1.1), pl.lightened(0.05), 26, 14)
	for s in [-1.0, 1.0]:
		m.cylindre(o + Vector3(s * 0.75, 2.35, 0.1), o + Vector3(s * 1.25, 3.25, 0.0), 0.32, 0.0, pl, 8)
		m.sphere(o + Vector3(s * 0.55, 1.75, 0.85), Vector3(0.56, 0.60, 0.34), Color("f4ecf4"), 20, 10)
		m.sphere(o + Vector3(s * 1.7, -0.1, 0.1), Vector3(0.45, 1.6, 0.9), pl.darkened(0.12), 14, 10)
		m.sphere(o + Vector3(s * 0.55, 1.75, 1.10), Vector3(0.36, 0.38, 0.14), Color(1.0, 0.78, 0.25, 0.6), 18, 10)
		m.sphere(o + Vector3(s * 0.52, 1.75, 1.20), Vector3(0.19, 0.22, 0.09), Color("1d1626"), 14, 8)
		m.sphere(o + Vector3(s * 0.46, 1.84, 1.28), 0.05, Color(1, 1, 1, 0.2), 8, 5)
		var k := Maille.new(3)
		k.sphere(Vector3.ZERO, Vector3(0.44, 0.46, 0.24), pl.lightened(0.12), 18, 10)
		var n := decor.poser(k)
		decor.animes.append([n, func(q: Node3D, _t: float): q.position = o + Vector3(s * 0.55, 1.75 + decor.reveil * 0.60, 1.08 - decor.reveil * 0.25)])
	m.cylindre(o + Vector3(0, 1.62, 1.1), o + Vector3(0, 1.28, 1.42), 0.17, 0.0, Color("ffb04c"), 8)


# ---------- la ville-horloge ----------

func _h_paves(m: Maille, p: Dictionary) -> void:
	_plaine(m, p, Color("6c6088"), 0.02)
	for i in 80:
		for j in 7:
			var x := -15.0 + (i + 0.5 * (j % 2)) * 0.5
			var z := 0.5 - j * 0.42
			m.boite(Transform3D(Basis(Vector3.UP, m.alea.randf_range(-0.06, 0.06)), Vector3(x, -0.05 + m.alea.randf_range(-0.015, 0.02), z)), Vector3(0.46, 0.12, 0.38), m.varie(Color("8c80a8") if (i + j) % 3 else Color("a08cac"), 0.03))
	# trottoir et réverbères
	for x in [-9.0, 14.5, 21.5]:
		reverbere(m, Vector3(x, 0, -2.2), 4.0)


static func reverbere(m: Maille, o: Vector3, h: float) -> void:
	var f := Color("3c3858")
	m.cylindre(o, o + Vector3(0, 0.4, 0), 0.22, 0.12, f, 10)
	m.cylindre(o + Vector3(0, 0.4, 0), o + Vector3(0, h, 0), 0.07, 0.05, f, 9)
	m.cylindre(o + Vector3(0, h, 0), o + Vector3(0, h + 0.5, 0), 0.14, 0.24, Color(1.0, 0.82, 0.45, 0.0), 8)
	m.cylindre(o + Vector3(0, h + 0.5, 0), o + Vector3(0, h + 0.8, 0), 0.30, 0.03, f, 8)


func _h_auvent(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	var o := Vector3(p.centre.x, p.centre.y, 0)
	var n := 8
	for i in n:
		var x := -l * 0.5 + l * (i + 0.5) / n
		var c := Color("e8605c") if i % 2 else Color("fff0dc")
		m.boite(Transform3D(Basis(), o + Vector3(x, 0.02, -0.65)), Vector3(l / n, h - 0.04, 2.4), c)
		m.sphere(o + Vector3(x, -h * 0.5, ZAV), Vector3(l / n * 0.5, 0.18, 0.05), c, 10, 5)
	for s in [-1.0, 1.0]:
		m.cylindre(o + Vector3(s * l * 0.45, -h * 0.5, 0.35), Vector3(o.x + s * l * 0.45, 0, 0.35), 0.05, 0.05, LAITON, 8)
	# étal
	m.boite(Transform3D(Basis(), Vector3(o.x, 0.45, -1.2)), Vector3(l * 0.85, 0.9, 0.9), Color("7c4c58"))
	for i in 9:
		m.sphere(Vector3(o.x - l * 0.36 + i * l * 0.09, 1.0, -1.1), 0.14, [Color("ff9a4c"), Color("f05c5c"), Color("b8d85c")][i / 3], 9, 6)


func _briques(m: Maille, x0: float, y0: float, l: float, h: float, z: float, c: Color) -> void:
	var ny := int(h / 0.30)
	for j in ny:
		var n := int(l / 0.62)
		for i in n + 1:
			if m.alea.randf() < 0.30:
				var x := x0 + (i + 0.5 * (j % 2)) * 0.62
				if x > x0 and x + 0.55 < x0 + l:
					m.boite(Transform3D(Basis(), Vector3(x + 0.28, y0 + (j + 0.5) * 0.30, z)), Vector3(0.54, 0.24, 0.05), m.varie(c.lightened(0.10 * m.alea.randf()), 0.03))


static func fenetre(m: Maille, o: Vector3, l: float, h: float, allumee := true) -> void:
	var cadre := Color("e8d4b8")
	m.boite(Transform3D(Basis(), o), Vector3(l + 0.22, h + 0.22, 0.10), cadre)
	m.boite(Transform3D(Basis(), o + Vector3(0, 0, 0.05)), Vector3(l, h, 0.06), Color(1.0, 0.80, 0.44, 0.35) if allumee else Color("4c5488"))
	m.boite(Transform3D(Basis(), o + Vector3(0, 0, 0.09)), Vector3(0.06, h, 0.04), cadre)
	m.boite(Transform3D(Basis(), o + Vector3(0, h * 0.1, 0.09)), Vector3(l, 0.06, 0.04), cadre)
	m.boite(Transform3D(Basis(), o + Vector3(0, -h * 0.5 - 0.14, 0.12)), Vector3(l + 0.4, 0.10, 0.30), cadre.darkened(0.1))


func _h_toit(m: Maille, p: Dictionary) -> void:
	# une maison entière : murs, fenêtres, toit plat bordé de tuiles
	var l: float = p.taille.x
	var h: float = p.taille.y
	var o := Vector3(p.centre.x, p.centre.y, 0)
	var c := Color("b8707c")
	m.boite(Transform3D(Basis(), o + Vector3(0, -0.12, -1.6)), Vector3(l - 0.10, h - 0.24, 4.2), c)
	_briques(m, o.x - l * 0.5, o.y - h * 0.5, l, h - 0.4, ZAV - 0.05, c)
	m.boite(Transform3D(Basis(), o + Vector3(0, h * 0.5 - 0.12, -1.6)), Vector3(l + 0.02, 0.24, 4.4), Color("5c5090"))
	for i in 12:
		m.sphere(o + Vector3(-l * 0.5 + l * (i + 0.5) / 12, h * 0.5 - 0.22, ZAV + 0.04), Vector3(l / 24, 0.2, 0.08), Color("6c60a4") if i % 2 else Color("7c6cb0"), 10, 5)
	fenetre(m, o + Vector3(-1.0, 0.9, ZAV - 0.02), 0.9, 1.1)
	fenetre(m, o + Vector3(1.0, 0.9, ZAV - 0.02), 0.9, 1.1, false)
	m.boite(Transform3D(Basis(), o + Vector3(-0.9, -1.4, ZAV)), Vector3(1.0, 1.9, 0.10), Color("3c5c80"))
	m.sphere(o + Vector3(-0.55, -1.4, ZAV + 0.08), 0.06, LAITON, 8, 5)
	fenetre(m, o + Vector3(1.0, -1.1, ZAV - 0.02), 1.2, 1.0)


func _h_cheminee(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	var o := Vector3(p.centre.x, p.centre.y, -0.6)
	m.boite(Transform3D(Basis(), o), Vector3(l - 0.10, h, 1.3), Color("a86070"))
	_briques(m, o.x - l * 0.5, o.y - h * 0.5, l, h - 0.2, 0.06, Color("a86070"))
	m.boite(Transform3D(Basis(), o + Vector3(0, h * 0.5 - 0.1, 0)), Vector3(l, 0.2, 1.5), Color("e8d4b8"))
	for s in [-1.0, 1.0]:
		m.cylindre(o + Vector3(s * 0.2, h * 0.5, -0.4), o + Vector3(s * 0.2, h * 0.5 + 0.35, -0.4), 0.13, 0.10, CUIVRE, 9)


func _h_balcon(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	var o := Vector3(p.centre.x, p.centre.y, 0)
	var f := Color("4c4878")
	m.boite(Transform3D(Basis(), o + Vector3(0, 0.05, -0.75)), Vector3(l, h - 0.10, 2.6), f)
	m.boite(Transform3D(Basis(), o + Vector3(0, h * 0.5 - 0.05, -0.75)), Vector3(l + 0.02, 0.10, 2.7), LAITON)
	for i in 7:
		m.sphere(o + Vector3(-l * 0.5 + l * (i + 0.5) / 7, 0.0, ZAV + 0.01), 0.055, LAITON.lightened(0.2), 8, 5)
	# consoles en volute, garde-corps derrière
	for s in [-1.0, 1.0]:
		m.tore(o + Vector3(s * (l * 0.5 - 0.35), -h * 0.5 - 0.22, ZAV - 0.15), 0.20, 0.05, LAITON, 18, 7)
		m.cylindre(o + Vector3(s * (l * 0.5 - 0.1), -h * 0.5, -0.6), o + Vector3(s * (l * 0.5 - 0.7), -h * 0.5 - 0.9, -2.2), 0.06, 0.06, f, 7)
	for i in 9:
		var x := -l * 0.5 + 0.08 + (l - 0.16) * i / 8
		m.cylindre(o + Vector3(x, h * 0.5, -1.9), o + Vector3(x, h * 0.5 + 0.8, -1.9), 0.028, 0.028, f, 6)
	m.cylindre(o + Vector3(-l * 0.5, h * 0.5 + 0.8, -1.9), o + Vector3(l * 0.5, h * 0.5 + 0.8, -1.9), 0.05, 0.05, LAITON, 8)
	for i in 5:
		m.sphere(o + Vector3(l * 0.28 + i * 0.09, h * 0.5 + 0.26, -1.5), 0.12, m.varie(Color("7cb46c"), 0.06), 7, 5)
	m.cylindre(o + Vector3(l * 0.36, h * 0.5, -1.5), o + Vector3(l * 0.36, h * 0.5 + 0.2, -1.5), 0.14, 0.20, CUIVRE, 10)


func _h_rouage(m: Maille, p: Dictionary) -> void:
	var r: float = p.rayon
	Fond.roue(m, r, LAITON if int(r * 10.0) % 2 else CUIVRE, 1.1, int(r * 11.0), 5)
	for i in 5:
		var a := TAU * (i + 0.5) / 5
		m.sphere(Vector3(cos(a), sin(a), 0) * r * 0.80 + Vector3(0, 0, 0.56), 0.07, Color("fff0c8"), 8, 5)
	m.cylindre(Vector3(0, 0, -0.5), Vector3(0, 0, -4.5), 0.18, 0.18, Color("5c5888"), 10)


func _h_piston(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	m.boite(Transform3D(Basis(), Vector3(0, 0, -0.6)), Vector3(l, h - 0.1, 2.1), CUIVRE)
	m.boite(Transform3D(Basis(), Vector3(0, h * 0.5 - 0.06, -0.6)), Vector3(l + 0.02, 0.12, 2.2), LAITON)
	m.boite(Transform3D(Basis(), Vector3(0, -h * 0.5 + 0.10, -0.6)), Vector3(l + 0.02, 0.10, 2.2), LAITON)
	for i in 6:
		m.sphere(Vector3(-l * 0.5 + l * (i + 0.5) / 6, 0, 0.46), 0.07, LAITON.lightened(0.2), 8, 5)
	m.cylindre(Vector3(0, -h * 0.5, -0.6), Vector3(0, -4.6, -0.6), 0.26, 0.26, Color("c8ccdc"), 14)
	m.cylindre(Vector3(0, -2.6, -0.6), Vector3(0, -5.6, -0.6), 0.46, 0.46, Color("5c5888"), 16)
	m.tore(Vector3(0, -0.02, 0.48), 0.24, 0.05, LAITON, 18, 7)
	m.boite(Transform3D(Basis(Vector3.BACK, 0.8), Vector3(0.05, 0.03, 0.5)), Vector3(0.24, 0.04, 0.03), Color("e8605c"))


func _h_tuile(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	var n := 7
	for i in n:
		for j in 3:
			var x := -l * 0.5 + l * (i + 0.5) / n
			m.sphere(Vector3(x, h * 0.18 - j * 0.03, 0.10 - j * 0.72), Vector3(l / n * 0.55, h * 0.32, 0.46), m.varie(Color("e07058") if (i + j) % 2 else Color("cc5c54"), 0.03), 11, 6)
	m.boite(Transform3D(Basis(), Vector3(0, -h * 0.22, -0.6)), Vector3(l * 0.96, h * 0.45, 2.0), Color("7c4c58"))
	for s in [-1.0, 1.0]:
		m.cylindre(Vector3(s * l * 0.4, 0, -1.4), Vector3(s * l * 0.4, 3.4, -2.8), 0.03, 0.03, Color("c8ccdc"), 5)


func _h_pendule(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	m.boite(Transform3D(Basis(), Vector3(0, 0, -0.6)), Vector3(l, p.taille.y, 2.1), LAITON)
	m.boite(Transform3D(Basis(), Vector3(0, 0, 0.46)), Vector3(l * 0.9, p.taille.y * 0.5, 0.06), CUIVRE)
	m.cylindre(Vector3(0, 0.2, -1.6), Vector3(0, 14.0, -2.0), 0.07, 0.07, Color("c8ccdc"), 8)
	m.sphere(Vector3(0, -0.5, -0.6), Vector3(0.7, 0.7, 0.3), LAITON.lightened(0.1), 22, 12)


func _h_aiguille(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	m.boite(Transform3D(Basis(), Vector3(0, 0, -0.55)), Vector3(l, h, 1.9), Color("4c4878"))
	m.boite(Transform3D(Basis(), Vector3(0, h * 0.5 - 0.05, -0.55)), Vector3(l + 0.02, 0.10, 2.0), LAITON)
	m.boite(Transform3D(Basis(), Vector3(0, 0, ZAV - 0.12)), Vector3(l * 0.86, h * 0.36, 0.06), LAITON)
	# chiffre romain
	for x in [-0.22, 0.0, 0.22]:
		m.boite(Transform3D(Basis(), Vector3(x, -0.02, ZAV - 0.06)), Vector3(0.07, h * 0.55, 0.05), Color("fff0c8"))


func _h_cloche(m: Maille, p: Dictionary) -> void:
	# on se pose sur le joug, la grande cloche pend dessous et sonne à la fin
	var o := Vector3(p.centre.x, p.centre.y, -0.6)
	m.boite(Transform3D(Basis(), o), Vector3(p.taille.x, p.taille.y, 2.0), Color("7c4c58"))
	m.boite(Transform3D(Basis(), o + Vector3(0, p.taille.y * 0.5 - 0.06, 0)), Vector3(p.taille.x + 0.02, 0.12, 2.1), LAITON)
	for s in [-1.0, 1.0]:
		m.cylindre(o + Vector3(s * p.taille.x * 0.5, 0, 0), o + Vector3(s * (p.taille.x * 0.5 + 0.5), 0, 0), 0.24, 0.24, LAITON, 14)
		m.cylindre(o + Vector3(s * 2.9, 1.6, -1.6), o + Vector3(s * 3.1, -9.0, -1.8), 0.22, 0.3, Color("5c5888"), 10)
	m.boite(Transform3D(Basis(), o + Vector3(0, 1.8, -1.7)), Vector3(7.0, 0.5, 0.6), Color("5c5888"))
	var k := Maille.new(3)
	k.tour(Transform3D.IDENTITY, [Vector2(1.3, -2.66), Vector2(1.58, -2.72), Vector2(1.60, -2.6), Vector2(1.15, -2.1), Vector2(0.92, -1.4), Vector2(0.80, -0.6), Vector2(0.55, -0.25), Vector2(0.0, -0.2)], LAITON, 36)
	k.sphere(Vector3(0, -2.75, 0), 0.30, CUIVRE, 14, 8)
	var n := decor.poser(k, decor.mat_metal, true)
	n.position = o + Vector3(0, -0.2, -1.7)
	decor.animes.append([n, func(q: Node3D, t: float): q.rotation.z = sin(t * 3.4) * (0.03 + 0.55 * decor.reveil)])


# ---------- le volcan qui ronfle ----------

func _h_cendre(m: Maille, p: Dictionary) -> void:
	_plaine(m, p, Color("6a5464"), 0.03)
	for i in 60:
		var x := m.alea.randf_range(-14, 24)
		var z := m.alea.randf_range(-8.0, -1.4) if i % 4 else m.alea.randf_range(0.9, 2.4)
		var o := Vector3(x, _haut(p.pts, x) - (0.05 if z < 0 else 0.25), z)
		if i % 3 == 0:
			# fissure qui rougeoie
			var a := m.alea.randf_range(-0.6, 0.6)
			m.boite(Transform3D(Basis(Vector3.UP, a), o + Vector3(0, 0.03, 0)), Vector3(m.alea.randf_range(0.6, 1.8), 0.05, 0.08), Color(1.0, 0.42, 0.10, 0.0))
		else:
			m.sphere(o, Vector3(0.5, 0.36, 0.42) * m.alea.randf_range(0.4, 1.5), m.varie(Color("54424e"), 0.03), 8, 5, false)


## Prismes de basalte serrés, dessus chaud de lumière, joints qui rougeoient.
func _h_basalte(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	var o := Vector3(p.centre.x, p.centre.y, 0)
	var n := maxi(3, int(round(l / 0.62)))
	var w := l / n
	for j in 4:
		for i in n:
			var x := -l * 0.5 + w * (i + 0.5) + (0.18 * w if j % 2 else -0.18 * w) * (0.0 if i == 0 or i == n - 1 else 1.0)
			var z := 0.20 - j * 0.58
			var creux := absf((i + 0.5) / n - 0.5) * 2.0
			var bas := h + (1.0 - creux) * m.alea.randf_range(0.5, 1.5) * (1.0 if j > 0 else 0.6)
			var dessus := -m.alea.randf_range(0.0, 0.05) if j < 3 else m.alea.randf_range(0.0, 0.35)
			hexa(m, o + Vector3(x, h * 0.5 + dessus, z), w * 0.56, bas, m.varie(Color("a08a98"), 0.04))
	m.boite(Transform3D(Basis(), o + Vector3(0, -h * 0.30, -0.6)), Vector3(l * 0.80, h * 0.25, 1.3), Color(1.0, 0.38, 0.08, 0.15))


static func hexa(m: Maille, haut: Vector3, r: float, h: float, c: Color) -> void:
	var q := []
	for i in 6:
		var a := TAU * (i + 0.5) / 6
		q.append(Vector3(cos(a) * r, 0, sin(a) * r))
	for i in 6:
		var a: Vector3 = q[i]
		var b: Vector3 = q[(i + 1) % 6]
		var d := a + b
		if d.z > -0.4 * r:
			m.quad(haut + a - Vector3(0, 0.05, 0), haut + b - Vector3(0, 0.05, 0), haut + b - Vector3(0, h, 0), haut + a - Vector3(0, h, 0), m.varie(c, 0.02), d)
			m.quad(haut + a * 0.88, haut + b * 0.88, haut + b - Vector3(0, 0.05, 0), haut + a - Vector3(0, 0.05, 0), c.lightened(0.28), d + Vector3.UP)
		m.tri(haut, haut + a * 0.88, haut + b * 0.88, c.lightened(0.14), Vector3.UP)


func _h_obsidienne(m: Maille, p: Dictionary) -> void:
	m.roche(p.pts, ZAV, ZAR, [Color("3a2c50"), Color("2c2444"), Color("4a3860")], Color("6c5490"), 0.4)
	for i in 14:
		var o := Vector3(p.centre.x + m.alea.randf_range(-0.5, 0.5) * p.taille.x, p.centre.y - p.taille.y * 0.4, m.alea.randf_range(-1.6, 0.4))
		m.cylindre(o - Vector3(m.alea.randf_range(-0.2, 0.2), m.alea.randf_range(0.5, 1.3), 0), o, 0.0, 0.16, m.varie(Color("4c3a68"), 0.03), 5)


func _h_croute(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	m.boite(Transform3D(Basis(), Vector3(0, -0.04, -0.6)), Vector3(l * 0.93, h * 0.6, 1.9), Color(1.0, 0.45, 0.10, 0.0))
	var n := 5
	for i in n:
		for j in 3:
			var x := -l * 0.5 + l * (i + 0.5) / n
			m.boite(Transform3D(Basis(Vector3.UP, m.alea.randf_range(-0.12, 0.12)), Vector3(x, h * 0.32, 0.22 - j * 0.72)), Vector3(l / n - 0.07, h * 0.36, 0.64), m.varie(Color("7c6874"), 0.04))
			m.boite(Transform3D(Basis(Vector3.UP, m.alea.randf_range(-0.1, 0.1)), Vector3(x, -h * 0.34, 0.20 - j * 0.72)), Vector3(l / n - 0.12, h * 0.34, 0.6), m.varie(Color("665664"), 0.03))


func _h_paroi(m: Maille, p: Dictionary) -> void:
	m.roche(p.pts, ZAV, ZAR - 3.0, [Color("7c6884"), Color("705e7a"), Color("8a7290")], Color("9c84a0"), 0.9)
	# coulures vitreuses : rien n'y tient
	var pts: PackedVector2Array = p.pts
	for i in 90:
		var k := m.alea.randi() % pts.size()
		var q: Vector2 = pts[k].lerp(pts[(k + 1) % pts.size()], m.alea.randf())
		var c := Vector2(p.pts[0].x + 0.6, q.y)
		var o := Vector3(lerpf(q.x, c.x, 0.12), q.y, ZAV + 0.02)
		var h := m.alea.randf_range(0.5, 1.7)
		m.sphere(o - Vector3(0, h * 0.5, 0), Vector3(0.10, h * 0.5, 0.10), Color("a890cc"), 8, 6)


func _h_radeau(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	for i in 5:
		hexa(m, Vector3(-l * 0.5 + l * (i + 0.5) / 5, p.taille.y * 0.5, 0.0), l * 0.115, 0.7, m.varie(Color("a08a98"), 0.04))
		hexa(m, Vector3(-l * 0.5 + l * (i + 0.5) / 5, p.taille.y * 0.5 - 0.02, -0.75), l * 0.115, 0.9, m.varie(Color("8c7686"), 0.04))
	m.sphere(Vector3(0, -0.35, -0.5), Vector3(l * 0.42, 0.28, 0.8), Color(1.0, 0.50, 0.14, 0.0), 16, 8)


func _h_coeur(m: Maille, p: Dictionary) -> void:
	_h_basalte(m, p)
	# le cœur du volcan : froid et sombre, il se remet à battre à l'arrivée
	var o := Vector3(p.centre.x, p.centre.y + 3.0, -3.6)
	var k := Maille.new(8)
	var q := PackedVector2Array()
	for i in 44:
		var a := TAU * i / 44.0
		var pt := Vector2(-16.0 * pow(sin(a), 3.0), 13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a)) * 0.092
		if q.is_empty() or (pt.distance_to(q[-1]) > 0.16 and pt.distance_to(q[0]) > 0.16):
			q.append(pt)
	for c in [[1.0, 0.55, Color(0.92, 0.16, 0.14, 0.90)], [0.74, 0.75, Color(0.98, 0.26, 0.16, 0.84)], [0.46, 0.92, Color(1.0, 0.42, 0.24, 0.78)]]:
		k.extrude(Transform2D(0.0, Vector2(c[0], c[0]), 0.0, Vector2.ZERO) * q, c[1], -c[1], c[2], Color(0, 0, 0, 0), 0.06, 0.0)
	var n := decor.poser(k)
	n.position = o
	var h := Maille.new(1)
	h.voile(Vector3.ZERO, 11.0, 11.0, 0.0, Color(1.0, 0.45, 0.15, 0.75))
	var ml := decor.ambiance.lueur({"rond": 1.0})
	var l := decor.poser(h, ml)
	l.position = o + Vector3(0, 0, -0.9)
	decor.animes.append([n, func(q: Node3D, t: float):
		var bat := pow(maxf(0.0, sin(t * (1.6 + 3.4 * decor.reveil))), 6.0)
		q.scale = Vector3.ONE * (0.92 + (0.05 + 0.22 * decor.reveil) * bat)
		ml.set_shader_parameter("force", 0.25 + 0.2 * bat + decor.reveil * (0.6 + 0.9 * bat))])
	for i in 9:
		var a := deg_to_rad(200.0 + i * 17.5)
		m.cylindre(o + Vector3(cos(a) * 1.6, sin(a) * 1.8, 0), o + Vector3(cos(a) * 4.2, -3.6, -0.4), 0.10, 0.22, Color("4c3c4c"), 7)
