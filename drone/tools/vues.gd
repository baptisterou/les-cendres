extends SceneTree
## Prend des captures d'une carte : godot -s tools/vues.gd -- carte dossier x,y,z,cap,tangage[,champ] ...
var carte: Carte
var cam: Camera3D

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	carte = Carte.new()
	root.add_child(carte)
	var t := Time.get_ticks_msec()
	carte.charge(a[0])
	print("chargée en ", Time.get_ticks_msec() - t, " ms")
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 900.0
	root.add_child(cam)
	var we := WorldEnvironment.new()
	we.environment = load("res://scripts/ambiance.gd").cree(carte.infos)
	root.add_child(we)
	photos(a)

func photos(a: PackedStringArray) -> void:
	for i in range(2, a.size()):
		var v := a[i].split_floats(",")
		cam.position = Vector3(v[0], v[1], v[2])
		cam.rotation_degrees = Vector3(v[4], v[3], 0)
		cam.fov = v[5] if v.size() > 5 else 78.0
		carte.vois(cam.position)
		var l := carte.lumiere(cam.position)
		RenderingServer.global_shader_parameter_set("g_expo", load("res://scripts/ambiance.gd").exposition(l))
		RenderingServer.global_shader_parameter_set("g_phare_pos", cam.position)
		RenderingServer.global_shader_parameter_set("g_phare_dir", -cam.basis.z)
		var f: float = load("res://scripts/ambiance.gd").force_phare(l)
		RenderingServer.global_shader_parameter_set("g_phare", Vector4(1.0 * f, 0.93 * f, 0.8 * f, 0.72))
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s/%s_%02d.jpg" % [a[1], a[0], i - 2], 0.92)
		print(i - 2, " lum ", l, "  objets ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), "  triangles ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	quit()
