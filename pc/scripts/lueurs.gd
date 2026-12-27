class_name Lueurs
extends Node3D
## Le courant revient quartier par quartier : halos visibles de loin, vraies lampes autour du drone.

const NB := 12
var peuple: Peuple
var ciel: Ciel
var allumes := {}                  # quartier -> éclat 0..1 (montée progressive)
var _feux := []                    # {p, c, r, f, q, genre}
var _lampes: Array[OmniLight3D] = []
var _halos := {}                   # quartier -> MultiMeshInstance3D
var _t := 0.0
static var _shader: Shader

static func halo_mat(coul: Color, force := 3.0, taille := 1.0) -> ShaderMaterial:
	if not _shader:
		_shader = Shader.new()
		_shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 coul : source_color; uniform float force = 3.0; uniform float taille = 1.0; uniform float pixels = 0.0016; varying vec3 c; varying float dim;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; float d = distance(o, CAMERA_POSITION_WORLD); float t = max(taille, d * pixels); dim = pow(taille / t, 0.6);
 vec3 v = normalize(CAMERA_POSITION_WORLD - o); vec3 x = normalize(cross(vec3(0.0,1.0,0.0) + 1e-4, v)); vec3 y = cross(v, x);
 vec3 p = o + (x * VERTEX.x + y * VERTEX.y) * t * 2.0 + v * min(t * 0.6, d * 0.4); VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; c = COLOR.rgb; }
void fragment() { float r = length(UV * 2.0 - 1.0); float h = exp(-r * r * 5.0) * 0.35 + exp(-r * r * 60.0) * 2.5; h *= smoothstep(1.0, 0.7, r); ALBEDO = coul * c * h * force * dim; }"
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter("coul", coul)
	m.set_shader_parameter("force", force)
	m.set_shader_parameter("taille", taille)
	return m

func prepare(p: Peuple, c: Ciel) -> void:
	peuple = p
	ciel = c
	for nom in peuple.poses:
		var m: ModuleBaie = peuple.modules[nom]
		var l: Array = m.infos.lumieres
		var am: Array = m.infos.reperes.get("ampoules", [])
		if l.is_empty() and am.is_empty():
			continue
		for t: Transform3D in peuple.poses[nom]:
			var q := Baie.quartier(t.origin)
			if nom in ["caravane_odette", "guerite", "maison_gardien", "camionnette"]:
				q = "toujours"
			elif q == "":                     # un terrain de vol se rallume quand on l'a conquis ; un sur deux des petits lieux veille encore
				var z := Baie.zone(t.origin)
				q = "z_" + z if z != "" else "toujours" if hash(t.origin) % 2 and nom in Lieux.VEILLENT else ""
			for f in l:
				_feux.append({"p": t * Vector3(f.p[0], f.p[1], f.p[2]), "c": Color(f.c[0], f.c[1], f.c[2]), "r": f.r, "f": f.f, "q": q, "v": 1.0 if hash(t.origin) % 9 else 0.0})
			for a in am:
				_feux.append({"p": t * Vector3(a.p[0], a.p[1], a.p[2]), "c": Color(a.c[0], a.c[1], a.c[2]) if a.has("c") else Color(1, .8, .5), "r": 0.0, "f": 1.0, "q": q, "v": 1.0})
	var par := {}
	for f in _feux:
		if not par.has(f.q):
			par[f.q] = []
		par[f.q].append(f)
	var quad := QuadMesh.new()
	for q in par:
		if q == "":
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = quad
		mm.instance_count = par[q].size()
		for i in par[q].size():
			mm.set_instance_transform(i, Transform3D(Basis(), par[q][i].p))
			mm.set_instance_color(i, par[q][i].c)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = halo_mat(Color.WHITE, 0.0, 0.35)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.extra_cull_margin = 20.0
		mi.visible = false
		add_child(mi)
		_halos[q] = mi
	allumes["toujours"] = 1.0
	for i in NB:
		var o := OmniLight3D.new()
		o.shadow_enabled = i < 3
		o.light_energy = 0.0
		o.omni_attenuation = 1.2
		o.light_volumetric_fog_energy = 0.7
		o.distance_fade_enabled = true
		o.distance_fade_begin = 90.0
		o.distance_fade_length = 30.0
		add_child(o)
		_lampes.append(o)

func allume(q: String, tout_de_suite := false) -> void:
	if not allumes.has(q) or tout_de_suite:
		allumes[q] = 1.0 if tout_de_suite else 0.001

func eteint_tout() -> void:
	for q in allumes.keys():
		if q != "toujours":
			allumes.erase(q)

func vois(p: Vector3, dt: float) -> void:
	_t += dt
	var soir := clampf(ciel.nuit * 1.3 + 0.35 * smoothstep(0.5, 0.95, ciel.etat[1] + 0.15), 0.06, 1.0)
	for q in _halos:
		var k := 0.0
		if allumes.has(q):
			allumes[q] = minf(1.0, allumes[q] + dt * 0.35)
			k = allumes[q]
			if k < 1.0:      # le néon hésite avant de tenir
				k *= 1.0 if sin(_t * 37.0) + sin(_t * 23.0) > -0.6 + 1.2 * k else 0.15
		_halos[q].visible = k > 0.0
		_halos[q].material_override.set_shader_parameter("force", 2.4 * k * lerpf(0.10, 1.0, soir))
	if Engine.get_process_frames() % 10 == 0:
		var l := []
		for f in _feux:
			if f.r > 0.0 and f.v > 0.0 and allumes.has(f.q):
				var d: float = p.distance_squared_to(f.p)
				if d < 14400.0:
					l.append([d, f])
		l.sort_custom(func(a, b): return a[0] < b[0])
		for i in NB:
			var o := _lampes[i]
			o.visible = i < l.size()
			if o.visible:
				var f: Dictionary = l[i][1]
				o.position = f.p
				o.light_color = f.c
				o.omni_range = f.r * 1.4
				o.light_energy = f.f * 1.6 * allumes[f.q] * lerpf(0.25, 1.0, soir)
