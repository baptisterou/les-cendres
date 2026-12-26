extends SceneTree
## Vol réel dans le jeu : montée à la verticale, loopings tenus, demi-tour lâché, stationnaire, flips.
## godot --headless --fixed-fps 60 -s tools/boucles.gd -- --essai
var jeu: Principal
var fautes := 0

func ok(t: String, v: bool, d := "") -> void:
	print("%s  %s  %s" % ["ok   " if v else "ÉCHEC", t, d])
	fautes += int(not v)

func vole(s: float, va: Vector2, vue: Vector2, f := Callable()) -> void:
	for i in int(s * 120):
		jeu.drone.cmd_va = va
		jeu.drone.cmd_vue = vue
		await physics_frame
		if f.is_valid():
			f.call()

func remets(y := 55.0) -> void:
	jeu.drone.place(Vector3(0, y, 62), 0.0)
	jeu.drone.invincible = 9.0
	jeu.figures.remise()
	await vole(0.3, Vector2.ZERO, Vector2.ZERO)

func _initialize() -> void:
	root.size = Vector2i(1600, 720)
	jeu = load("res://scenes/principal.tscn").instantiate()
	root.add_child(jeu)
	await process_frame
	while jeu.etat != Principal.TITRE or jeu.carte == null:
		await process_frame
	Carnet.d.vu["tuto"] = true
	jeu.robot = true
	for nom in Drone.MODELES:
		Carnet.d.drone = nom
		jeu.lance("sanatorium", Partie.BALADE)
		while jeu.partie == null or not jeu.partie.lancee:
			await process_frame
		print("— ", nom)
		var d := jeu.drone
		await remets()
		var p := d.global_position
		await vole(2.0, Vector2.ZERO, Vector2.ZERO)
		ok("stationnaire", d.global_position.distance_to(p) < 1.0, "%.2f m de dérive" % d.global_position.distance_to(p))
		var t := [0.0, 0.0]
		await vole(1.5, Vector2(0, 1), Vector2.ZERO, func():
			t[0] += 1.0 / 120
			if t[1] == 0.0 and d.velocity.length() > d.spec.vmax * 0.8: t[1] = t[0])
		ok("départ franc", t[1] > 0.0 and t[1] < 0.8, "80 %% de la vitesse en %.2f s ; %.1f m/s" % [t[1], d.velocity.length()])
		await vole(1.0, Vector2.ZERO, Vector2.ZERO)
		ok("il s'arrête quand on lâche", d.velocity.length() < 1.5, "%.1f m/s" % d.velocity.length())
		await vole(1.0, Vector2(1, 0), Vector2.ZERO)
		ok("pas de côté", d.velocity.dot(Basis(Vector3.UP, d.cap).x) > d.spec.vmax * 0.55, "%.1f m/s" % d.velocity.length())
		await remets()
		var mini_ := [1.0]
		await vole(6.0, Vector2(0, 1), Vector2(0, 1), func(): mini_[0] = minf(mini_[0], d.quad.haut().y))
		var n: int = jeu.figures.bilan.get("looping", 0)
		ok("manche tenu vers le haut : loopings enchaînés", n >= 2 and mini_[0] < -0.8, "%d loopings, dos du drone %.2f, y %.1f" % [n, mini_[0], d.global_position.y])
		await remets(80.0)
		await vole(6.0, Vector2(0, 1), Vector2(0, -1))
		n = jeu.figures.bilan.get("looping", 0)
		ok("vers le bas aussi", n >= 2, "%d loopings, y %.1f" % [n, d.global_position.y])
		await remets(40.0)
		while absf(d.tangage) < 2.7:
			await vole(0.02, Vector2(0, 1), Vector2(0, 1))
		await vole(1.6, Vector2(0, 1), Vector2.ZERO)
		ok("lâché sur le dos : il se remet à l'endroit", d.quad.haut().y > 0.2 and absf(d.tangage) < 1.2 and d._demi == 0.0 and jeu.figures.bilan.has("immelmann"), "tangage %.2f" % d.tangage)
		for s in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
			await remets(40.0)
			await vole(1.0, Vector2(0, 1), Vector2.ZERO)
			var y := d.global_position.y
			var tour := [0.0, d.quad.corps]
			d.lance_figure(s)
			await vole(0.8, Vector2(0, 1), Vector2.ZERO, func():
				tour[0] += (tour[1] as Quaternion).angle_to(d.quad.corps)
				tour[1] = d.quad.corps)
			ok("figure %s : un vrai tour" % s, tour[0] > 5.4 and d.global_position.y - y > -1.2, "%.0f°, altitude %+.2f m" % [rad_to_deg(tour[0]), d.global_position.y - y])
	print("%d faute(s)" % fautes)
	quit(fautes)
