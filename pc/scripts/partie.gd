class_name Partie
extends Node3D
## Une partie dans la baie : le monde, le drone, l'histoire, les découvertes. Aucun écran ici, seulement des signaux.

signal annonce(titre: String, sous: String)
signal flash
signal eclats_gagnes(n: int, ou: Vector3)
signal quartier_rallume(q: String, part: float)
signal peau_trouvee(id: String)
signal modele_trouve(id: String)
signal borne_ouverte(id: String)
signal recharge
signal reveil                          # batterie vide : retour à la borne
signal blesse(ou: Vector3)
signal endormi

var monde := Monde.new()
var drone := Drone.new()
var combat := Combat.new()
var argos := Argos.new()
var figures := Figures.new()
var lueurs := Lueurs.new()
var decouvertes := Decouvertes.new()
var recit := Recit.new()
var courses := Courses.new()
var arene := Arene.new()
var terrains := Terrains.new()
var pilote := Combat.Pilote.new()
var sons: Sons
var commandes: Commandes
var bornes := {}
var mats := {}
var lancee := false
var radio_allumee := false
var _charge := 0.0
var _reserve := 0.0
var _tir := 0.0
var _objet := 0
var _dernier_tireur: Object
var _dernier_t := 0.0
var _tic := 0
var _sol_vu := Vector3(1e9, 0, 1e9)
var _roue := 0.0
var _phare: Array[SpotLight3D] = []
var _eau: Array[Node3D] = []
var _courant: Image
var _tcourant: ImageTexture
var cible_visee: Object

func acte() -> int:
	return int(Histoire.L[mini(int(Etat.d.chapitre), Histoire.nb() - 1)].acte)

func touche(a: String) -> String:
	return commandes.touche(a) if commandes else a

func batit(s: Sons, c: Commandes, par_image := true) -> void:
	sons = s
	commandes = c
	Relief.charge()
	add_child(monde)
	await get_tree().process_frame
	await monde.peuple.batit(par_image)
	Baie.peuple = monde.peuple
	add_child(combat)
	combat.sons = sons
	add_child(argos)
	argos.jeu = self
	add_child(drone)
	drone.ciel = monde.ciel
	drone.fige = true
	pilote.d = drone
	combat.ajoute(pilote)
	pilote.touche_.connect(_touche)
	add_child(figures)
	figures.drone = drone
	add_child(lueurs)
	lueurs.prepare(monde.peuple, monde.ciel)
	scans = Scans.new()
	add_child(scans)
	scans.prepare()
	foyers = Foyers.new()
	add_child(foyers)
	foyers.prepare()
	habitants = Habitants.new()
	add_child(habitants)
	habitants.prepare(drone)
	reflets = Reflets.new()
	add_child(reflets)
	reflets.prepare(monde.mer, monde.ciel)
	for id in Baie.BORNES:
		var b := Borne.new()
		add_child(b)
		b.construis(id)
		bornes[id] = b
	var pm: Array = monde.peuple.poses.relais_argos
	for q in Baie.QUARTIERS:
		var ou: Vector2 = Baie.QUARTIERS[q].relais
		var m := Mat.new()
		add_child(m)
		var pr := Vector3.ZERO
		for t: Transform3D in pm:
			if Vector2(t.origin.x, t.origin.z).distance_to(ou) < 6.0:
				pr = t.origin
		m.prepare(q, self, pr)
		m.eteint.connect(_rallume)
		mats[q] = m
	await get_tree().physics_frame
	await get_tree().physics_frame
	add_child(decouvertes)
	decouvertes.prepare(self)
	add_child(courses)
	courses.prepare(self)
	add_child(arene)
	arene.prepare(self)
	add_child(recit)
	recit.prepare(self)
	add_child(terrains)
	terrains.prepare(self)
	_mobiles()
	figures.figure.connect(func(_n: String, _p: int, _g: bool, cle: String) -> void:
		recit.figure_faite(cle)
		if cle in ["looping", "immelmann", "orbite", "vrille"] or cle.begins_with("flip"):
			for q in mats:
				mats[q].figure_faite()
		Etat.d.figures = int(Etat.d.figures) + 1)
	figures.banque.connect(func(p: int, _n: int) -> void:
		Etat.d.score = int(Etat.d.score) + p
		if p >= 1500:
			gagne_eclats(mini(25, p / 1500), drone.global_position))
	drone.choc.connect(func(f: float) -> void:
		figures.casse(f)
		sons.joue("choc%d" % (randi() % 3), clampf(f / 12.0, 0.2, 1.0))
		sons.vibre(120, clampf(f / 14.0, 0.2, 1.0)))
	drone.ecrase.connect(_ecrase)
	drone.revenu.connect(_revenu)
	drone.plus_de_batterie.connect(func() -> void: _reserve = 9.0; annonce.emit("Batterie vide", "Encore quelques secondes de réserve"); sons.joue("perdu", 0.7))
	drone.retourne.connect(figures.immelmann)
	drone.figure_lancee.connect(func(n: String) -> void: figures.flip(n); sons.joue("turbo", 0.25, 1.6))
	drone.eclabousse.connect(func(f: float) -> void:
		Effets.gerbe(self, drone.global_position, Color(0.25, 0.32, 0.35), 40, 4.0 + f * 0.5, 0.8, 0.12, 9.0, Vector3.UP, 45.0)
		sons.joue("plouf", clampf(f / 12.0, 0.2, 0.9), randf_range(0.9, 1.1)))
	decouvertes.echo.connect(_echo)
	decouvertes.caisse.connect(_caisse)
	decouvertes.baleine.connect(func(_i: int) -> void:
		flash.emit()
		sons.joue("clic", 1.0, 0.7)
		sons.joue("trouve", 0.8)
		annonce.emit("Baleine peinte  %d / 12" % Etat.d.baleines.size(), Echos.BALEINES[_i][0])
		gagne_eclats(20, drone.global_position)
		Etat.garde())
	decouvertes.quartier.connect(func(q: String) -> void:
		if Etat.trouve("quartiers", q):
			annonce.emit(Baie.QUARTIERS[q].nom, "Lieu découvert" if Etat.a("relais", q) else "Un mât d'Argos tient ce quartier dans le noir"))
	terrains.entree.connect(func(id: String, premiere: bool) -> void:
		if premiere and not recit.active:
			annonce.emit(Baie.ZONES[id].nom, Baie.ZONES[id].mot))
	terrains.reussi.connect(_terrain)
	argos.alerte.connect(func(_n: int) -> void: sons.joue("reperage", 0.6))
	argos.seme.connect(func() -> void: figures.ajoute("Argos semé", 600, "esquive"); sons.joue("trouve", 0.5, 0.8))
	courses.finie.connect(func(i: int, _t: float, med: int, _r: bool) -> void:
		var k := "med%d" % i
		var av := int(Etat.d.records.get(k, 0))
		if med > av:
			Etat.d.records[k] = med
			gagne_eclats([0, 15, 35, 70][med] - [0, 15, 35, 70][av], drone.global_position)
		sons.joue("flow", 0.8)
		Etat.garde())

# ------------------------------------------------------------ partie
func entre() -> void:
	drone.modele_nom = Etat.d.modele
	drone.choisis(Etat.d.modele)
	regle_drone()
	for id in bornes:
		var q: String = Baie.BORNES[id].q
		bornes[id].regle(Etat.a("bornes", id), q != "" and not Etat.a("relais", q))
	for q in mats:
		mats[q].entame = false
		mats[q].regle(not Etat.a("relais", q))
	lueurs.eteint_tout()
	for q in Etat.d.relais:
		lueurs.allume(q, true)
	for z in Etat.d.zones:
		lueurs.allume("z_" + z, true)
	for x in decouvertes.echos:
		x.n.visible = not Etat.a("echos", str(x.i))
	for id in decouvertes.caisses:
		decouvertes.caisses[id].n.visible = not Etat.a("caisses", id)
	argos.vide()
	combat.vide()
	figures.remise()
	monde.ciel.heure = float(Etat.d.heure)
	monde.ciel.avance = true
	_carte_courant()
	if Etat.d.position != null and Etat.d.position is Array:
		var p: Array = Etat.d.position
		drone.place(decouvertes._degage(Vector3(p[0], p[1] + 0.5, p[2])), p[3])
	elif int(Etat.d.chapitre) == 0:
		drone.place(Histoire.lieu(Histoire.L[0].dep), deg_to_rad(Histoire.L[0].cap))
	else:
		_a_la_borne()
	drone.batterie = drone.autonomie
	drone.fige = false
	lancee = true
	_reserve = 0.0
	recit.reprend()

func quitte() -> void:
	sauve()
	lancee = false
	drone.fige = true
	argos.vide()
	courses.arrete()
	if arene.ouverte:
		arene.ferme()

func sauve() -> void:
	if not lancee or arene.ouverte or courses.en_cours >= 0:
		return
	var p := drone.global_position
	Etat.d.position = [p.x, p.y, p.z, drone.cap]
	Etat.d.heure = monde.ciel.heure
	Etat.garde()

func regle_drone() -> void:
	var r := Etat.r
	drone.inverse_vue = r.inverse
	drone.champ = r.champ
	drone.vue_poursuite = r.poursuite
	drone.mode = Drone.ACRO if r.acro else Drone.FLUIDE
	drone.roulis_camera = r.roulis > 0.05
	drone.solide = Etat.d.balade
	drone.infini = Etat.d.balade

func part() -> float:
	return 0.75 * Etat.d.relais.size() / float(Baie.QUARTIERS.size()) + 0.25 * clampf(float(Etat.d.chapitre) / Histoire.nb(), 0, 1)

func mat_permis(q: String) -> bool:
	if Etat.d.balade or arene.ouverte or courses.en_cours >= 0:
		return false
	if q == "valnoir" or q == "observatoire":      # ceux-là appartiennent à l'histoire
		return recit.finie() or recit.active and recit.e.get("q", "") == q or acte() > 3
	return int(Etat.d.chapitre) >= 2

func gagne_eclats(n: int, ou: Vector3) -> void:
	Etat.d.eclats = int(Etat.d.eclats) + n
	eclats_gagnes.emit(n, ou)
	sons.joue("cellule", 0.35, randf_range(0.95, 1.25))

func gagne_modele(id: String) -> void:
	if Etat.trouve("modeles", id):
		sons.joue("trouve", 0.9)
		modele_trouve.emit(id)
		Etat.garde()

func gagne_peau(id: String) -> void:
	if Etat.trouve("peaux", id):
		sons.joue("trouve", 0.9)
		peau_trouvee.emit(id)
		Etat.garde()

func _terrain(id: String) -> void:
	var n: int = Etat.d.zones.size()
	annonce.emit("Terrain conquis  %d / %d" % [n, Baie.ZONES.size()], Baie.ZONES[id].nom)
	gagne_eclats(40, drone.global_position)
	drone.batterie = drone.autonomie
	lueurs.allume("z_" + id)
	sons.joue("courant", 0.8)
	_carte_courant()
	if n >= 15:
		gagne_peau("vent")
	if n >= Baie.ZONES.size():
		gagne_peau("horizon")
	Etat.garde()

func _echo(i: int) -> void:
	sons.joue("echo", 0.6)
	recit.dis("habitant", Echos.L[i][1])
	gagne_eclats(8, drone.global_position)
	annonce.emit("Voix  %d / 52" % Etat.d.echos.size(), "")
	if Etat.d.echos.size() >= 52:
		gagne_peau("choeur")
	Etat.garde()

func _caisse(c: Dictionary) -> void:
	if c.has("peau"):
		gagne_peau(c.peau)
	elif c.has("modele"):
		gagne_modele(c.modele)
	elif c.has("objet"):
		Etat.d.sac[c.objet] = int(Etat.d.sac.get(c.objet, 0)) + int(c.nb)
		sons.joue("trouve", 0.8)
		annonce.emit("%s  +%d" % [Decouvertes.OBJETS[c.objet].nom, c.nb], Decouvertes.OBJETS[c.objet].mot)
	else:
		gagne_eclats(c.eclats, drone.global_position)
		annonce.emit("+%d éclats" % c.eclats, "")
	Etat.garde()

## Un quartier retrouve le courant.
func _rallume(q: String) -> void:
	Etat.trouve("relais", q)
	lueurs.allume(q)
	sons.joue("courant", 1.0)
	argos.calme()
	for m in argos.patrouilles.duplicate():
		if is_instance_valid(m):
			m.paralyse(3.0)
			m.vie = 1.0
	_carte_courant()
	gagne_eclats(25, drone.global_position)
	for id in bornes:
		if Baie.BORNES[id].q == q:
			ouvre_borne(id)
	if Etat.d.relais.size() == 8:
		gagne_peau("argos")
	if q == "stade":
		annonce.emit("L'arène est ouverte", "Reviens te battre au stade quand tu veux")
	quartier_rallume.emit(q, part())
	Etat.garde()

func ouvre_borne(id: String) -> void:
	bornes[id].regle(true)
	if Etat.trouve("bornes", id):
		borne_ouverte.emit(id)
		sons.joue("trouve", 0.7, 0.9)
		Etat.garde()

func borne_proche(d := 9.0) -> String:
	for id in bornes:
		if bornes[id].centre().distance_to(drone.global_position) < d:
			return id
	return ""

func _a_la_borne() -> void:
	var b: Borne = bornes[Etat.d.borne]
	drone.place(b.centre(), drone.cap)
	drone.batterie = drone.autonomie

func voyage(id: String) -> void:
	Etat.d.borne = id
	argos.vide()
	combat.vide()
	_a_la_borne()
	drone.invincible = 1.0

var oeil: Camera3D = null
var scans: Scans
var reflets: Reflets
var habitants: Habitants
var foyers: Foyers
var proche: Borne                 # la borne la plus proche : son faisceau monte dans le ciel, la mini-carte la montre toujours
var _proche_t := 0.0

func _faisceau_proche(dt: float) -> void:
	_proche_t -= dt
	if _proche_t > 0.0:
		return
	_proche_t = 0.4
	var m: Borne = null
	var dm := 1e18
	for id in bornes:
		var l: float = bornes[id].position.distance_squared_to(drone.global_position)
		if l < dm:
			dm = l
			m = bornes[id]
	if m != proche:
		if proche:
			proche.phare(false)
		proche = m
		if proche:
			proche.phare(true)

func _bornes(dt: float) -> void:
	_faisceau_proche(dt)
	var p := drone.global_position
	for id in bornes:
		var b: Borne = bornes[id]
		if absf(p.x - b.position.x) > 4.0 or b.centre().distance_to(p) > 2.7:
			continue
		if not b.ouverte:
			var q: String = Baie.BORNES[id].q
			if q != "" and not Etat.a("relais", q) and not Etat.d.balade:
				if _tic % 240 == 0:
					annonce.emit("Borne verrouillée", "Éteins d'abord le mât d'Argos")
				continue
			ouvre_borne(id)
		Etat.d.borne = id
		if _charge <= 0.0 and drone.batterie < drone.autonomie * 0.985:
			sons.joue("recharge", 0.9)
			Effets.onde(self, b.centre(), Color(0.3, 1.0, 0.8), 5.0, 0.6)
			recharge.emit()
			_charge = 1.0
		drone.coque = drone.coque_max()
	if _charge > 0.0:                    # le plein se fait en une seconde, même en passant à fond
		_charge -= dt
		_reserve = 0.0
		drone.batterie = minf(drone.autonomie, drone.batterie + drone.autonomie * 1.15 * dt)

func _ecrase() -> void:
	sons.joue("crash", 0.9)
	Effets.explosion(self, drone.global_position, Color(1.0, 0.6, 0.25))
	if arene.ouverte:
		arene.joueur_mort(_dernier_tireur if _dernier_t > 0.0 else null)

func _revenu() -> void:
	if arene.ouverte:
		var p := arene.naissance()
		var d := arene.centre - p
		drone.place(p, atan2(-d.x, -d.z))
		drone.invincible = 2.5
	elif courses.en_cours >= 0:
		courses.revenu()
	elif _dernier_t > 0.0:               # abattu par Argos : le regard se relâche
		argos.niveau = maxf(0.0, argos.niveau - 2.0)
		drone.invincible = 4.0

func _touche(deg: float, de: Object) -> void:
	if Etat.d.balade:
		return
	_dernier_tireur = de
	_dernier_t = 4.0
	drone.coque -= deg * (0.8 if not arene.ouverte else 1.0)
	drone.secousse = minf(1.0, drone.secousse + 0.35)
	sons.joue("impact", 0.7)
	sons.vibre(160, 0.6)
	if de and is_instance_valid(de):
		blesse.emit(de.pos())
	if drone.coque <= 0.0:
		drone.detruis()

# ------------------------------------------------------------ actions
func arme() -> String:
	if arene.ouverte:
		return arene.arme
	return "impulsion" if Etat.fait("arme") else ""

func agit_tire(dt: float) -> void:
	_tir = maxf(0.0, _tir - dt)
	var a := arme()
	if a == "" or drone.fige:
		cible_visee = null
		return
	var c := drone.cam
	var d := -c.global_basis.z
	cible_visee = combat.vise(pilote, c.global_position, d)
	if not drone.vivant() or not Input.is_action_pressed("tire") or _tir > 0.0:
		return
	if arene.ouverte and arene.munitions == 0:
		arene.arme = "impulsion"
		arene.munitions = -1
		return
	_tir = Combat.ARMES[a].cadence
	if arene.ouverte and arene.munitions > 0:
		arene.munitions -= 1
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, c.global_position + d * 200.0, 1))
	var but: Vector3 = c.global_position + d * 200.0 if h.is_empty() else h.position
	var de := drone.global_position
	if de.distance_to(but) < 2.0:
		but = de + d * 10.0
	combat.tire(pilote, de, (but - de).normalized(), a, cible_visee, 1.0 + 0.2 * Etat.niveau("impulseur"))
	drone.secousse = minf(1.0, drone.secousse + (0.22 if a == "harpon" else 0.04))

func objet() -> String:
	return ["cellule", "impulsion", "blindage"][_objet]

func objet_suivant() -> void:
	for i in 3:
		_objet = (_objet + 1) % 3
		if int(Etat.d.sac.get(objet(), 0)) > 0:
			break
	sons.joue("clic", 0.5)

func utilise() -> void:
	var o := objet()
	if int(Etat.d.sac.get(o, 0)) <= 0 or not drone.vivant() or arene.ouverte:
		sons.joue("clic", 0.4, 0.6)
		return
	Etat.d.sac[o] = int(Etat.d.sac[o]) - 1
	match o:
		"cellule":
			drone.batterie = minf(drone.autonomie, drone.batterie + 60.0)
			_reserve = 0.0
			sons.joue("recharge", 0.7, 1.3)
		"impulsion":
			var n := argos.iem(drone.global_position, 60.0)
			sons.joue("iem", 1.0)
			Effets.onde(self, drone.global_position, Color(0.45, 0.7, 1.0), 60.0, 0.8)
			Effets.eclair(self, drone.global_position, Color(0.45, 0.7, 1.0), 8.0, 50.0, 0.6, 4.0)
			if n > 0:
				figures.ajoute("Impulsion x%d" % n, 200 * n, "iem")
		"blindage":
			pilote.protege = 10.0
			sons.joue("flow", 0.6, 1.2)
	if int(Etat.d.sac[o]) == 0:
		objet_suivant()

func radio(oui: bool) -> void:
	radio_allumee = oui
	sons.silence_radio = not oui
	sons.joue("parasite", 0.15)

# ------------------------------------------------------------ ce qui bouge dans la baie
func _mobiles() -> void:
	var l: Vector3 = Baie.dans("phare", 0, 0, 38.2, 0)
	for i in 2:
		var s := SpotLight3D.new()
		s.position = l
		s.light_color = Color(1.0, 0.93, 0.75)
		s.spot_range = 900.0
		s.spot_angle = 5.0
		s.light_energy = 60.0
		s.light_volumetric_fog_energy = 6.0
		s.visible = false
		add_child(s)
		_phare.append(s)
		var c := MeshInstance3D.new()      # le faisceau que l'on voit de toute la baie
		var m := CylinderMesh.new()
		m.top_radius = 32.0; m.bottom_radius = 0.7; m.height = 700.0; m.cap_top = false; m.cap_bottom = false; m.radial_segments = 24; m.rings = 1
		c.mesh = m
		var sh := Shader.new()
		sh.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled; global uniform float g_nuit; void fragment() { float f = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6); ALBEDO = vec3(1.0, 0.9, 0.7) * f * pow(UV.y, 3.0) * 0.28 * (0.06 + g_nuit); }"
		var x := ShaderMaterial.new()
		x.shader = sh
		c.material_override = x
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.position = Vector3(0, 0, -350)
		c.rotation = Vector3(-PI / 2, 0, 0)
		s.add_child(c)
	for k in 2:                              # les jets du barrage
		var j := CPUParticles3D.new()
		var tr: Transform3D = monde.peuple.poses.barrage[0]
		j.position = tr * Vector3(-5.9 + 11.8 * k, -76, 9)
		j.direction = tr.basis * Vector3(0, 0.12, 1)
		j.spread = 5.0
		j.initial_velocity_min = 26.0; j.initial_velocity_max = 31.0
		j.gravity = Vector3(0, -9.8, 0)
		j.amount = 420
		j.lifetime = 2.6
		j.local_coords = false
		var q := QuadMesh.new()
		q.size = Vector2(5.5, 5.5)
		j.mesh = q
		var ms := StandardMaterial3D.new()
		ms.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
		ms.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		ms.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		ms.albedo_color = Color(0.85, 0.93, 0.96, 0.30)
		ms.albedo_texture = _fumee()
		ms.vertex_color_use_as_albedo = true
		j.material_override = ms
		var cu := Curve.new()
		cu.add_point(Vector2(0, 0.25)); cu.add_point(Vector2(1, 1))
		j.scale_amount_curve = cu
		j.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		j.emitting = false
		j.visible = false
		add_child(j)
		_eau.append(j)

static func _fumee() -> ImageTexture:
	var i := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		for x in 64:
			var r := Vector2(x - 31.5, y - 31.5).length() / 32.0
			i.set_pixel(x, y, Color(1, 1, 1, pow(maxf(0.0, 1.0 - r), 1.6)))
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)

func _anime(dt: float) -> void:
	var pp := monde.peuple
	var p := drone.global_position
	if pp.mobiles.has("roue"):
		var o: Dictionary = pp.mobiles.roue[0]
		var b: Transform3D = o.base
		if Etat.fait("roue") and p.distance_to(b.origin) < 1400.0:
			_roue += dt * 0.07
			pp.bouge(o, b * Transform3D(Basis(Vector3.BACK, _roue), Vector3.ZERO))
			for n in ["nacelle0", "nacelle1", "nacelle2"]:
				for x in pp.mobiles.get(n, []):
					var l: Vector3 = b.affine_inverse() * x.base.origin
					pp.bouge(x, Transform3D(x.base.basis, b * (Basis(Vector3.BACK, _roue) * l)))
	if pp.mobiles.has("pale"):
		var l: Array = pp.mobiles.pale
		for i in l.size():
			var b: Transform3D = l[i].base
			var tourne := i >= 3 and i < 6 or i > 6 or Etat.fait("vent")
			if tourne and b.origin.distance_to(p) < 3500.0:
				var a: float = Time.get_ticks_msec() * 0.001 * (0.5 + 0.7 * monde.ciel.etat[4]) + i * 1.3
				pp.bouge(l[i], b * Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO))
	var ph := Etat.fait("phare")
	for i in 2:
		_phare[i].visible = ph
		_phare[i].rotation = Vector3(-0.02, Time.get_ticks_msec() * 0.00055 + PI * i, 0)
	var eau := Etat.fait("eau") and p.distance_to(_eau[0].position) < 1500.0
	for j in _eau:
		if j.visible != eau:
			j.visible = eau
			j.emitting = eau

## Texture de la baie : où le courant est revenu. Les fenêtres s'y réfèrent.
func _carte_courant() -> void:
	if _courant == null:
		_courant = Image.create(128, 128, false, Image.FORMAT_R8)
	_courant.fill(Color.BLACK)
	var ronds := []
	for q in Etat.d.relais:
		ronds.append(Baie.QUARTIERS[q])
	for z in Etat.d.zones:
		ronds.append(Baie.ZONES[z])
	for l: Dictionary in ronds:
		var c: Vector2 = l.c
		var r: float = l.r
		for y in 128:
			for x in 128:
				var w := Vector2((x + 0.5) * 48.0 - 3072.0, (y + 0.5) * 48.0 - 3072.0)
				if w.distance_to(c) < r:
					_courant.set_pixel(x, y, Color.WHITE)
	if _tcourant == null:
		_tcourant = ImageTexture.create_from_image(_courant)
		RenderingServer.global_shader_parameter_set("g_courant", _tcourant)
	else:
		_tcourant.update(_courant)

func _physics_process(dt: float) -> void:
	if not lancee:
		return
	_tic += 1
	# le sol sous le drone devient solide, tuile par tuile ; d'un coup après un saut de place
	var saut := drone.global_position.distance_squared_to(_sol_vu) > 90.0 * 90.0
	monde.relief.touche(drone.global_position, 130.0, saut)
	scans.touche(drone.global_position)
	_sol_vu = drone.global_position
	pilote.protege = maxf(0.0, pilote.protege - dt)
	_dernier_t = maxf(0.0, _dernier_t - dt)
	Etat.d.temps = float(Etat.d.temps) + dt
	Etat.d.km = float(Etat.d.km) + drone.velocity.length() * dt * 0.001
	_bornes(dt)
	agit_tire(dt)
	if _reserve > 0.0 and drone.batterie <= 0.0:
		_reserve -= dt
		if _reserve <= 0.0:
			endormi.emit()
			drone.fige = true
	elif drone.batterie <= 0.0 and _reserve <= 0.0 and not drone.fige:
		_reserve = 6.0
	if _tic % (120 * 45) == 0:
		sauve()

## L'écran s'est éteint : on repart de la dernière borne, batterie pleine, rien n'est perdu.
func rappelle() -> void:
	argos.calme()
	_a_la_borne()
	drone.fige = false
	drone.invincible = 2.0
	_reserve = 0.0
	if recit.active and recit.e.get("t", "") in ["vite", "suis"]:
		recit._ouvre(false)
	reveil.emit()

func _process(dt: float) -> void:
	if not lancee:
		return
	var o: Camera3D = oeil if oeil else drone.cam        # pendant une cinématique, le monde se charge autour de sa caméra
	monde.vois(o)
	lueurs.vois(o.global_position, dt)
	_anime(dt)
