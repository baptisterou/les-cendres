## Bulle de voix : « NOM — réplique », quelques secondes, sans jamais bloquer le jeu.
extends Control

const Pal = preload("res://scripts/pal.gd")

var queue: Array = []
var current := {}
var t := 0.0
var cooldown := 0.0
var y_ratio := 0.80


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func say(who: String, line: String, color := Pal.MOSS, priority := false) -> void:
	if line == "":
		return
	var item := {"who": who, "line": line, "color": color}
	if priority:
		queue.push_front(item)
		if not current.is_empty() and t > 1.0:
			t = 0.0
			current = {}
	elif queue.size() < 3:
		queue.append(item)


func busy() -> bool:
	return not current.is_empty() or not queue.is_empty()


func _process(delta: float) -> void:
	size = get_viewport_rect().size
	if current.is_empty():
		cooldown -= delta
		if cooldown <= 0.0 and not queue.is_empty():
			current = queue.pop_front()
			t = 3.2 + current.line.length() * 0.03
	else:
		t -= delta
		if t <= 0.0:
			current = {}
			cooldown = 0.4
	queue_redraw()


func _draw() -> void:
	if current.is_empty():
		return
	var font := get_theme_default_font()
	var w := size.x - 80.0
	var y := size.y * y_ratio
	var alpha: float = clamp(t * 2.5, 0.0, 1.0)
	var who: String = current.who
	var line: String = current.line
	var col: Color = current.color
	var fs := 28
	var lines := _wrap(font, line, w - 40.0, fs)
	var h := 56.0 + lines.size() * 36.0
	draw_rect(Rect2(40, y - 20, w, h), Color(0.04, 0.035, 0.035, 0.78 * alpha))
	draw_rect(Rect2(40, y - 20, 5, h), Color(col, alpha))
	draw_string(font, Vector2(62, y + 12), who.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(col, alpha))
	for i in lines.size():
		draw_string(font, Vector2(62, y + 50 + i * 36), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Pal.BONE, alpha))


static func _wrap(font: Font, text: String, width: float, fs: int) -> Array:
	var out: Array = []
	var cur := ""
	for word in text.split(" "):
		var test := word if cur == "" else cur + " " + word
		if font.get_string_size(test, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > width and cur != "":
			out.append(cur)
			cur = word
		else:
			cur = test
	if cur != "":
		out.append(cur)
	return out
