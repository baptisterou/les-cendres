class_name Effets
## Étincelles, explosions, ondes : petits nœuds qui se retirent seuls.

static func gerbe(ou: Node3D, p: Vector3, c: Color, n := 24, vit := 9.0, duree := 0.6, taille := 0.10, gravite := 6.0, dir := Vector3.UP, ecart := 180.0) -> void:
	var e := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * taille
	e.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(c.r * 3.0, c.g * 3.0, c.b * 3.0)
	e.material_override = m
	e.amount = n
	e.one_shot = true
	e.explosiveness = 0.95
	e.lifetime = duree
	e.direction = dir
	e.spread = ecart
	e.initial_velocity_min = vit * 0.25
	e.initial_velocity_max = vit
	e.gravity = Vector3.DOWN * gravite
	e.damping_min = 1.0
	e.damping_max = 3.0
	var k := Curve.new()
	k.add_point(Vector2(0, 1)); k.add_point(Vector2(1, 0))
	e.scale_amount_curve = k
	e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ou.add_child(e)
	e.global_position = p
	e.emitting = true
	ou.get_tree().create_timer(duree + 0.3, false).timeout.connect(e.queue_free)

static func eclair(ou: Node3D, p: Vector3, c: Color, force := 6.0, portee := 16.0, duree := 0.35, halo := 2.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = c
	l.omni_range = portee
	l.light_energy = force
	ou.add_child(l)
	l.global_position = p
	var h := MeshInstance3D.new()
	h.mesh = QuadMesh.new()
	var m := Lueurs.halo_mat(c, force * 0.8, halo)
	h.material_override = m
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	l.add_child(h)
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "light_energy", 0.0, duree)
	t.tween_method(func(v: float) -> void: m.set_shader_parameter("force", v), force * 0.8, 0.0, duree)
	t.chain().tween_callback(l.queue_free)

static func explosion(ou: Node3D, p: Vector3, c := Color(1.0, 0.45, 0.15)) -> void:
	eclair(ou, p, c, 9.0, 26.0, 0.5, 4.5)
	gerbe(ou, p, c, 46, 17.0, 0.9, 0.16)
	gerbe(ou, p, Color(0.9, 0.9, 1.0), 20, 26.0, 0.45, 0.07, 2.0)
	onde(ou, p, c, 9.0, 0.45)

## Anneau de choc qui s'ouvre face à la caméra.
static func onde(ou: Node3D, p: Vector3, c: Color, r := 10.0, duree := 0.6, plat := false) -> void:
	var i := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.93; t.outer_radius = 1.0; t.rings = 64; t.ring_segments = 6
	i.mesh = t
	var m := Marque.anneau_mat(c, 3.0)
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ou.add_child(i)
	i.global_position = p
	var cam := ou.get_viewport().get_camera_3d()
	if cam and not plat and cam.global_position.distance_to(p) > 1.0:
		var d := (cam.global_position - p).normalized()
		i.global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, PI / 2)
	i.scale = Vector3.ONE * 0.2
	var w := i.create_tween().set_parallel()
	w.tween_property(i, "scale", Vector3.ONE * r, duree).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	w.tween_method(func(v: float) -> void: m.set_shader_parameter("force", v), 3.0, 0.0, duree)
	w.chain().tween_callback(i.queue_free)

static func trait_(ou: Node3D, a: Vector3, b: Vector3, c: Color, ep := 0.06, duree := 0.25) -> void:
	var i := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = Vector3(ep, ep, 1)
	i.mesh = m
	var x := StandardMaterial3D.new()
	x.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	x.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	x.albedo_color = Color(c.r * 5, c.g * 5, c.b * 5)
	i.material_override = x
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ou.add_child(i)
	i.global_position = (a + b) * 0.5
	var d := b - a
	if d.length() > 0.1:
		i.global_basis = Basis.looking_at(d.normalized(), Vector3.UP if absf(d.normalized().y) < 0.95 else Vector3.RIGHT)
		i.scale = Vector3(1, 1, d.length())
	var w := i.create_tween().set_parallel()
	w.tween_property(x, "albedo_color", Color.BLACK, duree)
	w.tween_property(i, "scale", Vector3(0.1, 0.1, d.length()), duree)
	w.chain().tween_callback(i.queue_free)
