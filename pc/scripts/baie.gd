class_name Baie
## Les quartiers, les bornes de recharge et les lieux nommés.

## id : nom, centre x z, rayon éclairé, relais d'Argos (x, z), peinture cachée
const QUARTIERS := {
	"fete": {"nom": "Lunapark", "c": Vector2(-1010, -60), "r": 330.0, "relais": Vector2(-1180, 60), "eclats": 120},
	"port": {"nom": "Le port", "c": Vector2(60, 1250), "r": 330.0, "relais": Vector2(150, 1010), "eclats": 140},
	"centre": {"nom": "Le centre-ville", "c": Vector2(120, 330), "r": 780.0, "relais": Vector2(420, 380), "eclats": 160},
	"cite": {"nom": "Les Hautes-Voiles", "c": Vector2(-560, -1060), "r": 300.0, "relais": Vector2(-330, -1130), "eclats": 140},
	"valnoir": {"nom": "Val-Noir", "c": Vector2(1760, 770), "r": 330.0, "relais": Vector2(1520, 520), "eclats": 200},
	"sanatorium": {"nom": "Les Hauts-Sapins", "c": Vector2(-620, -1700), "r": 260.0, "relais": Vector2(-500, -1580), "eclats": 180},
	"mirage": {"nom": "Le Mirage", "c": Vector2(1080, -520), "r": 260.0, "relais": Vector2(1000, -400), "eclats": 180},
	"barrage": {"nom": "Le barrage de Lorn", "c": Vector2(1995, -1960), "r": 330.0, "relais": Vector2(2080, -1840), "eclats": 200},
	"observatoire": {"nom": "L'observatoire", "c": Vector2(820, -2540), "r": 200.0, "relais": Vector2(900, -2470), "eclats": 200},
	"aerodrome": {"nom": "L'aérodrome", "c": Vector2(-1950, -1000), "r": 520.0, "relais": Vector2(-1750, -930), "eclats": 160},
	"pont": {"nom": "Le pont des Adieux", "c": Vector2(990, 1590), "r": 380.0, "relais": Vector2(1330, 1560), "eclats": 160},
	"combe": {"nom": "La Combe", "c": Vector2(2300, 1720), "r": 260.0, "relais": Vector2(2420, 1660), "eclats": 140},
	"forges": {"nom": "Les Forges", "c": Vector2(430, 1000), "r": 280.0, "relais": Vector2(300, 900), "eclats": 160},
	"stade": {"nom": "Le stade", "c": Vector2(-1190, -560), "r": 200.0, "relais": Vector2(-1330, -470), "eclats": 160},
	"phare": {"nom": "Le phare de la Sourde", "c": Vector2(-1720, 1230), "r": 180.0, "relais": Vector2(-1686, 1250), "eclats": 200},
}

## bornes : place, quartier qui la verrouille ("" : libre)
const BORNES_FIXES := {
	"barriere": {"nom": "La barrière", "p": Vector2(2862, 108), "q": ""},
	"carriere": {"nom": "La caravane d'Odette", "p": Vector2(2440, -735), "q": ""},
	"rive": {"nom": "Rive est", "p": Vector2(1470, 40), "q": ""},
	"valnoir": {"nom": "Val-Noir", "p": Vector2(1600, 905), "q": "valnoir"},
	"mirage": {"nom": "Le Mirage", "p": Vector2(1010, -440), "q": "mirage"},
	"gare": {"nom": "La gare", "p": Vector2(765, 330), "q": ""},
	"centre": {"nom": "Place de la Halle", "p": Vector2(100, 262), "q": "centre"},
	"digue": {"nom": "La digue", "p": Vector2(-330, 250), "q": ""},
	"faubourg": {"nom": "Le faubourg", "p": Vector2(-330, -640), "q": ""},
	"fete": {"nom": "Lunapark", "p": Vector2(-975, 22), "q": "fete"},
	"camping": {"nom": "Les Pins", "p": Vector2(-1560, -214), "q": ""},
	"port": {"nom": "Le port", "p": Vector2(132, 1150), "q": "port"},
	"forges": {"nom": "Les Forges", "p": Vector2(420, 1060), "q": "forges"},
	"pont": {"nom": "Le pont des Adieux", "p": Vector2(1300, 1600), "q": "pont"},
	"cite": {"nom": "Les Hautes-Voiles", "p": Vector2(-470, -1075), "q": "cite"},
	"sanatorium": {"nom": "Les Hauts-Sapins", "p": Vector2(-600, -1615), "q": "sanatorium"},
	"stade": {"nom": "Le stade", "p": Vector2(-1190, -472), "q": "stade"},
	"aerodrome": {"nom": "L'aérodrome", "p": Vector2(-2010, -1025), "q": "aerodrome"},
	"saintloup": {"nom": "Saint-Loup", "p": Vector2(-1700, -1840), "q": ""},
	"crete": {"nom": "La crête aux éoliennes", "p": Vector2(-2060, -2180), "q": ""},
	"observatoire": {"nom": "L'observatoire", "p": Vector2(850, -2500), "q": "observatoire"},
	"col": {"nom": "Le col", "p": Vector2(1090, -1650), "q": ""},
	"barrage": {"nom": "Le barrage", "p": Vector2(2110, -1880), "q": "barrage"},
	"combe": {"nom": "La Combe", "p": Vector2(2270, 1755), "q": "combe"},
	"ferme": {"nom": "La ferme Aubin", "p": Vector2(2010, 2235), "q": ""},
	"est": {"nom": "La route de l'est", "p": Vector2(2640, 560), "q": ""},
	"chantier": {"nom": "Le chantier naval", "p": Vector2(585, 1760), "q": ""},
	"phare": {"nom": "Le phare de la Sourde", "p": Vector2(-1738, 1262), "q": "phare"},
	"viaduc": {"nom": "Le viaduc", "p": Vector2(350, -1310), "q": ""},
}

## Les terrains de vol, dessinés par tools/monde/monde.py : nom, centre, rayon, jeu, points.
## Corrèze, au nord : ses hameaux et ses bornes, relevés par tools/monde/correze.py.
static var CORREZE: Dictionary = _correze()

static var ZONES := _zones()
static var BORNES := _bornes()
static var peuple: Peuple

static func _zones() -> Dictionary:
	var o := {}
	var l: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/zones.json"))
	for k in l:
		var z: Dictionary = l[k]
		z.c = Vector2(z.c[0], z.c[1])
		var p := PackedVector3Array()
		for v in z.pts:
			p.append(Vector3(v[0], v[1], v[2]))
		z.pts = p
		o[k] = z
	return o

static func _correze() -> Dictionary:
	if not FileAccess.file_exists("res://assets/monde/correze.json"):
		return {"lieux": [], "bornes": []}
	return JSON.parse_string(FileAccess.get_file_as_string("res://assets/monde/correze.json"))

static func _bornes() -> Dictionary:
	var o := BORNES_FIXES.duplicate()
	var n := 0
	for b in CORREZE.bornes:
		o["cz_%d" % n] = {"nom": b[0], "p": Vector2(b[1], b[2]), "q": ""}
		n += 1
	for k in ZONES:
		if ZONES[k].has("borne"):
			o["z_" + k] = {"nom": ZONES[k].nom, "p": Vector2(ZONES[k].borne[0], ZONES[k].borne[1]), "q": ""}
	return o

## Le terrain de vol survolé, ou "".
static func zone(p: Vector3) -> String:
	var q := ""
	var m := 1.0
	for k in ZONES:
		var d: float = Vector2(p.x, p.z).distance_to(ZONES[k].c) / ZONES[k].r
		if d < m:
			m = d
			q = k
	return q

static func sol(x: float, z: float, h := 0.0) -> Vector3:
	return Vector3(x, maxf(Relief.hauteur(x, z), 0.0) + h, z)

static func v2(p: Vector2, h := 0.0) -> Vector3:
	return sol(p.x, p.y, h)

## Un point dans le repère d'un module posé : les lieux restent justes si la carte bouge.
static func dans(module: String, i: int, x: float, y: float, z: float) -> Vector3:
	var l: Array = peuple.poses.get(module, [])
	if i >= l.size():
		push_error("lieu inconnu : %s %d" % [module, i])
		return Vector3(0, 100, 0)
	return l[i] * Vector3(x, y, z)

static func grand(nom: String, x: float, y: float, z: float) -> Vector3:
	return Lieux.GRANDS[nom] + Vector3(x, y, z)

static func quartier(p: Vector3) -> String:
	var q := ""
	var m := 1e9
	for k in QUARTIERS:
		var d: float = Vector2(p.x, p.z).distance_to(QUARTIERS[k].c) / QUARTIERS[k].r
		if d < 1.0 and d < m:
			m = d
			q = k
	return q

static func nom_lieu(p: Vector3) -> String:
	if p.z < -Relief.DEMI - 150.0:
		var nom := "Corrèze"
		var m := 420.0
		for l in CORREZE.lieux:
			var d := Vector2(p.x - l[1], p.z - l[2]).length()
			if d < m:
				m = d
				nom = l[0]
		return nom if nom == "Corrèze" or nom.begins_with("Corrèze") else nom + ", Corrèze"
	var q := quartier(p)
	if q != "":
		return QUARTIERS[q].nom
	q = zone(p)
	if q != "":
		return ZONES[q].nom
	if p.x > 2650 and absf(p.z - 90) < 500:
		return "La barrière"
	if Vector2(p.x - 2480, p.z + 760).length() < 220:
		return "La carrière"
	if Vector2(p.x + 1640, p.z + 260).length() < 200:
		return "Camping des Pins"
	if Vector2(p.x + 1720, p.z + 1890).length() < 240:
		return "Saint-Loup"
	if Vector2(p.x - 2050, p.z - 2250).length() < 260:
		return "La ferme Aubin"
	if Vector2(p.x - 560, p.z - 1800).length() < 180:
		return "Le chantier naval"
	if Vector2(p.x - 800, p.z - 250).length() < 190:
		return "La gare"
	var r := Vector2(p.x + 900, p.z - 900).length()
	if r > 860 and r < 1780 and p.x > -900 and p.z < 900:
		return "La ville haute" if r > 1450 else "Sainte-Aube"
	if Relief.hauteur(p.x, p.z) < 0.0:
		return "La mer" if p.x < 700 or p.z > 1900 else "La Lorne"
	if p.y > 260:
		return "Les hauteurs"
	return "La baie"
