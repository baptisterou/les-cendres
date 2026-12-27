class_name Habitants
extends Node3D
## La vie revient : assets/monde/habitants.bin dit où l'on croise quelqu'un (tools/monde/habitants.py).
## Seuls les plus proches de la caméra existent ; un tiers est là dès le début, les autres reviennent à mesure que l'histoire rétablit le monde.

const CASE := 256.0
const PORTEE := 210.0
const MAX := 26
var part := 1.0                    # part de l'histoire accomplie, 0..1
var _cases := {}
var _vivants := {}                 # indice -> Habitant
var _d: PackedFloat32Array
var _attente := 0.0
var drone: Node3D

func prepare(d: Node3D) -> void:
	drone = d
	part = clampf(float(Etat.d.chapitre) / maxf(1.0, Histoire.nb()), 0.0, 1.0)
	if not FileAccess.file_exists("res://assets/monde/habitants.bin"):
		return
	_d = FileAccess.get_file_as_bytes("res://assets/monde/habitants.bin").to_float32_array()
	for i in _d.size() / 7:
		var c := Vector2i(floori(_d[i * 7] / CASE), floori(_d[i * 7 + 2] / CASE))
		if not _cases.has(c):
			_cases[c] = PackedInt32Array()
		_cases[c].append(i)

func nombre() -> int:
	return _d.size() / 7

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _d.is_empty():
		return
	var p := cam.global_position
	_attente -= dt
	if _attente <= 0.0:
		_attente = 0.5
		_peuple(p)
	for i in _vivants:
		var h: Habitant = _vivants[i]
		if h.global_position.distance_squared_to(p) < 150.0 * 150.0:
			h.cible = drone.global_position
			h.anime(dt)

func _peuple(p: Vector3) -> void:
	var c0 := Vector2i(floori(p.x / CASE), floori(p.z / CASE))
	var pres: Array = []
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := c0 + Vector2i(dx, dz)
			if not _cases.has(c):
				continue
			for i: int in _cases[c]:
				if _d[i * 7 + 6] > 0.001 and _d[i * 7 + 6] > part:
					continue
				var d2 := Vector2(_d[i * 7] - p.x, _d[i * 7 + 2] - p.z).length_squared()
				if d2 < PORTEE * PORTEE:
					pres.append([d2, i])
	pres.sort()
	var garde := {}
	for k in mini(pres.size(), MAX):
		garde[pres[k][1]] = true
	for i in _vivants.keys():
		if not garde.has(i):
			_vivants[i].queue_free()
			_vivants.erase(i)
	for i: int in garde:
		if _vivants.has(i):
			continue
		var h := Habitant.new()
		h.genre = int(_d[i * 7 + 3])
		h.base = Vector3(_d[i * 7], 0, _d[i * 7 + 2])
		h.pose_y = _d[i * 7 + 1]
		h.cap = _d[i * 7 + 4]
		h.longueur = _d[i * 7 + 5]
		add_child(h)
		h.construis(i * 7919 + 13)
		_vivants[i] = h

## Pour les essais : la place du plus proche habitant d'un genre donné.
func plus_proche(p: Vector3, genre: int) -> Vector3:
	var mieux := Vector3.INF
	var dm := 1e18
	for i in nombre():
		if int(_d[i * 7 + 3]) == genre:
			var q := Vector3(_d[i * 7], 0, _d[i * 7 + 2])
			var d2 := Vector2(q.x - p.x, q.z - p.z).length_squared()
			if d2 < dm:
				dm = d2
				mieux = Vector3(q.x, _d[i * 7 + 1] if _d[i * 7 + 1] > -900.0 else Relief.hauteur(q.x, q.z), q.z)
	return mieux
