class_name Maille
extends RefCounted
## Petit atelier de maillage : tout le décor est modelé par le code, facettes et couleurs par sommet.

var v := PackedVector3Array()
var n := PackedVector3Array()
var c := PackedColorArray()
var alea := RandomNumberGenerator.new()
# souplesse au vent : [premier sommet, fin, hauteur d'attache, force par mètre]
var _souples: Array = []
var _uv_fixes := {}
var ombrage := 0.0            # assombrit le bas de la pièce, en douceur


func _init(graine := 1) -> void:
	alea.seed = graine


func maille() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_TEX_UV] = _uv()
	var m := ArrayMesh.new()
	if v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _uv() -> PackedVector2Array:
	var u := PackedVector2Array()
	u.resize(v.size())
	u.fill(Vector2(0, 1))
	if ombrage > 0.0 and v.size() > 0:
		var y0 := INF
		var y1 := -INF
		for p in v:
			y0 = minf(y0, p.y)
			y1 = maxf(y1, p.y)
		var h := maxf(y1 - y0, 0.01)
		for i in v.size():
			u[i].y = 1.0 - ombrage * (1.0 - smoothstep(0.0, 0.85, (v[i].y - y0) / h))
	for s in _souples:
		for i in range(s[0], s[1]):
			u[i].x = absf(v[i].y - s[2]) * s[3]
	for i in _uv_fixes:
		u[i] = _uv_fixes[i]
	return u


## Rectangle vertical penché, face à la caméra, pour les voiles de lumière : UV de 0 à 1.
func voile(o: Vector3, l: float, h: float, penche: float, col: Color) -> void:
	var b := Basis(Vector3.BACK, penche)
	var p := []
	for k in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		p.append([o + b * Vector3((k.x - 0.5) * l, (k.y - 0.5) * h, 0), k])
	for i in [0, 2, 1, 0, 3, 2]:
		_uv_fixes[v.size()] = p[i][1]
		v.append(p[i][0])
		n.append(Vector3.BACK)
		c.append(col)


## Tout ce que f ajoute se balance au vent, attaché à la hauteur y.
func souple(y: float, force: float, f: Callable) -> void:
	var d := v.size()
	f.call()
	_souples.append([d, v.size(), y, force])


func instance(mat: Material, ombre := true) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = maille()
	i.material_override = mat
	if not ombre:
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return i


func varie(col: Color, k := 0.06) -> Color:
	var d := alea.randf_range(-k, k)
	return Color(clampf(col.r + d, 0, 1), clampf(col.g + d, 0, 1), clampf(col.b + d, 0, 1), col.a)


## Triangle orienté pour que sa normale regarde vers « dehors ».
func tri(p: Vector3, q: Vector3, r: Vector3, col: Color, dehors: Vector3) -> void:
	var nn := (q - p).cross(r - p)
	if nn.length_squared() < 1e-12:
		return
	nn = nn.normalized()
	if nn.dot(dehors) < 0.0:
		nn = -nn
		v.append_array([p, q, r])
	else:
		v.append_array([p, r, q])
	n.append_array([nn, nn, nn])
	c.append_array([col, col, col])


func quad(p: Vector3, q: Vector3, r: Vector3, s: Vector3, col: Color, dehors: Vector3) -> void:
	tri(p, q, r, col, dehors)
	tri(p, r, s, col, dehors)


## Triangle lissé, normales fournies.
func tri_lisse(p: Vector3, q: Vector3, r: Vector3, np: Vector3, nq: Vector3, nr: Vector3, col: Color) -> void:
	if (q - p).cross(r - p).dot(np + nq + nr) > 0.0:
		v.append_array([p, r, q]); n.append_array([np, nr, nq])
	else:
		v.append_array([p, q, r]); n.append_array([np, nq, nr])
	c.append_array([col, col, col])


func boite(t: Transform3D, taille: Vector3, col: Color) -> void:
	var h := taille * 0.5
	for axe in 3:
		for s in [-1.0, 1.0]:
			var d := Vector3.ZERO; d[axe] = s
			var u := Vector3.ZERO; u[(axe + 1) % 3] = 1.0
			var w := Vector3.ZERO; w[(axe + 2) % 3] = 1.0
			quad(t * ((d - u - w) * h), t * ((d + u - w) * h), t * ((d + u + w) * h), t * ((d - u + w) * h), col, t.basis * d)


## Boîte alignée, dans le repère de la pièce (centre, rotation dans le plan).
func bloc(rep: Transform3D, x: float, y: float, z: float, l: float, h: float, p: float, col: Color, rot := 0.0) -> void:
	boite(rep * Transform3D(Basis(Vector3.BACK, rot), Vector3(x, y, z)), Vector3(l, h, p), col)


## Solide de révolution autour de l'axe Y. profil = [Vector2(rayon, y), ...]
func tour(t: Transform3D, profil: Array, col, cotes := 20, lisse := true) -> void:
	for i in profil.size() - 1:
		var a: Vector2 = profil[i]
		var b: Vector2 = profil[i + 1]
		var cc: Color = col[i % col.size()] if col is Array else col
		var na := _norm_profil(profil, i)
		var nb := _norm_profil(profil, i + 1)
		var plat := Vector2(b.y - a.y, a.x - b.x).normalized()
		for k in cotes:
			var t0 := TAU * k / cotes
			var t1 := TAU * (k + 1) / cotes
			var d0 := Vector3(cos(t0), 0, sin(t0))
			var d1 := Vector3(cos(t1), 0, sin(t1))
			var p0 := t * (d0 * a.x + Vector3.UP * a.y)
			var p1 := t * (d1 * a.x + Vector3.UP * a.y)
			var q0 := t * (d0 * b.x + Vector3.UP * b.y)
			var q1 := t * (d1 * b.x + Vector3.UP * b.y)
			if lisse:
				var B := t.basis.orthonormalized()
				var n0 := B * (d0 * na.x + Vector3.UP * na.y)
				var n1 := B * (d1 * na.x + Vector3.UP * na.y)
				var m0 := B * (d0 * nb.x + Vector3.UP * nb.y)
				var m1 := B * (d1 * nb.x + Vector3.UP * nb.y)
				if a.x > 0.0001:
					tri_lisse(p0, p1, q1, n0, n1, m1, cc)
				if b.x > 0.0001:
					tri_lisse(p0, q1, q0, n0, m1, m0, cc)
			else:
				var dm := t.basis * ((d0 + d1) * plat.x + Vector3.UP * 2.0 * plat.y)
				quad(p0, p1, q1, q0, cc, dm)


func _norm_profil(p: Array, i: int) -> Vector2:
	var s := Vector2.ZERO
	if i > 0:
		var a: Vector2 = p[i - 1]
		var b: Vector2 = p[i]
		s += Vector2(b.y - a.y, a.x - b.x).normalized()
	if i < p.size() - 1:
		var a: Vector2 = p[i]
		var b: Vector2 = p[i + 1]
		s += Vector2(b.y - a.y, a.x - b.x).normalized()
	return s.normalized() if s.length_squared() > 1e-9 else Vector2.RIGHT


func cylindre(a: Vector3, b: Vector3, r0: float, r1: float, col: Color, cotes := 10) -> void:
	var t := Transform3D(base_vers((b - a).normalized()), a)
	var l := a.distance_to(b)
	tour(t, [Vector2(0, 0), Vector2(r0, 0)], col, cotes, false)
	tour(t, [Vector2(r0, 0), Vector2(r1, l)], col, cotes)
	tour(t, [Vector2(r1, l), Vector2(0, l)], col, cotes, false)


static func base_vers(d: Vector3) -> Basis:
	var u := Vector3.RIGHT if absf(d.x) < 0.9 else Vector3.BACK
	var x := u.cross(d).normalized()
	return Basis(x, d, x.cross(d)).orthonormalized()


func sphere(o: Vector3, r, col, cotes := 14, anneaux := 8, lisse := true) -> void:
	var e: Vector3 = r if r is Vector3 else Vector3(r, r, r)
	var p := []
	for i in anneaux + 1:
		var a := -PI / 2 + PI * i / anneaux
		p.append(Vector2(cos(a) if i > 0 and i < anneaux else 0.0, sin(a)))
	tour(Transform3D(Basis.from_scale(e), o), p, col, cotes, lisse)


## Tore dans le plan XY.
func tore(o: Vector3, R: float, r: float, col, n1 := 24, n2 := 10) -> void:
	for i in n1:
		var cc: Color = col[i * col.size() / n1] if col is Array else col
		for j in n2:
			var q := []
			var m := []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * k[0] / n1
				var b: float = TAU * k[1] / n2
				var d := Vector3(cos(a), sin(a), 0)
				var nn := d * cos(b) + Vector3.BACK * sin(b)
				q.append(o + d * R + nn * r)
				m.append(nn)
			tri_lisse(q[0], q[1], q[2], m[0], m[1], m[2], cc)
			tri_lisse(q[0], q[2], q[3], m[0], m[2], m[3], cc)


static func rentrer(p: PackedVector2Array, d: float) -> PackedVector2Array:
	var r := PackedVector2Array()
	var k := p.size()
	for i in k:
		var a := (p[i] - p[(i - 1 + k) % k]).normalized()
		var b := (p[(i + 1) % k] - p[i]).normalized()
		var na := Vector2(-a.y, a.x)
		var nb := Vector2(-b.y, b.x)
		var m := (na + nb)
		if m.length_squared() < 0.05:
			m = na
		m = m.normalized()
		r.append(p[i] + m * minf(d / maxf(m.dot(na), 0.4), d * 1.8))
	return r


## Polygone (sens trigo) extrudé avec chanfrein.
func extrude(p: PackedVector2Array, zav: float, zar: float, col: Color, dessus := Color(0, 0, 0, 0), chanf := 0.07, var_ := 0.03) -> void:
	var f := rentrer(p, chanf)
	var k := p.size()
	for i in k:
		var a := p[i]
		var b := p[(i + 1) % k]
		var e := (b - a).normalized()
		var d := Vector3(e.y, -e.x, 0)
		var cc := varie(dessus if dessus.a > 0.0 and d.y > 0.6 else col, var_)
		quad(_3(a, zar), _3(b, zar), _3(b, zav - chanf), _3(a, zav - chanf), cc, d)
		quad(_3(a, zav - chanf), _3(b, zav - chanf), _3(f[(i + 1) % k], zav), _3(f[i], zav), cc.lightened(0.12), d + Vector3.BACK)
	var ids := Geometry2D.triangulate_polygon(f)
	for i in range(0, ids.size(), 3):
		tri(_3(f[ids[i]], zav), _3(f[ids[i + 1]], zav), _3(f[ids[i + 2]], zav), col, Vector3.BACK)


func _3(p: Vector2, z: float) -> Vector3:
	return Vector3(p.x, p.y, z)


## Polygone tranché en bandes horizontales (planches, rayures).
func bandes(p: PackedVector2Array, h: float, cols: Array, zav: float, zar: float, dessus := Color(0, 0, 0, 0), relief := 0.03, dec := 0.0) -> void:
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	var y := r.position.y - 0.001
	var i := 0
	while y < r.end.y:
		var b := PackedVector2Array([Vector2(r.position.x - 1, y), Vector2(r.end.x + 1, y + dec), Vector2(r.end.x + 1, y + h + dec), Vector2(r.position.x - 1, y + h)])
		for m in Geometry2D.intersect_polygons(p, b):
			var q: PackedVector2Array = m
			if _aire(q) < 0.0:
				q.reverse()
			if absf(_aire(q)) > 0.004:
				extrude(q, zav + (relief if i % 2 else 0.0), zar, varie(cols[i % cols.size()], 0.03), dessus if y + h >= r.end.y else Color(0, 0, 0, 0), minf(0.03, h * 0.2))
		y += h
		i += 1


static func _aire(p: PackedVector2Array) -> float:
	var s := 0.0
	for i in p.size():
		s += p[i].cross(p[(i + 1) % p.size()])
	return s * 0.5


## Roche facettée : strates colorées, face bombée, chapeau (herbe, sable, neige) sur les arêtes hautes.
func roche(p: PackedVector2Array, zav: float, zar: float, strates: Array, chapeau: Color, hs := 1.4) -> void:
	var bord := PackedVector2Array()
	var k := p.size()
	for i in k:
		var a := p[i]
		var b := p[(i + 1) % k]
		var m := maxi(1, int(ceil(a.distance_to(b) / 0.8)))
		for j in m:
			bord.append(a.lerp(b, float(j) / m))
	var f := rentrer(bord, 0.14)
	var nb := bord.size()
	for i in nb:
		var a := bord[i]
		var b := bord[(i + 1) % nb]
		var e := (b - a).normalized()
		var d := Vector3(e.y, -e.x, 0)
		var haut := d.y > 0.7
		var col := varie(chapeau if haut else _strate(strates, (a + b) * 0.5, hs), 0.04)
		var zm := lerpf(zav, zar, 0.45 + alea.randf_range(-0.08, 0.08))
		quad(_3(a, zar), _3(b, zar), _3(b, zm), _3(a, zm), varie(col, 0.03), d)
		quad(_3(a, zm), _3(b, zm), _3(b, zav - 0.14), _3(a, zav - 0.14), col, d)
		quad(_3(a, zav - 0.14), _3(b, zav - 0.14), _3(f[(i + 1) % nb], zav), _3(f[i], zav), varie(col.lightened(0.08), 0.03), d + Vector3.BACK)
		if haut:
			# coulures du chapeau sur la face avant
			var l := a.distance_to(b)
			var t := 0.0
			var bas := Vector2(-d.x, -d.y)
			while t < l:
				var w := alea.randf_range(0.14, 0.34)
				var p0 := a + e * t
				var p1 := a + e * minf(t + w, l)
				var h := alea.randf_range(0.14, 0.42)
				var cc := varie(chapeau, 0.05)
				var z := zav + 0.05
				quad(_3(p0, z - 0.1), _3(p1, z - 0.1), _3(p1 + bas * 0.13, z), _3(p0 + bas * 0.13, z), cc, d + Vector3.BACK * 0.5)
				tri(_3(p0 + bas * 0.13, z), _3(p1 + bas * 0.13, z), _3((p0 + p1) * 0.5 + bas * h, z - 0.02), cc.darkened(0.06), Vector3.BACK)
				t += w
	# face avant
	var pts := PackedVector2Array(f)
	var r := Rect2(p[0], Vector2.ZERO)
	for q in p:
		r = r.expand(q)
	var pas := 0.95
	var y := r.position.y + 0.4
	while y < r.end.y:
		var x := r.position.x + 0.3
		while x < r.end.x:
			var q := Vector2(x + alea.randf_range(-0.3, 0.3), y + alea.randf_range(-0.3, 0.3))
			if Geometry2D.is_point_in_polygon(q, f) and _dist_bord(q, f) > 0.32:
				pts.append(q)
			x += pas
		y += pas
	var z := PackedFloat32Array()
	for i in pts.size():
		z.append(zav if i < nb else zav + alea.randf_range(-0.12, 0.26))
	var ids := Geometry2D.triangulate_delaunay(pts)
	for i in range(0, ids.size(), 3):
		var a := pts[ids[i]]
		var b := pts[ids[i + 1]]
		var d := pts[ids[i + 2]]
		var g := (a + b + d) / 3.0
		if Geometry2D.is_point_in_polygon(g, f):
			tri(_3(a, z[ids[i]]), _3(b, z[ids[i + 1]]), _3(d, z[ids[i + 2]]), varie(_strate(strates, g, hs), 0.035), Vector3.BACK)
	var ff := Geometry2D.triangulate_polygon(f)
	for i in range(0, ff.size(), 3):
		tri(_3(f[ff[i]], zav - 0.16), _3(f[ff[i + 1]], zav - 0.16), _3(f[ff[i + 2]], zav - 0.16), strates[0].darkened(0.15), Vector3.BACK)


func _dist_bord(q: Vector2, p: PackedVector2Array) -> float:
	var m := 1e9
	for i in p.size():
		m = minf(m, q.distance_to(Geometry2D.get_closest_point_to_segment(q, p[i], p[(i + 1) % p.size()])))
	return m


func _strate(s: Array, p: Vector2, h: float) -> Color:
	var y := p.y + sin(p.x * 0.5) * 0.35 + p.x * 0.06
	return s[posmod(int(floor(y / h)), s.size())]
