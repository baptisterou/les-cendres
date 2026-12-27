class_name Terrains
extends Node3D
## Les terrains de vol : chaque lieu a son jeu, qui commence dès qu'on y touche et s'oublie dès qu'on s'en va.
## fil : lumières à prendre dans l'ordre, sans traîner. nuee : toutes, dans le temps. fuyard : une lumière à rattraper.
## ras : voler vite et bas. figures : marquer des points. pose : tenir sur place.

const OR := Color(1.0, 0.74, 0.30)
const CALME := Color(0.45, 0.85, 1.0)
const VITESSE_FUYARD := 11.0

var jeu: Partie
var ici := ""                      # terrain survolé
var fait := 0.0                    # avancée
var but := 1.0
var reste := -1.0                  # secondes avant que ça s'éteigne ; -1 : pas de compte à rebours
var _pris := {}
var _nb := 0                       # prochaine lumière du fil
var _boules: Array[MeshInstance3D] = []
var _anneaux: Array[MeshInstance3D] = []
var _s := 0.0                      # place du fuyard sur son chemin
var _sens := 1.0
var _lg := 0.0
var _tic := 0
var _avant := Vector3.ZERO
signal entree(id: String, premiere: bool)
signal lumiere(n: int, nb: int)
signal eteint(id: String)          # trop lent : on recommence quand on veut
signal reussi(id: String)

func prepare(j: Partie) -> void:
	jeu = j
	j.figures.banque.connect(func(p: int, _n: int) -> void:
		if ici != "" and Baie.ZONES[ici].jeu == "figures" and not gagne(ici):
			fait += p
			lumiere.emit(int(fait), int(but)))

static func gagne(id: String) -> bool:
	return Etat.a("zones", id)

func actif() -> bool:
	return ici != "" and not gagne(ici) and not jeu.arene.ouverte and jeu.courses.en_cours < 0

## Une ligne pour l'écran : ce qu'il reste à faire ici.
func texte() -> String:
	if not actif():
		return ""
	var z: Dictionary = Baie.ZONES[ici]
	match z.jeu:
		"fil", "nuee":
			return "%d / %d" % [_nb if z.jeu == "fil" else _pris.size(), z.pts.size()] + ("      %d s" % ceili(reste) if reste >= 0.0 and z.jeu == "nuee" else "") if entame() else z.mot
		"pose":
			return "%s  ·  %d / %d" % [z.mot, _pris.size(), z.pts.size()]
		"ras":
			return "%s  ·  %d / %d s" % [z.mot, int(fait), int(but)] if entame() else z.mot
		"figures":
			return "%s / %s" % [Hud.nombre(int(fait)), Hud.nombre(int(but))] if entame() else z.mot
	return z.mot

func entame() -> bool:
	return fait > 0.0 or _nb > 0 or not _pris.is_empty()

func _change(id: String) -> void:
	ici = id
	_remise()
	for b in _boules + _anneaux:
		b.queue_free()
	_boules.clear()
	_anneaux.clear()
	if id == "" or gagne(id):
		return
	var z: Dictionary = Baie.ZONES[id]
	but = maxf(1.0, z.t if z.jeu in ["ras", "figures"] else z.pts.size())
	if z.jeu == "fuyard":
		but = 1.0
		_lg = 0.0
		for i in range(1, z.pts.size()):
			_lg += z.pts[i].distance_to(z.pts[i - 1])
		_boules.append(_boule(z.pts[0], CALME, 1.7))
		_s = 0.0
	elif z.jeu in ["fil", "nuee", "pose"]:
		for i in z.pts.size():
			_boules.append(_boule(z.pts[i], CALME if z.jeu == "pose" else OR, 1.0))
			if z.jeu == "pose":
				var a := MeshInstance3D.new()
				var t := TorusMesh.new()
				t.inner_radius = 1.55; t.outer_radius = 1.62; t.rings = 48; t.ring_segments = 6
				a.mesh = t
				a.material_override = Marque.anneau_mat(CALME, 1.6)
				a.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(a)
				a.global_position = z.pts[i]
				_anneaux.append(a)
	_montre()

func _boule(p: Vector3, c: Color, r: float) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	b.mesh = QuadMesh.new()
	b.material_override = Lueurs.halo_mat(c, 2.4 * r, 1.4)
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.extra_cull_margin = 30.0
	b.material_override.set_shader_parameter("pixels", 0.013)
	add_child(b)
	b.global_position = p
	return b

func _remise() -> void:
	fait = 0.0
	reste = -1.0
	_nb = 0
	_pris.clear()

## Le fil montre la suite : la prochaine grande, les deux d'après petites. Au repos, tout le tracé se devine.
func _montre() -> void:
	var fil: bool = ici != "" and Baie.ZONES[ici].jeu == "fil"
	for i in _boules.size():
		var b := _boules[i]
		b.visible = not _pris.has(i) and (not fil or i >= _nb)
		var k := 1.0 if not fil else 1.5 if i == _nb else 0.8 if i < _nb + 3 else 0.45
		b.material_override.set_shader_parameter("taille", 1.4 * k)
		b.material_override.set_shader_parameter("pixels", 0.011 * k)      # visible de loin
	for i in _anneaux.size():
		_anneaux[i].visible = not _pris.has(i)

func cible() -> Vector3:
	return _boules[_nb].global_position if actif() and Baie.ZONES[ici].jeu == "fil" and _nb > 0 and _nb < _boules.size() else Vector3.INF

func _sur(d: float) -> Vector3:
	var p: PackedVector3Array = Baie.ZONES[ici].pts
	for i in range(1, p.size()):
		var l := p[i].distance_to(p[i - 1])
		if d <= l:
			return p[i - 1].lerp(p[i], d / maxf(l, 0.01))
		d -= l
	return p[-1]

func _prends(i: int, p: Vector3) -> void:
	_pris[i] = true
	Effets.onde(self, _boules[i].global_position, OR, 5.0, 0.5)
	jeu.sons.joue("porte", 0.6, 0.85 + 0.55 * float(_pris.size()) / _boules.size())
	lumiere.emit(_pris.size(), _boules.size())
	_montre()
	if _pris.size() >= _boules.size():
		_gagne(p)

func _gagne(p: Vector3) -> void:
	var id := ici
	Etat.trouve("zones", id)
	Effets.onde(self, p, OR, 26.0, 1.1)
	Effets.gerbe(self, p, OR, 70, 12.0, 1.2)
	jeu.sons.joue("flow", 0.9)
	_change(id)
	reussi.emit(id)

func _physics_process(dt: float) -> void:
	if jeu == null or not jeu.lancee:
		return
	_tic += 1
	var d := jeu.drone
	var p := d.global_position
	if _tic % 12 == 0:
		var z := Baie.zone(p)
		if z != ici:
			_change(z)
			if z != "":
				entree.emit(z, Etat.trouve("quartiers", "z_" + z))
	if not actif():
		if not _boules.is_empty() and _boules[0].visible:
			_remise()
			for b in _boules + _anneaux:
				b.visible = false
		_avant = p
		return
	if not _boules.is_empty() and _pris.is_empty() and _nb == 0 and not _boules[0].visible:
		_montre()
	var z: Dictionary = Baie.ZONES[ici]
	var vif := d.vivant() and not d.fige
	match z.jeu:
		"fil":
			if vif and _nb < _boules.size():
				var c := _boules[_nb].global_position
				if Geometry3D.get_closest_point_to_segment(c, _avant, p).distance_to(c) < 3.2:
					_nb += 1
					reste = z.t
					_prends(_nb - 1, p)
					if ici == "" or gagne(ici):
						return
			if reste >= 0.0:
				reste -= dt
				if reste < 0.0:                         # trop lent : le fil recule de quelques lumières, il ne casse pas
					_nb = maxi(0, _nb - 4)
					reste = z.t * 3.0 if _nb > 0 else -1.0
					for i in range(_nb, _boules.size()):
						_pris.erase(i)
					_montre()
					jeu.sons.joue("perdu", 0.25, 1.4)
					eteint.emit(ici)
		"nuee":
			for i in _boules.size():
				if vif and not _pris.has(i):
					var c := _boules[i].global_position
					if Geometry3D.get_closest_point_to_segment(c, _avant, p).distance_to(c) < 3.2:
						if reste < 0.0:
							reste = z.t
						_prends(i, p)
						if gagne(ici):
							return
			if reste >= 0.0:
				reste -= dt
				if reste < 0.0:
					_rate()
		"pose":
			for i in _boules.size():
				if not _pris.has(i) and _boules[i].global_position.distance_to(p) < 1.7:
					fait += dt / z.t
					_anneaux[i].scale = Vector3.ONE * lerpf(1.0, 0.35, minf(fait, 1.0))
					if fait >= 1.0:
						fait = 0.0
						_prends(i, p)
						if gagne(ici):
							return
					_avant = p
					return
			if fait > 0.0:
				fait = 0.0
				for a in _anneaux:
					a.scale = Vector3.ONE
		"fuyard":
			var b := _boules[0]
			var l := b.global_position.distance_to(p)
			if l < 45.0:                                # elle fuit, un peu moins vite qu'un drone qui s'applique
				var devant := _sur(fposmod(_s + _sens * 6.0, _lg))
				if entame() == false and devant.distance_to(p) < l - 2.0:
					_sens = -_sens
				fait = maxf(fait, 0.001)
				_s += _sens * dt * VITESSE_FUYARD * (1.0 + 0.25 * sin(_tic * 0.012))
			var boucle: bool = z.pts[0].distance_to(z.pts[-1]) < 2.0
			if boucle:
				_s = fposmod(_s, _lg)
			elif _s <= 0.0 or _s >= _lg:
				_s = clampf(_s, 0.0, _lg)
				_sens = -_sens
			b.global_position = _sur(_s) + Vector3.UP * sin(_tic * 0.05) * 0.4
			if vif and l < 2.6:
				_gagne(b.global_position)
				return
		"ras":
			var h := p.y - maxf(Relief.hauteur(p.x, p.z), 0.0)
			if vif and h < 6.0 and d.velocity.length() > 11.0:
				var av := int(fait)
				fait += dt
				if int(fait) != av and int(fait) % 5 == 0:
					jeu.sons.joue("porte", 0.4, 0.85 + 0.5 * fait / but)
			if fait >= but:
				_gagne(p)
				return
		"figures":
			if fait >= but:
				_gagne(p)
				return
	_avant = p

func _rate() -> void:
	_remise()
	_montre()
	jeu.sons.joue("perdu", 0.35, 1.2)
	eteint.emit(ici)
