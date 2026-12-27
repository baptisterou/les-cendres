extends Node
## Essai sans image : joue l'histoire avec un pilote qui va droit à l'objectif, vérifie les lieux et les étapes.
## -- essai=robot de=0 a=27
var jeu: Jeu
var p: Partie
var t := 0.0
var max_t := 0.0
var etape := ""
var de := 0
var a := 27
var bloque := 0
var _f := 0
func demarre(j: Jeu) -> void:
	jeu = j
	p = j.partie
	Etat.essai = true
	for x in OS.get_cmdline_user_args():
		if x.begins_with("de="): de = int(x.trim_prefix("de="))
		if x.begins_with("a="): a = int(x.trim_prefix("a="))
	Etat.nouvelle(0)
	Etat.d.chapitre = de
	if de > 5: Etat.marque("arme")
	jeu._entre()
	p.recit.mission_finie.connect(func(i: int) -> void:
		print("fini ", i, " ", Histoire.L[i].nom, "  relais ", Etat.d.relais.size(), " alerte ", p.argos.niveau))
	p.recit.demande_choix.connect(func() -> void: jeu.ecrans.ferme.call_deferred(); p.recit.choisis.call_deferred("ville"))
	process_mode = PROCESS_MODE_ALWAYS
	set_physics_process(true)
	Engine.max_fps = 0
func _physics_process(dt: float) -> void:
	if p == null or not p.lancee: return
	var r := p.recit
	var c := "%d.%d" % [int(Etat.d.chapitre), int(Etat.d.etape)] + ("" if r.active else "-")
	if c != etape:
		if t > 25.0: print("  long ", etape, " %.0f s" % t)
		etape = c
		t = 0.0
	t += dt
	if int(Etat.d.chapitre) >= a:
		print("TERMINE")
		get_tree().quit()
		return
	if t > 140.0:
		print("BLOQUE ", etape, " ", r.e.get("t", "?"), " marque ", r.marque, " drone ", p.drone.global_position, " texte ", r.texte)
		bloque += 1
		t = 0.0
		if r.active: r._suivante()
		else: r.commence()
		return
	var d := p.drone
	d.batterie = d.autonomie
	d.coque = d.coque_max()
	if not d.vivant() or d.fige: return
	var m := r.marque
	var typ: String = r.e.get("t", "")
	if typ == "photo" and m != Vector3.INF:
		var v := m - d.cam.global_position
		if r.e.has("de"):
			d.global_position = d.global_position.move_toward(Histoire.lieu(r.e.de), 40 * dt)
			v = Histoire.lieu(r.e.l) - d.global_position
		d.velocity = Vector3.ZERO
		d.cap = atan2(-v.x, -v.z)
		d.tangage = atan2(v.y, Vector2(v.x, v.z).length())
		d.cmd_va = Vector2.ZERO
		return
	if typ == "radio": m = Histoire.lieu(r.e.l)
	if typ == "baleines":
		for i in 3: Etat.trouve("baleines", str(i))
	if typ == "abats":
		_f += 1
		if _f % 60 == 0:
			for x in p.argos.chasseurs:
				if is_instance_valid(x) and x.en_vie():
					x.touche(999, p.pilote, "essai")
					break
	if typ == "figure":
		_f += 1
		if _f % 60 == 0:
			r.figure_faite(r.e.cle if r.e.cle != "flip" else "flip_avant")
		m = r.marque_lieu()
	if m == Vector3.INF: return
	if typ == "relais" and r.active and p.mats[r.e.q].entame and p.mats[r.e.q].verrous.is_empty(): m += Vector3(3, 1, 0)
	# le robot traverse les murs : on vérifie l'histoire, pas le pilotage
	var v2 := m - d.global_position
	d.velocity = v2.limit_length(1.0) * minf(45.0, v2.length() * 4.0)
	d.global_position += v2.limit_length(45.0 * dt) if v2.length() > 1.0 else Vector3.ZERO
