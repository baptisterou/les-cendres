class_name Peuple
extends Node3D
## Tout ce qui est posé dans la baie : bâtiments, objets, arbres, herbe, et leurs collisions.
## Les objets passent directement par les serveurs de rendu et de physique : ni nœuds, ni chargement en vol.

const DOS := "res://assets/modules/"
const CASE := 64.0

signal avancee(part: float)

var plan: Dictionary
var modules := {}                 # nom -> ModuleBaie
var poses := {}                   # nom -> Array[Transform3D]
var mobiles := {}                 # nom -> Array[{inst, base}] : objets animés (roue, pales…)
var _inst: Array[RID] = []
var silhouettes: Array[RID] = []
var genres := {0: [], 1: [], 2: [], 3: [], 4: [], 5: [], 6: [], 8: []}
var _corps: Array[RID] = []
var _garde: Array = []
var _de_corps := {}               # RID du corps -> nom du module

# arbres
var _arbres := PackedFloat32Array()
var _cases := {}                  # Vector2i -> Array d'indices
var _bois := {}                   # case -> Array[RID]
var _case_vue := Vector2i(9999, 0)
var portee_arbres := 150.0
var _mat_ecorce: ShaderMaterial
var _mat_silh: ShaderMaterial
var herbes: Array[MultiMeshInstance3D] = []
var _forme_cime: RID
var _troncs := {}                 # case -> RID corps
var _forme_tronc: RID
const ESPECES := ["sapin0", "sapin1", "chene0", "chene1", "pin", "bouleau", "platane", "palmier", "mort", "buisson0", "buisson1", "buisson2"]
const MOBILES := ["roue", "nacelle0", "nacelle1", "nacelle2", "pale"]
const ALLUMES := []

func batit(par_image := false) -> void:
	Matieres.prepare()
	plan = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/plan.json"))
	var o: Dictionary = plan.objets
	# les pales des éoliennes
	o["pale"] = []
	for e in o.get("eolienne", []):
		var t := _place(e)
		var r: Dictionary = module("eolienne").infos.reperes
		var p: Array = r.rotor[0].p
		var q := t * Vector3(p[0], p[1], p[2])
		o["pale"].append([q.x, q.y, q.z, e[3], 1, 1, 1, 1])
	o["voies"] = [[0, 0, 0, 0, 1, 1, 1, 1]]
	if ResourceLoader.exists(DOS + "cz_voies.res"):
		o["cz_voies"] = [[0, 0, 0, 0, 1, 1, 1, 1]]
	if ResourceLoader.exists(DOS + "cz_murets.res"):
		o["cz_murets"] = [[0, 0, 0, 0, 1, 1, 1, 1]]
	for g in ["sanatorium", "centrale", "mirage"]:
		if ResourceLoader.exists(DOS + "grand_%s.res" % g):
			var p: Vector3 = Lieux.GRANDS[g]
			o["grand_" + g] = [[p.x, p.y, p.z, 0, 1, 1, 1, 1]]
	var n := 0
	for nom in o:
		_objets(nom, o[nom])
		n += 1
		if par_image:
			avancee.emit(float(n) / o.size() * 0.7)
			await get_tree().process_frame
	_tissu(plan.get("tissu", {}))
	_correze(plan.get("correze", {}))
	_plante()
	_herbe()
	avancee.emit(1.0)

func module(nom: String) -> ModuleBaie:
	if not modules.has(nom):
		modules[nom] = load(DOS + nom + ".res")
	return modules[nom]

static func _place(e: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, e[3]).scaled(Vector3.ONE * float(e[4])), Vector3(e[0], e[1], e[2]))

func _objets(nom: String, l: Array) -> void:
	var m := module(nom)
	if not m:
		return
	var monde := get_world_3d()
	var rs := RenderingServer
	var ps := PhysicsServer3D
	var taille := Vector3(m.infos.max[0] - m.infos.min[0], m.infos.max[1] - m.infos.min[1], m.infos.max[2] - m.infos.min[2]).length()
	var mat := Matieres.bati(m)
	if nom.begins_with("immeuble") or nom.begins_with("maison"):
		mat.set_shader_parameter("enduit", 1.0)
	if nom == "voies" or nom == "cz_voies":
		mat.set_shader_parameter("avance", 0.012)
	if nom == "heliostat":
		mat.set_shader_parameter("glace", 1.0)
	var grand: bool = taille > 14.0 and not nom.begins_with("voiture")
	var mobile := nom in MOBILES
	poses[nom] = []
	if mobile:
		mobiles[nom] = []
	for e in l:
		var t := _place(e)
		poses[nom].append(t)
		var suite := []
		for b in m.mailles.size():
			for g in m.mailles[b]:
				var i := rs.instance_create2(m.mailles[b][g].get_rid(), monde.scenario)
				rs.instance_set_transform(i, t)
				var ma: ShaderMaterial = mat if g <= 2 or g == 8 else (Matieres.feuilles if g <= 4 else Matieres.calques)
				rs.instance_geometry_set_material_override(i, ma.get_rid())
				var fin := 0.0
				match int(g):
					0: fin = 0.0 if grand else taille * 90.0
					1: fin = 0.0 if grand else taille * 90.0
					8: fin = 170.0 if nom.begins_with("grand_") else 0.0 if nom in Lieux.LOINTAINS else maxf(240.0, taille * 9.0)
					2: fin = 95.0
					3: fin = 420.0 if not nom.begins_with("grand_") else 260.0
					4: fin = 90.0
					5: fin = 520.0
					6: fin = 80.0
				if fin > 0.0:
					rs.instance_geometry_set_visibility_range(i, 0, fin, 0, fin * 0.06, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
				if g in [2, 4, 5, 6, 8] or nom == "voies" or nom == "cz_voies":   # les chaussées avancées vers l'œil se feraient de l'ombre
					rs.instance_geometry_set_cast_shadows_setting(i, RenderingServer.SHADOW_CASTING_SETTING_OFF)
				_inst.append(i)
				genres[int(g)].append(i)
				suite.append(i)
		var c := RID()
		for b in m.formes.size():
			if m.formes[b] == null:
				continue
			c = ps.body_create()
			ps.body_set_mode(c, PhysicsServer3D.BODY_MODE_KINEMATIC if mobile else PhysicsServer3D.BODY_MODE_STATIC)
			ps.body_set_space(c, monde.space)
			ps.body_set_collision_layer(c, 1)
			ps.body_set_collision_mask(c, 0)
			ps.body_add_shape(c, m.formes[b].get_rid())
			ps.body_set_state(c, PhysicsServer3D.BODY_STATE_TRANSFORM, t)
			_corps.append(c)
			_de_corps[c] = nom
		if mobile:
			mobiles[nom].append({"inst": suite, "corps": c, "base": t})

## Corrèze : un module par carré de 128 m, murs vus de loin, intérieurs de près.
func _correze(o: Dictionary) -> void:
	var rs := RenderingServer
	var ps := PhysicsServer3D
	var monde := get_world_3d()
	for e in o.get("modules", []):
		var nom: String = e[0]
		if not ResourceLoader.exists(DOS + nom + ".res"):
			continue
		var m: ModuleBaie = load(DOS + nom + ".res")
		var mat := Matieres.bati(m)
		var t := Transform3D(Basis(), Vector3(e[1], 0, e[2]))
		for b in m.mailles.size():
			for g in m.mailles[b]:
				var i := rs.instance_create2(m.mailles[b][g].get_rid(), monde.scenario)
				rs.instance_set_transform(i, t)
				var ma: ShaderMaterial = mat if g <= 2 or g == 8 else (Matieres.feuilles if g <= 4 else Matieres.calques)
				rs.instance_geometry_set_material_override(i, ma.get_rid())
				var fin: float = [1500.0, 1500.0, 120.0, 380.0, 90.0, 380.0, 80.0, 0.0, 260.0][int(g)]
				rs.instance_geometry_set_visibility_range(i, 0, fin, 0, fin * 0.06, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
				if g in [2, 4, 5, 6, 8]:
					rs.instance_geometry_set_cast_shadows_setting(i, RenderingServer.SHADOW_CASTING_SETTING_OFF)
				_inst.append(i)
				genres[int(g)].append(i)
			if m.formes[b] != null:
				var c := ps.body_create()
				ps.body_set_mode(c, PhysicsServer3D.BODY_MODE_STATIC)
				ps.body_set_space(c, monde.space)
				ps.body_set_collision_layer(c, 1)
				ps.body_set_collision_mask(c, 0)
				ps.body_add_shape(c, m.formes[b].get_rid())
				ps.body_set_state(c, PhysicsServer3D.BODY_STATE_TRANSFORM, t)
				_corps.append(c)
				_de_corps[c] = nom
		_garde.append(m)

## Le tissu des faubourgs : des milliers de maisons posées par paquets de 160 m, avec une silhouette simple pour le lointain.
const CASE_T := 160.0
func _tissu(o: Dictionary) -> void:
	var rs := RenderingServer
	var ps := PhysicsServer3D
	var sc := get_world_3d().scenario
	var loin := {}
	for nom in o:
		var m := module(nom)
		if not m:
			continue
		var mat := Matieres.bati(m)
		var enduit: bool = nom.begins_with("immeuble") or nom.begins_with("maison")
		if enduit:
			mat.set_shader_parameter("enduit", 1.0)
		var mi := Vector3(m.infos.min[0], m.infos.min[1], m.infos.min[2])
		var ma := Vector3(m.infos.max[0], m.infos.max[1], m.infos.max[2])
		var taille := (ma - mi).length()
		var petit := taille < 14.0
		var par := {}
		for e in o[nom]:
			var c := Vector2i(floori(e[0] / CASE_T), floori(e[2] / CASE_T))
			if not par.has(c):
				par[c] = []
			par[c].append(e)
		var sorte := 0.0 if enduit else 2.0 if nom.begins_with("barre") else 1.0
		for c in par:
			var l: Array = par[c]
			var tab := PackedFloat32Array()
			tab.resize(l.size() * 12)
			var bas := 1e9
			var haut := -1e9
			for k in l.size():
				var e: Array = l[k]
				var t := Transform3D(Basis(Vector3.UP, e[3]), Vector3(e[0], e[1], e[2]))
				var b := t.basis
				var j := k * 12
				tab[j] = b.x.x; tab[j + 1] = b.y.x; tab[j + 2] = b.z.x; tab[j + 3] = t.origin.x
				tab[j + 4] = b.x.y; tab[j + 5] = b.y.y; tab[j + 6] = b.z.y; tab[j + 7] = t.origin.y
				tab[j + 8] = b.x.z; tab[j + 9] = b.y.z; tab[j + 10] = b.z.z; tab[j + 11] = t.origin.z
				bas = minf(bas, e[1]); haut = maxf(haut, e[1])
				for f in m.formes:
					if f == null:
						continue
					var co := ps.body_create()
					ps.body_set_mode(co, PhysicsServer3D.BODY_MODE_STATIC)
					ps.body_set_space(co, get_world_3d().space)
					ps.body_set_collision_layer(co, 1)
					ps.body_set_collision_mask(co, 0)
					ps.body_add_shape(co, f.get_rid())
					ps.body_set_state(co, PhysicsServer3D.BODY_STATE_TRANSFORM, t)
					_corps.append(co)
					_de_corps[co] = nom
				if not petit:                      # silhouette : une boîte à sa taille, teinte comme lui
					if not loin.has(c):
						loin[c] = PackedFloat32Array()
					var h := (ma.y - mi.y) * (0.80 if nom.begins_with("maison") or nom == "grange" else 0.96)
					var q := t * Transform3D(Basis().scaled(Vector3(ma.x - mi.x, h, ma.z - mi.z)), Vector3((mi.x + ma.x) * 0.5, mi.y + h * 0.5, (mi.z + ma.z) * 0.5))
					var qb := q.basis
					loin[c].append_array(PackedFloat32Array([qb.x.x, qb.y.x, qb.z.x, q.origin.x, qb.x.y, qb.y.y, qb.z.y, q.origin.y, qb.x.z, qb.y.z, qb.z.z, q.origin.z, e[0], e[2], sorte, ma.x - mi.x]))
			var boite := AABB(Vector3(c.x * CASE_T - taille, bas + mi.y - 2.0, c.y * CASE_T - taille), Vector3(CASE_T + taille * 2.0, haut - bas + ma.y - mi.y + 4.0, CASE_T + taille * 2.0))
			for b in m.mailles.size():
				for g in m.mailles[b]:
					var mm := rs.multimesh_create()
					rs.multimesh_allocate_data(mm, l.size(), RenderingServer.MULTIMESH_TRANSFORM_3D, false, false)
					rs.multimesh_set_mesh(mm, m.mailles[b][g].get_rid())
					rs.multimesh_set_buffer(mm, tab)
					rs.multimesh_set_custom_aabb(mm, boite)
					var i := rs.instance_create2(mm, sc)
					var mt: ShaderMaterial = mat if g <= 2 or g == 8 else (Matieres.feuilles if g <= 4 else Matieres.calques)
					rs.instance_geometry_set_material_override(i, mt.get_rid())
					var fin := 520.0 if not petit else 300.0
					if g in [2, 4, 6]:
						fin = 200.0
					elif g == 8:
						fin = 280.0
					rs.instance_geometry_set_visibility_range(i, 0, fin, 0, 30.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
					if g in [2, 4, 5, 6, 8]:
						rs.instance_geometry_set_cast_shadows_setting(i, RenderingServer.SHADOW_CASTING_SETTING_OFF)
					_inst.append(i)
					_garde.append(mm)
					genres[int(g)].append(i)
	var cube := BoxMesh.new()
	_garde.append(cube)
	var ml := ShaderMaterial.new()
	ml.shader = load("res://shaders/lointain.gdshader")
	_garde.append(ml)
	for c in loin:
		var tab: PackedFloat32Array = loin[c]
		var mm := rs.multimesh_create()
		rs.multimesh_allocate_data(mm, tab.size() / 16, RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
		rs.multimesh_set_mesh(mm, cube.get_rid())
		rs.multimesh_set_buffer(mm, tab)
		rs.multimesh_set_custom_aabb(mm, AABB(Vector3(c.x * CASE_T - 40, -10, c.y * CASE_T - 40), Vector3(CASE_T + 80, 700, CASE_T + 80)))
		var i := rs.instance_create2(mm, sc)
		rs.instance_geometry_set_material_override(i, ml.get_rid())
		rs.instance_geometry_set_visibility_range(i, 500.0, 5200.0, 30.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
		rs.instance_geometry_set_cast_shadows_setting(i, RenderingServer.SHADOW_CASTING_SETTING_OFF)
		_inst.append(i)
		_garde.append(mm)

func bouge(o: Dictionary, t: Transform3D) -> void:
	for i in o.inst:
		RenderingServer.instance_set_transform(i, t)
	if o.corps.is_valid():
		PhysicsServer3D.body_set_state(o.corps, PhysicsServer3D.BODY_STATE_TRANSFORM, t)

# ------------------------------------------------------------ arbres
func _plante() -> void:
	_arbres = FileAccess.get_file_as_bytes("res://assets/monde/arbres.bin").to_float32_array()
	var inf: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/silhouettes.json"))
	_mat_ecorce = ShaderMaterial.new()
	_mat_ecorce.shader = load("res://shaders/ecorce.gdshader")
	_mat_ecorce.set_shader_parameter("couleurs", load("res://assets/matieres/couleur.png"))
	_mat_silh = ShaderMaterial.new()
	_mat_silh.shader = load("res://shaders/silhouettes.gdshader")
	_mat_silh.set_shader_parameter("planche", load("res://assets/monde/silhouettes.png"))
	var q := QuadMesh.new()
	q.center_offset = Vector3(0, 0.5, 0)
	_garde.append(q)
	var par := {}
	var n := _arbres.size() / 6
	for i in n:
		var x := _arbres[i * 6]
		var z := _arbres[i * 6 + 2]
		var c := Vector2i(floori(x / CASE), floori(z / CASE))
		if not _cases.has(c):
			_cases[c] = PackedInt32Array()
		_cases[c].append(i)
		var g := Vector2i(floori(x / 256.0), floori(z / 256.0))
		if not par.has(g):
			par[g] = PackedInt32Array()
		par[g].append(i)
	for g in par:
		var l: PackedInt32Array = par[g]
		var tab := PackedFloat32Array()
		tab.resize(l.size() * 16)
		var bas := 1e9
		var haut := -1e9
		for k in l.size():
			var i := l[k] * 6
			var esp := int(_arbres[i + 3])
			var e := _arbres[i + 5]
			var t: Array = inf[ESPECES[esp]]
			var w: float = t[0] * e
			var j := k * 16
			tab[j] = w
			tab[j + 3] = _arbres[i]
			tab[j + 5] = w
			tab[j + 7] = _arbres[i + 1] + float(t[1]) * e
			tab[j + 10] = w
			tab[j + 11] = _arbres[i + 2]
			tab[j + 12] = esp % 4
			tab[j + 13] = esp / 4
			bas = minf(bas, _arbres[i + 1])
			haut = maxf(haut, _arbres[i + 1])
		var mm := RenderingServer.multimesh_create()
		RenderingServer.multimesh_allocate_data(mm, l.size(), RenderingServer.MULTIMESH_TRANSFORM_3D, false, true)
		RenderingServer.multimesh_set_mesh(mm, q.get_rid())
		RenderingServer.multimesh_set_buffer(mm, tab)
		RenderingServer.multimesh_set_custom_aabb(mm, AABB(Vector3(g.x * 256.0 - 12, bas - 3, g.y * 256.0 - 12), Vector3(280, haut - bas + 32, 280)))
		var ins := RenderingServer.instance_create2(mm, get_world_3d().scenario)
		RenderingServer.instance_geometry_set_material_override(ins, _mat_silh.get_rid())
		_inst.append(ins)
		silhouettes.append(ins)
		_garde.append(mm)
	_forme_tronc = PhysicsServer3D.capsule_shape_create()
	PhysicsServer3D.shape_set_data(_forme_tronc, {"radius": 0.4, "height": 7.0})
	_forme_cime = PhysicsServer3D.sphere_shape_create()
	PhysicsServer3D.shape_set_data(_forme_cime, 1.0)

func portee(r: float) -> void:
	portee_arbres = r
	for m in [_mat_ecorce, _mat_silh, Matieres.arbres]:
		m.set_shader_parameter("portee", r)
	_case_vue.x = 9999

func vois(p: Vector3) -> void:
	RenderingServer.global_shader_parameter_set("g_oeil", p)
	var c := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	for h in herbes:
		h.visible = p.y < Relief.hauteur(p.x, p.z) + 70.0 and not h.get_meta("coupe", false)
	if c == _case_vue:
		return
	_case_vue = c
	var n := int(ceil(portee_arbres / CASE))
	var voulu := {}
	if p.y < Relief.hauteur(p.x, p.z) + portee_arbres:
		for j in range(-n, n + 1):
			for i in range(-n, n + 1):
				var v := Vector2(maxf(absf(i) - 1.0, 0), maxf(absf(j) - 1.0, 0)) * CASE
				if v.length() < portee_arbres and _cases.has(c + Vector2i(i, j)):
					voulu[c + Vector2i(i, j)] = true
	for k in _bois.keys():
		if not voulu.has(k):
			for r in _bois[k]:
				RenderingServer.free_rid(r)
			_bois.erase(k)
			if _troncs.has(k):
				PhysicsServer3D.free_rid(_troncs[k])
				_troncs.erase(k)
	for k in voulu:
		if not _bois.has(k):
			_bois[k] = _bosquet(k)

func _bosquet(k: Vector2i) -> Array:
	var rs := RenderingServer
	var par := {}
	for i in _cases[k]:
		var e := int(_arbres[i * 6 + 3])
		if not par.has(e):
			par[e] = PackedInt32Array()
		par[e].append(i)
	var out := []
	var corps := PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(corps, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_set_collision_layer(corps, 1)
	for e in par:
		var l: PackedInt32Array = par[e]
		var tab := PackedFloat32Array()
		tab.resize(l.size() * 12)
		for q in l.size():
			var i := l[q] * 6
			var b := Basis(Vector3.UP, _arbres[i + 4]).scaled(Vector3.ONE * _arbres[i + 5])
			var j := q * 12
			tab[j] = b.x.x; tab[j + 1] = b.y.x; tab[j + 2] = b.z.x; tab[j + 3] = _arbres[i]
			tab[j + 4] = b.x.y; tab[j + 5] = b.y.y; tab[j + 6] = b.z.y; tab[j + 7] = _arbres[i + 1]
			tab[j + 8] = b.x.z; tab[j + 9] = b.y.z; tab[j + 10] = b.z.z; tab[j + 11] = _arbres[i + 2]
		var m := module("arbre_" + ESPECES[e])
		# un tronc et une couronne solides, à la taille de l'arbre ; un buisson n'a que sa boule
		var ht: float = m.infos.max[1]
		var lg: float = (m.infos.max[0] - m.infos.min[0] + m.infos.max[2] - m.infos.min[2]) * 0.25
		for q in l.size():
			var i := l[q] * 6
			var ech := _arbres[i + 5]
			var pied := Vector3(_arbres[i], _arbres[i + 1], _arbres[i + 2])
			if e < 9:
				PhysicsServer3D.body_add_shape(corps, _forme_tronc, Transform3D(Basis().scaled(Vector3.ONE * ech * ht / 14.0), pied + Vector3.UP * ht * ech * 0.25))
			if e != 8:
				var r := lg * ech * (0.36 if e < 2 or e == 4 else 0.42 if e < 9 else 0.7)
				PhysicsServer3D.body_add_shape(corps, _forme_cime, Transform3D(Basis().scaled(Vector3.ONE * r), pied + Vector3.UP * ech * (ht * (0.55 if e < 9 else 0.45))))
		for g in m.mailles[0]:
			var mm := rs.multimesh_create()
			rs.multimesh_allocate_data(mm, l.size(), RenderingServer.MULTIMESH_TRANSFORM_3D, false, false)
			rs.multimesh_set_mesh(mm, m.mailles[0][g].get_rid())
			rs.multimesh_set_buffer(mm, tab)
			var ins := rs.instance_create2(mm, get_world_3d().scenario)
			rs.instance_geometry_set_material_override(ins, (_mat_ecorce if g <= 2 else Matieres.arbres).get_rid())
			out.append(ins)
			out.append(mm)
	PhysicsServer3D.body_set_space(corps, get_world_3d().space)
	_troncs[k] = corps
	_de_corps[corps] = "arbre"
	return out

# ------------------------------------------------------------ herbe
func _herbe() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 3:
		var a := k * PI / 3.0
		var d := Vector3(cos(a), 0, sin(a)) * 0.55
		var o := Vector3(-sin(a), 0, cos(a)) * 0.12
		for v in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_uv(Vector2(v[0] * 0.5 + 0.5, 1 - v[1]))
			st.set_normal(Vector3.UP)
			st.add_vertex(d * v[0] + o + Vector3(0, v[1], 0))
	var m := st.commit()
	for f in [[164, 90.0, 44.0, 0.0, 0.62], [150, 210.0, 104.0, 36.0, 0.95]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = m
		var n: int = f[0]
		mm.instance_count = n * n
		var pas: float = f[1] / n
		for j in n:
			for i in n:
				mm.set_instance_transform(j * n + i, Transform3D(Basis(), Vector3((i + 0.5) * pas, 0, (j + 0.5) * pas)))
		var x := ShaderMaterial.new()
		x.shader = load("res://shaders/herbe.gdshader")
		x.set_shader_parameter("planche", load("res://assets/matieres/decoupes.png"))
		x.set_shader_parameter("bruit", load("res://assets/matieres/bruit.png"))
		x.set_shader_parameter("cote", f[1])
		x.set_shader_parameter("rayon", f[2])
		x.set_shader_parameter("creux", f[3])
		x.set_shader_parameter("haut", f[4])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = x
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-4000, -50, -4000), Vector3(8000, 900, 8000))
		add_child(mi)
		herbes.append(mi)

func quoi(corps: RID) -> String:
	return _de_corps.get(corps, "terrain")

func _exit_tree() -> void:
	for k in _bois:
		for r in _bois[k]:
			RenderingServer.free_rid(r)
	for r in _inst:
		RenderingServer.free_rid(r)
	for r in _garde:
		if r is RID:
			RenderingServer.free_rid(r)
	for r in _corps:
		PhysicsServer3D.free_rid(r)
	for k in _troncs:
		PhysicsServer3D.free_rid(_troncs[k])
	if _forme_tronc.is_valid():
		PhysicsServer3D.free_rid(_forme_tronc)
