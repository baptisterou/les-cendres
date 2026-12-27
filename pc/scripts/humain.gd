class_name Humain
extends Node3D
## Le pilote : quelqu'un d'assis au pied de la barrière, casque vidéo sur les yeux, radiocommande dans les mains.
## Son campement reste là pendant toute la partie : on peut revenir le survoler.

var _tete: Node3D
var _casque: Node3D
var _torse: Node3D
var _radio: Node3D
var _bras: Array[Node3D] = []
var _lampe: OmniLight3D
var _t := 0.0
var visiere := 1.0                 # 0 : casque relevé sur le front, 1 : sur les yeux
var regarde := Vector3.INF         # ce que le pilote suit de la tête (le drone)

static func mat(c: Color, rug := 0.85, metal := 0.0, em := Color.BLACK, force := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c; m.roughness = rug; m.metallic = metal
	if force > 0.0:
		m.emission_enabled = true; m.emission = em; m.emission_energy_multiplier = force
	return m

static func gel(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r; c.height = h; c.radial_segments = 14; c.rings = 5
	return c

static func boule(r: float, ecrase := 1.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r; s.height = r * 2.0 * ecrase; s.radial_segments = 18; s.rings = 10
	return s

func _p(parent: Node3D, mesh: Mesh, o: Vector3, m: Material, r := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh; i.position = o; i.rotation = r; i.material_override = m
	parent.add_child(i)
	return i

## Un membre : une capsule tendue de a vers b.
func _membre(parent: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> MeshInstance3D:
	var i := _p(parent, gel(r, a.distance_to(b) + r * 2.0), (a + b) * 0.5, m)
	var d := (b - a).normalized()
	i.basis = Basis(Quaternion(Vector3.UP, d)) if absf(d.dot(Vector3.UP)) < 0.999 else Basis()
	return i

## Une forme lisse tendue sur des coupes : [centre, demi-largeur, demi-épaisseur]. C'est elle qui donne des volumes de corps et de tissu
## au lieu de capsules. « carre » durcit la coupe (2 : ellipse, 4 : presque rectangle). La largeur suit « cote ».
static func peau_tendue(coupes: Array, n := 20, carre := 2.0, cote := Vector3.RIGHT) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var m := coupes.size()
	for i in m:
		var p: Vector3 = coupes[i][0]
		var t: Vector3 = ((coupes[mini(i + 1, m - 1)][0] as Vector3) - (coupes[maxi(i - 1, 0)][0] as Vector3)).normalized()
		var x := (cote - t * cote.dot(t)).normalized()
		var z := t.cross(x).normalized()
		for k in n:
			var a := TAU * k / n
			var ca := cos(a)
			var sa := sin(a)
			var e := 2.0 / carre
			var v := p + x * (signf(ca) * pow(absf(ca), e) * float(coupes[i][1])) + z * (signf(sa) * pow(absf(sa), e) * float(coupes[i][2]))
			st.set_uv(Vector2(float(k) / n * 3.0, float(i) / m * 3.0))
			st.add_vertex(v)
	for i in m - 1:
		for k in n:
			var a := i * n + k
			var b := i * n + (k + 1) % n
			var c := a + n
			var d := b + n
			st.add_index(a); st.add_index(c); st.add_index(b)
			st.add_index(b); st.add_index(c); st.add_index(d)
	# bouchons
	for bout in [0, m - 1]:
		st.set_uv(Vector2(0.5, 0.5))
		st.add_vertex(coupes[bout][0])
		var centre := m * n + (0 if bout == 0 else 1)
		for k in n:
			var a: int = bout * n + k
			var b: int = bout * n + (k + 1) % n
			if bout == 0:
				st.add_index(centre); st.add_index(a); st.add_index(b)
			else:
				st.add_index(centre); st.add_index(b); st.add_index(a)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()

## Tissu, cuir, peau : un grain en relief tiré d'un bruit, pour que la lumière accroche.
static func etoffe(c: Color, rug: float, grain: float, echelle: float, metal := 0.0) -> StandardMaterial3D:
	var m := mat(c, rug, metal)
	var b := FastNoiseLite.new()
	b.noise_type = FastNoiseLite.TYPE_CELLULAR if grain > 0.9 else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	b.frequency = 0.09
	b.fractal_octaves = 3
	var t := NoiseTexture2D.new()
	t.width = 256; t.height = 256
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = 6.0 * grain
	t.noise = b
	m.normal_enabled = true
	m.normal_texture = t
	m.normal_scale = 1.0
	m.uv1_scale = Vector3.ONE * echelle
	return m

func _tube(parent: Node3D, coupes: Array, m: Material, n := 20, carre := 2.0, cote := Vector3.RIGHT) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = peau_tendue(coupes, n, carre, cote)
	i.material_override = m
	parent.add_child(i)
	return i

## Un membre plié : épaule, coude, poignet, avec un pli doux et un vêtement qui s'évase.
func _bras_ou_jambe(parent: Node3D, a: Vector3, b: Vector3, c: Vector3, ra: float, rb: float, rc: float, m: Material, cote := Vector3.RIGHT) -> void:
	var coupes := []
	for k in 13:
		var u := k / 12.0
		var p := a.lerp(b, u * 2.0) if u < 0.5 else b.lerp(c, u * 2.0 - 1.0)
		var q := a.lerp(b, u).lerp(b.lerp(c, u), u)             # la courbe adoucit le pli
		p = p.lerp(q, 0.45)
		var r := lerpf(ra, rb, u * 2.0) if u < 0.5 else lerpf(rb, rc, u * 2.0 - 1.0)
		r *= 1.0 + 0.10 * sin(u * PI * 2.0) * (1.0 if u < 0.5 else -0.4) + 0.05 * sin(u * 37.0)      # muscle, plis du tissu
		coupes.append([p, r, r * 0.94])
	_tube(parent, coupes, m, 16, 2.0, cote)

func construis() -> void:
	var veste := etoffe(Color(0.36, 0.15, 0.055), 0.92, 0.5, 5.0)          # parka orange passé, toile épaisse
	var veste2 := etoffe(Color(0.25, 0.10, 0.04), 0.95, 0.5, 5.0)
	var pantalon := etoffe(Color(0.055, 0.065, 0.075), 0.9, 0.6, 7.0)
	var cuir := etoffe(Color(0.14, 0.085, 0.05), 0.55, 1.0, 9.0)
	var sombre := mat(Color(0.05, 0.055, 0.06), 0.42)
	var toile := etoffe(Color(0.13, 0.16, 0.14), 0.9, 0.45, 8.0)
	var peau := etoffe(Color(0.62, 0.42, 0.31), 0.55, 0.12, 3.0)
	peau.subsurf_scatter_enabled = true
	peau.subsurf_scatter_strength = 0.35
	var laine := etoffe(Color(0.12, 0.16, 0.22), 1.0, 1.2, 12.0)
	var bois := etoffe(Color(0.30, 0.21, 0.13), 0.85, 0.7, 2.0)
	var acier := mat(Color(0.30, 0.32, 0.33), 0.38, 0.85)
	var gomme := mat(Color(0.03, 0.03, 0.032), 0.9)
	var vert := mat(Color.BLACK, 0.4, 0.0, Color(0.25, 1.0, 0.78), 3.0)
	# ------------------------------------------------ le campement
	# caisse de bois cerclée
	_tube(self, [[Vector3(0, 0.0, 0.05), 0.31, 0.23], [Vector3(0, 0.02, 0.05), 0.32, 0.24], [Vector3(0, 0.43, 0.05), 0.32, 0.24], [Vector3(0, 0.45, 0.05), 0.31, 0.23]], bois, 24, 8.0)
	for y in [0.07, 0.38]:
		_tube(self, [[Vector3(0, y - 0.018, 0.05), 0.326, 0.246], [Vector3(0, y + 0.018, 0.05), 0.326, 0.246]], acier, 24, 8.0)
	# sac à dos : corps, rabat, poche, sangles
	var sac := Node3D.new()
	sac.position = Vector3(0.66, 0, 0.22)
	sac.rotation = Vector3(0.14, 0.5, 0.06)
	add_child(sac)
	_tube(sac, [[Vector3(0, 0.0, 0), 0.15, 0.10], [Vector3(0, 0.04, 0), 0.19, 0.125], [Vector3(0, 0.30, 0), 0.20, 0.13], [Vector3(0, 0.50, 0), 0.17, 0.115], [Vector3(0, 0.58, 0), 0.10, 0.07]], toile, 20, 3.5)
	_tube(sac, [[Vector3(0, 0.40, -0.02), 0.185, 0.13], [Vector3(0, 0.56, 0.0), 0.16, 0.12], [Vector3(0, 0.61, 0.0), 0.06, 0.05]], etoffe(Color(0.34, 0.15, 0.06), 0.9, 0.5, 6.0), 20, 3.0)
	_tube(sac, [[Vector3(0, 0.07, -0.125), 0.12, 0.035], [Vector3(0, 0.26, -0.13), 0.125, 0.04], [Vector3(0, 0.29, -0.12), 0.09, 0.02]], etoffe(Color(0.10, 0.12, 0.11), 0.9, 0.45, 8.0), 16, 3.5)
	for s in [-1.0, 1.0]:
		_tube(sac, [[Vector3(s * 0.09, 0.52, 0.11), 0.022, 0.006], [Vector3(s * 0.11, 0.36, 0.155), 0.024, 0.006], [Vector3(s * 0.11, 0.14, 0.15), 0.022, 0.006], [Vector3(s * 0.09, 0.03, 0.10), 0.02, 0.006]], sombre, 8, 3.0)
	_p(sac, ModeleDrone.boite(0.035, 0.012, 0.02), Vector3(0, 0.44, -0.135), acier)
	# gourde
	_tube(self, [[Vector3(-0.50, 0.0, 0.20), 0.04, 0.04], [Vector3(-0.50, 0.01, 0.20), 0.046, 0.046], [Vector3(-0.50, 0.19, 0.20), 0.046, 0.046], [Vector3(-0.50, 0.22, 0.20), 0.03, 0.03], [Vector3(-0.50, 0.25, 0.20), 0.03, 0.03]], acier, 18)
	_tube(self, [[Vector3(-0.50, 0.245, 0.20), 0.033, 0.033], [Vector3(-0.50, 0.275, 0.20), 0.033, 0.033]], sombre, 14)
	# tapis de décollage : caoutchouc, cible peinte
	_p(self, ModeleDrone.cyl(0.55, 0.02, 0.56, 40), Vector3(-0.2, 0.012, -1.9), gomme)
	var cible := TorusMesh.new()
	cible.inner_radius = 0.36; cible.outer_radius = 0.40; cible.rings = 48; cible.ring_segments = 6
	_p(self, cible, Vector3(-0.2, 0.018, -1.9), mat(Color(0.85, 0.50, 0.12), 0.7)).scale.y = 0.2
	_p(self, ModeleDrone.boite(0.30, 0.006, 0.06), Vector3(-0.2, 0.024, -1.9), mat(Color(0.85, 0.50, 0.12), 0.7))
	_p(self, ModeleDrone.boite(0.06, 0.006, 0.30), Vector3(-0.2, 0.024, -1.9), mat(Color(0.85, 0.50, 0.12), 0.7))
	# l'abri : une bâche qui pend entre deux piquets, haubans, duvet roulé
	var abri := Node3D.new()                              # sur le côté, pour ne rien cacher de la baie ni du pilote
	abri.position = Vector3(2.6, 0, 0.5)
	abri.rotation.y = 0.5
	add_child(abri)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	for j in 13:
		for i in 13:
			var u := i / 12.0
			var v := j / 12.0
			var creux := 0.16 * sin(u * PI) * (0.4 + 0.6 * absf(v - 0.5) * 2.0)      # la toile pend entre les piquets
			var y := 1.50 - absf(v - 0.5) * 2.0 * 0.95 - creux * (1.0 - absf(v - 0.5) * 1.2) + 0.012 * sin(u * 23.0 + v * 9.0)
			st.set_uv(Vector2(u * 4.0, v * 4.0))
			st.add_vertex(Vector3((u - 0.5) * 2.6, y, (v - 0.5) * 2.3))
	for j in 12:
		for i in 12:
			var a := j * 13 + i
			st.add_index(a); st.add_index(a + 13); st.add_index(a + 1)
			st.add_index(a + 1); st.add_index(a + 13); st.add_index(a + 14)
	st.generate_normals()
	st.generate_tangents()
	var bache := MeshInstance3D.new()
	bache.mesh = st.commit()
	var mb := etoffe(Color(0.15, 0.19, 0.16), 0.8, 0.4, 3.0)
	mb.cull_mode = BaseMaterial3D.CULL_DISABLED
	bache.material_override = mb
	bache.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	abri.add_child(bache)
	for s in [-1.0, 1.0]:
		_p(abri, ModeleDrone.cyl(0.018, 1.56, 0.022, 10), Vector3(s * 1.3, 0.76, 0.0), acier)
		for k in [-1.0, 1.0]:
			_membre(abri, Vector3(s * 1.3, 1.5, 0.0), Vector3(s * 1.9, 0.0, k * 0.5), 0.004, sombre)
			_membre(abri, Vector3(s * 1.3, 0.55, k * 1.15), Vector3(s * 1.5, 0.0, k * 1.5), 0.004, sombre)
	_tube(abri, [[Vector3(-0.2, 0.14, 0.15), 0.02, 0.02], [Vector3(-0.15, 0.14, 0.15), 0.13, 0.13], [Vector3(0.7, 0.14, 0.25), 0.135, 0.135], [Vector3(0.75, 0.14, 0.25), 0.02, 0.02]], etoffe(Color(0.16, 0.24, 0.34), 0.85, 0.5, 6.0), 18, 2.0, Vector3.UP)
	for u in [0.05, 0.5]:
		_tube(abri, [[Vector3(u - 0.02, 0.14, 0.16 + u * 0.1), 0.138, 0.138], [Vector3(u + 0.02, 0.14, 0.16 + u * 0.1), 0.138, 0.138]], sombre, 18, 2.0, Vector3.UP)
	# la lanterne tempête
	var lan := Vector3(-0.62, 0, -0.35)
	_tube(self, [[lan, 0.075, 0.075], [lan + Vector3(0, 0.03, 0), 0.08, 0.08], [lan + Vector3(0, 0.06, 0), 0.05, 0.05]], acier, 18)
	_tube(self, [[lan + Vector3(0, 0.06, 0), 0.042, 0.042], [lan + Vector3(0, 0.12, 0), 0.062, 0.062], [lan + Vector3(0, 0.20, 0), 0.045, 0.045]], mat(Color(0.9, 0.6, 0.3, 1.0), 0.15, 0.0, Color(1.0, 0.62, 0.25), 3.5), 18)
	_tube(self, [[lan + Vector3(0, 0.20, 0), 0.05, 0.05], [lan + Vector3(0, 0.23, 0), 0.07, 0.07], [lan + Vector3(0, 0.27, 0), 0.03, 0.03]], acier, 18)
	var anse := TorusMesh.new()
	anse.inner_radius = 0.07; anse.outer_radius = 0.076; anse.rings = 24; anse.ring_segments = 6
	_p(self, anse, lan + Vector3(0, 0.22, 0), acier, Vector3(PI / 2 - 0.5, 0, 0))
	_lampe = OmniLight3D.new()
	_lampe.position = lan + Vector3(0, 0.3, 0)
	_lampe.light_color = Color(1.0, 0.66, 0.32)
	_lampe.omni_range = 7.0
	_lampe.light_energy = 1.6
	_lampe.shadow_enabled = true
	add_child(_lampe)
	# ------------------------------------------------ le pilote
	# jambes : pantalon de toile, genou plié, chaussures de marche à semelle crantée
	for s in [-1.0, 1.0]:
		var hanche := Vector3(s * 0.10, 0.545, 0.06)
		var genou := Vector3(s * 0.155, 0.555, -0.40)
		var cheville := Vector3(s * 0.175, 0.13, -0.47)
		_bras_ou_jambe(self, hanche, genou, cheville, 0.098, 0.072, 0.058, pantalon)
		var pied := cheville + Vector3(0, -0.02, 0)
		_tube(self, [[pied + Vector3(0, 0.07, 0.03), 0.050, 0.055], [pied + Vector3(0, 0.0, 0.02), 0.052, 0.062], [pied + Vector3(0, -0.055, -0.03), 0.054, 0.085], [pied + Vector3(0, -0.075, -0.10), 0.052, 0.07], [pied + Vector3(0, -0.085, -0.17), 0.045, 0.045], [pied + Vector3(0, -0.09, -0.20), 0.02, 0.02]], cuir, 16, 2.6, Vector3.RIGHT)
		_tube(self, [[pied + Vector3(0, -0.098, 0.065), 0.045, 0.012], [pied + Vector3(0, -0.10, 0.0), 0.056, 0.014], [pied + Vector3(0, -0.10, -0.12), 0.058, 0.014], [pied + Vector3(0, -0.098, -0.205), 0.04, 0.012]], gomme, 12, 4.0, Vector3.RIGHT)
		_tube(self, [[cheville + Vector3(0, 0.035, 0.0), 0.062, 0.066], [cheville + Vector3(0, 0.075, 0.005), 0.066, 0.07]], laine, 14)       # la chaussette roulée
	# buste : parka qui s'évase aux hanches, épaules tombantes, col montant
	_torse = Node3D.new()
	_torse.position = Vector3(0, 0.50, 0.05)
	_torse.rotation.x = -0.16
	add_child(_torse)
	_tube(_torse, [[Vector3(0, -0.02, 0.01), 0.17, 0.13], [Vector3(0, 0.02, 0.01), 0.225, 0.175], [Vector3(0, 0.10, 0.0), 0.218, 0.168], [Vector3(0, 0.22, 0.0), 0.200, 0.150], [Vector3(0, 0.36, -0.005), 0.215, 0.150],
		[Vector3(0, 0.48, 0.0), 0.225, 0.140], [Vector3(0, 0.555, 0.005), 0.20, 0.125], [Vector3(0, 0.60, 0.01), 0.125, 0.105], [Vector3(0, 0.66, 0.015), 0.082, 0.085], [Vector3(0, 0.70, 0.015), 0.085, 0.088], [Vector3(0, 0.705, 0.015), 0.07, 0.07]], veste, 28, 2.4)
	_tube(_torse, [[Vector3(0, 0.02, 0.012), 0.229, 0.179], [Vector3(0, 0.055, 0.012), 0.226, 0.176]], veste2, 28, 2.4)                    # l'ourlet
	_tube(_torse, [[Vector3(0, 0.06, -0.150), 0.012, 0.008], [Vector3(0, 0.35, -0.142), 0.012, 0.008], [Vector3(0, 0.62, -0.100), 0.012, 0.008]], acier, 8, 4.0)   # la fermeture
	for s in [-1.0, 1.0]:                                                       # poches à rabat
		_tube(_torse, [[Vector3(s * 0.11, 0.09, -0.148), 0.062, 0.012], [Vector3(s * 0.11, 0.20, -0.142), 0.062, 0.012]], veste2, 12, 5.0)
		_tube(_torse, [[Vector3(s * 0.11, 0.185, -0.150), 0.066, 0.014], [Vector3(s * 0.11, 0.225, -0.146), 0.066, 0.014]], veste, 12, 5.0)
	# la capuche, tombée dans le dos, bordée de fourrure
	_tube(_torse, [[Vector3(0, 0.44, 0.13), 0.06, 0.03], [Vector3(0, 0.52, 0.16), 0.14, 0.07], [Vector3(0, 0.60, 0.15), 0.15, 0.08], [Vector3(0, 0.66, 0.10), 0.125, 0.07], [Vector3(0, 0.69, 0.07), 0.05, 0.03]], veste, 18, 2.2)
	var fourrure := TorusMesh.new()
	fourrure.inner_radius = 0.085; fourrure.outer_radius = 0.135; fourrure.rings = 28; fourrure.ring_segments = 10
	_p(_torse, fourrure, Vector3(0, 0.655, 0.045), etoffe(Color(0.30, 0.25, 0.19), 1.0, 1.4, 14.0), Vector3(0.35, 0, 0)).scale = Vector3(1.0, 0.75, 1.0)
	# l'écharpe, nouée, un pan sur la poitrine
	var echarpe := etoffe(Color(0.30, 0.29, 0.24), 1.0, 1.3, 10.0)
	var tour := TorusMesh.new()
	tour.inner_radius = 0.060; tour.outer_radius = 0.108; tour.rings = 24; tour.ring_segments = 10
	_p(_torse, tour, Vector3(0, 0.665, 0.008), echarpe, Vector3(0.1, 0, 0)).scale = Vector3(1.0, 1.25, 1.0)
	_tube(_torse, [[Vector3(0.04, 0.66, -0.095), 0.035, 0.02], [Vector3(0.05, 0.56, -0.135), 0.04, 0.012], [Vector3(0.055, 0.44, -0.150), 0.042, 0.010], [Vector3(0.055, 0.42, -0.150), 0.03, 0.006]], echarpe, 10, 3.0)
	# bras : manches de parka, poignets resserrés, gants
	for s in [-1.0, 1.0]:
		var bras := Node3D.new()
		_torse.add_child(bras)
		_bras.append(bras)
		var epaule := Vector3(s * 0.215, 0.535, 0.0)
		var coude := Vector3(s * 0.285, 0.25, -0.03)
		var poignet := Vector3(s * 0.125, 0.265, -0.30)
		_bras_ou_jambe(bras, epaule, coude, poignet, 0.088, 0.074, 0.052, veste, Vector3.FORWARD)
		_tube(bras, [[poignet + (coude - poignet).normalized() * 0.035, 0.058, 0.055], [poignet, 0.056, 0.053]], veste2, 14, 2.0, Vector3.UP)
		# le gant : paume, quatre doigts repliés sous la radiocommande, pouce posé sur le manche
		var gant := etoffe(Color(0.09, 0.09, 0.095), 0.7, 0.8, 16.0)
		var paume := poignet + Vector3(s * -0.03, 0.0, -0.055)
		_tube(bras, [[poignet, 0.036, 0.028], [poignet.lerp(paume, 0.5), 0.045, 0.026], [paume, 0.046, 0.024], [paume + Vector3(s * -0.01, -0.005, -0.03), 0.04, 0.02]], gant, 14, 2.6, Vector3(0.9, 0.0, s * 0.3))
		for k in 4:
			var racine := paume + Vector3(s * (0.028 - k * 0.019), -0.012, -0.028 - 0.004 * absf(k - 1.5))
			_tube(bras, [[racine, 0.0105, 0.0105], [racine + Vector3(s * -0.004, -0.022, -0.016), 0.010, 0.010], [racine + Vector3(s * -0.010, -0.040, -0.002), 0.0095, 0.0095], [racine + Vector3(s * -0.014, -0.040, 0.016), 0.008, 0.008]], gant, 8)
		var pouce := paume + Vector3(s * -0.035, 0.012, 0.01)
		_tube(bras, [[pouce, 0.013, 0.013], [pouce + Vector3(s * -0.022, 0.018, -0.022), 0.0115, 0.0115], [pouce + Vector3(s * -0.038, 0.026, -0.048), 0.010, 0.010], [pouce + Vector3(s * -0.044, 0.026, -0.058), 0.006, 0.006]], gant, 8)
	# la radiocommande : coque moulée, poignées, deux manches sur cardan, interrupteurs, écran, antennes
	_radio = Node3D.new()
	_radio.position = Vector3(0, 0.275, -0.37)
	_radio.rotation.x = 0.5
	_torse.add_child(_radio)
	var coque := mat(Color(0.075, 0.08, 0.085), 0.5)
	_tube(_radio, [[Vector3(0, -0.026, 0), 0.085, 0.050], [Vector3(0, -0.020, 0), 0.105, 0.064], [Vector3(0, 0.014, 0), 0.108, 0.066], [Vector3(0, 0.022, 0), 0.098, 0.058]], coque, 24, 3.6)
	for s in [-1.0, 1.0]:
		_tube(_radio, [[Vector3(s * 0.092, -0.01, 0.03), 0.026, 0.03], [Vector3(s * 0.10, -0.02, 0.075), 0.024, 0.028], [Vector3(s * 0.10, -0.03, 0.105), 0.016, 0.02]], gomme, 12, 2.4, Vector3.RIGHT)       # poignées
		var cardan := TorusMesh.new()
		cardan.inner_radius = 0.016; cardan.outer_radius = 0.022; cardan.rings = 20; cardan.ring_segments = 6
		_p(_radio, cardan, Vector3(s * 0.055, 0.023, -0.005), acier)
		_p(_radio, boule(0.016, 0.7), Vector3(s * 0.055, 0.021, -0.005), gomme)
		_p(_radio, ModeleDrone.cyl(0.0035, 0.03, 0.0035, 8), Vector3(s * 0.055, 0.04, -0.005), acier)
		_p(_radio, ModeleDrone.cyl(0.0075, 0.008, 0.006, 12), Vector3(s * 0.055, 0.058, -0.005), acier)
		for k in 2:
			_p(_radio, ModeleDrone.cyl(0.003, 0.016, 0.003, 6), Vector3(s * (0.03 + k * 0.05), 0.03, -0.052), acier, Vector3(-0.4, 0, 0))
		_p(_radio, ModeleDrone.cyl(0.004, 0.13, 0.003, 8), Vector3(s * 0.05, 0.075, -0.085), sombre, Vector3(-0.55, 0, s * -0.25))
	_p(_radio, ModeleDrone.boite(0.05, 0.003, 0.03), Vector3(0, 0.0235, 0.03), mat(Color.BLACK, 0.2, 0.0, Color(0.2, 0.9, 0.7), 1.6))
	_p(_radio, ModeleDrone.boite(0.006, 0.003, 0.006), Vector3(0, 0.0235, -0.03), vert)
	# ------------------------------------------------ la tête
	_tete = Node3D.new()
	_tete.position = Vector3(0, 0.80, 0.0)
	_torse.add_child(_tete)
	# crâne et visage : front, pommettes, mâchoire, menton
	_tube(_tete, [[Vector3(0, -0.118, -0.012), 0.02, 0.022], [Vector3(0, -0.108, -0.014), 0.046, 0.050], [Vector3(0, -0.078, -0.008), 0.068, 0.078], [Vector3(0, -0.040, 0.0), 0.080, 0.094], [Vector3(0, 0.0, 0.004), 0.086, 0.102],
		[Vector3(0, 0.045, 0.008), 0.088, 0.104], [Vector3(0, 0.085, 0.012), 0.078, 0.094], [Vector3(0, 0.112, 0.014), 0.05, 0.062], [Vector3(0, 0.122, 0.014), 0.015, 0.02]], peau, 24)
	_tube(_tete, [[Vector3(0, -0.20, 0.012), 0.050, 0.052], [Vector3(0, -0.10, 0.008), 0.047, 0.05]], peau, 16)                                # le cou
	_tube(_tete, [[Vector3(0, 0.012, -0.094), 0.011, 0.008], [Vector3(0, -0.012, -0.108), 0.014, 0.012], [Vector3(0, -0.034, -0.116), 0.019, 0.014], [Vector3(0, -0.044, -0.104), 0.016, 0.008]], peau, 12)      # le nez
	_tube(_tete, [[Vector3(-0.026, -0.068, -0.090), 0.004, 0.006], [Vector3(0, -0.071, -0.097), 0.008, 0.007], [Vector3(0.026, -0.068, -0.090), 0.004, 0.006]], mat(Color(0.45, 0.25, 0.20), 0.5), 8, 2.0, Vector3.UP)      # la bouche
	for s in [-1.0, 1.0]:
		_tube(_tete, [[Vector3(s * 0.084, -0.035, 0.012), 0.006, 0.012], [Vector3(s * 0.096, -0.012, 0.018), 0.008, 0.022], [Vector3(s * 0.094, 0.014, 0.020), 0.006, 0.014]], peau, 10)     # les oreilles
	# barbe de trois jours
	_tube(_tete, [[Vector3(0, -0.119, -0.014), 0.022, 0.024], [Vector3(0, -0.106, -0.018), 0.049, 0.050], [Vector3(0, -0.078, -0.014), 0.0695, 0.075], [Vector3(0, -0.055, -0.012), 0.076, 0.080]], etoffe(Color(0.20, 0.15, 0.12), 1.0, 1.4, 20.0), 24)
	# bonnet de laine : revers roulé, pompon
	_tube(_tete, [[Vector3(0, 0.030, 0.008), 0.094, 0.110], [Vector3(0, 0.070, 0.012), 0.092, 0.107], [Vector3(0, 0.110, 0.018), 0.078, 0.092], [Vector3(0, 0.140, 0.024), 0.05, 0.06], [Vector3(0, 0.152, 0.026), 0.015, 0.02]], laine, 24)
	var revers := TorusMesh.new()
	revers.inner_radius = 0.082; revers.outer_radius = 0.116; revers.rings = 32; revers.ring_segments = 10
	_p(_tete, revers, Vector3(0, 0.040, 0.008), etoffe(Color(0.16, 0.21, 0.28), 1.0, 1.4, 14.0)).scale = Vector3(0.93, 1.5, 1.08)
	_p(_tete, boule(0.028), Vector3(0, 0.17, 0.03), etoffe(Color(0.55, 0.50, 0.42), 1.0, 1.5, 6.0))
	# la sangle du casque
	var sangle := TorusMesh.new()
	sangle.inner_radius = 0.094; sangle.outer_radius = 0.104; sangle.rings = 32; sangle.ring_segments = 6
	_p(_tete, sangle, Vector3(0, 0.0, 0.008), sombre).scale = Vector3(0.94, 2.6, 1.10)
	# le casque vidéo : coque arrondie, mousse, deux antennes, ventilation, voyant
	_casque = Node3D.new()
	_tete.add_child(_casque)
	_tube(_casque, [[Vector3(0, 0, 0.035), 0.090, 0.040], [Vector3(0, 0, 0.022), 0.094, 0.044], [Vector3(0, 0, -0.030), 0.090, 0.042], [Vector3(0, 0, -0.050), 0.080, 0.034], [Vector3(0, 0, -0.056), 0.06, 0.022]], mat(Color(0.82, 0.80, 0.74), 0.38), 24, 4.0, Vector3.RIGHT)
	_tube(_casque, [[Vector3(0, 0, 0.050), 0.086, 0.038], [Vector3(0, 0, 0.034), 0.092, 0.043]], gomme, 24, 4.0, Vector3.RIGHT)             # la mousse contre le visage
	_p(_casque, ModeleDrone.boite(0.11, 0.008, 0.004), Vector3(0, -0.012, -0.057), vert)
	for k in 5:
		_p(_casque, ModeleDrone.boite(0.012, 0.003, 0.03), Vector3(-0.04 + k * 0.02, 0.043, -0.01), sombre)
	for s in [-1.0, 1.0]:
		_p(_casque, ModeleDrone.cyl(0.004, 0.012, 0.005, 8), Vector3(s * 0.07, 0.048, 0.0), acier)
		_p(_casque, ModeleDrone.cyl(0.0035, 0.10, 0.0035, 8), Vector3(s * 0.082, 0.10, 0.0), sombre, Vector3(0, 0, s * -0.22))
		_p(_casque, ModeleDrone.cyl(0.011, 0.03, 0.011, 12), Vector3(s * 0.096, 0.16, 0.0), mat(Color(0.55, 0.12, 0.07), 0.5), Vector3(0, 0, s * -0.22))
	# le matériel du campement : des objets scannés (Poly Haven), posés autour de lui
	for o in [["Barrel_01", Vector3(1.5, 0, 1.6), 0.4, 1.0], ["old_tyre", Vector3(1.15, 0.08, 2.2), 1.2, 1.0], ["metal_toolbox", Vector3(-0.75, 0, 0.35), 0.5, 1.0], ["portable_generator", Vector3(1.6, 0, -0.5), -0.6, 1.0],
			["propane_tank", Vector3(2.2, 0, 0.1), 0.0, 1.0], ["ammo_box", Vector3(-0.45, 0, -0.75), 0.9, 1.6], ["plastic_crate_03", Vector3(0.95, 0, -0.9), 0.3, 1.0], ["tree_stump_01", Vector3(-1.9, 0, 0.6), 2.0, 0.8]]:
		var s := Scans.scene(o[0])
		if s:
			s.position = o[1]
			s.rotation.y = o[2]
			if o[0] == "old_tyre":
				s.rotation.x = PI / 2
			s.scale = Vector3.ONE * float(o[3])
			add_child(s)
	# on ne traverse pas le pilote
	var corps := StaticBody3D.new()
	var forme := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.45; cs.height = 1.5
	forme.shape = cs
	forme.position = Vector3(0, 0.75, 0)
	corps.add_child(forme)
	add_child(corps)
	_pose()

func _pose() -> void:
	var v := smoothstep(0.0, 1.0, visiere)
	_casque.position = Vector3(0, lerpf(0.088, 0.010, v), lerpf(-0.100, -0.142, v))
	_casque.rotation.x = lerpf(0.5, 0.0, v)

func _process(dt: float) -> void:
	_t += dt
	_pose()
	_torse.scale.y = 1.0 + 0.012 * sin(_t * 1.3)                  # il respire
	# la tête suit le drone, sans se dévisser le cou
	var lacet := 0.0
	var hausse := 0.0
	if regarde != Vector3.INF:
		var l := to_local(regarde) - Vector3(0, 1.3, 0)
		lacet = clampf(atan2(-l.x, -l.z), -1.1, 1.1)
		hausse = clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.3, 0.75)
	_tete.rotation.y = lerp_angle(_tete.rotation.y, lacet, 1.0 - exp(-3.0 * dt))
	_tete.rotation.x = lerpf(_tete.rotation.x, hausse + 0.16, 1.0 - exp(-3.0 * dt))
	# les pouces travaillent : la radiocommande tangue à peine
	_radio.rotation.z = 0.05 * sin(_t * 2.3) + 0.03 * sin(_t * 5.1)
	_radio.rotation.x = 0.5 + 0.04 * sin(_t * 1.7)
	_lampe.light_energy = 1.5 + 0.2 * sin(_t * 9.0) * sin(_t * 2.3)
	var cam := get_viewport().get_camera_3d()
	_lampe.visible = cam != null and cam.global_position.distance_squared_to(global_position) < 6400.0
