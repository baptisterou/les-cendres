class_name Style
## Polices, couleurs et petits dessins partagés par les écrans.

const NOIR := Color(0.027, 0.035, 0.043)
const BLANC := Color(0.95, 0.96, 0.93)
const GRIS := Color(0.66, 0.70, 0.70)
const VERT := Color(0.24, 0.96, 0.76)
const ORANGE := Color(1.0, 0.66, 0.26)
const ROUGE := Color(1.0, 0.30, 0.24)
const ROSE := Color(1.0, 0.38, 0.62)
static var gras: Font = load("res://assets/fonts/barlow-condensed-700.ttf")
static var demi: Font = load("res://assets/fonts/barlow-condensed-600.ttf")
static var fin: Font = load("res://assets/fonts/barlow-condensed-500.ttf")
static var main_: Font = load("res://assets/fonts/caveat-600.ttf")

static func panneau(c: Color, bord := Color.TRANSPARENT, marge := 0.0, coin := 4) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(coin)
	s.set_content_margin_all(marge)
	if bord.a > 0.0:
		s.border_color = bord
		s.set_border_width_all(2)
	s.anti_aliasing = true
	return s

static func texte(t: String, taille: int, c := BLANC, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", f if f else demi)
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func bouton(t: String, taille := 34, accent := VERT, plein := false) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", gras)
	b.add_theme_font_size_override("font_size", taille)
	var n := panneau(accent if plein else Color(0.04, 0.055, 0.065, 0.78), Color.TRANSPARENT if plein else Color(1, 1, 1, 0.16), 0)
	n.content_margin_left = taille * 0.75; n.content_margin_right = taille * 0.75
	n.content_margin_top = taille * 0.30; n.content_margin_bottom = taille * 0.34
	var p := n.duplicate() as StyleBoxFlat
	p.bg_color = accent.lightened(0.25) if plein else Color(accent, 0.45)
	b.add_theme_stylebox_override("normal", n)
	b.add_theme_stylebox_override("hover", n)
	b.add_theme_stylebox_override("pressed", p)
	var g := n.duplicate() as StyleBoxFlat
	g.bg_color = Color(0.1, 0.11, 0.12, 0.6)
	b.add_theme_stylebox_override("disabled", g)
	for k in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, NOIR if plein else BLANC)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.35))
	return b

static func etoile(ci: CanvasItem, c: Vector2, r: float, coul: Color) -> void:
	var p := PackedVector2Array()
	for i in 10:
		var a := -PI / 2 + i * PI / 5
		p.append(c + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(p, coul)
