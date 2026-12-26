extends SceneTree
## Vérifie la physique du drone, sans carte : godot --headless -s tools/physique.gd
var fautes := 0
const DT := 1.0 / 120.0

func ok(t: String, v: bool, d := "") -> void:
	print("%s  %s  %s" % ["ok   " if v else "ÉCHEC", t, d])
	fautes += int(not v)

func neuf(nom: String) -> Quadri:
	var q := Quadri.new()
	q.regle(Drone.MODELES[nom])
	q.remise(0.0)
	return q

func _initialize() -> void:
	for nom in Drone.MODELES:
		print("— ", nom)
		var q := neuf(nom)
		var v := Vector3.ZERO
		for i in 240:
			v = q.pas(DT, q.vers(Quaternion.IDENTITY), Quadri.G, v)
		ok("poussée = poids : il tient en l'air", v.length() < 0.1, str(v))
		q = neuf(nom); v = Vector3.ZERO
		for i in 60:
			v = q.pas(DT, Vector3.ZERO, 0.0, v)
		ok("moteurs coupés : il tombe avec la gravité", v.y < -3.6 and v.y > -4.95, "%.2f m/s à 0,5 s" % v.y)
		for i in 2400:
			v = q.pas(DT, Vector3.ZERO, 0.0, v)
		var lim := sqrt(Quadri.G / q.k_air)
		ok("vitesse limite de chute", absf(-v.y - lim) < lim * 0.08, "%.1f m/s (théorie %.1f)" % [-v.y, lim])
		# la poussée n'arrive pas d'un coup
		q = neuf(nom)
		q.pas(DT, Vector3.ZERO, q.pousse_max(), Vector3.ZERO)
		ok("les moteurs montent en régime", q.regime() < 0.7 and q.regime() > 0.15, "%.2f après une image" % q.regime())
		# un tour complet en roulis
		q = neuf(nom)
		var a := 0.0
		var t := 0
		while a < TAU and t < 240:
			q.pas(DT, Vector3(0, 0, 18), Quadri.G, Vector3.ZERO)
			a += q.om.z * DT
			t += 1
		ok("un tonneau par les moteurs", t * DT < 0.6, "%.2f s" % (t * DT))
		# basculer de 60° et s'y tenir
		q = neuf(nom)
		var c := Quaternion(Vector3.RIGHT, -PI / 3)
		var dep := 0.0
		for i in 60:
			q.pas(DT, q.vers(c), Quadri.G, Vector3.ZERO)
			if i > 25: dep = maxf(dep, q.corps.angle_to(c))
		ok("bascule de 60° nette, sans osciller", dep < 0.12, "écart %.3f rad après 0,2 s" % dep)
		q = neuf(nom); v = Vector3.ZERO
		for i in 1200:
			v = q.pas(DT, q.vers(Quaternion(Vector3.RIGHT, -1.35)), q.pousse_max(), v)
		ok("vitesse de pointe réaliste", v.length() > 35 and v.length() < 85, "%.0f km/h" % (v.length() * 3.6))
	print("%d faute(s)" % fautes)
	quit(fautes)
