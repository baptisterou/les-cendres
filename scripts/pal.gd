## Palette de l'univers : la couleur raconte l'histoire.
extends RefCounted

const VOID := Color("120f0e")
const ASH_DARK := Color("2a2624")
const ASH := Color("4a4440")
const ASH_LIGHT := Color("8c847a")
const BONE := Color("d9d2c5")
const EMBER := Color("ff9a3c")
const EMBER_HOT := Color("ffd27a")
const BLOOD_EMBER := Color("e8452c")
const MOSS := Color("4fd1b5")
const MOSS_DARK := Color("1f6b5c")
const CHAR := Color("0d0b0b")
const STEEL := Color("6d7078")
const RUST := Color("8a4b2a")
const WOOD := Color("5a4636")


static func radial(size: int, c: Color, falloff := 0.0) -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_color(1, Color(c.r, c.g, c.b, 0.0))
	if falloff > 0.0:
		g.add_point(falloff, Color(c.r, c.g, c.b, c.a * 0.35))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = size
	t.height = size
	return t


static func add_material() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m
