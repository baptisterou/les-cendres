class_name Carte
extends Node3D
## Affiche une carte : blocs, ciel, eaux, visibilité calculée d'avance, lecture de la lumière.

signal prete

var donnees: DonneesCarte
var infos: Dictionary
var vmin: Vector3
var vtaille: Vector3
var matieres: Array[ShaderMaterial] = []
var ciel: MeshInstance3D
var eaux: Array[MeshInstance3D] = []
var _instances: Array = []          # par bloc : instances de rendu
var _corps: StaticBody3D
var _case := Vector3i(-99, -99, -99)
var _vue := PackedByteArray()
var _montre := PackedByteArray()
var _pas_vis := 8.0

static func v3(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

func charge(nom: String) -> void:
	var dos := "res://assets/cartes/%s/" % nom
	donnees = load(dos + "carte.res")
	infos = donnees.infos
	vmin = v3(infos.vol_min)
	vtaille = v3(infos.vol_max) - vmin
	_pas_vis = infos.vis_pas
	var tranches: Array[Image] = []
	var t := donnees.volume_taille
	var plan := t.x * t.y * 4
	for z in t.z:
		tranches.append(Image.create_from_data(t.x, t.y, false, Image.FORMAT_RGBA8, donnees.volume.slice(z * plan, (z + 1) * plan)))
	var vol := ImageTexture3D.new()
	vol.create(Image.FORMAT_RGBA8, t.x, t.y, t.z, false, tranches)

	var opaque := _matiere("opaque", vol)
	opaque.set_shader_parameter("couleurs", load("res://assets/matieres/couleur.png"))
	opaque.set_shader_parameter("reliefs", load("res://assets/matieres/relief.png"))
	opaque.set_shader_parameter("lumiere", load(dos + "lumiere.webp"))
	opaque.set_shader_parameter("direction", load(dos + "direction.webp"))
	opaque.set_shader_parameter("mouille", infos.get("mouille", 0.0))
	var decoupe := _matiere("decoupe", vol)
	var calque := _matiere("calque", vol)
	calque.render_priority = 1
	for m in [decoupe, calque]:
		m.set_shader_parameter("planche", load("res://assets/matieres/decoupes.png"))

	_corps = StaticBody3D.new()
	add_child(_corps)
	var nb: int = infos.blocs
	_instances.resize(nb)
	_montre.resize(nb)
	_montre.fill(1)
	for b in nb:
		var l: Array[MeshInstance3D] = []
		for paire in [[donnees.opaques[b], opaque], [donnees.decoupes[b], decoupe], [donnees.calques[b], calque]]:
			if paire[0]:
				var mi := MeshInstance3D.new()
				mi.mesh = paire[0]
				mi.material_override = paire[1]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(mi)
				l.append(mi)
		_instances[b] = l
		if donnees.formes[b]:
			var c := CollisionShape3D.new()
			c.shape = donnees.formes[b]
			_corps.add_child(c)
	_fais_ciel()
	for e in infos.eaux:
		_fais_eau(e, vol)
	_fais_lumieres(vol)
	prete.emit()

## Ce qui brille : néons, ampoules, feux rouges et fenêtres, groupés par cases de 40 m pour n'afficher que le voisinage.
func _fais_lumieres(vol: Texture3D) -> void:
	var mat := _matiere("lumineux", vol)
	var tube := CylinderMesh.new()
	tube.top_radius = 1.0; tube.bottom_radius = 1.0; tube.height = 1.0; tube.radial_segments = 8; tube.rings = 1
	var bulle := SphereMesh.new()
	bulle.radius = 1.0; bulle.height = 2.0; bulle.radial_segments = 10; bulle.rings = 5
	var plan := QuadMesh.new()
	var tas := {}   # [forme, case] -> [[transform, couleur]]
	var r: Dictionary = infos.get("reperes", {})
	for q in r.get("neons", []):
		var a := v3(q.p)
		var b := v3(q.b)
		var y := (b - a).normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		_range(tas, 0, Transform3D(Basis(x * q.r, b - a, x.cross(y) * q.r), (a + b) * 0.5), Color(q.c[0], q.c[1], q.c[2]) * 1.1)
	for q in r.get("veilleuses", []):
		_range(tas, 1, Transform3D(Basis().scaled(Vector3.ONE * 0.13), v3(q.p) + Vector3.DOWN * 0.06), Color(3.4, 2.4, 1.3))
	for q in r.get("feux", []):
		_range(tas, 1, Transform3D(Basis().scaled(Vector3.ONE * 0.24), v3(q.p)), Color(5.0, 0.4, 0.25))
	for q in r.get("fenetres", []):
		_range(tas, 2, Transform3D(Basis.looking_at(-v3(q.n)) * Basis.from_scale(Vector3(q.l, q.h, 1)), v3(q.p)), Color(q.c[0], q.c[1], q.c[2]))
	for cle in tas:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.mesh = [tube, bulle, plan][cle[0]]
		mm.instance_count = tas[cle].size()
		for i in tas[cle].size():
			mm.set_instance_transform(i, tas[cle][i][0])
			var c: Color = tas[cle][i][1]
			c.a = randf() if cle[0] == 0 else 0.05
			mm.set_instance_custom_data(i, c)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if cle[0] != 2:
			mi.visibility_range_end = 170.0
		add_child(mi)

func _range(tas: Dictionary, forme: int, t: Transform3D, c: Color) -> void:
	var g := 40.0 if forme != 2 else 160.0
	var cle := [forme, Vector3i((t.origin / g).floor())]
	if not tas.has(cle):
		tas[cle] = []
	tas[cle].append([t, c])

func _matiere(nom: String, vol: Texture3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nom)
	regle(m, vol)
	matieres.append(m)
	return m

## Donne à une matière la lumière de la carte.
func regle(m: ShaderMaterial, vol: Texture3D = null) -> void:
	if vol == null:
		vol = matieres[0].get_shader_parameter("volume")
	m.set_shader_parameter("volume", vol)
	m.set_shader_parameter("vol_min", vmin)
	m.set_shader_parameter("vol_taille", vtaille)
	m.set_shader_parameter("soleil_dir", v3(infos.soleil).normalized())
	m.set_shader_parameter("soleil_coul", v3(infos.couleur_soleil))
	m.set_shader_parameter("horizon", v3(infos.horizon))
	m.set_shader_parameter("brume", Vector2(infos.brume[0], infos.brume[1]))
	m.set_shader_parameter("bruit", load("res://assets/matieres/bruit.png"))

func _fais_ciel() -> void:
	ciel = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 48
	s.rings = 24
	ciel.mesh = s
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/ciel.gdshader")
	for k in ["zenith", "horizon", "sol", "lueur"]:
		m.set_shader_parameter(k, v3(infos[k]))
	m.set_shader_parameter("soleil_dir", v3(infos.soleil).normalized())
	m.set_shader_parameter("soleil_coul", v3(infos.get("disque_soleil", infos.couleur_soleil)))
	m.set_shader_parameter("etoiles", infos.get("etoiles", 0.0))
	var nu: Array = infos.get("nuages", [0.5, 0.9, 0.35, 0.0])
	m.set_shader_parameter("nuages", Vector4(nu[0], nu[1], nu[2], nu[3]))
	m.set_shader_parameter("bruit", load("res://assets/matieres/bruit.png"))
	ciel.material_override = m
	ciel.custom_aabb = AABB(Vector3.ONE * -9000, Vector3.ONE * 18000)
	ciel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ciel)

func _fais_eau(e: Dictionary, vol: Texture3D) -> void:
	var mi := MeshInstance3D.new()
	var p := PlaneMesh.new()
	p.size = Vector2(e.x1 - e.x0, e.z1 - e.z0)
	mi.mesh = p
	mi.position = Vector3((e.x0 + e.x1) * 0.5, e.y, (e.z0 + e.z1) * 0.5)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/eau.gdshader")
	regle(m, vol)
	m.set_shader_parameter("teinte_eau", v3(e.teinte))
	if e.has("rond"):
		m.set_shader_parameter("rond", p.size.x * 0.5)
		m.set_shader_parameter("centre", mi.position)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	eaux.append(mi)

## Lumière (rgb) et part de soleil (a) en un point.
func lumiere(p: Vector3) -> Color:
	var t := donnees.volume_taille
	var q := (p - vmin) / vtaille * Vector3(t)
	var x := clampi(int(q.x), 0, t.x - 1)
	var y := clampi(int(q.y), 0, t.y - 1)
	var z := clampi(int(q.z), 0, t.z - 1)
	var i := ((z * t.y + y) * t.x + x) * 4
	var d := donnees.volume
	return Color(8.0 * pow(d[i] / 255.0, 4.0), 8.0 * pow(d[i + 1] / 255.0, 4.0), 8.0 * pow(d[i + 2] / 255.0, 4.0), d[i + 3] / 255.0)

func dans_volume(p: Vector3) -> bool:
	return AABB(vmin, vtaille).has_point(p)

## Ne montre que les blocs visibles depuis la case de la caméra (et ses voisines).
func vois(p: Vector3) -> void:
	var c := Vector3i(((p - vmin) / _pas_vis).floor())
	if c == _case:
		return
	_case = c
	var n := donnees.cases
	var nb := _instances.size()
	if c.x < 0 or c.y < 0 or c.z < 0 or c.x >= n.x or c.y >= n.y or c.z >= n.z:
		for b in nb:
			_affiche(b, 1)
		return
	_vue.resize(donnees.octets)
	_vue.fill(0)
	for d in [Vector3i.ZERO, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.UP, Vector3i.DOWN, Vector3i.FORWARD, Vector3i.BACK]:
		var q: Vector3i = c + d
		if q.x < 0 or q.y < 0 or q.z < 0 or q.x >= n.x or q.y >= n.y or q.z >= n.z:
			continue
		var o := ((q.z * n.y + q.y) * n.x + q.x) * donnees.octets
		for i in donnees.octets:
			_vue[i] |= donnees.visible[o + i]
	for b in nb:
		_affiche(b, (_vue[b >> 3] >> (b & 7)) & 1)

func _affiche(b: int, v: int) -> void:
	if _montre[b] != v:
		_montre[b] = v
		for mi in _instances[b]:
			mi.visible = v == 1
