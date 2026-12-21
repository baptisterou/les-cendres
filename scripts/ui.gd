## Thème et petites fabriques d'interface.
extends RefCounted

const Pal = preload("res://scripts/pal.gd")


static func make_theme() -> Theme:
	var t := Theme.new()
	t.default_font_size = 30
	var normal := _box(Color(0.1, 0.085, 0.08, 0.92), Color(Pal.EMBER, 0.55))
	var hover := _box(Color(0.18, 0.12, 0.08, 0.95), Pal.EMBER)
	var pressed := _box(Color(0.35, 0.18, 0.06, 0.95), Pal.EMBER_HOT)
	var disabled := _box(Color(0.08, 0.07, 0.07, 0.8), Color(Pal.ASH, 0.6))
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", Pal.BONE)
	t.set_color("font_hover_color", "Button", Pal.EMBER_HOT)
	t.set_color("font_pressed_color", "Button", Pal.EMBER_HOT)
	t.set_color("font_disabled_color", "Button", Color(Pal.ASH_LIGHT, 0.6))
	t.set_color("font_color", "Label", Pal.BONE)
	t.set_color("font_outline_color", "Label", Color(0, 0, 0, 0.85))
	t.set_constant("outline_size", "Label", 6)
	t.set_stylebox("panel", "PanelContainer", _box(Color(0.06, 0.05, 0.05, 0.94), Color(Pal.EMBER, 0.35)))
	return t


static func _box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.set_corner_radius_all(6)
	s.content_margin_left = 22
	s.content_margin_right = 22
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	return s


static func label(text: String, size := 30, color := Pal.BONE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, cb: Callable, size := 32) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 84)
	b.pressed.connect(cb)
	return b


## Coût lisible : "8 ferraille · 3 bois"
static func cost_text(cost: Dictionary) -> String:
	var parts: Array = []
	for k in cost:
		parts.append("%d %s" % [cost[k], k])
	return " · ".join(parts)
