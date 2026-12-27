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

func construis() -> void:
	var veste := mat(Color(0.40, 0.17, 0.06), 0.95)             # parka orange passé
	var sombre := mat(Color(0.07, 0.08, 0.09), 0.7)
	var toile := mat(Color(0.16, 0.19, 0.17))
	var peau := mat(Color(0.72, 0.52, 0.40), 0.6)
	var bois := mat(Color(0.34, 0.25, 0.16), 0.9)
	var acier := mat(Color(0.30, 0.32, 0.33), 0.45, 0.8)
	var vert := mat(Color.BLACK, 0.4, 0.0, Color(0.25, 1.0, 0.78), 3.0)
	# la caisse où il est assis, le sac, la gourde, le tapis de décollage
	_p(self, ModeleDrone.boite(0.62, 0.44, 0.46), Vector3(0, 0.22, 0.05), bois)
	_p(self, ModeleDrone.boite(0.64, 0.03, 0.48), Vector3(0, 0.45, 0.05), mat(Color(0.26, 0.19, 0.12)))
	_p(self, gel(0.19, 0.62), Vector3(0.62, 0.30, 0.22), toile, Vector3(0.18, 0.4, 0.08))
	_p(self, ModeleDrone.boite(0.26, 0.16, 0.10), Vector3(0.62, 0.30, 0.02), mat(Color(0.52, 0.26, 0.10)), Vector3(0.18, 0.4, 0.08))
	_p(self, ModeleDrone.cyl(0.045, 0.24), Vector3(-0.50, 0.12, 0.20), acier)
	_p(self, ModeleDrone.cyl(0.55, 0.025, 0.55, 28), Vector3(-0.2, 0.013, -1.9), mat(Color(0.10, 0.11, 0.12)))
	var cible := TorusMesh.new()
	cible.inner_radius = 0.36; cible.outer_radius = 0.40; cible.rings = 32; cible.ring_segments = 6
	_p(self, cible, Vector3(-0.2, 0.03, -1.9), mat(Color(0.95, 0.62, 0.18), 0.6))
	# l'abri : une bâche tendue sur deux piquets, un duvet roulé dessous
	var abri := Node3D.new()                              # sur le côté, pour ne rien cacher de la baie ni du pilote
	abri.position = Vector3(2.6, 0, 0.5)
	abri.rotation.y = 0.5
	add_child(abri)
	for s in [-1.0, 1.0]:
		_p(abri, ModeleDrone.cyl(0.02, 1.5), Vector3(s * 1.25, 0.75, 0.0), acier)
		var pan := _p(abri, ModeleDrone.boite(2.6, 0.02, 1.55), Vector3(0, 1.05, s * 0.62), toile, Vector3(s * -0.62, 0, 0))
		pan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	_p(abri, gel(0.13, 0.9), Vector3(0.3, 0.13, 0.15), mat(Color(0.20, 0.30, 0.42)), Vector3(0, 0.3, PI / 2))
	# la lanterne
	_p(self, ModeleDrone.cyl(0.07, 0.05), Vector3(-0.62, 0.025, -0.35), acier)
	_p(self, ModeleDrone.cyl(0.055, 0.16), Vector3(-0.62, 0.13, -0.35), mat(Color.BLACK, 0.3, 0.0, Color(1.0, 0.62, 0.25), 4.0))
	_p(self, ModeleDrone.cyl(0.075, 0.03), Vector3(-0.62, 0.225, -0.35), acier)
	_lampe = OmniLight3D.new()
	_lampe.position = Vector3(-0.62, 0.3, -0.35)
	_lampe.light_color = Color(1.0, 0.66, 0.32)
	_lampe.omni_range = 7.0
	_lampe.light_energy = 1.6
	_lampe.shadow_enabled = true
	add_child(_lampe)
	# les jambes : cuisses à l'horizontale, tibias vers le sol, grosses chaussures
	for s in [-1.0, 1.0]:
		var hanche := Vector3(s * 0.11, 0.54, 0.02)
		var genou := Vector3(s * 0.15, 0.53, -0.42)
		var cheville := Vector3(s * 0.17, 0.09, -0.50)
		_membre(self, hanche, genou, 0.085, sombre)
		_membre(self, genou, cheville, 0.068, sombre)
		_p(self, ModeleDrone.boite(0.11, 0.10, 0.27), cheville + Vector3(0, -0.04, -0.06), mat(Color(0.20, 0.13, 0.08)))
	# le buste, un peu penché en avant, capuche dans le dos
	_torse = Node3D.new()
	_torse.position = Vector3(0, 0.50, 0.05)
	_torse.rotation.x = -0.16
	add_child(_torse)
	_p(_torse, gel(0.20, 0.62), Vector3(0, 0.30, 0), veste).scale = Vector3(1.0, 1.0, 0.78)
	_p(_torse, boule(0.215, 0.62), Vector3(0, 0.07, 0.01), veste)
	_p(_torse, boule(0.15, 0.8), Vector3(0, 0.56, 0.12), veste)                      # la capuche
	_p(_torse, ModeleDrone.cyl(0.075, 0.09), Vector3(0, 0.62, 0), mat(Color(0.34, 0.33, 0.28), 0.95))      # écharpe
	_p(_torse, ModeleDrone.boite(0.012, 0.42, 0.01), Vector3(0, 0.33, -0.158), sombre)          # fermeture
	for s in [-1.0, 1.0]:
		_p(_torse, ModeleDrone.boite(0.12, 0.10, 0.02), Vector3(s * 0.10, 0.16, -0.150), mat(Color(0.33, 0.14, 0.05), 0.95))
	_p(_torse, ModeleDrone.boite(0.30, 0.34, 0.04), Vector3(0, 0.32, 0.165), mat(Color(0.33, 0.14, 0.05), 0.95))   # empiècement du dos
	# les bras : coudes au corps, avant-bras ramenés sur la radiocommande
	for s in [-1.0, 1.0]:
		var bras := Node3D.new()
		_torse.add_child(bras)
		_bras.append(bras)
		var epaule := Vector3(s * 0.235, 0.52, 0)
		var coude := Vector3(s * 0.27, 0.23, -0.06)
		var main := Vector3(s * 0.10, 0.26, -0.33)
		_membre(bras, epaule, coude, 0.068, veste)
		_membre(bras, coude, main, 0.058, veste)
		_p(bras, boule(0.05), main, peau)
	# la radiocommande : deux manches, une antenne, un voyant
	_radio = Node3D.new()
	_radio.position = Vector3(0, 0.27, -0.37)
	_radio.rotation.x = 0.5
	_torse.add_child(_radio)
	_p(_radio, ModeleDrone.boite(0.21, 0.045, 0.13), Vector3.ZERO, sombre)
	for s in [-1.0, 1.0]:
		_p(_radio, ModeleDrone.cyl(0.008, 0.035), Vector3(s * 0.055, 0.04, 0), acier)
		_p(_radio, boule(0.016), Vector3(s * 0.055, 0.06, 0), acier)
	_p(_radio, ModeleDrone.cyl(0.006, 0.16), Vector3(0.07, 0.07, -0.06), acier, Vector3(-0.5, 0, 0))
	_p(_radio, ModeleDrone.boite(0.05, 0.004, 0.012), Vector3(0, 0.025, 0.04), vert)
	# la tête : bonnet, casque vidéo à deux antennes, sangle
	_tete = Node3D.new()
	_tete.position = Vector3(0, 0.76, -0.01)
	_torse.add_child(_tete)
	_p(_tete, boule(0.108, 1.12), Vector3.ZERO, peau)
	_p(_tete, boule(0.114, 0.86), Vector3(0, 0.035, 0.012), mat(Color(0.20, 0.24, 0.30)))      # bonnet
	_p(_tete, ModeleDrone.boite(0.025, 0.03, 0.03), Vector3(0, -0.015, -0.108), peau)       # le nez
	_p(_tete, ModeleDrone.cyl(0.112, 0.028, 0.112, 20), Vector3(0, 0.012, 0), sombre)          # la sangle
	_casque = Node3D.new()
	_tete.add_child(_casque)
	_p(_casque, ModeleDrone.boite(0.185, 0.085, 0.085), Vector3.ZERO, mat(Color(0.14, 0.15, 0.16), 0.5))
	_p(_casque, ModeleDrone.boite(0.15, 0.012, 0.004), Vector3(0, 0.0, -0.044), vert)
	for s in [-1.0, 1.0]:
		_p(_casque, ModeleDrone.cyl(0.006, 0.11), Vector3(s * 0.075, 0.085, 0.0), sombre, Vector3(0, 0, s * -0.35))
		_p(_casque, boule(0.016), Vector3(s * 0.093, 0.137, 0.0), mat(Color(0.75, 0.20, 0.10)))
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
	_casque.position = Vector3(0, lerpf(0.085, 0.012, v), lerpf(-0.085, -0.118, v))
	_casque.rotation.x = lerpf(0.55, 0.0, v)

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
