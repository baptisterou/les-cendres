extends Node
## Essai : chaque lieu de l'histoire, des voix, des caisses et des courses est-il libre et accessible ? -- essai=lieux
var p: Partie
func libre(q: Vector3, r := 0.6) -> bool:
	return p.argos.libre(q, r)
func ouvert(q: Vector3) -> float:          # part des directions dégagées à 6 m
	var n := 0
	for i in 40:
		var y := 1.0 - 2.0 * (i + 0.5) / 40.0
		var a := i * 2.399963
		var d := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
		if p.combat.voit(q, q + d * 6.0): n += 1
	return n / 40.0
func juge(nom: String, q: Vector3, r := 0.6) -> void:
	var s := ""
	if not libre(q, r): s += " DANS UN MUR"
	if ouvert(q) < 0.12: s += " ENFERMÉ"
	if q.y < maxf(Relief.hauteur(q.x, q.z), 0.0) + 0.3 and Relief.masque(q.x, q.z).a > 0.5: s += " SOUS TERRE (%.1f)" % (q.y - Relief.hauteur(q.x, q.z))
	if s != "": print("! ", nom, " ", q.snapped(Vector3.ONE * 0.1), s)
func demarre(j: Jeu) -> void:
	p = j.partie
	Etat.essai = true
	Relief.charge()
	for i in 3: await get_tree().physics_frame
	for i in Histoire.nb():
		var m: Dictionary = Histoire.L[i]
		juge("%d départ" % i, Histoire.lieu(m.dep))
		for k in m.etapes.size():
			var e: Dictionary = m.etapes[k]
			var n := "%d.%d %s" % [i, k, e.t]
			if e.has("l") and e.t not in ["photo", "figure", "abats", "baleine"]:
				juge(n, Histoire.lieu(e.l))
			if e.has("de"):
				juge(n + " de", Histoire.lieu(e.de))
				if Histoire.lieu(e.de).distance_to(Histoire.lieu(e.l)) < 300:
					var a := Histoire.lieu(e.de); var b := Histoire.lieu(e.l)
					if not p.combat.voit(a, b - (b - a).normalized() * 1.5): print("! ", n, " CACHÉ")
			for q in e.get("pts", []): juge(n, Histoire.lieu(q))
			if e.t == "suis" and not e.has("rail"):
				var l: Array[Vector3] = []
				if e.has("rue"): l = Courses.rue(e.rue, e.h)
				for q in e.get("ch", []): l.append(Histoire.lieu(q))
				var c := Recit.lisse(l)
				var murs := 0; var ou := Vector3.ZERO
				for q in c.size():
					if not libre(c[q], 0.8): murs += 1; ou = c[q]
				if murs: print("! ", n, " chemin dans un mur sur ", murs, " m, vers ", ou.snapped(Vector3.ONE))
	for id in p.bornes: juge("borne " + id, p.bornes[id].centre(), 1.0)
	for q in p.mats:
		if p.mats[q].position == Vector3.ZERO: print("! mât absent ", q)
		juge("mât " + q, p.mats[q].oeil() + Vector3(4, 1, 0), 1.0)
	for e in p.decouvertes.echos: juge("écho %d" % e.i, e.p)
	for c in p.decouvertes.caisses: juge("caisse " + c, p.decouvertes.caisses[c].p)
	for i in p.courses.pistes.size():
		var l := p.courses.pistes[i]
		for k in l.size():
			juge("course %d porte %d" % [i, k], l[k], 1.2 if not Courses.L[i].has("grand") else 0.5)
			if k and not p.combat.voit(l[k - 1], l[k]): print("  course ", i, " : mur entre ", k - 1, " et ", k, " ", l[k].snapped(Vector3.ONE))
	for i in p.arene.naissances.size(): juge("naissance %d" % i, p.arene.naissances[i], 1.0)
	print("baleines ", p.decouvertes.baleines.size(), " éclats ", p.decouvertes.eclats.size())
	for b in p.decouvertes.baleines: 
		if b.has("n"): 
			var c := 0
			for x in [-0.42, 0.0, 0.42]:
				var o: Vector3 = b.mur + b.n * 1.0 + b.n.cross(Vector3.UP) * x * float(b.taille)
				var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, o - b.n * 1.6, 1))
				if not h.is_empty(): c += 1
			if c < 3: print("! baleine ", b.i, " déborde du mur ", c, " ", b.mur.snapped(Vector3.ONE))
	var mur := Baie.grand("sanatorium", 9.8, 13.6, 0)
	for y in [10.0, 12.0, 14.0, 16.0]:
		for x in range(-8, 9, 4):
			for z in range(-9, 10, 3):
				var o := Baie.grand("sanatorium", x, y, z)
				var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(o, mur + (mur - o).normalized() * 2, 1))
				if libre(o, 0.8) and not h.is_empty() and h.position.distance_to(mur) < 1.2: print("vue baleine ", x, " ", y, " ", z)
	print("TERMINE")
	get_tree().quit()
