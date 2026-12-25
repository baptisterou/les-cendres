extends SceneTree
# godot --headless --fixed-fps 60 -s tools/essai_elan.gd -- --nosave : joue avec un vrai doigt simulé et vérifie les règles du mode Élan.
var jeu: Node
var rates := 0


func _init() -> void:
	_tout.call_deferred()


func _ok(nom: String, v: bool, detail := "") -> void:
	print(("ok    " if v else "RATÉ  ") + nom + " " + detail)
	if not v:
		rates += 1


func _images(n: int) -> void:
	for i in n:
		await physics_frame


func _touche(p: Vector2, bas: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = 0
	ev.position = p
	ev.pressed = bas
	jeu._unhandled_input(ev)


func _tire(de: Vector2, vers: Vector2, n := 8) -> void:
	_touche(de, true)
	for i in n:
		var ev := InputEventScreenDrag.new()
		ev.index = 0
		ev.position = de.lerp(vers, (i + 1.0) / n)
		jeu._unhandled_input(ev)
		await physics_frame


func _tout() -> void:
	jeu = load("res://scenes/jeu.tscn").instantiate()
	root.add_child(jeu)
	await _images(90)
	var c := jeu.get_viewport().get_visible_rect().size * 0.5
	print("écran ", c * 2.0)
	_ok("posé sur le sable", jeu.el.mode == Elan.PRISE)
	# un tout petit geste ne fait rien
	await _tire(c, c + Vector2(6, 6))
	_touche(c, false)
	await _images(2)
	_ok("petit geste ignoré", jeu.e.bonds == 0)
	# bond droit vers le haut
	var y0: float = jeu.ph.by
	await _tire(c, c + Vector2(0, minf(c.x, c.y) * 0.8))
	_ok("trajectoire affichée", jeu._vue.size() == 3 and jeu._vue[0].size() > 20)
	_touche(c, false)
	var haut := y0
	for i in 40:
		await physics_frame
		haut = maxf(haut, jeu.ph.by)
	_ok("bond vertical", haut - y0 > 3.4 and haut - y0 < 4.1, "%.2f m" % (haut - y0))
	await _images(60)
	# la prévision tombe juste
	await _tire(c, c + Vector2(-180, 150))
	var prevu: Vector2 = jeu._vue[0][jeu._vue[0].size() - 1]
	_touche(c, false)
	await _images(120)
	_ok("atterrit où c'était affiché", prevu.distance_to(Vector2(jeu.ph.bx, jeu.ph.by)) < 0.05, "écart %.3f m" % prevu.distance_to(Vector2(jeu.ph.bx, jeu.ph.by)))
	jeu.ph.placer(-4.0, 0.6)
	await _images(40)
	# relance : une seule, et le temps ralentit pendant la visée
	await _tire(c, c + Vector2(0, minf(c.x, c.y) * 0.8))
	_touche(c, false)
	await _images(15)
	await _tire(c, c + Vector2(0, minf(c.x, c.y) * 0.8), 12)
	_ok("temps ralenti", jeu._k < 0.3, "x%.2f" % jeu._k)
	_touche(c, false)
	await _images(3)
	_ok("relancé en l'air", jeu.ph.bvy > 8.0 and not jeu.el.relance)
	await _tire(c, c + Vector2(0, minf(c.x, c.y) * 0.8), 3)
	var vy: float = jeu.ph.bvy
	_touche(c, false)
	await _images(1)
	_ok("pas de deuxième relance", jeu.ph.bvy < vy)
	await _images(120)
	# lanterne puis chute : la bulle ramène
	jeu.ph.placer(22.2, 9.2)
	await _images(40)
	_ok("lanterne allumée", int(jeu.e.lanterne) == 0)
	var ch: int = jeu.e.chutes
	jeu.ph.placer(13.0, 5.8)
	jeu.el.bulles[1].eteinte = 99.0
	for i in 240:
		await physics_frame
		if jeu._retour >= 0.0:
			break
	await _images(110)
	_ok("ramené à la lanterne", Vector2(jeu.ph.bx, jeu.ph.by).distance_to(Vector2(22.2, 9.0)) < 0.6 and jeu.e.chutes == ch + 1, "%.1f %.1f, %d chute" % [jeu.ph.bx, jeu.ph.by, jeu.e.chutes])
	# paroi d'algues : on glisse
	jeu.ph.placer(-13.2, 6.0)
	await _images(30)
	_ok("les algues ne tiennent pas", jeu.el.mode == Elan.VOL and jeu.ph.by < 5.0)
	# pause pendant une visée
	await _images(120)
	await _tire(c, c + Vector2(0, minf(c.x, c.y) * 0.8))
	jeu._pause()
	jeu._reprendre()
	var n: int = jeu.e.bonds
	_touche(c, false)
	await _images(3)
	_ok("la pause annule la visée", jeu.e.bonds == n)
	# arrivée sur la Lune
	jeu.ph.placer(1.9, 116.0)
	await _images(60)
	_ok("fin atteinte", jeu.etat == "fin")
	await _images(60 * 20)
	_ok("écran de fin", jeu.ui.fin != null)
	jeu._recommencer()
	await _images(30)
	_ok("on peut regrimper", jeu.etat == "jeu" and jeu.ph.by < 2.0 and jeu.e.perles.is_empty())
	print("%d raté(s)" % rates)
	quit(rates)
