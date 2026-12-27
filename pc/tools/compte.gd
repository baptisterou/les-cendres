extends SceneTree
## Qui coûte quoi : triangles par famille, avec et sans ombres.
func _initialize() -> void:
	var monde: Monde = Monde.new()
	root.add_child(monde)
	var cam := Camera3D.new()
	cam.fov = 70; cam.near = .1; cam.far = 16000
	root.add_child(cam)
	await process_frame
	monde.peuple.batit()
	monde.peuple.portee(150.0)
	monde.ciel.avance = false
	cam.position = Vector3(-150, 60, 250); cam.rotation_degrees = Vector3(-12, -60, 0)
	monde.vois(cam)
	var rs := RenderingServer
	for etape in (OS.get_cmdline_user_args() if OS.get_cmdline_user_args() else ["tout", "sans ombres", "sans herbe", "sans silhouettes", "sans arbres", "sans fins", "sans gros", "sans murs"]):
		match etape:
			"sans ombres":
				for l in monde.ciel.find_children("*", "DirectionalLight3D", true, false): l.shadow_enabled = false
			"sans herbe":
				for h in monde.peuple.herbes: h.free()
				monde.peuple.herbes.clear()
			"sans silhouettes":
				for i in monde.peuple.silhouettes: rs.instance_set_visible(i, false)
			"sans arbres":
				for k in monde.peuple._bois:
					for r in monde.peuple._bois[k]: rs.free_rid(r)
				monde.peuple._bois.clear()
			"sans fins", "sans gros", "sans murs":
				for i in monde.peuple.genres[{"sans fins": 8, "sans gros": 1, "sans murs": 0}[etape]]: rs.instance_set_visible(i, false)
		for k in 3: await process_frame
		await rs.frame_post_draw
		print("%-18s %6d k triangles %5d dessins" % [etape, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, rs.get_rendering_info(rs.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	quit()
