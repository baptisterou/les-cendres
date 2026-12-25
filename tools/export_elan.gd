extends SceneTree
# godot --headless -s tools/export_elan.gd -- sortie.txt [monde] : un monde du mode Élan pour tools/elan.cpp
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var n := Niveau.new(int(a[1]) if a.size() > 1 else 0)
	var ph := Elan.new()
	ph.installer(n)
	var l := []
	l.append(" ".join([n.depart.x, n.depart.y, n.but.position.x, n.but.position.y, n.but.end.x, n.but.end.y, n.pesanteur, 1.0 if n.lune else 0.0,
		n.vbond, n.vchute, n.aide_bas, n.aide_haut, n.aide_y.x, n.aide_y.y].map(_h)))
	l.append(str(ph.sax.size()))
	for i in ph.sax.size():
		l.append("%s %s %s %s %d" % [_h(ph.sax[i]), _h(ph.say[i]), _h(ph.sbx[i]), _h(ph.sby[i]), ph.smat[i]])
	l.append(str(ph.mobiles.size()))
	for m in ph.mobiles:
		l.append("%d %d %s %d" % [m.mat, 1 if m.friable else 0, " ".join([m.dx, m.dy, m.dx2, m.dy2, m.periode, m.phase, m.tour, m.tc, m.ts, m.cx, m.cy].map(_h)), m.segs.size() / 4])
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
	l.append(str(n.courants.size()))
	for c in n.courants:
		l.append(" ".join([c.x0, c.y0, c.x1, c.y1, c.ux, c.uy, c.force, c.periode, c.phase].map(_h)))
	var f := FileAccess.open(a[0], FileAccess.WRITE)
	f.store_string("\n".join(l) + "\n")
	f.close()
	quit()


# entier 64 bits de la représentation du flottant : aucune perte
func _h(v: float) -> String:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, v)
	return str(b.decode_s64(0))
