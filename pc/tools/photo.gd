extends SceneTree
## Photographie le monde depuis des points donnés.
## godot -s tools/photo.gd -- sortie "x,y,z,cap,tangage,heure[,meteo]" ...
## cap et tangage en degrés (0 = nord, 90 = ouest).

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	Relief.charge()
	var monde: Node3D = load("res://scripts/monde.gd").new()
	root.add_child(monde)
	var cam := Camera3D.new()
	cam.fov = 70
	cam.near = 0.1
	cam.far = 16000
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	root.add_child(cam)
	await process_frame
	var t0 := Time.get_ticks_msec()
	monde.peuple.batit()
	monde.peuple.portee(150.0)
	print("bâti en ", Time.get_ticks_msec() - t0, " ms")
	monde.ciel.avance = false
	cam.make_current()
	root.use_taa = true
	for i in range(1, a.size()):
		var v := a[i].split(",")
		cam.position = Vector3(float(v[0]), float(v[1]), float(v[2]))
		if v[1].begins_with("+"):
			cam.position.y = Relief.hauteur(cam.position.x, cam.position.z) + float(v[1])
		cam.rotation_degrees = Vector3(float(v[4]), float(v[3]), 0)
		monde.ciel.heure = float(v[5])
		monde.ciel.pose_meteo(v[6] if v.size() > 6 else "clair", true)
		monde.ciel.expo = monde.ciel.cible_expo()
		monde.vois(cam, true)
		var t := Time.get_ticks_msec()
		for k in 7:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s_%d.jpg" % [a[0], i], 0.93)
		print(i, " ", (Time.get_ticks_msec() - t) / 7, " ms/image, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, " k triangles, ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " dessins")
	quit()
