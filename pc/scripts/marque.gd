class_name Marque
extends Node3D
## Colonne de lumière discrète posée sur un objectif, et anneau de passage.

var coul := Color(1.0, 0.78, 0.36)
var rayon := 4.0
var _col: MeshInstance3D
var _ann: MeshInstance3D
var _m: ShaderMaterial
var _ma: ShaderMaterial

static func colonne_mat(c: Color) -> ShaderMaterial:
	var s := Shader.new()
	s.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled; uniform vec3 coul : source_color; uniform float force = 0.5; varying float d;
void vertex() { d = distance((MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz, CAMERA_POSITION_WORLD); }
void fragment() { float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 2.0); ALBEDO = coul * force * f * UV.y * UV.y * smoothstep(3.0, 30.0, d); }"
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("coul", c)
	return m

static func anneau_mat(c: Color, f := 1.8) -> ShaderMaterial:
	var s := Shader.new()
	s.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled; uniform vec3 coul : source_color; uniform float force = 1.8; global uniform float g_temps;
void fragment() { float a = UV.x * 6.2831853; ALBEDO = coul * force * (0.55 + 0.45 * sin(a * 6.0 - g_temps * 5.0)); }"
	var m := ShaderMaterial.new()
	m.shader = s
	m.set_shader_parameter("coul", c)
	m.set_shader_parameter("force", f)
	return m

func pose(p: Vector3, r: float, c: Color, colonne := true, dir := Vector3.ZERO) -> void:
	global_position = p
	rayon = r
	if _col == null:
		_col = MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 1.0; cy.bottom_radius = 1.0; cy.height = 1.0; cy.cap_top = false; cy.cap_bottom = false; cy.radial_segments = 24
		_col.mesh = cy
		_m = colonne_mat(c)
		_col.material_override = _m
		add_child(_col)
		_ann = MeshInstance3D.new()
		_ma = anneau_mat(c)
		_ann.material_override = _ma
		add_child(_ann)
		for x in [_col, _ann]:
			x.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_m.set_shader_parameter("coul", c)
	_ma.set_shader_parameter("coul", c)
	_col.visible = colonne
	_col.scale = Vector3(minf(r, 5.0) * 0.6, 260.0, minf(r, 5.0) * 0.6)
	_col.position.y = 130.0
	var t := TorusMesh.new()
	t.outer_radius = r
	t.inner_radius = r - 0.07 - r * 0.012
	t.rings = 72
	t.ring_segments = 8
	_ann.mesh = t
	_ann.basis = Basis()
	if dir != Vector3.ZERO:
		var d := dir.normalized()
		_ann.basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI / 2)
	else:
		_ann.basis = Basis(Vector3.RIGHT, PI / 2)
	set_meta("libre", dir == Vector3.ZERO)

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam and _ann and get_meta("libre", true):
		var d := cam.global_position - global_position
		if d.length() > 1.0:
			_ann.global_basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI / 2)
