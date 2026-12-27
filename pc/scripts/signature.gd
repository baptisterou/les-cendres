class_name Signature
extends Control
## L'ouverture du studio : un diaphragme d'appareil photo s'ouvre sur le nom, SHOTZ GAMES.

var t := 0.0
var part := 0.0          # avancée du chargement, 0..1
var fini := false
signal finie

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(dt: float) -> void:
	t += minf(dt, 0.05)
	if t > 3.8 and not fini:
		fini = true
		finie.emit()
	queue_redraw()

func _draw() -> void:
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), Color(0.016, 0.020, 0.026))
	var c := s * 0.5 + Vector2(0, -70)
	var o := smoothstep(0.55, 1.35, t)
	var a := smoothstep(0.0, 0.25, t)
	var e := 1.0 - pow(1.0 - o, 3.0)
	var r := 118.0
	draw_circle(c, r * 1.02, Color(0.9, 0.92, 0.9, 0.05 * a))
	# lumière au centre du diaphragme
	for i in 14:
		draw_circle(c, r * e * (1.0 - i * 0.05), Color(1.0, 0.72, 0.34, 0.045 * e))
	var n := 7
	for i in n:                         # lames
		var an := i * TAU / n + e * 0.9
		var u := Vector2.from_angle(an)
		var v := Vector2.from_angle(an + TAU / n)
		var w := Vector2.from_angle(an + TAU / n * 0.5 + 0.55)
		var ouv := r * lerpf(0.03, 0.56, e)
		var l := PackedVector2Array([c + u * r, c + u.slerp(v, 0.5) * r, c + v * r, c + w.rotated(0.35) * ouv, c + w.rotated(-0.55) * ouv])
		draw_colored_polygon(l, Color(0.10 + 0.025 * (i % 3), 0.115 + 0.025 * (i % 3), 0.13 + 0.025 * (i % 3), a))
		draw_line(c + v * r, c + w.rotated(0.35) * ouv, Color(0.95, 0.96, 0.92, 0.45 * a), 1.6, true)
	draw_arc(c, r, 0, TAU, 128, Color(0.95, 0.96, 0.92, a), 5.0, true)
	draw_arc(c, r + 13, -PI / 2, -PI / 2 + TAU * part, 128, Color(1.0, 0.72, 0.34, 0.9), 2.5, true)
	var k := smoothstep(0.75, 1.6, t)
	var tx := "SHOTZ GAMES"
	var esp := lerpf(30.0, 15.0, 1.0 - pow(1.0 - k, 3.0))
	var l := 0.0
	for ch in tx:
		l += Style.gras.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x + esp
	var x := s.x * 0.5 - (l - esp) * 0.5
	for i in tx.length():
		var ch := tx[i]
		var ak := smoothstep(0.75 + i * 0.05, 1.25 + i * 0.05, t)
		draw_string(Style.gras, Vector2(x, c.y + r + 118), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 74, Color(0.96, 0.97, 0.94, ak))
		x += Style.gras.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, 74).x + esp
	draw_string(Style.fin, Vector2(0, c.y + r + 168), "présente", HORIZONTAL_ALIGNMENT_CENTER, s.x, 30, Color(1.0, 0.76, 0.42, smoothstep(1.7, 2.4, t)))
	for f in [0.15, 0.33, 0.51]:             # trois déclics
		if t > f and t < f + 0.06:
			draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, 0.10))
