extends SceneTree
## Joue tout seul : godot -s tools/essai.gd -- --essai carte genre course durée dossier [captures/s] [poursuite] [hud=0]
const FAUX := {"genre": 0, "score": 123450, "temps": 150.0, "combo": 45200, "chaine": 23, "figures": 61, "gagne": true, "neufs": [{"id": "s1", "type": "score", "v": 25000}], "passages": ["La Cage"], "record": true, "medaille": 0, "xp": {"gain": 412, "avant": 7, "apres": 8, "contrats": [{"cle": "km", "n": 4, "xp": 120}]}, "defis": 3, "ancien": 0,
	"liste": [["Tonneau droit", 12], ["Flip avant", 9], ["Piqué", 6], ["Frôlement", 5], ["Orbite", 4], ["Chas d'aiguille", 2]]}
var jeu: Principal
var a: Array
var t := 0.0
var k := 0
var n := 0
var fini := {}
var chocs := 0
var crashs := 0
var colle := 0
var aides := 0

func _initialize() -> void:
	a = Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--essai")
	jeu = load("res://scenes/principal.tscn").instantiate()
	root.add_child(jeu)
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1600, 720)
	suite()

func suite() -> void:
	await process_frame
	while jeu.etat != Principal.TITRE or jeu.carte == null:
		await process_frame
	if "ecrans" in a:
		await ecrans()
		return
	Carnet.d.vu["tuto"] = true
	if "poursuite" in a:
		Carnet.d.reglages.vue = 1
	for x in ["luciole", "frelon", "moustique"]:
		if x in a:
			Carnet.d.drone = x
	jeu.lance(a[0], int(a[1]), int(a[2]))
	while jeu.etat != Principal.VOL:
		await process_frame
	jeu.robot = true
	RenderingServer.render_loop_enabled = false
	jeu.partie.finie.connect(func(b): fini = b)
	jeu.drone.choc.connect(func(_f): chocs += 1)
	jeu.drone.ecrase.connect(func(): crashs += 1; print("  crash en ", jeu.drone.global_position, " t=", snappedf(jeu.partie.temps, 0.1)))
	var ch: PackedVector3Array = Donnees.parcours(a[0])[int(a[2])].chemin
	var duree := float(a[3])
	var cadence := float(a[5]) if a.size() > 5 else 0.0
	var prochain := 0.0
	var flip := 4.0
	var mieux := 0
	var stagne := 0.0
	var recul := -1
	var recul_t := 0.0
	while fini.is_empty() and jeu.partie.temps < duree:
		await physics_frame
		var d := jeu.drone
		if not jeu.partie.lancee:
			continue
		# suit le chemin : le point le plus proche, puis vise en avant
		var p := d.global_position
		if "trace" in a and Engine.get_physics_frames() % 120 == 0:
			print("%.1f %s k=%d v=%.1f" % [jeu.partie.temps, p.snapped(Vector3.ONE * 0.1), k, d.velocity.length()])
		var m := 1e9
		for i in range(maxi(0, k - 12), mini(ch.size(), k + 22)):
			var q := ch[i].distance_squared_to(p)
			if q < m and absi(i - k) > 1 and not libre(d.get_world_3d().direct_space_state, p, ch[i]):
				continue
			if q < m:
				m = q
				n = i
		k = n
		if k >= ch.size() - 3 and int(a[1]) != Partie.COURSE:
			ch.reverse()
			k = 0
			mieux = 0
		if k > mieux:
			mieux = k; stagne = 0.0
		stagne += 1.0 / 120.0
		if stagne > 3.0 and recul < 0:      # il a raté l'ouverture : il revient au point visible le plus en arrière
			stagne = 0.0
			for i in range(maxi(0, k - 25), k + 1):
				if libre(d.get_world_3d().direct_space_state, p, ch[i]):
					recul = i; recul_t = 0.0
					break
			if recul < 0:
				recul = maxi(0, k - 5); recul_t = 0.0
		if recul >= 0:
			recul_t += 1.0 / 120.0
			k = recul
			if p.distance_to(ch[recul]) < 0.6 or recul_t > 4.0:
				recul = -1
				mieux = k; stagne = 0.0
		var av := 3 + int(d.velocity.length() * 0.22)
		var sens := 1
		var bout := ch.size() - 1
		if int(a[1]) == Partie.COURSE and jeu.partie.porte < jeu.partie.portes.size():
			var g: int = jeu.partie.portes[jeu.partie.porte].i   # une porte manquée : on y retourne
			if k > g + 2 and jeu.partie.porte == jeu.partie.portes.size() - 1:
				sens = -1
				bout = maxi(0, g - 2)
		var esp := d.get_world_3d().direct_space_state
		while av > 1 and not libre(esp, p, ch[clampi(k + av * sens, 0, ch.size() - 1)]):
			av -= 1
		var but := ch[mini(bout, k + av) if sens > 0 else maxi(bout, k - av)]
		if recul >= 0:
			but = ch[recul]
		var r := but - p
		var cap := atan2(-r.x, -r.z)
		var tg := asin(clampf(r.normalized().y, -1, 1))
		var plat := Vector2(r.x, r.z).length()
		var dc := wrapf(cap - d.cap, -PI, PI) if plat > 0.8 else 0.0
		d.cmd_vue = Vector2(clampf(-dc * 2.6, -1, 1), clampf((tg - d.tangage) * 3.0, -1, 1))
		var align := cos(minf(absf(dc) + absf(tg - d.tangage), PI))
		var loin := ch[mini(ch.size() - 1, k + av + 7)]
		var droit := (loin - but).normalized().dot(r.normalized())
		d.cmd_va = Vector2(0, clampf(align * (0.25 + 0.75 * droit), 0.12, 1.0))
		if absf(tg) > 0.9:      # dans un puits, on se recentre en crabe
			d.cmd_va.x = clampf(r.dot(Basis(Vector3.UP, d.cap).x) * 0.8, -0.6, 0.6)
		if recul >= 0 or sens < 0 or d.velocity.length() < 2.5:   # coincé : on se dégage en crabe
			var bs := Basis(Vector3.UP, d.cap)
			d.cmd_va = Vector2(clampf(r.normalized().dot(bs.x) * 1.4, -1, 1), clampf(r.normalized().dot(d.avant()), -1, 1) * 0.6)
		if d.velocity.length() < 0.6:
			colle += 1
			if colle > 420:      # le robot renonce et saute l'obstacle ; compté dans « aides »
				aides += 1
				colle = 0
				k = mini(k + 5, ch.size() - 1)
				d.place(ch[k], d.cap)
				continue
			if colle > 50 and colle % 120 < 60:
				d.cmd_va = Vector2([-1, 1][(colle / 120) % 2], -0.6)
		else:
			colle = 0
		if "lent" in a:
			d.cmd_va *= 0.5
		d.cmd_turbo = "lent" not in a and droit > 0.97 and align > 0.97 and d.energie > 40 and d.pres.min > 0.8
		if jeu.partie.temps > flip and droit > 0.9 and d.pres.min > 0.5 and "calme" not in a:
			flip = jeu.partie.temps + 2.2
			d.lance_figure([Vector2(0, 1), Vector2(1, 0), Vector2(-1, 0)][randi() % 3])
		if cadence > 0.0 and jeu.partie.temps >= prochain:
			prochain += 1.0 / cadence
			RenderingServer.render_loop_enabled = true   # dessin coupé entre les vues : exige --fixed-fps
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/e_%03d.jpg" % [a[4], int(round(jeu.partie.temps * 10))], 0.9)
			RenderingServer.render_loop_enabled = false
	print("fin en %s t=%.1f k=%d/%d score=%d mult=%d chocs=%d crashs=%d aides=%d manquées=%d portes=%d/%d %s" % [jeu.drone.global_position, jeu.partie.temps, k, ch.size(), jeu.figures.score, jeu.figures.mult, chocs, crashs, aides, jeu.partie.manquees, jeu.partie.porte, jeu.partie.portes.size(), str(jeu.figures.bilan)])
	if cadence > 0.0:
		for i in 90:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 4:
			await process_frame
		root.get_texture().get_image().save_jpg(a[4] + "/e_fin.jpg", 0.9)
	quit()

func ecrans() -> void:
	Carnet.d.piste = 6; Carnet.d.xp = 2600; Carnet.d.led = 2; Carnet.d.peinture = 1
	Carnet.d.contrats = [{"cle": "flips", "n": 20, "fait": 12.0, "xp": 170}, {"cle": "km", "n": 4, "fait": 1.4, "xp": 120}, {"cle": "passages", "n": 5, "fait": 0.0, "xp": 150}]
	var f := [["titre", func(): jeu.ecrans.titre()], ["piste", func(): jeu.ecrans.piste()], ["libre", func(): jeu.ecrans.cartes(true)], ["atelier", func(): jeu.ecrans.atelier()], ["cartes", func(): jeu.ecrans.cartes()], ["modes", func(): jeu.ecrans.modes(a[0])], ["figures", func(): jeu.ecrans.figures()], ["bilan", func(): jeu.ecrans.bilan(FAUX)], ["hangar", func(): jeu.ecrans.hangar()], ["reglages", func(): jeu.ecrans.reglages(jeu.ecrans.titre)]]
	for q in f:
		RenderingServer.render_loop_enabled = false   # exige --fixed-fps
		q[1].call()
		for i in 30:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_jpg("%s/m_%s.jpg" % [a[4], q[0]], 0.9)
	quit()

func libre(esp: PhysicsDirectSpaceState3D, p: Vector3, q: Vector3) -> bool:
	var f := (q - p).cross(Vector3.UP).normalized() * 0.28
	for o in [Vector3.ZERO, f, -f, Vector3.UP * 0.28, Vector3.DOWN * 0.28]:
		if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(p, q + o, 1)).is_empty():
			return false
	return true
