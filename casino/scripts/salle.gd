class_name Salle
extends Node3D
## Sol, murs, façade, rue, objets posés, halos et saletés.

var mat: ShaderMaterial
var mat_tapis: ShaderMaterial
var fantome: ShaderMaterial
var noeuds := {}                  # Objet -> MeshInstance3D
var _cache := {}                  # maillages par id et niveau
var _batiment := Node3D.new()
var _dehors := Node3D.new()
var _halos: MultiMeshInstance3D
var _sales: MultiMeshInstance3D
var _sterile := {}
var _voitures: Array = []
var _apercu: MeshInstance3D
var _cases: MeshInstance3D
var _id_apercu := ""
var _panneaux: Array = []


static func monde(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x - Partie.NX * 0.5, y, p.y - Partie.NY * 0.5)


static func case(v: Vector3) -> Vector2:
	return Vector2(v.x + Partie.NX * 0.5, v.z + Partie.NY * 0.5)


func _init() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/matiere.gdshader")
	mat.set_shader_parameter("grain", load("res://assets/grain.png"))
	mat_tapis = ShaderMaterial.new()
	mat_tapis.shader = load("res://shaders/tapis.gdshader")
	mat_tapis.set_shader_parameter("grain", load("res://assets/grain.png"))
	fantome = ShaderMaterial.new()
	fantome.shader = load("res://shaders/fantome.gdshader")
	add_child(_batiment)
	add_child(_dehors)
	_halos = _multi(260, true)
	_sales = _multi(100, false)
	_apercu = MeshInstance3D.new()
	_apercu.material_override = fantome
	_apercu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_apercu)
	_cases = MeshInstance3D.new()
	var cm := StandardMaterial3D.new()
	cm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cm.vertex_color_use_as_albedo = true
	cm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_cases.material_override = cm
	add_child(_cases)


func _multi(n: int, add: bool) -> MultiMeshInstance3D:
	var g := GradientTexture2D.new()
	g.width = 64
	g.height = 64
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.35, 1.0]) if add else PackedFloat32Array([0.0, 0.7, 1.0])
	gr.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)]) if add else PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.7), Color(1, 1, 1, 0)])
	g.gradient = gr
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = g
	var q := PlaneMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = q
	mm.instance_count = n
	mm.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = m
	i.custom_aabb = AABB(Vector3(-40, -2, -40), Vector3(80, 10, 80))
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i


func maillage(id: String, niv: int) -> ArrayMesh:
	var k := "%s%d" % [id, niv]
	if not _cache.has(k):
		_cache[k] = Modeles.construire(id, niv).maille()
	return _cache[k]


static func centre_objet(id: String, x: int, y: int, r: int) -> Vector3:
	var t := Donnees.taille(id, r)
	return monde(Vector2(x + t.x * 0.5, y + t.y * 0.5))


func objets(p: Partie) -> void:
	var vus := {}
	for o in p.objets:
		vus[o] = true
		var n: MeshInstance3D = noeuds.get(o)
		if n == null:
			n = MeshInstance3D.new()
			n.material_override = mat
			add_child(n)
			noeuds[o] = n
			n.scale = Vector3(1, 0.05, 1)
			var tw := n.create_tween()
			tw.tween_property(n, "scale", Vector3.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		n.mesh = maillage(o.id, o.niveau)
		n.position = centre_objet(o.id, o.x, o.y, o.r)
		n.rotation.y = -o.r * PI / 2
	for o in noeuds.keys():
		if not vus.has(o):
			noeuds[o].queue_free()
			noeuds.erase(o)
	# halos au sol
	var mm := _halos.multimesh
	var i := 0
	var teintes := {"sous1": Color(1.0, 0.35, 0.25), "sous2": Color(0.25, 0.55, 1.0), "videopoker": Color(0.35, 1.0, 0.45), "mega": Color(0.9, 0.5, 1.0), "roue": Color(1.0, 0.75, 0.4), "lampadaire": Color(1.0, 0.78, 0.42),
		"neon": Color(1.0, 0.3, 0.7), "aquarium": Color(0.25, 0.7, 1.0), "fontaine": Color(0.35, 0.85, 1.0), "scene": Color(1.0, 0.6, 0.8), "bar": Color(1.0, 0.6, 0.3), "courses": Color(0.4, 0.9, 0.6), "caisse": Color(1.0, 0.8, 0.35), "distributeur": Color(0.4, 0.7, 1.0),
		"blackjack": Color(1.0, 0.85, 0.55), "roulette": Color(1.0, 0.85, 0.55), "poker": Color(1.0, 0.85, 0.55), "craps": Color(1.0, 0.85, 0.55), "baccara": Color(0.8, 0.5, 1.0)}
	for o in p.objets:
		if teintes.has(o.id) and i < mm.instance_count:
			var t := Donnees.taille(o.id, o.r)
			var r := (maxf(t.x, t.y) + 2.2) if o.id != "lampadaire" else 5.0
			var c: Color = teintes[o.id] * 0.30
			var av := Vector3(0, 0, 0.35).rotated(Vector3.UP, -o.r * PI / 2)
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(r, 1, r)), centre_objet(o.id, o.x, o.y, o.r) + av + Vector3(0, 0.022 + 0.0002 * i, 0)))
			mm.set_instance_color(i, c)
			i += 1
	mm.visible_instance_count = i


func saletes(p: Partie) -> void:
	var mm := _sales.multimesh
	var i := 0
	for c in p.salete:
		if i >= mm.instance_count:
			break
		var g := fmod(c.x * 0.37 + c.y * 0.71, 1.0)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, g * 6.0).scaled(Vector3(0.5 + g * 0.3, 1, 0.35 + g * 0.2)), monde(Vector2(c.x + 0.35 + g * 0.3, c.y + 0.5), 0.03 + i * 0.0002)))
		mm.set_instance_color(i, Color(0.16, 0.10, 0.06, 0.30 + 0.35 * p.salete[c]))
		i += 1
	mm.visible_instance_count = i


func batiment(p: Partie) -> void:
	for n in _batiment.get_children():
		n.queue_free()
	var th: Dictionary = Donnees.TAPIS[p.tapis]
	mat_tapis.set_shader_parameter("ca", th.a)
	mat_tapis.set_shader_parameter("cb", th.b)
	mat_tapis.set_shader_parameter("cc", th.c)
	var sol := Maille.new(1)
	var m := Maille.new(2)
	var mur: Color = th.a.lerp(Color("e8c9b0"), 0.42)
	var mur2: Color = mur.darkened(0.12)
	for a in p.ailes:
		var o := monde(Vector2(a.x * 6, a.y * 6))
		sol.quad(o, o + Vector3(6, 0, 0), o + Vector3(6, 0, 6), o + Vector3(0, 0, 6), Color.WHITE, Vector3.UP)
		m.boite(Transform3D(Basis(), o + Vector3(3, -0.2, 3)), Vector3(6, 0.38, 6), Color("2a1c26"))
		# murs du fond (hauts) et bords avant (bas)
		for d in [Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1)]:
			if p.ailes.has(a + d):
				continue
			var haut: bool = d.x < 0 or d.y < 0
			var h := 2.9 if haut else 0.26
			for i in 6:
				var t := i + 0.5
				var c: Vector3
				var b := Basis()
				if d.x != 0:
					c = o + Vector3(0.0 if d.x < 0 else 6.0, 0, t)
					b = Basis(Vector3.UP, PI / 2 if d.x < 0 else -PI / 2)
				else:
					c = o + Vector3(t, 0, 0.0 if d.y < 0 else 6.0)
					b = Basis() if d.y < 0 else Basis(Vector3.UP, PI)
				if d.y > 0:
					var cx: int = a.x * 6 + i
					if a.y == 3 and (cx == Partie.PORTE.x or cx == Partie.PORTE.x + 1):
						continue
				var T := Transform3D(b, c)
				if haut:
					m.boite(T * Transform3D(Basis(), Vector3(0, h / 2, -0.08)), Vector3(1.0, h, 0.16), mur if i % 2 else mur2)
					m.boite(T * Transform3D(Basis(), Vector3(0, 0.45, 0.02)), Vector3(1.0, 0.9, 0.06), Modeles.BOIS)
					m.boite(T * Transform3D(Basis(), Vector3(0, 0.45, 0.055)), Vector3(0.74, 0.62, 0.03), Modeles.BOIS2)
					m.boite(T * Transform3D(Basis(), Vector3(0, 0.92, 0.05)), Vector3(1.0, 0.06, 0.10), Modeles.OR)
					m.boite(T * Transform3D(Basis(), Vector3(0, h - 0.05, 0.03)), Vector3(1.0, 0.16, 0.16), Modeles.OR)
					if i % 3 == 1:
						m.tour(T * Transform3D(Basis(), Vector3(0, 1.75, 0.12)), [Vector2(0.03, -0.18), Vector2(0.05, 0), Vector2(0.15, 0.14), Vector2(0.14, 0.14)], Modeles.OR, 10)
						m.sphere(T * Vector3(0, 1.94, 0.12), 0.10, Modeles.lum(Color("ffe0a0"), 1.0), 9, 6)
						# halo mural
						for q in 3:
							var R := 0.75 - q * 0.2
							var nb := 14
							for k in nb:
								var a0 := TAU * k / nb
								var a1 := TAU * (k + 1) / nb
								m.tri(T * Vector3(0, 2.0, 0.004 + q * 0.004), T * Vector3(cos(a0) * R, 2.0 + sin(a0) * R * 0.95, 0.004 + q * 0.004), T * Vector3(cos(a1) * R, 2.0 + sin(a1) * R * 0.95, 0.004 + q * 0.004), Color(mur.lightened(0.10 + 0.10 * q).r, mur.lightened(0.10 + 0.08 * q).g, mur.lightened(0.05 * q).b, 0.96 - q * 0.10), T.basis.z)
					elif i % 6 == 3 or i % 6 == 5:
						var cc: Color = [Color("e88f5a"), Color("5ab0c4"), Color("e8c45a"), Color("c45a8a")][(a.x + a.y * 3 + i) % 4]
						m.boite(T * Transform3D(Basis(), Vector3(0, 1.85, 0.03)), Vector3(0.78, 0.95, 0.06), Modeles.OR)
						m.boite(T * Transform3D(Basis(), Vector3(0, 1.85, 0.06)), Vector3(0.64, 0.81, 0.03), cc.darkened(0.25))
						m.sphere(T * Vector3(0.05, 1.95, 0.075), Vector3(0.17, 0.17, 0.01), cc.lightened(0.45), 12, 6)
						m.tri(T * Vector3(-0.32, 1.45, 0.08), T * Vector3(0.32, 1.45, 0.08), T * Vector3(-0.05, 1.85, 0.08), cc.lightened(0.1), T.basis.z)
				else:
					m.boite(T * Transform3D(Basis(), Vector3(0, h / 2, -0.10)), Vector3(1.0, h, 0.20), Modeles.BOIS)
					m.boite(T * Transform3D(Basis(), Vector3(0, h, -0.10)), Vector3(1.0, 0.05, 0.26), Modeles.OR)
	# entrée : tapis rouge, marquise et enseigne
	var e := monde(Vector2(Partie.PORTE.x + 1, Partie.NY))
	m.boite(Transform3D(Basis(), e + Vector3(0, 0.01, 1.6)), Vector3(2.0, 0.03, 3.4), Color("b4263a"))
	for s in [-1, 1]:
		m.boite(Transform3D(Basis(), e + Vector3(s * 1.0, 0.02, 1.6)), Vector3(0.08, 0.04, 3.4), Modeles.OR)
		m.cylindre(e + Vector3(s * 1.25, 0, 0.1), e + Vector3(s * 1.25, 2.5, 0.1), 0.13, 0.11, Modeles.OR, 12)
		m.sphere(e + Vector3(s * 1.25, 2.62, 0.1), 0.17, Modeles.lum(Color("ffe6b0"), 0.9), 12, 8)
		for i in 3:
			Modeles._potelet(m, e.x + s * 1.35, e.z + 0.9 + i * 1.1)
			if i < 2:
				m.cylindre(Vector3(e.x + s * 1.35, 0.60, e.z + 0.9 + i * 1.1), Vector3(e.x + s * 1.35, 0.60, e.z + 2.0 + i * 1.1), 0.03, 0.03, Color("c4303f"), 6)
	m.boite(Transform3D(Basis(), e + Vector3(0, 2.62, 0.1)), Vector3(2.3, 0.16, 0.3), Color("3a1230"))
	for i in 12:
		m.sphere(e + Vector3(-1.05 + i * 0.19, 2.56, 0.28), 0.04, Modeles.lum(Modeles.OR2, 0.95), 7, 4)
	_batiment.add_child(sol.instance(mat_tapis, false))
	_batiment.add_child(m.instance(mat))
	var t3 := TextMesh.new()
	t3.text = "MINUIT PALACE"
	var pol := FontVariation.new()
	pol.base_font = load("res://assets/fonts/Fredoka.ttf")
	pol.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 700}
	t3.font = pol
	t3.font_size = 64
	t3.pixel_size = 0.0088
	t3.depth = 0.10
	var tm := StandardMaterial3D.new()
	tm.albedo_color = Color("ff8fb8")
	tm.emission_enabled = true
	tm.emission = Color("ff4d94")
	tm.emission_energy_multiplier = 0.55
	t3.material = tm
	var tn := MeshInstance3D.new()
	tn.mesh = t3
	# tournée vers la caméra, sur deux mâts
	tn.position = e + Vector3(0.1, 3.15, 0.2)
	tn.rotation.y = PI / 4
	_batiment.add_child(tn)
	_rue(p)


func _rue(p: Partie) -> void:
	for n in _dehors.get_children():
		n.queue_free()
	_voitures.clear()
	var v: Dictionary = Donnees.VILLES[p.ville]
	var m := Maille.new(9)
	var sol: Color = v.sol
	m.boite(Transform3D(Basis(), Vector3(0, -0.72, -8)), Vector3(120, 0.6, 70), sol)
	# parvis et chaussée
	for i in 40:
		for j in 2:
			m.boite(Transform3D(Basis(), Vector3(-39 + i * 2, -0.14, 12.95 + j * 2)), Vector3(1.95, 0.26, 1.95), m.varie(sol.lerp(Color("c9b8b0"), 0.42), 0.02))
	m.boite(Transform3D(Basis(), Vector3(0, -0.28, 20.2)), Vector3(90, 0.3, 8.2), Color("23222e"))
	for i in 22:
		m.boite(Transform3D(Basis(), Vector3(-42 + i * 4, -0.12, 20.2)), Vector3(1.8, 0.02, 0.16), Color("e8d8a8"))
	m.boite(Transform3D(Basis(), Vector3(0, -0.14, 26)), Vector3(90, 0.26, 3.4), sol.lerp(Color("c9b8b0"), 0.35))
	m.boite(Transform3D(Basis(), Vector3(0, -0.60, 60)), Vector3(160, 0.3, 64), v.mer)
	for i in 60:
		var c: Color = v.mer
		m.boite(Transform3D(Basis(), Vector3(m.alea.randf_range(-50, 50), -0.44, m.alea.randf_range(29, 60))), Vector3(m.alea.randf_range(0.6, 2.6), 0.02, 0.06), Modeles.lum(c.lightened(0.4), 0.3))
	for i in 9:
		var x := -28.0 + i * 7.0
		m.cylindre(Vector3(x, 0, 15.8), Vector3(x, 3.2, 15.8), 0.07, 0.05, Color("2a2438"), 8)
		m.sphere(Vector3(x, 3.35, 15.8), 0.2, Modeles.lum(Color("ffe0a8"), 1.0), 10, 7)
		var pm := Modeles.construire("palmier")
		for k in pm.v.size():
			m.v.append(pm.v[k] * 2.0 + Vector3(x + 3.5, -0.3, 26.0))
			m.n.append(pm.n[k])
			m.c.append(pm.c[k])
	# jardin sur les ailes non achetées et alentour
	for ax in range(-2, 7):
		for ay in range(-2, 4):
			var a := Vector2i(ax, ay)
			if p.ailes.has(a):
				continue
			var o := monde(Vector2(ax * 6 + 3, ay * 6 + 3))
			m.boite(Transform3D(Basis(), o + Vector3(0, -0.44, 0)), Vector3(5.7, 0.2, 5.7), m.varie(sol.lerp(Color("2f6b4a"), 0.55 if p.ville in [0, 2] else 0.15), 0.02))
			var g := absi(ax * 7 + ay * 13)
			for k in 2 + g % 3:
				var q := o + Vector3(m.alea.randf_range(-2.2, 2.2), -0.34, m.alea.randf_range(-2.2, 2.2))
				if p.ville == 1:
					m.cylindre(q, q + Vector3(0, 0.9, 0), 0.16, 0.13, Color("5f8f5a"), 9)
					m.sphere(q + Vector3(0, 0.9, 0), 0.13, Color("5f8f5a"), 9, 6)
					m.cylindre(q + Vector3(0.1, 0.4, 0), q + Vector3(0.36, 0.75, 0), 0.08, 0.07, Color("6a9c64"), 7)
				elif p.ville == 3:
					for w in 3:
						m.tour(Transform3D(Basis(), q + Vector3(0, w * 0.42, 0)), [Vector2(0.55 - w * 0.13, 0), Vector2(0.0, 0.62)], Color("e8f2ff") if w == 2 else Color("3f7a72"), 8, false)
				else:
					m.sphere(q + Vector3(0, 0.22, 0), m.alea.randf_range(0.35, 0.62), m.varie(Color("2f7a50"), 0.05), 9, 6, false)
			if g % 2 == 0:
				var pm := Modeles.construire("palmier" if p.ville != 3 else "plante")
				var dq := o + Vector3(m.alea.randf_range(-1.6, 1.6), -0.5, m.alea.randf_range(-1.6, 1.6))
				for k in pm.v.size():
					m.v.append(pm.v[k] * 1.7 + dq)
					m.n.append(pm.n[k])
					m.c.append(pm.c[k])
	_dehors.add_child(m.instance(mat))
	for i in 5:
		var c := _voiture([Color("d8a53a"), Color("b4263a"), Color("2f5fae"), Color("9a9aac"), Color("26222e")][i], i == 4)
		_dehors.add_child(c)
		_voitures.append([c, 3.0 + i * 0.8, i * 19.0, 18.4 if i % 2 else 22.2])


func _voiture(c: Color, longue: bool) -> MeshInstance3D:
	var m := Maille.new(3)
	var L := 3.4 if longue else 2.2
	var p := PackedVector2Array([Vector2(-L / 2, 0.18), Vector2(L / 2, 0.18), Vector2(L / 2, 0.52), Vector2(L / 2 - 0.5, 0.60), Vector2(L / 2 - 0.85, 0.95), Vector2(-L / 2 + 0.55, 0.95), Vector2(-L / 2 + 0.2, 0.60), Vector2(-L / 2, 0.55)])
	m.extrude(p, 0.5, -0.5, c, Color(0, 0, 0, 0), 0.06, 0.0)
	var w := PackedVector2Array([Vector2(-L / 2 + 0.38, 0.62), Vector2(L / 2 - 0.64, 0.62), Vector2(L / 2 - 0.92, 0.88), Vector2(-L / 2 + 0.60, 0.88)])
	m.extrude(w, 0.52, -0.52, Modeles.lum(Color("bfe4ff"), 0.15), Color(0, 0, 0, 0), 0.02, 0.0)
	for x in [-L / 2 + 0.45, L / 2 - 0.45]:
		for z in [-0.5, 0.5]:
			m.tour(Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x, 0.20, z - 0.06)), [Vector2(0, 0), Vector2(0.20, 0), Vector2(0.20, 0.12), Vector2(0, 0.12)], Color("17151d"), 12, false)
	for z in [-0.32, 0.32]:
		m.sphere(Vector3(L / 2, 0.42, z), Vector3(0.04, 0.08, 0.11), Modeles.lum(Color("fff4d0"), 1.0), 8, 5)
		m.sphere(Vector3(-L / 2, 0.44, z), Vector3(0.03, 0.05, 0.11), Modeles.lum(Color("ff3a3a"), 0.9), 8, 5)
	return m.instance(mat)


func animer(t: float, p: Partie) -> void:
	for v in _voitures:
		var g: bool = v[3] > 20.0
		var x := fposmod(t * v[1] + v[2], 96.0) - 48.0
		v[0].position = Vector3(x if g else -x, -0.12, v[3])
		v[0].rotation.y = 0.0 if g else PI
	for o in noeuds:
		var n: MeshInstance3D = noeuds[o]
		if o.panne:
			n.rotation.z = sin(t * 30.0) * 0.012
		elif n.rotation.z != 0.0:
			n.rotation.z = 0.0
	mat.set_shader_parameter("allume", 0.92 + 0.10 * sin(t * 3.1) * sin(t * 1.7))


# ---------- pose d'objets ----------

func apercu(id: String, x: int, y: int, r: int, niv: int, ok: bool) -> void:
	_apercu.visible = true
	_cases.visible = true
	_apercu.mesh = maillage(id, niv)
	_apercu.position = centre_objet(id, x, y, r) + Vector3(0, 0.06, 0)
	_apercu.rotation.y = -r * PI / 2
	fantome.set_shader_parameter("teinte", Color(0.45, 1.0, 0.65, 0.78) if ok else Color(1.0, 0.25, 0.25, 0.7))
	var m := Maille.new(1)
	for p in Donnees.plan(id, r):
		var o := monde(Vector2(x + p[0], y + p[1]), 0.045)
		var c := (Color(0.35, 1.0, 0.6, 0.55) if p[2] in ["M", "T"] else Color(1.0, 0.85, 0.35, 0.5)) if ok else Color(1.0, 0.2, 0.2, 0.55)
		m.quad(o + Vector3(0.05, 0, 0.05), o + Vector3(0.95, 0, 0.05), o + Vector3(0.95, 0, 0.95), o + Vector3(0.05, 0, 0.95), c, Vector3.UP)
	_cases.mesh = m.maille()
	mat_tapis.set_shader_parameter("quadrillage", 1.0)


func sans_apercu() -> void:
	_apercu.visible = false
	_cases.visible = false
	mat_tapis.set_shader_parameter("quadrillage", 0.0)


func montrer_ailes(p: Partie, oui: bool) -> void:
	if not oui:
		_cases.visible = false
		return
	var m := Maille.new(1)
	for a in p.ailes_possibles():
		var o := monde(Vector2(a.x * 6, a.y * 6), 0.25)
		m.quad(o + Vector3(0.2, 0, 0.2), o + Vector3(5.8, 0, 0.2), o + Vector3(5.8, 0, 5.8), o + Vector3(0.2, 0, 5.8), Color(1.0, 0.82, 0.35, 0.42), Vector3.UP)
	_cases.mesh = m.maille()
	_cases.visible = true


func surligner(id: String, x: int, y: int, r: int) -> void:
	var m := Maille.new(1)
	for p in Donnees.plan(id, r):
		var o := monde(Vector2(x + p[0], y + p[1]), 0.045)
		m.quad(o, o + Vector3(1, 0, 0), o + Vector3(1, 0, 1), o + Vector3(0, 0, 1), Color(1.0, 0.85, 0.4, 0.38), Vector3.UP)
	_cases.mesh = m.maille()
	_cases.visible = true
