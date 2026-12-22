extends Node3D
## Marée Haute : boucle principale, caméra, lumière, sauvegarde.

const SAUVEGARDE := "user://maree.json"
# palette du jour qui passe avec l'altitude
const HEURES := [
	{"y": 0.0, "haut": Color("5fb7d4"), "milieu": Color("ffd9b0"), "bas": Color("ffb27d"), "halo": Color("ffe2a8"), "sol": Color("fff0d8"), "e": 1.25, "amb": Color("ffd0b8"), "a": 0.62, "et": 0.0},
	{"y": 26.0, "haut": Color("3f9fd8"), "milieu": Color("bfe6ee"), "bas": Color("ffe3b8"), "halo": Color("fff2cf"), "sol": Color("fffaf0"), "e": 1.35, "amb": Color("cfe4ff"), "a": 0.62, "et": 0.0},
	{"y": 48.0, "haut": Color("5a6cc4"), "milieu": Color("ff9f7a"), "bas": Color("ffcf7f"), "halo": Color("ffb870"), "sol": Color("ffc890"), "e": 1.35, "amb": Color("d8b0dc"), "a": 0.62, "et": 0.05},
	{"y": 64.0, "haut": Color("2c2f72"), "milieu": Color("a85a9c"), "bas": Color("ff8f6b"), "halo": Color("ff9a72"), "sol": Color("ffb098"), "e": 1.0, "amb": Color("a596dc"), "a": 0.72, "et": 0.4},
	{"y": 80.0, "haut": Color("131a4a"), "milieu": Color("2d4f8c"), "bas": Color("5fb8b0"), "halo": Color("6fd8c0"), "sol": Color("d4e4ff"), "e": 0.95, "amb": Color("8ea8e8"), "a": 0.78, "et": 0.85},
	{"y": 104.0, "haut": Color("0a0d2c"), "milieu": Color("1d1f58"), "bas": Color("4b3a86"), "halo": Color("8a78d8"), "sol": Color("fff4dc"), "e": 1.0, "amb": Color("9a98e0"), "a": 0.75, "et": 1.0},
]

var ph := Physique.new()
var niveau := Niveau.new()
var decor := Decor.new()
var bernard := Bernard.new()
var ui := Interface.new()
var son := Son.new()
var cam := Camera3D.new()
var soleil := DirectionalLight3D.new()
var env := Environment.new()
var ciel: MeshInstance3D
var mciel: ShaderMaterial
var poussieres: Array = []
var flottants: CPUParticles3D
var vapeur: CPUParticles3D

var e := {"x": Niveau.DEPART.x, "y": Niveau.DEPART.y, "temps": 0.0, "chutes": 0, "record": 0.0, "coquilles": [], "victoires": 0,
	"meilleur": 0.0, "sens": 1.0, "musique": 0.8, "sons": 1.0, "balises": false, "couleur": 0, "zones": [0], "bx": Niveau.DEPART.x, "by": Niveau.DEPART.y}
var etat := "jeu"         # jeu, pause, fin
var commence := false
var foyer := Vector2(0, 2)
var dist := 30.0
var _doigt := -1
var _souris := Vector2.ZERO
var _pb := Vector2.ZERO
var _ph := Vector2.ZERO
var _cb := Vector2.ZERO
var _ch := Vector2.ZERO
var _haut_chute := 0.0
var _air := 0
var _repos := 0
var _zone := 0
var _t_sauve := 0.0
var _tremble := 0.0
var _hier := -1
var _t := 0.0
var _racle := 0.0
var _creve := 0.0
var _a_flot := false
var _sac: Array = []
# essais automatiques
var _route: Array = []
var _ri := 0
var _rk := 0
var _shots := {}
var _dossier := ""
var _ecart := 0.0
var _args := {}


func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").split("=")
		_args[k[0]] = k[1] if k.size() > 1 else "1"
	_charger()
	var img: Texture2D = load("res://assets/grain.png")
	ph.charger(niveau.pieces)
	add_child(son)
	_lumiere(img)
	add_child(decor)
	decor.construire(niveau, img)
	add_child(bernard)
	bernard.construire(decor.mat)
	bernard.peindre(e.couleur)
	_particules()
	add_child(ui)
	ui.pause.connect(_pause)
	ui.reprendre.connect(_reprendre)
	ui.recommencer.connect(_recommencer)
	ui.balise.connect(_vers_balise)
	ui.reglage.connect(_reglage)
	ui.couleur.connect(func(i): e.couleur = i; bernard.peindre(i))
	son.volume_sons = e.sons
	son.volume_musique = e.musique
	for i in decor.coquilles.size():
		decor.coquilles[i].visible = not _a_coquille(i)
	if _args.has("at"):
		var q: PackedStringArray = _args.at.split(",")
		e.x = float(q[0]); e.y = float(q[1])
	_poser(e.x, e.y)
	_zone = _zone_de(e.y)
	if e.y > 3.0:
		ui.sous.text = "Bernard t'attendait."
	_maj_coquilles()
	if _args.has("route"):
		_charger_route(_args.route)
	if _args.has("shots"):
		for s in _args.shots.split(","):
			_shots[int(s)] = true
	_dossier = _args.get("dir", "/tmp")
	_camera(0.0, true)


func _poser(x: float, y: float) -> void:
	ph.placer(x, y)
	_pb = Vector2(x, y); _cb = _pb
	_ph = Vector2(ph.hx, ph.hy); _ch = _ph
	_haut_chute = y
	_air = 0
	foyer = _pb


func _a_coquille(i: int) -> bool:
	for c in e.coquilles:
		if int(c) == i:
			return true
	return false


# ---------- lumière et ciel ----------

func _lumiere(img: Texture2D) -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 2.2
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0
	env.fog_density = 0.85
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil.rotation_degrees = Vector3(-46, -34, 0)
	soleil.shadow_enabled = true
	soleil.shadow_blur = 1.4
	soleil.shadow_opacity = 0.75
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_fade_start = 1.0
	add_child(soleil)
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	cam.fov = 32
	cam.near = 1.0
	cam.far = 260
	add_child(cam)
	ciel = MeshInstance3D.new()
	var q := QuadMesh.new()
	ciel.mesh = q
	mciel = ShaderMaterial.new()
	mciel.shader = load("res://shaders/ciel.gdshader")
	mciel.set_shader_parameter("grain", img)
	mciel.render_priority = -100
	ciel.material_override = mciel
	ciel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ciel.position.z = -240
	cam.add_child(ciel)


func _heure(y: float) -> Dictionary:
	var i := 0
	while i < HEURES.size() - 2 and HEURES[i + 1].y < y:
		i += 1
	var a: Dictionary = HEURES[i]
	var b: Dictionary = HEURES[i + 1]
	var u := smoothstep(0.0, 1.0, clampf((y - a.y) / (b.y - a.y), 0.0, 1.0))
	var r := {}
	for k in a:
		r[k] = lerp(a[k], b[k], u)
	return r


func _ambiance(y: float) -> void:
	var h := _heure(y)
	for k in ["haut", "milieu", "bas", "halo"]:
		mciel.set_shader_parameter(k, h[k])
	mciel.set_shader_parameter("etoiles", h.et)
	mciel.set_shader_parameter("defile", y)
	var u := clampf(y / 100.0, 0.0, 1.0)
	var t := get_viewport().get_visible_rect().size
	mciel.set_shader_parameter("ratio", t.x / t.y)
	var portrait := t.y > t.x
	mciel.set_shader_parameter("lune", Vector2(lerpf(0.26, 0.42, u), lerpf(0.67, 0.84, u)) if portrait else Vector2(lerpf(0.16, 0.36, u), lerpf(0.78, 0.86, u)))
	mciel.set_shader_parameter("taille_lune", lerpf(0.032, 0.085, u * u) * (1.0 if portrait else 1.4))
	mciel.set_shader_parameter("vis_lune", 1.0 - smoothstep(98.0, 104.0, y))
	mciel.set_shader_parameter("soleil", Vector2(0.80, lerpf(0.36, 0.05, clampf(y / 62.0, 0, 1))))
	soleil.light_color = h.sol
	soleil.light_energy = h.e
	env.ambient_light_color = h.amb
	env.ambient_light_energy = h.a
	env.fog_light_color = h.bas.lerp(h.milieu, 0.55)
	env.background_color = h.bas
	for m in [decor.mat, decor.mat_brillant, bernard.mat, bernard.mat_doux]:
		m.set_shader_parameter("lisere", h.halo)


func _camera(dt: float, net := false) -> void:
	var t := get_viewport().get_visible_rect().size
	var r := t.x / t.y
	var tan16 := tan(deg_to_rad(16.0))
	var vit := Vector2(ph.bvx, ph.bvy)
	var haut_vue := maxf(9.6, 8.6 / r) + clampf(vit.length() - 9.0, 0.0, 10.0) * 0.22
	var d := haut_vue * 0.5 / tan16
	var b := bernard.corps.position
	var cible := Vector2(b.x + ph.cx * 0.35, b.y + 0.9 + ph.cy * 0.25)
	if r < 1.0:
		cible.y += 1.0
	cible.y = maxf(cible.y, haut_vue * 0.5 - 3.6)
	if net:
		dist = d
		foyer = cible
	else:
		var k := 4.5 + clampf((foyer.distance_to(cible) - 1.6) * 4.0, 0.0, 14.0)
		foyer = foyer.lerp(cible, 1.0 - exp(-dt * k))
		dist = lerpf(dist, d, 1.0 - exp(-dt * 2.0))
	_tremble = move_toward(_tremble, 0.0, dt * 1.6)
	var s := Vector3(sin(_t * 61.0), cos(_t * 53.0), 0) * _tremble * _tremble * 0.22
	cam.position = Vector3(foyer.x + 0.6, foyer.y + dist * 0.085, dist) + s
	cam.look_at(Vector3(foyer.x, foyer.y, 0) + s)
	env.fog_depth_begin = dist + 5.0
	env.fog_depth_end = dist + 105.0
	soleil.directional_shadow_max_distance = dist + 14.0
	var h := 240.0 * tan16 * 2.0 * 1.02
	ciel.scale = Vector3(h * r, h, 1)
	_ambiance(foyer.y)


# ---------- particules ----------

func _particules() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	var g := GradientTexture2D.new()
	g.width = 32; g.height = 32
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gr.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	g.gradient = gr
	m.albedo_texture = g
	var q := QuadMesh.new()
	q.size = Vector2(0.22, 0.22)
	q.material = m
	var fondu := Gradient.new()
	fondu.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	var fond2 := Curve.new()
	fond2.add_point(Vector2(0, 0.5)); fond2.add_point(Vector2(0.3, 1.0)); fond2.add_point(Vector2(1, 0.2))
	for i in 6:
		var p := CPUParticles3D.new()
		p.mesh = q
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 12
		p.lifetime = 0.55
		p.spread = 55
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 3.2
		p.gravity = Vector3(0, -5, 0)
		p.scale_amount_min = 0.4
		p.scale_amount_max = 1.2
		p.scale_amount_curve = fond2
		p.color_ramp = fondu
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		poussieres.append(p)
	vapeur = CPUParticles3D.new()
	vapeur.mesh = q
	vapeur.amount = 14
	vapeur.lifetime = 1.1
	vapeur.local_coords = false
	vapeur.direction = Vector3(0.8, 1, 0)
	vapeur.spread = 14
	vapeur.initial_velocity_min = 0.5
	vapeur.initial_velocity_max = 1.1
	vapeur.gravity = Vector3(0, 0.8, 0)
	vapeur.scale_amount_min = 0.5
	vapeur.scale_amount_max = 1.4
	vapeur.color = Color(1, 1, 1, 0.55)
	vapeur.color_ramp = fondu
	vapeur.position = Vector3(0.82, 0.38, 0.05)
	vapeur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bernard.corps.add_child(vapeur)
	flottants = CPUParticles3D.new()
	flottants.mesh = q
	flottants.amount = 46
	flottants.lifetime = 9.0
	flottants.preprocess = 9.0
	flottants.local_coords = false
	flottants.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	flottants.emission_box_extents = Vector3(9, 10, 4)
	flottants.direction = Vector3(1, 0.1, 0)
	flottants.spread = 25
	flottants.initial_velocity_min = 0.3
	flottants.initial_velocity_max = 0.9
	flottants.gravity = Vector3.ZERO
	flottants.scale_amount_min = 0.2
	flottants.scale_amount_max = 0.5
	flottants.color = Color(1, 0.95, 0.8, 0.6)
	flottants.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(flottants)


func _eclat(o: Vector3, mat: int, f: float) -> void:
	var p: CPUParticles3D = poussieres[int(_t * 60) % poussieres.size()]
	p.position = o
	p.direction = Vector3.UP
	p.color = [Color("f0cfa8"), Color("e0b080"), Color("ffe08a"), Color("d8f4ff"), Color("ffb0a8"), Color("ffffff")][mat]
	p.initial_velocity_max = clampf(f * 0.45, 1.2, 5.0)
	p.restart()


# ---------- commandes ----------

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		if etat == "jeu": _pause()
		elif etat == "pause": _reprendre()
		return
	if etat != "jeu" or not _route.is_empty():
		return
	if ev is InputEventScreenTouch:
		if ev.pressed and _doigt < 0:
			_doigt = ev.index
		elif not ev.pressed and ev.index == _doigt:
			_doigt = -1
	elif ev is InputEventScreenDrag and ev.index == _doigt:
		var t := get_viewport().get_visible_rect().size
		var k: float = 6.4 * e.sens / minf(t.x, t.y)
		ph.viser(ph.tx + ev.relative.x * k, ph.ty - ev.relative.y * k)
		if not commence:
			_commencer()


func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_PAUSED or n == NOTIFICATION_WM_CLOSE_REQUEST:
		_sauver()
	elif n == NOTIFICATION_WM_GO_BACK_REQUEST:
		if etat == "jeu": _pause()
		elif etat == "pause": _reprendre()
	elif n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_doigt = -1


func _commencer() -> void:
	commence = true
	ui.effacer_titre()
	if e.temps < 1.0:
		get_tree().create_timer(1.5).timeout.connect(func(): ui.dire(Textes.ZONES[0], 5.0))


# ---------- simulation ----------

func _physics_process(dt: float) -> void:
	if etat == "pause":
		return
	if not _route.is_empty():
		_rejouer()
	_pb = _cb
	_ph = _ch
	ph.pas()
	_cb = Vector2(ph.bx, ph.by)
	_ch = Vector2(ph.hx, ph.hy)
	if etat != "jeu":
		return
	if commence:
		e.temps += dt
	_racle = maxf(ph.glisse if ph.mat_h >= 0 else 0.0, 0.0)
	if ph.choc_h > 2.6:
		var f := clampf(ph.choc_h / 14.0, 0.12, 1.0)
		son.jouer(Son.MATIERES[ph.mat_h], f, randf_range(0.92, 1.1), 0.06)
		if ph.choc_h > 5.0:
			_eclat(Vector3(ph.hx, ph.hy, 0.3), ph.mat_h, ph.choc_h)
			_vibrer(int(clampf(ph.choc_h * 1.6, 8, 26)))
	if ph.choc_b > 2.5:
		son.jouer("gomme" if ph.mat_b == 4 else "corps", clampf(ph.choc_b / 13.0, 0.1, 1.0), randf_range(0.94, 1.06), 0.08)
		bernard.choc(ph.choc_b)
		if ph.choc_b > 6.0:
			_eclat(Vector3(ph.bx, ph.by - 0.45, 0.3), ph.mat_b, ph.choc_b)
			_vibrer(int(clampf(ph.choc_b * 3.0, 15, 60)))
			_tremble = maxf(_tremble, clampf((ph.choc_b - 7.0) / 12.0, 0.0, 1.0))
	# appui, chute
	var appui := ph.mat_b >= 0 or ph.mat_h >= 0
	_haut_chute = maxf(_haut_chute, ph.by)
	if appui:
		_air = 0
	else:
		_air += 1
	var lent := ph.bvx * ph.bvx + ph.bvy * ph.bvy < 0.5
	_repos = _repos + 1 if (appui and lent) else 0
	if _repos > 20:
		var perdu := _haut_chute - ph.by
		if perdu > 5.0:
			_chute(perdu)
		_haut_chute = ph.by
		if ph.by > e.record:
			e.record = ph.by
		var z := _zone_de(ph.by)
		if not _dans(e.zones, z):
			e.zones.append(z)
			e.bx = ph.bx
			e.by = ph.by
			son.jouer("zone", 0.8)
			ui.annoncer(Niveau.ZONES[z].nom, Textes.ZONES[z])
			_sauver()
		_t_sauve += dt
		if _t_sauve > 1.0:
			_t_sauve = 0.0
			_sauver()
	for i in Niveau.COQUILLAGES.size():
		if decor.coquilles[i].visible:
			var c: Vector2 = Niveau.COQUILLAGES[i]
			if c.distance_to(_cb) < 0.95 or c.distance_to(_ch) < 0.6:
				_prendre(i)
	if Niveau.est_arrive(ph.bx, ph.by) and appui:
		_fin()
	if ph.by < -8.0 or not is_finite(ph.bx):
		_poser(Niveau.DEPART.x, Niveau.DEPART.y)


func _dans(l: Array, z: int) -> bool:
	for a in l:
		if int(a) == z:
			return true
	return false


func _zone_de(y: float) -> int:
	var z := 0
	for i in Niveau.ZONES.size():
		if y >= Niveau.ZONES[i].y:
			z = i
	return z


func _vibrer(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _chute(perdu: float) -> void:
	e.chutes += 1
	if _sac.is_empty():
		_sac = Textes.CHUTES.duplicate()
		_sac.shuffle()
	var phrase: String = Textes.GRANDES.pick_random() if perdu > 28.0 else _sac.pop_back()
	ui.dire("%d m plus bas. %s" % [int(perdu), phrase], 4.5)
	if perdu > 12.0:
		son.jouer("siffle", 0.55)
	ui.b_balise.visible = e.balises and e.by > ph.by + 3.0


func _prendre(i: int) -> void:
	decor.coquilles[i].visible = false
	e.coquilles.append(i)
	son.jouer("coquille", 0.9)
	_eclat(Vector3(Niveau.COQUILLAGES[i].x, Niveau.COQUILLAGES[i].y, 0.3), 2, 9.0)
	ui.dire(Textes.COQUILLAGES[e.coquilles.size() - 1], 5.0)
	_maj_coquilles()
	_sauver()


func _maj_coquilles() -> void:
	ui.coquilles.text = "%d/12 coquillages" % e.coquilles.size() if e.coquilles.size() > 0 else ""


func _process(dt: float) -> void:
	_t += dt
	if _shots.has(ph.image):
		_photo.call_deferred(ph.image)
	if etat == "fin_cine":
		decor.animer(_t)
		if _a_flot:
			# Bernard vogue devant l'épave
			bernard.poser(_cb, _cb + Vector2(0.9, 1.0 + 0.2 * sin(_t * 1.1)), Vector2(sin(_t * 1.3) * 2.2, 0), true, dt)
			bernard.position = Vector3(6.6, decor.mer.position.y + 0.25 + sin(_t * 1.4) * 0.22, 13.0) - Vector3(_cb.x, _cb.y, 0)
		return
	var a := Engine.get_physics_interpolation_fraction()
	if etat == "pause":
		a = 1.0
	var b := _pb.lerp(_cb, a)
	var h := _ph.lerp(_ch, a)
	bernard.poser(b, h, Vector2(ph.bvx, ph.bvy), _air < 6, dt)
	for i in decor.mobiles.size():
		var m: Dictionary = ph.mobiles[i]
		decor.mobiles[i].position = Vector3(m.ox, m.oy, 0)
	decor.animer(_t)
	_camera(dt)
	flottants.position = Vector3(foyer.x, foyer.y, 1.0)
	# la vapeur suit l'effort
	var eff := clampf(Vector2(ph.cx - (ph.hx - ph.bx), ph.cy - (ph.hy - ph.by)).length() * 2.0, 0.0, 1.0)
	_creve = lerpf(_creve, eff, 1.0 - exp(-dt * 5.0))
	vapeur.emitting = _creve > 0.12
	son.ambiance(foyer.y, Vector2(ph.bvx, ph.bvy).length() if etat == "jeu" else 0.0, _racle, dt)
	var m2 := maxi(0, int(round(b.y - 0.5)))
	if m2 != _hier:
		_hier = m2
		ui.alt.text = "%d m" % m2


# ---------- pause, balises, fin ----------

func _pause() -> void:
	if etat != "jeu":
		return
	etat = "pause"
	_doigt = -1
	_sauver()
	son.jouer("clic", 0.6)
	ui.ouvrir_pause(e)


func _reprendre() -> void:
	etat = "jeu"
	son.jouer("clic", 0.6)
	ui.fermer_pause()
	_sauver()


func _reglage(n: String, v: float) -> void:
	if n == "balises":
		e.balises = v > 0.5
		ui.b_balise.visible = e.balises and e.by > ph.by + 3.0
	else:
		e[n] = v
	son.volume_sons = e.sons
	son.volume_musique = e.musique


func _vers_balise() -> void:
	ui.b_balise.visible = false
	_poser(e.bx, e.by)
	_camera(0.0, true)
	_eclat(Vector3(e.bx, e.by, 0.3), 2, 9.0)
	son.jouer("zone", 0.6)


func _recommencer() -> void:
	ui.fermer_pause()
	ui.voile.color = Color(1, 1, 1, 1)
	create_tween().tween_property(ui.voile, "color:a", 0.0, 1.2)
	e.x = Niveau.DEPART.x; e.y = Niveau.DEPART.y; e.bx = e.x; e.by = e.y
	e.temps = 0.0; e.chutes = 0; e.zones = [0]
	decor.mer.visible = false
	bernard.visible = true
	ui.alt.visible = true
	ui.b_pause.visible = true
	ui.b_balise.visible = false
	_poser(e.x, e.y)
	etat = "jeu"
	if not commence:
		ui.effacer_titre()
	commence = true
	bernard.position = Vector3.ZERO
	_camera(0.0, true)
	_sauver()


func _fin() -> void:
	etat = "fin"
	_doigt = -1
	e.victoires += 1
	var t: float = e.temps
	if e.meilleur <= 0.0 or t < e.meilleur:
		e.meilleur = t
	var ch: int = e.chutes
	e.x = Niveau.DEPART.x; e.y = Niveau.DEPART.y
	_ecrire()
	ui.b_pause.visible = false
	ui.b_balise.visible = false
	son.jouer("fin", 0.9)
	ui.dire(Textes.FIN[0], 3.5)
	await get_tree().create_timer(4.5).timeout
	etat = "fin_cine"
	ui.alt.visible = false
	# la caméra redescend toute la montagne pendant que l'eau revient
	decor.mer.visible = true
	decor.mer.position.y = -9.0
	var f0 := foyer
	_a_flot = false
	var tw := create_tween()
	tw.tween_method(func(u: float):
		var w := u * u * (3.0 - 2.0 * u)
		_a_flot = u > 0.4
		foyer = f0.lerp(Vector2(7.0, 9.5), w)
		var d := dist + 26.0 * sin(w * PI) + 10.0 * w
		cam.position = Vector3(foyer.x + 0.6, foyer.y + d * 0.085, d)
		cam.look_at(Vector3(foyer.x, foyer.y, 0))
		env.fog_depth_begin = d + 5.0
		env.fog_depth_end = d + 105.0
		soleil.directional_shadow_max_distance = d + 14.0
		decor.mer.position.y = lerpf(-9.0, 6.2, smoothstep(0.55, 1.0, u))
		_ambiance(foyer.y), 0.0, 1.0, 13.0)
	get_tree().create_timer(8.0).timeout.connect(func():
		son.jouer("vague", 0.9)
		ui.dire(Textes.FIN[1], 4.5))
	await tw.finished
	ui.ouvrir_fin(e, t, ch)


# ---------- sauvegarde ----------

func _sauver() -> void:
	if etat == "fin" or etat == "fin_cine" or not _route.is_empty() or _args.has("at"):
		return
	if _repos > 5:
		e.x = ph.bx
		e.y = ph.by
	_ecrire()


func _ecrire() -> void:
	if _args.has("nosave"):
		return
	var f := FileAccess.open(SAUVEGARDE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(e))


func _charger() -> void:
	if _args.has("nosave") or not FileAccess.file_exists(SAUVEGARDE):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAUVEGARDE))
	if d is Dictionary:
		for k in e:
			if d.has(k) and (typeof(d[k]) == typeof(e[k]) or (d[k] is float and e[k] is int)):
				e[k] = int(d[k]) if e[k] is int else d[k]


# ---------- essais automatiques (développement) ----------

func _charger_route(f: String) -> void:
	for l in FileAccess.get_file_as_string(f).strip_edges().split("\n"):
		var c := l.split(" ")
		if int(c[2]) > 0:
			var b := PackedByteArray()
			b.resize(16)
			b.encode_s64(0, int(c[0]))
			b.encode_s64(8, int(c[1]))
			_route.append([b.decode_double(0), b.decode_double(8), int(c[2]), float(c[3]), float(c[4])])
	ph.placer(Niveau.DEPART.x, Niveau.DEPART.y)
	commence = true
	ui.effacer_titre()
	Engine.physics_ticks_per_second = 60


func _rejouer() -> void:
	if _ri >= _route.size():
		return
	var a: Array = _route[_ri]
	var pas_max := float(_args.get("vd", "6")) / 60.0
	var ex: float = a[0] - ph.cx
	var ey: float = a[1] - ph.cy
	var d := sqrt(ex * ex + ey * ey)
	if d > pas_max:
		ex = ex * pas_max / d
		ey = ey * pas_max / d
	ph.tx = ph.cx + ex
	ph.ty = ph.cy + ey
	_rk += 1
	if _rk >= a[2]:
		_rk = 0
		_ri += 1
		_verifier.call_deferred(a[3], a[4])


func _verifier(x: float, y: float) -> void:
	_ecart = maxf(_ecart, Vector2(ph.bx - x, ph.by - y).length())
	if _ri == _route.size():
		print("ROUTE FINIE y=%.2f x=%.2f ecart=%.9f etat=%s temps=%.1f" % [ph.by, ph.bx, _ecart, etat, e.temps])


func _photo(n: int) -> void:
	if not _shots.has(n):
		return
	_shots.erase(n)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/s_%05d.png" % [_dossier, n])
	if _shots.is_empty() and not _args.has("reste"):
		get_tree().quit()
