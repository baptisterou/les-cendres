class_name Scans
extends Node3D
## Les modèles scannés (Poly Haven, licence CC0) : rochers semés par tools/monde/biomes.py, objets du campement.
## Les rochers sont dessinés par paquets de 256 m ; ceux qui entourent le drone deviennent solides.

const DOSSIER := "res://assets/scans/"
const ROCHES := ["rock_moss_set_01", "rock_moss_set_02", "boulder_01", "namaqualand_boulder_04", "rock_07"]
const CASE := 256.0
const PORTEE := 900.0

var types: Array = []              # {mesh, mat, taille, forme}
var _r := PackedFloat32Array()
var _cases := {}                   # Vector2i -> indices
var _corps := {}                   # indice -> RID
var _tic := 0

static func scene(nom: String) -> Node3D:
	var f := DOSSIER + nom + "/" + nom + ".gltf"
	if not ResourceLoader.exists(f):
		return null
	return (load(f) as PackedScene).instantiate()

static func _maillages(n: Node, o: Array) -> void:
	if n is MeshInstance3D:
		o.append(n)
	for c in n.get_children():
		_maillages(c, o)

func prepare() -> void:
	for nom in ROCHES:
		var s := scene(nom)
		if s == null:
			continue
		var l: Array = []
		_maillages(s, l)
		for m: MeshInstance3D in l:
			var b: AABB = m.mesh.get_aabb()
			var t := maxf(b.size.x, maxf(b.size.y, b.size.z))
			if t < 0.01 or types.size() >= 16:
				continue
			# chaque bloc est ramené à un mètre de large, posé sur son centre, un quart enterré
			var base := Transform3D(Basis().scaled(Vector3.ONE / t), -Vector3(b.get_center().x, b.position.y + b.size.y * 0.3, b.get_center().z) / t)
			types.append({"mesh": m.mesh, "base": base, "haut": b.size.y / t, "forme": m.mesh.create_convex_shape(true, true)})
		s.free()
	if types.is_empty() or not FileAccess.file_exists("res://assets/monde/rochers.bin"):
		return
	_r = FileAccess.get_file_as_bytes("res://assets/monde/rochers.bin").to_float32_array()
	var par := {}
	for i in _r.size() / 6:
		var c := Vector2i(floori(_r[i * 6] / CASE), floori(_r[i * 6 + 2] / CASE))
		var k := Vector3i(c.x, c.y, int(_r[i * 6 + 5]) % types.size())
		if not par.has(k):
			par[k] = PackedInt32Array()
		par[k].append(i)
		if not _cases.has(c):
			_cases[c] = PackedInt32Array()
		_cases[c].append(i)
	for k: Vector3i in par:
		var l: PackedInt32Array = par[k]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = types[k.z].mesh
		mm.instance_count = l.size()
		for j in l.size():
			mm.set_instance_transform(j, _place(l[j]))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.visibility_range_end = PORTEE
		mi.visibility_range_end_margin = 60.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.position = Vector3.ZERO
		add_child(mi)

func _place(i: int) -> Transform3D:
	var t: Dictionary = types[int(_r[i * 6 + 5]) % types.size()]
	var e := _r[i * 6 + 4]
	var rot := _r[i * 6 + 3]
	var b := Basis(Vector3.UP, rot) * Basis(Vector3.RIGHT, sin(rot * 7.0) * 0.25) * Basis(Vector3.FORWARD, cos(rot * 5.0) * 0.25)
	return Transform3D(b.scaled(Vector3.ONE * e), Vector3(_r[i * 6], _r[i * 6 + 1], _r[i * 6 + 2])) * (t.base as Transform3D)

## Les rochers proches du drone prennent un corps solide ; les autres le rendent.
func touche(p: Vector3) -> void:
	_tic += 1
	if _tic % 20 != 1 or _cases.is_empty():
		return
	var veut := {}
	var c0 := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	for dz in [-1, 0, 1]:
		for dx in [-1, 0, 1]:
			var l: PackedInt32Array = _cases.get(c0 + Vector2i(dx, dz), PackedInt32Array())
			for i in l:
				var e := _r[i * 6 + 4]
				if Vector2(_r[i * 6] - p.x, _r[i * 6 + 2] - p.z).length_squared() < (70.0 + e) * (70.0 + e):
					veut[i] = true
	for i in _corps.keys():
		if not veut.has(i):
			PhysicsServer3D.free_rid(_corps[i])
			_corps.erase(i)
	for i in veut:
		if not _corps.has(i):
			var corps := PhysicsServer3D.body_create()
			PhysicsServer3D.body_set_mode(corps, PhysicsServer3D.BODY_MODE_STATIC)
			PhysicsServer3D.body_set_space(corps, get_world_3d().space)
			PhysicsServer3D.body_add_shape(corps, (types[int(_r[i * 6 + 5]) % types.size()].forme as Shape3D).get_rid())
			PhysicsServer3D.body_set_state(corps, PhysicsServer3D.BODY_STATE_TRANSFORM, _place(i))
			PhysicsServer3D.body_set_collision_layer(corps, 1)
			_corps[i] = corps

func _exit_tree() -> void:
	for i in _corps:
		PhysicsServer3D.free_rid(_corps[i])
