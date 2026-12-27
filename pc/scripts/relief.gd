class_name Relief
extends Node3D
## Le terrain : carreaux de détail croissant autour de la caméra, et collisions chargées autour du drone.

const N := 2048
const PAS := 3.0
const DEMI := 3072.0
const NORD := 4416.0             # Corrèze, au nord de la baie
const NZ := 3520                  # lignes du terrain, du nord au sud
const CARREAU := 32               # mailles par côté
const FIN := 1.5                  # maille la plus fine, en mètres
const NIVEAUX := 10
const TUILE := 64                 # mailles d'une tuile de collision

static var h := PackedFloat32Array()
static var masques: Image

var matiere: ShaderMaterial
var _mm: MultiMesh
var _mo: MultiMesh
var _vu := Vector3(1e9, 0, 0)
var _portee := 2.3
var _q := 2.3
var _tuiles := {}                 # Vector2i -> StaticBody3D
var _liste: Array = []

static func charge() -> void:
	if h.size():
		return
	h = FileAccess.get_file_as_bytes("res://assets/monde/hauteur.bin").to_float32_array()
	masques = (load("res://assets/monde/masques.png") as Texture2D).get_image()
	if masques.is_compressed():
		masques.decompress()
	var im := Image.create_from_data(N, NZ, false, Image.FORMAT_RF, h.to_byte_array())
	var gs := RenderingServer
	_garde.append(ImageTexture.create_from_image(im))
	gs.global_shader_parameter_set("g_hauteur", _garde[0])
	var no := Image.create_from_data(N, NZ, false, Image.FORMAT_RGH, FileAccess.get_file_as_bytes("res://assets/monde/normale.bin"))
	no.generate_mipmaps()
	_garde.append(ImageTexture.create_from_image(no))
	gs.global_shader_parameter_set("g_normale", _garde[1])
	_garde.append(load("res://assets/monde/masques.png"))
	gs.global_shader_parameter_set("g_masques", _garde[2])
	var bi := (load("res://assets/monde/biomes.png") as Texture2D).get_image()
	if bi.is_compressed():
		bi.decompress()
	bi.generate_mipmaps()
	_garde.append(ImageTexture.create_from_image(bi))
	gs.global_shader_parameter_set("g_biomes", _garde[3])

static var _garde: Array[Texture2D] = []

static func hauteur(x: float, z: float) -> float:
	var u := clampf((x + DEMI) / PAS, 0.0, N - 1.001)
	var v := clampf((z + DEMI + NORD) / PAS, 0.0, NZ - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * N + i
	return lerpf(lerpf(h[k], h[k + 1], u), lerpf(h[k + N], h[k + N + 1], u), v)

## Forêt (r), route (g), ville (b), présence du terrain (a).
static func masque(x: float, z: float) -> Color:
	return masques.get_pixel(clampi(int((x + DEMI) / PAS), 0, N - 1), clampi(int((z + DEMI + NORD) / PAS), 0, NZ - 1))

func _ready() -> void:
	charge()
	matiere = ShaderMaterial.new()
	matiere.shader = load("res://shaders/terrain.gdshader")
	matiere.set_shader_parameter("couleurs", load("res://assets/matieres/couleur.png"))
	matiere.set_shader_parameter("reliefs", load("res://assets/matieres/relief.png"))
	matiere.set_shader_parameter("bruit", load("res://assets/matieres/bruit.png"))
	var st := PackedVector3Array()
	var ix := PackedInt32Array()
	for j in CARREAU + 1:
		for i in CARREAU + 1:
			st.append(Vector3(i - CARREAU / 2, 0, j - CARREAU / 2))
	for j in CARREAU:
		for i in CARREAU:
			var k := j * (CARREAU + 1) + i
			ix.append_array([k, k + 1, k + CARREAU + 2, k, k + CARREAU + 2, k + CARREAU + 1])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = st
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = m
	_mm.instance_count = 900
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.material_override = matiere
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.custom_aabb = AABB(Vector3(-30000, -100, -30000), Vector3(60000, 900, 60000))
	mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(mi)
	# ombres du relief : la même forme, en plus grossier et un peu enfoncée
	_mo = _mm.duplicate()
	_mo.instance_count = 0
	_mo.instance_count = 300
	var mo := mi.duplicate()
	mo.multimesh = _mo
	mo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var m2 := matiere.duplicate()
	m2.set_shader_parameter("enfonce", 0.4)
	mo.material_override = m2
	add_child(mo)

func detail(q: float) -> void:
	_portee = q
	_vu.x = 1e9

func vois(p: Vector3) -> void:
	if p.distance_squared_to(_vu) < 9.0:
		return
	_vu = p
	_remplit(_mm, _portee)
	_remplit(_mo, 0.8)

func _remplit(mm: MultiMesh, portee: float) -> void:
	_liste.clear()
	_q = portee
	var t := CARREAU * FIN * pow(2.0, NIVEAUX - 1)
	for i in [-0.5, 0.5]:
		for j in [-0.5, 0.5]:
			_coupe(Vector2(i, j) * t, NIVEAUX - 1)
	var n := mini(_liste.size(), mm.instance_count)
	for i in n:
		var c: Array = _liste[i]
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(c[0].x, 0, c[0].y)))
		var k: float = FIN * pow(2.0, c[1])
		mm.set_instance_custom_data(i, Color(k, _rayon(c[1]), 0, 0))
	mm.visible_instance_count = n

func _rayon(niv: int) -> float:
	return CARREAU * FIN * pow(2.0, niv) * _q

func _coupe(c: Vector2, niv: int) -> void:
	var t := CARREAU * FIN * pow(2.0, niv)
	var d := Vector2(maxf(absf(_vu.x - c.x) - t * 0.5, 0.0), maxf(absf(_vu.z - c.y) - t * 0.5, 0.0)).length()
	d = maxf(d, 0.0)
	var haut := maxf(0.0, _vu.y - 420.0)
	d = sqrt(d * d + haut * haut)
	if niv > 0 and d < _rayon(niv - 1):
		for i in [-0.25, 0.25]:
			for j in [-0.25, 0.25]:
				_coupe(c + Vector2(i, j) * t, niv - 1)
	else:
		_liste.append([c, niv])

## Collisions : les tuiles à moins de `r` mètres existent, les autres non. Une seule nouvelle tuile par appel.
func touche(p: Vector3, r := 260.0, tout := false) -> void:
	var g := TUILE * PAS
	var c := Vector2i(((Vector2(p.x, p.z) + Vector2(DEMI, DEMI + NORD)) / g).floor())
	var n := int(ceil(r / g))
	for k in _tuiles.keys():
		if absi(k.x - c.x) > n + 1 or absi(k.y - c.y) > n + 1:
			_tuiles[k].queue_free()
			_tuiles.erase(k)
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var k := c + Vector2i(i, j)
			if _tuiles.has(k) or k.x < 0 or k.y < 0 or k.x >= N / TUILE or k.y >= NZ / TUILE:
				continue
			_tuiles[k] = _tuile(k)
			if not tout:
				return

func _tuile(k: Vector2i) -> StaticBody3D:
	var f := HeightMapShape3D.new()
	var t := TUILE + 1
	f.map_width = t
	f.map_depth = t
	var d := PackedFloat32Array()
	d.resize(t * t)
	for j in t:
		var z := mini(k.y * TUILE + j, NZ - 1)
		for i in t:
			var x := mini(k.x * TUILE + i, N - 1)
			d[j * t + i] = h[z * N + x] / PAS if masques.get_pixel(x, z).a > 0.5 else NAN
	f.map_data = d
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	c.shape = f
	b.add_child(c)
	c.scale = Vector3.ONE * PAS
	b.position = Vector3((k.x + 0.5) * TUILE * PAS - DEMI, 0, (k.y + 0.5) * TUILE * PAS - DEMI - NORD)
	add_child(b)
	return b
