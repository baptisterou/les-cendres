class_name Figures
extends Node
## Reconnaît les figures, tient le combo et la jauge de flow.

signal figure(nom: String, points: int, grande: bool, cle: String)
signal continue_(nom: String, points: int)      # frôlement en cours
signal banque(points: int, nb: int)
signal perdu(points: int)
signal flow_entre
signal flow_sort

const DUREE := 3.4
const HORS := ["porte", "Cellule"]     # comptent pour le combo, pas comme figures
const NOMS := {"flip_avant": "Flip avant", "flip_arriere": "Flip arrière", "flip_droite": "Tonneau droit", "flip_gauche": "Tonneau gauche",
	"orbite": "Orbite", "vrille": "Vrille", "toupie": "Toupie", "pique": "Piqué", "ressource": "Ressource au ras du sol", "chandelle": "Chandelle",
	"Rase-mottes": "Rase-mottes", "Lèche-plafond": "Lèche-plafond", "Frôlement": "Frôlement", "aiguille": "Chas d'aiguille", "serre": "Passage serré", "passage": "Passage",
	"boyau": "Boyau", "derapage": "Dérapage", "looping": "Looping", "immelmann": "Immelmann", "tonneau": "Tonneau acro", "dos": "Sur le dos", "vitre": "Bris de vitre", "esquive": "Esquive", "Vitesse folle": "Vitesse folle"}
const NOMBRES := ["", "", "Double ", "Triple ", "Quadruple "]
const FLIPS := {"avant": "flip avant", "arriere": "flip arrière", "droite": "tonneau droit", "gauche": "tonneau gauche"}

var drone: Drone
var points := 0
var chaine: Array[String] = []
var mult := 0
var reste := 0.0
var flow := 0.0
var en_flow := false
var score := 0
var bonus := 1.0
# bilan de la partie
var bilan := {}
var meilleur_combo := 0
var plus_longue := 0
var nb_figures := 0
var nb_chaine := 0
var actif := true

var _usure := {}
var _yaw := 0.0
var _yaw_t := 0.0
var _yaw_pas := 0
var _yaw_debut := Vector3.ZERO
var _yaw_ray := 0.0
var _cap_prec := 0.0
var _rase := 0.0
var _rase_nom := ""
var _rase_pts := 0.0
var _y_haut := 0.0
var _y_bas := 0.0
var _pique := false
var _monte := false
var _etroit := 0.0
var _large := 0.0
var _delai_trou := 0.0
var _glisse := 0.0
var _envers := 0.0
var _flips := 0
var _flip_nom := ""
var _tang_acro := 0.0
var _roul_acro := 0.0
var _att_prec := Quaternion.IDENTITY
var _vite := 0.0

func remise() -> void:
	points = 0; chaine.clear(); mult = 0; reste = 0.0; flow = 0.0; score = 0
	bilan.clear(); meilleur_combo = 0; plus_longue = 0; nb_figures = 0; nb_chaine = 0
	_usure.clear()
	if en_flow:
		en_flow = false
		flow_sort.emit()
	_remise_mouvement()

func _remise_mouvement() -> void:
	if drone == null:
		return
	_yaw = 0.0; _yaw_pas = 0; _cap_prec = drone.cap; _yaw_debut = drone.global_position; _yaw_ray = 0.0
	_rase = 0.0; _rase_pts = 0.0; _pique = false; _monte = false
	_y_haut = drone.global_position.y; _y_bas = _y_haut
	_etroit = 0.0; _glisse = 0.0; _envers = 0.0; _flips = 0
	_att_prec = drone.attitude; _tang_acro = 0.0; _roul_acro = 0.0; _vite = 0.0

## Ajoute une figure au combo.
func ajoute(nom: String, pts: float, cle := "") -> void:
	if not actif:
		return
	var c := cle if cle != "" else nom
	var u: float = _usure.get(c, 1.0)
	_usure[c] = maxf(0.25, u * 0.72)
	for k in _usure:
		if k != c:
			_usure[k] = minf(1.0, _usure[k] + 0.09)
	var p := int(roundf(pts * u * bonus * (2.0 if en_flow else 1.0) / 5.0) * 5.0)
	points += p
	chaine.append(nom)
	mult = mini(chaine.size(), 25)
	reste = DUREE
	if NOMS.has(c) or c.begins_with("passage_"):
		nb_figures += 1
		nb_chaine += 1
	bilan[c] = bilan.get(c, 0) + 1
	drone.energie = minf(100.0, drone.energie + pts * 0.05)
	drone.coque = minf(drone.coque_max(), drone.coque + pts * 0.012)
	_flow(pts * 0.045 + 2.0)
	figure.emit(nom, p, pts >= 400.0, c)

func _flow(v: float) -> void:
	flow = clampf(flow + v, 0.0, 100.0)
	if flow >= 100.0 and not en_flow:
		en_flow = true
		drone.turbo_gratuit = true
		flow_entre.emit()

func casse(force: float) -> void:
	flow = maxf(0.0, flow - force * 2.0)
	if points > 0 and force > 5.0:
		perdu.emit(points * mult)
		_vide()
	_remise_mouvement()

func encaisse() -> void:
	if points > 0:
		var t := points * mult
		score += t
		meilleur_combo = maxi(meilleur_combo, t)
		plus_longue = maxi(plus_longue, chaine.size())
		banque.emit(t, chaine.size())
	_vide()

func _vide() -> void:
	points = 0
	mult = 0
	chaine.clear()
	nb_chaine = 0
	reste = 0.0

func immelmann() -> void:
	ajoute("Immelmann", 220, "immelmann")

func flip(nom: String) -> void:
	_flips = _flips + 1 if nom == _flip_nom and _flips > 0 else 1
	_flip_nom = nom

func _physics_process(dt: float) -> void:
	if drone == null or not actif or drone.fige:
		return
	if not drone.vivant():
		return
	if reste > 0.0 and points > 0:
		reste -= dt
		if reste <= 0.0:
			encaisse()
	if en_flow:
		flow -= dt * 8.0
		if flow <= 0.0:
			flow = 0.0
			en_flow = false
			drone.turbo_gratuit = false
			flow_sort.emit()
	else:
		flow = maxf(0.0, flow - dt * 1.1)
	var v := drone.velocity
	var al := v.length()
	var p := drone.global_position
	_flips_(v)
	_vrilles(dt, p, al)
	_verticales(p, v)
	_frole(dt, al)
	_trous(dt, al)
	_derapage(dt, v, al)
	if drone.mode == Drone.ACRO:
		_acro(dt)
	elif absf(drone.boucle) > TAU * 0.94:
		ajoute("Looping avant" if drone.boucle < 0 else "Looping arrière", 300, "looping")
		drone.boucle = 0.0
	if al > 25.0:
		_vite += dt
		if _vite > 1.6:
			_vite = -3.0
			ajoute("Vitesse folle", 200)
	else:
		_vite = maxf(0.0, _vite - dt) if _vite > 0 else minf(0.0, _vite + dt)

func _flips_(v: Vector3) -> void:
	if _flips > 0 and drone.fig_t < 0.0:
		var n := clampi(_flips, 1, 4)
		var pts: float = [0, 120, 340, 700, 1200][n]
		var nom: String = NOMBRES[n] + (FLIPS[_flip_nom] as String)
		if drone.pres.min < 0.75:
			nom += " à ras"
			pts *= 1.7
		if v.y < -7.0:
			nom += " en piqué"
			pts *= 1.5
		if v.length() > 20.0:
			nom += " à fond"
			pts *= 1.4
		_flips = 0
		ajoute(nom.substr(0, 1).to_upper() + nom.substr(1), pts, "flip_" + _flip_nom)

func _vrilles(dt: float, p: Vector3, al: float) -> void:
	var d := wrapf(drone.cap - _cap_prec, -PI, PI)
	_cap_prec = drone.cap
	if absf(d) > 0.004 and signf(d) == signf(_yaw) or _yaw == 0.0:
		_yaw += d
		_yaw_t = 0.0
	else:
		_yaw_t += dt
		if _yaw_t > 0.18:
			_yaw = d; _yaw_pas = 0; _yaw_debut = p; _yaw_ray = 0.0; _yaw_t = 0.0
	_yaw_ray = maxf(_yaw_ray, p.distance_to(_yaw_debut))
	var t := int(absf(_yaw) / TAU)
	if t > _yaw_pas:
		_yaw_pas = t
		if _yaw_ray > 4.5 and al > 6.0:
			ajoute("Orbite" if t == 1 else "Orbite x%d" % t, 180 + 90 * t, "orbite")
		elif al > 4.0:
			ajoute("Vrille %d" % (360 * t), 110 + 90 * t, "vrille")
		else:
			ajoute("Toupie %d" % (360 * t), 40, "toupie")

func _verticales(p: Vector3, v: Vector3) -> void:
	if v.y < -4.0:
		if not _pique:
			_pique = true
			_y_haut = p.y
	elif _pique:
		_pique = false
		var h := _y_haut - p.y
		if h > 24.0:
			ajoute("Piqué de la mort %d m" % int(h), 420 + h * 9.0, "pique")
		elif h > 9.0:
			ajoute("Piqué %d m" % int(h), 90 + h * 10.0, "pique")
		if h > 9.0 and drone.pres.b < 1.0:
			ajoute("Ressource au ras du sol", 260, "ressource")
	if v.y > 4.0:
		if not _monte:
			_monte = true
			_y_bas = p.y
	elif _monte:
		_monte = false
		var h := p.y - _y_bas
		if h > 9.0:
			ajoute("Chandelle %d m" % int(h), 90 + h * 9.0, "chandelle")

func _frole(dt: float, al: float) -> void:
	var pr := drone.pres
	var nom := ""
	if al > 8.0:
		if pr.b < 0.60:
			nom = "Rase-mottes"
		elif pr.h < 0.60:
			nom = "Lèche-plafond"
		elif minf(pr.g, pr.d) < 0.60:
			nom = "Frôlement"
	if nom != "" and (nom == _rase_nom or _rase <= 0.0):
		_rase_nom = nom
		_rase += dt
		if _rase > 0.30:
			_rase_pts += dt * (70.0 + al * 7.0)
			if points > 0:
				reste = maxf(reste, 1.6)
			drone.energie = minf(100.0, drone.energie + 10.0 * dt)
			continue_.emit(nom, int(_rase_pts))
	elif _rase > 0.0:
		if _rase > 0.38 and _rase_pts > 25.0:
			ajoute(_rase_nom + (" infini" if _rase > 2.5 else (" long" if _rase > 1.2 else "")), _rase_pts + 35.0, _rase_nom)
		_rase = 0.0
		_rase_pts = 0.0
		_rase_nom = ""

func _trous(dt: float, al: float) -> void:
	_delai_trou -= dt
	var pr := drone.pres
	var l: float = pr.g + pr.d
	var h: float = pr.h + pr.b
	var serre := l < 1.75 and h < 3.1 or (l < 3.0 and h < 1.5)
	if serre and al > 5.0:
		if _etroit <= 0.0:
			_large = l * h
		_etroit += dt
		_large = minf(_large, l * h)
	elif _etroit > 0.0:
		# un passage : court, avec de l'espace avant et après
		if _etroit < 0.45 and _delai_trou <= 0.0:
			_delai_trou = 0.35
			if _large < 1.7:
				ajoute("Chas d'aiguille", 320, "aiguille")
			elif _large < 3.0:
				ajoute("Passage serré", 170, "serre")
			else:
				ajoute("Passage", 80, "passage")
		elif _etroit >= 0.7 and al > 7.0:
			ajoute("Boyau", 150 + _etroit * 80.0, "boyau")
		_etroit = 0.0

func _derapage(dt: float, v: Vector3, al: float) -> void:
	var a := drone.avant()
	var plan := Vector3(v.x, 0, v.z)
	var ang := Vector3(a.x, 0, a.z).angle_to(plan) if plan.length() > 7.0 else 0.0
	if drone.glisse and ang > 0.55 and al > 7.0:
		_glisse += dt
		if _glisse > 0.3:
			continue_.emit("Dérapage", int(_glisse * 160.0))
			if points > 0:
				reste = maxf(reste, 1.4)
	elif _glisse > 0.0:
		if _glisse > 0.45:
			ajoute("Dérapage" + (" interminable" if _glisse > 1.8 else ""), 60 + _glisse * 170.0, "derapage")
		_glisse = 0.0

func _acro(dt: float) -> void:
	var d := _att_prec.inverse() * drone.attitude
	_att_prec = drone.attitude
	var w := d.get_axis() * d.get_angle() if d.get_angle() > 1e-5 else Vector3.ZERO
	_tang_acro = _tang_acro + w.x if signf(w.x) == signf(_tang_acro) or absf(w.x) < 0.004 else w.x
	_roul_acro = _roul_acro + w.z if signf(w.z) == signf(_roul_acro) or absf(w.z) < 0.004 else w.z
	if absf(_tang_acro) > TAU * 0.94:
		ajoute("Looping avant" if _tang_acro < 0 else "Looping arrière", 260, "looping")
		_tang_acro = 0.0
	if absf(_roul_acro) > TAU * 0.94:
		ajoute("Tonneau", 200, "tonneau")
		_roul_acro = 0.0
	if Basis(drone.attitude).y.y < -0.35:
		_envers += dt
		if _envers > 0.7:
			_envers = -1.2
			ajoute("Sur le dos", 240, "dos")
	elif _envers > 0:
		_envers = 0.0
	else:
		_envers = minf(0.0, _envers + dt)
