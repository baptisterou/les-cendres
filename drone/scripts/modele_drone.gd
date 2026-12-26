class_name ModeleDrone
extends Node3D
## Le drone vu de l'extérieur : châssis carbone, moteurs, hélices floues, diodes.

var helices: Array[Node3D] = []
var _mats: Array[ShaderMaterial] = []

func _mat(t: Color, metal: float, rug: float, carte: Carte, em := Color.BLACK, f := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/mobile.gdshader")
	if carte and carte.donnees:
		carte.regle(m)
	m.set_shader_parameter("teinte", t)
	m.set_shader_parameter("metal", metal)
	m.set_shader_parameter("rugueux", rug)
	m.set_shader_parameter("emission", em)
	m.set_shader_parameter("force", f)
	_mats.append(m)
	return m

func _piece(mesh: Mesh, p: Vector3, m: Material, r := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.position = p
	i.rotation = r
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(i)
	return i

static func boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static func cyl(r: float, h: float, r2 := -1.0, n := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r if r2 < 0 else r2
	c.bottom_radius = r
	c.height = h
	c.radial_segments = n
	c.rings = 1
	return c

func construis(s: Dictionary, carte: Carte, chasseur := false) -> void:
	var carb := _mat(Color(0.035, 0.038, 0.042), 0.35, 0.45, carte)
	var col := _mat(s.teinte, 0.25, 0.25, carte)
	var alu := _mat(Color(0.55, 0.57, 0.6), 0.9, 0.3, carte)
	var led := _mat(Color.BLACK, 0.0, 1.0, carte, s.led, 3.2)
	var oeil := _mat(Color(0.02, 0.02, 0.03), 0.9, 0.05, carte, Color(1, 0.06, 0.03), 5.0 if chasseur else 0.0)
	# deux platines, entretoises, coque profilée
	_piece(boite(0.09, 0.008, 0.24), Vector3(0, -0.022, 0), carb)
	_piece(boite(0.085, 0.006, 0.22), Vector3(0, 0.030, 0.005), carb)
	for x in [-0.034, 0.034]:
		for z in [-0.09, 0.0, 0.09]:
			_piece(cyl(0.004, 0.05, -1, 8), Vector3(x, 0.004, z), alu)
	var dos := SphereMesh.new()
	dos.radius = 0.055; dos.height = 0.07; dos.radial_segments = 20; dos.rings = 8
	var c := _piece(dos, Vector3(0, 0.032, -0.03), col)
	c.scale = Vector3(0.95, 1.1, 2.0)
	_piece(boite(0.048, 0.038, 0.10), Vector3(0, 0.052, 0.075), _mat(Color(0.05, 0.05, 0.055), 0.1, 0.7, carte))
	_piece(boite(0.050, 0.040, 0.018), Vector3(0, 0.052, 0.075), col)
	# caméra
	_piece(boite(0.044, 0.040, 0.034), Vector3(0, 0.010, -0.118), carb, Vector3(0.35, 0, 0))
	_piece(cyl(0.015, 0.024), Vector3(0, 0.016, -0.140), alu, Vector3(PI / 2 + 0.35, 0, 0))
	_piece(cyl(0.012, 0.004), Vector3(0, 0.021, -0.152), oeil, Vector3(PI / 2 + 0.35, 0, 0))
	# antenne
	_piece(cyl(0.002, 0.09, -1, 6), Vector3(0.018, 0.075, 0.115), carb, Vector3(-0.6, 0, 0))
	_piece(cyl(0.009, 0.014), Vector3(0.018, 0.112, 0.140), col, Vector3(-0.6, 0, 0))
	var hm := ShaderMaterial.new()
	hm.shader = Shader.new()
	hm.shader.code = """shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
uniform vec3 led : source_color;
uniform float regime = 0.0;
global uniform float g_expo;
void fragment() {
	vec2 u = UV * 2.0 - 1.0; float r = length(u); float a = atan(u.y, u.x);
	float p = pow(0.5 + 0.5 * cos(a * 3.0), mix(26.0, 1.2, clamp(regime * 1.6, 0.0, 1.0)));
	float d = smoothstep(1.0, 0.94, r) * smoothstep(0.08, 0.14, r);
	float bout = smoothstep(0.88, 0.96, r) * smoothstep(1.0, 0.97, r);
	ALBEDO = mix(vec3(0.10), led * 1.2, bout * 0.7); ALPHA = d * p * mix(0.85, 0.24, clamp(regime * 1.6, 0.0, 1.0)) + bout * 0.25;
}"""
	hm.set_shader_parameter("led", s.led)
	for i in 4:
		var a := PI / 4 + i * PI / 2
		var d := Vector3(cos(a), 0, sin(a) * 0.92)
		var bras := _piece(boite(0.022, 0.009, 0.165), d * 0.095 + Vector3(0, -0.014, 0), carb)
		bras.rotation.y = atan2(d.x, d.z)
		var bout := d * 0.172
		_piece(cyl(0.016, 0.020), bout + Vector3(0, 0.0, 0), alu)
		_piece(cyl(0.017, 0.007), bout + Vector3(0, 0.013, 0), col)
		_piece(boite(0.012, 0.006, 0.05), d * 0.125 + Vector3(0, -0.021, 0), led).rotation.y = atan2(d.x, d.z)
		var h := Node3D.new()
		h.position = bout + Vector3(0, 0.022, 0)
		add_child(h)
		var pl := PlaneMesh.new()
		pl.size = Vector2.ONE * 0.145
		_piece(pl, Vector3.ZERO, hm, Vector3.ZERO, h)
		helices.append(h)
		if chasseur:  # carénages
			var to := TorusMesh.new()
			to.inner_radius = 0.075; to.outer_radius = 0.086; to.rings = 24; to.ring_segments = 8
			_piece(to, h.position, col)
	_piece(boite(0.036, 0.008, 0.006), Vector3(0, 0.030, 0.122), _mat(Color.BLACK, 0, 1, carte, Color(1.0, 0.12, 0.08), 3.0))
	scale = Vector3.ONE * float(s.taille)
	set_meta("mh", hm)

func tourne(regime: float, dt: float) -> void:
	var sens := 1.0
	for h in helices:
		h.rotate_object_local(Vector3.UP, sens * (8.0 + regime * 55.0) * dt)
		sens = -sens
	(get_meta("mh") as ShaderMaterial).set_shader_parameter("regime", regime)

func studio() -> void:
	for m in _mats:
		m.set_shader_parameter("studio", 1.0)
