class_name Progres
## Ce qui reste d'un vol à l'autre : expérience, niveaux, récompenses et contrats. Rien n'est obligatoire, rien n'expire.

## Une récompense par niveau à partir du 2 : genre et rang.
const LEDS := [["Origine", Color(0, 0, 0)], ["Citron", Color(0.85, 1.0, 0.15)], ["Lagon", Color(0.1, 0.65, 1.0)], ["Braise", Color(1.0, 0.28, 0.06)], ["Rose néon", Color(1.0, 0.18, 0.62)],
	["Lune", Color(0.85, 0.92, 1.0)], ["Violet", Color(0.55, 0.22, 1.0)], ["Or", Color(1.0, 0.72, 0.15)], ["Rubis", Color(1.0, 0.04, 0.12)]]
const PEINTURES := [["Origine", Color(0, 0, 0)], ["Craie", Color(0.72, 0.71, 0.66)], ["Rouille", Color(0.45, 0.15, 0.05)], ["Sapin", Color(0.04, 0.17, 0.10)], ["Pétrole", Color(0.02, 0.14, 0.20)],
	["Minium", Color(0.62, 0.07, 0.03)], ["Moutarde", Color(0.60, 0.38, 0.04)], ["Baleine", Color(0.12, 0.26, 0.50)]]
const IMAGES := ["Normale", "Argentique", "Super 8", "Cassette", "Nuit verte", "Thermique", "Grand écran", "Néon"]
const ORDRE := ["led", "image", "peinture", "led", "image", "peinture", "led", "image", "peinture", "led", "image", "peinture", "led", "image", "peinture", "led", "image", "peinture", "led", "image", "peinture", "led"]
const GRADES := [[1, "Curieux"], [4, "Fouineur"], [8, "Monte-en-l'air"], [12, "Passe-muraille"], [17, "Ombre"], [23, "Fantôme"], [30, "Angle mort"]]

const MODELES := [
	{"cle": "flips", "n": 15, "texte": "Réussir %d flips ou tonneaux"}, {"cle": "looping", "n": 6, "texte": "Enchaîner %d loopings"},
	{"cle": "pique", "n": 5, "texte": "Réussir %d piqués"}, {"cle": "chandelle", "n": 5, "texte": "Réussir %d chandelles"},
	{"cle": "frole", "n": 8, "texte": "Frôler %d murs, sols ou plafonds"}, {"cle": "trou", "n": 6, "texte": "Passer %d ouvertures serrées"},
	{"cle": "vitre", "n": 5, "texte": "Briser %d vitres"}, {"cle": "passages", "n": 4, "texte": "Franchir %d passages secrets"},
	{"cle": "porte", "n": 40, "texte": "Passer %d portes en course"}, {"cle": "km", "n": 4, "texte": "Voler %d km, où tu veux"},
	{"cle": "derapage", "n": 6, "texte": "Réussir %d dérapages"}, {"cle": "defi", "n": 5, "texte": "Réussir %d défis en session"}]

static func seuil(n: int) -> int:      # expérience totale pour atteindre le niveau n
	return int(120.0 * pow(n - 1, 1.5))

static func niveau(xp := -1) -> int:
	var x: int = xp if xp >= 0 else Carnet.d.xp
	var n := 1
	while x >= seuil(n + 1):
		n += 1
	return n

static func grade(n: int) -> String:
	var r := ""
	for g in GRADES:
		if n >= g[0]:
			r = g[1]
	return r

## Combien de couleurs, de peintures ou d'images sont ouvertes à ce niveau.
static func ouverts(genre: String, n := -1) -> int:
	n = n if n > 0 else niveau()
	return 1 + ORDRE.slice(0, maxi(0, n - 1)).count(genre)

static func nom_recompense(n: int) -> String:
	if n < 2 or n - 2 >= ORDRE.size():
		return ""
	var g: String = ORDRE[n - 2]
	var i := ouverts(g, n) - 1
	return {"led": "Diodes « %s »" % (LEDS[mini(i, LEDS.size() - 1)][0]), "peinture": "Peinture « %s »" % (PEINTURES[mini(i, PEINTURES.size() - 1)][0]), "image": "Image « %s »" % IMAGES[mini(i, IMAGES.size() - 1)]}[g]

static func habille(s: Dictionary) -> Dictionary:
	var r := s.duplicate()
	if int(Carnet.d.led) > 0:
		r.led = LEDS[Carnet.d.led][1]
	if int(Carnet.d.peinture) > 0:
		r.teinte = PEINTURES[Carnet.d.peinture][1]
	return r

# ------------------------------------------------------------ contrats
static func contrats() -> Array:
	var l: Array = Carnet.d.contrats
	while l.size() < 3:
		var pris := l.map(func(c): return c.cle)
		pris.append(Carnet.d.vu.get("contrat", ""))
		var m: Dictionary = MODELES.filter(func(q): return not (q.cle in pris)).pick_random()
		var f := 1.0 + minf(2.0, int(Carnet.d.contrats_faits) * 0.06)
		var n := int(ceilf(m.n * f * [0.7, 1.0, 1.4].pick_random()))
		l.append({"cle": m.cle, "n": n, "fait": 0.0, "xp": int(roundf(120.0 * f * n / (m.n * f) / 10.0) * 10.0)})
	return l

static func texte(c: Dictionary) -> String:
	for m in MODELES:
		if m.cle == c.cle:
			return m.texte % c.n
	return ""

static func _compte(cle: String, b: Dictionary, metres: float) -> float:
	var t := func(l: Array) -> float:
		var s := 0.0
		for k in l:
			s += b.get(k, 0)
		return s
	match cle:
		"flips": return t.call(["flip_avant", "flip_arriere", "flip_droite", "flip_gauche", "tonneau"])
		"frole": return t.call(["Rase-mottes", "Lèche-plafond", "Frôlement"])
		"trou": return t.call(["aiguille", "serre", "passage", "boyau"])
		"km": return metres / 1000.0
		"passages":
			var s := 0.0
			for k in b:
				if k.begins_with("passage_"):
					s += b[k]
			return s
	return b.get(cle, 0)

## Fin de vol, quelle qu'elle soit. Rend ce qui a été gagné.
static func depose(bilan: Dictionary, metres: float, bonus := 0) -> Dictionary:
	var av: int = Carnet.d.xp
	var fig := 0
	for k in bilan:
		if Figures.NOMS.has(k):
			fig += bilan[k]
	var gain := int(fig * 2 + metres / 25.0) + bonus
	var faits := []
	for c in contrats().duplicate():
		c.fait = minf(c.n, c.fait + _compte(c.cle, bilan, metres))
		if c.fait >= c.n - 0.001:
			faits.append(c)
			gain += c.xp
			Carnet.d.contrats.erase(c)
			Carnet.d.contrats_faits += 1
			Carnet.d.vu["contrat"] = c.cle
	contrats()
	Carnet.d.xp = av + gain
	Carnet.d.metres += metres
	return {"gain": gain, "avant": niveau(av), "apres": niveau(), "contrats": faits}
