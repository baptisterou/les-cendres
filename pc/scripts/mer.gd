class_name Mer
extends Node3D
## La mer suit la caméra en anneaux ; le lac de Lorn a son propre plan.

const LAC := 102.0
const BORD: Array[Vector2] = [Vector2(1978, -1996), Vector2(2080, -1975), Vector2(2310, -1930), Vector2(2590, -2040), Vector2(2760, -2300), Vector2(2670, -2590), Vector2(2425, -2735), Vector2(2180, -2650), Vector2(2060, -2410), Vector2(1975, -2200)]
const COUCHE := 1 << 18          # l'eau a sa couche : le miroir ne la filme pas
var mat: ShaderMaterial
var mat_lac: ShaderMaterial
var _anneaux: MeshInstance3D

func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/mer.gdshader")
	mat.set_shader_parameter("vagues", load("res://assets/matieres/vagues.png"))
	mat.set_shader_parameter("ecume", load("res://assets/matieres/ecume.png"))
	mat_lac = mat.duplicate()
	mat_lac.set_shader_parameter("lac", true)
	mat_lac.set_shader_parameter("fond", Color(0.05, 0.13, 0.14))
	_anneaux = MeshInstance3D.new()
	_anneaux.mesh = _maille()
	_anneaux.material_override = mat
	_anneaux.layers = COUCHE
	_anneaux.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_anneaux.custom_aabb = AABB(Vector3(-26000, -4, -26000), Vector3(52000, 8, 52000))
	_anneaux.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_anneaux)
	var l := MeshInstance3D.new()
	var bord := PackedVector2Array()
	for q in BORD:
		bord.append(Vector2(q.x - 2345, q.y + 2330))
	var o := []
	o.resize(Mesh.ARRAY_MAX)
	var st := PackedVector3Array()
	for q in bord:
		st.append(Vector3(q.x, 0, q.y))
	o[Mesh.ARRAY_VERTEX] = st
	o[Mesh.ARRAY_INDEX] = Geometry2D.triangulate_polygon(bord)
	var p := ArrayMesh.new()
	p.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, o)
	l.mesh = p
	l.material_override = mat_lac
	l.layers = COUCHE
	l.position = Vector3(2345, LAC, -2330)
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(l)
	# la Corrèze et ses étangs
	if FileAccess.file_exists("res://assets/monde/riviere.bin"):
		var r := []
		r.resize(Mesh.ARRAY_MAX)
		r[Mesh.ARRAY_VERTEX] = FileAccess.get_file_as_bytes("res://assets/monde/riviere.bin").to_vector3_array()
		var pr := ArrayMesh.new()
		pr.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r)
		var riv := MeshInstance3D.new()
		riv.mesh = pr
		riv.material_override = mat_lac
		riv.layers = COUCHE
		riv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(riv)

## Disque dont les mailles grandissent avec la distance.
func _maille() -> ArrayMesh:
	var st := PackedVector3Array([Vector3.ZERO])
	var ix := PackedInt32Array()
	var c := 128
	var r := 2.0
	var n := 0
	while r < 25000.0:
		for i in c:
			var a := TAU * (i + 0.5 * (n % 2)) / c
			st.append(Vector3(cos(a) * r, 0, sin(a) * r))
		r += maxf(1.4, r * 0.055)
		n += 1
	for i in c:
		ix.append_array([0, 1 + (i + 1) % c, 1 + i])
	for k in n - 1:
		for i in c:
			var a := 1 + k * c + i
			var b := 1 + k * c + (i + 1) % c
			var d := a + c
			var e := b + c
			if k % 2 == 0:
				ix.append_array([a, b, d, b, e, d])
			else:
				ix.append_array([a, e, d, a, b, e])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = st
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

func vois(p: Vector3) -> void:
	_anneaux.position = Vector3(snappedf(p.x, 1.0), 0, snappedf(p.z, 1.0))


## Reflets planaires : la mer prend l'image du miroir, ou revient au seul reflet du ciel.
func plan(image: Texture2D) -> void:
	var s: Shader = load("res://shaders/mer_plan.gdshader" if image else "res://shaders/mer.gdshader")
	if mat.shader != s:
		mat.shader = s
	if image:
		mat.set_shader_parameter("reflet", image)
