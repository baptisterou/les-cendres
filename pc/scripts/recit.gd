class_name Recit
extends Node3D
## Joue l'histoire, étape par étape. Un échec reprend l'étape, jamais la mission. On peut l'ignorer aussi longtemps qu'on veut.

signal parle(qui: String, texte: String, duree: float)
signal tait
signal titre(sur: String, nom: String)          # carton de mission
signal mission_finie(i: int)
signal debut(i: int)                            # la mission commence par sa première étape : cinématique d'ouverture
signal demande_choix
signal ecran_titre
signal fin(cle: String)

var jeu: Partie
var active := false
var e := {}
var texte := ""
var avance_ := 0.0
var reste := 0.0
var marque := Vector3.INF
var rayon := 0.0
var signal_ := false
var file: Array = []                 # répliques à dire
var _parle := 0.0
var _marge := 0.0
var _t := 0.0
var _bip := 0.0
var _fait := 0
var _pts: Array = []                 # points restants (trouve)
var _voix := 0
var _repere: Marque
var _guide: Node3D                 # une lueur à suivre : personne d'autre que nous n'a de drone
var _ch := PackedVector3Array()
var _s := 0.0
var _loin := 0.0
var _depart := Vector3.ZERO
var _cap := 0.0
var _fin_cle := ""
var _heure := -1.0
var baleine: Baleine
var _radio := 40.0
var _radio_i := 0

func n() -> int:
	return int(Etat.d.chapitre)

func finie() -> bool:
	return n() >= Histoire.nb()

func mission() -> Dictionary:
	return Histoire.L[n()] if not finie() else {}

func depart() -> Vector3:
	return Histoire.lieu(mission().dep) if not finie() else Vector3.INF

func prepare(j: Partie) -> void:
	jeu = j
	_repere = Marque.new()
	add_child(_repere)
	_repere.visible = false

func reprend() -> void:
	active = false
	_efface()
	if Etat.d.balade or finie():
		return
	if n() == 0 or int(Etat.d.etape) > 0:
		commence(int(Etat.d.etape))
	else:
		_annonce()

func _annonce() -> void:
	if finie():
		return
	marque = depart()
	rayon = 9.0
	_repere.visible = true
	_repere.pose(marque, rayon, Color(1.0, 0.78, 0.36))

func commence(etape := 0) -> void:
	active = true
	var m := mission()
	Etat.d.etape = etape
	if m.has("heure"):
		_heure = m.heure
	if m.has("meteo"):
		jeu.monde.ciel.pose_meteo(m.meteo)
	titre.emit("%s  ·  %s" % [Histoire.ACTES[m.acte], Histoire.TITRES[m.acte]], m.nom)
	jeu.sons.joue("echo", 0.5)
	_ouvre(true)
	if etape == 0:
		debut.emit(n())
	Etat.garde()

func _efface() -> void:
	e = {}
	texte = ""
	marque = Vector3.INF
	signal_ = false
	avance_ = 0.0
	reste = 0.0
	_pts.clear()
	_repere.visible = false
	jeu.argos.forces = 0
	if _guide:
		_guide.queue_free()
		_guide = null

func _ouvre(dire: bool) -> void:
	_efface()
	e = mission().etapes[int(Etat.d.etape)]
	texte = e.get("txt", "")
	_t = 0.0; _fait = 0; _loin = 0.0
	_depart = jeu.drone.global_position
	_cap = jeu.drone.cap
	if dire:
		_marge = 0.0
		_voix = 0
		file.clear()
		for d in e.get("dit", []):
			file.append(d)
		if e.has("regle") and e.regle.has("heure"):
			_heure = e.regle.heure
		if e.has("son") and e.t in ["reste", "va"] and e.son.begins_with("baleine"):
			jeu.sons.joue(e.son, 1.0)
	match e.t:
		"va", "vite", "fuis":
			_marque(Histoire.lieu(e.l), e.r)
			if e.t == "vite":
				reste = e.s + _marge
			elif e.t == "fuis":
				jeu.argos.forces = e.n
		"reste", "baleine":
			_marque(Histoire.lieu(e.l), e.r, false)
			if e.t == "baleine":
				_appelle_baleine()
		"figure":
			marque = Histoire.lieu(e.l)
			rayon = e.r
		"photo":
			if e.has("de"):
				_marque(Histoire.lieu(e.de), 5.0)
		"borne":
			_marque(jeu.bornes[e.id].centre(), 2.4)
		"relais":
			marque = jeu.mats[e.q].oeil()
			if Etat.a("relais", e.q):
				_suivante.call_deferred()
		"trouve":
			for i in e.pts.size():
				_pts.append(Histoire.lieu(e.pts[i]))
			_vise_point()
		"abats":
			marque = Histoire.lieu(e.l)
			rayon = 40.0
			jeu.argos.niveau = 0.0
			jeu.argos.forces = mini(int(e.n), 3 + jeu.acte())
			for i in mini(int(e.n), 3):
				var p := marque + Vector3(cos(i * 2.1), 0.4, sin(i * 2.1)) * 26.0
				if not jeu.argos.libre(p):
					p = jeu.argos.place_autour(30, 50)
				jeu.argos.cree(p, true)
		"suis":
			_prepare_suis()
		"choix":
			pass
		"fin":
			_fin_cle = Etat.d.fin if Etat.d.fin != "" else "silence"
			for d in Histoire.FINS[_fin_cle].dit:
				file.append(d)
			_appelle_baleine()

func _marque(p: Vector3, r: float, anneau := true) -> void:
	marque = p
	rayon = r
	_repere.visible = true
	_repere.pose(p, maxf(r, 1.5) if anneau else r, Color(1.0, 0.78, 0.36))

func _vise_point() -> void:
	var p := jeu.drone.global_position
	var m := 1e9
	for q in _pts:
		if q.distance_to(p) < m:
			m = q.distance_to(p)
			marque = q
	if m < 1e9 and (_repere.global_position != marque or not _repere.visible):
		_marque(marque, minf(e.r, 4.0))

func _prepare_suis() -> void:
	var l: Array[Vector3] = []
	if e.has("rail"):
		var r: Array = Baie.peuple.module("montagnes_russes").infos.reperes.rail
		var tr: Transform3D = Baie.peuple.poses.montagnes_russes[0]
		for k in range(0, r.size(), 2):
			l.append(tr * Vector3(r[k].p[0], r[k].p[1] + 2.2, r[k].p[2]))
	elif e.has("rue"):
		l = Courses.rue(e.rue, e.h)
	else:
		for q in e.ch:
			l.append(Histoire.lieu(q))
	_ch = lisse(l)
	_s = 0.0
	_guide = Node3D.new()
	add_child(_guide)
	var teinte := Color(1.0, 0.8, 0.5) if e.has("argos") else Color(1.0, 0.45, 0.70)
	var coeur := MeshInstance3D.new()
	coeur.mesh = Humain.boule(0.22)
	coeur.material_override = Humain.mat(Color.BLACK, 0.3, 0.0, teinte, 9.0)
	coeur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guide.add_child(coeur)
	var feu := OmniLight3D.new()
	feu.light_color = teinte
	feu.light_energy = 3.0
	feu.omni_range = 14.0
	_guide.add_child(feu)
	var h := MeshInstance3D.new()
	h.mesh = QuadMesh.new()
	h.material_override = Lueurs.halo_mat(Color(1.0, 0.45, 0.70) if not e.has("argos") else Color(1.0, 0.8, 0.5), 2.0, 1.0)
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_guide.add_child(h)
	_guide.global_position = _ch[0]

## Courbe régulière passant par les points, un point tous les mètres.
static func lisse(l: Array[Vector3]) -> PackedVector3Array:
	var c := Curve3D.new()
	for i in l.size():
		var t := (l[mini(i + 1, l.size() - 1)] - l[maxi(i - 1, 0)]) * 0.5
		var av := l[i].distance_to(l[maxi(i - 1, 0)])
		var ap := l[i].distance_to(l[mini(i + 1, l.size() - 1)])
		var d := t.normalized()
		c.add_point(l[i], -d * av * 0.30, d * ap * 0.30)
	c.bake_interval = 1.0
	return c.get_baked_points()

func _suivante() -> void:
	if e.is_empty():
		return
	if e.has("gagne"):
		if e.gagne.has("arme"):
			Etat.marque("arme")
			jeu.annonce.emit("Impulseur", "%s pour tirer" % jeu.touche("tire"))
		if e.gagne.has("modele"):
			jeu.gagne_modele(e.gagne.modele)
	if e.has("apres"):
		Etat.marque(e.apres)
		jeu.sons.joue("courant", 0.9)
	if e.get("radio", false):
		Etat.marque("radio")
		jeu.radio(true)
	if e.get("titre", false):
		ecran_titre.emit()
	if e.has("son") and not e.son.begins_with("baleine"):
		jeu.sons.joue(e.son, 0.9)
	var l: Array = mission().etapes
	if int(Etat.d.etape) + 1 >= l.size():
		_termine()
		return
	jeu.sons.joue("banque", 0.5, 1.1)
	# ce qui restait à dire se dit avant la suite
	var garde_ := file.duplicate()
	Etat.d.etape = int(Etat.d.etape) + 1
	_ouvre(true)
	file = garde_.slice(-1) + file if garde_.size() == 1 else garde_ + file
	Etat.garde()

func _termine() -> void:
	var i := n()
	active = false
	var f := file.duplicate()
	_efface()
	file = f
	Etat.d.chapitre = i + 1
	Etat.d.etape = 0
	jeu.argos.calme()
	jeu.sons.joue("flow", 0.7)
	mission_finie.emit(i)
	if i == Histoire.nb() - 1:
		fin.emit(_fin_cle)
	else:
		_annonce()
	Etat.garde()

func rate(pourquoi: String) -> void:
	jeu.annonce.emit(pourquoi, "On reprend ici")
	jeu.sons.joue("perdu", 0.5)
	jeu.drone.place(_depart, _cap)
	jeu.drone.invincible = 2.0
	_marge += 4.0
	_ouvre(false)

func choisis(cle: String) -> void:
	Etat.d.fin = cle
	_suivante()

func combat_en_cours() -> bool:
	return active and e.get("t", "") == "abats"

func abattu() -> void:
	if combat_en_cours():
		_fait += 1
		if int(e.n) - _fait < jeu.argos.forces:
			jeu.argos.forces = int(e.n) - _fait

func figure_faite(cle: String) -> void:
	if not active or e.get("t", "") != "figure" or jeu.drone.global_position.distance_to(marque_lieu()) > e.r:
		return
	if cle == e.cle or (e.cle == "flip" and (cle.begins_with("flip") or cle in ["looping", "tonneau", "immelmann"])):
		_fait += 1
		jeu.sons.joue("porte", 0.8, 0.9 + 0.12 * _fait)

func marque_lieu() -> Vector3:
	return Histoire.lieu(e.l)

func _appelle_baleine() -> void:
	if baleine == null:
		baleine = Baleine.new()
		add_child(baleine)
	baleine.visible = true

func _mene_baleine(dt: float) -> void:
	if baleine == null or not baleine.visible:
		return
	var a := _t * 0.055 if e.get("t", "") == "baleine" else Time.get_ticks_msec() * 0.000055
	var c := Vector3(-2520, 0, 2240)
	var r := 62.0
	var p := c + Vector3(cos(a), 0, sin(a)) * r
	var y := -1.6 + 1.5 * sin(_t * 0.32)
	baleine.global_position = Vector3(p.x, y, p.z)
	var d := Vector3(-sin(a), 0.10 * cos(_t * 0.32), cos(a)).normalized()
	baleine.global_basis = Basis.looking_at(d, Vector3.UP)
	if fmod(_t + 4.0, 11.0) < dt and is_inside_tree():
		baleine.souffle()
		jeu.sons.joue_la("plouf", baleine.global_position, 1.0, 0.5, 40.0)
	if fmod(_t, 14.0) < dt:
		jeu.sons.joue_la("baleine%d" % (randi() % 3), baleine.global_position, 1.0, 1.0, 90.0)

func _paroles(dt: float) -> void:
	if _parle > 0.0:
		_parle -= dt
		if _parle <= 0.0:
			tait.emit()
		return
	if not file.is_empty():
		var d: Array = file.pop_front()
		if d[0] == "baleine":
			_parle = 5.0
			jeu.sons.joue("baleine0", 1.0)
			parle.emit("baleine", "( un chant, très bas )", 5.0)
			return
		var s := jeu.sons.dit(d[0], d[1])
		_parle = maxf(s + 0.9, 1.9)
		parle.emit(d[0], d[1], _parle)
		return
	if jeu.radio_allumee and not active:
		_radio -= dt
		if _radio <= 0.0:
			_radio = randf_range(45.0, 90.0)
			file.append(["odette", Histoire.RADIO[_radio_i % Histoire.RADIO.size()]])
			_radio_i += 1

func dis(qui: String, t: String) -> void:
	file.append([qui, t])

func _physics_process(dt: float) -> void:
	if jeu == null or not jeu.lancee:
		return
	_t += dt
	_paroles(dt)
	_mene_baleine(dt)
	if _heure >= 0.0:                     # le temps file jusqu'à l'heure de la scène
		var c := jeu.monde.ciel
		var d := fposmod(_heure - c.heure, 24.0)
		if d < 0.05 or d > 23.9:
			c.heure = _heure
			_heure = -1.0
		else:
			c.heure = fposmod(c.heure + minf(d, dt * maxf(0.4, d * 0.55)), 24.0)
	var p := jeu.drone.global_position
	if jeu.courses.en_cours >= 0 or jeu.arene.ouverte:
		return
	if not active:
		if not finie() and not Etat.d.balade and p.distance_to(marque) < rayon + 2.0 and jeu.drone.vivant():
			jeu.argos.calme()
			commence()
		return
	if mission().get("libre", false):
		jeu.drone.batterie = jeu.drone.autonomie
	if not jeu.drone.vivant():
		return
	var gagne := false
	match e.t:
		"va", "vite", "fuis":
			gagne = p.distance_to(marque) < rayon + 0.5
			if e.t == "vite" and not gagne:
				reste -= dt
				if reste <= 0.0:
					rate("Trop tard")
					return
				if reste < 5.0 and int(reste) != int(reste + dt):
					jeu.sons.joue("alarme", 0.4)
			if gagne and e.t == "fuis":
				jeu.argos.calme()
		"borne":
			gagne = Etat.a("bornes", e.id) and p.distance_to(marque) < 5.0
		"parle":
			gagne = file.is_empty() and _parle <= 0.0
		"radio":
			var l := Histoire.lieu(e.l)
			var d := p.distance_to(l)
			signal_ = true
			avance_ = clampf(1.0 - (d - e.r) / 420.0, 0.02, 1.0)
			_bip -= dt
			if _bip <= 0.0:
				_bip = lerpf(1.7, 0.16, pow(avance_, 1.8))
				jeu.sons.joue("balise", 0.18 + 0.4 * avance_, 0.7 + 0.8 * avance_)
			if _t > 35.0 and marque == Vector3.INF:       # personne ne tourne en rond
				_marque(l, e.r, false)
			gagne = d < e.r
		"photo":
			var l := Histoire.lieu(e.l)
			var c := jeu.drone.cam.global_position
			var v := l - c
			signal_ = true
			var pres_: bool = not e.has("de") or c.distance_to(Histoire.lieu(e.de)) < maxf(9.0, float(e.d) * 0.5)
			var vu: bool = v.length() < e.d and pres_
			if e.has("de") and pres_:
				_repere.visible = false
				marque = l
			elif not e.has("de"):
				marque = l
			if vu and v.normalized().dot(-jeu.drone.cam.global_basis.z) > float(e.get("a", 0.93)):
				avance_ += dt / 1.4
			else:
				avance_ = maxf(0.0, avance_ - dt)
			gagne = avance_ >= 1.0
			if gagne:
				jeu.sons.joue("clic", 1.0, 0.7)
				jeu.flash.emit()
		"figure":
			gagne = _fait >= e.n
			texte = "%s   %d / %d" % [e.txt, _fait, e.n]
			var l := marque_lieu()
			marque = l if p.distance_to(l) > e.r else Vector3.INF
		"relais":
			var m: Mat = jeu.mats[e.q]
			marque = m.prochain(p) if m.entame else m.oeil()
			if m.entame:
				texte = m.texte()
				avance_ = m.charge_ if m.verrous.is_empty() else 0.0
			gagne = not m.allume
		"trouve":
			for q in _pts:
				if q.distance_to(p) < e.r:
					_pts.erase(q)
					Effets.onde(self, q, Color(1.0, 0.78, 0.36), 8.0)
					jeu.sons.joue("porte", 0.8, 1.0 + 0.1 * _voix)
					if e.has("voix") and _voix < e.voix.size():
						file.append(["habitant", e.voix[_voix]])
					_voix += 1
					break
			if _pts.is_empty():
				gagne = true
			else:
				_vise_point()
				texte = "%s   %d / %d" % [e.txt, e.pts.size() - _pts.size(), e.pts.size()]
		"abats":
			texte = "%s   %d / %d" % [e.txt, _fait, e.n]
			marque = Histoire.lieu(e.l) if p.distance_to(Histoire.lieu(e.l)) > 90.0 else Vector3.INF
			gagne = _fait >= e.n
			if gagne:
				jeu.argos.calme()
		"reste", "baleine":
			var cc := marque if e.t == "reste" else baleine.global_position
			if e.t == "baleine":
				marque = cc + Vector3.UP * 7.0
				_repere.visible = false
			if p.distance_to(cc) < rayon + 1.0:
				avance_ += dt / float(e.s)
			gagne = avance_ >= 1.0 and file.is_empty() and _parle <= 0.0
			avance_ = minf(avance_, 1.0)
		"baleines":
			var nb: int = Etat.d.baleines.size()
			texte = "%s   %d / %d" % [e.txt, mini(nb, e.n), e.n]
			marque = _baleine_proche(p)
			gagne = nb >= e.n
		"suis":
			gagne = _suis(dt, p)
		"choix":
			if _t > 1.0 and file.is_empty() and _parle <= 0.0:
				_t = -1e6
				demande_choix.emit()
		"fin":
			gagne = file.is_empty() and _parle <= 0.0 and _t > 4.0
	if gagne:
		_suivante()

func _baleine_proche(p: Vector3) -> Vector3:
	var m := 1e9
	var r := Vector3.INF
	for b in jeu.decouvertes.baleines:
		if not Etat.a("baleines", str(b.i)) and b.mur.distance_to(p) < m:
			m = b.mur.distance_to(p)
			r = b.mur
	return r

func _suis(dt: float, p: Vector3) -> bool:
	var d := _guide.global_position.distance_to(p)
	_s = minf(_ch.size() - 1.0, _s + dt * float(e.get("v", 11.0)) * clampf(1.55 - (d - 7.0) / 14.0, 0.0, 1.4))
	_loin = _loin + dt if d > 30.0 else 0.0
	if _loin > 7.0:                      # perdu de vue : il revient au point le plus proche
		_loin = 0.0
		var m := 1e9
		for q in int(_s) + 1:
			if _ch[q].distance_to(p) < m:
				m = _ch[q].distance_to(p)
				_s = q
		jeu.sons.joue("balise", 0.7, 1.4)
	var k := mini(int(_s), _ch.size() - 2)
	var np := _ch[k].lerp(_ch[k + 1], minf(1.0, _s - k))
	var v := (np - _guide.global_position) / maxf(dt, 1e-4)
	_guide.global_position = np
	var dir := _ch[mini(k + 5, _ch.size() - 1)] - np
	if _s >= _ch.size() - 3:
		dir = p - np
	if dir.length() > 0.4:
		var b := Basis.looking_at(dir.normalized(), Vector3.UP if absf(dir.normalized().y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.RIGHT, -minf(0.6, v.length() * 0.03))
		var ta := _guide.scale
		_guide.basis = _guide.basis.orthonormalized().slerp(b.orthonormalized(), 1.0 - exp(-6.0 * dt)).orthonormalized().scaled(ta)
	avance_ = _s / (_ch.size() - 1.0)
	marque = np
	rayon = 0.0
	return _s >= _ch.size() - 1.01 and d < 12.0
