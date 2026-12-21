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


static func noise_tex(size := 256, freq := 0.012, seed := 7) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.seed = seed
	n.frequency = freq
	n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = n
	return t


static func shader_rect(path: String, params := {}) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k in params:
		m.set_shader_parameter(k, params[k])
	r.material = m
	return r


## Braises qui montent d'un feu.
static func embers(amount := 40, spread := 50.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = 2.6
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(spread, 8)
	p.direction = Vector2(0, -1)
	p.spread = 25.0
	p.gravity = Vector2(0, -30)
	p.initial_velocity_min = 40.0
	p.initial_velocity_max = 120.0
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.85, 0.5, 1.0))
	g.add_point(0.4, Color(1.0, 0.45, 0.15, 0.9))
	g.set_color(g.get_point_count() - 1, Color(0.9, 0.2, 0.1, 0.0))
	p.color_ramp = g
	p.material = add_material()
	return p


static func add_material() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m
