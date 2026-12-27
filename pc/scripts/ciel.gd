class_name Ciel
extends Node3D
## L'heure, le soleil, la lune, les nuages, la pluie et l'image.

const TEMPS := {   # couverture, voile gris, brume, pluie, vent
	"clair": [0.30, 0.0, 0.7, 0.0, 0.25],
	"nuages": [0.50, 0.0, 1.0, 0.0, 0.35],
	"couvert": [0.78, 0.45, 1.7, 0.0, 0.5],
	"brume": [0.42, 0.25, 7.0, 0.0, 0.08],
	"pluie": [0.88, 0.80, 2.8, 0.75, 0.65],
	"orage": [0.96, 0.85, 3.2, 1.0, 1.0],
}
const DUREE_JOUR := 48.0 * 60.0          # secondes réelles pour 24 heures

var heure := 17.4
var avance := true
var meteo := "clair"
var env := Environment.new()
var soleil := DirectionalLight3D.new()
var ouverture := 1.0                    # part de ciel visible autour du drone, 0 à 1
var expo := 0.4
var mat: ShaderMaterial
var nuit := 0.0
var etat: Array = [0.3, 0.0, 0.7, 0.0, 0.25]
var eclair := 0.0
var dedans := 0.0                        # 1 : sous un toit, la pluie se tait
var _prochain := 9.0
var _t := 0.0

signal foudre(retard: float)

func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://shaders/ciel.gdshader")
	var o := FileAccess.get_file_as_bytes("res://assets/monde/nuages.bin")
	var tr: Array[Image] = []
	for z in 96:
		tr.append(Image.create_from_data(96, 96, false, Image.FORMAT_RG8, o.slice(z * 96 * 96 * 2, (z + 1) * 96 * 96 * 2)))
	var b := ImageTexture3D.new()
	b.create(Image.FORMAT_RG8, 96, 96, 96, false, tr)
	mat.set_shader_parameter("bruit", b)
	var s := Sky.new()
	s.sky_material = mat
	s.process_mode = Sky.PROCESS_MODE_REALTIME
	s.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = s
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.0
	env.ssao_light_affect = 0.08
	env.glow_enabled = true
	# bloom de cinéma : large, doux, nourri par les hautes lumières (soleil sur l'eau, lampes, néons)
	env.glow_intensity = 0.72
	env.glow_strength = 1.0
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.05
	env.glow_hdr_scale = 2.4
	env.glow_hdr_luminance_cap = 14.0
	for niv in [[1, 0.0], [2, 0.6], [3, 1.0], [4, 0.9], [5, 0.75], [6, 0.55], [7, 0.3]]:      # niveaux 1 à 7
		env.set_glow_level(niv[0] - 1, niv[1])
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = 0.25
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.25
	env.volumetric_fog_enabled = true
	env.volumetric_fog_length = 150.0
	env.volumetric_fog_detail_spread = 2.2
	env.volumetric_fog_anisotropy = 0.62
	env.volumetric_fog_ambient_inject = 0.12
	env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.adjustment_saturation = 1.14
	env.adjustment_color_correction = etalonnage()
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	soleil.directional_shadow_max_distance = 900.0
	soleil.directional_shadow_split_1 = 0.03
	soleil.directional_shadow_split_2 = 0.10
	soleil.directional_shadow_split_3 = 0.32
	soleil.directional_shadow_blend_splits = true
	soleil.directional_shadow_fade_start = 0.85
	soleil.shadow_normal_bias = 1.4
	soleil.shadow_bias = 0.06
	soleil.light_angular_distance = 0.53
	soleil.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(soleil)
	applique()
	expo = cible_expo()
	env.tonemap_exposure = expo

## L'œil s'ouvre dans le noir et se ferme au soleil.
func cible_expo() -> float:
	var s := direction(heure)
	var plein: float = 3.2 * smoothstep(-0.02, 0.55, s.y) * (1.0 - 0.62 * etat[1]) + 0.55 * smoothstep(-0.16, 0.10, s.y) + 0.045
	var m: float = plein * lerpf(0.045, 1.0, pow(ouverture, 1.3))
	return clampf(0.80 / pow(m, 0.72), 0.30, 14.0)

static func direction(h: float) -> Vector3:
	# le soleil se lève à l'est vers 6 h 30, culmine au sud, se couche sur la mer à l'ouest vers 20 h
	var a := (h - 13.25) / 24.0 * TAU
	var lat := deg_to_rad(47.0)
	var dec := deg_to_rad(9.0)
	var y := sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(a)
	var sud := -cos(lat) * sin(dec) + sin(lat) * cos(dec) * cos(a)
	var ouest := cos(dec) * sin(a)
	return Vector3(-ouest, y, sud).normalized()

## Couleur du soleil après sa traversée de l'air.
static func filtre(y: float) -> Vector3:
	var m := 1.0 / (maxf(y, 0.0) + 0.15 * pow(93.9 - rad_to_deg(acos(clampf(y, -1, 1))), -1.253)) if y > -0.05 else 40.0
	m = minf(m, 38.0)
	return Vector3(exp(-0.052 * m - 0.012 * m), exp(-0.123 * m - 0.03 * m), exp(-0.272 * m - 0.02 * m)) * smoothstep(-0.055, 0.03, y)

func pose_meteo(nom: String, tout_de_suite := false) -> void:
	meteo = nom
	if tout_de_suite:
		etat = TEMPS[nom].duplicate()
		applique()

func _process(dt: float) -> void:
	_t += dt
	if avance:
		heure = fmod(heure + dt / DUREE_JOUR * 24.0, 24.0)
	for i in 5:
		etat[i] = move_toward(etat[i], TEMPS[meteo][i], dt * [0.02, 0.025, 0.16, 0.03, 0.03][i])
	eclair = maxf(0.0, eclair - dt * 5.0)
	if meteo == "orage" and etat[3] > 0.7:
		_prochain -= dt
		if _prochain < 0.0:
			_prochain = randf_range(4.0, 16.0)
			eclair = 1.0
			foudre.emit(randf_range(0.4, 4.0))
	var x := cible_expo()
	expo = lerpf(expo, x, 1.0 - exp(-dt * (2.8 if x < expo else 1.1)))
	env.tonemap_exposure = expo
	mat.set_shader_parameter("trame", fmod(Engine.get_frames_drawn() * 0.618034, 1.0))
	applique()

func applique() -> void:
	var s := direction(heure)
	var l := direction(fmod(heure + 11.2, 24.0))
	nuit = smoothstep(0.03, -0.14, s.y)
	var f := filtre(s.y)
	var gris: float = 1.0 - 0.93 * etat[1]
	var jour := s.y > -0.045
	var d := s if jour else l
	var c := f * 7.0 * gris if jour else Vector3(0.62, 0.78, 1.0) * 0.085 * smoothstep(0.0, 0.2, l.y) * gris * smoothstep(-0.045, -0.12, s.y)
	var e := maxf(c.x, maxf(c.y, c.z))
	soleil.light_energy = maxf(e, 0.0001)
	soleil.light_color = Color(c.x / e, c.y / e, c.z / e).linear_to_srgb() if e > 0.0 else Color.WHITE
	soleil.light_volumetric_fog_energy = 1.6 if jour else 3.0
	d.y = maxf(d.y, 0.035)
	soleil.basis = Basis.looking_at(-d.normalized(), Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT)
	mat.set_shader_parameter("soleil", s)
	mat.set_shader_parameter("lune", l)
	mat.set_shader_parameter("temps", _t + heure * 3600.0 * 0.12)
	mat.set_shader_parameter("couverture", etat[0])
	mat.set_shader_parameter("voile", etat[1])
	mat.set_shader_parameter("coul_soleil", f * 7.0 if jour else Vector3(0.05, 0.065, 0.085) * smoothstep(-0.045, -0.12, s.y))
	mat.set_shader_parameter("eclair", eclair)
	env.fog_density = 0.000085 * etat[2]
	env.fog_height = 30.0
	env.fog_height_density = 0.0
	var bf := Vector3(0.50, 0.66, 0.92).lerp(f * 1.5, 0.55 * smoothstep(0.35, 0.02, s.y)) * lerpf(0.10, 0.62, smoothstep(-0.12, 0.35, s.y))
	bf = bf.lerp(Vector3.ONE * (bf.x + bf.y + bf.z) * 0.33, 0.7 * etat[1]).lerp(Vector3(0.010, 0.015, 0.026), nuit)
	var be := maxf(bf.x, maxf(bf.y, bf.z))
	env.fog_light_color = Color(bf.x / be, bf.y / be, bf.z / be).linear_to_srgb()
	env.fog_light_energy = be
	env.adjustment_saturation = lerpf(1.14, 0.72, nuit)
	env.volumetric_fog_density = 0.0022 * sqrt(etat[2]) + 0.0035 * smoothstep(3.0, 7.0, etat[2])
	var gs := RenderingServer
	gs.global_shader_parameter_set("g_temps", fmod(_t, 7200.0))
	gs.global_shader_parameter_set("g_mouille", etat[3])
	gs.global_shader_parameter_set("g_vent", etat[4])
	gs.global_shader_parameter_set("g_nuit", nuit)
	gs.global_shader_parameter_set("g_soleil_dir", d)
	gs.global_shader_parameter_set("g_rebond", c * (0.05 + 0.10 * maxf(d.y, 0.0)))


## Étalonnage de film : une table de couleurs 3D. Ombres tirées vers le bleu-vert, hautes lumières vers l'ambre,
## pied de courbe relevé comme sur pellicule, épaule douce, verts un peu éteints, peaux et terres réchauffées.
static func etalonnage(n := 32) -> ImageTexture3D:
	var tranches: Array[Image] = []
	for b in n:
		var im := Image.create(n, n, false, Image.FORMAT_RGB8)
		for g in n:
			for r in n:
				var c := Vector3(r, g, b) / float(n - 1)
				var l := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				# courbe en S, pied relevé
				var s := Vector3(_s(c.x), _s(c.y), _s(c.z))
				s = s * 0.955 + Vector3(0.030, 0.032, 0.036)
				# teinte croisée
				var ombre := 1.0 - smoothstep(0.0, 0.45, l)
				var haut := smoothstep(0.5, 1.0, l)
				s += Vector3(-0.022, 0.006, 0.026) * ombre + Vector3(0.030, 0.012, -0.030) * haut
				# verts éteints, un peu jaunis
				var vert := clampf(minf(c.y - c.x, c.y - c.z) * 3.0, 0.0, 1.0)
				var l2 := s.dot(Vector3(0.2126, 0.7152, 0.0722))
				s = s.lerp(Vector3(l2, l2, l2) + Vector3(0.02, 0.01, -0.03), vert * 0.22)
				# saturation plus forte dans les tons moyens que dans les extrêmes
				var moyen := 1.0 - absf(l - 0.5) * 2.0
				s = Vector3(l2, l2, l2).lerp(s, 1.0 + 0.10 * moyen)
				im.set_pixel(r, g, Color(clampf(s.x, 0, 1), clampf(s.y, 0, 1), clampf(s.z, 0, 1)))
		tranches.append(im)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, n, n, n, false, tranches)
	return t

static func _s(x: float) -> float:
	return lerpf(x, x * x * (3.0 - 2.0 * x), 0.16)
