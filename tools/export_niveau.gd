extends SceneTree
# godot --headless -s tools/export_niveau.gd -- sortie.txt : segments pour tools/explore.cpp
func _init() -> void:
	var n := Niveau.new(true)
	var ph := Physique.new()
	ph.charger(n.pieces)
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE)
	f.store_line(str(ph.sax.size()))
	for i in ph.sax.size():
		f.store_line("%.17g %.17g %.17g %.17g %d".replace("%.17g", "%s") % [_h(ph.sax[i]), _h(ph.say[i]), _h(ph.sbx[i]), _h(ph.sby[i]), ph.smat[i]])
	f.store_line(str(ph.mobiles.size()))
	for m in ph.mobiles:
		f.store_line("%d %s %s %s %s %d" % [m.mat, _h(m.dx), _h(m.dy), _h(m.periode), _h(m.phase), m.segs.size() / 4])
		for v in m.segs:
			f.store_line(_h(v))
	f.close()
	quit()

# entier 64 bits de la représentation du flottant : aucune perte
func _h(v: float) -> String:
	var b := PackedByteArray()
	b.resize(8)
	b.encode_double(0, v)
	return str(b.decode_s64(0))
