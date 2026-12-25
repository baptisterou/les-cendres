extends Node3D
## Marée Haute : la course. Doigt, simulation, chrono, lanternes, arrivée.
## Le décor, la lumière et les effets vivent dans leurs propres scripts.

static var demande := {}      # niveau demandé par le menu, lu après le rechargement de la scène

var carnet := Carnet.new()
var monde := 0
var niveau: Niveau
var ph: Elan
var decor := Decor.new()
var jouets := Jouets.new()
var ambiance := Ambiance.new()
var effets := Effets.new()
var fantome := Fantome.new()
var bernard := Bernard.new()
var son := Son.new()
var ui := Interface.new()

var etat := "menu"            # menu, jeu, pause, fin
var commence := false         # le chrono tourne
var temps := 0.0
var chutes := 0
var bonds := 0
var lanterne := -1
var refuge := Vector2.ZERO    # où la bulle ramène Bernard
var passages: Array = []      # temps à chaque lanterne
var trace := PackedVector2Array()
var lave := -INF
var foyer := Vector2(0, 2)
var dist := 30.0

var _doigt := -1
var _depart := Vector2.ZERO   # où le doigt s'est posé, en pixels d'interface
var _vise := Vector2.ZERO     # direction et force du bond
var _vise_t := 0.0
var _tampon := Vector2.ZERO   # bond lâché juste avant de toucher
var _tampon_n := 0
var _k := 1.0                 # vitesse du temps
var _pb := Vector2.ZERO
var _ph := Vector2.ZERO
var _cb := Vector2.ZERO
var _ch := Vector2.ZERO
var _prise_t := 0.0
var _vol_n := 0
var _chaine := 0
var _face := 1.0
var _retour := -1.0
var _rde := Vector2.ZERO
var _zone := 0
var _tremble := 0.0
var _t := 0.0
var _i_trace := 0
var _sac: Array = []
# essais automatiques
var _args := {}
var _route: Array = []
var _ri := 0
var _rk := 0
var _ecart := 0.0
var _shots := {}


func _ready() -> void:
	randomize()
	for a in OS.get_cmdline_user_args():
		var k := a.trim_prefix("--").split("=")
		_args[k[0]] = k[1] if k.size() > 1 else "1"
	carnet.muet = _args.has("nosave")
	carnet.charger()
	monde = int(_args.get("monde", demande.get("monde", carnet.monde)))
	niveau = Niveau.new(monde)
	ph = Elan.new()
	ph.installer(niveau)
	add_child(son)
	son.volume_sons = carnet.sons
	son.volume_musique = carnet.musique
	son.piste = niveau.piste
	add_child(ambiance)
	ambiance.construire(monde, carnet.fluide)
	add_child(decor)
	decor.construire(niveau, ambiance)
	add_child(jouets)
	jouets.construire(niveau, decor)
	add_child(bernard)
	bernard.construire(ambiance)
	bernard.peindre(carnet.couleur)
	add_child(fantome)
	fantome.construire(bernard)
	add_child(effets)
	effets.construire(monde, bernard)
	ui.carnet = carnet
	add_child(ui)
	ui.pause.connect(_pause)
	ui.reprendre.connect(_reprendre)
	ui.recommencer.connect(_recommencer)
	ui.jouer.connect(_jouer)
	ui.niveaux.connect(_niveaux)
	ui.reglage.connect(_reglage)
	ui.couleur.connect(func(i): carnet.couleur = i; bernard.peindre(i); effets.teinter(i); carnet.ecrire())
	ui.jauge.marques = niveau.balises.map(func(b): return clampf(b.y / niveau.but.position.y, 0.0, 1.0))
	effets.teinter(carnet.couleur)
	ui.attente.text = Niveau.MONDES[monde].nom
	_a_zero()
	_camera(0.0, true)
	if demande.has("monde") or (_args.has("monde") and not _args.has("menu")):
		_lancer()
	else:
		ui.accueil()
	demande = {}
	_essais()
	# deux images derrière le rideau : les premières sont les plus lourdes
	await get_tree().process_frame
	await get_tree().process_frame
	ui.ouvrir_rideau(0.0 if _args.has("shots") else 0.7)


# ---------- menu et course ----------

func _jouer(i: int) -> void:
	son.jouer("clic", 0.6)
	if i != monde:
		_ranger()
		carnet.monde = i
		carnet.ecrire()
		demande = {"monde": i}
		await ui.tirer_rideau(i)
		get_tree().reload_current_scene()
		return
	if etat == "fin":
		_a_zero()
	_lancer()


func _lancer() -> void:
	ui.fermer()
	ui.en_course(true)
	carnet.monde = monde
	etat = "jeu"
	var r: Dictionary = carnet.encours
	if int(r.get("monde", -1)) == monde and lanterne < 0:
		_rependre(r)
	carnet.encours = {}
	carnet.ecrire()
	fantome.charger(carnet.lire_trace(monde) if carnet.fantome else PackedVector2Array())
	ui.montrer_geste(not commence)
	ui.geste.text = "Pousse, puis lâche" if carnet.pousser else "Tire en arrière, puis lâche"
	if not commence:
		ui.annoncer(Niveau.MONDES[monde].nom, _mot(0), 3.0)
	_camera(0.0, true)


## Reprend la course laissée en plan à sa dernière lanterne.
func _rependre(r: Dictionary) -> void:
	lanterne = clampi(int(r.lanterne), 0, niveau.balises.size() - 1)
	temps = float(r.temps)
	chutes = int(r.chutes)
	passages = r.passages
	commence = true
	bonds = 9
	refuge = niveau.balises[lanterne] + Vector2(0, 0.6)
	_zone = _zone_de(refuge.y)
	jouets.allumer(lanterne, true)
	trace.clear()          # une course coupée en deux ne donne pas de fantôme
	_i_trace = -1
	_poser(refuge)
	if not niveau.lave.is_empty():
		lave = refuge.y - 9.0


## La course en cours attend le retour du joueur.
func _ranger() -> void:
	if (etat == "jeu" or etat == "pause") and commence and lanterne >= 0:
		carnet.encours = {"monde": monde, "temps": temps, "lanterne": lanterne, "chutes": chutes, "passages": passages}


func _niveaux() -> void:
	son.jouer("clic", 0.6)
	_ranger()
	carnet.ecrire()
	etat = "menu"
	_a_zero()
	ui.accueil()


func _a_zero() -> void:
	commence = false
	temps = 0.0
	chutes = 0
	bonds = 0
	lanterne = -1
	passages = []
	trace = PackedVector2Array()
	_i_trace = 0
	_chaine = 0
	_zone = 0
	_retour = -1.0
	_annuler_visee()
	refuge = niveau.depart
	lave = niveau.lave.y if not niveau.lave.is_empty() else -INF
	ph.remise()
	jouets.eteindre()
	jouets.escorte.visible = false
	decor.reveil = 0.0
	bernard.visible = true
	bernard.position = Vector3.ZERO
	bernard.joie = 0.0
	fantome.montrer(-1.0)
	_poser(niveau.depart)


func _recommencer() -> void:
	ui.voile.color = Color(1, 1, 1, 0.55)
	create_tween().tween_property(ui.voile, "color:a", 0.0, 0.35)
	son.jouer("bulle", 0.7, 1.3)
	decor.mer.visible = false
	carnet.encours = {}
	_a_zero()
	_lancer()


func _pause() -> void:
	if etat != "jeu":
		return
	etat = "pause"
	_annuler_visee()
	_ranger()
	carnet.ecrire()
	carnet.encours = {}
	son.jouer("clic", 0.6)
	ui.ouvrir_pause(temps, monde)


func _reprendre() -> void:
	etat = "jeu"
	son.jouer("clic", 0.6)
	ui.fermer()
	fantome.charger(carnet.lire_trace(monde) if carnet.fantome else PackedVector2Array())


func _reglage(n: String, v: float) -> void:
	carnet.set(n, v > 0.5 if carnet.get(n) is bool else v)
	son.volume_sons = carnet.sons
	son.volume_musique = carnet.musique
	ambiance.alleger(carnet.fluide)
	carnet.ecrire()


func _poser(p: Vector2) -> void:
	var tp := ph.temps
	ph.placer(p.x, p.y)
	ph.temps = tp
	_pb = p; _cb = p
	_ph = Vector2(ph.hx, ph.hy); _ch = _ph
	foyer = p


# ---------- le doigt ----------

func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel"):
		_retour_arriere()
	elif etat == "jeu" and _route.is_empty():
		_geste(ev)


func _retour_arriere() -> void:
	if etat == "jeu": _pause()
	elif etat == "pause": _reprendre()


func _notification(n: int) -> void:
	if n == NOTIFICATION_APPLICATION_PAUSED or n == NOTIFICATION_WM_CLOSE_REQUEST:
		_pause()
	elif n == NOTIFICATION_WM_GO_BACK_REQUEST:
		_retour_arriere()
	elif n == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_annuler_visee()


func _annuler_visee() -> void:
	_doigt = -1
	_vise = Vector2.ZERO
	_tampon_n = 0
	if ui.is_inside_tree():
		ui.visee.cacher()


## Le doigt tend un élastique, n'importe où sur l'écran.
func _geste(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		if ev.pressed and _doigt < 0:
			_doigt = ev.index
			_depart = ev.position
			_vise = Vector2.ZERO
			_vise_t = 0.0
		elif not ev.pressed and ev.index == _doigt:
			var v := _vise
			_annuler_visee()
			if v != Vector2.ZERO and not ev.canceled:
				_lacher(v)
	elif ev is InputEventScreenDrag and ev.index == _doigt:
		var t := get_viewport().get_visible_rect().size
		var plein: float = 0.27 * minf(t.x, t.y) / carnet.sens
		var d: Vector2 = ev.position - _depart
		if d.length() > plein * 1.15:
			# l'origine suit le doigt : changer d'avis reste immédiat
			_depart = ev.position - d.normalized() * plein * 1.15
			d = ev.position - _depart
		var f := clampf(d.length() / plein, 0.0, 1.0)
		if f < 0.14:
			_vise = Vector2.ZERO
			ui.visee.cacher()
			return
		var dir := d.normalized() * (1.0 if carnet.pousser else -1.0)
		_vise = Vector2(dir.x, -dir.y) * f
		ui.visee.montrer(_depart, ev.position, f)


func _lacher(v: Vector2) -> void:
	if _retour >= 0.0:
		return
	if not ph.peut():
		_tampon = v
		_tampon_n = 9
		return
	var en_vol := ph.mode == Elan.VOL and ph.sol <= 0
	var bulle := ph.mode == Elan.BULLE
	if en_vol:
		create_tween().tween_property(bernard, "vrille", 0.0, 0.45).from(-TAU * signf(v.x + 0.001)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	elif _prise_t < 0.8 and bonds > 0:
		_chaine += 1
		if _chaine >= 4:
			ui.enchainer(_chaine)
	else:
		_chaine = 0
	effets.pousser(Vector3(ph.bx, ph.by, 0.2), v, en_vol)
	ph.bondir(v.x, v.y)
	_tampon_n = 0
	bonds += 1
	if absf(v.x) > 0.1:
		_face = signf(v.x)
	son.jouer("bulle" if bulle else "bond", 0.55 + 0.35 * v.length(), (1.18 if en_vol else 0.95) + minf(_chaine, 8) * 0.03)
	_vibrer(12)
	if not commence:
		commence = true
		ui.montrer_geste(false)
	if bonds == 4:
		_astuce("air")


func _astuce(k: String) -> void:
	if not carnet.astuces.has(k):
		carnet.astuces.append(k)
		ui.dire(Textes.ASTUCES[k], 4.5)


func _vibrer(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


# ---------- simulation ----------

func _physics_process(dt: float) -> void:
	if etat == "pause":
		return
	if not _route.is_empty():
		_rejouer()
	_pb = _cb
	_ph = _ch
	if _retour >= 0.0:
		_ramener_pas(dt)
	else:
		_pas(dt)
	_cb = Vector2(ph.bx, ph.by)
	_ch = Vector2(ph.hx, ph.hy)
	if etat != "jeu":
		return
	if not commence:
		# le monde attend le premier bond : chaque course part du même instant
		ph.temps = 0.0
		return
	temps += dt
	if _i_trace >= 0:
		if _i_trace % 3 == 0:
			trace.append(_cb)
		_i_trace += 1
	if _retour < 0.0:
		_suivre(dt)


## Une image : temps ralenti pendant la visée en vol, bond, contacts, ancre.
func _pas(dt: float) -> void:
	var vise := _vise != Vector2.ZERO
	var en_vol := ph.mode == Elan.VOL
	_vise_t = _vise_t + dt if vise and en_vol else 0.0
	_k = move_toward(_k, 0.16 if vise and ph.peut() and _vise_t < 2.2 else 1.0, dt * 9.0) if en_vol else 1.0
	ph.avancer(_k)
	_prise_t = 0.0 if ph.accroche else _prise_t + dt
	_vol_n = 0 if ph.mode != Elan.VOL else _vol_n + 1
	if _tampon_n > 0:
		_tampon_n -= 1
		if ph.peut():
			_lacher(_tampon)
	_retentir()
	# l'ancre : plantée dans la prise, armée pendant la visée, devant dans le vol
	var h := Vector2.ZERO
	var c := Vector2.ZERO
	if vise and (ph.peut() or not en_vol):
		h = _vise.normalized() * (0.75 + 0.75 * _vise.length())
		c = _vise * 2.4
	elif ph.mode == Elan.PRISE:
		h = Vector2(-ph.nx, -ph.ny) * 0.36 + Vector2(ph.ny, -ph.nx) * 0.62 * (_face if ph.ny > -0.2 else -_face)
	elif ph.mode == Elan.BULLE:
		h = Vector2(0.55 * _face, 0.35)
	else:
		h = Vector2(ph.bvx, ph.bvy).limit_length(1.0) * 1.15
		c = Vector2(ph.bvx, ph.bvy) * 0.10
	var a := Vector2(ph.hx - ph.bx, ph.hy - ph.by).lerp(h, 0.35)
	ph.hx = ph.bx + a.x
	ph.hy = ph.by + a.y
	ph.cx = lerpf(ph.cx, c.x, 0.12)
	ph.cy = lerpf(ph.cy, c.y, 0.12)


## Sons, éclats, vibrations et conseils pour ce qui vient de se passer.
func _retentir() -> void:
	if ph.accroche and ph.mode == Elan.BULLE:
		son.jouer("bulle", 0.7, 0.8)
		_vibrer(10)
		_astuce("bulle")
	if ph.pique:
		son.jouer("pique", 0.8)
		_vibrer(45)
		_tremble = 0.7
		_chaine = 0
		bernard.choc(8.0)
		effets.eclat(Vector3(ph.bx, ph.by, 0.4), Color("ff7ab0"), 9.0)
		_astuce("oursin")
	if ph.rebondi:
		_astuce("rebond")
	if ph.cede:
		son.jouer("bois", 0.8, 0.7)
		effets.eclat(Vector3(ph.bx, ph.by - 0.5, 0.3), Color("e0b080"), 7.0)
	if ph.mat_b == 6 and ph.bvy < -3.0:
		_astuce("algues")
	if ph.porte and commence:
		_astuce("souffle")
	if ph.accroche and ph.mode == Elan.PRISE and ph._mob >= 0:
		if ph.mobiles[ph._mob].friable:
			_astuce("friable")
		elif ph.mobiles[ph._mob].tour != 0.0:
			_astuce("rouage")
	if ph.choc_h > 2.6:
		son.jouer(Son.MATIERES[ph.mat_h], clampf(ph.choc_h / 14.0, 0.12, 1.0), randf_range(0.92, 1.1), 0.06)
		bernard.choc(ph.choc_h * 0.8)
		if ph.choc_h > 4.0:
			effets.poser(Vector3(ph.bx - ph.nx * 0.45, ph.by - ph.ny * 0.45, 0.2), Vector2(ph.nx, ph.ny), ph.mat_h, ph.choc_h)
			_vibrer(int(clampf(ph.choc_h * 1.6, 8, 26)))
	if ph.choc_b > 2.5:
		son.jouer("gomme" if ph.mat_b == 4 else "corps", clampf(ph.choc_b / 13.0, 0.1, 1.0), randf_range(0.94, 1.06), 0.08)
		bernard.choc(ph.choc_b)
		if ph.mat_b == 4:
			decor.ecraser(Vector2(ph.bx, ph.by))
		if ph.choc_b > 6.0:
			effets.poser(Vector3(ph.bx, ph.by - 0.45, 0.3), Vector2.UP, ph.mat_b, ph.choc_b)
			_vibrer(int(clampf(ph.choc_b * 3.0, 15, 60)))
			_tremble = maxf(_tremble, clampf((ph.choc_b - 8.0) / 12.0, 0.0, 0.6))


## Lanternes, zones, lave, chutes, arrivée.
func _suivre(dt: float) -> void:
	if not niveau.lave.is_empty():
		lave = maxf(lave + niveau.lave.v * dt, ph.by - niveau.lave.ecart)
		if lave > -2.0:
			_astuce("lave")
		if ph.by - Physique.RB < lave:
			son.jouer("pique", 0.7, 0.6)
			effets.eclat(Vector3(ph.bx, lave, 0.4), Color("ff9a3c"), 12.0)
			_ramener()
			return
	if ph.mode == Elan.PRISE:
		if _prise_t > 0.15 and niveau.arrive(ph.bx, ph.by):
			_fin()
			return
		for i in range(lanterne + 1, niveau.balises.size()):
			var b: Vector2 = niveau.balises[i]
			if absf(b.x - ph.bx) < 1.7 and ph.by > b.y - 0.2 and ph.by < b.y + 1.8:
				_allumer(i)
				break
		var z := _zone_de(ph.by)
		if z > _zone and _prise_t > 0.1:
			_zone = z
			son.jouer("zone", 0.7)
			ui.annoncer(niveau.zones[z].nom, _mot(z), 2.0)
	if (lanterne >= 0 and ph.by < refuge.y - 7.6) or ph.by < -6.0 or absf(ph.bx) > 36.0 or not is_finite(ph.bx):
		_ramener()


func _allumer(i: int) -> void:
	lanterne = i
	refuge = niveau.balises[i] + Vector2(0, 0.6)
	while passages.size() <= i:
		passages.append(temps)
	var r: Array = carnet.fiche(monde).passages
	if r.size() > i:
		ui.passer(temps - float(r[i]))
	jouets.allumer(i)
	son.jouer("lanterne", 0.7)
	_vibrer(20)
	effets.eclat(Vector3(refuge.x + 0.36, refuge.y + 0.8, 0.2), Color("ffd98a"), 9.0)
	_astuce("balise")


func _mot(z: int) -> String:
	return niveau.zones[z].get("mot", Textes.ZONES[mini(z, 7)])


func _zone_de(y: float) -> int:
	var z := 0
	for i in niveau.zones.size():
		if y >= niveau.zones[i].y:
			z = i
	return z


func _ramener() -> void:
	chutes += 1
	_chaine = 0
	_retour = 0.0
	_rde = Vector2(ph.bx, ph.by) if is_finite(ph.bx) else refuge
	_annuler_visee()
	jouets.escorte.visible = true
	son.jouer("bulle", 0.8, 0.7)
	if chutes % 4 == 2:
		if _sac.is_empty():
			_sac = Textes.CHUTES.duplicate()
			_sac.shuffle()
		ui.dire(_sac.pop_back(), 2.5)


func _ramener_pas(dt: float) -> void:
	_retour += dt / 0.7
	ph.temps += dt
	var u := smoothstep(0.0, 1.0, minf(_retour, 1.0))
	var q := _rde.lerp(refuge, u) + Vector2(0, sin(u * PI) * 1.5)
	ph.bx = q.x
	ph.by = q.y
	ph.bvx = 0.0
	ph.bvy = 0.0
	ph.hx = q.x + 0.5
	ph.hy = q.y - 0.2
	if _retour >= 1.0:
		_retour = -1.0
		_k = 1.0
		jouets.escorte.visible = false
		var tp := ph.temps
		ph.placer(refuge.x, refuge.y)
		ph.temps = tp
		if not niveau.lave.is_empty():
			lave = minf(lave, refuge.y - 9.0)
		son.jouer("bulle", 0.8)
		effets.eclat(Vector3(refuge.x, refuge.y, 0.3), Color("d8f8ff"), 8.0)


# ---------- image ----------

func _process(dt: float) -> void:
	_t += dt
	if _shots.has(ph.image):
		_photo.call_deferred(ph.image)
	if etat == "fin" and decor.mer.visible:
		_flotter(dt)
		return
	var a := Engine.get_physics_interpolation_fraction() if etat != "pause" else 1.0
	var b := _pb.lerp(_cb, a)
	var vit := Vector2(ph.bvx, ph.bvy) * (0.0 if etat == "pause" else 1.0)
	bernard.tension = lerpf(bernard.tension, _vise.length() if ph.peut() else 0.0, 1.0 - exp(-dt * 18.0))
	bernard.poser(b, _ph.lerp(_ch, a), vit, _vol_n < 6, dt)
	jouets.animer(_t, ph)
	jouets.escorte.position = Vector3(b.x, b.y + 0.2, 0.0)
	decor.animer(_t, ph, dt, lave)
	effets.animer(b, vit, _vol_n > 2 and vit.length() > 4.0 and _retour < 0.0, bernard.tension, foyer, dt)
	if commence and etat != "menu":
		fantome.montrer(temps)
	_camera(dt)
	son.ambiance(foyer.y, vit.length() if etat == "jeu" else 0.0, 0.0, dt)
	ui.chrono.montrer(temps)
	var h := niveau.but.position.y
	ui.jauge.regler(clampf(b.y / h, 0.0, 1.0), clampf(fantome.position.y / h, 0.0, 1.0) if fantome.visible else -1.0, lanterne + 1)


func _camera(dt: float, net := false) -> void:
	var t := get_viewport().get_visible_rect().size
	var r := t.x / t.y
	var vit := Vector2(ph.bvx, ph.bvy)
	var haut := maxf(9.6, 9.6 / r) + clampf(vit.length() - 9.0, 0.0, 10.0) * 0.22
	if r > 1.0:
		haut = 10.6
	var b := bernard.corps.position
	var cible := Vector2(b.x + ph.cx * 0.35, b.y + 0.9 + ph.cy * 0.25)
	if r < 1.0:
		cible.y += 1.0
	if etat == "menu":
		# le menu flâne dans le niveau
		haut *= 1.35
		var u := 0.5 - 0.5 * cos(_t * 0.045)
		cible = Vector2(5.0 + 2.5 * sin(_t * 0.11), lerpf(6.0, niveau.but.position.y, u))
	elif etat == "fin":
		haut *= 0.86
	cible.y = maxf(cible.y, haut * 0.5 - 3.6)
	var d := haut * 0.5 / Ambiance.DEMI
	if net:
		dist = d
		foyer = cible
	else:
		var k := 4.5 + clampf((foyer.distance_to(cible) - 1.6) * 4.0, 0.0, 14.0)
		if etat == "menu":
			k = 1.5
		foyer = foyer.lerp(cible, 1.0 - exp(-dt * k))
		dist = lerpf(dist, d, 1.0 - exp(-dt * 2.0))
	_tremble = move_toward(_tremble, 0.0, dt * 1.6)
	ambiance.cadrer(foyer, dist, Vector3(sin(_t * 61.0), cos(_t * 53.0), 0) * _tremble * _tremble * 0.22, _t)


# ---------- arrivée ----------

func _fin() -> void:
	etat = "fin"
	_annuler_visee()
	var avant := carnet.meilleur(monde)
	var premiere := int(carnet.fiche(monde).fini) == 0
	var rang := carnet.ajouter(monde, temps, chutes, passages, trace if _i_trace >= 0 else PackedVector2Array())
	carnet.encours = {}
	carnet.ecrire()
	fantome.montrer(-1.0)
	for b in [ui.b_pause, ui.b_refaire]:
		b.visible = false
	son.jouer("fin", 0.9)
	_vibrer(60)
	ui.dire(Textes.FIN[monde][0], 2.0)
	effets.fete(Vector3(ph.bx, ph.by, 0.0))
	var tw := create_tween().set_parallel()
	tw.tween_property(decor, "reveil", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	tw.tween_property(bernard, "joie", 1.0, 0.4)
	await get_tree().create_timer(1.9).timeout
	if monde == 0 and premiere:
		await _maree()
	if etat != "fin":
		return
	ui.en_course(false)
	ui.ouvrir_fin(monde, temps, chutes, avant, rang, Textes.FIN[monde][1])


## La première fois que la Lune rend la mer, la caméra redescend toute la montagne avec l'eau.
func _maree() -> void:
	ui.en_course(false)
	decor.mer.visible = true
	decor.mer.position.y = -9.0
	var f0 := foyer
	var tw := create_tween()
	tw.tween_method(func(u: float):
		var w := u * u * (3.0 - 2.0 * u)
		foyer = f0.lerp(Vector2(7.0, 9.5), w)
		ambiance.cadrer(foyer, dist + 26.0 * sin(w * PI) + 10.0 * w, Vector3.ZERO, _t)
		decor.mer.position.y = lerpf(-9.0, 6.2, smoothstep(0.55, 1.0, u)), 0.0, 1.0, 10.0)
	get_tree().create_timer(6.0).timeout.connect(func(): son.jouer("vague", 0.9))
	await tw.finished


func _flotter(dt: float) -> void:
	decor.animer(_t, ph, dt, lave)
	if foyer.y < 60.0:
		bernard.poser(_cb, _cb + Vector2(0.9, 1.0 + 0.2 * sin(_t * 1.1)), Vector2(sin(_t * 1.3) * 2.2, 0), true, dt)
		bernard.position = Vector3(6.6, decor.mer.position.y + 0.25 + sin(_t * 1.4) * 0.22, 13.0) - Vector3(_cb.x, _cb.y, 0)


# ---------- essais automatiques (développement) ----------

func _essais() -> void:
	if _args.has("at"):
		var q: PackedStringArray = _args.at.split(",")
		_poser(Vector2(float(q[0]), float(q[1])))
		commence = true
		ui.montrer_geste(false)
		_zone = _zone_de(ph.by)
		if not niveau.lave.is_empty():
			lave = ph.by - 7.0
	if _args.has("route"):
		for l in FileAccess.get_file_as_string(_args.route).strip_edges().split("\n"):
			var c := l.split(" ")
			var b := PackedByteArray()
			b.resize(16)
			b.encode_s64(0, int(c[0]))
			b.encode_s64(8, int(c[1]))
			_route.append([b.decode_double(0), b.decode_double(8), int(c[2]), float(c[3]), float(c[4])])
		commence = true
		ui.montrer_geste(false)
	if _args.has("shots"):
		for s in _args.shots.split(","):
			_shots[int(s)] = true
	if _args.has("vise"):
		var q: PackedStringArray = _args.vise.split(",")
		_vise = Vector2(float(q[0]), float(q[1]))
	if _args.has("sansui"):
		ui.visible = false


## Rejoue une partie témoin (tools/routes) : un bond par ligne, « 0 0 n » pour attendre.
func _rejouer() -> void:
	if ph.image < 120 or _ri >= _route.size():
		return
	var a: Array = _route[_ri]
	if _rk == 0:
		_vise = Vector2.ZERO
		if a[0] != 0.0 or a[1] != 0.0:
			ph.bondir(a[0], a[1])
	_rk += 1
	if _rk >= a[2]:
		_rk = 0
		_ri += 1
		_verifier.call_deferred(a[3], a[4])


func _verifier(x: float, y: float) -> void:
	_ecart = maxf(_ecart, Vector2(ph.bx - x, ph.by - y).length())
	if _ri == _route.size():
		print("ROUTE FINIE y=%.2f x=%.2f ecart=%.9f etat=%s temps=%.1f" % [ph.by, ph.bx, _ecart, etat, temps])


func _photo(n: int) -> void:
	if not _shots.has(n):
		return
	_shots.erase(n)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/s_%05d.png" % [_args.get("dir", "/tmp"), n])
	if _shots.is_empty() and not _args.has("reste"):
		get_tree().quit()
