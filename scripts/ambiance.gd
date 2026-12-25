class_name Ambiance
extends Node3D
## Lumière, ciel, brouillard et caméra. Le lointain (Fond) vit dans une petite image à part,
## agrandie derrière le jeu : il est flou comme sur une photo, et ne coûte presque rien.

const DEMI := 0.28674538575880796      # tangente de 16 degrés, la moitié du champ
# une palette par monde, selon l'altitude
# haut, milieu, bas : ciel ; halo : astre et liserés ; sol : couleur du soleil ; ac, as : lumière du ciel et du sol
const PALETTES := [
	[
		{"y": 0.0, "haut": Color("4fb0d6"), "milieu": Color("ffdcb4"), "bas": Color("ffae7a"), "halo": Color("ffe2a8"), "sol": Color("ffeccc"), "e": 1.35, "ac": Color("a8b8e8"), "as": Color("e08a78"), "et": 0.0},
		{"y": 26.0, "haut": Color("2f93d8"), "milieu": Color("b4e4f2"), "bas": Color("ffe3b8"), "halo": Color("fff2cf"), "sol": Color("fff6e4"), "e": 1.45, "ac": Color("a4c4f4"), "as": Color("c08a90"), "et": 0.0},
		{"y": 48.0, "haut": Color("4e5fc4"), "milieu": Color("ff9a78"), "bas": Color("ffcf7f"), "halo": Color("ffb870"), "sol": Color("ffc088"), "e": 1.45, "ac": Color("b09ae0"), "as": Color("c8707c"), "et": 0.05},
		{"y": 64.0, "haut": Color("2c2f72"), "milieu": Color("a85a9c"), "bas": Color("ff8f6b"), "halo": Color("ff9a72"), "sol": Color("ffa890"), "e": 1.1, "ac": Color("8c84dc"), "as": Color("b0608c"), "et": 0.4},
		{"y": 80.0, "haut": Color("131a4a"), "milieu": Color("2d4f8c"), "bas": Color("5fb8b0"), "halo": Color("7fe8d0"), "sol": Color("d4e4ff"), "e": 1.05, "ac": Color("7c9cec"), "as": Color("4c78a8"), "et": 0.85},
		{"y": 104.0, "haut": Color("0a0d2c"), "milieu": Color("1d1f58"), "bas": Color("4b3a86"), "halo": Color("8a78d8"), "sol": Color("fff4dc"), "e": 1.1, "ac": Color("8a88e4"), "as": Color("6a4c9c"), "et": 1.0},
	],
	[
		{"y": 0.0, "haut": Color("2a93b4"), "milieu": Color("15648e"), "bas": Color("0a3560"), "halo": Color("86f0e4"), "sol": Color("c4fff6"), "e": 1.05, "ac": Color("6cc4dc"), "as": Color("2c4a8c"), "et": 0.0},
		{"y": 34.0, "haut": Color("3fb8cc"), "milieu": Color("1c80a8"), "bas": Color("0e4a7c"), "halo": Color("a0fff0"), "sol": Color("d8fff8"), "e": 1.15, "ac": Color("78d0e4"), "as": Color("2f5c9c"), "et": 0.0},
		{"y": 74.0, "haut": Color("b4faf0"), "milieu": Color("56ccd8"), "bas": Color("1f88b4"), "halo": Color("f4fff4"), "sol": Color("fffff0"), "e": 1.35, "ac": Color("98e4ec"), "as": Color("3c80b0"), "et": 0.0},
	],
	[
		{"y": 0.0, "haut": Color("5aa890"), "milieu": Color("2f7672"), "bas": Color("1a4450"), "halo": Color("fff0b0"), "sol": Color("fff0c0"), "e": 1.15, "ac": Color("8cc8b4"), "as": Color("3a5a6c"), "et": 0.0},
		{"y": 34.0, "haut": Color("a4dca4"), "milieu": Color("62b08c"), "bas": Color("2f7a70"), "halo": Color("fff4b8"), "sol": Color("fff4cc"), "e": 1.3, "ac": Color("a4d8b0"), "as": Color("4c7a70"), "et": 0.0},
		{"y": 58.0, "haut": Color("74c0e4"), "milieu": Color("ffeabc"), "bas": Color("9cd090"), "halo": Color("fff6cc"), "sol": Color("fff0cc"), "e": 1.4, "ac": Color("a8d0ec"), "as": Color("8c9870"), "et": 0.0},
		{"y": 82.0, "haut": Color("4c8ce0"), "milieu": Color("ffc89c"), "bas": Color("ff9f86"), "halo": Color("ffdca0"), "sol": Color("ffd4a0"), "e": 1.45, "ac": Color("a0b4f0"), "as": Color("d0847c"), "et": 0.0},
	],
	[
		{"y": 0.0, "haut": Color("342e70"), "milieu": Color("8c5a9c"), "bas": Color("ff9c7c"), "halo": Color("ffc48a"), "sol": Color("ffc8a0"), "e": 1.15, "ac": Color("a498d0"), "as": Color("c0808c"), "et": 0.15},
		{"y": 40.0, "haut": Color("10143c"), "milieu": Color("2c3478"), "bas": Color("6c5aa4"), "halo": Color("a898f0"), "sol": Color("e0dcff"), "e": 1.0, "ac": Color("8c98dc"), "as": Color("a87c98"), "et": 0.9},
		{"y": 66.0, "haut": Color("1c2a68"), "milieu": Color("7c5cac"), "bas": Color("f08c94"), "halo": Color("ffa890"), "sol": Color("ffd0b8"), "e": 1.15, "ac": Color("9c9ce4"), "as": Color("b87c98"), "et": 0.4},
		{"y": 86.0, "haut": Color("3c74cc"), "milieu": Color("ffb49c"), "bas": Color("ffdc9c"), "halo": Color("fff0b8"), "sol": Color("ffe8c0"), "e": 1.45, "ac": Color("98b0f4"), "as": Color("d08c84"), "et": 0.0},
	],
	[
		{"y": 0.0, "haut": Color("241636"), "milieu": Color("5c2740"), "bas": Color("c84a2c"), "halo": Color("ff8f4c"), "sol": Color("ffc09c"), "e": 1.05, "ac": Color("8474a8"), "as": Color("d0502c"), "et": 0.0},
		{"y": 40.0, "haut": Color("1e1030"), "milieu": Color("742838"), "bas": Color("e85a28"), "halo": Color("ff9a4c"), "sol": Color("ffb48c"), "e": 1.05, "ac": Color("7c689c"), "as": Color("e4582c"), "et": 0.0},
		{"y": 72.0, "haut": Color("180e2a"), "milieu": Color("5c1c38"), "bas": Color("ff6c2c"), "halo": Color("ffa85c"), "sol": Color("ffb898"), "e": 1.0, "ac": Color("7460a0"), "as": Color("f0602c"), "et": 0.0},
		{"y": 90.0, "haut": Color("141430"), "milieu": Color("4c2858"), "bas": Color("ff8048"), "halo": Color("ffc078"), "sol": Color("ffd0b0"), "e": 1.1, "ac": Color("8078c0"), "as": Color("f07040"), "et": 0.7},
	],
]

var monde := 0
var cam := Camera3D.new()
var env := Environment.new()
var soleil := DirectionalLight3D.new()
var fond := Fond.new()
var ecran := MeshInstance3D.new()
var grain: Texture2D = load("res://assets/grain.png")
var matieres: Array = []      # tous les matériaux qui suivent la lumière du moment
var _montre := -4.0           # secondes depuis la dernière mesure de fluidité


func construire(monde_: int, fluide: bool) -> void:
	monde = monde_
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_energy = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.4
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.fog_density = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.62
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 0.92
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.02
	env.adjustment_saturation = 0.98
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil.rotation_degrees = Vector3(-50, -32, 0)
	soleil.shadow_enabled = true
	soleil.shadow_bias = 0.09
	soleil.shadow_normal_bias = 3.0
	soleil.shadow_blur = 1.6
	soleil.shadow_opacity = 0.82
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_fade_start = 1.0
	add_child(soleil)
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = 32
	cam.near = 1.0
	cam.far = 260
	add_child(cam)
	add_child(fond)
	fond.construire(monde, self)
	ecran.mesh = QuadMesh.new()
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lointain.gdshader")
	m.set_shader_parameter("image", fond.get_texture())
	m.render_priority = -100
	ecran.material_override = m
	ecran.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ecran.position.z = -250
	cam.add_child(ecran)
	alleger(fluide)


## Matière du monde, accordée à la lumière du moment.
func matiere(regles := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/matiere.gdshader")
	m.set_shader_parameter("grain", grain)
	m.set_shader_parameter("caustique", 1.0 if monde == 1 else 0.0)
	m.set_shader_parameter("vent", 1.0)
	for k in regles:
		m.set_shader_parameter(k, regles[k])
	matieres.append(m)
	return m


## Voile de lumière additif.
func lueur(regles := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lueur.gdshader")
	m.set_shader_parameter("grain", grain)
	for k in regles:
		m.set_shader_parameter(k, regles[k])
	return m


func alleger(oui: bool) -> void:
	var v := get_viewport()
	v.scaling_3d_scale = 0.62 if oui else 1.0
	v.msaa_3d = Viewport.MSAA_DISABLED if oui else Viewport.MSAA_2X
	env.glow_enabled = not oui
	fond.finesse = 4.0 if oui else 2.4


## Si le téléphone peine, la finesse baisse d'un cran, sans rien demander.
func _process(dt: float) -> void:
	_montre += dt
	if _montre < 2.0 or not OS.has_feature("mobile"):
		return
	_montre = 0.0
	var v := get_viewport()
	if Engine.get_frames_per_second() < 50 and v.scaling_3d_scale > 0.6:
		v.scaling_3d_scale = maxf(0.6, v.scaling_3d_scale - 0.13)


func heure(y: float) -> Dictionary:
	var l: Array = PALETTES[monde]
	var i := 0
	while i < l.size() - 2 and l[i + 1].y < y:
		i += 1
	var a: Dictionary = l[i]
	var b: Dictionary = l[i + 1]
	var u := smoothstep(0.0, 1.0, clampf((y - a.y) / (b.y - a.y), 0.0, 1.0))
	var r := {}
	for k in a:
		r[k] = lerp(a[k], b[k], u)
	return r


func cadrer(foyer: Vector2, dist: float, secousse: Vector3, t: float) -> void:
	cam.position = Vector3(foyer.x + 0.6, foyer.y + dist * 0.085, dist) + secousse
	cam.look_at(Vector3(foyer.x, foyer.y, 0) + secousse)
	env.fog_depth_begin = dist + 4.0
	env.fog_depth_end = dist + 70.0
	soleil.directional_shadow_max_distance = dist + 14.0
	var taille := get_viewport().get_visible_rect().size
	var h := 250.0 * DEMI * 2.0 * 1.01
	ecran.scale = Vector3(h * taille.x / taille.y, h, 1)
	var q := heure(foyer.y)
	soleil.light_color = q.sol
	soleil.light_energy = q.e
	env.fog_light_color = q.bas.lerp(q.milieu, 0.55)
	env.background_color = q.bas
	for m in matieres:
		m.set_shader_parameter("lisere", q.halo)
		m.set_shader_parameter("amb_ciel", q.ac)
		m.set_shader_parameter("amb_sol", q.as)
		m.set_shader_parameter("ref_haut", q.haut.lerp(Color.WHITE, 0.35))
		m.set_shader_parameter("ref_bas", q.bas)
	fond.suivre(cam, q, foyer, taille, t)
