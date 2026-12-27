extends SceneTree
## Peint les silhouettes d'arbres lointains : une planche de 4 x 3 cases. godot -s tools/silhouettes.gd
func _initialize() -> void:
	Matieres.prepare()
	var sv := SubViewport.new()
	var C := 512
	sv.size = Vector2i(C, C)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_4X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 60)
	cam.far = 200
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0, 0, 0)
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	cam.environment = env
	sv.add_child(cam)
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, cull_disabled; uniform sampler2D planche : source_color, filter_linear_mipmap; uniform bool bois = false; uniform sampler2DArray couleurs : source_color, filter_linear_mipmap, repeat_enable; varying vec3 t; varying flat float id; varying vec3 n; void vertex(){ t = CUSTOM0.rgb*1.3; id = floor(CUSTOM1.r*255.0+0.5); n = NORMAL; } void fragment(){ if (bois) { ALBEDO = texture(couleurs, vec3(UV,id)).rgb * t; } else { vec4 c = texture(planche, UV); if (c.a < 0.4) discard; ALBEDO = c.rgb * t * 1.15 * (0.62 + 0.38 * clamp(n.z * 0.8 + 0.4, 0.0, 1.0)); } }"
	var out := Image.create(C * 4, C * 3, false, Image.FORMAT_RGBA8)
	var inf := {}
	for k in Peuple.ESPECES.size():
		var m: ModuleBaie = load("res://assets/modules/arbre_%s.res" % Peuple.ESPECES[k])
		var n := Node3D.new()
		sv.add_child(n)
		var bb := AABB()
		var un := true
		for g in m.mailles[0]:
			var mi := MeshInstance3D.new()
			mi.mesh = m.mailles[0][g]
			var x := ShaderMaterial.new()
			x.shader = sh
			x.set_shader_parameter("planche", load("res://assets/matieres/decoupes.png"))
			x.set_shader_parameter("couleurs", load("res://assets/matieres/couleur.png"))
			x.set_shader_parameter("bois", g <= 2)
			mi.material_override = x
			n.add_child(mi)
			bb = mi.mesh.get_aabb() if un else bb.merge(mi.mesh.get_aabb())
			un = false
		var r := maxf(absf(bb.position.x), absf(bb.end.x)) * 2.0
		var bas := -0.3
		var t := maxf(r, bb.end.y - bas) * 1.02
		cam.size = t
		cam.position.y = bas + t * 0.5
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var im := sv.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		out.blit_rect(im, Rect2i(0, 0, C, C), Vector2i(k % 4, k / 4) * C)
		inf[Peuple.ESPECES[k]] = [t, bas]
		n.free()
	out.save_png("res://assets/monde/silhouettes.png")
	FileAccess.open("res://assets/monde/silhouettes.json", FileAccess.WRITE).store_string(JSON.stringify(inf))
	quit()
