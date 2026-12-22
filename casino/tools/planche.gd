extends SceneTree
# Planche de tous les modèles, ou vignettes : xvfb-run godot --rendering-driver opengl3 -s tools/planche.gd -- [vignettes]
func _initialize() -> void:
	await process_frame
	var vig := OS.get_cmdline_user_args().has("vignettes")
	var sv := SubViewport.new()
	sv.size = Vector2i(256, 256)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_8X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-50, 20, 0)
	s.light_energy = 1.2
	sv.add_child(s)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0, 0, 0, 0)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color("e8d8ff")
	we.environment.ambient_light_energy = 0.8
	sv.add_child(we)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(c)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/matiere.gdshader")
	mat.set_shader_parameter("grain", load("res://assets/grain.png"))
	var ids := Donnees.OBJETS.keys()
	var feuille := Image.create(256 * 6, 256 * 5, false, Image.FORMAT_RGBA8)
	feuille.fill(Color("3a2a4a"))
	for i in ids.size():
		var m := Modeles.construire(ids[i])
		var n := m.instance(mat)
		sv.add_child(n)
		var bb := n.mesh.get_aabb()
		var o := bb.get_center()
		c.position = o + Vector3(6, 6.2, 8)
		c.look_at(o)
		var t := Donnees.taille(ids[i], 0)
		c.size = maxf(bb.size.y * 0.86 + (t.x + t.y) * 0.30, (t.x * 0.85 + t.y * 0.62) * 1.02)
		await process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		if vig:
			im.save_png("res://assets/vignettes/%s.png" % ids[i])
		feuille.blend_rect(im, Rect2i(0, 0, 256, 256), Vector2i(i % 6 * 256, i / 6 * 256))
		n.queue_free()
	feuille.save_png("/tmp/planche.png")
	quit()
