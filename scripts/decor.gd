class_name Decor
extends Node3D
## Habillage 3D de chaque pièce jouable, montagne, lointains, mer.

const ZAV := 0.55
const ZAR := -1.9
const BOIS := [Color("c98d57"), Color("b87a48"), Color("d59c66"), Color("a96c3f")]
const TEINTES := [Color("e2574c"), Color("2f8f9d"), Color("f0b040"), Color("5b6fb5")]
const SABLE := Color("f6d9a0")
const MOUSSE := Color("8fbf6a")
const NEIGE := Color("f4fbff")

var mat: ShaderMaterial
var mat_brillant: ShaderMaterial
var mobiles: Array = []      # Node3D alignés sur Physique.mobiles
var mer: MeshInstance3D
var coquilles: Array = []
var _tournants: Array = []


func construire(niveau: Niveau, grain: Texture2D) -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/matiere.gdshader")
	mat.set_shader_parameter("grain", grain)
	mat_brillant = mat.duplicate()
	mat_brillant.set_shader_parameter("rugosite", 0.25)
	mat_brillant.set_shader_parameter("brillance", 0.6)
	var g := 10
	for p in niveau.pieces:
		g += 7
		var m := Maille.new(g)
		if p.skin == "":
			continue
		call("_h_" + p.skin, m, p)
		var i := m.instance(mat_brillant if p.skin in ["bouee", "baignoire", "glace", "meduse", "lanterne"] else mat)
		add_child(i)
		if p.has("mobile"):
			mobiles.append(i)
	_montagne()
	_lointains()
	_accessoires()
	_mer()
	for c in Niveau.COQUILLAGES:
		var m := Maille.new(3)
		_coquillage(m)
		var i := m.instance(mat_brillant)
		i.position = Vector3(c.x, c.y, 0.1)
		add_child(i)
		coquilles.append(i)


func animer(t: float) -> void:
	for i in coquilles.size():
		var n: MeshInstance3D = coquilles[i]
		n.rotation.y = t * 1.6 + i
		n.position.y = Niveau.COQUILLAGES[i].y + sin(t * 2.0 + i) * 0.08
	for a in _tournants:
		if a[1] == "z":
			a[0].rotation.z = sin(t * a[2] + a[3]) * a[4]
		elif a[1] == "y":
			a[0].rotation.y = t * a[2]
		elif a[1] == "vol":
			var u: float = t * a[2] + a[3]
			a[0].position = a[4] + Vector3(cos(u) * a[5], sin(u * 2.0) * 0.6, sin(u) * a[5] * 0.4)
			a[0].rotation.y = -u
			a[0].scale.y = 1.0 + 0.5 * sin(t * 7.0 + a[3])


func _rep(p: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3.BACK, deg_to_rad(p.rot)), Vector3(p.centre.x, p.centre.y, 0))


func _boue(p: Dictionary) -> Rect2:
	var r := Rect2(p.pts[0], Vector2.ZERO)
	for q in p.pts:
		r = r.expand(q)
	return r


# ---------- habillages ----------

func _strates(y: float) -> Array:
	if y < 24.0:
		return [Color("e08f63"), Color("d67c58"), Color("eba574"), Color("c96f55")]
	if y < 50.0:
		return [Color("c9785f"), Color("b5677a"), Color("d98f6e"), Color("a65d6e")]
	return [Color("8d84b0"), Color("7a78a8"), Color("a194b8"), Color("6c6f9e")]


func _h_sable(m: Maille, p: Dictionary) -> void:
	# la plage : large vague de dunes sous et derrière le chemin
	var nx := 64
	var nz := 26
	var pts: PackedVector2Array = p.pts
	var f := func(i: int, j: int) -> Vector3:
		var x := -60.0 + 130.0 * i / nx
		var z := 7.0 - 60.0 * pow(float(j) / nz, 1.6)
		var y := 0.0
		if x < -4.0: y = lerpf(0.0, 0.5, clampf((-4.0 - x) / 9.0, 0, 1))
		if x > 24.0: y = 0.3 * clampf((x - 24.0) / 7.0, 0, 1)
		var loin := clampf((absf(z) - 1.6) / 6.0, 0.0, 1.0)
		y += loin * (sin(x * 0.23 + z * 0.35) * 0.7 + sin(x * 0.11 - z * 0.21) * 1.0 - 0.8)
		y -= 0.04
		if z > 0.6: y -= (z - 0.6) * 0.12
		return Vector3(x, y, z)
	for i in nx:
		for j in nz:
			var a: Vector3 = f.call(i, j)
			var b: Vector3 = f.call(i + 1, j)
			var d: Vector3 = f.call(i + 1, j + 1)
			var e: Vector3 = f.call(i, j + 1)
			m.tri(a, b, d, m.varie(SABLE, 0.025), Vector3.UP)
			m.tri(a, d, e, m.varie(SABLE, 0.025), Vector3.UP)
	# tranche sous la plage
	m.quad(Vector3(-60, -0.8, 7), Vector3(70, -0.8, 7), Vector3(70, -30, 9), Vector3(-60, -30, 9), SABLE.darkened(0.12), Vector3.BACK)
	# étoiles de mer, galets, algues
	for i in 90:
		var x := m.alea.randf_range(-15, 30)
		var z := m.alea.randf_range(-7.0, -1.4) if i % 3 else m.alea.randf_range(0.9, 3.0)
		var y := -0.15 if z > 0 else 0.0
		if i % 4 == 0:
			_etoile(m, Vector3(x, y + 0.08, z), m.alea.randf_range(0.14, 0.26), m.varie(Color("f0705a"), 0.08))
		else:
			m.sphere(Vector3(x, y, z), Vector3(1, 0.6, 0.8) * m.alea.randf_range(0.07, 0.2), m.varie(Color("cdb4a4"), 0.1), 7, 4, false)


func _etoile(m: Maille, o: Vector3, r: float, col: Color) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		var b := TAU * (i + 1) / 10.0
		var ra := r if i % 2 == 0 else r * 0.42
		var rb := r if i % 2 == 1 else r * 0.42
		m.tri(o + Vector3.UP * r * 0.25, o + Vector3(cos(a) * ra, 0, sin(a) * ra), o + Vector3(cos(b) * rb, 0, sin(b) * rb), m.varie(col, 0.04), Vector3.UP)


func _h_roche(m: Maille, p: Dictionary) -> void:
	var r := _boue(p)
	var y := r.position.y
	var chap := SABLE if r.end.y < 9.0 else (MOUSSE if r.end.y < 60.0 else Color("b9c7a0"))
	var ys := y if r.size.y < 12.0 else r.get_center().y
	m.roche(p.pts, ZAV, ZAR - (3.0 if r.size.y > 12.0 else 0.0), _strates(ys), chap)
	_touffes(m, p, chap)


func _touffes(m: Maille, p: Dictionary, col: Color) -> void:
	var pts: PackedVector2Array = p.pts
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var e := (b - a)
		if -e.normalized().x < 0.7:
			continue
		for k in int(e.length() * 5.0):
			var q := a.lerp(b, m.alea.randf())
			var z := m.alea.randf_range(ZAR + 0.2, -0.55) if k % 4 else m.alea.randf_range(0.3, 0.5)
			var h := m.alea.randf_range(0.10, 0.30) if z < 0 else m.alea.randf_range(0.05, 0.12)
			var o := Vector3(q.x, q.y - 0.02, z)
			var inc := Vector3(m.alea.randf_range(-0.12, 0.12), h, m.alea.randf_range(-0.05, 0.08))
			var cc := m.varie(col.darkened(0.08), 0.08)
			m.tri(o + Vector3(-0.045, 0, 0), o + Vector3(0.045, 0, 0), o + inc, cc, Vector3.BACK)
			m.tri(o + Vector3(0, 0, -0.045), o + Vector3(0, 0, 0.045), o + inc, cc, Vector3.RIGHT)
			if k % 9 == 0 and z < 0 and col == MOUSSE:
				m.sphere(o + inc, 0.055, [Color("ffd166"), Color("ff8fa3"), Color("fff3e0")][k % 3], 6, 4, false)


func _h_barque(m: Maille, p: Dictionary) -> void:
	m.bandes(p.pts, 0.42, [Color("3a9aa6"), Color("46a9b3"), Color("3a9aa6"), Color("f3ead8")], ZAV, ZAR, Color("f3ead8"), 0.05, 0.9)
	for i in 5:
		var x := 15.4 + i * 1.05
		m.tore(Vector3(x, 0.55 + i * 0.34, ZAV + 0.06), 0.11, 0.035, Color("f3ead8"), 12, 6)


func _h_coque(m: Maille, p: Dictionary) -> void:
	m.bandes(p.pts, 0.55, [Color("8e4a3f"), Color("a1574a"), Color("8e4a3f"), Color("a1574a"), Color("2d4a63"), Color("34566f"), Color("2d4a63"), Color("34566f"), Color("e9dcc3"), Color("2d4a63"), Color("34566f")], ZAV, ZAR - 1.5, Color("c39a6b"), 0.045)
	for x in [1.4, 3.9, 6.4, 8.9, 11.4]:
		var y := 10.75
		m.tore(Vector3(x, y, ZAV + 0.08), 0.34, 0.075, Color("d9b36a"), 18, 8)
		m.sphere(Vector3(x, y, ZAV + 0.02), Vector3(0.31, 0.31, 0.07), Color(1.0, 0.86, 0.5, 0.45), 14, 6)
	# trou béant, membrures
	for i in 5:
		m.bloc(Transform3D.IDENTITY, 2.2 + i * 0.5, 9.75 - i * 0.12, ZAV + 0.03, 0.12, 0.8 - absf(i - 2) * 0.2, 0.05, Color("241a22"), 0.12)
	# bastingage à l'arrière-plan
	for i in 11:
		var x := 0.4 + i * 1.22
		var y := _haut(p.pts, x)
		m.cylindre(Vector3(x, y - 0.1, -2.9), Vector3(x, y + 0.75, -2.9), 0.05, 0.05, Color("e9dcc3"), 6)
	m.cylindre(Vector3(3.0, 11.0, -2.3), Vector3(1.4, 21.0, -2.6), 0.2, 0.1, Color("a9744a"), 8)
	m.cylindre(Vector3(-0.8, 17.4, -2.5), Vector3(4.4, 18.1, -2.5), 0.09, 0.07, Color("a9744a"), 8)
	# voile en lambeaux
	for i in 6:
		var x0 := -0.6 + i * 0.8
		var y0 := 17.4 + i * 0.105
		var h := 2.0 + sin(i * 2.1) * 0.9
		m.quad(Vector3(x0, y0, -2.5), Vector3(x0 + 0.8, y0 + 0.1, -2.5), Vector3(x0 + 0.75, y0 - h, -2.2), Vector3(x0 + 0.05, y0 - h - 0.3, -2.25), m.varie(Color("f5e6cf"), 0.03), Vector3.BACK)
		m.quad(Vector3(x0, y0, -2.52), Vector3(x0 + 0.8, y0 + 0.1, -2.52), Vector3(x0 + 0.75, y0 - h, -2.22), Vector3(x0 + 0.05, y0 - h - 0.3, -2.27), Color("d8c4aa"), Vector3.FORWARD)


func _haut(pts: PackedVector2Array, x: float) -> float:
	var y := -99.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if (a.x - x) * (b.x - x) <= 0.0 and absf(a.x - b.x) > 0.001:
			y = maxf(y, lerpf(a.y, b.y, (x - a.x) / (b.x - a.x)))
	return y


func _h_cabine(m: Maille, p: Dictionary) -> void:
	m.bandes(p.pts, 0.4, [Color("f3ead8"), Color("e8dcc6")], ZAV - 0.05, ZAR, Color("d9574a"), 0.02)
	for x in [7.6, 9.0]:
		m.bloc(Transform3D.IDENTITY, x, 12.95, ZAV - 0.01, 0.9, 0.72, 0.1, Color("7a4a35"))
		m.bloc(Transform3D.IDENTITY, x, 12.95, ZAV + 0.04, 0.72, 0.54, 0.06, Color(1.0, 0.84, 0.48, 0.5))
		m.bloc(Transform3D.IDENTITY, x, 12.95, ZAV + 0.08, 0.05, 0.54, 0.03, Color("7a4a35"))


func _h_bois(m: Maille, p: Dictionary) -> void:
	_planches(m, p, BOIS)
	m.cylindre(Vector3(1.4, 15.4, -1.2), Vector3(1.9, 19.6, -2.4), 0.035, 0.035, Color("e8d3a8"), 5)


func _planches(m: Maille, p: Dictionary, cols: Array) -> void:
	var r := _rep(p)
	var l: float = p.taille.x
	var h: float = p.taille.y
	var k := maxi(2, int(round(l / 0.62)))
	var w := l / k
	for i in k:
		m.bloc(r, -l / 2 + w * (i + 0.5), h * 0.5 - 0.07, (ZAV + ZAR) / 2 + m.alea.randf_range(-0.05, 0.05), w - 0.04, 0.14, ZAV - ZAR + 0.1, m.varie(cols[i % cols.size()], 0.04))
	m.bloc(r, 0, -0.07, ZAV - 0.15, l, h - 0.14, 0.16, cols[1].darkened(0.25))
	m.bloc(r, 0, -0.07, ZAR + 0.2, l, h - 0.14, 0.16, cols[1].darkened(0.3))


func _h_ponton(m: Maille, p: Dictionary) -> void:
	_planches(m, p, BOIS)
	var r := _rep(p)
	var l: float = p.taille.x
	for i in 4:
		var x := -l / 2 + 0.5 + i * (l - 1.0) / 3.0
		var o := r * Vector3(x, -0.1, -1.3)
		var prof := 9.0 if p.centre.y < 12.0 else 4.6
		m.cylindre(o - Vector3(0, prof, 0), o + Vector3(0, 0.0, 0), 0.17, 0.14, Color("8a5a3c"), 8)
		if i < 3 and prof > 5.0:
			m.cylindre(o - Vector3(0, 2.5, 0), o + Vector3((l - 1.0) / 3.0, -0.3, 0), 0.07, 0.07, Color("7b4f35"), 6)


func _h_caisse(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	var l: float = p.taille.x
	var h: float = p.taille.y
	var z := -0.15
	var d := 1.1
	var c1: Color = m.varie(BOIS[m.alea.randi() % 4], 0.03)
	m.bloc(r, 0, 0, z, l - 0.06, h - 0.06, d - 0.06, c1.darkened(0.12))
	var k := maxi(3, int(l / 0.3))
	for i in k:
		m.bloc(r, -l / 2 + l * (i + 0.5) / k, 0, z + d / 2, l / k - 0.03, h - 0.1, 0.05, m.varie(c1, 0.04))
	var e := 0.13
	for s in [-1, 1]:
		m.bloc(r, 0, s * (h - e) / 2, z + d / 2 + 0.04, l, e, 0.06, c1.lightened(0.18))
		m.bloc(r, s * (l - e) / 2, 0, z + d / 2 + 0.04, e, h, 0.06, c1.lightened(0.18))
		m.bloc(r, s * (l - 0.05) / 2, 0, z, 0.05, h, d, c1)
	m.bloc(r, 0, (h - 0.05) / 2, z, l, 0.05, d, c1.lightened(0.1))
	m.bloc(r, 0, 0, z + d / 2 + 0.035, e, sqrt(l * l + h * h) - 0.25, 0.05, c1.lightened(0.12), atan2(l, h))


func _h_casier(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	var l: float = p.taille.x
	var h: float = p.taille.y
	m.bloc(r, 0, 0, -0.15, l - 0.2, h - 0.2, 0.9, Color("4a3a3f"))
	for i in 5:
		m.bloc(r, -l / 2 + l * (i + 0.5) / 5, 0, 0.36, 0.09, h, 0.07, m.varie(BOIS[0], 0.05))
		m.bloc(r, -l / 2 + l * (i + 0.5) / 5, h / 2 - 0.03, -0.15, 0.12, 0.06, 1.1, m.varie(BOIS[2], 0.05))
	for s in [-1, 0, 1]:
		m.bloc(r, 0, s * (h / 2 - 0.04), 0.40, l, 0.08, 0.06, BOIS[3])


func _h_bouee(m: Maille, p: Dictionary) -> void:
	var o := Vector3(p.centre.x, p.centre.y, 0)
	m.sphere(o, p.rayon, [Color("e8503f"), Color("e8503f"), Color("e8503f"), Color("fff4e2"), Color("fff4e2"), Color("e8503f"), Color("e8503f"), Color("e8503f")], 22, 12)
	m.tore(o + Vector3(0, p.rayon + 0.08, 0), 0.13, 0.04, Color("8c8c96"), 12, 6)
	m.cylindre(o + Vector3(0, p.rayon + 0.1, -0.1), o + Vector3(0.3, 9.0, -2.0), 0.035, 0.035, Color("e8d3a8"), 5)


func _h_conteneur(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	var l: float = p.taille.x
	var h: float = p.taille.y
	var col: Color = TEINTES[p.teinte]
	var d := ZAV - ZAR
	var z := (ZAV + ZAR) / 2
	m.bloc(r, 0, 0, z, l - 0.08, h - 0.08, d - 0.1, col.darkened(0.1))
	var k := int(l / 0.24)
	for i in k:
		if i % 2 == 0:
			m.bloc(r, -l / 2 + l * (i + 0.5) / k, 0, ZAV - 0.02, l / k, h - 0.3, 0.09, m.varie(col, 0.03))
	for s in [-1, 1]:
		m.bloc(r, 0, s * (h - 0.16) / 2, z, l, 0.16, d + 0.06, col.lightened(0.12))
		m.bloc(r, s * (l - 0.16) / 2, 0, z, 0.16, h, d + 0.06, col.lightened(0.12))
	for i in 4:
		m.bloc(r, m.alea.randf_range(-l / 2 + 0.5, l / 2 - 0.5), -h / 2 + 0.3, ZAV + 0.03, m.alea.randf_range(0.15, 0.4), m.alea.randf_range(0.2, 0.5), 0.02, Color("8a4b34"))
	# chaînes vers le haut
	for s in [-1, 1]:
		var o := r * Vector3(s * (l / 2 - 0.3), h / 2, -1.4)
		m.cylindre(o, o + Vector3(-s * 1.0, 7.0, -6.0), 0.05, 0.05, Color("5b5560"), 5)


func _h_pneu(m: Maille, p: Dictionary) -> void:
	var o := Vector3(p.centre.x, p.centre.y, 0)
	m.tore(o, p.rayon - 0.24, 0.24, Color("3b3a45"), 26, 10)
	m.tore(o + Vector3(0, 0, 0.17), p.rayon - 0.26, 0.05, Color("f4eee2"), 26, 6)
	for i in 26:
		var a := TAU * i / 26
		m.boite(Transform3D(Basis(Vector3.BACK, a), o + Vector3(cos(a), sin(a), 0) * (p.rayon - 0.01)), Vector3(0.05, 0.08, 0.34), Color("2c2b34"))


func _h_treuil(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	m.bloc(r, 0, 0, -0.3, p.taille.x, p.taille.y, 1.5, Color("e8a93a"))
	m.bloc(r, 0, 0, ZAV - 0.08, p.taille.x * 0.8, p.taille.y * 0.3, 0.08, Color("3b3a45"))
	var o := r * Vector3(0, p.taille.y / 2, -0.8)
	if p.taille.y < 0.7:
		m.cylindre(o, o + Vector3(0.6, 4.5, -1.6), 0.05, 0.05, Color("5b5560"), 5)


func _h_fleche(m: Maille, p: Dictionary) -> void:
	var a := Vector2(17.55, 30.65)
	var b := Vector2(3.8, 32.05)
	var u := (b - a).normalized()
	var w := Vector2(-u.y, u.x) * 0.22
	var jaune := Color("f2b63c")
	for z in [ZAV - 0.1, ZAR + 0.5]:
		for s in [-1.0, 1.0]:
			m.cylindre(_v(a + w * s, z), _v(b + w * s, z), 0.075, 0.075, jaune, 8)
		var k := 22
		for i in k:
			var q := a.lerp(b, float(i) / k)
			var q2 := a.lerp(b, float(i + 1) / k)
			var s := 1.0 if i % 2 else -1.0
			m.cylindre(_v(q + w * s, z), _v(q2 - w * s, z), 0.04, 0.04, jaune.darkened(0.15), 6)
	var pl := Maille.rentrer(p.pts, 0.06)
	m.extrude(pl, ZAV - 0.2, ZAR + 0.6, jaune.darkened(0.3), Color("d99a34"), 0.02)
	# mât, contrepoids et câbles derrière le chemin
	for x in [19.6, 21.0]:
		for z in [-3.0, -4.4]:
			m.cylindre(Vector3(x, 6.0, z), Vector3(x, 37.0, z), 0.09, 0.09, jaune, 6)
	for i in 21:
		var y := 6.0 + i * 1.5
		m.cylindre(Vector3(19.6, y, -3.0), Vector3(21.0, y + 1.5, -3.0), 0.05, 0.05, jaune.darkened(0.12), 5)
		m.cylindre(Vector3(21.0, y, -3.0), Vector3(19.6, y + 1.5, -3.0), 0.05, 0.05, jaune.darkened(0.2), 5)
	m.cylindre(Vector3(20.3, 37.0, -3.6), Vector3(4.6, 32.2, -1.2), 0.04, 0.04, Color("5b5560"), 5)
	m.cylindre(Vector3(20.3, 37.0, -3.6), Vector3(12.0, 31.5, -1.2), 0.04, 0.04, Color("5b5560"), 5)
	m.boite(Transform3D(Basis(), Vector3(20.3, 33.2, -3.4)), Vector3(2.0, 2.0, 1.8), Color("e2574c"))
	m.boite(Transform3D(Basis(), Vector3(20.3, 33.4, -2.45)), Vector3(1.4, 1.0, 0.1), Color(1.0, 0.86, 0.5, 0.5))


func _v(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


func _h_baignoire(m: Maille, p: Dictionary) -> void:
	m.extrude(p.pts, ZAV - 0.05, ZAR + 0.5, Color("fbf6ee"), Color("ffffff"), 0.06, 0.01)
	for x in [-7.0, -3.9]:
		m.sphere(Vector3(x, 36.42, ZAV - 0.05), 0.2, Color("e4b650"), 10, 6)
	m.cylindre(Vector3(-7.4, 37.6, -1.0), Vector3(-7.4, 38.5, -1.0), 0.07, 0.07, Color("e4b650"), 8)
	m.cylindre(Vector3(-7.4, 38.5, -1.0), Vector3(-6.7, 38.5, -1.0), 0.07, 0.07, Color("e4b650"), 8)
	for i in 26:
		m.sphere(Vector3(m.alea.randf_range(-6.7, -4.2), 36.72 + m.alea.randf() * 0.12, m.alea.randf_range(-1.3, 0.3)), m.alea.randf_range(0.08, 0.2), Color("eaf7ff"), 8, 5)


func _h_armoire(m: Maille, p: Dictionary) -> void:
	m.bandes(p.pts, 0.52, [Color("5fa896"), Color("69b3a0")], ZAV - 0.05, ZAR + 0.2, Color("8fd0bd"), 0.01)
	for y in [36.75, 38.3, 39.55]:
		m.bloc(Transform3D.IDENTITY, 5.75, y, ZAV, 1.7, 0.8, 0.08, Color("7cc4b0"))
		m.sphere(Vector3(5.75, y, ZAV + 0.1), 0.09, Color("e4b650"), 10, 6)
	# linge qui dépasse des tiroirs
	m.bloc(Transform3D.IDENTITY, 4.1, 37.86, -0.6, 0.6, 0.12, 0.9, Color("ffb4a2"))
	m.bloc(Transform3D.IDENTITY, 4.25, 39.26, -0.7, 0.5, 0.12, 0.8, Color("a8dadc"))


func _h_piano(m: Maille, p: Dictionary) -> void:
	m.extrude(p.pts, ZAV - 0.05, ZAR + 0.2, Color("4a2f3c"), Color("5d3d4c"), 0.06, 0.015)
	var I := Transform3D.IDENTITY
	for i in 10:
		m.bloc(I, 8.2, 39.78, ZAV - 0.25 - i * 0.2, 0.85, 0.07, 0.18, Color("fbf6ee"))
		if i % 7 != 2 and i % 7 != 6:
			m.bloc(I, 8.4, 39.85, ZAV - 0.35 - i * 0.2, 0.45, 0.07, 0.09, Color("1f1a22"))
	m.bloc(I, 10.0, 40.6, ZAV, 1.5, 1.1, 0.06, Color("5d3d4c"))
	m.bloc(I, 9.75, 37.8, ZAV, 2.0, 2.2, 0.06, Color("5d3d4c"))
	for x in [9.5, 10.5]:
		m.cylindre(Vector3(x, 41.4, -1.2), Vector3(x, 41.9, -1.2), 0.06, 0.05, Color("fbf6ee"), 8)
		m.sphere(Vector3(x, 42.02, -1.2), Vector3(0.05, 0.12, 0.05), Color(1.0, 0.75, 0.35, 0.0), 8, 6)


func _h_matelas(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	var k := 9
	for i in k:
		m.bloc(r, -p.taille.x / 2 + p.taille.x * (i + 0.5) / k, 0, -0.65, p.taille.x / k + 0.005, p.taille.y - 0.02 * (i % 2), 2.2, Color("fff4e2") if i % 2 else Color("7fb7d6"))
	m.bloc(r, 1.1, 0.42, -1.15, 0.7, 0.26, 1.1, Color("ffd9c9"))


func _h_livre(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	var col: Color = [Color("d9574a"), Color("3f8f7f"), Color("e0a13c"), Color("5a67b0")][p.teinte]
	var l: float = p.taille.x
	var h: float = p.taille.y
	m.bloc(r, 0.04, 0, -0.6, l - 0.12, h - 0.12, 1.9, Color("fbf1dc"))
	for s in [-1, 1]:
		m.bloc(r, 0, s * (h / 2 - 0.05), -0.6, l, 0.1, 2.05, col)
	m.bloc(r, -l / 2 + 0.05, 0, -0.6, 0.1, h, 2.05, col.darkened(0.1))
	for i in 4:
		m.bloc(r, 0.04, -h / 2 + 0.16 + i * 0.09, 0.355, l - 0.14, 0.018, 0.01, Color("d8c8a8"))
	if p.teinte == 0:
		m.cylindre(r * Vector3(0.4, -h / 2, -0.8), Vector3(p.centre.x + 0.4, p.centre.y - 6.0, -2.6), 0.05, 0.05, Color("e8d3a8"), 5)
	m.cylindre(r * Vector3(0.7, h / 2 - 0.1, -1.2), r * Vector3(0.9, 7.0, -2.6), 0.03, 0.03, Color("e8d3a8"), 5)


func _h_parapluie(m: Maille, p: Dictionary) -> void:
	var o := Vector3(2.6, 46.7, -0.5)
	var cols := []
	for i in 12:
		cols.append(Color("e2574c") if i % 2 else Color("fff4e2"))
	var na := 6
	for i in 12:
		var a0 := TAU * i / 12
		var a1 := TAU * (i + 1) / 12
		for j in na:
			var b0 := PI / 2 * j / na
			var b1 := PI / 2 * (j + 1) / na
			var f := func(a: float, b: float) -> Vector3: return o + Vector3(cos(a) * cos(b) * 1.7, sin(b) * 1.1, sin(a) * cos(b) * 1.5)
			m.quad(f.call(a0, b0), f.call(a1, b0), f.call(a1, b1), f.call(a0, b1), cols[i], (f.call((a0 + a1) / 2, (b0 + b1) / 2) - o))
	m.cylindre(o + Vector3(0, -2.4, 0), o + Vector3(0, 1.35, 0), 0.05, 0.05, Color("7a4a35"), 8)
	m.tore(o + Vector3(0.18, -2.4, 0), 0.18, 0.055, Color("7a4a35"), 14, 6)


func _h_horloge(m: Maille, p: Dictionary) -> void:
	var o := Vector3(p.centre.x, p.centre.y, -0.3)
	var R: float = p.rayon
	var t := Transform3D(Basis(Vector3.RIGHT, PI / 2), o)
	m.tour(t, [Vector2(0, -0.6), Vector2(R, -0.6)], Color("b5823c"), 30, false)
	m.tour(t, [Vector2(R, -0.6), Vector2(R, 0.6)], Color("e4b650"), 30)
	m.tour(t, [Vector2(R, 0.6), Vector2(R * 0.84, 0.66), Vector2(R * 0.82, 0.58)], Color("f2cc70"), 30, false)
	m.tour(t, [Vector2(R * 0.84, 0.58), Vector2(0, 0.58)], Color("fff8e8"), 30, false)
	for i in 12:
		var a := TAU * i / 12
		m.boite(Transform3D(Basis(Vector3.BACK, a), o + Vector3(cos(a) * R * 0.7, sin(a) * R * 0.7, 0.6)), Vector3(0.12, 0.035, 0.02), Color("3b2f3f"))
	m.boite(Transform3D(Basis(Vector3.BACK, 0.9), o + Vector3(0.12, 0.17, 0.62)), Vector3(0.5, 0.06, 0.02), Color("3b2f3f"))
	m.boite(Transform3D(Basis(Vector3.BACK, 2.3), o + Vector3(-0.18, 0.2, 0.63)), Vector3(0.62, 0.04, 0.02), Color("d9574a"))
	m.cylindre(o + Vector3(0, R, -0.3), o + Vector3(0.2, 8.0, -2.0), 0.05, 0.05, Color("e4b650"), 5)


func _h_phare(m: Maille, p: Dictionary) -> void:
	m.bandes(p.pts, 1.85, [Color("fbf1e2"), Color("e2574c")], ZAV, ZAR, Color("fbf1e2"), 0.0)
	# rondeur : panneaux verticaux légèrement plus clairs, fenêtres
	for y in [55.9, 59.1, 62.2]:
		m.sphere(Vector3(0, y + 0.45, ZAV), Vector3(0.5, 0.5, 0.1), Color("7a4a35"), 16, 8)
		m.bloc(Transform3D.IDENTITY, 0, y, ZAV + 0.02, 1.0, 0.95, 0.14, Color("7a4a35"))
		m.sphere(Vector3(0, y + 0.42, ZAV + 0.07), Vector3(0.38, 0.38, 0.08), Color(1.0, 0.82, 0.45, 0.4), 16, 8)
		m.bloc(Transform3D.IDENTITY, 0, y, ZAV + 0.09, 0.76, 0.85, 0.08, Color(1.0, 0.82, 0.45, 0.4))
		m.bloc(Transform3D.IDENTITY, 0, y - 0.55, ZAV + 0.12, 1.3, 0.14, 0.3, Color("fbf1e2"))
	m.bloc(Transform3D.IDENTITY, 1.7, 53.75, ZAV + 0.03, 0.9, 1.6, 0.1, Color("3a7f8c"))
	m.sphere(Vector3(1.4, 53.7, ZAV + 0.12), 0.06, Color("e4b650"), 8, 5)


func _h_galerie(m: Maille, p: Dictionary) -> void:
	m.extrude(p.pts, ZAV + 0.1, ZAR - 0.2, Color("3d4a5e"), Color("56657c"), 0.05)
	for i in 9:
		var x := -3.3 + i * 0.825
		m.cylindre(Vector3(x, 64.4, ZAR - 0.1), Vector3(x, 65.35, ZAR - 0.1), 0.04, 0.04, Color("3d4a5e"), 6)
	m.cylindre(Vector3(-3.4, 65.35, ZAR - 0.1), Vector3(3.4, 65.35, ZAR - 0.1), 0.06, 0.06, Color("3d4a5e"), 6)


func _h_lanterne(m: Maille, _p: Dictionary) -> void:
	var I := Transform3D.IDENTITY
	m.bloc(I, 0, 65.35, -0.65, 2.5, 1.85, 2.1, Color(1.0, 0.88, 0.55, 0.25))
	for i in 5:
		m.bloc(I, -1.25 + i * 0.625, 65.35, 0.42, 0.09, 1.9, 0.08, Color("3d4a5e"))
	for y in [64.5, 65.4, 66.25]:
		m.bloc(I, 0, y, 0.42, 2.6, 0.1, 0.09, Color("3d4a5e"))
	m.extrude(PackedVector2Array([Vector2(-1.7, 66.4), Vector2(-1.3, 66.3), Vector2(1.3, 66.3), Vector2(1.7, 66.4), Vector2(1.6, 66.7), Vector2(0.5, 67.8), Vector2(0.2, 68.3), Vector2(-0.2, 68.3), Vector2(-0.5, 67.8), Vector2(-1.6, 66.7)]), ZAV + 0.05, ZAR + 0.1, Color("e2574c"), Color("ef6f60"), 0.1)


func _h_glace(m: Maille, p: Dictionary) -> void:
	var s := [Color(0.55, 0.80, 0.93, 0.93), Color(0.45, 0.72, 0.90, 0.93), Color(0.66, 0.88, 0.96, 0.93), Color(0.50, 0.70, 0.92, 0.93)]
	m.roche(p.pts, ZAV, ZAR, s, NEIGE, 0.7)
	var pts: PackedVector2Array = p.pts
	# stalactites
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		if (b - a).normalized().x > 0.75:
			for k in int(a.distance_to(b) * 2.2):
				var q := a.lerp(b, m.alea.randf())
				var z := m.alea.randf_range(-1.4, 0.35)
				m.cylindre(Vector3(q.x, q.y - m.alea.randf_range(0.3, 1.0), z), Vector3(q.x, q.y + 0.1, z), 0.0, m.alea.randf_range(0.05, 0.12), Color(0.75, 0.93, 1.0, 0.85), 6)


func _h_traineau(m: Maille, p: Dictionary) -> void:
	m.bandes(p.pts, 0.25, [Color("d9574a"), Color("e87060")], ZAV - 0.1, ZAR + 0.6, Color("e4b650"), 0.03)
	m.cylindre(Vector3(4.6, 78.9, -1.0), Vector3(3.6, 86.0, -2.4), 0.04, 0.04, Color("e8d3a8"), 5)
	m.cylindre(Vector3(7.0, 78.9, -1.0), Vector3(7.6, 86.0, -2.4), 0.04, 0.04, Color("e8d3a8"), 5)


func _h_nuage(m: Maille, p: Dictionary) -> void:
	var r := _boue(p)
	m.extrude(Maille.rentrer(p.pts, 0.12), 0.35, -1.3, Color(1.0, 0.93, 0.97, 0.8), Color(1, 0.98, 1, 0.8), 0.1, 0.0)
	var k := int(r.size.x * 7)
	for i in k:
		var x := r.position.x + r.size.x * (i + 0.5) / k
		var y := _haut(p.pts, clampf(x, r.position.x + 0.05, r.end.x - 0.05))
		var rad := m.alea.randf_range(0.34, 0.6) * (0.6 + 0.4 * sin(PI * (i + 0.5) / k))
		var z := m.alea.randf_range(-1.2, 0.3)
		m.sphere(Vector3(x, y - rad * 1.02 - (0.12 if z > 0 else 0.0), z), Vector3(rad * 1.2, rad, rad), Color(1.0, 0.93 + m.alea.randf() * 0.05, 0.98, 0.8), 12, 7)


func _h_nacelle(m: Maille, p: Dictionary) -> void:
	var l: float = p.taille.x
	var h: float = p.taille.y
	var o := Vector3(p.centre.x, p.centre.y, 0)
	var I := Transform3D(Basis(), o)
	for i in 5:
		m.bloc(I, 0, -h / 2 + h * (i + 0.5) / 5, -0.3, l - 0.06 * (i % 2), h / 5 - 0.01, 1.4, m.varie(Color("cf9a5b") if i % 2 else Color("b9824a"), 0.03))
	m.bloc(I, 0, h / 2 - 0.06, -0.3, l, 0.12, 1.5, Color("8a5a3c"))
	# ballon derrière le chemin
	var b := o + Vector3(0, 3.8, -5.0)
	var cols := []
	var col: Color = [Color("ff8a5c"), Color("5cc0b5"), Color("ffc857")][p.teinte]
	for i in 10:
		cols.append(col if i % 4 < 2 else Color("fff4e2"))
	m.sphere(b, Vector3(1.9, 2.2, 1.9), cols, 20, 10)
	for s in [-1, 1]:
		m.cylindre(o + Vector3(s * l * 0.45, h / 2, -0.9), b + Vector3(s * 1.2, -1.5, 0), 0.03, 0.03, Color("e8d3a8"), 5)


func _h_meduse(m: Maille, p: Dictionary) -> void:
	var o := Vector3(p.centre.x, p.centre.y, 0)
	m.sphere(o, p.rayon, [Color(0.75, 0.5, 0.95, 0.5), Color(0.8, 0.55, 0.96, 0.5), Color(0.9, 0.62, 0.95, 0.45), Color(1.0, 0.75, 0.95, 0.4)], 20, 10)
	for i in 9:
		var a := TAU * i / 9
		var q := o + Vector3(cos(a) * 0.55, -0.6, sin(a) * 0.55)
		for k in 6:
			var q2 := q + Vector3(sin(k * 1.3 + i) * 0.14, -0.34, 0)
			m.cylindre(q, q2, 0.05 - k * 0.006, 0.044 - k * 0.006, Color(0.95, 0.7, 1.0, 0.4), 5)
			q = q2


func _h_cerfvolant(m: Maille, p: Dictionary) -> void:
	var r := _rep(p)
	m.bloc(r, 0, 0, -0.4, p.taille.x, p.taille.y, 1.6, Color("e2574c"))
	m.bloc(r, 0, p.taille.y / 2, -0.4, p.taille.x, 0.05, 0.12, Color("fff4e2"))
	m.bloc(r, 0, p.taille.y / 2, -0.4, 0.12, 0.05, 1.6, Color("fff4e2"))
	var q := r * Vector3(p.taille.x / 2, -0.1, -0.5)
	for i in 7:
		var q2 := q + Vector3(0.35, -0.25 - 0.1 * sin(i * 1.7), 0)
		m.cylindre(q, q2, 0.025, 0.025, Color("e8d3a8"), 4)
		m.boite(Transform3D(Basis(Vector3.BACK, i), q2), Vector3(0.3, 0.1, 0.03), [Color("ffc857"), Color("5cc0b5")][i % 2])
		q = q2


func _h_lunaire(m: Maille, p: Dictionary) -> void:
	m.roche(p.pts, 0.4, -0.8, [Color(0.86, 0.83, 0.78, 0.85), Color(0.78, 0.75, 0.74, 0.85)], Color(0.97, 0.94, 0.85, 0.8), 0.5)


func _h_lune(m: Maille, p: Dictionary) -> void:
	m.roche(p.pts, 0.7, -1.6, [Color(1.0, 0.95, 0.80, 0.55), Color(0.98, 0.91, 0.74, 0.55), Color(1.0, 0.97, 0.86, 0.55)], Color(1.0, 0.98, 0.9, 0.45), 1.1)
	for q in [Vector3(3.4, 112.2, 0.42), Vector3(5.6, 113.6, 0.35), Vector3(0.0, 113.05, 0.3), Vector3(1.4, 112.7, 0.26), Vector3(6.2, 115.6, 0.25), Vector3(-1.2, 114.2, 0.2)]:
		m.tore(Vector3(q.x, q.y, 0.86), q.z, 0.07, Color(0.93, 0.84, 0.66, 0.6), 16, 6)


# ---------- arrière-plans ----------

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
				var s := _strates(g.y + sin(g.x * 0.3) * 1.5)
				var cc: Color = m._strate(s, Vector2(g.x, g.y), 2.1)
				m.tri(t[0], t[1], t[2], m.varie(cc.lerp(Color("c6a6c0"), 0.64), 0.02), Vector3.BACK)
	# sommet de la montagne
	for i in nx:
		var a: Vector3 = pts[ny][i]
		var b: Vector3 = pts[ny][i + 1]
		m.quad(a, b, b + Vector3(0, 0.8, -14), a + Vector3(0, 0.8, -14), m.varie(Color("cfdce6"), 0.03), Vector3.UP)
	add_child(m.instance(mat, false))
	# pic glacé derrière les glaces
	var k := Maille.new(5)
	for q in [[9.0, 64.0, -13.0, 9.0, 24.0], [1.0, 64.0, -16.0, 8.0, 19.0], [16.0, 60.0, -18.0, 8.0, 22.0], [-6.0, 63.0, -15.0, 6.0, 12.0]]:
		_pic(k, Vector3(q[0], q[1], q[2]), q[3], q[4], [Color("a3a3d6"), Color("b2b0de"), Color("9897cf")], Color("d9d6f2"))
	add_child(k.instance(mat, false))


func _pic(m: Maille, o: Vector3, r: float, h: float, cols: Array, neige: Color) -> void:
	var n := 9
	var et := 5
	var gr := []
	for j in et + 1:
		var u := float(j) / et
		var l := []
		for i in n:
			var a := TAU * i / n + u * 0.3
			var rr := r * pow(1.0 - u, 0.8) * m.alea.randf_range(0.8, 1.15)
			l.append(o + Vector3(cos(a) * rr, h * u + (m.alea.randf_range(-0.05, 0.05) * h if j > 0 and j < et else 0.0), sin(a) * rr))
		gr.append(l)
	for j in et:
		for i in n:
			var i2 := (i + 1) % n
			var c: Color = neige if j >= et - 2 and neige.a > 0.0 else cols[(i + j) % cols.size()]
			var dh: Vector3 = (gr[j][i] + gr[j][i2]) * 0.5 - o
			dh.y = h * 0.1
			m.quad(gr[j][i], gr[j][i2], gr[j + 1][i2], gr[j + 1][i], m.varie(c, 0.03), dh)


func _lointains() -> void:
	var m := Maille.new(12)
	var gres := [Color("d98a72"), Color("c9786c"), Color("e39c7c")]
	for i in 26:
		var a := m.alea.randf_range(-1.0, 1.0)
		var z := m.alea.randf_range(-95.0, -30.0)
		var x := 6.0 + a * (30.0 - z * 0.9)
		if absf(x - 7.0) < 24.0 and z > -45.0:
			x += 34.0 * signf(a)
		_pic(m, Vector3(x, -3.0, z), m.alea.randf_range(4, 10), m.alea.randf_range(10, 52), gres, Color(0, 0, 0, 0))
	# côtes de baleine
	for i in 9:
		var x := -44.0 + i * 2.2
		var h := 5.0 * sin(PI * (i + 1.5) / 11.0)
		for s in [-1.0, 1.0]:
			var q := Vector3(x, 0, -14.0 + s * 2.5)
			for k in 6:
				var u := (k + 1) / 6.0
				var q2 := Vector3(x + u * 0.8, h * sin(u * PI * 0.6), -14.0 + s * 2.5 * cos(u * PI * 0.45))
				m.cylindre(q, q2, 0.3 - u * 0.15, 0.27 - u * 0.15, Color("fbf1e2"), 6)
				q = q2
	add_child(m.instance(mat, false))
	# nuages lointains
	var nu := Maille.new(31)
	for i in 34:
		var o := Vector3(nu.alea.randf_range(-60, 74), nu.alea.randf_range(26, 125), nu.alea.randf_range(-70, -36))
		for k in 6:
			var r := nu.alea.randf_range(1.2, 2.8)
			nu.sphere(o + Vector3((k - 2.5) * 1.9, nu.alea.randf_range(-0.4, 0.8), nu.alea.randf_range(-1, 1)), Vector3(r * 1.4, r * 0.7, r), Color("c3b6dc") if o.y > 70.0 else Color(1.0, 0.95, 0.94, 0.8), 9, 6)
	add_child(nu.instance(mat, false))


func _accessoires() -> void:
	# lampions, mouettes, palmiers-algues
	for i in 9:
		var m := Maille.new(i)
		for s in [-1.0, 1.0]:
			m.tri(Vector3(0, 0, -0.12), Vector3(0, 0, 0.16), Vector3(s * 0.55, 0.22, 0.0), Color("fffaf0"), Vector3.UP)
			m.tri(Vector3(0, 0, -0.12), Vector3(0, 0, 0.16), Vector3(s * 0.55, 0.22, 0.0), Color("d8d8e4"), Vector3.DOWN)
			m.tri(Vector3(s * 0.55, 0.22, 0.0), Vector3(s * 0.45, 0.2, 0.14), Vector3(s * 0.95, 0.1, 0.1), Color("5d6478"), Vector3.UP)
		m.sphere(Vector3(0, 0, 0.05), Vector3(0.09, 0.09, 0.3), Color("fffaf0"), 7, 5)
		var n := m.instance(mat, false)
		add_child(n)
		_tournants.append([n, "vol", 0.35 + 0.05 * i, i * 1.7, Vector3(6.0 + sin(i * 2.4) * 9.0, 6.0 + i * 7.0, -5.5 - i % 3), 5.0 + i % 4])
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
	add_child(a.instance(mat, false))
	# pancarte : par là, la Lune
	var w := Maille.new(14)
	w.cylindre(Vector3(2.0, -0.2, -1.5), Vector3(1.95, 1.75, -1.5), 0.07, 0.06, BOIS[3], 7)
	w.extrude(PackedVector2Array([Vector2(1.2, 1.15), Vector2(2.6, 1.2), Vector2(3.0, 1.52), Vector2(2.6, 1.85), Vector2(1.2, 1.8)]), -1.35, -1.47, BOIS[2], Color(0, 0, 0, 0), 0.03)
	for i in 14:
		var t := deg_to_rad(120.0 + i * 200.0 / 13.0)
		var ep := 0.05 * sin(PI * (i + 0.5) / 14.0) + 0.012
		w.sphere(Vector3(1.95 + cos(t) * 0.2, 1.5 + sin(t) * 0.2, -1.33), Vector3(ep, ep, 0.02), Color(1.0, 0.97, 0.85, 0.7), 8, 5)
	add_child(w.instance(mat))
	# faisceau du phare
	var f := Maille.new(9)
	for s in [-1.0, 1.0]:
		f.cylindre(Vector3(0, 0, 0), Vector3(s * 26.0, 0.5, 0), 0.35, 3.2, Color(1, 1, 1, 1), 16)
	var fm := StandardMaterial3D.new()
	fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	fm.albedo_color = Color(1.0, 0.85, 0.5, 0.10)
	fm.cull_mode = BaseMaterial3D.CULL_DISABLED
	fm.disable_fog = true
	var fi := f.instance(fm, false)
	fi.position = Vector3(0, 65.4, -2.6)
	add_child(fi)
	_tournants.append([fi, "y", 0.45])


func _mer() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(260, 190)
	pm.subdivide_width = 90
	pm.subdivide_depth = 50
	mer = MeshInstance3D.new()
	mer.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/mer.gdshader")
	mer.material_override = sm
	mer.position = Vector3(6, -8, -35)
	mer.visible = false
	mer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mer)


func _coquillage(m: Maille) -> void:
	var cols := [Color(1.0, 0.72, 0.62, 0.7), Color(1.0, 0.9, 0.8, 0.7)]
	var k := 9
	for i in k:
		var a0 := deg_to_rad(20.0 + 140.0 * i / k)
		var a1 := deg_to_rad(20.0 + 140.0 * (i + 1) / k)
		var am := (a0 + a1) / 2
		var o := Vector3(0, -0.24, 0)
		var p0 := o + Vector3(cos(a0), sin(a0), 0) * 0.5
		var p1 := o + Vector3(cos(a1), sin(a1), 0) * 0.5
		for s in [-1.0, 1.0]:
			var pm := o + Vector3(cos(am), sin(am), 0) * 0.56 + Vector3(0, 0, 0.05 * s)
			var mi := o + Vector3(cos(am), sin(am), 0) * 0.3 + Vector3(0, 0, 0.17 * s)
			var cc: Color = cols[i % 2]
			m.tri(o, p0, mi, cc, Vector3(0, 0, s))
			m.tri(o, mi, p1, cc, Vector3(0, 0, s))
			m.tri(p0, pm, mi, cc, Vector3(0, 0, s))
			m.tri(pm, p1, mi, cc, Vector3(0, 0, s))
	m.sphere(Vector3(0, -0.22, 0), 0.09, cols[0], 8, 5)
