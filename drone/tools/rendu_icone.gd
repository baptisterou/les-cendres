extends SceneTree
## Rend le drone sur fond transparent pour l'icône : godot -s tools/rendu_icone.gd -- sortie.png
func _initialize() -> void:
	root.size = Vector2i(1024, 1024)
	root.transparent_bg = true
	root.msaa_3d = Viewport.MSAA_8X
	RenderingServer.global_shader_parameter_set("g_expo", 1.0)
	var m := ModeleDrone.new()
	root.add_child(m)
	m.construis(Drone.MODELES.luciole, null)
	m.studio()
	m.tourne(0.9, 0.0)
	m.rotation = Vector3(0.42, 0.62, -0.22)
	var c := Camera3D.new()
	c.fov = 28
	root.add_child(c)
	c.look_at_from_position(Vector3(0, 0.40, 0.92), Vector3(0, 0.015, 0))
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
