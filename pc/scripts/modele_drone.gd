class_name ModeleDrone
extends Node3D
## Le drone vu de l'extérieur : châssis carbone, coque peinte, moteurs, hélices floues, diodes, jauge de batterie.

var helices: Array[Node3D] = []
var _souffle: ShaderMaterial
var _jauge: Array[StandardMaterial3D] = []
var _led := Color.WHITE
static var _peinture: Shader

func _mat(t: Color, metal: float, rug: float, em := Color.BLACK, f := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = t
	m.metallic = metal
	m.roughness = rug
	if f > 0.0:
		m.emission_enabled = true
		m.emission = em
		m.emission_energy_multiplier = f
	return m

func _piece(mesh: Mesh, p: Vector3, m: Material, r := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.position = p
	i.rotation = r
	i.material_override = m
	(parent if parent else self).add_child(i)
	return i

static func boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static func cyl(r: float, h: float, r2 := -1.0, n := 20) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r2 < 0 else r2
	c.bottom_radius = r
	c.height = h
	c.radial_segments = n
	c.rings = 1
	return c

static func peinture(peau: Dictionary) -> ShaderMaterial:
	if not _peinture:
		_peinture = load("res://shaders/peinture.gdshader")
	var m := ShaderMaterial.new()
	m.shader = _peinture
	m.set_shader_parameter("a", peau.a)
	m.set_shader_parameter("b", peau.b)
	m.set_shader_parameter("motif", peau.motif)
	return m

func construis(s: Dictionary, peau: Dictionary, argos := false) -> void:
	for c in get_children():
		c.queue_free()
	helices.clear()
	_jauge.clear()
	_led = peau.led
	var carb := _mat(Color(0.030, 0.032, 0.036), 0.3, 0.42)
	var col := peinture(peau)
	var alu := _mat(Color(0.62, 0.64, 0.67), 0.95, 0.28)
	var led := _mat(Color.BLACK, 0.0, 1.0, peau.led, 5.0)
	var verre := _mat(Color(0.02, 0.02, 0.03), 0.9, 0.05, Color(1, 0.06, 0.03), 8.0 if argos else 0.0)
	_piece(boite(0.09, 0.008, 0.24), Vector3(0, -0.022, 0), carb)
	_piece(boite(0.085, 0.006, 0.22), Vector3(0, 0.030, 0.005), carb)
	for x in [-0.034, 0.034]:
		for z in [-0.09, 0.0, 0.09]:
			_piece(cyl(0.004, 0.05, -1, 8), Vector3(x, 0.004, z), alu)
	var dos := SphereMesh.new()
	dos.radius = 0.055; dos.height = 0.07; dos.radial_segments = 32; dos.rings = 14
	_piece(dos, Vector3(0, 0.032, -0.03), col).scale = Vector3(0.95, 1.1, 2.0)
	for x in [-1, 1]:                                   # flancs profilés
		var fl := _piece(boite(0.012, 0.030, 0.150), Vector3(x * 0.049, 0.006, -0.01), col)
		fl.rotation.z = x * 0.25
	_piece(boite(0.048, 0.038, 0.10), Vector3(0, 0.052, 0.075), _mat(Color(0.05, 0.05, 0.055), 0.1, 0.7))
	_piece(boite(0.050, 0.040, 0.018), Vector3(0, 0.052, 0.075), col)
	for k in 4:                                         # jauge de batterie au dos
		var m := _mat(Color.BLACK, 0, 1, peau.led, 4.0)
		_jauge.append(m)
		_piece(boite(0.007, 0.004, 0.012), Vector3(-0.015 + k * 0.010, 0.0725, 0.100), m)
	_piece(boite(0.044, 0.040, 0.034), Vector3(0, 0.010, -0.118), carb, Vector3(0.35, 0, 0))
	_piece(cyl(0.015, 0.024), Vector3(0, 0.016, -0.140), alu, Vector3(PI / 2 + 0.35, 0, 0))
	_piece(cyl(0.012, 0.004), Vector3(0, 0.021, -0.152), verre, Vector3(PI / 2 + 0.35, 0, 0))
	_piece(cyl(0.002, 0.09, -1, 6), Vector3(0.018, 0.075, 0.115), carb, Vector3(-0.6, 0, 0))
	_piece(cyl(0.009, 0.014), Vector3(0.018, 0.112, 0.140), col, Vector3(-0.6, 0, 0))
	_souffle = ShaderMaterial.new()
	_souffle.shader = load("res://shaders/helice.gdshader")
	_souffle.set_shader_parameter("led", peau.led)
	for i in 4:
		var a := PI / 4 + i * PI / 2
		var d := Vector3(cos(a), 0, sin(a) * 0.92)
		var bras := _piece(boite(0.022, 0.009, 0.165), d * 0.095 + Vector3(0, -0.014, 0), carb)
		bras.rotation.y = atan2(d.x, d.z)
		var bout := d * 0.172
		_piece(cyl(0.016, 0.020), bout, alu)
		_piece(cyl(0.017, 0.007), bout + Vector3(0, 0.013, 0), col)
		_piece(boite(0.012, 0.006, 0.05), d * 0.125 + Vector3(0, -0.021, 0), led).rotation.y = atan2(d.x, d.z)
		var h := Node3D.new()
		h.position = bout + Vector3(0, 0.022, 0)
		add_child(h)
		var pl := PlaneMesh.new()
		pl.size = Vector2.ONE * 0.145
		_piece(pl, Vector3.ZERO, _souffle, Vector3.ZERO, h).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		helices.append(h)
		if argos:
			var to := TorusMesh.new()
			to.inner_radius = 0.075; to.outer_radius = 0.088; to.rings = 32; to.ring_segments = 10
			_piece(to, h.position, col)
	if argos:                                           # œil unique sous une visière
		var o := SphereMesh.new()
		o.radius = 0.034; o.height = 0.068
		_piece(o, Vector3(0, -0.045, -0.05), verre)
		_piece(cyl(0.05, 0.02), Vector3(0, -0.028, -0.05), carb)
	_piece(boite(0.036, 0.008, 0.006), Vector3(0, 0.030, 0.122), _mat(Color.BLACK, 0, 1, Color(1.0, 0.12, 0.08), 5.0))
	scale = Vector3.ONE * float(s.taille)

func tourne(regime: float, dt: float) -> void:
	var sens := 1.0
	for h in helices:
		h.rotate_object_local(Vector3.UP, sens * (8.0 + regime * 55.0) * dt)
		sens = -sens
	if _souffle:
		_souffle.set_shader_parameter("regime", regime)

func energie(f: float) -> void:
	for k in _jauge.size():
		var plein := clampf(f * 4.0 - k, 0.0, 1.0)
		_jauge[k].emission = _led if f > 0.25 else Color(1.0, 0.18, 0.08)
		_jauge[k].emission_energy_multiplier = 4.0 * plein * (1.0 if f > 0.12 else 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.02))
