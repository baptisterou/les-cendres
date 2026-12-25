class_name Jouets
extends Node3D
## Tout ce qui se touche en mode Élan : bulles, oursins, lanternes, perles, algues, et la trajectoire visée.

const POINTS := 34

var perles: Array[Vector2] = Perles.LIEUX
var _mm_perles: MultiMesh
var _mm_points: MultiMesh
var _vues := PackedByteArray()
var _bulles: Array = []
var _oursins: Array = []
var _lampes: Array = []
var _halos: Array = []
var _cible: MeshInstance3D
var _mpoints: StandardMaterial3D
var escorte: MeshInstance3D    # la bulle qui ramène Bernard
var _mat_eteint: StandardMaterial3D
var _mat_allume: StandardMaterial3D


func construire(niveau: Niveau, decor: Decor) -> void:
	_algues(niveau, decor.mat)
	var boule := SphereMesh.new()
	boule.radius = 0.8
	boule.height = 1.6
	boule.radial_segments = 28
	boule.rings = 14
	var mb := ShaderMaterial.new()
	mb.shader = load("res://shaders/bulle.gdshader")
	for b in niveau.bulles:
		_bulles.append(_noeud(boule, mb))
	escorte = _noeud(boule, mb)
	escorte.scale = Vector3.ONE * 1.35
	escorte.visible = false
	for o in niveau.oursins:
		var m := Maille.new(int(o.x * 10) + 50)
		_oursin(m, o.r)
		var i := m.instance(decor.mat_brillant)
		add_child(i)
		_oursins.append(i)
	_mat_eteint = _uni(Color("6d6a80"))
	_mat_allume = _uni(Color("ffc257"))
	for b in niveau.balises:
		_lanterne(b, decor.mat)
	# perles
	var sp := SphereMesh.new()
	sp.radius = 0.15
	sp.height = 0.30
	sp.radial_segments = 14
	sp.rings = 8
	var mp := StandardMaterial3D.new()
	mp.albedo_color = Color("ffc4d4")
	mp.metallic_specular = 0.9
	mp.roughness = 0.15
	mp.emission_enabled = true
	mp.emission = Color("ff8fb0")
	mp.emission_energy_multiplier = 0.55
	_mm_perles = _multi(sp, mp, perles.size())
	_vues.resize(perles.size())
	# trajectoire
	var pt := SphereMesh.new()
	pt.radius = 0.11
	pt.height = 0.22
	pt.radial_segments = 10
	pt.rings = 6
	_mpoints = _uni(Color.WHITE)
	_mm_points = _multi(pt, _mpoints, POINTS)
	_mm_points.visible_instance_count = 0
	var t := TorusMesh.new()
	t.inner_radius = 0.40
	t.outer_radius = 0.50
	t.rings = 28
	t.ring_segments = 8
	_cible = _noeud(t, _mpoints)
	_cible.rotation.x = PI / 2
	_cible.visible = false


func _uni(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.disable_fog = true
	return m


func _noeud(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


func _multi(mesh: Mesh, mat: Material, n: int) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = n
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = mat
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-40, -10, -5), Vector3(80, 150, 10))
	add_child(i)
	return mm


## Les parois où rien ne tient se reconnaissent à leur manteau vert et luisant.
func _algues(niveau: Niveau, mat: Material) -> void:
	var m := Maille.new(8)
	var verts := [Color("2f9e6e"), Color("3fb57c"), Color("23875f"), Color("58c98a")]
	for p in niveau.pieces:
		if p.skin == "":
			continue
		var mats: Dictionary = p.get("mats", {})
		var pts: PackedVector2Array = p.pts
		for i in mats:
			if mats[i] != 6:
				continue
			var a := pts[i]
			var b := pts[(i + 1) % pts.size()]
			var e := (b - a).normalized()
			var d := Vector2(e.y, -e.x)
			var l := a.distance_to(b)
			var k := maxi(1, int(l / 0.17))
			if a.y > 200.0 or l > 60.0:
				continue
			for j in k:
				var q := a.lerp(b, (j + m.alea.randf()) / k)
				if q.y < -0.4:
					continue
				var c: Color = m.varie(verts[m.alea.randi() % 4], 0.04)
				var z := m.alea.randf_range(-1.3, 0.5)
				var h := m.alea.randf_range(0.35, 0.95)
				var w := m.alea.randf_range(0.07, 0.15)
				var o := Vector3(q.x, q.y, z)
				var bas := o + Vector3(d.x * 0.10, -h, 0.05)
				var ep := Vector3(d.x, d.y, 0) * 0.07
				m.tri(o + ep + Vector3(0, 0, -w), o + ep + Vector3(0, 0, w), bas, c, Vector3(d.x, d.y, 0))
				# retombées visibles de face
				var f := Vector3(q.x - d.x * m.alea.randf_range(0.0, 0.30), q.y, Decor.ZAV + 0.10)
				m.tri(f + Vector3(-w, 0, 0), f + Vector3(w, 0, 0), f + Vector3(m.alea.randf_range(-0.05, 0.05), -h, 0.03), c, Vector3.BACK)
	add_child(m.instance(mat, false))


func _oursin(m: Maille, r: float) -> void:
	var col := Color("5a2a7a")
	m.sphere(Vector3.ZERO, r * 0.62, col, 14, 8)
	var n := 46
	for i in n:
		var y := 1.0 - 2.0 * (i + 0.5) / n
		var a := i * 2.39996
		var s := sqrt(1.0 - y * y)
		var d := Vector3(cos(a) * s, y, sin(a) * s)
		m.cylindre(d * r * 0.5, d * r * m.alea.randf_range(1.02, 1.22), r * 0.10, 0.0, Color("d9468f") if i % 3 else Color("ff7ab0"), 5)
	for s in [-1.0, 1.0]:
		m.sphere(Vector3(s * r * 0.24, r * 0.12, r * 0.56), r * 0.17, Color(1, 1, 1, 0.8), 10, 6)
		m.sphere(Vector3(s * r * 0.22, r * 0.09, r * 0.71), r * 0.08, Color("1d1626"), 8, 5)


func _lanterne(b: Vector2, mat: Material) -> void:
	var m := Maille.new(9)
	var o := Vector3(b.x, b.y, -0.75)
	m.cylindre(o - Vector3(0, 0.2, 0), o + Vector3(0, 1.75, 0), 0.06, 0.05, Color("7a4a35"), 8)
	m.cylindre(o + Vector3(-0.02, 1.7, 0), o + Vector3(0.36, 1.7, 0), 0.04, 0.04, Color("7a4a35"), 6)
	var c := o + Vector3(0.36, 1.36, 0)
	m.cylindre(c + Vector3(0, 0.17, 0), c + Vector3(0, 0.32, 0), 0.19, 0.03, Color("3d4a5e"), 10)
	m.cylindre(c + Vector3(0, -0.24, 0), c + Vector3(0, -0.17, 0), 0.17, 0.17, Color("3d4a5e"), 10)
	add_child(m.instance(mat))
	var v := CylinderMesh.new()
	v.top_radius = 0.14
	v.bottom_radius = 0.15
	v.height = 0.34
	v.radial_segments = 12
	var n := _noeud(v, _mat_eteint)
	n.position = c
	_lampes.append(n)
	var h := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 2.6)
	h.mesh = q
	var hm := StandardMaterial3D.new()
	hm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	hm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	hm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	hm.disable_fog = true
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(1.0, 0.72, 0.3, 0.75), Color(1.0, 0.6, 0.3, 0.0)])
	g.gradient = gr
	hm.albedo_texture = g
	h.material_override = hm
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.position = c + Vector3(0, 0, 0.2)
	h.visible = false
	add_child(h)
	_halos.append(h)


func allumer(i: int, net := false) -> void:
	for k in _lampes.size():
		if k <= i:
			_lampes[k].material_override = _mat_allume
			_halos[k].visible = true
	if not net:
		_halos[i].scale = Vector3.ONE * 3.0
		create_tween().tween_property(_halos[i], "scale", Vector3.ONE, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func eteindre() -> void:
	for k in _lampes.size():
		_lampes[k].material_override = _mat_eteint
		_halos[k].visible = false


func prises(liste: Array) -> void:
	_vues.fill(0)
	for i in liste:
		if int(i) < _vues.size():
			_vues[int(i)] = 1


func restantes(i: int) -> bool:
	return _vues[i] == 0


func prendre(i: int) -> void:
	_vues[i] = 1


func animer(t: float, ph: Elan) -> void:
	for i in _bulles.size():
		var b: Dictionary = ph.bulles[i]
		var n: MeshInstance3D = _bulles[i]
		n.position = Vector3(b.px, b.py, 0.0)
		var k := clampf(1.0 - b.eteinte * 2.5, 0.0, 1.0)
		if ph.mode == Elan.BULLE and ph.bulle == i:
			k = 1.25
		n.visible = k > 0.01
		n.scale = Vector3(k + 0.03 * sin(t * 3.0 + i), k + 0.03 * cos(t * 3.0 + i), k)
	for i in _oursins.size():
		var o: Dictionary = ph.oursins[i]
		_oursins[i].position = Vector3(o.px, o.py, 0.0)
		_oursins[i].rotation = Vector3(0, 0.25 * sin(t * 1.3 + i), 0.18 * sin(t * 2.0 + i))
	for i in perles.size():
		var p := perles[i]
		var e := 0.0 if _vues[i] else 1.0
		_mm_perles.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * e), Vector3(p.x, p.y + 0.06 * sin(t * 2.4 + i), 0.1)))


## pts : trajectoire exacte, une position par image. pris : elle finit sur une prise.
func viser(pts: PackedVector2Array, pris: bool, danger: bool, force: float, t: float) -> void:
	_mpoints.albedo_color = Color("ff5a6e") if danger else Color.WHITE.lerp(Color("ffd35c"), smoothstep(0.75, 1.0, force))
	var pas := 0.52
	var reste := 0.75 + fmod(t * 1.6, 1.0) * pas
	var k := 0
	for i in range(1, pts.size()):
		var a := pts[i - 1]
		var l := a.distance_to(pts[i])
		while l > 0.0001 and reste <= l and k < POINTS:
			var q := a.lerp(pts[i], reste / l)
			var s := 1.15 - 0.6 * float(i) / pts.size()
			_mm_points.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * s), Vector3(q.x, q.y, 0.55)))
			k += 1
			reste += pas
		reste -= l
	_mm_points.visible_instance_count = k
	_cible.visible = pris
	if pris:
		var f := pts[pts.size() - 1]
		_cible.position = Vector3(f.x, f.y, 0.6)
		_cible.scale = Vector3.ONE * (1.0 + 0.08 * sin(t * 9.0))


func ne_plus_viser() -> void:
	_mm_points.visible_instance_count = 0
	_cible.visible = false
