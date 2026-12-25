extends SceneTree
# godot --headless -s tools/export_elan.gd -- sortie.txt : la montagne du mode Élan pour tools/elan.cpp
func _init() -> void:
	var n := Niveau.new()
	var ph := Elan.new()
	ph.installer(n)
	var l := []
	l.append(str(ph.sax.size()))
	for i in ph.sax.size():
		l.append("%s %s %s %s %d" % [_h(ph.sax[i]), _h(ph.say[i]), _h(ph.sbx[i]), _h(ph.sby[i]), ph.smat[i]])
	l.append(str(ph.mobiles.size()))
	for m in ph.mobiles:
		l.append("%d %s %s %s %s %d" % [m.mat, _h(m.dx), _h(m.dy), _h(m.periode), _h(m.phase), m.segs.size() / 4])
		for v in m.segs:
			l.append(_h(v))
	l.append(str(n.bulles.size()))
	for b in n.bulles:
		l.append(" ".join([b.x, b.y, b.dx, b.dy, b.periode, b.phase].map(_h)))
	l.append(str(n.oursins.size()))
	for b in n.oursins:
		l.append(" ".join([b.x, b.y, b.r, b.dx, b.dy, b.periode, b.phase].map(_h)))
	l.append(str(n.balises.size()))
	for b in n.balises:
		l.append("%s %s" % [_h(b.x), _h(b.y)])
	l.append(str(Niveau.COQUILLAGES.size()))
	for b in Niveau.COQUILLAGES:
		l.append("%s %s" % [_h(b.x), _h(b.y)])
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_string("\n".join(l) + "\n")
	f.close()
	quit()


# entier 64 bits de la représentation du flottant : aucune perte
func _h(v: float) -> String:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, v)
	return str(b.decode_s64(0))
