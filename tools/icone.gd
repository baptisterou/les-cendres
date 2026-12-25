extends SceneTree
# xvfb-run godot --rendering-driver opengl3 -s tools/icone.gd : rend l'icône depuis le vrai modèle de Bernard.
func _initialize() -> void:
	var j = load("res://scenes/jeu.tscn").instantiate()
	root.add_child(j)
	for i in 5: await process_frame
	var sv := SubViewport.new()
	sv.size = Vector2i(864, 864)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_8X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var b := Bernard.new()
	sv.add_child(b)
	b.construire(j.decor.mat)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-40, -30, 0)
	s.light_energy = 1.3
	sv.add_child(s)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("ffd9c8")
	we.environment.ambient_light_energy = 0.7
	sv.add_child(we)
	var c := Camera3D.new()
	c.fov = 20
	sv.add_child(c)
	c.position = Vector3(0.1, 1.0, 9.6)
	c.look_at(Vector3(0.12, 0.36, 0))
	for i in 60:
		b.poser(Vector2.ZERO, Vector2(0.78, 0.80), Vector2.ZERO, true, 1.0 / 60.0)
		for p in b.paupieres: p.visible = false
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png("/tmp/bernard.png")
	quit()
