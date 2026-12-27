class_name Decouvertes
extends Node3D
## Tout ce qui se trouve en volant : éclats, voix, baleines peintes, caisses, quartiers.

## [id, lieu, contenu] ; contenu : peau, modele, objet ou éclats
const CAISSES := [
	["p_rouille", ["m", "usine", 0, -24, 9, 0], {"peau": "rouille"}], ["p_marin", ["m", "cargo", 0, 0, 38, -48], {"peau": "marin"}], ["p_manege", ["m", "chapiteau", 0, 0, 10, 0], {"peau": "manege"}],
	["p_damier", ["m", "hangar", 3, 0, 6.5, -10], {"peau": "damier"}], ["p_nuit", ["m", "coupole", 0, 0, 6, 0], {"peau": "nuit"}], ["p_sapin", ["g", "sanatorium", -44, 9, -48], {"peau": "sapin"}],
	["p_neon", ["g", "mirage", 130, -12, 0], {"peau": "neon"}], ["p_ecume", ["m", "maison_gardien", 0, 0, 10, 0], {"peau": "ecume"}], ["p_braise", ["g", "centrale", 0, 26, -38], {"peau": "braise"}],
	["p_craie", ["m", "barrage", 0, 0, -84, 60], {"peau": "craie"}], ["m_moustique", ["g", "mirage", 40, -7.5, 18], {"modele": "moustique"}],
	["o1", ["m", "eglise", 0, 0, 10, 10], {"objet": "impulsion", "nb": 2}], ["o2", ["m", "gare", 0, 0, 15, -40], {"objet": "blindage", "nb": 2}], ["o3", ["m", "pont", 0, -120, 52, 0], {"objet": "cellule", "nb": 3}],
	["o4", ["m", "grande_roue", 0, 0, 12, 12], {"objet": "impulsion", "nb": 2}], ["o5", ["m", "tour_controle", 0, 0, 30, 0], {"objet": "blindage", "nb": 2}], ["o6", ["m", "oreille", 0, 0, 46, 0], {"objet": "cellule", "nb": 3}],
	["o7", ["m", "eolienne", 3, 0, 58, 0], {"eclats": 60}], ["o8", ["m", "eolienne", 9, 0, 58, 0], {"eclats": 60}], ["o9", ["m", "silo", 0, 0, 20, 0], {"objet": "blindage", "nb": 1}],
	["o10", ["m", "barre1", 0, 0, 46, 0], {"eclats": 50}], ["o11", ["m", "chateau_eau", 4, 0, 36, 0], {"eclats": 50}], ["o12", ["m", "portique", 3, 0, 50, 0], {"objet": "impulsion", "nb": 2}],
	["o13", ["m", "cinema", 0, 0, 8, -8], {"objet": "cellule", "nb": 2}], ["o14", ["m", "avion1", 0, 0, 13, 0], {"eclats": 40}], ["o15", ["m", "halle", 0, 0, 8, 6], {"objet": "blindage", "nb": 1}],
	["o16", ["g", "sanatorium", 62, 47, -58], {"objet": "cellule", "nb": 3}], ["o17", ["g", "centrale", 150, 40, 14], {"eclats": 80}], ["o18", ["g", "mirage", 0, 16, 0], {"objet": "impulsion", "nb": 2}],
	["o19", ["s", 2345, -2330, 60], {"eclats": 60}], ["o20", ["m", "panneau_auto", 2, 0, 12, 0], {"objet": "cellule", "nb": 1}], ["o21", ["m", "citernes", 0, 0, 20, 0], {"objet": "impulsion", "nb": 1}],
	["o22", ["m", "caravane0", 4, 0, 7, 0], {"objet": "cellule", "nb": 2}], ["o23", ["m", "serre_ferme", 0, 0, 3, 0], {"eclats": 40}], ["o24", ["m", "stade", 0, -66, 46, 0], {"objet": "blindage", "nb": 2}],
	["o25", ["s", 2480, -870, 26], {"objet": "impulsion", "nb": 1}],
]
const OBJETS := {
	"cellule": {"nom": "Cellule", "mot": "Rend une minute de batterie", "coul": Color(0.30, 1.0, 0.80)},
	"impulsion": {"nom": "Impulsion", "mot": "Paralyse les machines proches", "coul": Color(0.45, 0.70, 1.0)},
	"blindage": {"nom": "Blindage", "mot": "Dix secondes sans dégâts", "coul": Color(1.0, 0.75, 0.30)},
}

var jeu: Partie
var echos := []                   # {i, p, n}
var caisses := {}                 # id -> {p, n, c}
var baleines := []                # {i, mur, d, taille, vu_de}
var eclats := {}                  # clé -> position
var _mm: MultiMeshInstance3D
var _cles := []
var _cadre := 0.0
var cadre_i := -1
var _tic := 0
signal echo(i: int)
signal caisse(c: Dictionary)
signal baleine(i: int)
signal quartier(q: String)
var _q := ""
var signal_echo := 0.0            # 0..1 : proximité de la voix la plus proche

func prepare(j: Partie) -> void:
	jeu = j
	for i in Echos.L.size():
		var p := _degage(Histoire.lieu(Echos.L[i][0]))
		var n := Node3D.new()
		add_child(n)
		n.global_position = p
		var h := MeshInstance3D.new()
		h.mesh = QuadMesh.new()
		h.material_override = Lueurs.halo_mat(Color(1.0, 0.45, 0.70), 3.0, 0.8)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(h)
		for k in 2:
			var t := MeshInstance3D.new()
			var tm := TorusMesh.new()
			tm.inner_radius = 0.40 + k * 0.18; tm.outer_radius = 0.42 + k * 0.18; tm.rings = 40; tm.ring_segments = 6
			t.mesh = tm
			t.material_override = Marque.anneau_mat(Color(1.0, 0.45, 0.70), 2.0)
			t.rotation = Vector3(PI / 2 * k, 0, 0.5)
			t.visibility_range_end = 160.0
			n.add_child(t)
		echos.append({"i": i, "p": p, "n": n})
		n.visible = not Etat.a("echos", str(i))
	for c in CAISSES:
		var p := _degage(Histoire.lieu(c[1]))
		var n := _boite(c[2])
		add_child(n)
		n.global_position = p
		n.visible = not Etat.a("caisses", c[0])
		caisses[c[0]] = {"p": p, "n": n, "c": c[2]}
	_peins()
	_seme()

func _degage(p: Vector3, r := 0.7) -> Vector3:
	for k in 14:
		if jeu.argos.libre(p, r):
			return p
		p.y += 0.7
	return p

func _boite(c: Dictionary) -> Node3D:
	var n := Node3D.new()
	var co: Color = Color(1.0, 0.85, 0.35)
	if c.has("objet"):
		co = OBJETS[c.objet].coul
	elif c.has("peau"):
		co = Peaux.LISTE[c.peau].b
	elif c.has("modele"):
		co = Color(0.75, 0.4, 1.0)
	var noir := Borne.metal(Color(0.08, 0.085, 0.09), 0.3, 0.5)
	var alu := Borne.metal(Color(0.7, 0.72, 0.74), 0.95, 0.3)
	Borne.piece(n, ModeleDrone.boite(0.72, 0.42, 0.50), Vector3.ZERO, noir)
	for x in [-1, 1]:
		for z in [-1, 1]:
			Borne.piece(n, ModeleDrone.boite(0.05, 0.46, 0.05), Vector3(x * 0.35, 0, z * 0.24), alu)
	for y in [-0.2, 0.2]:
		Borne.piece(n, ModeleDrone.boite(0.76, 0.03, 0.54), Vector3(0, y, 0), alu)
	var l := StandardMaterial3D.new()
	l.albedo_color = Color.BLACK; l.emission_enabled = true; l.emission = co; l.emission_energy_multiplier = 5.0
	Borne.piece(n, ModeleDrone.boite(0.74, 0.05, 0.52), Vector3(0, 0.03, 0), l)
	var h := MeshInstance3D.new()
	h.mesh = QuadMesh.new()
	h.material_override = Lueurs.halo_mat(co, 1.4, 1.3)
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(h)
	return n

## Les baleines d'Iris : posées sur le mur que rencontre le regard.
func _peins() -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/baleine_peinte.gdshader")
	mat.set_shader_parameter("bruit", load("res://assets/matieres/bruit.png"))
	for i in Echos.BALEINES.size():
		var b: Array = Echos.BALEINES[i]
		var de := Histoire.lieu(b[1])
		if b[2].is_empty():
			baleines.append({"i": i, "mur": Baie.grand("sanatorium", 9.8, 13.6, 0), "d": 17.0, "taille": 4.0})
			continue
		var tr: Transform3D = Baie.peuple.poses[b[1][1]][b[1][2]]
		var d: Vector3 = (tr.basis * Vector3(b[2][0], b[2][1], b[2][2])).normalized()
		var h := jeu.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + d * 120.0, 1))
		if h.is_empty():
			push_error("pas de mur pour la baleine %d" % i)
			continue
		var nn := Vector3(h.normal.x, 0, h.normal.z).normalized() if absf(h.normal.y) < 0.9 else -d
		var m := MeshInstance3D.new()
		m.mesh = _epouse(h.position, nn, b[3], b[3] * 0.5)
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
		baleines.append({"i": i, "mur": h.position, "d": maxf(24.0, float(b[3]) * 3.2), "taille": b[3], "n": nn})

## Une toile qui suit le mur : chaque point est posé là où un rayon le touche.
func _epouse(o: Vector3, n: Vector3, l: float, h: float) -> ArrayMesh:
	var esp := jeu.get_world_3d().direct_space_state
	var x := Vector3.UP.cross(n).normalized()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := clampi(int(l * 1.6), 16, 64)
	var ny := nx / 2
	var recul := maxf(3.0, l * 0.22)
	for j in ny + 1:
		for i in nx + 1:
			var u := Vector2(float(i) / nx, float(j) / ny)
			var p := o + x * (u.x - 0.5) * l + Vector3.UP * (0.5 - u.y) * h
			var r := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p + n * recul, p - n * recul, 1))
			st.set_uv(u)
			st.set_color(Color(1, 1, 1, 0.0 if r.is_empty() or r.normal.dot(n) < 0.3 else 1.0))
			st.set_normal(n if r.is_empty() else r.normal)
			st.add_vertex((p if r.is_empty() else r.position) + n * 0.07)
	for j in ny:
		for i in nx:
			var a := j * (nx + 1) + i
			for k in [a, a + 1, a + nx + 1, a + 1, a + nx + 2, a + nx + 1]:
				st.add_index(k)
	return st.commit()

## Éclats : des guirlandes sur les toits et dans les rues, toujours les mêmes, jamais dans un mur.
func _seme() -> void:
	var r := RandomNumberGenerator.new()
	var bons := []
	for nom in Baie.peuple.poses:
		if nom.begins_with("immeuble") or nom.begins_with("maison") or nom.begins_with("barre") or nom.begins_with("conteneur") or nom.begins_with("wagon") or nom.begins_with("entrepot") or nom.begins_with("autobus") or nom.begins_with("silo") or nom.begins_with("chalutier") or nom.begins_with("usine") or nom.begins_with("hangar") or nom.begins_with("caravane"):
			for i in Baie.peuple.poses[nom].size():
				bons.append([nom, i])
	for q in Baie.QUARTIERS:
		r.seed = hash(q)
		var c: Vector2 = Baie.QUARTIERS[q].c
		var l := bons.filter(func(b: Array) -> bool: return Vector2(Baie.peuple.poses[b[0]][b[1]].origin.x, Baie.peuple.poses[b[0]][b[1]].origin.z).distance_to(c) < Baie.QUARTIERS[q].r)
		var n := 0
		for k in 7:
			var o := Vector3.ZERO
			if l.is_empty():
				var a := r.randf() * TAU
				o = Baie.sol(c.x + cos(a) * r.randf_range(20, 90), c.y + sin(a) * r.randf_range(20, 90), 0.0)
			else:
				var b: Array = l[r.randi() % l.size()]
				o = Baie.peuple.poses[b[0]][b[1]].origin
				o.y += Baie.peuple.module(b[0]).infos.max[1] + 2.0
			var a := r.randf() * TAU
			var d := Vector3(cos(a), 0, sin(a))
			for j in 6:
				var p := o + d * (j - 2.5) * 2.6 + Vector3.UP * (2.0 + 2.2 * sin(PI * j / 5.0))
				p.y = maxf(p.y, maxf(Relief.hauteur(p.x, p.z), 0.0) + 2.0)
				var cle := "%s%d" % [q, n]
				n += 1
				if not Etat.d.vues.has(cle):
					eclats[cle] = _degage(p, 0.5)
	# les petits lieux : une ligne à suivre à chacun, jamais la même que chez le voisin
	var semis: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/semis.json"))
	for i in semis.size():
		var c := Vector2(semis[i][1], semis[i][2])
		var o := Baie.v2(c)
		var h: float = Baie.peuple.module(semis[i][0]).infos.max[1]
		for j in 5:
			var cle := "s%d_%d" % [i, j]
			if Etat.d.vues.has(cle):
				continue
			var u := j / 4.0
			var a := i * 2.4 + u * TAU * 0.8
			var p := o
			match i % 4:
				0: p += Vector3(cos(a) * 9.0, 3.0 + u * h * 0.8, sin(a) * 9.0)                     # une vrille qui monte
				1: p += Vector3(cos(i) * (u - 0.5) * 34.0, 3.5 + sin(u * PI) * (h + 1.0), sin(i) * (u - 0.5) * 34.0)     # par-dessus
				2: p += Vector3(cos(i) * (u - 0.5) * 26.0, 2.6, sin(i) * (u - 0.5) * 26.0)          # au travers
				3: p += Vector3(cos(i) * 5.0, h + 14.0 - u * (h + 10.0), sin(i) * 5.0)              # un piqué
			p.y = maxf(p.y, maxf(Relief.hauteur(p.x, p.z), 0.0) + 2.0)
			eclats[cle] = _degage(p, 0.5)
	# la campagne et les hauteurs : une guirlande dans chaque creux où rien d'autre n'attend (tools/monde/biomes.py)
	if FileAccess.file_exists("res://assets/monde/guirlandes.json"):
		var fils: Array = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/guirlandes.json"))
		for i in fils.size():
			for j in fils[i].size():
				var cle := "g%d_%d" % [i, j]
				if not Etat.d.vues.has(cle):
					var v: Array = fils[i][j]
					eclats[cle] = Vector3(v[0], maxf(v[1], Relief.hauteur(v[0], v[2]) + 2.0), v[2])
	_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := SphereMesh.new()
	s.radius = 0.17; s.height = 0.46; s.radial_segments = 4; s.rings = 1
	mm.mesh = s
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode cull_disabled, shadows_disabled; global uniform float g_temps; varying float d;
void vertex() { float a = g_temps * 2.2 + MODEL_MATRIX[3].x; float c = cos(a), s = sin(a); VERTEX.xz = mat2(vec2(c, s), vec2(-s, c)) * VERTEX.xz; NORMAL.xz = mat2(vec2(c, s), vec2(-s, c)) * NORMAL.xz; VERTEX.y += 0.12 * sin(g_temps * 2.0 + MODEL_MATRIX[3].z); d = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz); VERTEX *= clamp(d * 0.018, 1.0, 4.0); }
void fragment() { NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); ALBEDO = vec3(1.0, 0.62, 0.18); METALLIC = 0.6; ROUGHNESS = 0.2; EMISSION = vec3(1.0, 0.55, 0.12) * (0.9 + 1.6 * pow(1.0 - abs(NORMAL.z), 2.0)); }"
	m.shader = sh
	_mm.multimesh = mm
	_mm.material_override = m
	_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mm.extra_cull_margin = 16000.0
	add_child(_mm)

func _refais(p: Vector3) -> void:
	_cles.clear()
	for k in eclats:
		if eclats[k].distance_squared_to(p) < 62500.0:
			_cles.append(k)
	var mm := _mm.multimesh
	mm.instance_count = _cles.size()
	for i in _cles.size():
		mm.set_instance_transform(i, Transform3D(Basis(), eclats[_cles[i]]))

func _physics_process(dt: float) -> void:
	if jeu == null or not jeu.lancee:
		return
	_tic += 1
	var d := jeu.drone
	var p := d.global_position
	if _tic % 60 == 1:
		_refais(p)
	var att := 2.2 + 1.4 * Etat.niveau("aimant")
	for i in range(_cles.size() - 1, -1, -1):
		var k: String = _cles[i]
		if eclats[k].distance_squared_to(p) < att * att:
			eclats.erase(k)
			_cles.remove_at(i)
			Etat.d.vues.append(k)
			jeu.gagne_eclats(1, p)
			_mm.multimesh.instance_count = _cles.size()
			for j in _cles.size():
				_mm.multimesh.set_instance_transform(j, Transform3D(Basis(), eclats[_cles[j]]))
	if _tic % 6 == 0:
		var m := 1e9
		for e in echos:
			if e.n.visible:
				var l: float = e.p.distance_to(p)
				m = minf(m, l)
				if l < 3.6 and d.vivant():
					e.n.visible = false
					Etat.trouve("echos", str(e.i))
					Effets.onde(self, e.p, Color(1.0, 0.45, 0.70), 9.0, 0.9)
					echo.emit(e.i)
		signal_echo = clampf(1.0 - (m - 4.0) / 90.0, 0.0, 1.0)
		for id in caisses:
			var c: Dictionary = caisses[id]
			if c.n.visible:
				c.n.rotation.y += 0.05
				if c.p.distance_to(p) < 2.8 and d.vivant():
					c.n.visible = false
					Etat.trouve("caisses", id)
					Effets.onde(self, c.p, Color(1.0, 0.85, 0.4), 8.0, 0.8)
					Effets.gerbe(self, c.p, Color(1.0, 0.8, 0.35), 40, 9.0, 0.9)
					caisse.emit(c.c)
		var q := Baie.quartier(p)
		if q != _q:
			_q = q
			if q != "":
				quartier.emit(q)
	_baleines(dt)

## Cadrer une baleine peinte une seconde suffit : le drone la photographie.
func _baleines(dt: float) -> void:
	if _tic % 4 == 0:
		cadre_i = -1
		var c := jeu.drone.cam.global_position
		for b in baleines:
			if Etat.a("baleines", str(b.i)):
				continue
			var v: Vector3 = b.mur - c
			if v.length() < b.d and v.normalized().dot(-jeu.drone.cam.global_basis.z) > 0.90:
				var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c, b.mur - v.normalized() * 0.4, 1))
				if h.is_empty() or h.position.distance_to(b.mur) < 1.5:
					cadre_i = b.i
					break
	_cadre = _cadre + dt if cadre_i >= 0 else maxf(0.0, _cadre - dt * 2.0)
	if _cadre > 0.9 and cadre_i >= 0:
		_cadre = 0.0
		Etat.trouve("baleines", str(cadre_i))
		baleine.emit(cadre_i)
