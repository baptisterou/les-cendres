class_name Courbe
extends Control
## Bénéfice des dernières nuits, en bâtons.

var valeurs: Array = []


func _init(h: Array) -> void:
	valeurs = h.slice(-14)
	custom_minimum_size = Vector2(0, 150)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	if valeurs.is_empty():
		return
	var ma := 1.0
	var mi := 0.0
	for v in valeurs:
		ma = maxf(ma, v.t)
		mi = minf(mi, v.t)
	var h := size.y - 30.0
	var zero := h * ma / (ma - mi)
	var l := size.x / maxi(8, valeurs.size())
	var f := get_theme_default_font()
	for i in valeurs.size():
		var v: float = valeurs[i].t
		var y := v / (ma - mi) * h
		var r := Rect2(i * l + 5, zero - y if v >= 0 else zero, l - 10, maxf(3.0, absf(y)))
		var s := StyleBoxFlat.new()
		s.bg_color = Color("f6c560") if v >= 0 else Color("ff6b6b")
		if i < valeurs.size() - 1:
			s.bg_color = s.bg_color.darkened(0.22)
		s.set_corner_radius_all(5)
		draw_style_box(s, r)
		draw_string(f, Vector2(i * l, size.y - 4), str(int(valeurs[i].n)), HORIZONTAL_ALIGNMENT_CENTER, l, 19, Color("b8a6d8"))
	draw_line(Vector2(0, zero), Vector2(size.x, zero), Color(1, 1, 1, 0.25), 2)
