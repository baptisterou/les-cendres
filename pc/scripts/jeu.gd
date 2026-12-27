class_name Jeu
extends Node
## Le chef d'orchestre : ouverture du studio, chargement, titre, partie, écrans, image.

var _lent := 0.0
var partie: Partie
var sons := Sons.new()
var commandes := Commandes.new()
var hud := Hud.new()
var ecrans := Ecrans.new()
var signature: Signature
var _couche := CanvasLayer.new()
var _voile := ColorRect.new()
var _images := Label.new()
var _pret := false
var au_titre := true
var resultat := {}
var _cam: Camera3D
var _tt := 0.0
var _avant_arene := {}
var _musique_t := 0.0
var cinema: Cinema
var robot: Node = null               # essais automatiques

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	Etat.charge_reglages()
	Commandes.installe()
	if not FileAccess.file_exists(Etat.REGLAGES):
		Etat.r.qualite = _devine_qualite()
	applique_ecran()
	add_child(sons)
	commandes.process_mode = PROCESS_MODE_PAUSABLE
	add_child(commandes)
	add_child(_couche)
	_couche.add_child(hud)
	_couche.add_child(ecrans)
	ecrans.jeu = self
	hud.visible = false
	_voile.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_voile.color = Color(0.016, 0.020, 0.026, 0.0)
	_voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_couche.add_child(_voile)
	_images = Style.texte("", 22, Style.VERT, Style.fin)
	_images.position = Vector2(20, 12)
	_couche.add_child(_images)
	signature = Signature.new()
	_couche.add_child(signature)
	sons.joue("shotz", 0.9)
	get_viewport().disable_3d = true             # rien à montrer du monde tant qu'il se construit
	partie = Partie.new()
	partie.process_mode = PROCESS_MODE_PAUSABLE
	add_child(partie)
	partie.monde.peuple.avancee.connect(func(p: float) -> void: signature.part = p)
	await get_tree().process_frame
	await partie.batit(sons, commandes)
	applique_qualite()
	commandes.drone = partie.drone
	hud.branche(partie)
	partie.flash.connect(func() -> void: _eclat(Color(1, 1, 1), 0.7, 0.5))
	partie.endormi.connect(_sommeil)
	partie.recit.demande_choix.connect(func() -> void: ouvre_ecran("choix"))
	partie.recit.ecran_titre.connect(_carton)
	partie.recit.fin.connect(func(_c: String) -> void: _generique())
	cinema = Cinema.new()
	add_child(cinema)
	cinema.prepare(self)
	partie.recit.debut.connect(cinema.ouverture)
	partie.recit.mission_finie.connect(cinema.cloture)
	partie.recit.mission_finie.connect(func(_i: int) -> void:      # l'autonomie grandit avec l'histoire
		var d := partie.drone
		var avant := d.autonomie
		d.autonomie += Drone.GAIN_MISSION
		d.batterie = d.autonomie
		partie.annonce.emit("Autonomie +%d s" % int(d.autonomie - avant), "Batterie : %d min %02d" % [int(d.autonomie) / 60, int(d.autonomie) % 60]))
	partie.arene.terminee.connect(func(g: bool, pl: int, cl: Array) -> void:
		resultat = {"gagnee": g, "place": pl, "classement": cl}
		if g and partie.arene.rang >= 2:
			partie.gagne_peau("or")
		sons.joue("flow" if g else "flow_fin", 0.9)
		await get_tree().create_timer(1.6).timeout
		if partie.arene.ouverte:
			ouvre_ecran("resultat"))
	_cam = Camera3D.new()
	_cam.far = 16000
	_cam.fov = 62
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_cam)
	while not signature.fini and not ("essai" in " ".join(OS.get_cmdline_user_args())):
		await get_tree().process_frame
	get_viewport().disable_3d = false
	_pret = true
	titre(true)
	var t := create_tween()
	t.tween_property(signature, "modulate:a", 0.0, 0.8)
	t.tween_callback(signature.queue_free)
	if robot == null:
		_essai()

func _essai() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("essai="):
			robot = load("res://tools/%s.gd" % a.trim_prefix("essai=")).new()
			add_child(robot)
			robot.demarre(self)

# ------------------------------------------------------------ image
func _devine_qualite() -> int:
	match RenderingServer.get_video_adapter_type():
		RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: return 0
		RenderingDevice.DEVICE_TYPE_CPU: return 0
	return 2

func applique_ecran() -> void:
	if DisplayServer.get_name() == "headless" or "essai" in " ".join(OS.get_cmdline_user_args()):
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if Etat.r.fenetre else DisplayServer.WINDOW_MODE_FULLSCREEN)
	if Etat.r.fenetre:
		DisplayServer.window_set_size(Vector2i(1600, 900))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Etat.r.vsync else DisplayServer.VSYNC_DISABLED)

## Quatre niveaux : ce qui coûte le plus tombe d'abord.
var _pellicule: ColorRect
func applique_qualite() -> void:
	var q := int(Etat.r.qualite)
	var v := get_viewport()
	var e := partie.monde.ciel.env
	var s := partie.monde.ciel.soleil
	partie.reflets.voulu = q >= 2 and bool(Etat.r.reflets)
	if _pellicule == null:
		var couche := CanvasLayer.new()
		couche.layer = -1                        # sur le monde, sous toute l'interface
		add_child(couche)
		_pellicule = ColorRect.new()
		_pellicule.set_anchors_preset(Control.PRESET_FULL_RECT)
		_pellicule.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var mp := ShaderMaterial.new()
		mp.shader = load("res://shaders/pellicule.gdshader")
		_pellicule.material = mp
		couche.add_child(_pellicule)
	_pellicule.visible = bool(Etat.r.film)
	e.adjustment_color_correction = Ciel.etalonnage() if Etat.r.film and e.adjustment_color_correction == null else (e.adjustment_color_correction if Etat.r.film else null)
	e.glow_enabled = q >= 1 or bool(Etat.r.film)
	var ech: float = Etat.r.echelle
	v.scaling_3d_scale = ech * [0.77, 0.9, 1.0, 1.0][q]
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if q >= 1 else Viewport.SCALING_3D_MODE_FSR
	v.use_taa = false
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	v.fsr_sharpness = 0.35
	v.mesh_lod_threshold = [3.0, 1.6, 1.0, 0.6][q]
	v.positional_shadow_atlas_size = [1024, 2048, 4096, 4096][q]
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096, 6144][q], q < 3)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])
	s.directional_shadow_max_distance = [260.0, 450.0, 800.0, 1200.0][q]
	s.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if q == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	e.ssao_enabled = q >= 1
	e.ssil_enabled = q >= 3
	e.ssr_enabled = q >= 3
	e.volumetric_fog_enabled = q >= 1
	e.sky.radiance_size = Sky.RADIANCE_SIZE_256
	partie.monde.peuple.portee([70.0, 110.0, 150.0, 220.0][q])
	var h := partie.monde.peuple.herbes
	h[1].set_meta("coupe", q == 0)
	partie.monde.relief.detail([0.6, 0.8, 1.0, 1.4][q])
	partie.drone.lampe.shadow_enabled = q >= 1
	for i in partie.lueurs._lampes.size():
		partie.lueurs._lampes[i].shadow_enabled = i < [0, 1, 3, 6][q]

func _eclat(c: Color, a: float, d: float) -> void:
	_voile.color = Color(c, a)
	create_tween().tween_property(_voile, "color:a", 0.0, d)

func _fondu(f: Callable, d := 0.45) -> void:
	_voile.color = Color(0.016, 0.020, 0.026, 0.0)
	var t := create_tween()
	t.tween_property(_voile, "color:a", 1.0, d)
	t.tween_callback(f)
	t.tween_interval(0.15)
	t.tween_property(_voile, "color:a", 0.0, d * 1.4)

# ------------------------------------------------------------ enchaînements
func titre(tout_de_suite := false) -> void:
	var f := func() -> void:
		get_tree().paused = false
		if partie.lancee:
			partie.quitte()
		au_titre = true
		hud.visible = false
		commandes.actif = false
		Etat.ouvre(0)
		partie.lueurs.eteint_tout()
		for q in Etat.d.relais:
			partie.lueurs.allume(q, true)
		partie._carte_courant()
		partie.monde.ciel.heure = 19.5
		partie.monde.ciel.avance = false
		partie.monde.ciel.pose_meteo("clair", true)
		partie.monde.ciel.expo = partie.monde.ciel.cible_expo()
		_cam.make_current()
		partie.drone.visible = false
		sons.silence_radio = true
		sons.change_musique("ocean")
		sons.couches(1.0, 0.55, 0.3)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		ecrans._pile.clear()
		ecrans._montre("titre")
	if tout_de_suite:
		f.call()
	else:
		_fondu(f)

func joue(place: int, neuve: bool) -> void:
	_fondu(func() -> void:
		if neuve:
			Etat.nouvelle(place)
		else:
			Etat.ouvre(place)
		if place == 1:
			_prepare_balade(neuve)
		_entre())

## La balade part avec ce que l'histoire a déjà donné : peintures, drones, et toute la carte ouverte.
func _prepare_balade(neuve: bool) -> void:
	Etat.d.balade = true
	var h := Etat.lis(0)
	if not h.is_empty():
		for k in ["peaux", "modeles"]:
			for x in h[k]:
				Etat.trouve(k, x)
	for b in Baie.BORNES:                       # la carte a pu grandir depuis la dernière balade
		if not Etat.d.bornes.has(b):
			Etat.d.bornes.append(b)
	if neuve:
		Etat.d.relais = Baie.QUARTIERS.keys()
		Etat.d.bornes = Baie.BORNES.keys()
		Etat.d.chapitre = Histoire.nb()
		for f in ["roue", "phare", "vent", "eau", "radio"]:
			Etat.marque(f)
		Etat.d.borne = "digue"
		Etat.d.heure = 19.2

func _entre() -> void:
	ecrans._pile.clear()
	ecrans._vide()
	ecrans.page = ""
	ecrans._fond.visible = false
	au_titre = false
	partie.drone.visible = true
	partie.drone.cam.make_current()
	partie.entre()
	hud.visible = true
	commandes.actif = true
	if Etat.fait("radio") and Etat.d.balade:
		partie.radio(true)
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	sons.change_musique("baie")

func ouvre_ecran(p: String) -> void:
	get_tree().paused = p != "generique"
	commandes.actif = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	hud.visible = p == "choix"
	sons.etouffe(p != "generique" and p != "choix")
	ecrans._pile.clear()
	ecrans._montre(p)

func ferme_ecran() -> void:
	get_tree().paused = false
	hud.visible = true
	commandes.actif = true
	sons.etouffe(false)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func lance_arene(r: int) -> void:
	_fondu(func() -> void:
		get_tree().paused = false
		if partie.arene.ouverte:
			partie.arene.ferme()
		elif not partie.lancee:
			_avant_arene = {}
			Etat.ouvre(0)
			Etat.arene_seule = true
			Etat.trouve("relais", "stade")
			_entre()
		else:
			var p := partie.drone.global_position
			_avant_arene = {"p": p, "c": partie.drone.cap}
			partie.argos.vide()
		ecrans._pile.clear()
		ecrans._vide()
		ecrans.page = ""
		ecrans._fond.visible = false
		partie.recit._repere.visible = false
		ferme_ecran()
		partie.arene.ouvre(r)
		sons.change_musique("mirage"))

func quitte_arene() -> void:
	partie.arene.ferme()
	if _avant_arene.is_empty():
		partie.lancee = false
		titre()
	else:
		ecrans.ferme()
		partie.drone.place(_avant_arene.p + Vector3.UP, _avant_arene.c)
		partie.recit._repere.visible = partie.recit.marque != Vector3.INF and not Etat.d.balade
		Etat.garde()

func _sommeil() -> void:
	sons.joue("flow_fin", 0.8, 0.6)
	_fondu(func() -> void: partie.rappelle(), 0.9)

func _carton() -> void:
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_couche.add_child(c)
	for x in [["ANGLE MORT", 170, Style.BLANC, Style.gras, 0.32], ["La Baie", 78, Style.ORANGE, Style.main_, 0.50], ["Shotz Games", 28, Style.GRIS, Style.demi, 0.62]]:
		var l := Style.texte(x[0], x[1], x[2], x[3])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position.y = _couche.get_viewport().get_visible_rect().size.y * x[4]
		l.size.x = _couche.get_viewport().get_visible_rect().size.x
		c.add_child(l)
	c.modulate.a = 0.0
	hud.visible = false
	sons.joue("baleine1", 0.9)
	var t := create_tween()
	t.tween_property(c, "modulate:a", 1.0, 1.4)
	t.tween_interval(3.2)
	t.tween_property(c, "modulate:a", 0.0, 1.2)
	t.tween_callback(func() -> void: c.queue_free(); hud.visible = not au_titre)

func _generique() -> void:
	if Etat.d.fin == "choeur":
		partie.gagne_peau("choeur")
	partie.gagne_peau("cinquantedeux")
	ouvre_ecran("generique")
	sons.change_musique("ocean")
	sons.couches(1.0, 1.0, 1.0)

func apres_fin() -> void:
	ecrans.ferme()
	sons.change_musique("baie")

func _unhandled_input(e: InputEvent) -> void:
	if not _pret or au_titre or ecrans.ouvert():
		return
	if e.is_action_pressed("pause"):
		ouvre_ecran("pause")
	elif e.is_action_pressed("carte") and not partie.arene.ouverte and partie.courses.en_cours < 0:
		ouvre_ecran("carte")
	elif e.is_action_pressed("vue"):
		Etat.r.poursuite = not Etat.r.poursuite
		partie.drone.vue_poursuite = Etat.r.poursuite
		Etat.garde_reglages()
	elif e.is_action_pressed("retour"):              # coincé : la dernière porte en course, sinon la dernière borne
		if partie.courses.en_cours >= 0:
			partie.courses.revenu()
		elif not partie.arene.ouverte and not partie.drone.fige:
			_fondu(func() -> void: partie.voyage(Etat.d.borne), 0.25)
	elif e.is_action_pressed("phare"):
		partie.drone.phare_force = 0.0 if partie.drone.phare > 0.3 else 1.0
		sons.joue("clic", 0.6)
	elif e.is_action_pressed("objet"):
		partie.utilise()
	elif e.is_action_pressed("objet_suivant"):
		partie.objet_suivant()
	elif e.is_action_pressed("radio") and Etat.fait("radio"):
		partie.radio(not partie.radio_allumee)
	elif e.is_action_pressed("ath"):
		hud.visible = not hud.visible
	elif e.is_action_pressed("plein"):
		Etat.r.fenetre = not Etat.r.fenetre
		applique_ecran()
		Etat.garde_reglages()
	elif e.is_action_pressed("photo"):
		_photo()
	elif e.is_action_pressed("heure") and Etat.d.balade:
		partie.monde.ciel.heure = fposmod(partie.monde.ciel.heure + 1.0, 24.0)
	elif e.is_action_pressed("meteo") and Etat.d.balade:
		var l := Ciel.TEMPS.keys()
		partie.monde.ciel.pose_meteo(l[(l.find(partie.monde.ciel.meteo) + 1) % l.size()])
	elif e.is_action_pressed("agit"):
		_agit()
	elif e is InputEventMouseButton and e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _photo() -> void:
	var v := hud.visible
	hud.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	hud.visible = v
	var d := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	if d == "" or not DirAccess.dir_exists_absolute(d):
		d = OS.get_user_data_dir()
	im.save_png(d.path_join("Angle Mort %s.png" % Time.get_datetime_string_from_system().replace(":", "-")))
	sons.joue("clic", 1.0, 0.7)
	_eclat(Color.WHITE, 0.6, 0.4)
	hud.annonce("Photo gardée", "Dans ton dossier Images", 1.6)

## Ce que la touche « agir » ferait ici.
func action() -> Array:
	if partie.arene.ouverte or partie.courses.en_cours >= 0 or not partie.drone.vivant():
		return []
	var c := partie.courses.proche(partie.drone.global_position)
	if c >= 0 and partie.argos.etoiles() == 0 and not partie.recit.combat_en_cours():
		return ["Course : %s" % Courses.L[c].nom, func() -> void: partie.courses.commence(c)]
	if Etat.a("relais", "stade") and partie.drone.global_position.distance_to(partie.arene.centre) < 40.0 and not partie.recit.active:
		return ["Entrer dans l'arène", func() -> void: ouvre_ecran("arene")]
	var b := partie.borne_proche()
	if b != "" and partie.bornes[b].ouverte and partie.argos.etoiles() == 0:
		return ["Atelier", func() -> void: Etat.d.borne = b; ouvre_ecran("atelier")]
	return []

func _agit() -> void:
	var a := action()
	if not a.is_empty():
		a[1].call()

## Tant que le joueur n'a rien choisi, l'image se règle sur sa machine : on descend vite, on ne remonte pas.
func _adapte(dt: float) -> void:
	if Etat.r.choisie or Etat.essai or get_tree().paused or not get_window().has_focus():
		_lent = 0.0
		return
	var f := Engine.get_frames_per_second()
	_lent = _lent + dt if f < 48.0 else maxf(0.0, _lent - dt * 2.0)
	if _lent > 5.0:
		_lent = -3.0
		if int(Etat.r.qualite) > 0:
			Etat.r.qualite = int(Etat.r.qualite) - 1
		elif float(Etat.r.echelle) > 0.65:
			Etat.r.echelle = 0.75 if float(Etat.r.echelle) > 0.8 else 0.6
		else:
			return
		applique_qualite()
		Etat.garde_reglages()

func _process(dt: float) -> void:
	_images.text = "%d" % Engine.get_frames_per_second() if Etat.r.images else ""
	if not _pret:
		return
	_adapte(dt)
	if au_titre:
		_tt += dt
		var a := _tt * 0.012 + 0.6
		var c := Vector3(-560, 0, 520)
		var p := c + Vector3(cos(a) * 760.0, 0, sin(a) * 760.0)
		p.y = maxf(maxf(Relief.hauteur(p.x, p.z), 0.0) + 46.0, 62.0)
		_cam.global_position = _cam.global_position.lerp(p, 1.0 if _tt < 0.1 else 1.0 - exp(-0.8 * dt))
		_cam.look_at(Vector3(-160, 34, 230) + Vector3(cos(a), 0, sin(a)) * -120.0)
		partie.monde.vois(_cam)
		partie.lueurs.vois(_cam.global_position, dt)
		sons.ambiance(_cam.global_position, partie.monde.ciel.nuit, 0.0, 0.0)
		return
	if get_tree().paused:
		sons.vole(partie.drone, dt)
		return
	sons.vole(partie.drone, dt)
	var a2 := action()
	hud.invite("%s   %s" % [commandes.touche("agit"), a2[0]] if not a2.is_empty() else "")
	_musique_t -= dt
	if _musique_t < 0.0:
		_musique_t = 0.5
		_choisis_musique()

func _choisis_musique() -> void:
	var c := partie.monde.ciel
	var d := partie.drone
	sons.ambiance(d.global_position, c.nuit, c.etat[3], 1.0 - d.ouverture)
	var f := partie.figures
	if partie.arene.ouverte:
		sons.change_musique("mirage")
		sons.couches(1.0, 1.0, 1.0 if f.en_flow or partie.arene.t < 40.0 else 0.3)
	elif partie.argos.etoiles() > 0 or partie.recit.combat_en_cours() or partie.argos.forces > 0:
		sons.change_musique("centrale")
		sons.couches(1.0, 1.0, 1.0 if partie.argos.etoiles() > 2 or f.en_flow else 0.0)
	elif partie.courses.en_cours >= 0:
		sons.change_musique("sanatorium")
		sons.couches(1.0, 1.0, 1.0 if f.en_flow else 0.35)
	else:
		var m := "nuit" if c.nuit > 0.6 else "baie"
		if partie.recit.active and int(Etat.d.chapitre) >= Histoire.nb() - 1 or partie.recit.e.get("t", "") == "fin":
			m = "ocean"
		sons.change_musique(m)
		var v := clampf(d.velocity.length() / 26.0, 0.0, 1.0)
		sons.couches(0.9, 0.25 + 0.75 * v, 1.0 if f.en_flow else 0.5 * smoothstep(0.6, 1.0, v))

func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_CLOSE_REQUEST and partie:
		partie.sauve()
	elif q == NOTIFICATION_APPLICATION_FOCUS_OUT and _pret and not au_titre and not ecrans.ouvert() and robot == null and not partie.arene.ouverte:
		ouvre_ecran("pause")
