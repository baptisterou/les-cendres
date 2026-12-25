extends SceneTree
# godot --headless -s tools/verifier_elan.gd -- route.txt [monde] : rejoue dans le solveur du jeu l'ascension trouvée par tools/elan.cpp.
static func lire(s: String) -> float:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_s64(0, int(s))
	return b.decode_double(0)


func _init() -> void:
	var ph := Elan.new()
	var a := OS.get_cmdline_user_args()
	var niv := Niveau.new(int(a[1]) if a.size() > 1 else 0)
	ph.installer(niv)
	ph.placer(niv.depart.x, niv.depart.y)
	for i in 120:
		ph.avancer()
	var pire := 0.0
	var n := 0
	for l in FileAccess.get_file_as_string(a[0]).strip_edges().split("\n"):
		var c := l.split(" ")
		if c[0] != "0" or c[1] != "0":
			ph.bondir(lire(c[0]), lire(c[1]))
		for i in int(c[2]):
			ph.avancer()
		n += 1
		pire = maxf(pire, Vector2(ph.bx - float(c[3]), ph.by - float(c[4])).length())
	print("%d bonds, plus grand écart avec l'explorateur %.3f m, position finale %.2f %.2f, arrivé : %s" % [n, pire, ph.bx, ph.by, niv.arrive(ph.bx, ph.by)])
	quit()
