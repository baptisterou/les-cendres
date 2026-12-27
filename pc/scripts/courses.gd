class_name Courses
extends Node3D
## Courses libres : un anneau de départ dans le monde, des portes, un chrono, trois médailles.

const L := [
	{"nom": "L'exode", "route": ["autoroute", 78, 230, 12, 5.0], "r": 6.0},
	{"nom": "Plage de nuit", "route": ["cote_ouest", 2, 62, 6, 5.0], "r": 5.0},
	{"nom": "Le serpent", "route": ["observatoire", 124, 6, 4, 8.0], "r": 6.0},
	{"nom": "Hors service", "route": ["rail", 90, 180, 8, 7.0], "r": 5.0},
	{"nom": "La montée de Saint-Loup", "route": ["saint_loup", 6, 58, 4, 9.0], "r": 6.0},
	{"nom": "Le chemin du barrage", "route": ["barrage", 4, 78, 4, 9.0], "r": 6.0},
	{"nom": "Le grand huit", "rail": true, "r": 3.2},
	{"nom": "Les boulevards", "ville": [[5, 0], [5, 4], [3, 4], [3, 8], [6, 8], [6, 12], [2, 12], [2, 7], [0, 7], [0, 1]], "r": 5.0},
	{"nom": "Le labyrinthe", "pts": [["s", 60, 940, 8], ["s", 60, 1020, 6], ["s", 60, 1100, 6], ["m", "portique", 0, 0, 14, 0], ["m", "portique", 1, 0, 14, 0], ["m", "portique", 2, 0, 14, 0], ["s", 60, 1360, 7], ["m", "ponton", 2, 0, 6, 0], ["s", -160, 1420, 9], ["m", "cargo", 0, 0, 40, 0], ["s", 60, 1040, 9]], "r": 5.0},
	{"nom": "Visite du matin", "grand": ["sanatorium", [[0, 3.2, 62], [0, 2.6, 9], [0, 9.8, 2], [0, 14.4, 5], [16, 14.2, 0], [38, 14.2, 0], [52, 14.5, 1.5], [52, 27.5, 1.5], [34, 28.5, 2], [9, 28.5, -3], [11.6, 26.5, -4.6], [12, 26.4, -7.2], [12, 14.0, -7.2], [12, 9.7, -7.2], [12, 9.6, -4], [6, 9.8, 0], [0, 12, -12], [0, 5, -26], [0, 3, -50]]], "r": 1.7},
	{"nom": "Pleine puissance", "grand": ["centrale", [[-12, 4, 60], [-12, 3, 19], [-12, 3, 12], [0, 4, 2], [0, 14, 4], [21, 16, 6], [38, 15, 0], [60, 17, 8], [74, 16, 0], [40, 24, -10], [-30, 26, 8], [-70, 18, 6], [-72, 12, 0], [-90, 11, 0], [-104, 10.5, 3], [-110, 14, 24], [-60, 22, 40], [0, 34, 34], [36, 38, 12]]], "r": 1.8},
	{"nom": "Dernier métro", "grand": ["mirage", [[0, 4, 66], [0, 3, 30], [0, 6, 2], [0, -3, 0], [0, -10, 0], [0, -18, 0], [14, -20.5, 0], [60, -20.8, 0], [100, -20.8, 0], [130, -20.8, 0], [130, -12, 0], [130, 4, 0], [118, 10, -10], [98, 14, -26], [88, 30, -26], [88, 44, -26], [88, 56, -26]]], "r": 1.7},
	{"nom": "Le tour du phare", "pts": [["s", -1700, 1300, 12], ["o", -1560, 6, 1360], ["o", -1500, 5, 1180], ["o", -1600, 8, 1040], ["o", -1780, 5, 1020], ["o", -1920, 6, 1140], ["o", -1920, 10, 1320], ["m", "phare", 0, 0, 52, 0]], "r": 6.0},
	{"nom": "Les géantes", "pts": [["m", "eolienne", 5, 0, 30, -26], ["m", "eolienne", 4, 0, 30, -26], ["m", "eolienne", 0, 0, 30, -26], ["m", "eolienne", 1, 0, 30, -26], ["m", "eolienne", 2, 0, 30, -26], ["m", "eolienne", 3, 0, 30, -26], ["s", -1780, -2160, 14]], "r": 6.0},
]

const RAYONS := [880, 985, 1085, 1190, 1300, 1405, 1515, 1625, 1740]
const ANGLES := [-86, -80.5, -75, -69.5, -63.5, -58, -52.5, -46.5, -41, -35.5, -30, -24, -18.5, -13, -7.5, -2]

## Temps d'or, en secondes : un peu mieux que le pilote automatique de tools/epreuve.gd.
const OR: Array[float] = [78.0, 35.0, 84.0, 57.0, 33.0, 66.0, 28.0, 172.0, 52.0, 34.0, 39.0, 36.0, 48.0, 36.0]
var jeu: Partie
var pistes: Array[PackedVector3Array] = []
var temps_or: Array[float] = []
var departs: Array[Marque] = []
var en_cours := -1
var porte := 0
var t := 0.0
var _portes: Array[Marque] = []
var _avant := Vector3.ZERO
static var routes := {}
signal commencee(i: int)
signal finie(i: int, t: float, medaille: int, record: bool)
signal porte_passee(n: int, nb: int)

static func polaire(r: float, deg: float) -> Vector2:
	var a := deg_to_rad(deg)
	return Vector2(-900.0 + r * cos(a), 900.0 + r * sin(a))

## Un trajet par les rues : croisements [rayon, angle], arcs découpés pour rester sur la chaussée.
static func rue(l: Array, h: float) -> Array[Vector3]:
	var o: Array[Vector3] = []
	for k in l.size():
		var r: float = RAYONS[l[k][0]]
		var a: float = ANGLES[int(l[k][1])]
		if k > 0 and l[k][0] == l[k - 1][0]:
			var a0: float = ANGLES[int(l[k - 1][1])]
			var n := maxi(1, int(absf(a - a0) / 1.8))
			for i in range(1, n):
				var q := polaire(r, lerpf(a0, a, float(i) / n))
				o.append(Baie.sol(q.x, q.y, h))
		elif k > 0:
			var q := polaire((r + float(RAYONS[l[k - 1][0]])) * 0.5, a)
			o.append(Baie.sol(q.x, q.y, h))
		var p := polaire(r, a)
		o.append(Baie.sol(p.x, p.y, h))
	return o

static func points(c: Dictionary) -> PackedVector3Array:
	var o := PackedVector3Array()
	if c.has("route"):
		if routes.is_empty():
			routes = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/routes.json"))
		var r: Array = routes[c.route[0]]
		var i: int = c.route[1]
		var pas: int = c.route[3] * (1 if c.route[2] > i else -1)
		while (i < c.route[2]) == (pas > 0):
			if i >= 0 and i < r.size():
				o.append(Vector3(r[i][0], r[i][1] + c.route[4], r[i][2]))
			i += pas
	elif c.has("rail"):
		var l: Array = Baie.peuple.module("montagnes_russes").infos.reperes.rail
		var tr: Transform3D = Baie.peuple.poses.montagnes_russes[0]
		for k in range(0, l.size(), 6):
			o.append(tr * Vector3(l[k].p[0], l[k].p[1] + 2.2, l[k].p[2]))
	elif c.has("ville"):
		var l := rue(c.ville, 7.0)
		var der := Vector3.INF
		for i in l.size():              # une porte tous les cent mètres, et à chaque virage
			var virage := i == 0 or i == l.size() - 1 or (l[i] - l[i - 1]).angle_to(l[i + 1] - l[i]) > 0.5
			if virage or l[i].distance_to(der) > 60.0:
				o.append(l[i])
				der = l[i]
	elif c.has("grand"):
		for q in c.grand[1]:
			o.append(Baie.grand(c.grand[0], q[0], q[1], q[2]))
	else:
		for l in c.pts:
			o.append(Histoire.lieu(l))
	return o

func prepare(j: Partie) -> void:
	jeu = j
	for i in L.size():
		var p := points(L[i])
		pistes.append(p)
		var lg := 0.0
		for k in range(1, p.size()):
			lg += p[k].distance_to(p[k - 1])
		temps_or.append(OR[i])
		var m := Marque.new()
		add_child(m)
		m.pose(p[0], maxf(2.2, L[i].r * 0.8), Color(0.55, 0.75, 1.0), false, p[1] - p[0])
		departs.append(m)

func proche(p: Vector3) -> int:
	for i in departs.size():
		if departs[i].global_position.distance_to(p) < 9.0:
			return i
	return -1

static func medaille(i: int, v: float, o: float) -> int:
	return 0 if v < 0 else 3 if v <= o else 2 if v <= o * 1.25 else 1

func commence(i: int) -> void:
	arrete()
	en_cours = i
	porte = 1
	t = -0.001
	var p := pistes[i]
	var d := p[1] - p[0]
	jeu.drone.place(p[0], atan2(-d.x, -d.z))
	jeu.drone.batterie = jeu.drone.autonomie
	_avant = p[0]
	for m in departs:
		m.visible = false
	_pose_portes()
	commencee.emit(i)

func _pose_portes() -> void:
	for m in _portes:
		m.queue_free()
	_portes.clear()
	var p := pistes[en_cours]
	for k in 2:
		if porte + k < p.size():
			var m := Marque.new()
			add_child(m)
			var suiv := p[mini(porte + k + 1, p.size() - 1)]
			var d := (suiv - p[porte + k - 1])
			m.pose(p[porte + k], L[en_cours].r, Color(0.3, 1.0, 0.8) if k == 0 else Color(0.25, 0.45, 0.5), k == 0 and not L[en_cours].has("grand"), d)
			_portes.append(m)

func cible() -> Vector3:
	return pistes[en_cours][porte] if en_cours >= 0 else Vector3.INF

func arrete() -> void:
	en_cours = -1
	for m in _portes:
		m.queue_free()
	_portes.clear()
	for m in departs:
		m.visible = true

func revenu() -> void:         # après un choc on repart de la dernière porte
	var p := pistes[en_cours]
	var a := p[porte - 1]
	var d := p[porte] - a
	jeu.drone.place(a, atan2(-d.x, -d.z))
	_avant = a

func _physics_process(dt: float) -> void:
	if en_cours < 0 or jeu.drone.fige:
		return
	t += dt
	var p := jeu.drone.global_position
	jeu.drone.batterie = maxf(jeu.drone.batterie, 30.0)
	var c := cible()
	var q := Geometry3D.get_closest_point_to_segment(c, _avant, p)
	_avant = p
	if q.distance_to(c) < float(L[en_cours].r) + 0.4:
		porte += 1
		porte_passee.emit(porte - 1, pistes[en_cours].size() - 1)
		jeu.sons.joue("porte", 0.7, 0.9 + 0.3 * float(porte) / pistes[en_cours].size())
		if porte >= pistes[en_cours].size():
			var i := en_cours
			var tt := t
			arrete()
			var rec := Etat.record("course%d" % i, tt)
			finie.emit(i, tt, medaille(i, tt, temps_or[i]), rec)
		else:
			_pose_portes()
