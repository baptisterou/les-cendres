extends SceneTree
# godot --headless -s tools/verifier_route.gd -- route.txt [vitesse] : rejoue la partie de l'explorateur dans le solveur du jeu.
static func lire(s: String) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_s64(0, int(s))
	return b.decode_double(0)


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var vd := float(a[1]) if a.size() > 1 else 6.0
	var n := Niveau.new(true)
	var ph := Physique.new()
	ph.charger(n.pieces)
	ph.placer(Niveau.DEPART.x, Niveau.DEPART.y)
	var pire := 0.0
	var i := 0
	for l in FileAccess.get_file_as_string(a[0]).strip_edges().split("\n"):
		var c := l.split(" ")
		var tx := lire(c[0])
		var ty := lire(c[1])
		for k in int(c[2]):
			var ex: float = tx - ph.cx
			var ey: float = ty - ph.cy
			var d := sqrt(ex * ex + ey * ey)
			if d > vd / 60.0:
				ex = ex * (vd / 60.0) / d
				ey = ey * (vd / 60.0) / d
			ph.tx = ph.cx + ex
			ph.ty = ph.cy + ey
			ph.pas()
		var e := maxf(absf(ph.bx - float(c[3])), absf(ph.by - float(c[4])))
		if e > 1e-9 and pire <= 1e-9:
			print("premier écart %s à l'action %d image %d pos %s %s" % [e, i, ph.image, ph.bx, ph.by])
		pire = maxf(pire, e)
		i += 1
	print("pire écart %s, position finale %.2f %.2f, arrivé : %s, %.1f s de jeu" % [pire, ph.bx, ph.by, Niveau.est_arrive(ph.bx, ph.by), ph.image / 60.0])
	quit()
