extends SceneTree
## Photographie des modules seuls. godot -s tools/objet.gd -- sortie module distance cap tangage hauteur [heure] ; ...
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	Relief.charge()
	var ciel := Ciel.new()
	root.add_child(ciel)
	var cam := Camera3D.new()
	cam.fov = 60; cam.near = .1; cam.far = 4000
	root.add_child(cam)
	root.use_taa = true
	var sol := MeshInstance3D.new()
	sol.mesh = PlaneMesh.new(); sol.mesh.size = Vector2(900, 900); sol.position.y = -.05
	sol.material_override = StandardMaterial3D.new(); sol.material_override.albedo_color = Color(.33, .32, .27)
	root.add_child(sol)
	await process_frame
	ciel.avance = false
	for i in range(1, a.size()):
		var v := a[i].split(",")
		var m: ModuleBaie = load("res://assets/modules/%s.res" % v[0])
		var n := Node3D.new()
		root.add_child(n)
		for b in m.mailles:
			for g in b:
				var mi := MeshInstance3D.new()
				mi.mesh = b[g]
				mi.material_override = Matieres.bati(m) if g <= 2 else (Matieres.feuilles if g <= 4 else Matieres.calques)
				mi.set_instance_shader_parameter("peint", Color(.93, .70, .52, 1))
				n.add_child(mi)
		var c := deg_to_rad(float(v[2]))
		var but := Vector3(0, float(v[4]), 0) if v.size() < 9 else Vector3(float(v[6]), float(v[7]), float(v[8]))
		var d := float(v[1])
		var t := deg_to_rad(float(v[3]))
		cam.position = but + Vector3(sin(c) * cos(t), -sin(t), cos(c) * cos(t)) * d
		cam.look_at(but)
		ciel.heure = float(v[5]) if v.size() > 5 else 16.5
		ciel.ouverture = float(v[9]) if v.size() > 9 else 1.0
		ciel.pose_meteo("clair", true)
		ciel.expo = ciel.cible_expo()
		for k in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg("%s_%d.jpg" % [a[0], i], .93)
		n.free()
	quit()
