extends Node
## Essais de vol sans image : un pilote qui tient les mêmes commandes que le joueur.
## -- essai=epreuve quoi=vol | batterie | arene:rang | argos | courses:de:a
var jeu: Jeu
var p: Partie
var d: Drone
var chocs := 0
var morts := 0
func demarre(j: Jeu) -> void:
	jeu = j; p = j.partie; d = p.drone
	Etat.essai = true
	d.choc.connect(func(_f: float) -> void: chocs += 1)
	d.ecrase.connect(func() -> void: morts += 1)
	var q := "vol"
	for x in OS.get_cmdline_user_args():
		if x.begins_with("quoi="): q = x.trim_prefix("quoi=")
	if q == "menus":
		Etat.essai = false
		await e_menus()
		print("TERMINE")
		get_tree().quit()
		return
	Etat.nouvelle(0)
	Etat.d.balade = q.begins_with("courses") or q == "vol"
	Etat.marque("arme")
	p.entre()
	jeu.commandes.actif = false
	d.fige = false
	await tic(5)
	await call("e_" + q.split(":")[0], q.split(":"))
	print("TERMINE")
	get_tree().quit()
func tic(n := 1) -> void:
	for i in n: await get_tree().physics_frame
func dt() -> float: return 1.0 / Engine.physics_ticks_per_second
func ecart(a: float) -> float: return wrapf(a, -PI, PI)
## tourne le regard vers un point, comme le ferait une main sur la souris
func vise(c: Vector3, raide := 4.0) -> float:
	var v := c - d.global_position
	var e := Vector2(ecart(atan2(-v.x, -v.z) - d.cap), atan2(v.y, Vector2(v.x, v.z).length()) - d.tangage)
	d.cmd_vue = Vector2(-e.x, e.y).limit_length(0.6) * raide / d.spec.tour
	return e.length()
func lache() -> void:
	d.cmd_va = Vector2.ZERO; d.cmd_vue = Vector2.ZERO; d.cmd_monte = 0.0; d.cmd_turbo = false
func e_vol(_a) -> void:
	d.place(Baie.sol(1200, 700, 60), 0.0)
	await tic(120)
	var h0 := d.global_position
	await tic(240)
	print("tient en place : dérive %.2f m en 2 s" % d.global_position.distance_to(h0))
	for tu in [false, true]:
		lache(); await tic(300)
		d.place(Baie.sol(1200, 1200, 60), 0.0)
		await tic(60)
		d.cmd_va = Vector2(0, 1); d.cmd_turbo = tu
		var t := 0.0; var t60 := 0.0
		while t < 9.0:
			await tic(); t += dt()
			if t60 == 0.0 and d.velocity.length() > 60 / 3.6: t60 = t
		var v := d.velocity.length()
		lache(); t = 0.0; h0 = d.global_position
		while d.velocity.length() > 1.0 and t < 9.0:
			await tic(); t += dt()
		print("turbo " if tu else "normal ", "%.0f km/h, 60 km/h en %.1f s, arrêt en %.1f s et %.0f m" % [v * 3.6, t60, t, h0.distance_to(d.global_position)])
	h0 = d.global_position; d.cmd_monte = 1.0; await tic(360); print("monte de %.0f m en 3 s" % (d.global_position.y - h0.y))
	lache(); await tic(240)
	h0 = d.global_position; d.cmd_monte = -1.0; await tic(240); print("descend de %.0f m en 2 s" % (h0.y - d.global_position.y))
	lache(); await tic(200)
	var c := d.cap; d.cmd_vue = Vector2(1, 0); await tic(120); print("tourne de %.0f° en 1 s, cible max" % rad_to_deg(absf(ecart(d.cap - c))))
	lache()
	for f in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0)]:
		await tic(200); h0 = d.global_position; d.lance_figure(f); await tic(150)
		print("figure ", f, " : fin ", d.fig_t < 0.0, ", décalage %.1f m, figures comptées %d" % [d.global_position.distance_to(h0), p.figures.get("total") if p.figures.get("total") != null else -1])
	# droit vers le ciel puis sur le dos
	d.place(Baie.sol(1200, 700, 60), 0.0); await tic(60)
	d.cmd_va = Vector2(0, 1); d.cmd_vue = Vector2(0, 1)
	var tours := 0.0; var y1 := 0.0
	for i in 600: await tic(); tours += d.taux.y * dt(); y1 = maxf(y1, d.global_position.y)
	print("manche tiré 5 s : %.1f tours de looping" % (absf(tours) / TAU))
func e_batterie(_a) -> void:
	var b: Borne = p.bornes[Etat.d.borne]
	var c := b.centre()
	d.place(c + Vector3(0, 0, 0) + b.global_basis.z * 60 + Vector3.UP * 3, 0.0)
	d.batterie = 40.0
	await tic(30)
	var t := 0.0
	while t < 12.0 and d.batterie < 100.0:
		await tic(); t += dt()
		vise(c); d.cmd_va = Vector2(0, 1); d.cmd_turbo = d.global_position.distance_to(c) > 40
	print("traverse la borne à %.0f km/h, batterie %.0f s, chocs %d, morts %d" % [d.velocity.length() * 3.6, d.batterie, chocs, morts])
	d.place(Baie.sol(2500, 0, 120), 1.5)
	d.batterie = d.autonomie; t = 0.0
	var vide := [false]
	p.reveil.connect(func() -> void: vide[0] = true)
	d.plus_de_batterie.connect(func() -> void: print("  batterie vide à %.0f s" % t))
	var x0 := d.batterie
	while t < 60.0: await tic(); t += dt(); d.cmd_va = Vector2(0, 0.6); d.cmd_vue = Vector2(0.25, 0)
	print("60 s de vol calme : %.0f s de batterie" % (x0 - d.batterie))
	x0 = d.batterie; d.batterie = 100.0; t = 0.0
	while t < 20.0: await tic(); t += dt(); d.cmd_va = Vector2(0, 1); d.cmd_turbo = true; d.cmd_vue = Vector2(0.5, 0)
	print("20 s de turbo : %.0f s de batterie" % (100.0 - d.batterie))
	d.batterie = 3.0; t = 0.0
	while t < 14.0 and not vide[0]: await tic(); t += dt()
	print("à vide : réveil %s après %.1f s, à %.0f m de la borne, batterie %.0f" % [vide[0], t, d.global_position.distance_to(c), d.batterie])
func e_arene(a) -> void:
	var fini := [false]
	p.arene.terminee.connect(func(g, place, l) -> void:
		print("rang ", a[1], " gagné ", g, " place ", place, "  ", ", ".join(l.map(func(x): return "%s %d/%d" % [x.nom, x.score, x.morts])))
		fini[0] = true)
	p.arene.ouvre(int(a[1]))
	var t := 0.0
	while not fini[0] and t < 200.0:
		await tic(); t += dt()
		if not d.vivant() or d.fige: continue
		var but: Machine = null; var m := 1e9
		for b in p.arene.bots:
			if b.en_vie():
				var e := b.pos().distance_to(d.global_position) * (1.0 if p.combat.voit(d.global_position, b.pos()) else 4.0)
				if e < m: m = e; but = b
		if but == null: continue
		var e := vise(but.pos() + but.vit() * 0.15, 5.0)
		d.cmd_va = Vector2(sin(t * 1.7), 1.0 if m > 18 else -0.3)
		if e < 0.12 and m < 90: Input.action_press("tire")
		else: Input.action_release("tire")
	print("durée %.0f s, chocs %d" % [t, chocs])
func e_argos(_a) -> void:
	Etat.d.chapitre = 9
	d.place(Baie.sol(0, 0, 45), 0.0)
	p.argos.monte(3.0)
	var t := 0.0; var vie := d.coque; var prochain := 0.0
	while t < 60.0:
		await tic(); t += dt()
		d.cmd_va = Vector2(0, 0.8); d.cmd_vue = Vector2(0.35, 0)
		if t > prochain:
			prochain += 10.0
			print("  %2.0f s : étoiles %d, chasseurs %d, coque %.0f, morts %d" % [t, p.argos.etoiles(), p.argos.chasseurs.size(), d.coque, morts])
	print("coque ", vie, " vers ", d.coque)
func e_courses(a) -> void:
	for i in range(int(a[1]), int(a[2])):
		var fini := [-1.0]
		var f := func(_i, v, _m, _r) -> void: fini[0] = v
		p.courses.finie.connect(f)
		chocs = 0; morts = 0
		p.courses.commence(i)
		d.fige = false
		var t := 0.0; var bloc := 0.0; var po := 1; var sauts := []
		while fini[0] < 0.0 and t < 240.0:
			await tic(); t += dt(); bloc += dt()
			if p.courses.en_cours < 0: continue
			if p.courses.porte != po: po = p.courses.porte; bloc = 0.0
			var c := p.courses.cible()
			var e := vise(c, 4.5)
			var l := d.global_position.distance_to(c)
			d.cmd_va = Vector2(0, clampf(1.15 - e * 1.3, 0.12, 1.0) * (1.0 if l > 25 or e < 0.2 else 0.5))
			d.cmd_turbo = l > 60 and e < 0.15
			if bloc > 12.0:
				sauts.append(po); d.place(c, d.cap); bloc = 0.0
		p.courses.finie.disconnect(f)
		print("course %d %s : %.0f s (or %.0f s), chocs %d, casses %d, bloqué aux portes %s" % [i, Courses.L[i].nom, fini[0], p.courses.temps_or[i], chocs, morts, sauts])
		p.courses.arrete()

## chemin:course:porte : existe-t-il un passage de la porte d'avant à celle-ci, et de quelle longueur ?
func e_chemin(a) -> void:
	for k in range(2, a.size(), 1):
		var de: Vector3 = p.courses.pistes[int(a[1])][int(a[k]) - 1]
		var vers: Vector3 = p.courses.pistes[int(a[1])][int(a[k])]
		var esp := p.get_world_3d().direct_space_state
		var f := PhysicsShapeQueryParameters3D.new()
		var sp := SphereShape3D.new(); sp.radius = 0.38
		f.shape = sp; f.collision_mask = 1
		var pere := {Vector3i.ZERO: null}
		var file := [[Vector3i.ZERO]]
		var n := 0; var trouve := false
		while not trouve and n < 90 and not file[0].is_empty():
			n += 1
			var suite: Array[Vector3i] = []
			for c in file[0]:
				for v in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
					var q: Vector3i = c + v
					if pere.has(q): continue
					pere[q] = c
					var o := de + Vector3(q) * 0.7
					f.transform = Transform3D(Basis(), o)
					if not esp.intersect_shape(f, 1).is_empty(): continue
					if o.distance_to(vers) < 1.2:
						trouve = true
						var l := [o.snapped(Vector3.ONE * 0.1)]; var z = c
						while z != null: l.append((de + Vector3(z) * 0.7).snapped(Vector3.ONE * 0.1)); z = pere[z]
						l.reverse()
						print("  par ", l.filter(func(x): return l.find(x) % 6 == 0))
					suite.append(q)
			file[0] = suite
			if pere.size() > 900000: break
		print("course ", a[1], " porte ", a[k], " : ", "passage de %d pas de 0,7 m" % n if trouve else "AUCUN passage", " pour ", snappedf(de.distance_to(vers), 0.1), " m")

## terrains : chaque lumière est-elle dans le vide, et peut-on aller de l'une à l'autre ?
func e_terrains(_a) -> void:
	var esp := p.get_world_3d().direct_space_state
	var f := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new(); sp.radius = 0.7
	f.shape = sp; f.collision_mask = 1
	for id in Baie.ZONES:
		var z: Dictionary = Baie.ZONES[id]
		var pris := []; var coupes := []; var bas := []
		for i in z.pts.size():
			f.transform = Transform3D(Basis(), z.pts[i])
			if not esp.intersect_shape(f, 1).is_empty(): pris.append(i)
			if z.pts[i].y < maxf(Relief.hauteur(z.pts[i].x, z.pts[i].z), 0.0) + 1.0 and id != "base": bas.append(i)
			if i > 0 and z.jeu in ["fil", "fuyard"]:
				var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(z.pts[i - 1], z.pts[i], 1))
				if not h.is_empty(): coupes.append(i)
		var b := ""
		if z.has("borne"):
			f.transform = Transform3D(Basis(), p.bornes["z_" + id].centre())
			b = "borne " + ("BOUCHÉE" if not esp.intersect_shape(f, 1).is_empty() else "libre")
		print("%-11s %-8s %2d points  dans un mur %s  sous terre %s  coupés %s  %s" % [id, z.jeu, z.pts.size(), pris, bas, coupes, b])

func _libre(o: Vector3, r := 0.5) -> bool:
	var f := PhysicsShapeQueryParameters3D.new()
	var sp := SphereShape3D.new(); sp.radius = r
	f.shape = sp; f.collision_mask = 1; f.transform = Transform3D(Basis(), o)
	return p.get_world_3d().direct_space_state.intersect_shape(f, 1).is_empty()
func _droit(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.8) + 1
	for i in n + 1:
		if not _libre(a.lerp(b, float(i) / n), 0.6): return false
	return true
## itinéraire sans collision, au mètre près ; vide si aucun passage
func _route(a: Vector3, b: Vector3) -> Array:
	if _droit(a, b): return [b]
	var tas := {0: [Vector3i.ZERO]}; var pere := {Vector3i.ZERO: null}; var cout := {Vector3i.ZERO: 0}
	var pas := 1.0; var n := 0
	while not tas.is_empty() and n < 60000:
		var k: int = tas.keys().min()
		var c: Vector3i = tas[k].pop_back()
		if tas[k].is_empty(): tas.erase(k)
		var o := a + Vector3(c) * pas
		if o.distance_to(b) < 2.0:
			var l := [b]; var q = c
			while q != null: l.append(a + Vector3(q) * pas); q = pere[q]
			l.reverse()
			var r := []; var i := 0
			while i < l.size() - 1:                # on coupe au plus droit
				var j := mini(l.size() - 1, i + 24)
				while j > i + 1 and not _droit(l[i], l[j]): j -= 1
				r.append(l[j]); i = j
			return r
		for v in [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0), Vector3i(0, 0, 1), Vector3i(0, 0, -1)]:
			var q: Vector3i = c + v; n += 1
			if pere.has(q): continue
			var w := a + Vector3(q) * pas
			if not _libre(w, 0.6): continue
			pere[q] = c; cout[q] = cout[c] + 1
			var e: int = cout[q] + int(w.distance_to(b) / pas * 1.6)
			if not tas.has(e): tas[e] = []
			tas[e].append(q)
	return []

## jouer:terrain:terrain… : le pilote automatique gagne-t-il chaque terrain, en combien de temps ?
func e_jouer(a) -> void:
	for id in Array(a).slice(1):
		var z: Dictionary = Baie.ZONES[id]
		var T := p.terrains
		var gagne := [false]; var rates := [0]
		var f := func(_i) -> void: gagne[0] = true
		var g := func(_i) -> void: rates[0] += 1
		T.reussi.connect(f); T.eteint.connect(g)
		var dep: Vector3 = z.pts[0] + (z.pts[0] - z.pts[1]).normalized() * 9.0 if z.pts.size() > 1 else Baie.v2(z.c, 40.0) + Vector3(z.r * 0.6, 0, 0)
		if not _libre(dep, 0.8): dep = z.pts[0] + Vector3.UP * 14.0
		if not _libre(dep, 0.8): dep = z.pts[0]
		d.place(dep, 0.0); d.fige = false; chocs = 0; morts = 0
		await tic(20)
		var t := 0.0; var route := []; var vise_i := -1; var bloc := 0.0; var pire := 0.0; var sauts := 0; var pris := {}
		while not gagne[0] and t < 75.0:
			await tic(); t += dt(); bloc += dt()
			d.coque = d.coque_max()
			if "bavard" in OS.get_cmdline_user_args() and int(t * 120) % 240 == 0: print("  ", snappedf(t, 0.1), " ", d.global_position.snapped(Vector3.ONE * 0.1), " vise ", vise_i, " route ", route.size(), " pris ", T._nb, " vit ", snappedf(d.velocity.length(), 0.1))
			if gagne[0] or T.ici != id and t < 1.0: continue
			if z.jeu in ["fil", "nuee", "pose"]:
				var i := T._nb
				if z.jeu != "fil":
					if vise_i >= 0 and not T._pris.has(vise_i): i = vise_i
					else:
						i = -1; var m := 1e9
						for k in z.pts.size():
							if not T._pris.has(k) and z.pts[k].distance_to(d.global_position) < m: m = z.pts[k].distance_to(d.global_position); i = k
				if i < 0 or i >= z.pts.size(): continue
				if i != vise_i:
					vise_i = i; bloc = 0.0
					route = _route(d.global_position, z.pts[i])
					if route.is_empty(): route = [z.pts[i]]; pris[i] = true
			elif z.jeu == "fuyard":
				if bloc > 0.5: bloc = 0.0; route = _route(d.global_position, T._boules[0].global_position)
				if route.is_empty(): route = [T._boules[0].global_position]
			elif z.jeu == "ras":
				var an := t * 0.16
				route = [Baie.v2(z.c + Vector2(cos(an), sin(an)) * z.r * (0.88 if id == "noye" else 0.80), 3.0)]
			else: break
			while route.size() > 1 and d.global_position.distance_to(route[0]) < 1.6: route.pop_front()
			var c: Vector3 = route[0]
			var e := vise(c, 5.0); var l := d.global_position.distance_to(c)
			var cale: float = clampf(l / 3.0, 0.0, 1.0) if z.jeu == "pose" and route.size() == 1 else 1.0
			d.cmd_va = Vector2(0, clampf(1.15 - e * 1.4, 0.05, 1.0) * (1.0 if l > 14 or z.jeu in ["ras", "fuyard"] else 0.55) * cale)
			if bloc > 14.0 and vise_i >= 0: sauts += 1; d.place(z.pts[vise_i], d.cap); bloc = 0.0
		lache()
		T.reussi.disconnect(f); T.eteint.disconnect(g)
		print("jouer %-11s %-8s %s en %4.1f s  éteint %d fois  chocs %d  casses %d  coincé %d  sans passage %s" % [id, z.jeu, "GAGNÉ" if gagne[0] else "perdu à %.0f / %.0f" % [maxf(T.fait, maxf(T._nb, T._pris.size())), T.but], t, rates[0], chocs, morts, sauts, pris.keys()])

func presse(a: String) -> void:
	for x in [true, false]:
		var e := InputEventAction.new(); e.action = a; e.pressed = x
		Input.parse_input_event(e)
		for i in 3: await get_tree().process_frame
func attend(s: float) -> void:
	for i in int(s * 60): await get_tree().process_frame
func etat() -> String: return "page « %s »  en vol %s  commandes %s  pause %s" % [jeu.ecrans.page, p.lancee, jeu.commandes.actif, get_tree().paused]
## parcourt les menus comme à la manette, avec de vraies sauvegardes (à lancer avec XDG_DATA_HOME à part)
func e_menus() -> void:
	await attend(1.0)
	print("titre : ", etat())
	await presse("ui_accept"); await attend(2.0)
	print("histoire : ", etat(), "  chapitre ", Etat.d.chapitre)
	p.recit._suivante(); await attend(1.0)
	d.place(d.global_position + Vector3(-300, 30, 0), 0.4); await attend(0.5)
	await presse("pause"); print("pause : ", etat())
	for pg in ["carte", "carnet", "commandes", "reglages", "atelier", "arene", "temps"]:
		jeu.ecrans.ouvre(pg); await attend(0.4)
		var vus := {}
		for i in 60:
			var f := get_viewport().gui_get_focus_owner()
			if f == null: break
			vus[f] = true
			await presse("ui_down")
			if get_viewport().gui_get_focus_owner() == f: await presse("ui_right")
		var nb := jeu.ecrans._boite.find_children("*", "Button", true, false).filter(func(b): return not b.disabled and b.is_visible_in_tree()).size()
		print("  ", pg, " : ", vus.size(), " atteints sur ", nb, " boutons")
		jeu.ecrans.retour(); await attend(0.2)
	print("retour : ", etat())
	await presse("pause"); await attend(0.3); print("repris : ", etat())
	var et := int(Etat.d.etape); var pos := d.global_position
	p.sauve()
	jeu.titre(); await attend(1.6); print("au titre : ", etat(), "  sauvegarde ", Etat.existe(0))
	await presse("ui_accept"); await attend(2.0)
	print("continuer : ", etat(), "  étape gardée ", int(Etat.d.etape) == et, "  écart %.0f m" % d.global_position.distance_to(pos))
	jeu.titre(); await attend(1.6)
	await presse("ui_down"); await presse("ui_down"); await presse("ui_accept"); await attend(2.0)
	print("balade : ", etat(), "  balade ", Etat.d.balade, " quartiers ", Etat.d.relais.size(), " bornes ", Etat.d.bornes.size(), " à l'infini ", d.infini)
	jeu.titre(); await attend(1.6)
	jeu.lance_arene(0); await attend(6.0)
	print("arène : ", etat(), "  bots ", p.arene.bots.size(), " stade dans la partie ", "stade" in Etat.lis(0).get("relais", []))
	jeu.quitte_arene(); await attend(1.6); print("fin : ", etat(), "  chapitre gardé ", Etat.lis(0).get("chapitre"))
## mur : ce que touche le regard de chaque baleine
func e_mur(_a) -> void:
	for b in Echos.BALEINES:
		if b[2].is_empty(): continue
		var de := Histoire.lieu(b[1])
		var tr: Transform3D = Baie.peuple.poses[b[1][1]][b[1][2]]
		var v := (tr.basis * Vector3(b[2][0], b[2][1], b[2][2])).normalized()
		var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + v * 120.0, 1))
		print(b[0], "  de ", de.snapped(Vector3.ONE * 0.1), " à %.1f m " % de.distance_to(h.position), " normale ", h.normal.snapped(Vector3.ONE * 0.01), " origine module ", tr.origin.snapped(Vector3.ONE * 0.1), " corps ", PhysicsServer3D.body_get_state(h.rid, PhysicsServer3D.BODY_STATE_TRANSFORM), " forme ", PhysicsServer3D.body_get_shape_count(h.rid))
## Corrèze : le sol porte, les murs arrêtent, on entre par les ouvertures, les bornes sont sur un sol libre.
func e_correze(_a) -> void:
	var esp := p.get_world_3d().direct_space_state
	var cz: Dictionary = Baie.peuple.plan.get("correze", {})
	print("modules ", cz.get("modules", []).size(), "  bâtiments ", cz.get("bati", []).size(), "  bornes ", Baie.CORREZE.bornes.size(), "  lieux ", Baie.CORREZE.lieux.size())
	var faux := 0
	var n := 0
	for b in Baie.CORREZE.bornes:
		d.place(Baie.sol(b[1], b[2], 6.0), 0.0)
		p.monde.relief.touche(d.global_position, 40.0, true)
		await tic(3)
		var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(d.global_position, d.global_position + Vector3.DOWN * 60.0, 1))
		var y := Relief.hauteur(b[1], b[2])
		n += 1
		if h.is_empty() or absf(h.position.y - y) > 1.2:
			faux += 1
			print("  borne ", b[0], " : sol attendu %.1f" % y, " touché ", h.get("position", "rien"))
	print("bornes sur le sol : ", n - faux, " / ", n)
	# chaque bâtiment : un rayon tombé du ciel doit toucher son toit, et un point à l'intérieur doit être libre
	var toits := 0
	var creux := 0
	var vus := 0
	var l: Array = cz.get("bati", [])
	for k in range(0, l.size(), 9):
		var e: Array = l[k]
		var c := Vector2.ZERO
		for q in e[5]: c += Vector2(q[0], q[1]) * 0.25
		d.place(Vector3(c.x, float(e[4]) + 25.0, c.y), 0.0)
		await tic(6)
		vus += 1
		var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(c.x, float(e[4]) + 20.0, c.y), Vector3(c.x, float(e[3]) - 3.0, c.y), 1))
		if not h.is_empty() and h.position.y > float(e[3]) + 1.5: toits += 1
		var f := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.35
		f.shape = s
		f.collision_mask = 1
		f.transform = Transform3D(Basis(), Vector3(c.x, float(e[3]) + 1.3, c.y))
		if esp.intersect_shape(f, 1).is_empty(): creux += 1
	print("bâtiments sondés ", vus, " : toit touché ", toits, ", intérieur libre au centre ", creux)
	for q in [Vector3(200, 0, -6400), Vector3(1010, 0, -6975), Vector3(-180, 0, -3910), Vector3(0, 0, -3300)]:
		print("  ", q, " -> ", Baie.nom_lieu(q))
