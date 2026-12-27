class_name Piste
extends Node3D
## Joue un chapitre de la piste d'Iris, étape par étape. Un échec reprend l'étape, jamais le chapitre.

var partie: Partie
var drone: Drone
var chapitre := 0
var i := -1
var e := {}
var texte := ""
var avance_ := 0.0             # 0..1 : signal, cadrage, progression
var reste := 0.0               # secondes, pour les étapes « vite »
var marque := Vector3.INF
var signal_ := false
var _fait := 0
var _marge := 0.0              # chaque essai manqué donne un peu plus de temps
var _t := 0.0
var _bip := 0.0
var _iris: ModeleDrone
var _halo: MeshInstance3D
var _ch := PackedVector3Array()
var _s := 0.0
var _s1 := 0.0
var _depart := Vector3.ZERO
var _cap := 0.0
var _loin := 0.0
var _balise: Node3D
var _fini := false

func prepare(n: int) -> void:
	chapitre = n
	var c: Dictionary = Chapitres.L[n]
	var ch: PackedVector3Array = Donnees.parcours(c.carte)[c.dep[0]].chemin
	var k := int(c.dep[1] * (ch.size() - 1))
	_depart = ch[k]
	var d := ch[mini(k + 6, ch.size() - 1)] - ch[mini(k, ch.size() - 7)]
	_cap = atan2(-d.x, -d.z)

func depart() -> Array:
	return [_depart, _cap]

func commence() -> void:
	_suivante()

func _suivante() -> void:
	i += 1
	_marge = 0.0
	var l: Array = Chapitres.L[chapitre].etapes
	if i >= l.size():
		_fini = true
		partie.termine()
		return
	_depart = drone.global_position
	_cap = drone.cap
	_ouvre(true)

func _ouvre(parle: bool) -> void:
	e = Chapitres.L[chapitre].etapes[i]
	texte = e.txt
	_t = 0.0; _fait = 0; avance_ = 0.0; reste = 0.0; marque = Vector3.INF; signal_ = false; _loin = 0.0
	if _balise:
		_balise.queue_free()
		_balise = null
	if parle:
		partie.sous_titre.emit(e.dit)
		partie.sons.joue("echo", 0.6)
	if e.t in ["va", "vite", "fuis"]:
		marque = Chapitres.p(e)
		_pose_balise(marque)
	elif e.t == "figure":
		marque = Chapitres.p(e)
	if e.t == "vite":
		reste = e.s + _marge
	if e.t == "fuis":
		if partie.chasseur == null:
			partie.lache_traqueur()
	else:
		partie.retire_traqueur()
	if e.t == "suis" or e.t == "fin":
		_appelle_iris()
	elif _iris:
		_iris.queue_free()
		_iris = null

func _pose_balise(p: Vector3) -> void:
	_balise = Node3D.new()
	add_child(_balise)
	_balise.position = p
	partie.halo(Vector3.ZERO, Color(0.24, 0.96, 0.76), 4.0, 1.8, _balise)
	partie.halo(Vector3.ZERO, Color(0.8, 1.0, 0.95), 1.2, 2.6, _balise)

func _appelle_iris() -> void:
	if _iris == null:
		_iris = ModeleDrone.new()
		add_child(_iris)
		_iris.construis({"teinte": Color(0.70, 0.72, 0.74), "led": Color(1.0, 0.45, 0.75), "taille": 1.25}, partie.carte)
		_halo = partie.halo(Vector3.ZERO, Color(1.0, 0.45, 0.75), 1.5, 1.2, _iris)
	if e.t == "suis":
		_ch = Donnees.parcours(partie.nom)[e.c].chemin
		_s = e.a * (_ch.size() - 1)
		_s1 = e.b * (_ch.size() - 1)
	_place_iris(0.0)

func _place_iris(dt: float) -> void:
	var p: Vector3
	var a: Vector3
	if e.t == "suis":
		var k := mini(int(_s), _ch.size() - 2)
		p = _ch[k].lerp(_ch[k + 1], minf(1.0, _s - k))
		a = _ch[mini(k + 4, _ch.size() - 1)]
	else:        # à la fin, elle tourne autour de toi
		var w := _t * 0.9
		p = drone.global_position + Vector3(cos(w) * 3.2, 0.5 + 0.5 * sin(_t * 1.7), sin(w) * 3.2)
		a = drone.global_position
	var v := (p - _iris.global_position) if dt > 0.0 else Vector3.ZERO
	_iris.global_position = p
	if a.distance_to(p) > 0.3:
		var b := Basis.looking_at((a - p).normalized(), Vector3.UP if absf((a - p).normalized().y) < 0.95 else Vector3.RIGHT)
		b = b * Basis(Vector3.RIGHT, -minf(0.6, v.length() / maxf(dt, 0.001) * 0.035))
		_iris.basis = _iris.basis.orthonormalized().slerp(b.orthonormalized(), 1.0 if dt == 0.0 else 1.0 - exp(-6.0 * dt)).orthonormalized().scaled(Vector3.ONE * 1.25)
	_iris.tourne(0.8, maxf(dt, 0.001))

func rate(pourquoi: String) -> void:
	partie.message.emit(pourquoi, "On reprend ici", 1.4)
	partie.sons.joue("perdu", 0.5)
	partie.retire_traqueur()
	drone.place(_depart, _cap)
	drone.invincible = 2.0
	partie.jeu.parasite = 1.0
	_marge += 4.0
	_ouvre(false)

func figure_faite(cle: String) -> void:
	if e.get("t", "") != "figure" or drone.global_position.distance_to(Chapitres.p(e)) > e.r:
		return
	var ok: bool = cle == e.cle or (e.cle == "flip" and (cle.begins_with("flip") or cle in ["looping", "tonneau", "immelmann"])) or (e.cle == "tonneau" and cle in ["flip_droite", "flip_gauche"])
	if ok:
		_fait += 1
		partie.sons.joue("porte", 0.8, 0.9 + 0.12 * _fait)

func vitre_brisee() -> void:
	if e.get("t", "") == "brise":
		_fait += 1

func avance(dt: float, p: Vector3) -> void:
	if _fini or e.is_empty():
		return
	_t += dt
	var gagne := false
	match e.t:
		"va", "vite", "fuis":
			gagne = p.distance_to(marque) < e.r and drone.vivant()
			if e.t == "vite" and not gagne:
				reste -= dt
				if reste <= 0.0:
					rate("TROP TARD")
					return
				if reste < 5.0 and int(reste) != int(reste + dt):
					partie.sons.joue("alarme", 0.5)
		"radio":
			var d := p.distance_to(Chapitres.p(e))
			signal_ = true
			avance_ = clampf(1.0 - (d - e.r) / 110.0, 0.02, 1.0)
			_bip -= dt
			if _bip <= 0.0:
				_bip = lerpf(1.7, 0.16, pow(avance_, 1.6))
				partie.sons.joue("balise", 0.18 + 0.4 * avance_, 0.7 + 0.8 * avance_)
			if _t > 50.0:      # personne ne tourne en rond : la position finit par s'afficher
				marque = Chapitres.p(e)
			gagne = d < e.r
		"photo":
			var c := Chapitres.p(e)
			var v := c - drone.cam.global_position
			var h := {}
			if v.length() < 200.0:
				h = get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(drone.cam.global_position, c, 1))
			var vu: bool = v.length() < e.d and (h.is_empty() or c.distance_to(h.position) < 1.2)
			marque = c if v.length() < 200.0 else Vector3.INF
			signal_ = true
			if vu and v.normalized().dot(-drone.cam.global_basis.z) > 0.93:
				avance_ += dt / 1.1
			else:
				avance_ = maxf(0.0, avance_ - dt)
			gagne = avance_ >= 1.0
			if gagne:
				partie.sons.joue("clic", 1.0, 0.7)
				partie.jeu.parasite = 0.5
		"figure", "brise":
			gagne = _fait >= e.n
			texte = "%s  %d / %d" % [e.txt, _fait, e.n]
			if e.t == "figure":
				marque = Chapitres.p(e) if p.distance_to(Chapitres.p(e)) > e.r else Vector3.INF
			else:
				marque = partie.vitre_proche(p)
		"suis":
			var d := _iris.global_position.distance_to(p)
			_s = minf(_s1, _s + dt * float(e.get("v", 9.5)) * clampf(1.5 - (d - 5.0) / 9.0, 0.0, 1.35))
			_loin = _loin + dt if d > 16.0 else 0.0
			if _loin > 8.0:      # perdue de vue : elle revient te chercher
				_loin = 0.0
				var m := 1e9
				for q in range(int(e.a * (_ch.size() - 1)), int(_s) + 1):
					if _ch[q].distance_to(p) < m:
						m = _ch[q].distance_to(p); _s = q
				partie.sons.joue("balise", 0.7, 1.4)
			_place_iris(dt)
			avance_ = clampf((_s - e.a * (_ch.size() - 1)) / maxf(1.0, _s1 - e.a * (_ch.size() - 1)), 0.0, 1.0)
			marque = _iris.global_position if d > 4.0 else Vector3.INF
			gagne = _s >= _s1 - 0.01 and d < 6.0
		"fin":
			_place_iris(dt)
			var q := int(_t / 6.0)
			if q != int((_t - dt) / 6.0) and q >= 1 and q <= Chapitres.EPILOGUE.size():
				partie.sous_titre.emit(Chapitres.EPILOGUE[q - 1])
				partie.sons.joue("echo", 0.5)
			gagne = _t > 6.0 * (Chapitres.EPILOGUE.size() + 1)
	if gagne:
		if e.t != "suis":
			partie.sons.joue("banque", 0.7, 1.1)
		_suivante()
