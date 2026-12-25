class_name Effets
extends Node3D
## Particules, ondes et traînée : tout ce qui rend un bond agréable.

const POUSSIERES := [Color("f0cfa8"), Color("e0b080"), Color("ffe08a"), Color("d8f4ff"), Color("ffb0a8"), Color("ffffff"), Color("58c98a"), Color("ffffff")]
const LONG := 22              # points de la traînée

static var _grains := {}

var _eclats: Array = []
var _tour := 0
var _ondes: Array = []        # {noeud, mat, u, force}
var _vapeur: CPUParticles3D
var _flottants: CPUParticles3D
var _ruban := ImmediateMesh.new()
var _points: Array = []       # [position, âge]
var _mruban: StandardMaterial3D
var _teinte := Color("bff6ff")
var _bulles: CPUParticles3D
var _monde := 0


## Petit disque doux, partagé par toutes les particules.
static func grain_de_lumiere(taille: float, ajout := false) -> QuadMesh:
	var cle := "%s%s" % [taille, ajout]
	if _grains.has(cle):
		return _grains[cle]
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if ajout:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.disable_fog = true
	m.albedo_texture = disque([0.0, 0.35, 1.0], [1.0, 0.75, 0.0])
	var q := QuadMesh.new()
	q.size = Vector2(taille, taille)
	q.material = m
	_grains[cle] = q
	return q


static func disque(pas: Array, alphas: Array) -> GradientTexture2D:
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array(pas)
	gr.colors = PackedColorArray(alphas.map(func(a): return Color(1, 1, 1, a)))
	g.gradient = gr
	return g


func construire(monde: int, bernard: Bernard) -> void:
	_monde = monde
	var fondu := Gradient.new()
	fondu.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var pousse := Curve.new()
	pousse.add_point(Vector2(0, 0.45)); pousse.add_point(Vector2(0.25, 1.0)); pousse.add_point(Vector2(1, 0.15))
	for i in 8:
		var p := _particules(26, 0.6, 14)
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.spread = 62
		p.gravity = Vector3(0, -5, 0) if monde != 1 else Vector3(0, 2.0, 0)
		p.damping_min = 2.0
		p.damping_max = 4.0
		p.scale_amount_min = 0.35
		p.scale_amount_max = 1.2
		p.scale_amount_curve = pousse
		p.color_ramp = fondu
		_eclats.append(p)
	for i in 5:
		var n := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(2, 2)
		n.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_fog = true
		m.albedo_texture = disque([0.0, 0.72, 0.88, 1.0], [0.0, 0.0, 1.0, 0.0])
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.visible = false
		add_child(n)
		_ondes.append({"noeud": n, "mat": m, "u": 1.0, "force": 1.0})
	_vapeur = _particules(18, 1.1, 24)
	_vapeur.reparent(bernard.corps, false)
	_vapeur.direction = Vector3(0.8, 1, 0)
	_vapeur.spread = 14
	_vapeur.initial_velocity_min = 0.5
	_vapeur.initial_velocity_max = 1.2
	_vapeur.gravity = Vector3(0, 0.8, 0)
	_vapeur.scale_amount_min = 0.5
	_vapeur.scale_amount_max = 1.5
	_vapeur.color = Color(1, 1, 1, 0.5)
	_vapeur.color_ramp = fondu
	_vapeur.position = Vector3(0.82, 0.38, 0.05)
	# ce qui flotte dans l'air de chaque monde
	_flottants = _particules(0, 9.0, [46, 60, 54, 34, 70][monde], [0.20, 0.16, 0.13, 0.16, 0.12][monde], monde in [2, 4])
	_flottants.preprocess = 9.0
	_flottants.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_flottants.emission_box_extents = Vector3(9, 11, 3.5)
	_flottants.direction = [Vector3(1, 0.1, 0), Vector3(0.1, 1, 0), Vector3(0.6, 0.4, 0), Vector3(0.7, 0.3, 0), Vector3(0.25, 1, 0)][monde]
	_flottants.spread = 28
	_flottants.initial_velocity_min = [0.3, 0.4, 0.15, 0.2, 0.8][monde]
	_flottants.initial_velocity_max = [0.9, 1.1, 0.5, 0.6, 2.2][monde]
	_flottants.gravity = Vector3.ZERO
	_flottants.scale_amount_min = 0.25
	_flottants.scale_amount_max = 0.8
	_flottants.color = [Color(1, 0.95, 0.8, 0.55), Color(0.85, 1.0, 1.0, 0.45), Color(1.0, 0.95, 0.55, 0.75), Color(1.0, 0.86, 0.66, 0.45), Color(1.0, 0.55, 0.18, 0.95)][monde]
	var va := Curve.new()
	va.add_point(Vector2(0, 0)); va.add_point(Vector2(0.2, 1)); va.add_point(Vector2(0.8, 1)); va.add_point(Vector2(1, 0))
	_flottants.scale_amount_curve = va
	if monde == 1:
		_bulles = _particules(0, 1.4, 12, 0.24)
		_bulles.direction = Vector3.UP
		_bulles.spread = 12
		_bulles.initial_velocity_min = 1.0
		_bulles.initial_velocity_max = 2.4
		_bulles.gravity = Vector3(0, 1.4, 0)
		_bulles.scale_amount_min = 0.25
		_bulles.scale_amount_max = 0.9
		_bulles.color = Color(0.9, 1.0, 1.0, 0.65)
	# traînée : un ruban qui s'affine
	var r := MeshInstance3D.new()
	r.mesh = _ruban
	_mruban = StandardMaterial3D.new()
	_mruban.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mruban.vertex_color_use_as_albedo = true
	_mruban.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mruban.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mruban.disable_fog = true
	r.material_override = _mruban
	r.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	r.custom_aabb = AABB(Vector3(-60, -30, -5), Vector3(120, 200, 10))
	add_child(r)


func _particules(vit: int, vie: float, n: int, taille := 0.22, ajout := false) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = grain_de_lumiere(taille, ajout)
	p.amount = n
	p.lifetime = vie
	p.local_coords = false
	p.initial_velocity_max = vit * 0.1
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p


func teinter(i: int) -> void:
	_teinte = Color(Bernard.COULEURS[i].corps, 1.0).lightened(0.62)


func eclat(o: Vector3, c: Color, f: float, sens := Vector3.UP) -> void:
	_tour = (_tour + 1) % _eclats.size()
	var p: CPUParticles3D = _eclats[_tour]
	p.position = o
	p.direction = sens
	p.color = c
	p.initial_velocity_min = f * 0.12
	p.initial_velocity_max = clampf(f * 0.45, 1.2, 6.0)
	p.restart()


func onde(o: Vector3, n: Vector2, c: Color, force: float) -> void:
	for q in _ondes:
		if q.u >= 1.0:
			q.u = 0.0
			q.force = force
			q.mat.albedo_color = c
			q.noeud.position = o
			q.noeud.rotation = Vector3(0, 0, n.angle() - PI * 0.5)
			q.noeud.visible = true
			return


## Atterrissage : poussière qui s'écarte le long de la surface.
func poser(o: Vector3, n: Vector2, mat: int, force: float) -> void:
	var c: Color = POUSSIERES[maxi(mat, 0)]
	eclat(o, c, force, Vector3(n.x, n.y, 0.25))
	onde(o, n, Color(c.lightened(0.4), 0.6), clampf(force / 12.0, 0.35, 1.2))


## Départ d'un bond.
func pousser(o: Vector3, v: Vector2, en_vol: bool) -> void:
	eclat(o - Vector3(v.x, v.y, 0) * 0.4, _teinte if en_vol else Color(1, 1, 1, 0.9), 3.0 + 5.0 * v.length(), Vector3(-v.x, -v.y, 0.1))
	if en_vol:
		onde(o, v, Color(_teinte, 0.75), 0.9)
		_points.clear()


func fete(o: Vector3) -> void:
	var cols := [Color("ffd166"), Color("ff7a4d"), Color("7fe6ff"), Color("8ff0a4"), Color("ff9dc4"), Color("fffaf0")]
	for i in 6:
		get_tree().create_timer(0.18 * i).timeout.connect(func():
			var a := i * 1.05
			eclat(o + Vector3(cos(a) * 1.4, 1.0 + 0.5 * sin(a * 2.0), 0.6), cols[i], 13.0)
			onde(o + Vector3(0, 0.2, 0.3), Vector2.UP, Color(cols[i], 0.6), 1.5 + i * 0.3))


func animer(b: Vector2, vit: Vector2, file: bool, tension: float, foyer: Vector2, dt: float) -> void:
	_vapeur.emitting = tension > 0.12
	_flottants.position = Vector3(foyer.x, foyer.y, 0.5)
	if _bulles:
		_bulles.position = Vector3(b.x + 0.3, b.y + 0.6, 0.1)
	for q in _ondes:
		if q.u < 1.0:
			q.u = minf(1.0, q.u + dt * 2.6)
			var s: float = q.force * (0.35 + 1.25 * (1.0 - pow(1.0 - q.u, 3.0)))
			q.noeud.scale = Vector3(s, s * 0.42, s)
			q.mat.albedo_color.a = 0.65 * (1.0 - q.u)
			q.noeud.visible = q.u < 1.0
	# ruban
	for p in _points:
		p[1] += dt
	while not _points.is_empty() and (_points[0][1] > 0.34 or _points.size() > LONG):
		_points.pop_front()
	if file and (_points.is_empty() or b.distance_to(_points[-1][0]) > 0.16):
		_points.append([b, 0.0])
	_ruban.clear_surfaces()
	if _points.size() < 2:
		return
	_ruban.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var n := _points.size()
	for i in n + 1:
		var p: Vector2 = b if i == n else _points[i][0]
		var avant: Vector2 = _points[maxi(i - 1, 0)][0]
		var d: Vector2 = (p - avant) if i > 0 else (_points[1][0] - p)
		if d.length_squared() < 1e-6:
			d = vit if vit.length_squared() > 0.01 else Vector2.UP
		d = d.normalized()
		var u := float(i) / n
		var w := 0.34 * u
		var c := Color(_teinte, 0.62 * u * u)
		for s in [-1.0, 1.0]:
			_ruban.surface_set_color(c)
			_ruban.surface_add_vertex(Vector3(p.x - d.y * w * s, p.y + d.x * w * s, -0.35))
	_ruban.surface_end()
