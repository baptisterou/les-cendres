class_name Modeles
extends RefCounted
## Tous les objets du casino, modelés par le code. Repère : centre de l'emprise au sol, le client est vers +Z.

const OR := Color("e3b04b")
const OR2 := Color("f6d27a")
const BOIS := Color("6b3a2a")
const BOIS2 := Color("8a4c34")
const NOIR := Color("1c1824")
const CREME := Color("f6ead2")
const FEUTRE := Color("17734f")
const ROUGE := Color("c4303f")
const VELOURS := Color("8e2440")


static func lum(c: Color, e := 0.8) -> Color:
	return Color(c.r, c.g, c.b, 1.0 - e)


static func b(m: Maille, x: float, y: float, z: float, l: float, h: float, p: float, c: Color, ry := 0.0) -> void:
	m.boite(Transform3D(Basis(Vector3.UP, ry), Vector3(x, y, z)), Vector3(l, h, p), c)


## Plaque horizontale : polygone XZ entre y0 et y1, arête chanfreinée.
static func plaque(m: Maille, p: PackedVector2Array, y0: float, y1: float, cote: Color, dessus: Color, ch := 0.03) -> void:
	var k := p.size()
	var ce := Vector2.ZERO
	for q in p:
		ce += q / k
	for i in k:
		var a := p[i]
		var c := p[(i + 1) % k]
		var d := (a + c) * 0.5 - ce
		var dv := Vector3(d.x, 0, d.y)
		var ai := a + (ce - a).normalized() * ch
		var ci := c + (ce - c).normalized() * ch
		m.quad(Vector3(a.x, y0, a.y), Vector3(c.x, y0, c.y), Vector3(c.x, y1 - ch, c.y), Vector3(a.x, y1 - ch, a.y), cote, dv)
		m.quad(Vector3(a.x, y1 - ch, a.y), Vector3(c.x, y1 - ch, c.y), Vector3(ci.x, y1, ci.y), Vector3(ai.x, y1, ai.y), cote.lightened(0.15), dv.normalized() + Vector3.UP)
		m.tri(Vector3(ai.x, y1, ai.y), Vector3(ci.x, y1, ci.y), Vector3(ce.x, y1, ce.y), dessus, Vector3.UP)


static func rond_rect(l: float, h: float, r: float, x := 0.0, z := 0.0, n := 5) -> PackedVector2Array:
	var p := PackedVector2Array()
	for q in [[1, 1, 0], [-1, 1, 1], [-1, -1, 2], [1, -1, 3]]:
		for i in n + 1:
			var a: float = PI / 2 * (q[2] + float(i) / n)
			p.append(Vector2(x + q[0] * (l / 2 - r) + cos(a) * r, z + q[1] * (h / 2 - r) + sin(a) * r))
	return p


static func ellipse(rx: float, rz: float, x := 0.0, z := 0.0, n := 28) -> PackedVector2Array:
	var p := PackedVector2Array()
	for i in n:
		p.append(Vector2(x + cos(TAU * i / n) * rx, z + sin(TAU * i / n) * rz))
	return p


static func tabouret(m: Maille, x: float, z: float, c := VELOURS, h := 0.46) -> void:
	var t := Transform3D(Basis(), Vector3(x, 0, z))
	m.tour(t, [Vector2(0.17, 0.0), Vector2(0.17, 0.03), Vector2(0.03, 0.06), Vector2(0.03, h - 0.08)], OR, 12)
	m.tour(t, [Vector2(0.03, h - 0.08), Vector2(0.20, h - 0.06), Vector2(0.21, h - 0.02), Vector2(0.17, h + 0.02), Vector2(0, h + 0.03)], c, 14)


static func pied(m: Maille, x: float, z: float, h: float, r := 0.22) -> void:
	m.tour(Transform3D(Basis(), Vector3(x, 0, z)), [Vector2(r, 0), Vector2(r, 0.05), Vector2(r * 0.45, 0.12), Vector2(r * 0.35, h * 0.5), Vector2(r * 0.6, h)], BOIS2, 14)


static func jetons(m: Maille, x: float, y: float, z: float, n: int, c: Color) -> void:
	for i in n:
		m.tour(Transform3D(Basis(), Vector3(x, y + i * 0.022, z)), [Vector2(0.045, 0), Vector2(0.045, 0.02), Vector2(0, 0.02)], c if i % 2 == 0 else CREME, 9, false)


static func carte(m: Maille, x: float, y: float, z: float, a: float, rouge: bool) -> void:
	b(m, x, y, z, 0.10, 0.008, 0.15, Color("fffaf0"), a)
	b(m, x, y + 0.005, z, 0.035, 0.004, 0.05, ROUGE if rouge else NOIR, a + 0.78)


static func construire(id: String, niv := 1) -> Maille:
	var m := Maille.new(hash(id) % 1000)
	match id:
		"sous1": _machine(m, Color("b4263a"), Color("ff6b5e"), niv, 0)
		"sous2": _machine(m, Color("2b2f7e"), Color("5ed0ff"), niv, 1)
		"videopoker": _machine(m, Color("1c6b57"), Color("9dff9a"), niv, 2)
		"mega": _mega(m, niv)
		"blackjack": _blackjack(m, niv)
		"roulette": _roulette(m, niv)
		"roue": _roue(m, niv)
		"poker": _poker(m, niv)
		"craps": _craps(m, niv)
		"courses": _courses(m, niv)
		"baccara": _baccara(m, niv)
		"caisse": _caisse(m)
		"bar": _bar(m, niv)
		"wc": _wc(m)
		"buffet": _buffet(m, niv)
		"distributeur": _distributeur(m)
		"coffre": _coffre(m, niv)
		"cameras": _cameras(m)
		"pause": _pause(m)
		"scene": _scene(m, niv)
		"plante": _plante(m)
		"lampadaire": _lampadaire(m)
		"palmier": _palmier(m)
		"colonne": _colonne(m)
		"banquette": _banquette(m)
		"aquarium": _aquarium(m)
		"neon": _neon(m)
		"statue": _statue(m)
		"piano": _piano(m)
		"fontaine": _fontaine(m)
	return m


static func _machine(m: Maille, c: Color, l: Color, niv: int, g: int) -> void:
	var z := -0.5
	b(m, 0, 0.05, z, 0.84, 0.10, 0.74, NOIR)
	b(m, 0, 0.36, z - 0.02, 0.76, 0.54, 0.64, c.darkened(0.15))
	b(m, 0, 0.35, z + 0.31, 0.60, 0.36, 0.03, lum(l.darkened(0.25), 0.35))
	# pupitre incliné
	m.boite(Transform3D(Basis(Vector3.RIGHT, 0.38), Vector3(0, 0.67, z + 0.17)), Vector3(0.80, 0.09, 0.42), OR)
	for i in 3:
		m.boite(Transform3D(Basis(Vector3.RIGHT, 0.38), Vector3(-0.22 + i * 0.22, 0.725, z + 0.20)), Vector3(0.13, 0.04, 0.10), lum([Color("ffd34d"), Color("ff5d5d"), Color("6dffb0")][i], 0.8))
	# corps haut et écran
	b(m, 0, 1.06, z - 0.12, 0.78, 0.76, 0.42, c)
	b(m, 0, 1.08, z + 0.10, 0.66, 0.50, 0.03, OR)
	b(m, 0, 1.08, z + 0.115, 0.60, 0.44, 0.03, lum(Color("fff6df") if g == 0 else Color("16205c"), 0.5))
	if g == 2:
		for i in 5:
			carte_v(m, -0.22 + i * 0.11, 1.08, z + 0.137, i % 2 == 0)
	else:
		for i in 3:
			b(m, -0.19 + i * 0.19, 1.08, z + 0.132, 0.16, 0.38, 0.01, lum(Color.WHITE if g == 0 else Color("2b3b9c"), 0.45))
			var s := Vector3(-0.19 + i * 0.19, 1.08, z + 0.145)
			if g == 0:
				m.sphere(s + Vector3(-0.025, -0.03, 0), Vector3(0.036, 0.036, 0.015), lum(ROUGE, 0.5), 8, 5)
				m.sphere(s + Vector3(0.03, -0.045, 0), Vector3(0.036, 0.036, 0.015), lum(ROUGE, 0.5), 8, 5)
				b(m, s.x + 0.005, s.y + 0.03, s.z, 0.05, 0.015, 0.01, lum(Color("3fae5a"), 0.4))
			else:
				m.sphere(s, Vector3(0.05, 0.065, 0.015), lum([Color("ffcf4a"), Color("ff7a3c"), Color("ffcf4a")][i], 0.8), 8, 5)
	# fronton lumineux
	if g == 1:
		m.tore(Vector3(0, 1.52, z - 0.05), 0.26, 0.05, lum(l, 0.9), 22, 8)
		m.sphere(Vector3(0, 1.52, z - 0.05), Vector3(0.20, 0.20, 0.07), lum(Color("ffb347"), 0.85), 14, 8)
	else:
		b(m, 0, 1.56, z - 0.10, 0.80, 0.24, 0.40, OR)
		b(m, 0, 1.56, z + 0.11, 0.70, 0.16, 0.03, lum(l, 0.85))
	for s in [-1, 1]:
		b(m, s * 0.40, 1.06, z + 0.06, 0.03, 0.74, 0.05, lum(OR2, 0.7))
	# bras
	m.cylindre(Vector3(0.42, 0.78, z), Vector3(0.47, 1.12, z + 0.05), 0.022, 0.022, Color("d8d8e0"), 7)
	m.sphere(Vector3(0.47, 1.15, z + 0.05), 0.055, ROUGE, 9, 6)
	m.tour(Transform3D(Basis(), Vector3(0, 1.68 if g != 1 else 1.80, z - 0.08)), [Vector2(0.05, 0), Vector2(0.05, 0.08), Vector2(0, 0.11)], lum(Color("ff5a4d") if niv < 3 else Color("ffe27a"), 0.9), 9)
	for i in niv - 1:
		m.sphere(Vector3(-0.30 + i * 0.6, 1.72, z - 0.08), 0.06, lum(OR2, 0.6), 9, 6)
	tabouret(m, 0, 0.52, c.lightened(0.05))


static func carte_v(m: Maille, x: float, y: float, z: float, rouge: bool) -> void:
	b(m, x, y, z, 0.09, 0.15, 0.008, lum(Color("fffaf0"), 0.5))
	b(m, x, y, z + 0.006, 0.04, 0.04, 0.004, lum(ROUGE if rouge else NOIR, 0.4), 0)


static func _mega(m: Maille, _n: int) -> void:
	for s in [-1, 1]:
		var k := Maille.new(5)
		_machine(k, Color("5a1d78"), Color("ffd34d"), 3, 0)
		for i in k.v.size():
			m.v.append(k.v[i] + Vector3(s * 0.5, 0, 0))
			m.n.append(k.n[i])
			m.c.append(k.c[i])
	b(m, 0, 2.02, -0.62, 1.9, 0.5, 0.26, OR)
	b(m, 0, 2.02, -0.48, 1.76, 0.38, 0.03, lum(Color("7a1fa8"), 0.5))
	for i in 7:
		b(m, -0.66 + i * 0.22, 2.02, -0.46, 0.15, 0.24, 0.02, lum(Color("ffe27a"), 0.9))
		b(m, -0.66 + i * 0.22, 2.02, -0.448, 0.05, 0.12, 0.02, lum(Color("7a1fa8"), 0.4))
	for i in 5:
		var a := PI * i / 4.0
		m.sphere(Vector3(cos(a) * 0.5, 2.3 + sin(a) * 0.3, -0.6), 0.075, lum([Color("ff5d7d"), Color("ffd34d"), Color("5ed0ff")][i % 3], 0.95), 9, 6)
	m.sphere(Vector3(0, 2.42, -0.6), Vector3(0.2, 0.2, 0.1), lum(OR2, 0.8), 12, 7)


static func _feutre_marques(m: Maille, n: int, x0: float, pas: float, y: float, z: float) -> void:
	for i in n:
		m.tore_plat(Vector3(x0 + i * pas, y, z), 0.12, 0.012, OR2)


static func _blackjack(m: Maille, niv: int) -> void:
	var p := PackedVector2Array()
	for i in 17:
		var a := PI * i / 16.0
		p.append(Vector2(cos(a) * 1.38, -0.42 + sin(a) * 0.86))
	pied(m, -0.6, -0.1, 0.62)
	pied(m, 0.6, -0.1, 0.62)
	plaque(m, p, 0.62, 0.74, BOIS, VELOURS.darkened(0.1), 0.02)
	var q := PackedVector2Array()
	for v in p:
		q.append(Vector2(v.x * 0.88, -0.38 + (v.y + 0.42) * 0.86))
	plaque(m, q, 0.70, 0.755, OR, FEUTRE if niv < 3 else Color("26408f"), 0.012)
	for i in 3:
		var a := PI * (0.2 + 0.3 * i)
		var c := Vector3(cos(a) * 0.86, 0.765, -0.38 + sin(a) * 0.50)
		m.tore_plat(c, 0.13, 0.011, OR2)
		carte(m, c.x * 0.72, 0.765, c.z - 0.16, 0.3 * (1 - i), i % 2 == 0)
		carte(m, c.x * 0.72 + 0.07, 0.772, c.z - 0.13, 0.3 * (1 - i) + 0.1, i % 2 == 1)
		jetons(m, c.x, 0.76, c.z, 2 + i, [ROUGE, Color("2f6fd0"), NOIR][i])
	b(m, 0.62, 0.81, -0.30, 0.20, 0.12, 0.26, NOIR)
	for i in 6:
		jetons(m, -0.28 + i * 0.105, 0.76, -0.30, 3, [ROUGE, Color("2f6fd0"), Color("2f9e63"), NOIR, OR, Color("7a3fb0")][i])
	carte(m, -0.05, 0.765, -0.10, 0, true)
	carte(m, 0.09, 0.765, -0.10, 0, false)
	for i in 3:
		tabouret(m, -1.0 + i, 1.02, VELOURS)


static func _roulette(m: Maille, niv: int) -> void:
	pied(m, -1.3, 0, 0.60, 0.26)
	pied(m, 0.2, 0, 0.60)
	pied(m, 1.4, 0, 0.60)
	plaque(m, rond_rect(3.9, 1.0, 0.36), 0.60, 0.74, BOIS, VELOURS.darkened(0.15), 0.03)
	plaque(m, rond_rect(3.66, 0.82, 0.28), 0.71, 0.755, OR, FEUTRE if niv < 3 else Color("26408f"), 0.012)
	# cylindre
	var o := Vector3(-1.32, 0.74, 0)
	var t := Transform3D(Basis(), o)
	m.tour(t, [Vector2(0.47, 0), Vector2(0.49, 0.10), Vector2(0.45, 0.13), Vector2(0.40, 0.09)], BOIS2, 28)
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		var cc := Color("2f9e63") if i == 0 else (ROUGE if i % 2 else NOIR)
		m.quad(o + Vector3(cos(a0) * 0.40, 0.095, sin(a0) * 0.40), o + Vector3(cos(a1) * 0.40, 0.095, sin(a1) * 0.40), o + Vector3(cos(a1) * 0.26, 0.055, sin(a1) * 0.26), o + Vector3(cos(a0) * 0.26, 0.055, sin(a0) * 0.26), cc, Vector3.UP)
	m.tour(t, [Vector2(0.26, 0.055), Vector2(0.10, 0.10), Vector2(0.05, 0.12), Vector2(0.04, 0.22), Vector2(0.07, 0.24), Vector2(0, 0.28)], OR, 18)
	m.sphere(o + Vector3(0.30, 0.10, 0.12), 0.03, Color.WHITE, 8, 5)
	# tapis de jeu
	for i in 12:
		for j in 3:
			b(m, -0.55 + i * 0.165, 0.757, -0.20 + j * 0.16, 0.145, 0.006, 0.14, ROUGE if (i + j) % 2 else NOIR)
	b(m, -0.70, 0.757, -0.04, 0.11, 0.006, 0.46, Color("2f9e63"))
	for i in 3:
		b(m, -0.30 + i * 0.66, 0.757, 0.30, 0.62, 0.006, 0.12, FEUTRE.lightened(0.12))
	for i in 7:
		jetons(m, m.alea.randf_range(-0.5, 1.2), 0.76, m.alea.randf_range(-0.2, 0.3), m.alea.randi_range(1, 5), [ROUGE, Color("2f6fd0"), OR, Color("7a3fb0")][i % 4])
	for i in 4:
		jetons(m, 1.45, 0.76, -0.24 + i * 0.12, 6, [ROUGE, Color("2f6fd0"), OR, Color("7a3fb0")][i])
		tabouret(m, -1.5 + i, 1.02, VELOURS)


static func _roue(m: Maille, niv: int) -> void:
	b(m, -0.5, 0.18, -0.5, 2.6, 0.36, 0.7, VELOURS)
	b(m, -0.5, 0.37, -0.5, 2.7, 0.05, 0.8, OR)
	m.cylindre(Vector3(-0.5, 0.3, -0.72), Vector3(-0.5, 1.6, -0.72), 0.14, 0.10, OR, 10)
	var o := Vector3(-0.5, 1.62, -0.52)
	var cols := [Color("ff5d6c"), Color("ffc94d"), Color("4fd0a5"), Color("5aa5ff"), Color("b678ff"), Color("ff9a4d")]
	var R := 1.12
	for i in 18:
		var a0 := TAU * i / 18.0
		var a1 := TAU * (i + 1) / 18.0
		m.tri(o + Vector3(0, 0, 0.04), o + Vector3(cos(a0) * R, sin(a0) * R, 0), o + Vector3(cos(a1) * R, sin(a1) * R, 0), lum(cols[i % 6], 0.35), Vector3.BACK)
		m.tri(o + Vector3(0, 0, -0.08), o + Vector3(cos(a0) * R, sin(a0) * R, -0.08), o + Vector3(cos(a1) * R, sin(a1) * R, -0.08), OR.darkened(0.3), Vector3.FORWARD)
		m.sphere(o + Vector3(cos(a0) * (R + 0.02), sin(a0) * (R + 0.02), 0.06), 0.045, lum(OR2, 0.95), 7, 5)
	m.tore(o, R + 0.02, 0.07, OR, 34, 8)
	m.sphere(o + Vector3(0, 0, 0.06), Vector3(0.18, 0.18, 0.09), OR2, 14, 8)
	m.tri(o + Vector3(-0.12, R + 0.22, 0.10), o + Vector3(0.12, R + 0.22, 0.10), o + Vector3(0, R - 0.08, 0.10), lum(Color.WHITE, 0.5), Vector3.BACK)
	for i in 4:
		b(m, -1.5 + i, 0.60, 0.14, 0.10, 0.10, 0.10, OR)
	b(m, 0, 0.56, 0.12, 3.8, 0.05, 0.12, OR)
	for i in niv - 1:
		m.sphere(o + Vector3(-0.3 + i * 0.6, R + 0.3, 0), 0.1, lum(OR2, 0.9), 9, 6)


static func _poker(m: Maille, niv: int) -> void:
	pied(m, -0.9, 0, 0.62, 0.3)
	pied(m, 0.9, 0, 0.62, 0.3)
	plaque(m, ellipse(1.9, 0.56), 0.62, 0.77, NOIR, NOIR.lightened(0.1), 0.05)
	plaque(m, ellipse(1.66, 0.42), 0.72, 0.775, OR, Color("7d1f3c") if niv < 3 else Color("26408f"), 0.012)
	for i in 5:
		carte(m, -0.26 + i * 0.13, 0.782, 0, 0, i % 2 == 0)
	for i in 7:
		var a := TAU * i / 7.0 + 0.4
		var p := Vector3(cos(a) * 1.2, 0.78, sin(a) * 0.28)
		carte(m, p.x, 0.782, p.z, a, i % 2 == 0)
		jetons(m, p.x + 0.16, 0.777, p.z, 2 + i % 4, [ROUGE, Color("2f6fd0"), OR, Color("2f9e63")][i % 4])
	jetons(m, 0.55, 0.777, 0.05, 7, OR)
	jetons(m, 0.65, 0.777, -0.06, 5, ROUGE)
	for i in 4:
		tabouret(m, -1.5 + i, 1.0, NOIR.lightened(0.12))
		if i != 2:
			tabouret(m, -1.5 + i, -1.0, NOIR.lightened(0.12))


static func _craps(m: Maille, niv: int) -> void:
	for x in [-1.4, 0.0, 1.4]:
		pied(m, x, 0, 0.55, 0.24)
	plaque(m, rond_rect(3.9, 1.04, 0.4), 0.52, 0.66, BOIS, FEUTRE if niv < 3 else Color("26408f"), 0.02)
	# rebord creux
	var ext := rond_rect(3.9, 1.04, 0.4)
	var inte := rond_rect(3.62, 0.78, 0.3)
	for i in ext.size():
		var j := (i + 1) % ext.size()
		var a := ext[i]
		var c := ext[j]
		var e := inte[i]
		var f := inte[j]
		var d := Vector3((a + c).x, 0, (a + c).y)
		m.quad(Vector3(a.x, 0.6, a.y), Vector3(c.x, 0.6, c.y), Vector3(c.x, 0.90, c.y), Vector3(a.x, 0.90, a.y), BOIS2, d)
		m.quad(Vector3(a.x, 0.90, a.y), Vector3(c.x, 0.90, c.y), Vector3(f.x, 0.90, f.y), Vector3(e.x, 0.90, e.y), OR, Vector3.UP)
		m.quad(Vector3(e.x, 0.6, e.y), Vector3(f.x, 0.6, f.y), Vector3(f.x, 0.90, f.y), Vector3(e.x, 0.90, e.y), FEUTRE.darkened(0.2), -d)
	for i in 6:
		b(m, -1.2 + i * 0.48, 0.662, -0.1, 0.42, 0.006, 0.26, CREME.darkened(0.05) if i % 2 else ROUGE)
	b(m, 0, 0.662, 0.2, 2.9, 0.006, 0.14, OR)
	for p in [Vector3(0.5, 0.71, 0.05), Vector3(0.72, 0.71, -0.12)]:
		b(m, p.x, p.y, p.z, 0.10, 0.10, 0.10, lum(ROUGE, 0.3), p.x)
		b(m, p.x, p.y + 0.052, p.z, 0.025, 0.004, 0.025, Color.WHITE, p.x)
	for i in 5:
		jetons(m, -1.4 + i * 0.12, 0.665, 0.0, 3 + i % 3, [ROUGE, Color("2f6fd0"), OR][i % 3])


static func _courses(m: Maille, _n: int) -> void:
	b(m, 0, 1.25, -1.2, 3.9, 2.5, 0.22, NOIR)
	b(m, 0, 2.52, -1.18, 4.0, 0.10, 0.34, OR)
	for i in 3:
		var x := -1.26 + i * 1.26
		b(m, x, 1.72, -1.08, 1.18, 1.05, 0.04, OR)
		b(m, x, 1.72, -1.055, 1.08, 0.95, 0.03, lum(Color("2f8f4e"), 0.5))
		b(m, x, 1.98, -1.04, 1.08, 0.42, 0.02, lum(Color("7fc4ff"), 0.5))
		for k in 3:
			var hx := x - 0.34 + k * 0.32 + 0.07 * i
			var hy := 1.52 + 0.09 * k
			b(m, hx, hy, -1.03, 0.20, 0.09, 0.02, lum([Color("7a4a2a"), Color("2a1f1a"), Color("d8c8b0")][k], 0.3))
			b(m, hx + 0.12, hy + 0.07, -1.03, 0.07, 0.10, 0.02, lum([Color("7a4a2a"), Color("2a1f1a"), Color("d8c8b0")][k], 0.3))
			b(m, hx, hy + 0.09, -1.028, 0.07, 0.09, 0.02, lum([ROUGE, OR2, Color("5aa5ff")][(k + i) % 3], 0.6))
			for q in [-0.07, 0.07]:
				b(m, hx + q, hy - 0.08, -1.03, 0.02, 0.08, 0.02, lum(Color("2a1f1a"), 0.3))
	for i in 9:
		b(m, -1.7 + i * 0.425, 0.92, -1.07, 0.36, 0.24, 0.03, lum([Color("ffb347"), Color("5ed0ff")][i % 2], 0.55))
	for r in 2:
		b(m, 0, 0.62, -0.1 + r - 0.5 + 0.1, 3.8, 0.05, 0.26, BOIS2)
		for i in 4:
			tabouret(m, -1.5 + i, 0.0 + r + 0.02, Color("2f5a4a"), 0.44)
			b(m, -1.5 + i, 0.30, -0.5 + r, 0.05, 0.6, 0.05, OR)


static func _baccara(m: Maille, niv: int) -> void:
	plaque(m, rond_rect(3.96, 2.9, 0.4), 0.0, 0.03, OR, Color("3a1748"), 0.05)
	pied(m, -1.0, 0, 0.62, 0.32)
	pied(m, 1.0, 0, 0.62, 0.32)
	var p := PackedVector2Array()
	for i in 25:
		var a := PI * i / 24.0
		p.append(Vector2(cos(a) * 1.9, -0.45 + sin(a) * 1.0))
	plaque(m, p, 0.62, 0.77, OR, OR2, 0.05)
	var q := PackedVector2Array()
	for v in p:
		q.append(Vector2(v.x * 0.9, -0.40 + (v.y + 0.45) * 0.84))
	plaque(m, q, 0.72, 0.785, OR, Color("4b1d6b") if niv < 3 else Color("0f5a55"), 0.012)
	for i in 4:
		var a := PI * (0.16 + 0.227 * i)
		var c := Vector3(cos(a) * 1.3, 0.79, -0.38 + sin(a) * 0.58)
		m.tore_plat(c, 0.14, 0.012, OR2)
		jetons(m, c.x, 0.787, c.z, 5 + i % 3, OR)
		jetons(m, c.x + 0.1, 0.787, c.z + 0.02, 3, Color("7a3fb0"))
	for i in 4:
		carte(m, -0.25 + i * 0.17, 0.79, -0.12, 0, i % 2 == 0)
	b(m, 0.8, 0.86, -0.28, 0.24, 0.15, 0.3, NOIR)
	for i in 4:
		_fauteuil(m, -1.5 + i, 1.05, Color("6b1f8a"))
	for x in [-1.85, 1.85]:
		for z in [-1.3, 1.35]:
			_potelet(m, x, z)
		m.cylindre(Vector3(x, 0.62, -1.3), Vector3(x, 0.5, 0.0), 0.03, 0.03, ROUGE, 7)
		m.cylindre(Vector3(x, 0.5, 0.0), Vector3(x, 0.62, 1.35), 0.03, 0.03, ROUGE, 7)


static func _potelet(m: Maille, x: float, z: float) -> void:
	m.tour(Transform3D(Basis(), Vector3(x, 0, z)), [Vector2(0.12, 0), Vector2(0.12, 0.03), Vector2(0.025, 0.05), Vector2(0.025, 0.66), Vector2(0.05, 0.70), Vector2(0, 0.76)], OR, 12)


static func _fauteuil(m: Maille, x: float, z: float, c: Color) -> void:
	b(m, x, 0.24, z, 0.56, 0.34, 0.50, c.darkened(0.15))
	b(m, x, 0.44, z, 0.44, 0.08, 0.42, c.lightened(0.08))
	b(m, x, 0.62, z + 0.25, 0.56, 0.52, 0.12, c)
	for s in [-1, 1]:
		b(m, x + s * 0.27, 0.48, z + 0.02, 0.08, 0.22, 0.46, c)
		b(m, x + s * 0.27, 0.60, z + 0.02, 0.09, 0.03, 0.46, OR)


static func _caisse(m: Maille) -> void:
	b(m, 0, 0.45, -0.32, 1.92, 0.90, 0.34, BOIS)
	b(m, 0, 0.92, -0.26, 1.96, 0.07, 0.50, CREME)
	for i in 4:
		b(m, -0.72 + i * 0.48, 0.45, -0.14, 0.38, 0.62, 0.03, BOIS2)
		b(m, -0.72 + i * 0.48, 0.45, -0.12, 0.24, 0.44, 0.02, OR)
	for x in [-0.93, 0.0, 0.93]:
		b(m, x, 1.45, -0.32, 0.07, 1.05, 0.10, OR)
	for i in 13:
		if i != 6:
			b(m, -0.81 + i * 0.135, 1.50, -0.32, 0.018, 0.80, 0.018, OR2)
	b(m, 0, 2.02, -0.32, 2.0, 0.30, 0.34, BOIS)
	b(m, 0, 2.02, -0.13, 1.8, 0.20, 0.03, lum(Color("ffd34d"), 0.8))
	for i in 5:
		m.tore(Vector3(-0.5 + i * 0.25, 2.02, -0.11), 0.055, 0.018, lum(BOIS, 0.1), 10, 5)
	b(m, 0, 0.95, -0.92, 1.9, 1.9, 0.10, BOIS.darkened(0.2))
	for i in 5:
		for j in 2:
			b(m, -0.7 + i * 0.35, 1.0 + j * 0.4, -0.85, 0.28, 0.30, 0.05, OR.darkened(0.12))
	for s in [-1, 1]:
		_buste(m, Vector3(s * 0.46, 0.55, -0.62), Color("8e2f3f"), s > 0)
		jetons(m, s * 0.46 - 0.2, 0.955, -0.24, 4, ROUGE)
		jetons(m, s * 0.46 - 0.08, 0.955, -0.24, 6, OR)


static func _buste(m: Maille, o: Vector3, c: Color, f: bool) -> void:
	m.tour(Transform3D(Basis(), o), [Vector2(0.14, 0), Vector2(0.17, 0.25), Vector2(0.10, 0.40), Vector2(0.05, 0.45)], c, 12)
	m.sphere(o + Vector3(0, 0.58, 0), 0.16, Color("f0c4a4") if f else Color("9c6a4a"), 14, 9)
	m.sphere(o + Vector3(0, 0.63, -0.03), Vector3(0.175, 0.15, 0.165), Color("5a3524") if f else Color("1f1718"), 14, 8)
	b(m, o.x, o.y + 0.40, o.z + 0.12, 0.09, 0.04, 0.03, NOIR)


static func _bar(m: Maille, niv: int) -> void:
	b(m, 0, 0.46, 0, 2.9, 0.92, 0.52, BOIS)
	for i in 6:
		b(m, -1.2 + i * 0.48, 0.46, 0.27, 0.36, 0.66, 0.03, BOIS2 if niv < 3 else VELOURS)
	b(m, 0, 0.10, 0.36, 2.9, 0.05, 0.05, OR)
	b(m, 0, 0.95, 0.03, 3.0, 0.08, 0.72, NOIR.lightened(0.06))
	b(m, 0, 0.955, 0.40, 3.0, 0.05, 0.03, lum(OR2, 0.7))
	# étagère à bouteilles au fond
	b(m, 0, 1.15, -1.40, 2.8, 2.3, 0.12, BOIS.darkened(0.15))
	b(m, 0, 1.55, -1.33, 2.5, 1.25, 0.03, lum(Color("ff9f5a"), 0.35))
	for j in 3:
		b(m, 0, 1.02 + j * 0.42, -1.26, 2.6, 0.04, 0.22, OR)
		for i in 11:
			var c: Color = [Color("3f9e63"), Color("c4303f"), Color("e8a13c"), Color("5aa5ff"), Color("d8d8e8"), Color("8a4fc0")][m.alea.randi() % 6]
			var h := m.alea.randf_range(0.18, 0.28)
			m.tour(Transform3D(Basis(), Vector3(-1.15 + i * 0.23, 1.04 + j * 0.42, -1.24)), [Vector2(0.05, 0), Vector2(0.05, h * 0.6), Vector2(0.018, h * 0.75), Vector2(0.018, h), Vector2(0, h)], lum(c, 0.25), 7)
	b(m, 0, 2.36, -1.36, 2.9, 0.12, 0.26, OR)
	for x in [-1.1, -0.2, 0.75]:
		m.tour(Transform3D(Basis(), Vector3(x, 0.99, 0.12)), [Vector2(0.05, 0), Vector2(0.01, 0.02), Vector2(0.01, 0.10), Vector2(0.07, 0.20)], lum(Color("ffd0a0"), 0.3), 9)
	m.cylindre(Vector3(1.2, 0.99, -0.05), Vector3(1.2, 1.30, -0.05), 0.05, 0.05, OR, 10)
	for i in 3:
		tabouret(m, -1.0 + i, 1.0, VELOURS, 0.60)


static func _wc(m: Maille) -> void:
	b(m, 0, 1.15, -0.5, 1.96, 2.3, 1.92, Color("2f5d6b"))
	b(m, 0, 2.33, -0.5, 2.02, 0.08, 1.98, OR)
	b(m, 0, 0.06, -0.5, 2.0, 0.12, 1.96, NOIR)
	for s in [-1, 1]:
		b(m, s * 0.5, 0.92, 0.47, 0.74, 1.70, 0.04, OR)
		b(m, s * 0.5, 0.90, 0.49, 0.64, 1.60, 0.04, Color("e9dcc3"))
		m.sphere(Vector3(s * 0.5 + 0.22, 0.90, 0.53), 0.035, OR, 8, 5)
		m.sphere(Vector3(s * 0.5, 1.45, 0.515), Vector3(0.07, 0.07, 0.01), lum(NOIR, 0.0), 10, 6)
		if s < 0:
			b(m, s * 0.5, 1.26, 0.515, 0.12, 0.24, 0.012, NOIR)
		else:
			m.tri(Vector3(0.5, 1.40, 0.52), Vector3(0.38, 1.14, 0.52), Vector3(0.62, 1.14, 0.52), NOIR, Vector3.BACK)
	b(m, 0, 2.06, 0.48, 1.3, 0.24, 0.05, lum(Color("9fe6ff"), 0.7))


static func _buffet(m: Maille, _n: int) -> void:
	b(m, 0, 0.40, 0, 3.9, 0.80, 0.78, CREME)
	for i in 14:
		b(m, -1.82 + i * 0.28, 0.42, 0.40, 0.14, 0.72, 0.03, CREME.darkened(0.08))
	b(m, 0, 0.82, 0, 3.96, 0.05, 0.84, OR)
	for i in 4:
		var x := -1.45 + i * 0.97
		m.tour(Transform3D(Basis(), Vector3(x, 0.85, 0)), [Vector2(0.36, 0), Vector2(0.38, 0.03), Vector2(0.30, 0.04)], Color("d8d8e4"), 18)
		match i:
			0:
				for k in 9:
					m.sphere(Vector3(x + m.alea.randf_range(-0.2, 0.2), 0.93 + k * 0.012, m.alea.randf_range(-0.18, 0.18)), 0.07, Color("ff8a6b"), 7, 5)
			1:
				m.tour(Transform3D(Basis(), Vector3(x, 0.88, 0)), [Vector2(0.28, 0), Vector2(0.28, 0.12), Vector2(0.20, 0.12), Vector2(0.20, 0.24), Vector2(0.12, 0.24), Vector2(0.12, 0.34), Vector2(0, 0.34)], Color("ffd9e0"), 18)
				m.sphere(Vector3(x, 1.25, 0), 0.05, ROUGE, 8, 5)
			2:
				m.sphere(Vector3(x, 0.98, 0), Vector3(0.24, 0.13, 0.16), Color("b5602f"), 14, 8)
				for s in [-1, 1]:
					m.sphere(Vector3(x + s * 0.2, 0.96, 0.1), Vector3(0.06, 0.05, 0.1), Color("c97a3f"), 8, 5)
			3:
				for k in 8:
					m.sphere(Vector3(x + m.alea.randf_range(-0.2, 0.2), 0.95 + (0.09 if k > 4 else 0.0), m.alea.randf_range(-0.18, 0.18)), 0.09, [Color("e8503f"), Color("ffc94d"), Color("7fbf4f"), Color("8a4fc0")][k % 4], 9, 6)
	m.tour(Transform3D(Basis(), Vector3(0, 0.85, -0.22)), [Vector2(0.08, 0), Vector2(0.03, 0.1), Vector2(0.03, 0.5)], OR, 9)
	for s in [-1, 0, 1]:
		m.sphere(Vector3(s * 0.14, 1.42, -0.22), Vector3(0.03, 0.06, 0.03), lum(Color("ffcf7a"), 1.0), 7, 5)


static func _distributeur(m: Maille) -> void:
	b(m, 0, 0.80, -0.55, 0.72, 1.60, 0.56, Color("2b4a9c"))
	b(m, 0, 1.15, -0.26, 0.54, 0.36, 0.04, lum(Color("9fe6ff"), 0.7))
	m.boite(Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0, 0.86, -0.24)), Vector3(0.5, 0.05, 0.22), Color("d8d8e4"))
	b(m, 0, 0.62, -0.26, 0.42, 0.06, 0.05, NOIR)
	b(m, 0.05, 0.62, -0.20, 0.24, 0.02, 0.12, Color("7fbf7a"))
	b(m, 0, 1.68, -0.55, 0.78, 0.20, 0.60, OR)
	b(m, 0, 1.68, -0.24, 0.62, 0.12, 0.03, lum(Color("ffd34d"), 0.8))


static func _coffre(m: Maille, niv: int) -> void:
	var c := [Color("5d6578"), Color("4a5570"), Color("8a6a2a")][niv - 1] as Color
	b(m, 0, 0.62, -0.04, 0.90, 1.16, 0.78, c)
	b(m, 0, 0.62, 0.37, 0.76, 1.0, 0.06, c.lightened(0.15))
	var t := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 0.66, 0.39))
	m.tour(t, [Vector2(0.24, 0), Vector2(0.24, 0.05), Vector2(0.18, 0.07), Vector2(0, 0.07)], OR, 20)
	for i in 5:
		var a := TAU * i / 5
		m.cylindre(Vector3(0, 0.66, 0.49), Vector3(cos(a) * 0.20, 0.66 + sin(a) * 0.20, 0.49), 0.022, 0.022, OR2, 6)
		m.sphere(Vector3(cos(a) * 0.2, 0.66 + sin(a) * 0.2, 0.49), 0.035, OR2, 7, 5)
	for s in [-1, 1]:
		for q in [-1, 1]:
			m.sphere(Vector3(s * 0.32, 0.62 + q * 0.42, 0.40), 0.035, OR, 7, 5)


static func _cameras(m: Maille) -> void:
	b(m, 0, 0.38, 0.05, 1.8, 0.76, 0.66, NOIR.lightened(0.08))
	b(m, 0, 0.78, 0.08, 1.9, 0.05, 0.78, BOIS2)
	b(m, 0, 1.38, -0.30, 1.9, 1.1, 0.10, NOIR)
	for i in 4:
		for j in 2:
			b(m, -0.69 + i * 0.46, 1.16 + j * 0.46, -0.23, 0.42, 0.40, 0.04, lum([Color("7fd0ff"), Color("8affc0"), Color("ffd27a")][(i + j * 2) % 3].darkened(0.25), 0.55))
	b(m, 0, 0.82, 0.22, 0.9, 0.03, 0.22, Color("d8d8e4"))
	m.cylindre(Vector3(0.75, 1.95, -0.3), Vector3(0.75, 2.10, -0.2), 0.03, 0.03, Color("d8d8e4"), 6)
	b(m, 0.75, 2.15, -0.08, 0.16, 0.16, 0.36, CREME)
	m.sphere(Vector3(0.75, 2.15, 0.12), 0.06, lum(ROUGE, 0.9), 8, 5)


static func _pause(m: Maille) -> void:
	b(m, -0.35, 0.25, -0.1, 1.2, 0.36, 0.64, Color("3f7f8c"))
	b(m, -0.35, 0.58, -0.38, 1.2, 0.56, 0.16, Color("4a93a0"))
	for s in [-1, 1]:
		b(m, -0.35 + s * 0.6, 0.42, -0.1, 0.14, 0.40, 0.66, Color("4a93a0"))
	b(m, -0.6, 0.55, -0.24, 0.32, 0.30, 0.12, OR2, 0.2)
	b(m, 0.66, 0.42, -0.15, 0.44, 0.84, 0.52, CREME)
	b(m, 0.66, 1.05, -0.2, 0.36, 0.42, 0.36, ROUGE)
	b(m, 0.66, 1.06, -0.01, 0.24, 0.20, 0.03, lum(Color("ffd27a"), 0.6))
	m.tour(Transform3D(Basis(), Vector3(0.62, 0.85, 0.02)), [Vector2(0.05, 0), Vector2(0.06, 0.11), Vector2(0.05, 0.11)], Color.WHITE, 9)


static func _scene(m: Maille, niv: int) -> void:
	b(m, 0, 0.18, -1.0, 3.96, 0.36, 1.96, BOIS)
	b(m, 0, 0.37, -1.0, 3.96, 0.03, 1.96, BOIS2.lightened(0.12))
	for i in 12:
		m.sphere(Vector3(-1.8 + i * 0.327, 0.40, -0.06), 0.055, lum(OR2, 0.95), 7, 5)
	# rideau
	for i in 26:
		var x := -1.88 + i * 0.15
		m.cylindre(Vector3(x, 0.38, -1.86), Vector3(x, 2.9, -1.86), 0.09, 0.09, VELOURS.lightened(0.05 * (i % 2)), 8)
	for s in [-1, 1]:
		b(m, s * 1.9, 1.7, -1.6, 0.14, 2.7, 0.6, OR)
	b(m, 0, 3.02, -1.62, 4.0, 0.34, 0.62, OR)
	for i in 9:
		m.sphere(Vector3(-1.6 + i * 0.4, 3.02, -1.28), 0.07, lum([Color("ff5d9a"), Color("5ed0ff"), OR2][i % 3], 0.95), 8, 5)
	m.cylindre(Vector3(-0.9, 0.38, -0.9), Vector3(-0.9, 1.35, -0.9), 0.02, 0.02, Color("d8d8e4"), 6)
	m.sphere(Vector3(-0.9, 1.40, -0.9), 0.06, NOIR.lightened(0.2), 9, 6)
	# piano et batterie
	b(m, 0.95, 0.85, -1.1, 1.1, 0.20, 0.75, NOIR)
	b(m, 0.95, 0.93, -0.70, 1.0, 0.05, 0.16, CREME)
	for q in [Vector2(0.5, -0.85), Vector2(1.4, -0.85), Vector2(0.95, -1.4)]:
		b(m, q.x, 0.56, q.y, 0.07, 0.40, 0.07, NOIR)
	for i in 8:
		tabouret(m, -1.5 + i % 4, 0.5 + i / 4, VELOURS, 0.44)
	if niv > 1:
		m.sphere(Vector3(0, 2.6, -0.9), 0.24, lum(Color("e8f0ff"), 0.6), 14, 9)


static func _pot(m: Maille, c: Color, r := 0.24, h := 0.32) -> void:
	m.tour(Transform3D(), [Vector2(0, 0), Vector2(r * 0.7, 0), Vector2(r, h), Vector2(r * 1.08, h + 0.03), Vector2(r * 0.9, h + 0.03), Vector2(r * 0.85, h - 0.03), Vector2(0, h - 0.03)], c, 16)


static func _feuille(m: Maille, o: Vector3, a: float, l: float, haut: float, larg: float, c: Color) -> void:
	var d := Vector3(cos(a), 0, sin(a))
	var w := Vector3(-sin(a), 0, cos(a)) * larg
	var p0 := o
	var n := 4
	for i in n:
		var u := float(i + 1) / n
		var p1 := o + d * l * u + Vector3.UP * (haut * sin(u * PI * 0.75) * 1.2)
		var w0 := w * sin(PI * clampf(float(i) / n + 0.08, 0, 1))
		var w1 := w * sin(PI * clampf(u, 0, 1) * 0.97 + 0.03)
		m.quad(p0 - w0, p0 + w0, p1 + w1, p1 - w1, m.varie(c, 0.04), Vector3.UP)
		m.quad(p0 - w0 - Vector3(0, 0.004, 0), p0 + w0 - Vector3(0, 0.004, 0), p1 + w1 - Vector3(0, 0.004, 0), p1 - w1 - Vector3(0, 0.004, 0), c.darkened(0.25), Vector3.DOWN)
		p0 = p1


static func _plante(m: Maille) -> void:
	_pot(m, OR)
	for i in 16:
		_feuille(m, Vector3(0, 0.30, 0), i * 2.4, m.alea.randf_range(0.28, 0.46), m.alea.randf_range(0.25, 0.65), 0.08, Color("3f9e5a"))


static func _palmier(m: Maille) -> void:
	_pot(m, Color("2f5d6b"), 0.30, 0.36)
	var p := Vector3(0, 0.3, 0)
	for i in 7:
		var q := p + Vector3(0.025, 0.24, 0.01)
		m.cylindre(p, q, 0.075 - i * 0.005, 0.06 - i * 0.004, Color("8a5f3f") if i % 2 else Color("9c6e4a"), 9)
		p = q
	for i in 11:
		_feuille(m, p, i * TAU / 11, 0.85, 0.22 if i % 2 else 0.05, 0.11, Color("4fae5f") if i % 2 else Color("3b8f55"))


static func _lampadaire(m: Maille) -> void:
	m.tour(Transform3D(), [Vector2(0.20, 0), Vector2(0.20, 0.04), Vector2(0.04, 0.10), Vector2(0.025, 0.2), Vector2(0.025, 1.45)], OR, 14)
	m.tour(Transform3D(), [Vector2(0.30, 1.38), Vector2(0.18, 1.78), Vector2(0.16, 1.78)], lum(Color("ffdf9a"), 0.85), 18)
	m.sphere(Vector3(0, 1.45, 0), 0.1, lum(Color("fff2c8"), 1.0), 9, 6)


static func _colonne(m: Maille) -> void:
	b(m, 0, 0.09, 0, 0.74, 0.18, 0.74, CREME)
	for i in 14:
		var a0 := TAU * i / 14
		m.cylindre(Vector3(cos(a0) * 0.20, 0.18, sin(a0) * 0.20), Vector3(cos(a0) * 0.18, 2.1, sin(a0) * 0.18), 0.06, 0.055, Color("efe3d2"), 7)
	m.tour(Transform3D(), [Vector2(0.24, 0.18), Vector2(0.32, 0.22), Vector2(0.27, 0.30)], OR, 18)
	m.tour(Transform3D(), [Vector2(0.24, 2.05), Vector2(0.36, 2.20), Vector2(0.36, 2.26)], OR, 18)
	b(m, 0, 2.32, 0, 0.78, 0.12, 0.78, CREME)


static func _banquette(m: Maille) -> void:
	b(m, 0, 0.22, 0.0, 1.8, 0.34, 0.66, VELOURS.darkened(0.12))
	b(m, 0, 0.42, 0.04, 1.7, 0.09, 0.60, VELOURS.lightened(0.05))
	b(m, 0, 0.66, -0.30, 1.8, 0.56, 0.16, VELOURS)
	for i in 6:
		m.sphere(Vector3(-0.72 + i * 0.29, 0.72, -0.21), 0.028, OR2, 7, 5)
	for s in [-1, 1]:
		m.tour(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(s * 0.88, 0.56, -0.36)), [Vector2(0, 0), Vector2(0.12, 0), Vector2(0.12, 0.70), Vector2(0, 0.70)], VELOURS, 12)


static func _aquarium(m: Maille) -> void:
	b(m, 0, 0.32, 0, 1.9, 0.64, 0.70, BOIS)
	b(m, 0, 0.66, 0, 1.96, 0.05, 0.76, OR)
	b(m, 0, 1.12, -0.05, 1.84, 0.88, 0.58, lum(Color("2f9fd0"), 0.5))
	b(m, 0, 0.74, 0.25, 1.8, 0.10, 0.03, lum(Color("f0d8a0"), 0.4))
	for i in 7:
		var x := -0.75 + i * 0.25
		m.cylindre(Vector3(x, 0.75, 0.26), Vector3(x + 0.04 * sin(i * 2.0), 0.95 + 0.1 * (i % 3), 0.26), 0.025, 0.01, lum(Color("4fd07a"), 0.4), 5)
	for i in 6:
		var o := Vector3(m.alea.randf_range(-0.75, 0.75), m.alea.randf_range(0.95, 1.45), 0.26)
		var c: Color = [Color("ff9a3c"), Color("ffd34d"), Color("ff5d9a")][i % 3]
		m.sphere(o, Vector3(0.085, 0.05, 0.02), lum(c, 0.6), 9, 6)
		m.tri(o + Vector3(-0.07, 0, 0.005), o + Vector3(-0.14, 0.05, 0.005), o + Vector3(-0.14, -0.05, 0.005), lum(c, 0.6), Vector3.BACK)
	b(m, 0, 1.60, 0, 1.96, 0.10, 0.76, OR)


static func _neon(m: Maille) -> void:
	m.tour(Transform3D(), [Vector2(0.28, 0), Vector2(0.28, 0.05), Vector2(0.05, 0.08), Vector2(0.05, 0.9)], NOIR.lightened(0.15), 12)
	b(m, 0, 1.45, 0, 0.84, 1.2, 0.10, NOIR)
	# flamant : un cou, un corps, une patte
	var pts := [Vector2(0.10, 1.90), Vector2(-0.02, 1.96), Vector2(-0.12, 1.86), Vector2(-0.08, 1.70), Vector2(0.02, 1.56), Vector2(-0.04, 1.42), Vector2(-0.18, 1.36)]
	for i in pts.size() - 1:
		m.cylindre(Vector3(pts[i].x, pts[i].y, 0.09), Vector3(pts[i + 1].x, pts[i + 1].y, 0.09), 0.03, 0.03, lum(Color("ff5dad"), 1.0), 7)
	m.sphere(Vector3(0.05, 1.36, 0.08), Vector3(0.24, 0.13, 0.03), lum(Color("ff5dad"), 0.95), 14, 7)
	m.cylindre(Vector3(0.05, 1.25, 0.09), Vector3(0.05, 0.95, 0.09), 0.018, 0.018, lum(Color("ffb0d8"), 1.0), 6)
	m.cylindre(Vector3(0.10, 1.90, 0.09), Vector3(0.18, 1.82, 0.09), 0.025, 0.01, lum(OR2, 1.0), 6)
	for q in [[Vector2(-0.38, 0.90), Vector2(0.38, 0.90)], [Vector2(0.38, 0.90), Vector2(0.38, 2.0)], [Vector2(0.38, 2.0), Vector2(-0.38, 2.0)], [Vector2(-0.38, 2.0), Vector2(-0.38, 0.90)]]:
		m.cylindre(Vector3(q[0].x, q[0].y, 0.08), Vector3(q[1].x, q[1].y, 0.08), 0.022, 0.022, lum(Color("4fd8ff"), 1.0), 6)


static func _statue(m: Maille) -> void:
	b(m, 0, 0.22, 0, 0.78, 0.44, 0.78, Color("3a3040"))
	b(m, 0, 0.46, 0, 0.84, 0.05, 0.84, OR)
	m.tour(Transform3D(), [Vector2(0.26, 0.48), Vector2(0.20, 0.8), Vector2(0.13, 1.15), Vector2(0.17, 1.40), Vector2(0.10, 1.55), Vector2(0.05, 1.62)], OR, 16)
	m.sphere(Vector3(0, 1.74, 0), 0.13, OR2, 14, 9)
	m.sphere(Vector3(0, 1.80, -0.05), Vector3(0.15, 0.12, 0.13), OR, 12, 7)
	m.cylindre(Vector3(0.14, 1.45, 0), Vector3(0.34, 1.80, 0.06), 0.045, 0.035, OR2, 8)
	m.cylindre(Vector3(0.34, 1.80, 0.06), Vector3(0.28, 2.12, 0.08), 0.035, 0.03, OR2, 8)
	m.cylindre(Vector3(-0.14, 1.45, 0), Vector3(-0.30, 1.15, 0.12), 0.045, 0.035, OR2, 8)
	m.tore(Vector3(0.26, 2.32, 0.08), 0.16, 0.035, lum(OR2, 0.4), 18, 7)
	for s in [-1, 1]:
		for i in 4:
			m.tri(Vector3(s * 0.08, 1.45, -0.12), Vector3(s * (0.45 - i * 0.05), 1.85 - i * 0.16, -0.24), Vector3(s * (0.36 - i * 0.05), 1.62 - i * 0.16, -0.20), OR2, Vector3(0, 0.2, 1))


static func _piano(m: Maille) -> void:
	var p := PackedVector2Array([Vector2(-0.85, 0.72), Vector2(-0.85, -0.55), Vector2(-0.70, -0.82), Vector2(-0.35, -0.88), Vector2(-0.05, -0.72), Vector2(0.12, -0.40), Vector2(0.45, -0.22), Vector2(0.80, -0.05), Vector2(0.85, 0.20), Vector2(0.85, 0.72)])
	plaque(m, p, 0.55, 0.80, NOIR, Color("4a2a2a"), 0.02)
	# couvercle ouvert
	for i in range(1, p.size() - 1):
		var f := func(q: Vector2) -> Vector3: return Vector3(-0.85 + (q.x + 0.85) * 0.72, 0.84 + (q.x + 0.85) * 0.66, q.y * 0.98)
		m.tri(f.call(p[0]), f.call(p[i]), f.call(p[i + 1]), NOIR.lightened(0.04), Vector3(-0.6, 0.7, 0))
		m.tri(f.call(p[0]) - Vector3(0, 0.02, 0), f.call(p[i]) - Vector3(0, 0.02, 0), f.call(p[i + 1]) - Vector3(0, 0.02, 0), BOIS, Vector3(0.6, -0.7, 0))
	m.cylindre(Vector3(0.6, 0.8, 0.45), Vector3(0.15, 1.52, 0.4), 0.02, 0.02, OR, 6)
	b(m, 0, 0.70, 0.80, 1.7, 0.10, 0.24, NOIR)
	for i in 21:
		b(m, -0.76 + i * 0.076, 0.76, 0.82, 0.068, 0.03, 0.18, CREME)
		if i % 7 != 2 and i % 7 != 6:
			b(m, -0.72 + i * 0.076, 0.785, 0.78, 0.035, 0.03, 0.10, NOIR)
	for q in [Vector2(-0.72, 0.6), Vector2(0.72, 0.6), Vector2(-0.55, -0.6)]:
		m.cylindre(Vector3(q.x, 0, q.y), Vector3(q.x, 0.56, q.y), 0.035, 0.06, OR, 9)


static func _fontaine(m: Maille) -> void:
	m.tour(Transform3D(), [Vector2(0.96, 0), Vector2(0.96, 0.30), Vector2(0.88, 0.36), Vector2(0.80, 0.30), Vector2(0.80, 0.24)], CREME, 30)
	m.tour(Transform3D(), [Vector2(0.82, 0.25), Vector2(0.0, 0.26)], lum(Color("4fc8e8"), 0.55), 30)
	m.tour(Transform3D(), [Vector2(0.20, 0.24), Vector2(0.12, 0.5), Vector2(0.14, 0.85), Vector2(0.52, 1.0), Vector2(0.54, 1.05), Vector2(0.48, 1.03)], OR, 24)
	m.tour(Transform3D(), [Vector2(0.49, 1.03), Vector2(0, 1.04)], lum(Color("6fe0f5"), 0.6), 24)
	m.tour(Transform3D(), [Vector2(0.10, 1.03), Vector2(0.06, 1.3), Vector2(0.24, 1.42), Vector2(0.25, 1.45), Vector2(0, 1.46)], OR, 18)
	for i in 14:
		var a := TAU * i / 14
		var d := Vector3(cos(a), 0, sin(a))
		var q := d * 0.50 + Vector3.UP * 1.05
		for k in 4:
			var u := (k + 1) / 4.0
			var q2 := d * (0.50 + 0.16 * u) + Vector3.UP * (1.05 + 0.10 * u - 0.90 * u * u)
			m.cylindre(q, q2, 0.022, 0.022, lum(Color("a8f0ff"), 0.7), 5)
			q = q2
	for i in 8:
		var a := TAU * i / 8
		m.cylindre(Vector3(0, 1.46, 0), Vector3(cos(a) * 0.12, 1.85, sin(a) * 0.12), 0.02, 0.008, lum(Color("c8f8ff"), 0.9), 5)
