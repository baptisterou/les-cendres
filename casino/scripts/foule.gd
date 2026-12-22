class_name Foule
extends Node3D
## Clients et employés : un MultiMesh par silhouette, animés par le shader.

const CAP := 190
# silhouettes : 0 homme, 1 femme, 2 dandy, 3 diva, 4 retraité, 5 employé, 6 vigile, 7 ouvrier
var mms: Array[MultiMesh] = []
var _n := PackedInt32Array()

class Perso extends Maille:
	var uv := PackedVector2Array()
	func marque(mat: int, membre := 0) -> void:
		while uv.size() < v.size():
			uv.append(Vector2(mat, membre))
	func maille() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = uv
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


func _init() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/foule.gdshader")
	for i in 8:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = silhouette(i).maille()
		mm.instance_count = CAP if i < 5 else 60
		mm.visible_instance_count = 0
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mat
		n.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 10, 80))
		add_child(n)
		mms.append(mm)
	_n.resize(8)


## Le personnage regarde vers +Z.
static func silhouette(k: int) -> Perso:
	var m := Perso.new(k + 3)
	var I := Transform3D.IDENTITY
	var W := Color.WHITE
	var femme := k in [1, 3]
	# jambes
	for s in [-1, 1]:
		var mb := 1 if s < 0 else 2
		m.cylindre(Vector3(s * 0.075, 0.46, 0), Vector3(s * 0.08, 0.07, 0), 0.075, 0.055, W, 9)
		m.marque(1 if femme else 3, mb)
		m.sphere(Vector3(s * 0.08, 0.045, 0.03), Vector3(0.06, 0.045, 0.10), W, 9, 6)
		m.marque(4, mb)
	# tronc
	if k == 1:
		m.tour(I, [Vector2(0.21, 0.32), Vector2(0.15, 0.62), Vector2(0.155, 0.80), Vector2(0.10, 0.94), Vector2(0.05, 0.97)], W, 16)
		m.marque(0)
	elif k == 3:
		m.tour(I, [Vector2(0.25, 0.06), Vector2(0.17, 0.40), Vector2(0.135, 0.64), Vector2(0.155, 0.82), Vector2(0.10, 0.93)], W, 18)
		m.marque(0)
		m.tour(I, [Vector2(0.10, 0.93), Vector2(0.05, 0.97)], W, 14)
		m.marque(1)
		m.tore_plat(Vector3(0, 0.945, 0), 0.10, 0.02, W)
		m.marque(6)
	else:
		m.tour(I, [Vector2(0.0, 0.40), Vector2(0.15, 0.42), Vector2(0.165, 0.56), Vector2(0.175, 0.80), Vector2(0.11, 0.94), Vector2(0.05, 0.97)], W, 16)
		m.marque(0)
		# plastron
		m.boite(Transform3D(Basis(Vector3.RIGHT, -0.10), Vector3(0, 0.80, 0.145)), Vector3(0.10, 0.22, 0.05), W)
		m.marque(5 if k in [2, 4, 5, 6] else 0)
		if k in [2, 5]:
			for s in [-1, 1]:
				m.tri(Vector3(0, 0.90, 0.17), Vector3(s * 0.07, 0.94, 0.16), Vector3(s * 0.07, 0.86, 0.17), W, Vector3.BACK)
			m.marque(7 if k == 5 else 6)
		if k == 6:
			m.boite(Transform3D(Basis(), Vector3(0, 0.80, 0.175)), Vector3(0.03, 0.18, 0.02), W)
			m.marque(7)
		if k == 7:
			for s in [-1, 1]:
				m.boite(Transform3D(Basis(), Vector3(s * 0.08, 0.80, 0.14)), Vector3(0.035, 0.26, 0.05), W)
			m.marque(6)
	# bras
	for s in [-1, 1]:
		var mb := 3 if s < 0 else 4
		m.sphere(Vector3(s * 0.175, 0.87, 0), 0.062, W, 9, 6)
		m.cylindre(Vector3(s * 0.18, 0.87, 0), Vector3(s * 0.215, 0.60, 0.02), 0.056, 0.045, W, 9)
		m.marque(1 if k == 3 else (5 if k == 5 else 0), mb)
		m.sphere(Vector3(s * 0.22, 0.56, 0.025), 0.052, W, 9, 6)
		m.marque(1, mb)
	# tête
	m.sphere(Vector3(0, 1.13, 0.0), Vector3(0.165, 0.175, 0.160), W, 18, 12)
	m.sphere(Vector3(0, 1.115, 0.165), Vector3(0.025, 0.022, 0.025), W, 7, 5)
	for s in [-1, 1]:
		m.sphere(Vector3(s * 0.162, 1.12, 0), Vector3(0.025, 0.04, 0.03), W, 7, 5)
	m.marque(1)
	for s in [-1, 1]:
		if k == 6:
			m.boite(Transform3D(Basis(), Vector3(s * 0.065, 1.16, 0.15)), Vector3(0.10, 0.055, 0.03), W)
		else:
			m.sphere(Vector3(s * 0.062, 1.155, 0.146), Vector3(0.020, 0.028, 0.014), W, 8, 5)
	m.marque(7)
	# cheveux et coiffes
	var ch := 8 if k == 4 else 2
	match k:
		1:
			m.sphere(Vector3(0, 1.17, -0.035), Vector3(0.19, 0.18, 0.175), W, 18, 10)
			m.sphere(Vector3(0, 1.02, -0.10), Vector3(0.17, 0.20, 0.10), W, 14, 8)
			m.marque(ch)
		3:
			m.sphere(Vector3(0, 1.18, -0.035), Vector3(0.185, 0.17, 0.17), W, 18, 10)
			m.sphere(Vector3(0, 1.38, -0.05), 0.095, W, 14, 8)
			m.marque(ch)
			for s in [-1, 1]:
				m.sphere(Vector3(s * 0.175, 1.06, 0.02), 0.022, W, 7, 5)
			m.marque(6)
		_:
			m.sphere(Vector3(0, 1.185, -0.035), Vector3(0.178, 0.155, 0.165), W, 18, 10)
			m.marque(ch)
	match k:
		2:
			m.tour(I, [Vector2(0.24, 1.25), Vector2(0.24, 1.265), Vector2(0.155, 1.275), Vector2(0.165, 1.52), Vector2(0, 1.525)], W, 18)
			m.marque(7)
			m.tour(I, [Vector2(0.158, 1.28), Vector2(0.162, 1.33)], W, 18)
			m.marque(0)
			m.sphere(Vector3(0, 1.075, 0.158), Vector3(0.06, 0.014, 0.02), W, 8, 5)
			m.marque(ch)
		4:
			m.tour(I, [Vector2(0.23, 1.24), Vector2(0.22, 1.255), Vector2(0.17, 1.27), Vector2(0.15, 1.37), Vector2(0, 1.39)], W, 18)
			m.marque(0)
			for s in [-1, 1]:
				m.tore(Vector3(s * 0.065, 1.15, 0.165), 0.036, 0.007, W, 12, 5)
			m.marque(6)
		7:
			m.sphere(Vector3(0, 1.22, -0.01), Vector3(0.185, 0.13, 0.178), W, 16, 8)
			m.boite(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, 1.23, 0.20)), Vector3(0.22, 0.02, 0.14), W)
			m.marque(0)
	return m


func debut() -> void:
	_n.fill(0)


func ajouter(forme: int, pos: Vector3, dir: Vector2, teinte: Color, graine: float, marche: float, assis: float, alerte := 0.0) -> void:
	var i := _n[forme]
	var mm := mms[forme]
	if i >= mm.instance_count:
		return
	_n[forme] = i + 1
	var b := Basis(Vector3.UP, atan2(dir.x, dir.y)).scaled(Vector3.ONE * (0.95 + 0.12 * graine))
	mm.set_instance_transform(i, Transform3D(b, pos))
	mm.set_instance_color(i, teinte)
	mm.set_instance_custom_data(i, Color(graine, marche, assis, alerte))


func fin() -> void:
	for i in 8:
		mms[i].visible_instance_count = _n[i]
