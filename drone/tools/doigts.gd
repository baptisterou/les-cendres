extends SceneTree
## Vérifie le jeu avec de vrais événements tactiles, du titre au bilan : godot --headless --fixed-fps 60 -s tools/doigts.gd -- --essai
var jeu: Principal
var fautes := 0

func ok(nom: String, v: bool) -> void:
	print(("ok      " if v else "ÉCHEC   ") + nom)
	fautes += int(not v)

func doigt(i: int, p: Vector2, bas: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = root.get_screen_transform() * p; e.pressed = bas
	Input.parse_input_event(e)

func glisse(i: int, a: Vector2, b: Vector2, n: int) -> void:
	for k in n:
		var e := InputEventScreenDrag.new()
		e.index = i; e.position = root.get_screen_transform() * a.lerp(b, float(k + 1) / n); e.relative = (b - a) / n
		Input.parse_input_event(e)
		await process_frame

func attends(s: float) -> void:
	for i in int(s * 60):
		await process_frame

func bouton(texte: String, n: Node = null) -> Button:
	n = n if n else jeu
	for c in n.get_children():
		if c is Button and c.is_visible_in_tree() and (c.text == texte or c.get_children().any(func(q): return q is Label and q.text == texte)):
			return c
		var r := bouton(texte, c)
		if r:
			return r
	return null

func touche(texte: String) -> void:
	var b := bouton(texte)
	if b == null:
		ok("bouton « %s »" % texte, false)
		return
	var p := b.get_global_transform_with_canvas() * (b.size * 0.5)
	doigt(0, p, true)
	await attends(0.05)
	doigt(0, p, false)
	await attends(0.35)

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		root.size = Vector2i(1600, 720)
	jeu = load("res://scenes/principal.tscn").instantiate()
	root.add_child(jeu)
	await process_frame
	while jeu.carte == null or jeu.etat != Principal.TITRE:
		await process_frame
	await attends(0.4)
	for q in ["HANGAR", "PEINTURE, DIODES, IMAGE", "‹", "‹", "FIGURES", "‹", "RÉGLAGES"]:
		await touche(q)
	var av = Carnet.r("mode")
	await touche("Assisté")
	ok("réglage du pilotage changé", Carnet.r("mode") != av)
	Carnet.d.reglages.mode = 0
	await touche("‹")
	await touche("DÉFIS")
	await touche("LES HAUTS-SAPINS")
	await touche("DÉCOLLER")
	ok("vol lancé", jeu.etat == Principal.VOL)
	await attends(3.6)
	ok("compte à rebours fini", jeu.partie.lancee)
	var p0 := jeu.drone.global_position
	doigt(0, Vector2(220, 520), true)
	await glisse(0, Vector2(220, 520), Vector2(220, 430), 6)
	await attends(1.0)
	ok("le pouce gauche fait avancer (%.1f m)" % p0.distance_to(jeu.drone.global_position), p0.distance_to(jeu.drone.global_position) > 6.0)
	await glisse(0, Vector2(220, 430), Vector2(220, 300), 4)
	await process_frame
	ok("pouce poussé à fond : turbo", jeu.drone.cmd_turbo)
	await glisse(0, Vector2(220, 300), Vector2(220, 480), 4)
	var c0 := jeu.drone.cap
	doigt(1, Vector2(1000, 300), true)
	await glisse(1, Vector2(1000, 300), Vector2(1100, 300), 4)
	await attends(0.5)
	ok("le pouce droit fait tourner à droite", wrapf(jeu.drone.cap - c0, -PI, PI) < -0.4)
	doigt(1, Vector2(1100, 300), false)
	await attends(0.4)
	var n0 := jeu.figures.nb_figures
	doigt(1, Vector2(1000, 300), true)
	await glisse(1, Vector2(1000, 300), Vector2(1150, 300), 3)
	doigt(1, Vector2(1150, 300), false)
	await attends(0.15)
	ok("un balayage sec lance un tonneau", jeu.drone.fig_t >= 0.0)
	await attends(1.0)
	ok("la figure est comptée", jeu.figures.nb_figures > n0 or jeu.drone.coque < jeu.drone.spec.coque)
	doigt(2, jeu.viseur._boutons().turbo[0], true)
	await attends(0.1)
	ok("bouton turbo", jeu.drone.cmd_turbo)
	doigt(2, jeu.viseur._boutons().turbo[0], false)
	doigt(0, Vector2(220, 480), false)
	await attends(0.3)
	ok("doigts levés : commandes à zéro", jeu.drone.cmd_va == Vector2.ZERO and not jeu.drone.cmd_turbo)
	await touche("II")
	ok("pause", jeu.etat == Principal.PAUSE and paused)
	await touche("REPRENDRE")
	ok("reprise", jeu.etat == Principal.VOL and not paused)
	jeu.partie.batterie = 0.4
	await attends(4.0)
	ok("batterie vide : bilan (état %d)" % jeu.etat, jeu.etat == Principal.BILAN)
	await touche("REVOLER")
	ok("on revole", jeu.etat == Principal.VOL)
	jeu.drone.detruis()
	await attends(1.5)
	ok("après un crash, le drone revient", jeu.drone.vivant())
	await touche("II")
	await touche("QUITTER LE VOL")
	ok("retour aux modes", jeu.etat == Principal.MENU)
	await touche("LA TRAQUE")
	await attends(12.0)
	ok("la traque se termine quand on ne bouge pas (état %d)" % jeu.etat, jeu.etat == Principal.BILAN)
	await touche("CHANGER")
	await touche("‹")
	await touche("LE MIRAGE")
	var t0 := Time.get_ticks_msec()      # le chargement se mesure en temps réel, pas en images
	while Time.get_ticks_msec() - t0 < 20000:
		if jeu.carte_nom == "mirage" and bouton("Dernier métro"):
			break
		await process_frame
	print("carte chargée en %d ms" % (Time.get_ticks_msec() - t0))
	await attends(0.3)
	ok("changement de carte", jeu.carte_nom == "mirage")
	await touche("Dernier métro")
	ok("course lancée", jeu.etat == Principal.VOL and jeu.partie.genre == Partie.COURSE)
	await touche("II")
	await touche("QUITTER LE VOL")
	await touche("‹")
	await touche("‹")
	ok("retour au titre", jeu.etat == Principal.TITRE)
	await touche("VOL LIBRE")
	await touche("LE MIRAGE")
	await attends(1.2)
	ok("vol libre lancé sans compte à rebours", jeu.etat == Principal.VOL and jeu.partie.genre == Partie.BALADE and jeu.partie.lancee)
	jeu.drone.place(Vector3(0, 40, 60), 0.0)
	doigt(0, Vector2(220, 520), true)
	await glisse(0, Vector2(220, 520), Vector2(220, 430), 6)
	doigt(1, Vector2(1000, 400), true)
	await glisse(1, Vector2(1000, 400), Vector2(1000, 290), 14)
	await attends(4.5)
	ok("pouce droit tenu vers le haut : loopings (%d)" % jeu.figures.bilan.get("looping", 0), jeu.figures.bilan.get("looping", 0) >= 1)
	doigt(1, Vector2(1000, 290), false)
	doigt(0, Vector2(220, 430), false)
	await attends(1.5)
	ok("tout lâché : à l'endroit et presque immobile", jeu.drone.quad.haut().y > 0.9 and jeu.drone.velocity.length() < 2.0)
	jeu.drone.velocity = Vector3(0, -30, 0)
	await attends(3.0)
	ok("vol libre : le drone ne casse pas", jeu.drone.vivant() and jeu.drone.coque == jeu.drone.spec.coque)
	var xp: int = Carnet.d.xp
	await touche("II")
	await touche("QUITTER LE VOL")
	ok("vol libre quitté : l'expérience est gardée (+%d)" % (Carnet.d.xp - xp), Carnet.d.xp > xp and bouton("LE MIRAGE") != null)
	await touche("‹")
	await touche("LA PISTE D'IRIS")
	await touche("1  La porte ouverte")
	while jeu.etat == Principal.CHARGE:
		await process_frame
	await attends(1.5)
	ok("chapitre 1 lancé", jeu.etat == Principal.VOL and jeu.partie.piste != null and jeu.partie.piste.i == 0)
	jeu.partie.piste.i = 9      # on saute à la fin du chapitre
	jeu.partie.piste._suivante()
	await attends(2.0)
	ok("chapitre fini : bilan", jeu.etat == Principal.BILAN and Carnet.d.piste == 1)
	await touche("SUITE")
	await attends(1.5)
	ok("« SUITE » lance le chapitre 2", jeu.etat == Principal.VOL and jeu.partie.course == 1)
	print("%d faute(s)" % fautes)
	quit(fautes)
