extends SceneTree
## /tmp/pc/mod/<nom> -> assets/modules/<nom>.res. godot --headless -s tools/assembler.gd -- [noms ou préfixes]

func _initialize() -> void:
	var q := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute("res://assets/modules")
	for nom in DirAccess.get_directories_at("/tmp/pc/mod"):
		var ok := q.is_empty()
		for x in q:
			ok = ok or nom.begins_with(x)
		var s := "res://assets/modules/%s.res" % nom
		if ok and FileAccess.file_exists("/tmp/pc/mod/%s/infos.json" % nom):
			if q.is_empty() and FileAccess.file_exists(s) and FileAccess.get_modified_time(s) > FileAccess.get_modified_time("/tmp/pc/mod/%s/infos.json" % nom):
				continue
			assemble(nom, s)
	quit()

func assemble(nom: String, sortie: String) -> void:
	var d := "/tmp/pc/mod/" + nom
	var infos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/infos.json"))
	var r := ModuleBaie.new()
	r.infos = infos
	for b in int(infos.blocs):
		r.mailles.append({})
		r.formes.append(null)
	var f := FileAccess.open(d + "/paquets.bin", FileAccess.READ)
	var tri := 0
	while f.get_position() < f.get_length():
		var bloc := f.get_32()
		var genre := f.get_32()
		var ns := f.get_32()
		var ni := f.get_32()
		if genre == 7:
			var c := ConcavePolygonShape3D.new()
			c.data = f.get_buffer(ns * 12).to_vector3_array()
			c.backface_collision = true
			r.formes[bloc] = c
			continue
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = f.get_buffer(ns * 12).to_vector3_array()
		a[Mesh.ARRAY_NORMAL] = f.get_buffer(ns * 12).to_vector3_array()
		a[Mesh.ARRAY_TANGENT] = f.get_buffer(ns * 16).to_float32_array()
		a[Mesh.ARRAY_TEX_UV] = f.get_buffer(ns * 8).to_vector2_array()
		a[Mesh.ARRAY_COLOR] = f.get_buffer(ns * 16).to_color_array()
		a[Mesh.ARRAY_CUSTOM0] = f.get_buffer(ns * 4)
		a[Mesh.ARRAY_CUSTOM1] = f.get_buffer(ns * 4)
		var drap := (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES
		if genre == 0:
			var uv := f.get_buffer(ns * 8).to_vector2_array()
			var lx: float = infos.lm[0]
			for i in uv.size():
				uv[i].x /= lx
			a[Mesh.ARRAY_TEX_UV2] = uv
		a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		tri += ni / 3
		var m: ArrayMesh
		if (genre <= 2 or genre == 8) and ni > 1200:
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", drap)
			im.generate_lods(25.0, 60.0, [])
			m = im.get_mesh()
		else:
			m = ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, drap)
		r.mailles[bloc][int(genre)] = m
	var im := Image.load_from_file(d + "/lm.png")
	if im and im.get_width() >= 4 and im.get_height() >= 4:
		im.convert(Image.FORMAT_RGBA8)
		im.compress(Image.COMPRESS_BPTC, Image.COMPRESS_SOURCE_GENERIC)
		r.lumiere = ImageTexture.create_from_image(im)
	ResourceSaver.save(r, sortie, ResourceSaver.FLAG_COMPRESS)
	print("%-24s %6d triangles, %.1f Mo" % [nom, tri, FileAccess.get_file_as_bytes(sortie).size() / 1048576.0])
