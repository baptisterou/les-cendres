extends SceneTree
## Relie les points de chaque course par un chemin volable (A* sur une grille, sphère de 45 cm),
## place les portes et mesure un temps de robot. godot --headless -s tools/chemins.gd -- sanatorium
const G := 0.6
var esp: PhysicsDirectSpaceState3D
var forme := SphereShape3D.new()
var cache := {}
var carte: Carte

func _initialize() -> void:
	carte = Carte.new()
	root.add_child(carte)
	var nom := OS.get_cmdline_user_args()[0]
	carte.charge(nom)
	forme.radius = 0.46
	await physics_frame
	await physics_frame
	esp = root.get_world_3d().direct_space_state
	var res := []
	for c in Donnees.C[nom].courses:
		var t0 := Time.get_ticks_msec()
		var ch := PackedVector3Array()
		var ok := true
		for i in c.points.size() - 1:
			var s := astar(Donnees.v(c.points[i]), Donnees.v(c.points[i + 1]))
			if s.is_empty():
				print("  ÉCHEC ", c.nom, " : ", c.points[i], " -> ", c.points[i + 1], "  libre ", libre(cell(Donnees.v(c.points[i]))), libre(cell(Donnees.v(c.points[i + 1]))))
				ok = false
				s = PackedVector3Array([Donnees.v(c.points[i]), Donnees.v(c.points[i + 1])])
			ch.append_array(s if i == 0 else s.slice(1))
		ch = tire(ch)
		ch = lisse(ch)
		var L := 0.0
		for i in ch.size() - 1:
			L += ch[i].distance_to(ch[i + 1])
		var po := portes(ch)
		res.append({"nom": c.nom, "evasion": c.get("evasion", false), "or": snappedf(L / 10.4 + 3.0, 0.5), "chemin": Array(ch).map(func(p): return [snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01)]), "portes": po})
		print("  ", c.nom, "  ", int(L), " m, ", po.size(), " portes, ", "ok" if ok else "INCOMPLET", ", ", Time.get_ticks_msec() - t0, " ms")
	FileAccess.open("res://assets/cartes/%s/parcours.json" % nom, FileAccess.WRITE).store_string(JSON.stringify(res))
	quit()

func cell(p: Vector3) -> Vector3i:
	return Vector3i((p / G).round())

func touche(p: Vector3, r: float) -> bool:
	forme.radius = r
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = forme
	q.transform.origin = p
	q.collision_mask = 1
	return not esp.intersect_shape(q, 1).is_empty()

func libre(c: Vector3i) -> bool:
	if not cache.has(c):
		cache[c] = not touche(Vector3(c) * G, 0.46)
	return cache[c]

func proche(c: Vector3i) -> Vector3i:
	for r in 5:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				for z in range(-r, r + 1):
					if libre(c + Vector3i(x, y, z)):
						return c + Vector3i(x, y, z)
	return c

func astar(a: Vector3, b: Vector3) -> PackedVector3Array:
	var d := proche(cell(a))
	var f := proche(cell(b))
	var g := {d: 0.0}
	var de := {}
	var tas := [[0.0, d]]
	var vus := {}
	var n := 0
	while not tas.is_empty() and n < 260000:
		var c: Vector3i = sors(tas)
		if vus.has(c):
			continue
		vus[c] = true
		n += 1
		if c == f:
			var r := PackedVector3Array([b if not touche(b, 0.46) else Vector3(f) * G])
			while de.has(c):
				c = de[c]
				r.append(Vector3(c) * G)
			r.reverse()
			return r
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					if x == 0 and y == 0 and z == 0:
						continue
					var v := c + Vector3i(x, y, z)
					if vus.has(v) or not libre(v):
						continue
					var co: float = g[c] + Vector3(x, y * 1.15, z).length()
					if co < g.get(v, 1e9):
						g[v] = co
						de[v] = c
						mets(tas, [co + Vector3(v - f).length() * 1.25, v])
	return PackedVector3Array()

func mets(t: Array, e: Array) -> void:
	t.append(e)
	var i := t.size() - 1
	while i > 0:
		var p := (i - 1) >> 1
		if t[p][0] <= t[i][0]:
			break
		var s = t[p]; t[p] = t[i]; t[i] = s
		i = p

func sors(t: Array) -> Vector3i:
	var r: Vector3i = t[0][1]
	var d = t.pop_back()
	if t.is_empty():
		return r
	t[0] = d
	var i := 0
	while true:
		var a := i * 2 + 1
		if a >= t.size():
			break
		if a + 1 < t.size() and t[a + 1][0] < t[a][0]:
			a += 1
		if t[i][0] <= t[a][0]:
			break
		var s = t[a]; t[a] = t[i]; t[i] = s
		i = a
	return r

func voit(a: Vector3, b: Vector3) -> bool:
	var L := a.distance_to(b)
	var n := int(L / 0.35) + 1
	for i in n + 1:
		if touche(a.lerp(b, float(i) / n), 0.50):
			return false
	return true

## Tend le fil : on saute les points inutiles.
func tire(ch: PackedVector3Array) -> PackedVector3Array:
	var r := PackedVector3Array([ch[0]])
	var i := 0
	while i < ch.size() - 1:
		var j := mini(ch.size() - 1, i + 45)
		while j > i + 1 and not voit(ch[i], ch[j]):
			j -= maxi(1, (j - i) / 6)
		r.append(ch[j])
		i = j
	return r

func lisse(ch: PackedVector3Array) -> PackedVector3Array:
	var p := PackedVector3Array()
	for i in ch.size() - 1:
		var n := maxi(1, int(ch[i].distance_to(ch[i + 1]) / 1.0))
		for k in n:
			p.append(ch[i].lerp(ch[i + 1], float(k) / n))
	p.append(ch[-1])
	for t in 14:
		var q := p.duplicate()
		for i in range(1, p.size() - 1):
			var m := (p[i - 1] + p[i + 1]) * 0.5
			var c := p[i].lerp(m, 0.6)
			if not touche(c, 0.50):
				q[i] = c
		p = q
	return p

func portes(ch: PackedVector3Array) -> Array:
	var r := []
	var acc := 0.0
	for i in range(1, ch.size()):
		acc += ch[i].distance_to(ch[i - 1])
		var fin := i == ch.size() - 1
		if acc > 17.0 or fin:
			var d := (ch[mini(ch.size() - 1, i + 1)] - ch[maxi(0, i - 2)]).normalized()
			var t := 0.7
			while t < 1.9 and not touche(ch[i], t + 0.15):
				t += 0.15
			r.append([snappedf(ch[i].x, 0.01), snappedf(ch[i].y, 0.01), snappedf(ch[i].z, 0.01), snappedf(d.x, 0.001), snappedf(d.y, 0.001), snappedf(d.z, 0.001), snappedf(t, 0.01), i])
			acc = 0.0
	return r
