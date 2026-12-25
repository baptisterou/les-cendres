class_name Niveau
extends RefCounted
## La montagne : chaque pièce est un polygone jouable (plan z = 0) et un habillage 3D.
## Matières : 0 roche, 1 bois, 2 métal, 3 glace, 4 caoutchouc, 5 neige.

const DEPART := Vector2(0.0, 0.5)
const LUNE := Vector2(1.9, 118.0)   # centre du creux du croissant


func arrive(x: float, y: float) -> bool:
	return but.has_point(Vector2(x, y))

const ZONES := [
	{"y": -99.0, "nom": "La plage sans mer"},
	{"y": 10.8, "nom": "L'épave du Goéland"},
	{"y": 23.5, "nom": "Le port suspendu"},
	{"y": 36.2, "nom": "Le grenier des objets perdus"},
	{"y": 52.0, "nom": "Le phare éteint"},
	{"y": 68.5, "nom": "Les glaces"},
	{"y": 87.0, "nom": "Le ciel"},
	{"y": 104.5, "nom": "La Lune"},
]

## Les niveaux, tous ouverts. Le premier est bâti ici, les autres dans scripts/mondes/.
## temps : secondes pour l'argent, l'or et le diamant (finir donne le bronze).
const MONDES := [
	{"id": "montagne", "nom": "La montagne sans mer", "quete": "Rendre la mer", "plan": "", "temps": [400.0, 280.0, 210.0], "teinte": "d98a72"},
	{"id": "recif", "nom": "Le Grand Récif", "quete": "Retrouver son chant", "plan": "res://scripts/mondes/recif.gd", "temps": [210.0, 125.0, 80.0], "teinte": "1c7fa8"},
	{"id": "foret", "nom": "La forêt des champignons", "quete": "Retrouver son souffle", "plan": "res://scripts/mondes/foret.gd", "temps": [190.0, 110.0, 70.0], "teinte": "2f7a70"},
	{"id": "ville", "nom": "La ville-horloge", "quete": "Retrouver son heure", "plan": "res://scripts/mondes/ville.gd", "temps": [240.0, 140.0, 90.0], "teinte": "5a4480"},
	{"id": "volcan", "nom": "Le volcan qui ronfle", "quete": "Retrouver son feu", "plan": "res://scripts/mondes/volcan.gd", "temps": [200.0, 120.0, 75.0], "teinte": "7a2c34"},
]

var monde := 0
var depart := DEPART
var but := Rect2(-1.1, 113.5, 6.0, 4.0)   # se poser ici termine le niveau
var zones: Array = ZONES
var piste := -1                           # musique imposée, sinon selon l'altitude
# réglages du bond, lus par Elan
var pesanteur := 1.0
var lune := true                          # la pesanteur faiblit en approchant de la Lune
var vbond := 13.0
var vchute := 21.0
var aide_bas := 0.32
var aide_haut := 0.07
var aide_y := Vector2(14, 90)
var lave := {}                            # {"y": départ, "v": m/s, "ecart": distance maximale sous Bernard}
var courants: Array = []                  # {x0, y0, x1, y1, ux, uy, force, periode, phase}
var pieces: Array = []
var bulles: Array = []       
var oursins: Array = []
var balises: Array = []
var _dy := 0.0


func _init(monde_ := 0) -> void:
	monde = monde_
	if monde > 0:
		piste = 2 + monde
		load(MONDES[monde].plan).new().batir(self)
		return
	# parois invisibles du monde
	_p("", 0, [28, 34, 29, 34, 29, 146, 28, 146])
	_p("", 0, [-17, 60, -16, 60, -16, 146, -17, 146])
	_plage()
	_epave()
	_port()
	_grenier()
	_phare()
	_glaces()
	_dy = -2.2
	_ciel()
	_lune()
	_dy = 0.0
	_elan()


func _p(skin: String, mat: int, pts: Array, opts := {}) -> Dictionary:
	var a := PackedVector2Array()
	for i in range(0, pts.size(), 2):
		a.append(Vector2(pts[i], pts[i + 1] + _dy))
	return _add(skin, mat, a, opts)


func _add(skin: String, mat: int, a: PackedVector2Array, opts := {}) -> Dictionary:
	# sens trigonométrique, y vers le haut
	var aire := 0.0
	for i in a.size():
		var b := a[(i + 1) % a.size()]
		aire += a[i].x * b.y - b.x * a[i].y
	if aire < 0.0:
		a.reverse()
	var d := {"skin": skin, "mat": mat, "pts": a}
	d.merge(opts)
	if skin == "glace":
		var mats := {}
		for i in a.size():
			var e := (a[(i + 1) % a.size()] - a[i]).normalized()
			if -e.x > 0.8:
				mats[i] = 5
		d.mats = mats
	pieces.append(d)
	return d


func _boite(skin: String, mat: int, cx: float, cy: float, l: float, h: float, rot := 0.0, opts := {}) -> Dictionary:
	cy += _dy
	var a := PackedVector2Array()
	for c in [Vector2(-l, -h), Vector2(l, -h), Vector2(l, h), Vector2(-l, h)]:
		a.append(Vector2(cx, cy) + (c * 0.5).rotated(deg_to_rad(rot)))
	opts.centre = Vector2(cx, cy)
	opts.taille = Vector2(l, h)
	opts.rot = rot
	return _add(skin, mat, a, opts)


func _rond(skin: String, mat: int, cx: float, cy: float, r: float, opts := {}) -> Dictionary:
	cy += _dy
	var a := PackedVector2Array()
	for i in 18:
		a.append(Vector2(cx, cy) + Vector2(r, 0).rotated(TAU * i / 18.0))
	opts.centre = Vector2(cx, cy)
	opts.rayon = r
	return _add(skin, mat, a, opts)


func _plage() -> void:
	_p("sable", 0, [-16, -3, 31, -3, 31, 0.3, 24, 0, 6, 0, 2, -0.05, -4, 0, -8, 0.15, -13, 0.5, -16, 1.2])
	_p("roche", 0, [3.6, -0.3, 4.0, 0.55, 4.9, 0.8, 6.0, 0.6, 6.6, -0.3])
	_p("roche", 0, [8.2, -0.3, 8.4, 1.0, 9.0, 1.55, 11.3, 1.7, 12.2, 0.9, 12.5, -0.3])
	_p("barque", 1, [14.0, -0.2, 14.2, 1.0, 15.0, 1.5, 20.6, 3.3, 21.0, 3.2, 20.6, 1.6, 19.4, -0.2])
	_p("roche", 0, [21.5, -0.3, 21.7, 4.4, 22.2, 4.7, 24.2, 4.8, 24.6, 5.2, 24.8, 6.6, 25.2, 6.9, 28.0, 7.2,
		28.0, 34.0, 31, 34, 31, -0.3])
	_boite("ponton", 1, 19.4, 8.3, 7.4, 0.5)
	_boite("caisse", 1, 19.6, 8.95, 0.9, 0.8)
	_boite("caisse", 1, 16.4, 9.3, 1.6, 1.5)
	_boite("casier", 1, 16.5, 10.55, 1.2, 1.0, 4.0)


func _epave() -> void:
	_p("coque", 1, [13.0, 9.6, 13.6, 12.3, 13.2, 12.5, 6.0, 11.4, 2.0, 12.0, -1.2, 13.8, -2.6, 15.3, -3.2, 15.0,
		-2.4, 12.2, 0.6, 9.4, 4.0, 8.4, 10.0, 8.4])
	_boite("caisse", 1, 11.4, 12.7, 1.0, 1.0, 8.0)
	_p("cabine", 1, [6.8, 11.3, 6.6, 13.7, 6.3, 14.0, 10.0, 14.4, 9.9, 14.0, 10.1, 11.7])
	_rond("bouee", 4, 4.2, 12.1, 0.62)
	_boite("bois", 1, 0.9, 15.6, 2.0, 0.28, -14.0)
	# falaise de gauche et cheminée
	_p("roche", 0, [-16, -0.5, -13.5, 0.4, -12.6, 6.0, -11.6, 12.0, -9.6, 15.2, -8.6, 16.4, -6.2, 16.6, -5.9, 18.2,
		-5.5, 18.4, -5.6, 18.7, -6.1, 19.0, -6.2, 20.3, -5.6, 20.6, -5.7, 20.9, -6.2, 21.2, -6.5, 25.4, -7.6, 28.0, -8.2, 35.0, -20, 35, -20, -0.5])
	_p("roche", 0, [-3.7, 18.2, -3.3, 17.8, -1.8, 17.7, -0.4, 19.0, 0.2, 21.4, -0.4, 22.4, -3.4, 22.5, -3.8, 22.2,
		-3.6, 21.8, -3.4, 20.2, -4.0, 19.7, -3.8, 19.4, -3.4, 19.2])


func _port() -> void:
	_boite("conteneur", 2, 4.3, 22.5, 5.2, 2.3, 0.0, {"teinte": 0})
	_rond("bouee", 4, 8.9, 23.2, 0.8)
	_boite("conteneur", 2, 13.6, 23.4, 5.6, 2.4, 3.0, {"teinte": 1})
	_rond("pneu", 4, 12.0, 25.2, 0.7)
	_boite("conteneur", 2, 16.6, 26.6, 5.0, 2.3, -4.0, {"teinte": 2})
	_boite("caisse", 1, 18.1, 28.15, 1.1, 1.1, -4.0)
	# la grue : flèche ajourée
	_boite("treuil", 2, 19.6, 30.0, 1.2, 0.5)
	_p("fleche", 2, [17.5, 30.4, 17.6, 30.9, 3.9, 32.3, 3.7, 31.8])
	_boite("treuil", 2, 14.6, 31.65, 1.3, 1.0, -6.0)
	_boite("caisse", 1, 9.6, 32.2, 0.9, 0.9, -6.0)
	_boite("conteneur", 2, -0.4, 32.6, 3.8, 2.3, 3.0, {"teinte": 3})
	_boite("caisse", 1, -0.3, 34.2, 0.95, 0.95, 3.0)
	_p("roche", 0, [-20, 34.5, -8.4, 34.5, -6.0, 34.6, -3.2, 35.3, -2.6, 35.8, -2.9, 36.2, -7.6, 36.3, -7.8, 37.0, -7.6, 41.0, -8.4, 49.6, -20, 50])


func _grenier() -> void:
	_p("baignoire", 2, [-7.5, 37.7, -7.2, 36.6, -6.6, 36.2, -4.3, 36.2, -3.7, 36.6, -3.4, 37.7, -3.75, 37.7, -4.1, 37.0, -4.5, 36.7,
		-6.4, 36.7, -6.8, 37.0, -7.15, 37.7])
	_p("roche", 0, [1.0, 35.9, 2.2, 35.2, 6.4, 35.0, 11.2, 35.6, 11.4, 36.3, 3.6, 36.2, 1.2, 36.2])
	# armoire aux tiroirs ouverts
	_p("armoire", 1, [4.6, 36.2, 6.8, 36.2, 6.8, 40.3, 4.4, 40.3, 4.4, 40.0, 4.6, 39.9, 4.6, 39.2, 3.9, 39.2, 3.9, 38.85, 4.6, 38.8,
		4.6, 37.8, 3.7, 37.8, 3.7, 37.4, 4.6, 37.35])
	_p("piano", 1, [8.4, 36.2, 8.4, 39.0, 7.8, 39.2, 7.8, 39.7, 8.9, 39.8, 9.1, 41.4, 11.0, 41.4, 11.0, 36.2])
	_boite("matelas", 4, 13.7, 40.9, 3.2, 0.7, 3.0)
	_boite("ponton", 1, 13.7, 40.3, 3.6, 0.35, 3.0)
	_boite("livre", 1, 10.0, 43.5, 2.4, 0.6, -3.0, {"teinte": 0})
	_boite("livre", 1, 9.8, 44.1, 2.0, 0.6, 2.0, {"teinte": 1})
	_boite("livre", 1, 6.6, 45.4, 2.2, 0.6, 5.0, {"teinte": 2})
	_boite("livre", 1, 6.3, 46.0, 1.9, 0.6, -2.0, {"teinte": 3})
	var a := []
	for i in 9:
		var t := PI * (1.0 - i / 8.0)
		a.append_array([2.6 + cos(t) * 1.7, 46.7 + sin(t) * 1.1])
	a.append_array([4.0, 46.55, 1.2, 46.55])
	_p("parapluie", 4, a)
	_rond("horloge", 2, -1.8, 48.4, 1.0)
	_p("roche", 0, [-20, 49, -8.4, 49.2, -5.6, 49.5, -4.6, 50.4, -4.9, 50.9, -6.2, 51.2, -6.5, 53.4, -5.9, 53.7, -6.1, 54.1, -6.6, 54.4,
		-6.8, 56.2, -6.0, 56.6, -6.2, 57.0, -6.8, 57.3, -7.0, 59.3, -6.2, 59.7, -6.3, 60.1, -6.9, 60.4, -7.0, 62.0, -5.6, 62.3, -5.4, 62.8,
		-6.0, 63.1, -9.0, 63.3, -12.0, 66.0, -20, 66])


func _phare() -> void:
	_p("roche", 0, [-3.6, 51.8, -2.6, 50.6, 3.2, 50.2, 5.6, 51.6, 5.4, 52.6, 3.6, 53.0, -2.8, 52.9, -3.5, 52.5])
	_p("phare", 0, [-3.0, 52.9, 2.8, 52.9, 2.4, 63.9, -2.4, 63.9,
		-2.55, 61.6, -3.1, 61.5, -3.1, 61.2, -2.6, 61.1,
		-2.75, 58.2, -3.3, 58.1, -3.3, 57.8, -2.8, 57.7,
		-2.9, 55.4, -3.45, 55.3, -3.45, 55.0, -2.95, 54.9])
	_p("galerie", 2, [-3.4, 63.9, 3.4, 63.9, 3.5, 64.4, -3.5, 64.4])
	_boite("caisse", 1, -1.9, 64.85, 0.9, 0.9)
	_p("lanterne", 2, [-1.3, 64.4, 1.3, 64.4, 1.3, 66.3, 1.7, 66.4, 1.6, 66.7, 0.5, 67.8, 0.2, 68.3, -0.2, 68.3, -0.5, 67.8, -1.6, 66.7, -1.7, 66.4, -1.3, 66.3])


func _glaces() -> void:
	_p("glace", 3, [3.2, 67.0, 4.6, 65.6, 6.6, 65.9, 7.4, 67.6, 7.0, 68.3, 3.6, 68.1])
	_p("glace", 3, [8.8, 69.2, 9.8, 67.0, 12.0, 67.4, 12.4, 69.6, 12.0, 69.9, 9.2, 69.8])
	_p("glace", 3, [14.0, 70.6, 14.6, 68.6, 18.5, 68.0, 19.5, 80, 17.4, 79.6, 17.2, 75.6, 16.7, 75.4, 16.6, 72.0, 15.8, 71.4, 14.3, 71.3])
	_p("glace", 3, [11.2, 72.5, 12.2, 72.1, 13.6, 72.4, 14.0, 73.0, 13.8, 73.4, 11.5, 73.4])
	_p("glace", 3, [13.4, 74.8, 14.3, 74.3, 15.3, 74.7, 15.3, 75.4, 13.6, 75.4])
	_p("glace", 3, [8.6, 76.5, 9.4, 75.4, 11.4, 75.8, 11.9, 76.7, 11.6, 77.2, 8.9, 77.1])
	_p("traineau", 1, [4.0, 78.4, 7.2, 78.7, 7.2, 79.1, 4.4, 79.2, 3.6, 79.9, 3.4, 79.6])
	_p("glace", 3, [-2.0, 79.9, -1.0, 78.6, 1.4, 78.8, 2.2, 80.3, 1.8, 80.9, -1.6, 80.8])
	_p("glace", 3, [-5.6, 82.2, -4.6, 80.3, -2.6, 80.8, -1.8, 82.3, -2.2, 82.8, -5.2, 82.8])
	_p("glace", 3, [-0.4, 84.0, 0.4, 82.7, 2.6, 83.1, 3.4, 84.2, 3.1, 84.7, -0.1, 84.6])
	_p("glace", 3, [4.8, 85.7, 5.6, 84.1, 8.4, 84.5, 9.4, 86.0, 9.0, 86.6, 5.0, 86.4])


func _ciel() -> void:
	_boite("nacelle", 1, 11.6, 90.2, 2.2, 0.9, 0.0, {"mobile": {"dx": 0.0, "dy": 0.9, "periode": 7.0, "phase": 0.0}, "teinte": 0})
	_p("nuage", 5, [13.6, 92.4, 14.4, 91.8, 16.6, 91.9, 17.3, 92.6, 16.8, 93.1, 14.0, 93.1])
	_rond("meduse", 4, 13.0, 94.9, 0.85, {"mobile": {"dx": 0.5, "dy": 0.3, "periode": 6.0, "phase": 0.3}})
	_p("nuage", 5, [8.0, 96.2, 8.8, 95.6, 10.8, 95.7, 11.4, 96.3, 11.0, 96.8, 8.4, 96.8])
	_boite("nacelle", 1, 5.2, 97.6, 2.2, 0.9, 0.0, {"mobile": {"dx": 1.0, "dy": 0.0, "periode": 8.0, "phase": 0.2}, "teinte": 1})
	_p("nuage", 5, [0.0, 99.2, 0.8, 98.6, 2.4, 98.7, 3.0, 99.3, 2.6, 99.8, 0.4, 99.8])
	_boite("cerfvolant", 1, -2.4, 101.4, 2.6, 0.35, 12.0, {"mobile": {"dx": 0.0, "dy": 0.6, "periode": 5.0, "phase": 0.0}})
	_p("nuage", 5, [-0.2, 103.4, 0.6, 102.9, 2.0, 103.0, 2.6, 103.5, 2.2, 104.0, 0.2, 104.0])
	_boite("nacelle", 1, 5.6, 104.8, 2.2, 0.9, 0.0, {"mobile": {"dx": 0.0, "dy": 0.8, "periode": 6.0, "phase": 0.5}, "teinte": 2})


func _lune() -> void:
	for r in [[8.8, 107.0, 0.9], [6.0, 109.4, 0.75], [8.6, 111.6, 0.7], [10.6, 114.0, 0.65], [9.0, 116.8, 0.6], [10.4, 119.4, 0.55]]:
		var a := []
		for i in 9:
			var t := TAU * i / 9.0
			var k: float = r[2] * (0.86 + 0.2 * absf(sin(i * 2.7 + r[0])))
			a.append_array([r[0] + cos(t) * k, r[1] + sin(t) * k])
		_p("lunaire", 0, a)
	# le croissant : bras extérieur et creux où finir
	var c := []
	var o := Vector2(2.6, 118.6)
	for i in 25:
		var t := deg_to_rad(150.0 + i * 235.0 / 24.0)
		c.append_array([o.x + cos(t) * 4.6, o.y + sin(t) * 4.6])
	var o2 := Vector2(1.9, 120.2)
	for i in 23:
		var t := deg_to_rad(360.0 - i * 178.0 / 22.0)
		c.append_array([o2.x + cos(t) * 3.7, o2.y + sin(t) * 3.7])
	_p("lune", 0, c)


# ---------- ce qui se touche ----------

func _bulle(x: float, y: float, dx := 0.0, dy := 0.0, periode := 6.0, phase := 0.0) -> void:
	bulles.append({"x": x, "y": y, "dx": dx, "dy": dy, "periode": periode, "phase": phase})


func _oursin(x: float, y: float, r := 0.42, dx := 0.0, dy := 0.0, periode := 6.0, phase := 0.0) -> void:
	oursins.append({"x": x, "y": y, "r": r, "dx": dx, "dy": dy, "periode": periode, "phase": phase})


func _elan() -> void:
	# grandes parois couvertes d'algues : on y glisse, le chemin passe ailleurs
	for p in pieces:
		if p.skin == "":
			p.mat = 7
		elif p.skin == "roche":
			var r := Rect2(p.pts[0], Vector2.ZERO)
			for q in p.pts:
				r = r.expand(q)
			if r.size.y > 9.0:
				var mats: Dictionary = p.get("mats", {})
				for i in p.pts.size():
					var e: Vector2 = (p.pts[(i + 1) % p.pts.size()] - p.pts[i]).normalized()
					if -e.x < 0.6:
						mats[i] = 6
				p.mats = mats
		elif p.skin == "nuage":
			# on se pose sur un nuage, on ne s'y pend pas
			var mats := {}
			for i in p.pts.size():
				if -(p.pts[(i + 1) % p.pts.size()] - p.pts[i]).normalized().x < 0.6:
					mats[i] = 3
			p.mats = mats
		elif p.skin == "phare":
			# peinture lisse : seules les corniches tiennent
			var mats := {}
			for i in p.pts.size():
				var e: Vector2 = (p.pts[(i + 1) % p.pts.size()] - p.pts[i]).normalized()
				if absf(e.y) > 0.6:
					mats[i] = 6
			p.mats = mats
	pieces[_indice("nacelle", 1)].mobile.dx = 2.0
	pieces[_indice("nacelle", 2)].mobile.dy = 1.5
	# la plage : tout est permis, rien ne pique
	_rond("bouee", 4, -7.4, 0.7, 0.75)
	_bulle(3.2, 3.6)
	_bulle(13.2, 4.6)
	_bulle(14.0, 7.6)
	_bulle(3.6, 18.2)
	# le port : premiers oursins, première bulle qui bouge
	_oursin(6.5, 23.95)
	_bulle(9.6, 28.0, 0.0, 1.2, 6.0)
	_oursin(14.7, 28.2)
	_oursin(12.2, 31.8)
	_oursin(6.6, 32.35)
	# le grenier
	_oursin(10.6, 44.7)
	_oursin(5.5, 46.6)
	_bulle(12.6, 38.0, 0.0, 0.8, 5.0)
	# la cheminée du phare
	_oursin(-4.9, 56.6, 0.42, 0.7, 0.0, 4.5)
	_oursin(-4.7, 60.6, 0.42, 0.7, 0.0, 4.0, 0.4)
	# les glaces : on choisit où se poser
	_oursin(6.7, 68.6)
	_oursin(9.4, 70.2)
	_oursin(13.6, 73.75)
	_oursin(10.2, 77.55, 0.38, 1.0, 0.0, 4.5)
	_oursin(-4.9, 83.15)
	_oursin(1.5, 85.0, 0.38, 1.2, 0.0, 4.5)
	_oursin(5.2, 86.8)
	_oursin(8.8, 86.9)
	# le ciel : tout bouge
	_oursin(16.6, 91.2)
	_oursin(8.7, 94.9, 0.38)
	_oursin(0.5, 97.95)
	_oursin(0.3, 102.15)
	# la Lune
	_oursin(7.4, 108.0, 0.42, 1.8, 0.0, 4.0)
	_oursin(7.2, 111.4, 0.38, 0.0, 1.3, 4.5)
	_oursin(9.6, 113.4, 0.38, 1.0, 0.0, 4.0)
	_oursin(6.4, 118.7)
	_oursin(10.5, 112.75)
	_oursin(5.1, 117.0)
	for b in [[22.2, 8.55], [12.7, 12.4], [-2.0, 22.5], [15.8, 27.85], [1.0, 33.85], [2.4, 36.2], [9.8, 41.4],
			[-5.4, 51.05], [-7.2, 63.2], [11.0, 69.85], [6.2, 79.05], [7.0, 86.5], [15.2, 90.9], [1.7, 97.6], [8.8, 105.75]]:
		balises.append(Vector2(b[0], b[1]))


func _courant(x0: float, y0: float, x1: float, y1: float, ux: float, uy: float, force: float, periode := 0.0, phase := 0.0) -> void:
	courants.append({"x0": x0, "y0": y0, "x1": x1, "y1": y1, "ux": ux, "uy": uy, "force": force, "periode": periode, "phase": phase})


## Mouvement d'une pièce : va-et-vient (dx, dy), ronde si (dx2, dy2) s'y ajoute en quart de tour.
static func bouge(dx: float, dy: float, periode: float, phase := 0.0, dx2 := 0.0, dy2 := 0.0) -> Dictionary:
	return {"mobile": {"dx": dx, "dy": dy, "dx2": dx2, "dy2": dy2, "periode": periode, "phase": phase}}


## Engrenage : il tourne sur lui-même et emporte Bernard (tour : radians par seconde).
func _rouage(x: float, y: float, r: float, tour: float) -> void:
	_rond("rouage", 2, x, y, r, {"mobile": {"dx": 0.0, "dy": 0.0, "periode": 1.0, "phase": 0.0, "tour": tour, "cx": x, "cy": y}})


## Prise qui cède sous Bernard, puis revient.
func _friable(skin: String, mat: int, x: float, y: float, l: float, h: float) -> void:
	_boite(skin, mat, x, y, l, h, 0.0, {"mobile": {"dx": 0.0, "dy": 0.0, "periode": 1.0, "phase": 0.0, "friable": true}})


func _bords(gauche: float, droite: float, haut: float) -> void:
	_p("", 7, [droite, -3, droite + 1, -3, droite + 1, haut, droite, haut])
	_p("", 7, [gauche - 1, -3, gauche, -3, gauche, haut, gauche - 1, haut])


func _lanternes(l: Array) -> void:
	for b in l:
		balises.append(Vector2(b[0], b[1]))


func _indice(skin: String, rang: int) -> int:
	for i in pieces.size():
		if pieces[i].skin == skin:
			if rang == 0:
				return i
			rang -= 1
	return -1
