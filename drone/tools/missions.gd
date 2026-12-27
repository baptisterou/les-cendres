extends SceneTree
## Joue les 15 chapitres : le robot rejoint chaque étape en volant sur le réseau de chemins.
## godot --headless --fixed-fps 60 -s tools/missions.gd -- --essai [premier] [dernier]
var jeu: Principal
var fautes := 0

func _initialize() -> void:
	root.size = Vector2i(1600, 720)
	jeu = load("res://scenes/principal.tscn").instantiate()
	root.add_child(jeu)
	await process_frame
	while jeu.etat != Principal.TITRE or jeu.carte == null:
		await process_frame
	Carnet.d.vu["tuto"] = true
	jeu.robot = true
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--essai")
	for n in range(int(a[0]) if a.size() > 0 else 0, (int(a[1]) if a.size() > 1 else 14) + 1):
		await chapitre(n)
	print("%d faute(s)" % fautes)
	quit(fautes)

func chapitre(n: int) -> void:
	var c: Dictionary = Chapitres.L[n]
	var fini := [false]
	jeu.lance(c.carte, Partie.PISTE, n)
	while jeu.etat != Principal.VOL or jeu.carte_nom != c.carte or jeu.partie == null or jeu.partie.piste == null or not jeu.partie.lancee:
		await process_frame
	jeu.partie.finie.connect(func(_b): fini[0] = true)
	var pi := jeu.partie.piste
	var d := jeu.drone
	var i := -1
	var t := 0.0
	var reprises := 0
	var ch := PackedVector3Array()
	var but := Vector3.ZERO
	var k := 0
	var flip := 0.0
	while not fini[0]:
		await physics_frame
		if fini[0]:
			break
		t += 1.0 / 120
		var e := pi.e
		if pi.i != i:
			i = pi.i; t = 0.0; ch = PackedVector3Array()
		if "trace" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 120 == 0:
			print("  %s %.0f s %s v=%.1f %s k=%d/%d" % [e.t, t, d.global_position.snapped(Vector3.ONE * 0.1), d.velocity.length(), "" if ch.is_empty() else str(ch[mini(k, ch.size() - 1)].snapped(Vector3.ONE * 0.1)), k, ch.size()])
		if t > 60.0:
			print("ÉCHEC  chapitre %d étape %d (%s) : %s, drone %s" % [n + 1, i + 1, e.t, e.txt, d.global_position.snapped(Vector3.ONE)])
			fautes += 1
			return
		var vise := Vector3.INF
		match e.t:
			"suis": vise = pi._iris.global_position
			"fin": pass
			"photo": vise = d.global_position if d.global_position.distance_to(Chapitres.p(e)) < e.d and libre(d.global_position, Chapitres.p(e)) else Chapitres.p(e)
			"brise": vise = pi.partie.vitre_proche(d.global_position)
			_: vise = Chapitres.p(e)
		if e.t == "figure" and d.global_position.distance_to(vise) < e.r * 0.7 and t > flip:
			flip = t + 0.9 if t > 1.0 else 1.0
			if e.cle == "looping":
				d.cmd_va = Vector2(0, 1); d.cmd_vue = Vector2(0, 1); d.cmd_turbo = true
				flip = 0.0
				continue
			d.lance_figure(Vector2(1, 0) if e.cle != "looping" else Vector2(0, 1))
		if e.t == "figure" and e.cle == "looping" and d.global_position.distance_to(vise) < e.r:
			d.cmd_va = Vector2(0, 1); d.cmd_vue = Vector2(0, 1)
			continue
		d.cmd_turbo = e.t in ["vite", "fuis"] and vise.is_finite() and libre(d.global_position, vise)      # à fond seulement si la voie est libre
		if not vise.is_finite():
			d.cmd_va = Vector2.ZERO; d.cmd_vue = Vector2.ZERO
			continue
		var p := d.global_position
		var r := vise - p
		if e.t == "photo" and r.length() < 0.1:      # en place : on vise
			r = Chapitres.p(e) - p
			d.cmd_va = Vector2.ZERO
			vers(d, r)
			continue
		if not libre(p, vise):
			if ch.is_empty() or k >= ch.size() or int(t * 120) % 360 == 0:
				ch = route(p, vise); k = 0
			while k < ch.size() - 1 and (p.distance_to(ch[k]) < 1.6 or libre(p, ch[k + 1], 0.4)):
				k += 1
			if ch.is_empty():
				continue
			r = ch[k] - p
		vers(d, r)
		var al := cos(minf(PI, absf(wrapf(atan2(-r.x, -r.z) - d.cap, -PI, PI)) if Vector2(r.x, r.z).length() > 0.8 else 0.0))
		var veut := clampf(r.length() * 0.16, 0.22, 1.0) if e.t != "suis" else clampf((r.length() - 1.0) * 0.18, 0.0, 1.0)
		d.cmd_va = Vector2(clampf(r.dot(Basis(Vector3.UP, d.cap).x) * 0.5, -0.6, 0.6), clampf(al, 0.0, 1.0) * veut)
	print("ok     chapitre %d « %s » : %.0f s, %.0f m" % [n + 1, c.nom, jeu.partie.temps, jeu.partie.metres])
	jeu.quitte_vol()

func vers(d: Drone, r: Vector3) -> void:
	var dc := wrapf(atan2(-r.x, -r.z) - d.cap, -PI, PI) if Vector2(r.x, r.z).length() > 0.8 else 0.0
	d.cmd_vue = Vector2(clampf(-dc * 2.6, -1, 1), clampf((asin(clampf(r.normalized().y, -1, 1)) - d.tangage) * 3.0, -1, 1))

func libre(p: Vector3, q: Vector3, l := 0.3) -> bool:
	var esp := jeu.drone.get_world_3d().direct_space_state
	var f := (q - p).cross(Vector3.UP).normalized() * l
	for o in [Vector3.ZERO, f, -f, Vector3.UP * l, Vector3.DOWN * l]:
		if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(p + o * 0.5, q + o, 1)).is_empty():
			return false
	return true

## Plus court trajet dans le nuage des points de chemin de la carte. Le graphe est calculé une fois par carte.
var _g := AStar3D.new()
var _gn := ""
func route(p: Vector3, q: Vector3) -> PackedVector3Array:
	if _gn != jeu.carte_nom:
		_gn = jeu.carte_nom
		_g.clear()
		for c in Donnees.parcours(_gn):
			for i in range(0, c.chemin.size(), 3):
				_g.add_point(_g.get_point_count(), c.chemin[i])
				if i > 0:
					_g.connect_points(_g.get_point_count() - 2, _g.get_point_count() - 1)
		if _gn == "sanatorium":      # le clocher n'est sur aucun parcours : ses deux portes et son puits
			for v in [Vector3(-49.5, 1.8, -37.5), Vector3(-52.3, 1.7, -37.5), Vector3(-55.6, 2.4, -37.5), Vector3(-55.6, 9, -37.5), Vector3(-55.6, 16, -37.5)]:
				_g.add_point(_g.get_point_count(), v)
		for i in _g.get_point_count():
			for j in range(i + 1, _g.get_point_count()):
				if _g.get_point_position(i).distance_to(_g.get_point_position(j)) < 9.0 and libre(_g.get_point_position(i), _g.get_point_position(j), 0.3):
					_g.connect_points(i, j)
	var bouts := []
	for v in [p, q]:
		var m := 1e9
		var b := -1
		for i in _g.get_point_count():
			var l := _g.get_point_position(i).distance_to(v)
			if l < m and l < 45.0 and libre(v, _g.get_point_position(i)):
				m = l; b = i
		bouts.append(b if b >= 0 else _g.get_closest_point(v))
	var r := _g.get_point_path(bouts[0], bouts[1], true)
	r.append(q)
	return r
