## Écran titre.
extends Control

signal start_city(new_game: bool)
signal start_expedition
signal start_campagne(new_game: bool)
signal start_colonie(new_game: bool)

const Pal = preload("res://scripts/pal.gd")
const UI = preload("res://scripts/ui.gd")
const Ash = preload("res://scripts/ash.gd")
const City = preload("res://scripts/city.gd")

var t := 0.0
var glow: Texture2D


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	glow = Pal.radial(512, Color.WHITE, 0.2)
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(_draw_bg.bind(bg))
	add_child(bg)
	var glow_node := Control.new()
	glow_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	glow_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glow_node.material = Pal.add_material()
	glow_node.draw.connect(_draw_glow.bind(glow_node))
	add_child(glow_node)
	var ash := Ash.new()
	ash.embers = true
	add_child(ash)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 70
	box.offset_right = -70
	box.offset_top = 210
	box.offset_bottom = -90
	box.add_theme_constant_override("separation", 12)
	add_child(box)
	var title := UI.label("LES CENDRES", 92, Pal.BONE)
	box.add_child(title)
	box.add_child(UI.label("Il neige de la cendre depuis quarante ans.\nGarde le feu allumé.", 28, Color(Pal.BONE, 0.7)))
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(spacer)
	if City.has_save():
		box.add_child(UI.button("GRISAILLE · CONTINUER", func(): start_city.emit(false), 36))
		box.add_child(UI.button("NOUVELLE VILLE", func(): start_city.emit(true), 22))
	else:
		box.add_child(UI.button("GRISAILLE", func(): start_city.emit(true), 38))
	box.add_child(UI.label("La ville ouverte. Immense, vivante, jamais la même.", 22, Color(Pal.BONE, 0.55)))
	if GS.has_save(GS.Mode.CAMPAGNE):
		box.add_child(UI.button("CAMPAGNE · CONTINUER", func(): start_campagne.emit(false), 26))
		box.add_child(UI.button("NOUVELLE CAMPAGNE", func(): start_campagne.emit(true), 24))
	else:
		box.add_child(UI.button("CAMPAGNE", func(): start_campagne.emit(true), 26))
	box.add_child(UI.button("EXPÉDITION", func(): start_expedition.emit(), 28))
	if GS.has_save(GS.Mode.COLONIE):
		box.add_child(UI.button("COLONIE · CONTINUER", func(): start_colonie.emit(false), 28))
	else:
		box.add_child(UI.button("COLONIE", func(): start_colonie.emit(true), 28))


func _process(delta: float) -> void:
	t += delta
	for c in get_children():
		if c is Control and c.material != null:
			c.queue_redraw()
	if get_child_count() > 0:
		get_child(0).queue_redraw()


func _draw_bg(c: Control) -> void:
	var s := c.size
	c.draw_rect(Rect2(Vector2.ZERO, s), Pal.VOID)
	# Horizon de ruines.
	var base := s.y * 0.56
	var x := 0.0
	var i := 0
	while x < s.x:
		var w := 40.0 + fmod(i * 37.0, 70.0)
		var h := 60.0 + fmod(i * 53.0, 160.0)
		c.draw_rect(Rect2(x, base - h, w - 6, h + 400), Pal.CHAR)
		x += w
		i += 1
	c.draw_rect(Rect2(0, base, s.x, s.y), Pal.ASH_DARK)
	# Feu au pied des ruines.
	var p := Vector2(s.x / 2, base + 90)
	for k in 3:
		var col: Color = [Pal.BLOOD_EMBER, Pal.EMBER, Pal.EMBER_HOT][k]
		var sc := 1.0 - k * 0.3
		var pts := PackedVector2Array()
		for j in 7:
			var xx := -50.0 + j * 16.6
			var hh := 0.0 if j == 0 or j == 6 else (70.0 + 40.0 * sin(t * 6.0 + j * 1.9 + k)) * (1.0 - absf(j - 3) / 4.0)
			pts.append(p + Vector2(xx * sc, -hh * sc))
		pts.append(p + Vector2(0, 12))
		c.draw_colored_polygon(pts, col)
	# Silhouettes de Calcinés au loin.
	for k in 5:
		var q := Vector2(80 + k * 140 + sin(t * 0.3 + k) * 10, base - 6)
		c.draw_colored_polygon(PackedVector2Array([q + Vector2(-12, 0), q + Vector2(-9, -34), q + Vector2(0, -42), q + Vector2(9, -34), q + Vector2(12, 0)]), Color(0, 0, 0))
		c.draw_circle(q + Vector2(-3, -33), 2, Pal.BLOOD_EMBER)
		c.draw_circle(q + Vector2(3, -33), 2, Pal.BLOOD_EMBER)


func _draw_glow(c: Control) -> void:
	var s := c.size
	var r := 520.0 * (0.95 + 0.05 * sin(t * 7.0))
	c.draw_texture_rect(glow, Rect2(Vector2(s.x / 2, s.y * 0.56 + 60) - Vector2(r, r), Vector2(r, r) * 2), false, Color(Pal.EMBER, 0.6))
	c.draw_texture_rect(glow, Rect2(Vector2(s.x / 2, 270) - Vector2(380, 120), Vector2(760, 240)), false, Color(Pal.EMBER, 0.18))
