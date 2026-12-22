extends SceneTree
# Icône : une machine à sous sous l'enseigne de minuit. xvfb-run godot --rendering-driver opengl3 -s tools/icone.gd
func _initialize() -> void:
	await process_frame
	var sv := SubViewport.new()
	sv.size = Vector2i(864, 864)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_8X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	for d in [[Vector3(-35, -30, 0), 1.0, Color("fff0d8")], [Vector3(-15, 120, 0), 1.0, Color("ff5fa0")]]:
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
	we.environment.ambient_light_color = Color("d8c8ff")
	we.environment.ambient_light_energy = 0.7
	sv.add_child(we)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/matiere.gdshader")
	mat.set_shader_parameter("grain", load("res://assets/grain.png"))
	var m := Maille.new(3)
	Modeles._machine(m, Color("c22a40"), Color("ffcf4a"), 1, 0)
	var garde := Maille.new(3)
	for i in range(0, m.v.size(), 3):
		if (m.v[i] + m.v[i + 1] + m.v[i + 2]).z / 3.0 < 0.1:   # sans le tabouret
			for k in 3:
				garde.v.append(m.v[i + k])
				garde.n.append(m.n[i + k])
				garde.c.append(m.c[i + k])
	for q in [[-0.62, 0.0, 0.35, 5, Color("ffc94d")], [0.62, 0.0, 0.30, 7, Color("4fb0ff")], [0.42, 0.0, 0.55, 3, Color("5fd08a")]]:
		for i in q[3]:
			garde.tour(Transform3D(Basis(), Vector3(q[0], i * 0.085, q[2])), [Vector2(0.19, 0), Vector2(0.20, 0.02), Vector2(0.20, 0.065), Vector2(0.18, 0.08), Vector2(0, 0.08)], q[4] if i % 2 == 0 else Color("fff4e0"), 26)
	sv.add_child(garde.instance(mat))
	var c := Camera3D.new()
	c.fov = 22
	sv.add_child(c)
	c.position = Vector3(1.7, 2.1, 7.2)
	c.look_at(Vector3(0.0, 0.80, -0.2))
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.save_png("/tmp/icone_avant.png")
	quit()
