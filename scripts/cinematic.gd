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


func setup(l: Array, choices: Array = []) -> void:
	lines = l
	buttons = choices


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	add_child(Ash.new())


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
	if not finished_lines and t > per_line + lines[idx].length() * 0.03:
		_advance()
	queue_redraw()


func _draw() -> void:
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
