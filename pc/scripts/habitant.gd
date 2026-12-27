class_name Habitant
extends Node3D
## Quelqu'un qui est resté, ou qui est revenu : un corps articulé, habillé au hasard de sa graine, qui marche, attend,
## s'assoit ou travaille la terre. Il lève la tête vers le drone quand il passe, et lui fait signe.
## Personne d'autre que nous ne pilote : les habitants n'ont pas de drone.

const VESTES := [Color(0.32, 0.20, 0.10), Color(0.12, 0.19, 0.30), Color(0.20, 0.26, 0.17), Color(0.36, 0.12, 0.10), Color(0.30, 0.30, 0.31), Color(0.42, 0.34, 0.20), Color(0.16, 0.24, 0.26), Color(0.46, 0.40, 0.36)]
const PANTALONS := [Color(0.07, 0.08, 0.10), Color(0.13, 0.15, 0.22), Color(0.20, 0.17, 0.12), Color(0.10, 0.12, 0.10), Color(0.25, 0.25, 0.26)]
const PEAUX := [Color(0.66, 0.46, 0.35), Color(0.56, 0.38, 0.28), Color(0.42, 0.27, 0.19), Color(0.30, 0.19, 0.13), Color(0.70, 0.52, 0.42)]
const CHEVEUX := [Color(0.05, 0.04, 0.035), Color(0.16, 0.10, 0.06), Color(0.32, 0.22, 0.12), Color(0.45, 0.44, 0.43), Color(0.62, 0.60, 0.57)]
static var _mats := {}
static var _formes := {}

var genre := 1                     # 0 marche, 1 debout, 2 assis, 3 au travail
var base := Vector3.ZERO
var cap := 0.0
var longueur := 0.0
var pose_y := -1000.0
var cible := Vector3.INF           # le drone, quand il est proche
var _al := RandomNumberGenerator.new()
var _bassin: Node3D
var _buste: Node3D
var _tete: Node3D
var _epaule: Array[Node3D] = []
var _coude: Array[Node3D] = []
var _hanche: Array[Node3D] = []
var _genou: Array[Node3D] = []
var _t := 0.0
var _s := 0.0                      # chemin parcouru
var _sens := 1.0
var _salut := 0.0
var _taille := 1.0

static func _mat(cle: String, c: Color, rug: float, grain: float, ech: float) -> Material:
	if not _mats.has(cle):
		_mats[cle] = Humain.etoffe(c, rug, grain, ech)
	return _mats[cle]

static func _gel(r: float, h: float) -> Mesh:
	var cle := "%.3f %.3f" % [r, h]
	if not _formes.has(cle):
		_formes[cle] = Humain.gel(r, h)
	return _formes[cle]

func _os(parent: Node3D, o: Vector3) -> Node3D:
	var n := Node3D.new()
	n.position = o
	parent.add_child(n)
	return n

func _chair(parent: Node3D, mesh: Mesh, o: Vector3, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.position = o
	i.material_override = m
	i.visibility_range_end = 260.0
	parent.add_child(i)
	return i

func construis(graine: int) -> void:
	_al.seed = graine
	var iv := _al.randi() % VESTES.size()
	var ip := _al.randi() % PANTALONS.size()
	var ik := _al.randi() % PEAUX.size()
	var ic := _al.randi() % CHEVEUX.size()
	var veste := _mat("v%d" % iv, VESTES[iv], 0.92, 0.5, 6.0)
	var pant := _mat("p%d" % ip, PANTALONS[ip], 0.9, 0.6, 8.0)
	var peau := _mat("k%d" % ik, PEAUX[ik], 0.6, 0.12, 3.0)
	var chev := _mat("c%d" % ic, CHEVEUX[ic], 0.85, 0.9, 14.0)
	var cuir := _mat("cuir", Color(0.10, 0.07, 0.05), 0.6, 0.8, 9.0)
	_taille = _al.randf_range(0.93, 1.06)
	var large := _al.randf_range(0.92, 1.12)
	_bassin = _os(self, Vector3(0, 0.93, 0))
	# jambes : cuisse, genou, mollet, chaussure
	for s in [-1.0, 1.0]:
		var h := _os(_bassin, Vector3(s * 0.095 * large, 0.0, 0))
		_chair(h, _gel(0.078 * large, 0.50), Vector3(0, -0.21, 0), pant)
		var g := _os(h, Vector3(0, -0.44, 0))
		_chair(g, _gel(0.062 * large, 0.50), Vector3(0, -0.21, 0), pant)
		var pied := _chair(g, _gel(0.052, 0.25), Vector3(0, -0.445, 0.055), cuir)
		pied.rotation.x = PI / 2
		_hanche.append(h)
		_genou.append(g)
	# bassin et buste
	_chair(_bassin, Humain.boule(0.165 * large, 0.75), Vector3(0, 0.02, 0), pant).scale = Vector3(1.0, 1.0, 0.72)
	_buste = _os(_bassin, Vector3(0, 0.06, 0))
	var cle := "buste%d" % int(large * 20.0)
	if not _formes.has(cle):
		_formes[cle] = Humain.peau_tendue([[Vector3(0, 0.0, 0), 0.165 * large, 0.115], [Vector3(0, 0.10, 0), 0.170 * large, 0.125], [Vector3(0, 0.30, 0.005), 0.185 * large, 0.130], [Vector3(0, 0.44, 0.0), 0.200 * large, 0.120], [Vector3(0, 0.52, -0.005), 0.150 * large, 0.095], [Vector3(0, 0.56, -0.005), 0.06, 0.055]], 18, 2.4)
	_chair(_buste, _formes[cle], Vector3.ZERO, veste)
	# bras : épaule, coude, main
	for s in [-1.0, 1.0]:
		var e := _os(_buste, Vector3(s * 0.215 * large, 0.46, 0))
		_chair(e, _gel(0.052 * large, 0.34), Vector3(0, -0.14, 0), veste)
		var c := _os(e, Vector3(0, -0.29, 0))
		_chair(c, _gel(0.044 * large, 0.30), Vector3(0, -0.12, 0), veste)
		_chair(c, Humain.boule(0.046, 1.15), Vector3(0, -0.285, 0), peau)
		_epaule.append(e)
		_coude.append(c)
	# cou, tête, cheveux ou couvre-chef
	_chair(_buste, _gel(0.05, 0.16), Vector3(0, 0.59, 0), peau)
	_tete = _os(_buste, Vector3(0, 0.66, 0))
	_chair(_tete, Humain.boule(0.105, 1.18), Vector3(0, 0.085, 0.008), peau)
	_chair(_tete, Humain.boule(0.018, 1.0), Vector3(0, 0.07, 0.108), peau)                 # le nez donne un visage de profil
	var coiffe := _al.randi() % 4
	if coiffe == 0:                                                                           # bonnet
		_chair(_tete, Humain.boule(0.112, 0.95), Vector3(0, 0.125, -0.004), _mat("b%d" % iv, VESTES[(iv + 3) % VESTES.size()], 1.0, 1.2, 14.0))
	elif coiffe == 1:                                                                         # chapeau de paille
		var paille := _mat("paille", Color(0.62, 0.52, 0.30), 0.9, 0.9, 16.0)
		_chair(_tete, ModeleDrone.cyl(0.24, 0.012, 0.24, 20), Vector3(0, 0.165, 0), paille)
		_chair(_tete, Humain.boule(0.108, 0.8), Vector3(0, 0.16, 0), paille)
	else:
		_chair(_tete, Humain.boule(0.110, 1.05), Vector3(0, 0.112, -0.022), chev)
		if coiffe == 3:                                                                       # cheveux longs
			_chair(_tete, Humain.boule(0.105, 1.6), Vector3(0, 0.03, -0.05), chev)
	if genre == 2:                                                                            # de quoi s'asseoir
		_chair(self, ModeleDrone.boite(0.46, 0.44, 0.40), Vector3(0, 0.22, -0.05), _mat("caisse", Color(0.30, 0.22, 0.14), 0.85, 0.7, 2.0)).visibility_range_end = 200.0
	scale = Vector3.ONE * _taille
	_t = _al.randf() * 20.0
	_s = _al.randf() * maxf(longueur, 0.0)
	rotation.y = cap
	_place(base)
	anime(0.0)

func _place(p: Vector3) -> void:
	position = Vector3(p.x, pose_y if pose_y > -900.0 else Relief.hauteur(p.x, p.z), p.z)

## dt : le temps écoulé. Appelé seulement quand on le voit de près.
func anime(dt: float) -> void:
	_t += dt
	var vers_drone := 0.0
	var lacet := 0.0
	var leve := 0.0
	if cible != Vector3.INF:
		var d := cible - (global_position + Vector3(0, 1.6, 0))
		var loin := d.length()
		if loin < 45.0:
			vers_drone = smoothstep(45.0, 25.0, loin)
			lacet = clampf(wrapf(atan2(d.x, d.z) - rotation.y, -PI, PI), -1.1, 1.1)
			leve = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.3, 1.0)
	_salut = move_toward(_salut, 1.0 if vers_drone > 0.5 and genre != 0 else 0.0, dt * 2.0)
	_tete.rotation = Vector3(-leve * vers_drone, lacet * vers_drone, 0)
	match genre:
		0:
			var v := 1.25
			_s += _sens * v * dt
			if _s > longueur or _s < 0.0:
				_sens = -_sens
				_s = clampf(_s, 0.0, longueur)
			var dir := Vector3(sin(cap), 0, cos(cap))
			_place(base + dir * (_s - longueur * 0.5))
			rotation.y = lerp_angle(rotation.y, cap if _sens > 0.0 else cap + PI, minf(1.0, dt * 4.0))
			var ph := _s * 4.2
			for i in 2:
				var a := sin(ph + i * PI)
				_hanche[i].rotation.x = -a * 0.52
				_genou[i].rotation.x = maxf(0.0, cos(ph + i * PI)) * 0.85 + 0.06
				_epaule[1 - i].rotation = Vector3(-a * 0.42, 0, (0.07 if i == 0 else -0.07))
				_coude[1 - i].rotation.x = -0.25 - maxf(0.0, a) * 0.3
			_bassin.position.y = 0.93 - absf(sin(ph)) * 0.025
			_buste.rotation = Vector3(0.05, sin(ph) * 0.06, 0)
		1:
			var r := sin(_t * 0.6) * 0.03
			_buste.rotation = Vector3(0.02 + sin(_t * 0.9) * 0.012, r, sin(_t * 0.45) * 0.015)
			_hanche[0].rotation = Vector3(0.03, 0, -0.04)
			_hanche[1].rotation = Vector3(-0.05, 0, 0.04)
			_epaule[0].rotation = Vector3(0.05, 0, -0.08)
			_coude[0].rotation.x = -0.15
			_bras_salut(1)
		2:
			_bassin.position.y = 0.52
			for i in 2:
				_hanche[i].rotation = Vector3(-1.45, 0, (-0.10 if i == 0 else 0.10))
				_genou[i].rotation.x = 1.45
			_buste.rotation = Vector3(0.12 + sin(_t * 0.8) * 0.012, 0, 0)
			_epaule[0].rotation = Vector3(-0.55, 0, -0.05)
			_coude[0].rotation.x = -0.9
			_bras_salut(1, Vector3(-0.55, 0, 0.05), -0.9)
		3:
			var g := sin(_t * 1.7)
			_bassin.position.y = 0.84
			_buste.rotation = Vector3(0.95 + g * 0.08, sin(_t * 0.85) * 0.1, 0)
			for i in 2:
				_hanche[i].rotation = Vector3(-0.35, 0, (-0.12 if i == 0 else 0.12))
				_genou[i].rotation.x = 0.5
				_epaule[i].rotation = Vector3(-1.2 - g * 0.25 * (1.0 if i == 0 else -1.0), 0, 0) if i == 0 or _salut < 0.01 else _epaule[i].rotation
				_coude[i].rotation.x = -0.4
			if _salut > 0.01:
				_buste.rotation.x = lerpf(_buste.rotation.x, 0.1, _salut)
				_bras_salut(1)

## Le bras qui salue : levé haut, l'avant-bras balance.
func _bras_salut(i: int, repos := Vector3(-0.03, 0, 0.08), coude := -0.15) -> void:
	var haut := Vector3(0.0, 0.0, 2.75)
	_epaule[i].rotation = repos.lerp(haut, _salut)
	_coude[i].rotation = Vector3(lerpf(coude, 0.0, _salut), 0, _salut * (0.35 + sin(_t * 7.0) * 0.35))
