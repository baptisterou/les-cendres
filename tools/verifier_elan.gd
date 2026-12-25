extends SceneTree
# godot --headless -s tools/verifier_elan.gd -- route.txt : rejoue dans le solveur du jeu l'ascension trouvée par tools/elan.cpp.
static func lire(s: String) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_s64(0, int(s))
	return b.decode_double(0)


func _init() -> void:
	var ph := Elan.new()
	ph.installer(Niveau.new())
	ph.placer(Niveau.DEPART.x, Niveau.DEPART.y)
	for i in 120:
		ph.avancer()
	var pire := 0.0
	var n := 0
	for l in FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]).strip_edges().split("\n"):
		var c := l.split(" ")
		ph.bondir(lire(c[0]), lire(c[1]))
		for i in int(c[2]):
			ph.avancer()
		n += 1
		pire = maxf(pire, Vector2(ph.bx - float(c[3]), ph.by - float(c[4])).length())
	print("%d bonds, plus grand écart avec l'explorateur %.3f m, position finale %.2f %.2f, arrivé : %s" % [n, pire, ph.bx, ph.by, Niveau.est_arrive(ph.bx, ph.by)])
	var t := Time.get_ticks_usec()
	for i in 50:
		ph.predire(0.7, 0.7, 1.2)
	print("prévision de trajectoire : %.2f ms" % ((Time.get_ticks_usec() - t) / 50000.0))
	quit()
