class_name Jeu
extends Node3D
## Le chef d'orchestre : caméra, doigts, déroulé des nuits, sauvegarde.

const SAUVE := "user://minuit.save"
const RECITS_VILLE := {
	1: [["basile", "Las Arenas. Du sable, des néons, et des mains très agiles. Garde l'œil ouvert, patron."]],
	2: [["odette", "Port-Jade, mon petit. Ici on murmure ses mises. Fais simple, fais beau, fais cher."]],
	3: [["lola", "Nordlys ! La nuit dure six mois. On n'a jamais eu autant de temps pour s'amuser."]],
}

var p: Partie
var salle: Salle
var foule: Foule
var ui: Ui
var tuto: Tuto
var son: Son
var cam := Camera3D.new()
var env := Environment.new()
var soleil := DirectionalLight3D.new()
var cible := Vector3(-3, 0, 6)
var cible_v := Vector3(-3, 0, 6)
var dist := 78.0
var dist_v := 46.0
var vitesse := 1
var pause := false
var temps := 0.0
var mode := ""                    # "", pose, ailes
var pose := {}                    # id, x, y, r, objet, raison
var choix_objet: Partie.Objet = null
var choix_client: Partie.Client = null
var doigts := {}
var depart := Vector2.ZERO
var bouge := false
var prend_fantome := false
var _ecart := 0.0
var _t_sale := 0.0
var _t_jeu_son := 0.0
var _confettis: CPUParticles3D
var nouveau := false
var reglages := {"sons": 1.0, "musique": 0.7, "tuto": 0}


func _ready() -> void:
	get_tree().quit_on_go_back = false
	_decor()
	son = Son.new()
	add_child(son)
	salle = Salle.new()
	add_child(salle)
	foule = Foule.new()
	add_child(foule)
	p = Partie.new()
	nouveau = not charger()
	if nouveau:
		_premiers_meubles()
	brancher()
	ui = Ui.new()
	ui.jeu = self
	add_child(ui)
	tuto = Tuto.new()
	tuto.jeu = self
	ui.racine.add_child(tuto)
	son.volume_sons = reglages.sons
	son.volume_musique = reglages.musique
	tout_redessiner()
	cadrer(true)
	ui.accueil()


func _premiers_meubles() -> void:
	for m in [["plante", 11, 22, 0], ["plante", 14, 22, 0], ["lampadaire", 6, 12, 0], ["lampadaire", 17, 12, 0]]:
		p.poser(m[0], m[1], m[2], m[3], true)


func _decor() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("120d24")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("b8a4ff")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.4
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = false
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	soleil.rotation_degrees = Vector3(-56, 12, 0)
	soleil.light_color = Color("ffdcb8")
	soleil.light_energy = 1.0
	soleil.shadow_enabled = true
	soleil.shadow_opacity = 0.72
	soleil.shadow_blur = 1.4
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	soleil.directional_shadow_max_distance = 130.0
	add_child(soleil)
	cam.fov = 26
	cam.near = 2.0
	cam.far = 220.0
	add_child(cam)
	cam.make_current()
	_confettis = CPUParticles3D.new()
	_confettis.emitting = false
	_confettis.one_shot = true
	_confettis.amount = 120
	_confettis.lifetime = 2.6
	_confettis.explosiveness = 0.9
	_confettis.direction = Vector3.UP
	_confettis.spread = 40
	_confettis.initial_velocity_min = 5
	_confettis.initial_velocity_max = 9
	_confettis.angular_velocity_max = 400
	_confettis.gravity = Vector3(0, -7, 0)
	var q := BoxMesh.new()
	q.size = Vector3(0.14, 0.02, 0.09)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	q.material = m
	_confettis.mesh = q
	var g := Gradient.new()
	g.colors = PackedColorArray([Color("ffd34d"), Color("ff5d8f"), Color("5ed0ff"), Color("7dffb0")])
	g.offsets = PackedFloat32Array([0, 0.33, 0.66, 1])
	_confettis.color_initial_ramp = g
	add_child(_confettis)


func brancher() -> void:
	p.argent_table.connect(_sur_argent)
	p.jackpot.connect(func(o, v):
		fete(centre(o))
		son.jouer("jackpot")
		ui.annonce("JACKPOT ! %s" % Donnees.euros(v), "piece"))
	p.message.connect(func(t, g): ui.avis(t, g))
	p.objets_changes.connect(tout_redessiner)
	p.nuit_finie.connect(_sur_fin)
	p.but_atteint.connect(func(t):
		ui.avis("Mission accomplie : " + t, "bien")
		son.jouer("succes"))
	p.chapitre_fini.connect(func(i): ui.chapitre_fini(i))
	p.incident.connect(func(e): ui.decision(e, true))
	p.son.connect(func(n): son.jouer(n))
	p.declic.connect(func(n): tuto.declic(n))


func tout_redessiner() -> void:
	salle.batiment(p)
	salle.objets(p)
	if ui:
		ui.a_jour()


func centre(o: Partie.Objet) -> Vector3:
	return Salle.centre_objet(o.id, o.x, o.y, o.r)


func fete(o: Vector3) -> void:
	_confettis.position = o + Vector3(0, 1.5, 0)
	_confettis.restart()


func _sur_argent(o: Partie.Objet, v: float) -> void:
	if absf(v) >= 4.0:
		ui.bulles.flotter(centre(o) + Vector3(0, 1.9, 0), v)


func _sur_fin(r: Dictionary) -> void:
	vitesse = 1
	choix_client = null
	ui.fermer()
	sauver()
	ui.rapport(r)


func ouvrir_portes() -> void:
	if p.ouvert:
		return
	annuler_pose()
	ui.fermer()
	p.ouvrir()
	sauver()
	ui.annonce("Nuit %d" % p.nuit, "porte")
	ui.a_jour()


func bloque() -> bool:
	return pause or ui.modale != null


# ---------- boucle ----------

func _process(dt: float) -> void:
	temps += dt
	if not bloque() and p.ouvert:
		var reste := minf(dt, 0.05) * vitesse
		while reste > 0.0 and p.ouvert:
			p.avancer(minf(reste, 0.055))
			reste -= 0.055
	_camera(dt)
	_foule()
	salle.animer(temps, p)
	_t_sale -= dt
	if _t_sale < 0.0:
		_t_sale = 0.4
		salle.saletes(p)
		son.foule = clampf(p.clients.size() / 60.0, 0.0, 1.0)
		son.piste = 1 if not p.ouvert else (2 if p.heure > Partie.DUREE_NUIT * 0.45 and p.chapitre >= 2 else 0)
	if p.ouvert and not bloque():
		_t_jeu_son -= dt
		if _t_jeu_son < 0.0:
			_t_jeu_son = randf_range(0.25, 0.9)
			for o in p.objets:
				if o.anim > 0.9 and randf() < 0.4:
					if Donnees.est_machine(o.id):
						son.jouer("slot", randf_range(0.85, 1.25))
					elif o.id == "roulette":
						son.jouer("roulette", randf_range(0.9, 1.1), 1.5)
					elif Donnees.est_table(o.id):
						son.jouer("carte" if randf() < 0.6 else "jetons", randf_range(0.9, 1.2))
					else:
						continue
					break


func _camera(dt: float) -> void:
	var k := 1.0 - exp(-dt * 9.0)
	cible = cible.lerp(cible_v, k)
	dist = lerpf(dist, dist_v, k * 0.7)
	poser_camera()


func poser_camera() -> void:
	var incl := deg_to_rad(lerpf(33.0, 43.0, clampf((dist - 18.0) / 50.0, 0, 1)))
	var d := Vector3(sin(PI / 4) * cos(incl), sin(incl), cos(PI / 4) * cos(incl))
	cam.position = cible + d * dist
	cam.look_at(cible)


func cadrer(vite := false) -> void:
	var mi := Vector2(99, 99)
	var ma := Vector2(-99, -99)
	for a in p.ailes:
		mi = mi.min(Vector2(a))
		ma = ma.max(Vector2(a) + Vector2.ONE)
	cible_v = Salle.monde((mi + ma) * 3.0) + Vector3(1.5, 0, 1.5)
	dist_v = clampf(30.0 + maxf(ma.x - mi.x, ma.y - mi.y) * 17.0, 40.0, 95.0)
	if vite:
		cible = cible_v
		dist = dist_v * 1.7


func _foule() -> void:
	foule.debut()
	for c in p.clients:
		if c.cache:
			continue
		var assis := 0.0
		var y := 0.0
		var pos: Vector2 = c.pos
		if c.etat == 2 and c.objet:
			var id: String = c.objet.id
			if id in ["sous1", "sous2", "videopoker", "mega", "blackjack", "roulette", "poker", "courses", "baccara", "bar", "scene"]:
				assis = 1.0
				y = 0.13 if id == "bar" else 0.0
		var marche := 1.0 if c.etat == 3 or (c.pi < c.chemin.size() and c.etat != 2) else 0.0
		foule.ajouter(c.forme, Salle.monde(pos, y), c.dir, c.teinte, c.graine, marche, assis, 1.0 if c.repere else (0.6 if c == choix_client else 0.0))
	if p.ouvert:
		for e in p.employes:
			var f := 5
			match e.metier:
				"securite": f = 6
				"menage", "technicien": f = 7
				"artiste": f = 3
			var y := 0.38 if e.metier == "artiste" and e.travaille else 0.0
			var m := 0.0 if e.pi >= e.chemin.size() else 1.0
			if e.metier == "artiste" and e.travaille:
				m = 0.35
			foule.ajouter(f, Salle.monde(e.pos, y), e.dir, Donnees.METIERS[e.metier].couleur, fmod(e.uid * 0.377, 1.0), m, 0.75 if e.travaille and e.metier in ["croupier", "serveur"] else 0.0)
	foule.fin()


# ---------- doigts ----------

func au_sol(ecran: Vector2, h := 0.0) -> Vector3:
	var o := cam.project_ray_origin(ecran)
	var d := cam.project_ray_normal(ecran)
	return o + d * ((h - o.y) / d.y)


func _unhandled_input(e: InputEvent) -> void:
	if ui.modale != null:
		return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		dist_v = clampf(dist_v * (0.9 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.1), 17.0, 105.0)
	elif e is InputEventScreenTouch:
		if e.pressed:
			doigts[e.index] = e.position
			if doigts.size() == 1:
				depart = e.position
				bouge = false
				prend_fantome = false
				if mode == "pose":
					var c := Salle.case(au_sol(e.position, 0.4))
					var t := Donnees.taille(pose.id, pose.r)
					prend_fantome = Rect2(pose.x, pose.y, t.x, t.y).grow(0.7).has_point(c)
					_decale = Vector2(pose.x, pose.y) - c
			else:
				bouge = true
				prend_fantome = false
				_ecart = 0.0
		elif doigts.has(e.index):
			doigts.erase(e.index)
			if doigts.is_empty() and not bouge:
				toucher(e.position)
			_ecart = 0.0
	elif e is InputEventScreenDrag and doigts.has(e.index):
		if doigts.size() == 1:
			if not bouge and e.position.distance_to(depart) > 16.0:
				bouge = true
			if bouge:
				if prend_fantome:
					var c := Salle.case(au_sol(e.position, 0.4)) + _decale
					placer_fantome(int(round(c.x)), int(round(c.y)))
				else:
					var a := au_sol(doigts[e.index])
					var b := au_sol(e.position)
					_glisser(a - b)
			doigts[e.index] = e.position
		elif doigts.size() == 2:
			var autre: Vector2 = Vector2.ZERO
			for i in doigts:
				if i != e.index:
					autre = doigts[i]
			var av: Vector2 = (doigts[e.index] + autre) * 0.5
			var ap: Vector2 = (e.position + autre) * 0.5
			var l0: float = doigts[e.index].distance_to(autre)
			var l1: float = e.position.distance_to(autre)
			_glisser(au_sol(av) - au_sol(ap))
			if l1 > 20.0:
				dist_v = clampf(dist_v * l0 / l1, 17.0, 105.0)
				dist = lerpf(dist, dist_v, 0.6)
			doigts[e.index] = e.position

var _decale := Vector2.ZERO


func _glisser(d: Vector3) -> void:
	cible_v += Vector3(d.x, 0, d.z)
	cible_v.x = clampf(cible_v.x, -19, 19)
	cible_v.z = clampf(cible_v.z, -15, 20)
	cible = cible_v
	poser_camera()


func toucher(ecran: Vector2) -> void:
	match mode:
		"pose":
			var c := Salle.case(au_sol(ecran))
			var t := Donnees.taille(pose.id, pose.r)
			placer_fantome(int(floor(c.x - (t.x - 1) * 0.5)), int(floor(c.y - (t.y - 1) * 0.5)))
			return
		"ailes":
			var c := Salle.case(au_sol(ecran))
			var a := Vector2i(int(floor(c.x / 6.0)), int(floor(c.y / 6.0)))
			if a in p.ailes_possibles():
				ui.demander_aile(a)
			return
	# un client ? on cherche au plus près du doigt
	var mieux: Partie.Client = null
	var md := 46.0
	for c in p.clients:
		if c.cache:
			continue
		var s := cam.unproject_position(Salle.monde(c.pos, 0.85))
		var d := s.distance_to(ecran) * (0.45 if c.repere else 1.0)
		if d < md:
			md = d
			mieux = c
	var o := _objet_sous(ecran)
	if mieux and (md < 26.0 or o == null or mieux.repere):
		choix_client = mieux
		choix_objet = null
		salle.sans_apercu()
		son.jouer("clic")
		ui.panneau_client(mieux)
		return
	if o:
		choisir_objet(o)
		return
	choix_client = null
	choix_objet = null
	salle.sans_apercu()
	ui.fermer()


func choisir_objet(o: Partie.Objet) -> void:
	choix_objet = o
	choix_client = null
	salle.surligner(o.id, o.x, o.y, o.r)
	son.jouer("clic")
	ui.panneau_objet(o)


func _objet_sous(ecran: Vector2) -> Partie.Objet:
	var o := cam.project_ray_origin(ecran)
	var d := cam.project_ray_normal(ecran)
	var mieux: Partie.Objet = null
	var md := 1e9
	for ob in salle.noeuds:
		var n: MeshInstance3D = salle.noeuds[ob]
		var inv := n.global_transform.affine_inverse()
		var boite := n.mesh.get_aabb()
		var r = boite.intersects_ray(inv * o, inv.basis * d)
		if r != null:
			var l: float = (n.global_transform * (r as Vector3)).distance_to(o)
			if l < md:
				md = l
				mieux = ob
	return mieux


# ---------- pose ----------

func commencer_pose(id: String, objet: Partie.Objet = null) -> void:
	ui.fermer(true)
	mode = "pose"
	choix_objet = null
	choix_client = null
	pose = {"id": id, "x": 0, "y": 0, "r": 0, "objet": objet}
	if objet:
		pose.x = objet.x
		pose.y = objet.y
		pose.r = objet.r
		salle.noeuds[objet].visible = false
	else:
		_chercher_place()
	placer_fantome(pose.x, pose.y)
	ui.barre_pose()


func _chercher_place() -> void:
	## Une première position valable, près de ce que l'on regarde.
	var vp := get_viewport().get_visible_rect().size
	var c := Salle.case(au_sol(Vector2(vp.x * 0.5, vp.y * 0.45)))
	var m := Vector2i(int(c.x), int(c.y))
	if pose.has("suite"):
		m = Vector2i(pose.x, pose.y)
	var l := []
	for y in Partie.NY:
		for x in Partie.NX:
			if p.a_nous(Vector2i(x, y)):
				l.append([Vector2(x - m.x, y - m.y).length() + (0.0 if (x + y) % 2 == 0 else 0.3), x, y])
	l.sort_custom(func(a, b): return a[0] < b[0])
	for r in [pose.r, (pose.r + 1) % 4]:
		for i in mini(l.size(), 260):
			if p.peut_poser(pose.id, l[i][1], l[i][2], r) == "":
				pose.x = l[i][1]
				pose.y = l[i][2]
				pose.r = r
				return
	pose.x = clampi(m.x, 0, Partie.NX - 1)
	pose.y = clampi(m.y, 0, Partie.NY - 1)


func placer_fantome(x: int, y: int) -> void:
	var t := Donnees.taille(pose.id, pose.r)
	var av := [pose.x, pose.y]
	pose.x = clampi(x, 0, Partie.NX - t.x)
	pose.y = clampi(y, 0, Partie.NY - t.y)
	pose["raison"] = p.peut_poser(pose.id, pose.x, pose.y, pose.r, pose.objet)
	if pose.raison == "" and not pose.objet and p.argent < p.prix(pose.id):
		pose.raison = "Pas assez d'argent"
	if av != [pose.x, pose.y]:
		son.jouer("clic", 1.4, 0.05)
	salle.apercu(pose.id, pose.x, pose.y, pose.r, pose.objet.niveau if pose.objet else 1, pose.raison == "")
	ui.maj_pose()


func tourner() -> void:
	var a := Donnees.taille(pose.id, pose.r)
	pose.r = (pose.r + 1) % 4
	var b := Donnees.taille(pose.id, pose.r)
	placer_fantome(pose.x + (a.x - b.x) / 2, pose.y + (a.y - b.y) / 2)


func valider_pose() -> void:
	if pose.raison != "":
		son.jouer("erreur")
		ui.avis(pose.raison, "mal")
		return
	son.jouer("poser")
	vibrer(18)
	if pose.objet:
		var o: Partie.Objet = pose.objet
		salle.noeuds[o].visible = true
		mode = ""
		salle.sans_apercu()
		p.deplacer(o, pose.x, pose.y, pose.r)
		ui.fermer()
		sauver()
		return
	var id: String = pose.id
	p.poser(id, pose.x, pose.y, pose.r)
	sauver()
	var m := Donnees.objet(id)
	if mode != "pose":
		return
	if p.argent < p.prix(id) or not (Donnees.est_machine(id) or m.cat == "deco"):
		annuler_pose()
		ui.fermer()
		return
	pose["suite"] = true
	_chercher_place()
	placer_fantome(pose.x, pose.y)


func annuler_pose() -> void:
	if mode == "pose" and pose.objet and salle.noeuds.has(pose.objet):
		salle.noeuds[pose.objet].visible = true
	mode = ""
	salle.sans_apercu()


func mode_ailes() -> void:
	ui.fermer(true)
	mode = "ailes"
	salle.montrer_ailes(p, true)
	cadrer()
	dist_v = 80.0
	cible_v = Vector3(0, 0, 0)
	ui.barre_ailes()


# ---------- divers ----------

func vibrer(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func sauver() -> void:
	var d := p.en_dict()
	d["reglages"] = reglages
	var f := FileAccess.open(SAUVE + ".tmp", FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(d))
	f.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(SAUVE + ".tmp"), ProjectSettings.globalize_path(SAUVE))


func charger() -> bool:
	if OS.get_cmdline_user_args().has("--neuf") or not FileAccess.file_exists(SAUVE):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAUVE))
	if not d is Dictionary or not d.has("argent"):
		return false
	if d.has("reglages"):
		for k in d.reglages:
			reglages[k] = d.reglages[k]
	p.depuis_dict(d)
	return true


func recommencer() -> void:
	p = Partie.new()
	_premiers_meubles()
	brancher()
	reglages.tuto = 0
	apres_changement()
	ui.accueil()


func voyager(v: int) -> void:
	p.changer_ville(v)
	reglages.tuto = 99
	apres_changement()
	ui.recit_chapitre()


func apres_changement() -> void:
	mode = ""
	choix_objet = null
	choix_client = null
	pause = false
	vitesse = 1
	salle.sans_apercu()
	tuto.oublier()
	tout_redessiner()
	cadrer(true)
	ui.fermer()
	sauver()


func _notification(q: int) -> void:
	if q == NOTIFICATION_WM_GO_BACK_REQUEST and ui:
		if ui.modale != null:
			return
		if mode != "":
			annuler_pose()
			ui.fermer()
		elif ui.ouverte():
			ui.fermer()
		else:
			ui.menu_quitter()
	elif q in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST] and p and ui:
		sauver()
