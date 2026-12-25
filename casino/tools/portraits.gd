extends SceneTree
# Portraits des personnages : xvfb-run godot --rendering-driver opengl3 -s tools/portraits.gd
func _initialize() -> void:
	await process_frame
	var sv := SubViewport.new()
	sv.size = Vector2i(320, 320)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_8X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	for d in [[Vector3(-30, -35, 0), 1.0, Color("ffe2c4")], [Vector3(-10, 130, 0), 0.8, Color("ff5fa0")]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = d[0]
		s.light_energy = d[1]
		s.light_color = d[2]
		sv.add_child(s)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("c8b8ff")
	we.environment.ambient_light_energy = 0.55
	sv.add_child(we)
	var c := Camera3D.new()
	c.fov = 24
	sv.add_child(c)
	c.position = Vector3(0.5, 1.42, 4.0)
	c.look_at(Vector3(0, 1.22, 0))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/matiere.gdshader")
	mat.set_shader_parameter("rugosite", 0.7)
	mat.set_shader_parameter("brillance", 0.3)
	var feuille := Image.create(320 * 6, 320, false, Image.FORMAT_RGBA8)
	feuille.fill(Color("3a2a4a"))
	var i := 0
	for id in Donnees.PERSOS:
		var n := buste(id).instance(mat)
		sv.add_child(n)
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.save_png("res://assets/portraits/%s.png" % id)
		feuille.blend_rect(im, Rect2i(0, 0, 320, 320), Vector2i(i * 320, 0))
		n.queue_free()
		i += 1
	feuille.save_png("/tmp/portraits.png")
	quit()


func buste(id: String) -> Maille:
	var m := Maille.new(4)
	var I := Transform3D.IDENTITY
	var N := Color("17131c")
	var peau: Color = {"basile": Color("8a5a3c"), "odette": Color("f2cdb0"), "corvo": Color("d9a98a"), "maren": Color("e8b894"), "sable": Color("f0d2bc"), "lola": Color("a86c48")}[id]
	var habit: Color = {"basile": Color("7a2238"), "odette": Color("7a4fa8"), "corvo": Color("23202c"), "maren": Color("2f4a6e"), "sable": Color("e8e0d0"), "lola": Color("e0408a")}[id]
	var chev: Color = {"basile": Color("d8d8dc"), "odette": Color("f4f0f4"), "corvo": Color("1c1a22"), "maren": Color("a84a26"), "sable": Color("f0d890"), "lola": Color("241420")}[id]
	# épaules, cou
	m.tour(Transform3D(Basis.from_scale(Vector3(1.25, 1, 0.8)), Vector3.ZERO), [Vector2(0.62, 0.0), Vector2(0.60, 0.35), Vector2(0.50, 0.58), Vector2(0.24, 0.72), Vector2(0.15, 0.74)], habit, 32)
	m.cylindre(Vector3(0, 0.66, 0), Vector3(0, 0.95, 0), 0.15, 0.14, peau, 18)
	# tête
	m.sphere(Vector3(0, 1.26, 0), Vector3(0.40, 0.44, 0.39), peau, 34, 22)
	m.sphere(Vector3(0, 1.20, 0.40), Vector3(0.06, 0.055, 0.07), peau.lightened(0.05), 14, 9)
	for s in [-1, 1]:
		m.sphere(Vector3(s * 0.39, 1.24, 0), Vector3(0.05, 0.10, 0.07), peau, 12, 8)
		m.sphere(Vector3(s * 0.145, 1.32, 0.345), Vector3(0.075, 0.085, 0.045), Color.WHITE, 16, 10)
		m.sphere(Vector3(s * 0.140, 1.315, 0.382), Vector3(0.040, 0.050, 0.022), Color("3a2418") if id != "sable" else Color("4a8ac0"), 14, 8)
		m.sphere(Vector3(s * 0.140, 1.315, 0.398), Vector3(0.022, 0.028, 0.012), N, 10, 6)
		m.sphere(Vector3(s * 0.140 + 0.014, 1.332, 0.408), 0.010, Color(1, 1, 1, 0.2), 7, 5)
		m.sphere(Vector3(s * 0.23, 1.17, 0.31), Vector3(0.07, 0.045, 0.03), peau.lerp(Color("ff6a6a"), 0.28), 12, 7)
		var inc: float = {"corvo": -0.35, "sable": -0.25, "maren": -0.12}.get(id, 0.12)
		m.boite(Transform3D(Basis(Vector3.BACK, s * -inc), Vector3(s * 0.15, 1.45, 0.365)), Vector3(0.16, 0.032, 0.04), chev.darkened(0.15) if id != "odette" else Color("c8b8c4"))
	var levres := Color("b8485a") if id in ["odette", "maren", "lola"] else peau.darkened(0.35)
	for i in 9:
		var u := (i - 4) / 4.0
		m.sphere(Vector3(u * 0.10, 1.055 + u * u * (0.030 if id != "corvo" else 0.004) + (0.02 * u if id in ["sable", "corvo"] else 0.0), 0.355 - u * u * 0.02), Vector3(0.020, 0.014, 0.012), levres, 8, 5)
	match id:
		"basile":
			m.sphere(Vector3(0, 1.36, -0.10), Vector3(0.41, 0.36, 0.36), chev, 28, 16)
			for s in [-1, 1]:
				m.sphere(Vector3(s * 0.09, 1.115, 0.38), Vector3(0.10, 0.035, 0.04), chev, 14, 8)
				m.tri(Vector3(0, 0.80, 0.47), Vector3(s * 0.17, 0.88, 0.42), Vector3(s * 0.17, 0.71, 0.46), Modeles.OR, Vector3.BACK)
			m.boite(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.55, 0.42)), Vector3(0.26, 0.42, 0.05), Color("fbf4e8"))
		"odette":
			m.sphere(Vector3(0, 1.42, -0.08), Vector3(0.45, 0.38, 0.40), chev, 28, 16)
			for i in 9:
				var a := PI * i / 8.0
				m.sphere(Vector3(cos(a) * 0.36, 1.50 + sin(a) * 0.20, 0.16), 0.12, chev.darkened(0.03 * (i % 2)), 14, 9)
			m.sphere(Vector3(0, 1.88, -0.08), 0.18, chev, 18, 11)
			for s in [-1, 1]:
				m.tore(Vector3(s * 0.15, 1.31, 0.42), 0.115, 0.013, Modeles.OR, 24, 7)
				m.sphere(Vector3(s * 0.41, 1.10, 0.04), 0.04, Color("fff8f0"), 10, 7)
			for i in 11:
				var a := PI * (i + 1) / 12.0
				m.sphere(Vector3(cos(a) * 0.27, 0.74 - sin(a) * 0.08, 0.20 + sin(a) * 0.24), 0.042, Color("fff8f0"), 10, 7)
		"corvo":
			m.sphere(Vector3(0, 1.36, -0.09), Vector3(0.415, 0.37, 0.37), chev, 28, 16)
			m.tour(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.52, 0)), [Vector2(0.66, 0.0), Vector2(0.64, 0.03), Vector2(0.43, 0.05), Vector2(0.41, 0.34), Vector2(0.30, 0.38), Vector2(0, 0.33)], Color("33303e"), 32)
			m.tour(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(0, 1.52, 0)), [Vector2(0.436, 0.05), Vector2(0.43, 0.13)], Color("b4263a"), 32)
			for i in 5:
				m.sphere(Vector3((i - 2) * 0.045, 1.115 - absf(i - 2) * 0.006, 0.385), Vector3(0.028, 0.014, 0.014), chev, 8, 5)
			m.boite(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.55, 0.42)), Vector3(0.20, 0.42, 0.05), Color("fbf4e8"))
			m.boite(Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(0, 0.53, 0.45)), Vector3(0.07, 0.40, 0.04), Color("b4263a"))
		"maren":
			m.sphere(Vector3(0, 1.38, -0.09), Vector3(0.43, 0.38, 0.39), chev, 28, 16)
			m.sphere(Vector3(0.10, 1.60, 0.12), Vector3(0.32, 0.11, 0.24), chev.lightened(0.06), 20, 12)
			for s in [-1, 1]:
				m.sphere(Vector3(s * 0.38, 1.08, -0.06), Vector3(0.10, 0.28, 0.20), chev, 16, 10)
				m.tri(Vector3(0, 0.45, 0.50), Vector3(s * 0.24, 0.76, 0.30), Vector3(s * 0.06, 0.74, 0.40), habit.lightened(0.15), Vector3.BACK)
			m.sphere(Vector3(0.34, 0.45, 0.42), Vector3(0.07, 0.085, 0.03), Modeles.OR, 12, 7)
		"sable":
			m.sphere(Vector3(0, 1.40, -0.08), Vector3(0.42, 0.37, 0.39), chev, 28, 16)
			m.sphere(Vector3(-0.08, 1.64, 0.16), Vector3(0.34, 0.12, 0.24), chev.lightened(0.05), 20, 12)
			for s in [-1, 1]:
				m.tri(Vector3(0, 0.38, 0.50), Vector3(s * 0.26, 0.76, 0.28), Vector3(s * 0.05, 0.75, 0.40), habit.darkened(0.10), Vector3.BACK)
				m.tri(Vector3(0, 0.78, 0.46), Vector3(s * 0.14, 0.85, 0.42), Vector3(s * 0.14, 0.71, 0.45), N, Vector3.BACK)
			m.tore(Vector3(0.14, 1.31, 0.42), 0.105, 0.013, Modeles.OR, 24, 7)
		"lola":
			m.sphere(Vector3(0, 1.42, -0.10), Vector3(0.50, 0.45, 0.42), chev, 28, 16)
			for i in 14:
				var a := TAU * i / 14.0
				m.sphere(Vector3(cos(a) * 0.44, 1.38 + sin(a) * 0.42, -0.10), 0.18, chev.lightened(0.04 * (i % 2)), 14, 9)
			for i in 5:
				var a := TAU * i / 5.0
				m.sphere(Vector3(0.36 + cos(a) * 0.085, 1.62 + sin(a) * 0.085, 0.24), Vector3(0.07, 0.07, 0.03), Color("ffd34d"), 12, 7)
			m.sphere(Vector3(0.36, 1.62, 0.27), 0.04, Color("e8703a"), 10, 6)
			for s in [-1, 1]:
				m.tore(Vector3(s * 0.42, 1.02, 0.04), 0.08, 0.016, Modeles.OR, 18, 7)
	return m
