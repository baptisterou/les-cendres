class_name Foyers
extends Node3D
## Les foyers de la reconstruction (assets/monde/foyers.bin, tools/monde/habitants.py) : là où la société renaît,
## tant bien que mal. Campements, chantiers, potagers, marchés. Seuls les plus proches de la caméra existent.

const PORTEE := 340.0
const MAX := 7
var part := 1.0
var _d: PackedFloat32Array
var _vivants := {}
var _attente := 0.0
var _feux: Array[OmniLight3D] = []
var _m := {}

func prepare() -> void:
	if FileAccess.file_exists("res://assets/monde/foyers.bin"):
		_d = FileAccess.get_file_as_bytes("res://assets/monde/foyers.bin").to_float32_array()
	part = clampf(float(Etat.d.chapitre) / maxf(1.0, Histoire.nb()), 0.0, 1.0)
	for c in [["bois", Color(0.33, 0.24, 0.15), 0.85, 0.7, 2.0], ["vieux", Color(0.22, 0.19, 0.16), 0.9, 0.8, 3.0], ["toile", Color(0.34, 0.36, 0.30), 0.92, 0.45, 8.0], ["rouge", Color(0.50, 0.14, 0.10), 0.9, 0.5, 7.0],
			["bleu", Color(0.12, 0.24, 0.42), 0.9, 0.5, 7.0], ["ocre", Color(0.62, 0.44, 0.14), 0.9, 0.5, 7.0], ["terre", Color(0.13, 0.09, 0.06), 1.0, 1.0, 1.5], ["feuille", Color(0.13, 0.30, 0.08), 0.8, 0.9, 5.0],
			["chou", Color(0.30, 0.42, 0.20), 0.8, 0.9, 5.0], ["tomate", Color(0.60, 0.10, 0.05), 0.6, 0.3, 5.0], ["courge", Color(0.75, 0.40, 0.08), 0.7, 0.3, 5.0], ["pierre", Color(0.36, 0.35, 0.33), 0.95, 1.0, 2.0], ["paille", Color(0.62, 0.52, 0.30), 0.9, 0.9, 10.0]]:
		_m[c[0]] = Humain.etoffe(c[1], c[2], c[3], c[4])
	_m["acier"] = Humain.mat(Color(0.30, 0.32, 0.33), 0.45, 0.8)
	_m["braise"] = Humain.mat(Color(0.05, 0.02, 0.01), 0.9, 0.0, Color(1.0, 0.42, 0.10), 6.0)

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _d.is_empty():
		return
	var t := Time.get_ticks_msec() * 0.001
	for i in _feux.size():
		if is_instance_valid(_feux[i]):
			_feux[i].light_energy = 2.2 + sin(t * 9.0 + i * 2.1) * 0.5 + sin(t * 23.0 + i) * 0.3
	_attente -= dt
	if _attente > 0.0:
		return
	_attente = 1.0
	var p := cam.global_position
	var pres: Array = []
	for i in _d.size() / 6:
		if _d[i * 6 + 4] > 0.001 and _d[i * 6 + 4] > part:
			continue
		var d2 := Vector2(_d[i * 6] - p.x, _d[i * 6 + 1] - p.z).length_squared()
		if d2 < PORTEE * PORTEE:
			pres.append([d2, i])
	pres.sort()
	var garde := {}
	for k in mini(pres.size(), MAX):
		garde[pres[k][1]] = true
	for i in _vivants.keys():
		if not garde.has(i):
			_vivants[i].queue_free()
			_vivants.erase(i)
	var gardes: Array[OmniLight3D] = []
	for f in _feux:
		if is_instance_valid(f) and not f.is_queued_for_deletion():
			gardes.append(f)
	_feux = gardes
	for i: int in garde:
		if not _vivants.has(i):
			_vivants[i] = _batit(i)

func _pose(parent: Node3D, mesh: Mesh, o: Vector3, m: String, r := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.position = o
	i.rotation = r
	i.material_override = _m[m]
	i.visibility_range_end = 420.0
	parent.add_child(i)
	return i

## Posé sur le relief, à (x, z) du centre du foyer.
func _au_sol(n: Node3D, x: float, z: float, haut := 0.0) -> Vector3:
	var g := n.global_transform * Vector3(x, 0, z)
	return Vector3(x, Relief.hauteur(g.x, g.z) - n.global_position.y + haut, z)

func _scan(n: Node3D, nom: String, x: float, z: float, cap: float, ech := 1.0) -> void:
	var s := Scans.scene(nom)
	if s:
		n.add_child(s)
		s.position = _au_sol(n, x, z)
		s.rotation.y = cap
		s.scale = Vector3.ONE * ech

func _batit(i: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	var x := _d[i * 6]
	var z := _d[i * 6 + 1]
	n.global_position = Vector3(x, Relief.hauteur(x, z), z)
	n.rotation.y = _d[i * 6 + 3]
	var al := RandomNumberGenerator.new()
	al.seed = int(_d[i * 6 + 5]) + 7
	match int(_d[i * 6 + 2]):
		0: _campement(n, al)
		1: _chantier(n, al)
		2: _potager(n, al)
		_: _marche(n, al)
	return n

func _feu(n: Node3D, x: float, z: float) -> void:
	var c := _au_sol(n, x, z)
	for k in 9:
		var a := TAU * k / 9.0
		_pose(n, Humain.boule(0.11, 0.8), c + Vector3(cos(a) * 0.42, 0.04, sin(a) * 0.42), "pierre")
	for k in 3:
		_pose(n, ModeleDrone.cyl(0.045, 0.6, 0.05, 8), c + Vector3(0, 0.12, 0), "vieux", Vector3(1.15, k * 2.1, 0))
	_pose(n, Humain.boule(0.16, 0.5), c + Vector3(0, 0.07, 0), "braise")
	var f := OmniLight3D.new()
	f.light_color = Color(1.0, 0.55, 0.22)
	f.omni_range = 11.0
	f.position = c + Vector3(0, 0.6, 0)
	f.light_volumetric_fog_energy = 2.0
	f.distance_fade_enabled = true
	f.distance_fade_begin = 120.0
	f.distance_fade_length = 40.0
	n.add_child(f)
	_feux.append(f)

## Une toile tendue sur un faîte : tente, auvent ou étal.
func _toile(n: Node3D, c: Vector3, larg: float, prof: float, haut: float, bas: float, m: String) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var a := Vector3(-larg, bas, -prof)
	var b := Vector3(larg, bas, -prof)
	var f0 := Vector3(-larg, haut, 0)
	var f1 := Vector3(larg, haut, 0)
	var d := Vector3(-larg, bas, prof)
	var e := Vector3(larg, bas, prof)
	for t in [[a, f0, f1], [a, f1, b], [f0, d, e], [f0, e, f1]]:
		for v in t:
			st.add_vertex(v)
	st.generate_normals()
	var i := _pose(n, st.commit(), c, m)
	(i.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for sx in [-larg, larg]:
		_pose(n, ModeleDrone.cyl(0.03, haut, 0.03, 6), c + Vector3(sx, haut * 0.5, 0), "vieux")

func _campement(n: Node3D, al: RandomNumberGenerator) -> void:
	_feu(n, 0, 0)
	for k in 2 + al.randi() % 2:
		var a := al.randf() * TAU
		var t := Node3D.new()
		n.add_child(t)
		t.position = _au_sol(n, cos(a) * 5.5, sin(a) * 5.5)
		t.rotation.y = -a + PI / 2
		_toile(t, Vector3.ZERO, 1.5, 1.3, 1.5, 0.0, ["toile", "ocre", "bleu"][al.randi() % 3])
	_scan(n, "Barrel_01", 2.2, -1.8, al.randf() * TAU)
	_scan(n, "plastic_crate_03", -2.0, 1.6, al.randf() * TAU)
	_scan(n, "tree_stump_01", 1.3, 1.5, al.randf() * TAU, 0.8)
	_scan(n, "propane_tank", -2.6, -1.2, al.randf() * TAU)
	# corde à linge
	for sx in [-1.0, 1.0]:
		_pose(n, ModeleDrone.cyl(0.03, 2.0, 0.03, 6), _au_sol(n, sx * 2.4, -4.2, 1.0), "vieux")
	_pose(n, ModeleDrone.boite(4.8, 0.012, 0.012), _au_sol(n, 0, -4.2, 1.9), "vieux")
	for k in 4:
		_pose(n, ModeleDrone.boite(0.5, 0.6, 0.02), _au_sol(n, -1.6 + k * 1.05, -4.2, 1.58), ["rouge", "bleu", "toile", "ocre"][al.randi() % 4])

func _chantier(n: Node3D, al: RandomNumberGenerator) -> void:
	# une ossature neuve : poteaux, lisses, quelques chevrons, un pan de planches déjà posé
	var L := 5.0
	var P := 3.6
	for sx in [-1.0, 0.0, 1.0]:
		for sz in [-1.0, 1.0]:
			_pose(n, ModeleDrone.boite(0.14, 2.8, 0.14), _au_sol(n, sx * L * 0.5, sz * P * 0.5, 1.4), "bois")
	var h0 := _au_sol(n, 0, 0).y
	for sz in [-1.0, 1.0]:
		_pose(n, ModeleDrone.boite(L + 0.2, 0.14, 0.14), Vector3(0, h0 + 2.8, sz * P * 0.5), "bois")
	for k in 5:
		for sz in [-1.0, 1.0]:
			if k < 3 or sz < 0.0:
				_pose(n, ModeleDrone.boite(0.08, 0.12, 2.3), Vector3(-L * 0.5 + k * L / 4.0, h0 + 3.35, sz * 0.92), "bois", Vector3(sz * 0.62, 0, 0))
	for k in 6:
		_pose(n, ModeleDrone.boite(0.03, 2.2 - 0.0, 0.42), Vector3(-L * 0.5 - 0.06, h0 + 1.25, -P * 0.5 + 0.3 + k * 0.46), "bois" if k % 3 else "vieux")
	# échafaudage
	for sx in [0.6, 2.4]:
		for sz in [0.0, 0.9]:
			_pose(n, ModeleDrone.cyl(0.03, 3.4, 0.03, 6), Vector3(sx, h0 + 1.7, P * 0.5 + 0.5 + sz), "acier")
	for y in [1.5, 3.0]:
		_pose(n, ModeleDrone.boite(2.2, 0.05, 0.9), Vector3(1.5, h0 + y, P * 0.5 + 0.95), "vieux")
	# tas de planches, tréteaux, brouette
	for k in 5:
		_pose(n, ModeleDrone.boite(3.2, 0.05, 0.22), _au_sol(n, -1.0 + al.randf() * 0.2, -P - 0.6 + (k % 3) * 0.24, 0.05 + (k / 3) * 0.06), "bois", Vector3(0, al.randf_range(-0.05, 0.05), 0))
	for sx in [-0.8, 0.8]:
		_pose(n, ModeleDrone.boite(0.08, 0.8, 0.7), _au_sol(n, 4.6 + sx, -1.0, 0.4), "vieux")
	_pose(n, ModeleDrone.boite(2.2, 0.05, 0.6), _au_sol(n, 4.6, -1.0, 0.83), "bois")
	_scan(n, "metal_toolbox", 4.4, -1.0, 0.4)
	_scan(n, "portable_generator", 5.0, 2.2, al.randf() * TAU)
	var b := Node3D.new()
	n.add_child(b)
	b.position = _au_sol(n, -5.0, 2.0)
	b.rotation.y = al.randf() * TAU
	_pose(b, ModeleDrone.boite(0.6, 0.28, 0.9), Vector3(0, 0.42, 0), "acier")
	_pose(b, ModeleDrone.cyl(0.2, 0.08, 0.2, 14), Vector3(0, 0.2, 0.55), "vieux", Vector3(0, 0, PI / 2))
	for sx in [-0.28, 0.28]:
		_pose(b, ModeleDrone.boite(0.04, 0.04, 1.5), Vector3(sx, 0.5, -0.5), "bois")

func _potager(n: Node3D, al: RandomNumberGenerator) -> void:
	var cult := ["chou", "feuille", "tomate", "courge"]
	for r in 4:
		var zz := -3.0 + r * 2.0
		var c := _au_sol(n, 0, zz)
		_pose(n, ModeleDrone.boite(7.0, 0.22, 1.2), c + Vector3(0, 0.06, 0), "terre")
		for sz in [-0.62, 0.62]:
			_pose(n, ModeleDrone.boite(7.1, 0.26, 0.04), c + Vector3(0, 0.1, sz), "vieux")
		var g: String = cult[(r + al.randi()) % 4]
		for k in 9:
			var px := -3.1 + k * 0.78
			if g == "tomate":
				_pose(n, ModeleDrone.cyl(0.012, 1.1, 0.012, 5), c + Vector3(px, 0.7, 0), "vieux")
				_pose(n, Humain.boule(0.2, 1.7), c + Vector3(px, 0.6, 0), "feuille")
				_pose(n, Humain.boule(0.05), c + Vector3(px + 0.12, 0.62, 0.13), "tomate")
				_pose(n, Humain.boule(0.045), c + Vector3(px - 0.1, 0.42, -0.14), "tomate")
			elif g == "courge":
				_pose(n, Humain.boule(0.3, 0.35), c + Vector3(px, 0.22, 0), "feuille")
				if k % 2 == 0:
					_pose(n, Humain.boule(0.15, 0.8), c + Vector3(px + 0.2, 0.26, 0.25), "courge")
			else:
				_pose(n, Humain.boule(0.19 if g == "chou" else 0.14, 0.75 if g == "chou" else 1.4), c + Vector3(px, 0.27, 0), g)
	# clôture de piquets, épouvantail, arrosoir, cabane à outils
	for k in 18:
		var a := TAU * k / 18.0
		_pose(n, ModeleDrone.cyl(0.03, 1.0, 0.035, 6), _au_sol(n, cos(a) * 5.6, sin(a) * 5.4, 0.5), "vieux")
	var ep := _au_sol(n, 4.2, 4.0)
	_pose(n, ModeleDrone.cyl(0.03, 1.9, 0.03, 6), ep + Vector3(0, 0.95, 0), "vieux")
	_pose(n, ModeleDrone.boite(1.3, 0.05, 0.05), ep + Vector3(0, 1.45, 0), "vieux")
	_pose(n, ModeleDrone.boite(0.5, 0.6, 0.12), ep + Vector3(0, 1.3, 0), "rouge")
	_pose(n, Humain.boule(0.14), ep + Vector3(0, 1.78, 0), "paille")
	_pose(n, ModeleDrone.cyl(0.24, 0.012, 0.24, 14), ep + Vector3(0, 1.88, 0), "paille")
	_pose(n, ModeleDrone.cyl(0.11, 0.26, 0.13, 12), _au_sol(n, -4.3, 3.6, 0.13), "acier")
	_scan(n, "Barrel_01", -4.6, -3.6, al.randf() * TAU)
	_scan(n, "plastic_crate_03", 3.9, -3.9, al.randf() * TAU)

func _marche(n: Node3D, al: RandomNumberGenerator) -> void:
	for k in 3 + al.randi() % 2:
		var a := TAU * k / 4.0 + al.randf_range(-0.2, 0.2)
		var e := Node3D.new()
		n.add_child(e)
		e.position = _au_sol(n, cos(a) * 4.6, sin(a) * 4.6)
		e.rotation.y = -a - PI / 2
		_pose(e, ModeleDrone.boite(2.4, 0.06, 1.0), Vector3(0, 0.85, 0), "bois")
		for sx in [-1.1, 1.1]:
			for sz in [-0.42, 0.42]:
				_pose(e, ModeleDrone.boite(0.07, 0.85, 0.07), Vector3(sx, 0.42, sz), "vieux")
		_toile(e, Vector3(0, 0, 0), 1.35, 0.9, 2.35, 1.95, ["rouge", "bleu", "ocre"][(k + al.randi()) % 3])
		for j in 5:
			var fruit: String = ["tomate", "courge", "chou", "feuille"][al.randi() % 4]
			_pose(e, ModeleDrone.boite(0.38, 0.14, 0.3), Vector3(-0.9 + j * 0.45, 0.95, al.randf_range(-0.2, 0.2)), "vieux")
			for q in 4:
				_pose(e, Humain.boule(0.065), Vector3(-0.9 + j * 0.45 + (q % 2 - 0.5) * 0.16, 1.05, (q / 2 - 0.5) * 0.14), fruit)
	_feu(n, 0, 0)
	_scan(n, "Barrel_01", 1.4, 1.2, al.randf() * TAU)
	_scan(n, "ammo_box", -1.5, 1.0, al.randf() * TAU)
	_scan(n, "plastic_crate_03", -1.2, -1.6, al.randf() * TAU)
