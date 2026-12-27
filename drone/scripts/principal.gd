class_name Principal
extends Node
## Chef d'orchestre : écrans, cartes, parties, image.

enum { TITRE, MENU, CHARGE, VOL, PAUSE, BILAN }

var etat := TITRE
var carte: Carte
var carte_nom := ""
var drone: Drone
var figures: Figures
var partie: Partie
var sons: Sons
var robot := false
var viseur: Viseur
var ecrans: Ecrans
var env: WorldEnvironment
var cam_menu: Camera3D
var objectif: ShaderMaterial
var _poussieres: MultiMeshInstance3D
var parasite := 0.0
var _choc := 0.0
var _vit := 0.0
var _flow := 0.0
var _t_menu := 0.0
var _ips := 60.0
var _echelle := 0.8
var _dernier := {}
var _aides: Array = []
var _hud: CanvasLayer
var _pp: CanvasLayer

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	var args := OS.get_cmdline_user_args()
	Carnet.muet = "--essai" in args
	Carnet.charge()
	sons = Sons.new()
	add_child(sons)
	env = WorldEnvironment.new()
	add_child(env)
	cam_menu = Camera3D.new()
	cam_menu.near = 0.05
	cam_menu.far = 1200
	cam_menu.fov = 70
	add_child(cam_menu)
	_pp = CanvasLayer.new()
	_pp.layer = 1
	add_child(_pp)
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objectif = ShaderMaterial.new()
	objectif.shader = load("res://shaders/objectif.gdshader")
	r.material = objectif
	_pp.add_child(r)
	_hud = CanvasLayer.new()
	_hud.layer = 2
	add_child(_hud)
	viseur = Viseur.new()
	viseur.jeu = self
	viseur.visible = false
	_hud.add_child(viseur)
	var bp := Style.bouton("II", 30)
	bp.pressed.connect(func(): pause(true))
	viseur.add_child(bp)
	bp.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	bp.offset_left = -112
	bp.offset_right = -36
	bp.offset_top = 18
	bp.offset_bottom = 80
	var ce := CanvasLayer.new()
	ce.layer = 3
	add_child(ce)
	ecrans = Ecrans.new()
	ecrans.jeu = self
	ce.add_child(ecrans)
	qualite()
	charge_carte(Carnet.d.vu.get("carte", "sanatorium"), func(): ecrans.titre())

func qualite() -> void:
	var q: int = Carnet.r("qualite")
	var v := get_viewport()
	_echelle = [0.58, 0.8, 1.0][q]
	v.scaling_3d_scale = _echelle
	v.msaa_3d = Viewport.MSAA_DISABLED if q == 0 else (Viewport.MSAA_2X if q == 1 else Viewport.MSAA_4X)
	if carte:
		for m in carte.matieres:
			m.set_shader_parameter("pas_brume", [3, 4, 6][q])
		for e in carte.eaux:
			(e.material_override as ShaderMaterial).set_shader_parameter("reflets", q > 0)
	if _poussieres:
		_poussieres.multimesh.visible_instance_count = [300, 900, 1600][q]

# ------------------------------------------------------------ cartes
func charge_carte(nom: String, puis: Callable) -> void:
	if nom == carte_nom:
		puis.call()
		return
	etat = CHARGE
	ecrans.chargement(nom)
	await get_tree().process_frame
	await get_tree().process_frame
	if partie:
		partie.queue_free()
		partie = null
	if drone:
		drone.queue_free()
		drone = null
	if carte:
		carte.queue_free()
		_poussieres.queue_free()
		carte = null
		await get_tree().process_frame
	var f := "res://assets/cartes/%s/carte.res" % nom
	ResourceLoader.load_threaded_request(f)
	while ResourceLoader.load_threaded_get_status(f) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await get_tree().process_frame
	carte = Carte.new()
	add_child(carte)
	carte.charge(nom)
	carte_nom = nom
	env.environment = Ambiance.cree(carte.infos)
	_fais_poussieres()
	drone = Drone.new()
	drone.carte = carte
	drone.modele_nom = Carnet.d.drone
	add_child(drone)
	drone.visible = false
	figures = Figures.new() if figures == null else figures
	if figures.get_parent() == null:
		add_child(figures)
		figures.figure.connect(_sur_figure)
		figures.continue_.connect(viseur.suite)
		figures.banque.connect(_sur_banque)
		figures.perdu.connect(_sur_perdu)
		figures.flow_entre.connect(_sur_flow.bind(true))
		figures.flow_sort.connect(_sur_flow.bind(false))
	figures.drone = drone
	drone.choc.connect(_sur_choc)
	drone.ecrase.connect(_sur_crash)
	drone.revenu.connect(func(): parasite = 0.8)
	drone.figure_lancee.connect(_sur_flip)
	drone.retourne.connect(func(): figures.immelmann())
	Carnet.d.vu["carte"] = nom
	var i: Dictionary = Donnees.C[nom]
	sons.change_musique(i.musique, i.ambiance)
	qualite()
	puis.call()

func _fais_poussieres() -> void:
	_poussieres = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 2.0
	mm.mesh = q
	mm.instance_count = 1600
	for i in 1600:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(randf(), randf(), randf(), randf()))
	_poussieres.multimesh = mm
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/poussiere.gdshader")
	carte.regle(m)
	m.set_shader_parameter("neige", carte.infos.get("chute", 0.0))
	m.set_shader_parameter("pluie", carte.infos.get("pluie", 0.0))
	m.set_shader_parameter("taille", carte.infos.get("grain_poussiere", 0.010))
	_poussieres.material_override = m
	_poussieres.custom_aabb = AABB(Vector3.ONE * -9999, Vector3.ONE * 19999)
	_poussieres.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_poussieres)

# ------------------------------------------------------------ parties
func lance(nom: String, genre: int, course := 0) -> void:
	_dernier = {"nom": nom, "genre": genre, "course": course}
	charge_carte(nom, _demarre)

func relance() -> void:
	lance(_dernier.nom, _dernier.genre, _dernier.course)

func _demarre() -> void:
	get_tree().paused = false
	if partie:
		partie.range_()
		partie.queue_free()
	drone.choisis(Carnet.d.drone)
	drone.mode = Drone.ACRO if Carnet.r("mode") == 1 else Drone.FLUIDE
	drone.vue_poursuite = Carnet.r("vue") == 1
	drone.inverse_vue = Carnet.r("inverse")
	drone.roulis_camera = Carnet.r("roulis")
	drone.cam.make_current()
	partie = Partie.new()
	partie.process_mode = PROCESS_MODE_PAUSABLE
	drone.process_mode = PROCESS_MODE_PAUSABLE
	figures.process_mode = PROCESS_MODE_PAUSABLE
	partie.jeu = self
	partie.carte = carte
	partie.drone = drone
	partie.figures = figures
	partie.sons = sons
	partie.nom = _dernier.nom
	partie.genre = _dernier.genre
	partie.course = _dernier.course
	add_child(partie)
	viseur.drone = drone
	viseur.partie = partie
	viseur.figures = figures
	viseur.remise()
	partie.message.connect(viseur.message)
	partie.sous_titre.connect(viseur.sous_titre)
	partie.finie.connect(_sur_fin)
	partie.prepare()
	ecrans.vide()
	viseur.visible = true
	parasite = 1.0
	etat = VOL
	sons.etouffe(false)
	_aides.clear()
	if not Carnet.d.vu.get("tuto", false):
		_aides = [[1.0, "Pouce gauche : avancer. Pousse à fond vers le haut : TURBO."], [7.5, "Pouce droit : regarder. Le drone va où tu regardes."],
			[14.0, "Balaye d'un coup sec à droite : flip ou tonneau. Tiens vers le haut : looping."], [22.0, "Enchaîne les figures sans toucher les murs : le multiplicateur grimpe."],
			[30.0, "Maintiens GLISSE et tourne : dérapage. Frôle les murs : flow."]]
	elif _dernier.genre == Partie.TRAQUE:
		_aides = [[0.5, "Sème-le avec des figures. Quand il te verrouille : flip !"]]

func pause(oui: bool) -> void:
	if oui and etat == VOL:
		etat = PAUSE
		get_tree().paused = true
		viseur.visible = false
		viseur.remise()
		sons.etouffe(true)
		ecrans.pause()
	elif not oui and etat == PAUSE:
		etat = VOL
		get_tree().paused = false
		viseur.visible = true
		sons.etouffe(false)
		ecrans.vide()

func quitte_vol() -> void:
	if partie:
		partie.range_()
	get_tree().paused = false
	sons.etouffe(false)
	if partie:
		partie.queue_free()
		partie = null
	drone.fige = true
	drone.visible = false
	figures.remise()
	viseur.visible = false
	cam_menu.make_current()
	sons.couches(1, 0, 0)
	etat = MENU

func _sur_fin(b: Dictionary) -> void:
	Carnet.d.vu["tuto"] = true
	Carnet.sauve()
	await get_tree().create_timer(0.9).timeout
	if partie == null or not partie.terminee:
		return
	etat = BILAN
	viseur.visible = false
	sons.couches(1, 0.35, 0)
	ecrans.bilan(b)

func _notification(q: int) -> void:
	if q == NOTIFICATION_APPLICATION_PAUSED or q == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if etat == VOL and not Carnet.muet:
			pause(true)
	elif q == NOTIFICATION_WM_GO_BACK_REQUEST:
		if etat == VOL:
			pause(true)
		elif etat == PAUSE:
			pause(false)
		else:
			ecrans.retour()

# ------------------------------------------------------------ réactions
func _sur_figure(nom: String, pts: int, grande: bool, cle: String) -> void:
	viseur.figure(nom, pts, grande, cle)
	sons.joue("figure", 0.3 if _zen() else 0.55, 1.0 + minf(figures.mult, 24) * 0.045)
	if grande:
		sons.vibre(30, 0.4)
	if partie:
		partie.figure_faite(cle)
		if partie.chasseur:
			partie.chasseur.retard = minf(6.5, partie.chasseur.retard + 0.06)

func _sur_flip(nom: String) -> void:
	figures.flip(nom)
	sons.joue("turbo", 0.45, 1.5)
	sons.vibre(18, 0.3)

func _zen() -> bool:
	return partie != null and partie.zen()

func _sur_banque(t: int, nb: int) -> void:
	if _zen():
		if partie.chasseur:
			partie.chasseur.seme(t)
		return
	viseur.banque(t, true)
	sons.joue("banque", clampf(0.35 + nb * 0.05, 0.3, 0.9), 0.95 + minf(nb, 12) * 0.02)
	if partie and partie.chasseur:
		partie.chasseur.seme(t)

func _sur_perdu(t: int) -> void:
	if _zen():
		return
	viseur.banque(t, false)
	sons.joue("perdu", 0.6)

func _sur_flow(oui: bool) -> void:
	if partie and partie.genre == Partie.BALADE:
		drone.turbo_gratuit = true
		return
	sons.joue("flow" if oui else "flow_fin", 0.9)
	if oui:
		viseur.message("FLOW", "points doublés, turbo infini", 1.4)
		sons.vibre(80, 0.7)

func _sur_choc(f: float) -> void:
	_choc = minf(1.0, _choc + f * 0.07)
	sons.joue("choc%d" % (randi() % 3), clampf(f * 0.09, 0.2, 1.0), randf_range(0.85, 1.15))
	sons.vibre(int(20 + f * 5), clampf(f * 0.08, 0.2, 1.0))
	figures.casse(f)
	parasite = maxf(parasite, clampf(f * 0.05, 0.0, 0.7))

func _sur_crash() -> void:
	sons.joue("crash")
	sons.vibre(180, 1.0)
	figures.casse(20.0)
	if partie and partie.genre == Partie.SESSION:
		partie.batterie = maxf(1.0, partie.batterie - 5.0)
	parasite = 1.0

func _process(dt: float) -> void:
	var tps := Time.get_ticks_msec() * 0.001
	if etat == VOL and drone:
		if not robot: viseur.commandes()
		if partie:
			for a in _aides:
				if a[0] >= 0.0 and partie.temps > a[0]:
					viseur.aide(a[1])
					a[0] = -1.0
		sons.vole(drone, dt, partie.danger if partie and partie.chasseur else 0.0)
	elif drone and not get_tree().paused:
		sons.vole(drone, dt)
	if carte and etat in [TITRE, MENU, CHARGE] and carte.donnees:
		_camera_menu(dt)
	if carte and carte.ciel:
		pass
	# image de la caméra embarquée
	var al := drone.velocity.length() if drone and etat == VOL else 0.0
	_vit = lerpf(_vit, clampf((al - 9.0) / 18.0, 0.0, 1.0), 1.0 - exp(-5.0 * dt))
	_choc = maxf(0.0, _choc - dt * 2.4)
	parasite = maxf(0.0, parasite - dt * 1.7)
	if drone and etat == VOL and not drone.vivant():
		parasite = 1.0
	var p := maxf(parasite, partie.hors if partie else 0.0)
	if partie and partie.chasseur:
		p = maxf(p, maxf(0.0, partie.danger - 0.7) * 0.8)
	_flow = lerpf(_flow, 1.0 if figures and figures.en_flow else 0.0, 1.0 - exp(-4.0 * dt))
	objectif.set_shader_parameter("vitesse", _vit)
	objectif.set_shader_parameter("choc", _choc)
	objectif.set_shader_parameter("parasite", p)
	objectif.set_shader_parameter("flow", _flow if not _zen() else 0.0)
	objectif.set_shader_parameter("filtre", int(Carnet.d.image) if etat in [VOL, PAUSE, BILAN] else 0)
	objectif.set_shader_parameter("t", fmod(tps, 100.0))
	objectif.set_shader_parameter("courbure", 0.10 if etat == VOL and drone and not drone.vue_poursuite else 0.03)
	if _poussieres:
		(_poussieres.material_override as ShaderMaterial).set_shader_parameter("vitesse", drone.velocity if drone and etat == VOL else Vector3.ZERO)
	_ajuste(dt)

## La résolution suit la puissance du téléphone.
func _ajuste(dt: float) -> void:
	_ips = lerpf(_ips, 1.0 / maxf(dt, 0.001), 0.04)
	if Carnet.r("qualite") != 1 or Carnet.muet or etat != VOL:
		return
	if _ips < 52.0 and _echelle > 0.5:
		_echelle = maxf(0.5, _echelle - dt * 0.12)
	elif _ips > 57.5 and _echelle < 0.95:
		_echelle = minf(0.95, _echelle + dt * 0.02)
	var v := snappedf(_echelle, 0.05)
	if absf(get_viewport().scaling_3d_scale - v) > 0.01:
		get_viewport().scaling_3d_scale = v

func _camera_menu(dt: float) -> void:
	var l := Donnees.parcours(carte_nom)
	if l.is_empty():
		return
	if not cam_menu.current:
		cam_menu.make_current()
	_t_menu += dt * 2.3
	var ch: PackedVector3Array = l[0].chemin
	var n := ch.size() - 12
	var k := pingpong(_t_menu + n * 0.3, n - 1.0)
	var i := int(k)
	var p := ch[i].lerp(ch[i + 1], k - i)
	var a := (ch[i + 9] - p).normalized()
	var b := cam_menu.global_basis
	var veut := Basis.looking_at(a, Vector3.UP if absf(a.y) < 0.97 else b.y)
	cam_menu.global_position = p
	cam_menu.global_basis = b.slerp(veut, 1.0 - exp(-0.9 * dt)).orthonormalized()
	var lu := carte.lumiere(p).lerp(carte.lumiere(p + a * 5.0), 0.45)
	drone.expo = lerpf(drone.expo, Ambiance.exposition(lu), 1.0 - exp(-1.6 * dt))
	var f := Ambiance.force_phare(lu)
	var gs := RenderingServer
	gs.global_shader_parameter_set("g_expo", drone.expo)
	gs.global_shader_parameter_set("g_temps", fmod(Time.get_ticks_msec() * 0.001, 3600.0))
	gs.global_shader_parameter_set("g_phare_pos", p)
	gs.global_shader_parameter_set("g_phare_dir", a)
	gs.global_shader_parameter_set("g_phare", Vector4(f, f * 0.93, f * 0.8, 0.52))
	gs.global_shader_parameter_set("g_drone", Vector4(0, -999, 0, 0))
	carte.vois(p)
