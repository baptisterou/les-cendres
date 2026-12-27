extends SceneTree
## Transforme /tmp/cartes/<nom> (sorti de tools/batir) en assets/cartes/<nom>/carte.res.
## godot --headless -s tools/assembler.gd -- sanatorium

var d := ""

func lis(nom: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(d + "/" + nom)

func _init() -> void:
	for nom in OS.get_cmdline_user_args():
		assemble(nom)
	quit()

func assemble(nom: String) -> void:
	d = "/tmp/cartes/" + nom
	var infos: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(d + "/infos.json"))
	var nb: int = infos.blocs
	var r := DonneesCarte.new()
	r.infos = infos
	var t := FileAccess.get_file_as_string(d + "/tailles.txt").strip_edges().split(" ")
	r.volume_taille = Vector3i(int(t[2]), int(t[3]), int(t[4]))
	r.cases = Vector3i(int(t[5]), int(t[6]), int(t[7]))
	r.octets = int(t[8])
	r.volume = lis("vol.bin")
	r.visible = lis("vis.bin")
	r.opaques.resize(nb); r.decoupes.resize(nb); r.calques.resize(nb); r.formes.resize(nb)
	var f := FileAccess.open(d + "/paquets.bin", FileAccess.READ)
	while f.get_position() < f.get_length():
		var bloc := f.get_32()
		var genre := f.get_32()
		var ns := f.get_32()
		var ni := f.get_32()
		if genre == 3:
			var forme := ConcavePolygonShape3D.new()
			var tr := f.get_buffer(ns * 12).to_vector3_array()
			for i in range(0, tr.size(), 3):   # Godot tourne dans l'autre sens
				var v := tr[i + 1]
				tr[i + 1] = tr[i + 2]
				tr[i + 2] = v
			forme.data = tr
			forme.backface_collision = true
			r.formes[bloc] = forme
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
		var drap := Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		drap |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		if genre == 0:
			a[Mesh.ARRAY_TEX_UV2] = f.get_buffer(ns * 8).to_vector2_array()
			a[Mesh.ARRAY_CUSTOM2] = f.get_buffer(ns * 4)
			drap |= Mesh.ARRAY_CUSTOM_RGBA8_UNORM << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT
		a[Mesh.ARRAY_INDEX] = f.get_buffer(ni * 4).to_int32_array()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, drap | Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		[r.opaques, r.decoupes, r.calques][genre][bloc] = m
	var ch := "res://assets/cartes/%s/carte.res" % nom
	ResourceSaver.save(r, ch, ResourceSaver.FLAG_COMPRESS)
	print(nom, " : ", nb, " blocs, ", FileAccess.get_file_as_bytes(ch).size() / 1048576, " Mo")
