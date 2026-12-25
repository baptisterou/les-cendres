class_name Fond
extends SubViewport
## Le lointain de chaque monde : ciel, reliefs, bêtes et machines qu'on n'atteint jamais.

var monde := 0
var finesse := 2.4            # l'écran divisé par ce nombre
var cam := Camera3D.new()
var soleil := DirectionalLight3D.new()
var env := Environment.new()
var ciel := MeshInstance3D.new()
var mciel := ShaderMaterial.new()
var _mat: ShaderMaterial
var _anime: Array = []        # [noeud, fonction(temps)]


func construire(monde_: int, amb: Ambiance) -> void:
	monde = monde_
	own_world_3d = true
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	msaa_3d = Viewport.MSAA_2X
	size = Vector2i(300, 600)
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.fog_density = 0.93
	cam.environment = env
	cam.fov = 32
	cam.near = 5.0
	cam.far = 280
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(cam)
	soleil.rotation_degrees = Vector3(-46, -34, 0)
	add_child(soleil)
	mciel.shader = load("res://shaders/ciel.gdshader")
	mciel.set_shader_parameter("grain", amb.grain)
	mciel.render_priority = -100
	ciel.mesh = QuadMesh.new()
	ciel.material_override = mciel
	ciel.position.z = -270
	cam.add_child(ciel)
	_mat = amb.matiere({"relief": 0.0, "echelle": 0.06, "caustique": 0.0, "force_lisere": 0.12})
	call("_" + Niveau.MONDES[monde].id, amb)


func suivre(c: Camera3D, q: Dictionary, foyer: Vector2, t: Vector2, temps: float) -> void:
	var fen := Vector2(DisplayServer.window_get_size())
	var s := Vector2i(maxi(64, int(fen.x / finesse)), maxi(64, int(fen.y / finesse)))
	if s != size:
		size = s
	cam.transform = c.transform
	soleil.light_color = q.sol
	soleil.light_energy = q.e
	var d := c.position.z
	env.fog_depth_begin = d + 8.0
	env.fog_depth_end = d + (100.0 if monde != 1 else 62.0)
	env.fog_light_color = q.bas.lerp(q.milieu, 0.62)
	env.background_color = q.bas
	for k in ["haut", "milieu", "bas", "halo"]:
		mciel.set_shader_parameter(k, q[k])
	mciel.set_shader_parameter("etoiles", q.et)
	mciel.set_shader_parameter("defile", foyer.y)
	mciel.set_shader_parameter("ratio", t.x / t.y)
	var y := foyer.y
	var u := clampf(y / 100.0, 0.0, 1.0)
	var portrait := t.y > t.x
	if monde == 0:
		mciel.set_shader_parameter("lune", Vector2(lerpf(0.26, 0.42, u), lerpf(0.67, 0.80, u)) if portrait else Vector2(lerpf(0.16, 0.36, u), lerpf(0.78, 0.84, u)))
		mciel.set_shader_parameter("taille_lune", lerpf(0.032, 0.085, u * u) * (1.0 if portrait else 1.4))
		mciel.set_shader_parameter("vis_lune", 1.0 - smoothstep(98.0, 104.0, y))
		mciel.set_shader_parameter("soleil", Vector2(0.80, lerpf(0.36, 0.05, clampf(y / 62.0, 0, 1))))
	else:
		mciel.set_shader_parameter("lune", Vector2(0.24, 0.80))
		mciel.set_shader_parameter("taille_lune", 0.05)
		mciel.set_shader_parameter("vis_lune", 1.0 if monde == 3 else 0.0)
		mciel.set_shader_parameter("soleil", [Vector2.ZERO, Vector2(0.62, 1.05), Vector2(0.72, 0.74), Vector2(0.74, 0.40), Vector2(0.5, 0.16)][monde])
		mciel.set_shader_parameter("disque_soleil", 1.0 if monde == 3 else 0.0)
		mciel.set_shader_parameter("rayons", [0.0, 0.8, 0.7, 0.0, 0.25][monde])
		mciel.set_shader_parameter("nuages", [1.0, 0.25, 0.5, 1.0, 1.4][monde])
	var h := 270.0 * Ambiance.DEMI * 2.0 * 1.02
	ciel.scale = Vector3(h * t.x / t.y, h, 1)
	for a in _anime:
		a[1].call(a[0], temps)


func _poser(m: Maille, mat: Material = null) -> MeshInstance3D:
	var i := m.instance(mat if mat else _mat, false)
	add_child(i)
	return i


# ---------- la montagne sans mer ----------

func pic(m: Maille, o: Vector3, r: float, h: float, cols: Array, neige: Color, n := 9, et := 5) -> void:
	var gr := []
	for j in et + 1:
		var u := float(j) / et
		var l := []
		for i in n:
			var a := TAU * i / n + u * 0.3
			var rr := r * pow(1.0 - u, 0.8) * m.alea.randf_range(0.8, 1.15)
			l.append(o + Vector3(cos(a) * rr, h * u + (m.alea.randf_range(-0.05, 0.05) * h if j > 0 and j < et else 0.0), sin(a) * rr))
		gr.append(l)
	for j in et:
		for i in n:
			var i2 := (i + 1) % n
			var c: Color = neige if j >= et - 2 and neige.a > 0.0 else cols[(i + j) % cols.size()]
			var dh: Vector3 = (gr[j][i] + gr[j][i2]) * 0.5 - o
			dh.y = h * 0.1
			m.quad(gr[j][i], gr[j][i2], gr[j + 1][i2], gr[j + 1][i], m.varie(c, 0.03), dh)


func _nuages(n: int, y0: float, y1: float, bas: Color, haut: Color) -> void:
	for lot in 3:
		var m := Maille.new(31 + lot)
		for i in n / 3:
			var o := Vector3(m.alea.randf_range(-60, 74), m.alea.randf_range(y0, y1), m.alea.randf_range(-80, -34))
			var g := m.alea.randf_range(0.8, 1.7)
			for k in 9:
				var u := (k - 4.0) / 4.5
				var r := m.alea.randf_range(1.6, 2.6) * (1.15 - absf(u)) * g
				m.sphere(o + Vector3(u * 6.5 * g, r * 0.55, m.alea.randf_range(-1.4, 1.4)), Vector3(r * 1.35, r * 0.85, r), bas.lerp(haut, smoothstep(y0, y1, o.y)), 14, 8)
		var i := _poser(m)
		_anime.append([i, func(q: Node3D, t: float): q.position.x = sin(t * 0.02 + lot * 2.0) * 9.0])


func _oiseaux(n: int, blanc: Color, plume: Color, h: float) -> void:
	for i in n:
		var m := Maille.new(i)
		for s in [-1.0, 1.0]:
			m.tri(Vector3(0, 0, -0.15), Vector3(0, 0, 0.2), Vector3(s * 0.7, 0.28, 0.0), blanc, Vector3.UP)
			m.tri(Vector3(0, 0, -0.15), Vector3(0, 0, 0.2), Vector3(s * 0.7, 0.28, 0.0), blanc.darkened(0.12), Vector3.DOWN)
			m.tri(Vector3(s * 0.7, 0.28, 0.0), Vector3(s * 0.58, 0.25, 0.18), Vector3(s * 1.2, 0.12, 0.12), plume, Vector3.UP)
		m.sphere(Vector3(0, 0, 0.06), Vector3(0.12, 0.12, 0.38), blanc, 8, 6)
		var c := Vector3(6.0 + sin(i * 2.4) * 11.0, 7.0 + i * h / n, -16.0 - (i % 3) * 5.0)
		var r := 7.0 + i % 4 * 2.0
		_anime.append([_poser(m), func(q: Node3D, t: float):
			var u: float = t * (0.25 + 0.04 * (i % 5)) + i * 1.7
			q.position = c + Vector3(cos(u) * r, sin(u * 2.0) * 0.8, sin(u) * r * 0.4)
			q.rotation.y = -u
			q.scale.y = 1.0 + 0.6 * sin(t * 7.0 + i)])


func _montagne(_amb: Ambiance) -> void:
	var m := Maille.new(12)
	var gres := [Color("d98a72"), Color("c9786c"), Color("e39c7c")]
	for i in 30:
		var z := m.alea.randf_range(-105.0, -30.0)
		var x := 6.0 + m.alea.randf_range(-1.0, 1.0) * (30.0 - z * 0.9)
		if absf(x - 7.0) < 24.0 and z > -45.0:
			x += 34.0 * signf(x - 6.0)
		pic(m, Vector3(x, -3.0, z), m.alea.randf_range(4, 11), m.alea.randf_range(10, 54), gres, Color(0, 0, 0, 0), 12, 8)
	# le fond de mer découvert, jusqu'à l'horizon
	for i in 24:
		for j in 10:
			var p := []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				p.append(Vector3(-140.0 + k[0] * 12.0, -2.2 + sin(k[0] * 1.7 + k[1] * 2.3) * 1.3, -16.0 - k[1] * 14.0))
			m.quad(p[0], p[1], p[2], p[3], m.varie(Color("f2c998"), 0.02), Vector3.UP)
	# côtes de baleine et navires couchés
	for i in 9:
		var x := -44.0 + i * 2.2
		var h := 5.0 * sin(PI * (i + 1.5) / 11.0)
		for s in [-1.0, 1.0]:
			var q := Vector3(x, -1.5, -20.0 + s * 2.5)
			for k in 6:
				var u := (k + 1) / 6.0
				var q2 := Vector3(x + u * 0.8, -1.5 + h * sin(u * PI * 0.6), -20.0 + s * 2.5 * cos(u * PI * 0.45))
				m.cylindre(q, q2, 0.3 - u * 0.15, 0.27 - u * 0.15, Color("fbf1e2"), 8)
				q = q2
	for q in [[-26.0, -46.0, 0.3], [44.0, -38.0, -0.25]]:
		m.boite(Transform3D(Basis(Vector3.BACK, q[2]), Vector3(q[0], 0.6, q[1])), Vector3(13, 3.6, 4), Color("8e4a3f"))
		m.cylindre(Vector3(q[0], 1, q[1]), Vector3(q[0] - q[2] * 20.0, 12, q[1]), 0.25, 0.12, Color("a9744a"), 6)
	_poser(m)
	_nuages(42, 26.0, 125.0, Color(1.0, 0.95, 0.94, 0.86), Color("c3b6dc"))
	_oiseaux(9, Color("fffaf0"), Color("5d6478"), 60.0)


# ---------- le Grand Récif ----------

func _recif(amb: Ambiance) -> void:
	var m := Maille.new(21)
	var cols := [Color("2f6f94"), Color("3a86a4"), Color("28608c")]
	for i in 26:
		var z := m.alea.randf_range(-62.0, -16.0)
		var x := 5.0 + m.alea.randf_range(-1.0, 1.0) * (18.0 - z * 0.7)
		if absf(x - 5.0) < 13.0 and z > -30.0:
			x += 17.0 * signf(x - 5.0)
		pic(m, Vector3(x, -4.0, z), m.alea.randf_range(3, 7), m.alea.randf_range(14, 74), cols, Color("6cc0b4"), 10, 9)
	_poser(m)
	# grands varechs
	var k := Maille.new(5)
	for i in 34:
		var o := Vector3(m.alea.randf_range(-34, 44), -4.0, m.alea.randf_range(-34, -13))
		var h := m.alea.randf_range(12, 62)
		var c := k.varie(Color("3f9a78") if i % 3 else Color("8a8f4a"), 0.06)
		k.souple(-4.0, 0.018, func(): _varech(k, o, h, c))
	_poser(k)
	# bancs de poissons
	for i in 9:
		var f := Maille.new(i)
		var c: Color = [Color("ffd166"), Color("ff8f6b"), Color("dff6ff")][i % 3]
		for j in 16:
			var o := Vector3(f.alea.randf_range(-3.4, 3.4), f.alea.randf_range(-1.1, 1.1), f.alea.randf_range(-1.4, 1.4))
			f.sphere(o, Vector3(0.38, 0.17, 0.07), c, 8, 6)
			f.tri(o + Vector3(-0.32, 0, 0), o + Vector3(-0.62, 0.2, 0), o + Vector3(-0.62, -0.2, 0), c.darkened(0.12), Vector3.BACK)
		var y := 5.0 + i * 8.0
		var z := -11.0 - (i % 4) * 4.0
		var sens := 1.0 if i % 2 else -1.0
		_anime.append([_poser(f), func(q: Node3D, t: float):
			var u := fposmod(t * (0.9 + 0.12 * i) + i * 13.0, 64.0) - 32.0
			q.position = Vector3(5.0 + u * sens, y + sin(t * 0.5 + i) * 1.1, z)
			q.scale = Vector3(sens, 1.0, 1.0 + 0.4 * sin(t * 8.0))])
	# la mère de toutes les raies
	for i in 2:
		var r := Maille.new(3)
		for s in [-1.0, 1.0]:
			for g in 8:
				var a := g / 8.0
				var b := (g + 1) / 8.0
				var pa := Vector3(s * a * 4.6, a * a * 1.0, 0)
				var pb := Vector3(s * b * 4.6, b * b * 1.0, 0)
				var la := 1.9 * (1.0 - a * a)
				var lb := 1.9 * (1.0 - b * b)
				r.quad(pa + Vector3(0, 0, -la), pa + Vector3(0, 0, la * 0.8), pb + Vector3(0, 0, lb * 0.4), pb + Vector3(0, 0, -lb * 0.9), Color("35557f"), Vector3.UP)
				r.quad(pa + Vector3(0, -0.12, -la), pa + Vector3(0, -0.12, la * 0.8), pb + Vector3(0, -0.02, lb * 0.4), pb + Vector3(0, -0.02, -lb * 0.9), Color("cfe8ee"), Vector3.DOWN)
		r.sphere(Vector3.ZERO, Vector3(1.0, 0.34, 1.9), Color("35557f"), 14, 8)
		r.cylindre(Vector3(0, 0, -1.7), Vector3(0, 0.1, -6.4), 0.1, 0.02, Color("35557f"), 6)
		_anime.append([_poser(r), func(q: Node3D, t: float):
			var u := t * 0.11 + i * PI
			q.position = Vector3(5.0 + cos(u) * 21.0, 26.0 + i * 28.0 + sin(u * 2.0) * 4.0, -27.0 + sin(u) * 9.0)
			q.rotation = Vector3(-0.3, -u + PI, 0.12 * sin(t))
			q.scale.y = 1.0 + 1.3 * sin(t * 1.5 + i)])
	_rayons(amb, 9, 90.0, Color(0.55, 0.95, 0.95, 0.30), -20.0)


func _varech(m: Maille, o: Vector3, h: float, c: Color) -> void:
	var n := int(h / 1.6)
	var q := o
	for j in n:
		var u := (j + 1.0) / n
		var q2 := o + Vector3(sin(u * 5.0 + o.x) * 0.9, h * u, 0)
		var l := 0.55 * (1.1 - u)
		m.quad(q + Vector3(-0.12, 0, 0), q + Vector3(0.12, 0, 0), q2 + Vector3(0.10, 0, 0), q2 + Vector3(-0.10, 0, 0), c, Vector3.BACK)
		for s in [-1.0, 1.0]:
			m.tri(q2, q2 + Vector3(s * (0.8 + l), 0.7, 0.1), q2 + Vector3(s * 0.2, 0.9, 0), c.lightened(0.06 * (j % 3)), Vector3.BACK)
		q = q2


## Grands rayons obliques, qui respirent.
func _rayons(amb: Ambiance, n: int, h: float, c: Color, z: float) -> void:
	var m := Maille.new(77)
	m.ombrage = 0.0
	for i in n:
		var x := -26.0 + 64.0 * i / n + m.alea.randf_range(-2, 2)
		m.voile(Vector3(x, h * 0.5, z - (i % 3) * 5.0), m.alea.randf_range(1.6, 4.2), h * 1.25, -0.26, c)
	_poser(m, amb.lueur({"voile": 0.6, "maille": Vector2(0.10, 0.012), "defile": Vector2(0.008, 0.003)}))


# ---------- la forêt des champignons ----------

func _foret(amb: Ambiance) -> void:
	var m := Maille.new(33)
	var cols := [Color("7c9c8c"), Color("6c9088"), Color("88a894")]
	for i in 30:
		var z := m.alea.randf_range(-70.0, -14.0)
		var x := 5.0 + m.alea.randf_range(-1.0, 1.0) * (17.0 - z * 0.75)
		var r := m.alea.randf_range(0.9, 2.3)
		var h := m.alea.randf_range(44, 74)
		var c: Color = cols[i % 3]
		m.cylindre(Vector3(x, -3, z), Vector3(x + m.alea.randf_range(-3, 3), h, z), r * 1.35, r * 0.6, c, 11)
		# étages de feuillage
		for k in 5:
			var y := h * (0.42 + 0.14 * k) + m.alea.randf_range(-2, 2)
			var g := m.alea.randf_range(3.0, 5.6) * (1.15 - k * 0.12)
			var f := m.varie(Color("6fae7c") if (i + k) % 3 else Color("8fc070"), 0.05)
			for b in 4:
				m.sphere(Vector3(x, y, z) + Vector3(m.alea.randf_range(-g, g), m.alea.randf_range(-1, 1.4), m.alea.randf_range(-2, 2)), Vector3(g * 0.8, g * 0.42, g * 0.7), m.varie(f, 0.03), 11, 7)
		# champignons consoles, un sur deux luit
		for k in 3:
			var y := m.alea.randf_range(4, h * 0.55)
			var s := 1.0 if (i + k) % 2 else -1.0
			var cc: Color = [Color(1.0, 0.55, 0.42, 0.8), Color(0.55, 0.95, 0.85, 0.35), Color(1.0, 0.82, 0.45, 0.6)][(i + k) % 3]
			m.sphere(Vector3(x + s * r * 1.15, y, z + 0.8), Vector3(1.5, 0.45, 1.1), cc, 12, 7)
	# sol moussu
	for i in 22:
		for j in 6:
			var p := []
			for k in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j + 1]]:
				p.append(Vector3(-70.0 + k[0] * 7.0, -0.5 + sin(k[0] * 1.9 + k[1] * 2.7) * 1.1, -10.0 - k[1] * 11.0))
			m.quad(p[0], p[1], p[2], p[3], m.varie(Color("5c9468"), 0.03), Vector3.UP)
	_poser(m)
	_rayons(amb, 11, 82.0, Color(1.0, 0.93, 0.62, 0.34), -18.0)
	_nuages(24, 66.0, 110.0, Color(1.0, 0.94, 0.90, 0.86), Color(1.0, 0.90, 0.86, 0.86))
	_oiseaux(8, Color("fff4d8"), Color("ff9d6b"), 84.0)


# ---------- la ville-horloge ----------

func _ville(amb: Ambiance) -> void:
	var m := Maille.new(44)
	var murs := [Color("6a5a8c"), Color("7c6494"), Color("5a5488"), Color("8c6a90")]
	var toits := [Color("4a3f74"), Color("8c4c68"), Color("3f4c80")]
	for i in 46:
		var z := m.alea.randf_range(-90.0, -15.0)
		var x := 5.0 + m.alea.randf_range(-1.0, 1.0) * (20.0 - z * 0.85)
		var l := m.alea.randf_range(4.0, 8.0)
		var h := m.alea.randf_range(9, 34) + (24.0 if i % 5 == 0 else 0.0)
		var c: Color = m.varie(murs[i % 4], 0.03)
		m.boite(Transform3D(Basis(), Vector3(x, h * 0.5 - 2.0, z)), Vector3(l, h + 4.0, l * 0.8), c)
		var t: Color = toits[i % 3]
		var y := h
		if i % 5 == 0:
			m.cylindre(Vector3(x, y, z), Vector3(x, y + l * 1.9, z), l * 0.72, 0.0, t, 8)
		else:
			var a := [Vector3(x - l * 0.6, y, z - l * 0.45), Vector3(x + l * 0.6, y, z - l * 0.45), Vector3(x + l * 0.6, y, z + l * 0.45), Vector3(x - l * 0.6, y, z + l * 0.45)]
			var f0 := Vector3(x - l * 0.35, y + l * 0.62, z)
			var f1 := Vector3(x + l * 0.35, y + l * 0.62, z)
			m.quad(a[3], a[2], f1, f0, t, Vector3(0, 0.6, 1))
			m.quad(a[0], a[1], f1, f0, t.darkened(0.1), Vector3(0, 0.6, -1))
			m.tri(a[0], a[3], f0, t.darkened(0.05), Vector3(-1, 0.5, 0))
			m.tri(a[1], a[2], f1, t.darkened(0.05), Vector3(1, 0.5, 0))
			m.boite(Transform3D(Basis(), Vector3(x + l * 0.3, y + l * 0.55, z)), Vector3(0.7, 1.8, 0.7), c.darkened(0.15))
		# fenêtres allumées
		var nx := int(l / 1.3)
		var ny := int(h / 2.1)
		for a in nx:
			for b in ny:
				if m.alea.randf() < 0.55:
					m.boite(Transform3D(Basis(), Vector3(x - l * 0.5 + (a + 0.6) * l / nx, 1.0 + b * 2.1, z + l * 0.4)), Vector3(0.52, 0.95, 0.1), Color(1.0, 0.80, 0.42, 0.25) if m.alea.randf() < 0.72 else Color("4c4878"))
	_poser(m)
	# grands rouages dans la brume
	for g in [[-15.0, 26.0, -24.0, 8.0, 0.07], [27.0, 44.0, -30.0, 11.0, -0.05], [-13.0, 62.0, -34.0, 9.0, 0.06], [24.0, 80.0, -36.0, 10.0, 0.045], [20.0, 14.0, -26.0, 6.0, 0.09]]:
		var r := Maille.new(2)
		roue(r, g[3], Color("8c6a5c"), 0.9, 22)
		var i := _poser(r)
		i.position = Vector3(g[0], g[1], g[2])
		_anime.append([i, func(q: Node3D, t: float): q.rotation.z = t * g[4]])
	# dirigeables
	for i in 3:
		var d := Maille.new(i)
		var c: Color = [Color("d87a6a"), Color("e0b060"), Color("6aa8b0")][i]
		d.sphere(Vector3.ZERO, Vector3(4.6, 1.7, 1.7), [c, c.lightened(0.12)], 22, 14)
		d.boite(Transform3D(Basis(), Vector3(0, -2.1, 0)), Vector3(2.2, 0.8, 0.9), Color("5a3c4c"))
		for s in 4:
			d.boite(Transform3D(Basis(), Vector3(-0.8 + s * 0.52, -2.05, 0.46)), Vector3(0.3, 0.34, 0.06), Color(1.0, 0.85, 0.5, 0.2))
		for s in [-1.0, 1.0]:
			d.tri(Vector3(-3.4, 0, 0), Vector3(-5.2, s * 1.6, 0), Vector3(-5.0, 0, 0), c.darkened(0.2), Vector3.BACK)
		_anime.append([_poser(d), func(q: Node3D, t: float):
			var u := fposmod(t * 0.55 + i * 31.0, 92.0) - 46.0
			q.position = Vector3(5.0 + u, 30.0 + i * 21.0 + sin(t * 0.4 + i) * 0.8, -26.0 - i * 5.0)])
	_nuages(30, 34.0, 110.0, Color("8c7ab8"), Color(1.0, 0.86, 0.82, 0.9))


## Roue dentée ajourée, dans le plan XY, centrée.
static func roue(m: Maille, r: float, c: Color, ep: float, dents := 16, rayons := 6) -> void:
	var ri := r * 0.74
	var n := dents * 4
	for i in n:
		var a := TAU * i / n
		var b := TAU * (i + 1) / n
		var ra := r if i % 4 < 2 else r * 0.88
		var da := Vector3(cos(a), sin(a), 0)
		var db := Vector3(cos(b), sin(b), 0)
		var z := Vector3(0, 0, ep * 0.5)
		m.quad(da * ri + z, db * ri + z, db * ra + z, da * ra + z, m.varie(c, 0.015), Vector3.BACK)
		m.quad(da * ra + z, db * ra + z, db * ra - z, da * ra - z, c.darkened(0.12), da + db)
		m.quad(da * ri + z, db * ri + z, db * ri - z, da * ri - z, c.darkened(0.25), -(da + db))
		if i % 4 == 0 or i % 4 == 2:
			var rb := r * 0.88 if i % 4 == 0 else r
			var rc := r if i % 4 == 0 else r * 0.88
			m.quad(da * minf(rb, rc) + z, da * maxf(rb, rc) + z, da * maxf(rb, rc) - z, da * minf(rb, rc) - z, c.lightened(0.08), Vector3(-da.y, da.x, 0) * (-1.0 if i % 4 == 0 else 1.0))
	for i in rayons:
		var a := TAU * i / rayons
		m.boite(Transform3D(Basis(Vector3.BACK, a), Vector3(cos(a), sin(a), 0) * r * 0.44), Vector3(r * 0.66, r * 0.13, ep * 0.7), c.lightened(0.04))
	var ax := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
	m.tour(ax, [Vector2(r * 0.22, -ep * 0.5), Vector2(r * 0.22, ep * 0.6), Vector2(r * 0.16, ep * 0.72), Vector2(0, ep * 0.72)], c.lightened(0.18), 20, false)


# ---------- le volcan qui ronfle ----------

func _volcan(amb: Ambiance) -> void:
	var m := Maille.new(55)
	var cols := [Color("4c3448"), Color("5a3a4a"), Color("40304a")]
	for i in 34:
		var z := m.alea.randf_range(-85.0, -16.0)
		var x := 5.0 + m.alea.randf_range(-1.0, 1.0) * (20.0 - z * 0.8)
		if absf(x - 5.0) < 14.0 and z > -32.0:
			x += 18.0 * signf(x - 5.0)
		pic(m, Vector3(x, -6.0, z), m.alea.randf_range(4, 9), m.alea.randf_range(16, 84), cols, Color(0, 0, 0, 0), 11, 9)
	_poser(m)
	# lacs et chutes de lave
	var lave := ShaderMaterial.new()
	lave.shader = load("res://shaders/lave.gdshader")
	lave.set_shader_parameter("grain", amb.grain)
	lave.set_shader_parameter("coule", Vector2(0.004, 0.03))
	lave.set_shader_parameter("eclat", 0.75)
	var l := Maille.new(6)
	l.quad(Vector3(-90, -5, -8), Vector3(100, -5, -8), Vector3(130, -5, -110), Vector3(-120, -5, -110), Color.WHITE, Vector3.UP)
	for q in [[-13.0, 56.0, -30.0, 2.6], [24.0, 74.0, -34.0, 3.2], [-22.0, 40.0, -46.0, 3.6], [36.0, 48.0, -52.0, 4.2], [12.0, 30.0, -60.0, 4.0]]:
		var n := 12
		for j in n:
			var a := Vector3(q[0] + sin(j * 1.1) * 0.7, q[1] * (1.0 - float(j) / n) - 5.0 * j / n, q[2] + 3.0 * j / n)
			var b := Vector3(q[0] + sin((j + 1) * 1.1) * 0.7, q[1] * (1.0 - float(j + 1) / n) - 5.0 * (j + 1) / n, q[2] + 3.0 * (j + 1) / n)
			var w: float = q[3] * (0.7 + 0.5 * j / n)
			l.quad(a + Vector3(-w, 0, 0), a + Vector3(w, 0, 0), b + Vector3(w, 0, 0), b + Vector3(-w, 0, 0), Color.WHITE, Vector3.BACK)
	_poser(l, lave)
	_nuages(30, 30.0, 112.0, Color("5a3448"), Color("6c4468"))
