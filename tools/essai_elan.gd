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


func _bond(v: Vector2, n := 8) -> void:
	await _tire(_c, _c + v, n)
	_touche(_c, false)


var _c := Vector2.ZERO


func _tout() -> void:
	jeu = load("res://scenes/jeu.tscn").instantiate()
	jeu.demande = {}
	root.add_child(jeu)
	await _images(60)
	_c = jeu.get_viewport().get_visible_rect().size * 0.5
	var fort := minf(_c.x, _c.y) * 0.8
	print("écran ", _c * 2.0)
	_ok("on arrive sur le choix du niveau", jeu.etat == "menu" and jeu.ui.panneau != null)
	await _bond(Vector2(0, fort))
	_ok("le menu ne fait pas bondir Bernard", jeu.bonds == 0)
	jeu.ui.jouer.emit(0)
	await _images(30)
	_ok("un toucher lance la course", jeu.etat == "jeu" and jeu.ui.panneau == null)
	_ok("posé sur le sable", jeu.ph.mode == Elan.PRISE)
	await _bond(Vector2(6, 6))
	await _images(2)
	_ok("petit geste ignoré", jeu.bonds == 0)
	_ok("le chrono attend le premier bond", jeu.temps == 0.0 and jeu.ph.temps == 0.0)
	# bond droit vers le haut
	var y0: float = jeu.ph.by
	await _bond(Vector2(0, fort))
	var haut := y0
	for i in 40:
		await physics_frame
		haut = maxf(haut, jeu.ph.by)
	_ok("bond vertical", haut - y0 > 3.4 and haut - y0 < 4.1, "%.2f m" % (haut - y0))
	_ok("le chrono tourne", absf(jeu.temps - 40.0 / 60.0) < 0.06, "%.2f s" % jeu.temps)
	jeu.ph.placer(-4.0, 0.6)
	await _images(40)
	# relance : une seule, et le temps ralentit pendant la visée
	await _bond(Vector2(0, fort))
	await _images(15)
	await _tire(_c, _c + Vector2(0, fort), 12)
	_ok("temps ralenti", jeu._k < 0.3, "x%.2f" % jeu._k)
	_touche(_c, false)
	await _images(3)
	_ok("relancé en l'air", jeu.ph.bvy > 8.0 and not jeu.ph.relance)
	await _tire(_c, _c + Vector2(0, fort), 3)
	var vy: float = jeu.ph.bvy
	_touche(_c, false)
	await _images(1)
	_ok("pas de deuxième relance", jeu.ph.bvy < vy)
	await _images(120)
	# lanterne puis chute : la bulle ramène
	jeu.ph.placer(22.2, 9.2)
	await _images(40)
	_ok("lanterne allumée", jeu.lanterne == 0 and jeu.passages.size() == 1)
	var ch: int = jeu.chutes
	jeu.ph.placer(13.0, 5.8)
	jeu.ph.bulles[1].eteinte = 99.0
	for i in 240:
		await physics_frame
		if jeu._retour >= 0.0:
			break
	await _images(110)
	_ok("ramené à la lanterne", Vector2(jeu.ph.bx, jeu.ph.by).distance_to(Vector2(22.2, 9.0)) < 0.6 and jeu.chutes == ch + 1, "%.1f %.1f, %d chute" % [jeu.ph.bx, jeu.ph.by, jeu.chutes])
	jeu.ph.placer(-13.2, 6.0)
	await _images(20)
	_ok("les algues ne tiennent pas", jeu.ph.mode == Elan.VOL and jeu.ph.by < 6.0)
	await _images(150)
	# pause pendant une visée
	await _tire(_c, _c + Vector2(0, fort))
	jeu._pause()
	var t: float = jeu.temps
	await _images(20)
	_ok("la pause arrête le chrono", jeu.temps == t)
	jeu._reprendre()
	var n: int = jeu.bonds
	_touche(_c, false)
	await _images(3)
	_ok("la pause annule la visée", jeu.bonds == n)
	# quitter puis revenir : la course reprend à la lanterne
	jeu._pause()
	jeu.ui.niveaux.emit()
	_ok("course gardée", int(jeu.carnet.encours.monde) == 0 and jeu.etat == "menu")
	jeu.ui.jouer.emit(0)
	await _images(5)
	_ok("course reprise à la lanterne", jeu.lanterne == 0 and jeu.temps >= t and jeu.ph.by > 8.0, "%.2f s" % jeu.temps)
	# recommencer remet tout à zéro
	jeu.ui.recommencer.emit()
	await _images(5)
	_ok("recommencer", jeu.temps == 0.0 and jeu.lanterne == -1 and jeu.ph.by < 1.0 and not jeu.commence)
	# trois arrivées : classement, record, médaille
	for q in [[300.0, 0], [100.0, 0], [150.0, 1]]:
		jeu.ui.recommencer.emit()
		await _images(20)
		await _bond(Vector2(0, fort))
		await _images(5)
		jeu.temps = q[0]
		jeu.ph.placer(1.9, 116.0)
		await _images(80)
		_ok("arrivée en %d s" % q[0], jeu.etat == "fin")
		await _images(60 * 14 if q[0] == 300.0 else 150)
		_ok("écran des temps", jeu.ui.panneau != null)
	var l: Array = jeu.carnet.fiche(0).temps
	_ok("temps classés", l.size() == 3 and int(l[0][0]) == 100 and int(l[1][0]) == 150 and int(l[2][0]) in [300, 301], str(l))
	_ok("médaille de diamant", jeu.carnet.medaille(0) == 4)
	_ok("bouilloire gagnée", jeu.carnet.couleur_ouverte(1) and not jeu.carnet.couleur_ouverte(2))
	print("%d raté(s)" % rates)
	quit(rates)
