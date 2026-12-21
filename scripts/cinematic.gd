## Quelques lignes qui apparaissent une à une. Un toucher passe à la suivante.
extends Control

signal done

const Pal = preload("res://scripts/pal.gd")
const Ash = preload("res://scripts/ash.gd")

var lines: Array = []
var buttons: Array = []  # [{label, cb}] affichés à la fin, sinon fin automatique
var idx := 0
var t := 0.0
var per_line := 2.6
var finished_lines := false
var scenes: Array = []  # une illustration par ligne (optionnel)
var glow: Texture2D
var total_t := 0.0


func setup(l: Array, choices: Array = [], sc: Array = []) -> void:
	lines = l
	buttons = choices
	scenes = sc
	if not sc.is_empty():
		per_line = 4.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	glow = Pal.radial(256, Color.WHITE, 0.2)
	var art := Control.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.draw.connect(_draw_art.bind(art))
	add_child(art)
	var glow_node := Control.new()
	glow_node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow_node.material = Pal.add_material()
	glow_node.draw.connect(_draw_art_glow.bind(glow_node))
	add_child(glow_node)
	var ash := Ash.new()
	add_child(ash)
	# Le texte passe au-dessus de l'illustration.
	var text := Control.new()
	text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.draw.connect(_draw_text.bind(text))
	add_child(text)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed or event is InputEventMouseButton and event.pressed:
		_advance()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_advance()


func _advance() -> void:
	if finished_lines:
		return
	if t < 0.5:
		return
	idx += 1
	t = 0.0
	if idx >= lines.size():
		_finish()


func _finish() -> void:
	finished_lines = true
	idx = lines.size() - 1
	if buttons.is_empty():
		done.emit()
		return
	const UI = preload("res://scripts/ui.gd")
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left = 60
	box.offset_right = -60
	box.offset_top = -330
	box.offset_bottom = -80
	box.add_theme_constant_override("separation", 20)
	add_child(box)
	for b in buttons:
		box.add_child(UI.button(b.label, b.cb, 30))


func _process(delta: float) -> void:
	t += delta
	total_t += delta
	for c in get_children():
		if c is Control:
			c.queue_redraw()
	if not finished_lines and t > per_line + lines[idx].length() * 0.03:
		_advance()
	queue_redraw()


func _draw_text(c: Control) -> void:
	if scenes.is_empty():
		return
	var font := get_theme_default_font()
	var i := mini(idx, lines.size() - 1)
	var line: String = lines[i]
	var a := clampf(t * 1.2, 0.0, 1.0)
	var title := line == line.to_upper() and line.length() > 3
	var col := Pal.EMBER_HOT if line.begins_with("...") or title else Pal.BONE
	var sz := c.size
	var y := sz.y * (0.45 if title else 0.76)
	if not title:
		c.draw_rect(Rect2(0, y - 70, sz.x, 220), Color(0, 0, 0, 0.45 * a))
	c.draw_multiline_string(font, Vector2(50, y), line, HORIZONTAL_ALIGNMENT_CENTER, sz.x - 100, 44 if title else 36, 4, Color(col, a))
	if not finished_lines:
		c.draw_string(font, Vector2(0, sz.y - 50), "toucher pour continuer", HORIZONTAL_ALIGNMENT_CENTER, sz.x, 20, Color(Pal.BONE, 0.3))


func _scene() -> String:
	if scenes.is_empty():
		return ""
	return scenes[mini(idx, scenes.size() - 1)]


## Lent travelling : l'image respire.
func _cam() -> Vector2:
	return Vector2(sin(total_t * 0.15) * 20.0, t * -6.0)


func _draw_art(c: Control) -> void:
	var s := c.size
	var o := _cam()
	var fade := clampf(t * 1.5, 0.0, 1.0)
	match _scene():
		"sky":
			for i in 16:
				var k := i / 16.0
				c.draw_rect(Rect2(0, s.y * k * 0.7, s.x, s.y * 0.05 + 2), Pal.BLOOD_EMBER.lerp(Color("2a0a08"), k).darkened(0.2))
			c.draw_rect(Rect2(0, s.y * 0.7, s.x, s.y * 0.3), Color("120806"))
			for i in 14:
				var x := fmod(i * 97.0 + total_t * 60.0, s.x + 200) - 100
				var y := fmod(i * 53.0 + total_t * 140.0, s.y * 0.7)
				c.draw_line(Vector2(x, y), Vector2(x - 40, y - 120), Color(Pal.EMBER_HOT, 0.7), 3)
			_skyline(c, s.y * 0.7, o, Color("0b0504"))
		"snow", "dying":
			c.draw_rect(Rect2(Vector2.ZERO, s), Color("3a3633") if _scene() == "snow" else Color("161312"))
			_skyline(c, s.y * 0.62, o * 0.5, Color("25211f"))
			c.draw_rect(Rect2(0, s.y * 0.62, s.x, s.y), Color("8c847a") if _scene() == "snow" else Color("2a2624"))
			if _scene() == "dying":
				_fire(c, Vector2(s.x / 2, s.y * 0.62) + o, 0.35)
				for k in 4:
					var sp := Vector2(s.x / 2 + sin(total_t + k) * 30, s.y * 0.55 - k * 60 - fmod(total_t * 30, 60))
					c.draw_circle(sp, 26 + k * 8, Color(0.5, 0.5, 0.5, 0.12))
			else:
				for k in 3:
					var tx := 120.0 + k * 230 + o.x
					c.draw_line(Vector2(tx, s.y * 0.62), Vector2(tx, s.y * 0.48), Color("1d1a18"), 8)
					c.draw_line(Vector2(tx, s.y * 0.53), Vector2(tx - 30, s.y * 0.47), Color("1d1a18"), 4)
		"march":
			c.draw_rect(Rect2(Vector2.ZERO, s), Color("0e0c0c"))
			c.draw_rect(Rect2(0, s.y * 0.55, s.x, s.y), Color("1b1816"))
			for row in 6:
				var y := s.y * 0.55 + row * row * 14.0 + 10
				var sc := 0.4 + row * 0.25
				for i in 14:
					var x := fmod(i * 61.0 + row * 37.0 + total_t * (8 + row * 3), s.x + 80) - 40
					_calcine(c, Vector2(x, y) + o * sc, 14 * sc)
		"fire", "ember":
			c.draw_rect(Rect2(Vector2.ZERO, s), Color("0d0a09"))
			if _scene() == "fire":
				c.draw_rect(Rect2(0, s.y * 0.6, s.x, s.y), Color("1a1513"))
				_fire(c, Vector2(s.x / 2, s.y * 0.6) + o, 1.0)
				for k in 5:
					var a := PI + 0.4 + k * 0.55
					var q := Vector2(s.x / 2, s.y * 0.6) + Vector2(cos(a) * 170, sin(a) * -40 + 30) + o
					c.draw_colored_polygon(PackedVector2Array([q + Vector2(-20, 40), q + Vector2(-12, -10), q + Vector2(12, -10), q + Vector2(20, 40)]), Color("060505"))
					c.draw_circle(q + Vector2(0, -20), 13, Color("060505"))
			else:
				var hc := Vector2(s.x / 2, s.y * 0.48) + o * 0.3
				c.draw_colored_polygon(PackedVector2Array([hc + Vector2(-170, 40), hc + Vector2(-60, 70), hc + Vector2(60, 70), hc + Vector2(170, 40), hc + Vector2(120, 120), hc + Vector2(-120, 120)]), Color("2a1d17"))
				c.draw_circle(hc + Vector2(0, 30), 20, Pal.EMBER_HOT)
				c.draw_circle(hc + Vector2(0, 30), 12, Color.WHITE)
		"radio":
			c.draw_rect(Rect2(Vector2.ZERO, s), Color("0f0d0d"))
			var base := Vector2(s.x / 2, s.y * 0.7) + o
			c.draw_line(base + Vector2(-90, 0), base + Vector2(0, -420), Pal.STEEL, 6)
			c.draw_line(base + Vector2(90, 0), base + Vector2(0, -420), Pal.STEEL, 6)
			for k in 6:
				var y := -k * 70.0
				c.draw_line(base + Vector2(-90 + k * 15, y), base + Vector2(90 - k * 15, y), Pal.STEEL, 3)
			for k in 3:
				var r := fmod(total_t * 80 + k * 90, 270)
				c.draw_arc(base + Vector2(0, -420), r, 0, TAU, 48, Color(Pal.EMBER_HOT, 1.0 - r / 270.0), 3)
		"road":
			c.draw_rect(Rect2(Vector2.ZERO, s), Color("2e2a27"))
			c.draw_colored_polygon(PackedVector2Array([Vector2(s.x * 0.45, s.y * 0.4), Vector2(s.x * 0.55, s.y * 0.4), Vector2(s.x, s.y), Vector2(0, s.y)]), Color("1c1917"))
			c.draw_rect(Rect2(0, 0, s.x, s.y * 0.4), Color("4a4440"))
			var cart := Vector2(s.x / 2, s.y * 0.66 - t * 8.0) + o
			c.draw_rect(Rect2(cart - Vector2(50, 20), Vector2(100, 40)), Pal.WOOD)
			c.draw_circle(cart + Vector2(-34, 24), 14, Color("140f0c"))
			c.draw_circle(cart + Vector2(34, 24), 14, Color("140f0c"))
			_fire(c, cart + Vector2(0, -18), 0.3)
			for k in 4:
				var q := cart + Vector2(-110 + k * 70, 70 + (k % 2) * 30)
				c.draw_colored_polygon(PackedVector2Array([q + Vector2(-12, 30), q + Vector2(-8, -6), q + Vector2(8, -6), q + Vector2(12, 30)]), Color("0d0b0a"))
				c.draw_circle(q + Vector2(0, -14), 9, Color("0d0b0a"))
		"title":
			c.draw_rect(Rect2(Vector2.ZERO, s), Color("080606"))
	# Fondu d'entrée de chaque plan.
	c.draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, 1.0 - fade))


func _draw_art_glow(c: Control) -> void:
	var s := c.size
	var o := _cam()
	match _scene():
		"fire":
			c.draw_texture_rect(glow, Rect2(Vector2(s.x / 2, s.y * 0.58) + o - Vector2(380, 380), Vector2(760, 760)), false, Color(Pal.EMBER, 0.7))
		"dying":
			c.draw_texture_rect(glow, Rect2(Vector2(s.x / 2, s.y * 0.6) + o - Vector2(150, 150), Vector2(300, 300)), false, Color(Pal.BLOOD_EMBER, 0.4 + 0.15 * sin(total_t * 3.0)))
		"ember":
			var hc := Vector2(s.x / 2, s.y * 0.48 + 30) + o * 0.3
			var pulse := 0.8 + 0.2 * sin(total_t * 2.0)
			c.draw_texture_rect(glow, Rect2(hc - Vector2(260, 260) * pulse, Vector2(520, 520) * pulse), false, Color(Pal.EMBER, 0.9))
		"march":
			c.draw_texture_rect(glow, Rect2(Vector2(s.x * 0.5, s.y * 0.52) - Vector2(500, 200), Vector2(1000, 400)), false, Color(Pal.EMBER, 0.25))
		"sky":
			c.draw_texture_rect(glow, Rect2(Vector2(s.x * 0.5, s.y * 0.65) - Vector2(600, 300), Vector2(1200, 600)), false, Color(Pal.BLOOD_EMBER, 0.5))
		"road":
			var cart := Vector2(s.x / 2, s.y * 0.66 - t * 8.0) + o
			c.draw_texture_rect(glow, Rect2(cart - Vector2(120, 140), Vector2(240, 240)), false, Color(Pal.EMBER, 0.6))


func _skyline(c: Control, base: float, o: Vector2, col: Color) -> void:
	var x := -40.0 + o.x
	var i := 0
	while x < size.x + 40:
		var w := 40.0 + fmod(i * 37.0, 70.0)
		var h := 60.0 + fmod(i * 53.0, 200.0)
		c.draw_rect(Rect2(x, base - h, w - 5, h), col)
		x += w
		i += 1


func _fire(c: Control, p: Vector2, sc: float) -> void:
	for k in 3:
		var col: Color = [Pal.BLOOD_EMBER, Pal.EMBER, Pal.EMBER_HOT][k]
		var s := (1.0 - k * 0.3) * sc
		var pts := PackedVector2Array()
		for j in 7:
			var x := -60.0 + j * 20.0
			var h := 0.0 if j == 0 or j == 6 else (90.0 + 50.0 * sin(total_t * 6.0 + j * 1.9 + k)) * (1.0 - absf(j - 3) / 4.0)
			pts.append(p + Vector2(x * s, -h * s))
		pts.append(p + Vector2(0, 14 * s))
		c.draw_colored_polygon(pts, col)


func _calcine(c: Control, p: Vector2, r: float) -> void:
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.7, r), p + Vector2(-r * 0.8, 0), p + Vector2(-r * 0.4, -r * 0.8), p + Vector2(0, -r), p + Vector2(r * 0.4, -r * 0.8), p + Vector2(r * 0.8, 0), p + Vector2(r * 0.7, r)]), Color("050404"))
	c.draw_circle(p + Vector2(-r * 0.2, -r * 0.6), maxf(1.2, r * 0.09), Pal.BLOOD_EMBER)
	c.draw_circle(p + Vector2(r * 0.2, -r * 0.6), maxf(1.2, r * 0.09), Pal.BLOOD_EMBER)


func _draw() -> void:
	if not scenes.is_empty():
		return
	var font := get_theme_default_font()
	var y0 := size.y * 0.28
	for i in idx + 1:
		if i >= lines.size():
			break
		var a := 1.0 if i < idx else clampf(t * 1.5, 0.0, 1.0)
		var line: String = lines[i]
		var col := Pal.EMBER_HOT if line.begins_with("...") else Pal.BONE
		if i < idx:
			a *= 0.45
		draw_multiline_string(font, Vector2(60, y0 + i * 120), line, HORIZONTAL_ALIGNMENT_CENTER, size.x - 120, 34, 3, Color(col, a))
	if not finished_lines:
		draw_string(font, Vector2(0, size.y - 60), "toucher pour continuer", HORIZONTAL_ALIGNMENT_CENTER, size.x, 20, Color(Pal.BONE, 0.3))
