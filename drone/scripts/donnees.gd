class_name Donnees
## Cartes, courses, objectifs, passages et échos. Les points de passage sont reliés par tools/chemins.gd.

const CARTES := ["sanatorium", "centrale", "mirage"]

const C := {
	"sanatorium": {
		"titre": "LES HAUTS-SAPINS", "sous": "Sanatorium · matin", "musique": "sanatorium", "ambiance": "amb_foret", "accent": Color(1.0, 0.72, 0.36),
		"depart": Vector3(0, 3.2, 62), "cap": 0.0,
		"courses": [
			{"nom": "Visite du matin", "or": 60.0, "points": [[0, 3.2, 62], [0, 2.6, 9], [0, 9.8, 2], [0, 14.4, 5], [16, 14.2, 0], [38, 14.2, 0], [52, 14.5, 1.5], [52, 27.5, 1.5], [34, 28.5, 2], [9, 28.5, -3], [11.6, 26.5, -4.6], [12, 26.4, -7.2], [12, 14.0, -7.2], [12, 9.7, -7.2], [12, 9.6, -4], [6, 9.8, 0], [0, 12, -12], [0, 5, -26], [0, 3, -50]]},
			{"nom": "Le souffle de la chaudière", "or": 60.0, "points": [[0, 3.2, 62], [0, 2.6, 9], [0, 1.6, 0.3], [0, -2.0, 0.3], [20, -2.4, 0], [30, -2.4, -4], [30, -2.4, -44], [30, -2.4, -48.4], [34, 5.0, -55], [34, 10, -60], [28, 18, -60], [44, 20, -54], [62, 48, -58], [62, 30, -58], [62, 3, -58], [57, 2.2, -58], [52, 3, -40], [0, 5, -18], [-44, 2.6, -31], [-44, 6, -50], [-44, 9, -70]]},
			{"nom": "Évasion : le toit s'effondre", "or": 60.0, "evasion": true, "points": [[-79, 10.4, 30], [-79, 10.2, 18], [-79, 3, 18], [-79, 3, 6], [-79, 3, 40], [-79, 2.4, 50], [-60, 3, 30], [-14, 11, 14], [-20, 10.2, 5], [-20, 9.8, 0], [-52, 9.8, 0], [-52, 5.6, 5.4], [-45, 5.6, 0], [-14, 5.6, 0], [0, 6, 0], [16, 5.6, 0], [46, 5.6, 0], [52, 9, 1.5], [53, 15, 14], [86, 3.5, 40], [87, 3, 20], [87, 3, -14]]},
		],
		"passages": [
			{"nom": "Le Conduit", "a": [62, 6, -58], "b": [62, 40, -58], "r": 3.0, "t": 9.0, "pts": 1500},
			{"nom": "La Cage", "a": [12, 24.5, -7.2], "b": [12, 9.5, -7.2], "r": 1.9, "t": 6.0, "pts": 1500},
			{"nom": "Terminus", "a": [14.4, 1.6, 28.2], "b": [19.6, 1.6, 37.8], "r": 1.9, "t": 4.0, "pts": 900},
			{"nom": "L'Œil de la rosace", "a": [-44, 10, -31], "b": [-44, 10, -37], "r": 2.4, "t": 2.5, "pts": 1200},
			{"nom": "La Volée de cloches", "a": [-55.6, 3, -37.5], "b": [-55.6, 23, -37.5], "r": 3.2, "t": 9.0, "pts": 1400},
			{"nom": "Le Gouffre", "a": [52, 26, 1.5], "b": [52, 6, 1.5], "r": 4.0, "t": 5.0, "pts": 1100},
			{"nom": "Sous la terre", "a": [30, -2.4, -11], "b": [30, -2.4, -44], "r": 2.0, "t": 6.0, "pts": 900},
			{"nom": "Le Vitrail", "a": [0, 13, -5], "b": [0, 13, -13], "r": 3.8, "t": 2.5, "pts": 700},
			{"nom": "Lever de rideau", "a": [-79, 3.4, -2], "b": [-79, 3.4, 8], "r": 3.6, "t": 3.0, "pts": 700},
		],
		"echos": [
			{"p": [0, 1.2, 0.3], "texte": "« Test, un, deux. Ici Iris. Si tu entends ça, tu as déjà trouvé la porte. »"},
			{"p": [-79, 1.9, -2], "texte": "« Ils jouaient du théâtre pour oublier de tousser. J'ai laissé le rideau ouvert. »"},
			{"p": [87, 4.2, 28.5], "texte": "« L'eau garde la chaleur des gens. Pose ta main. Enfin… ton hélice. »"},
			{"p": [-55.6, 20.2, -39.6], "texte": "« D'ici on voit la fumée de la centrale. C'est là que je vais. Suis-moi. »"},
			{"p": [62, 2.0, -58], "texte": "« Regarde en haut. Tout en haut. C'est par là qu'on sort. »"},
		],
		"objectifs": [
			{"id": "s1", "type": "score", "v": 25000}, {"id": "s2", "type": "score", "v": 90000}, {"id": "s3", "type": "score", "v": 250000},
			{"id": "c1", "type": "combo", "v": 20000}, {"id": "p1", "type": "passages", "v": 4}, {"id": "v1", "type": "vitres", "v": 8},
			{"id": "f1", "type": "figure", "cle": "pique", "v": 3, "texte": "Réussir 3 piqués"}, {"id": "e1", "type": "echos", "v": 5},
		],
	},
}

static func or_de(carte: String, i: int) -> float:
	var p := parcours(carte)
	return p[i].or if i < p.size() else 60.0

static var _parcours := {}

## Chemins calculés : [{nom, evasion, or, chemin: PackedVector3Array, portes: [{p, d, t}]}]
static func parcours(carte: String) -> Array:
	if _parcours.has(carte):
		return _parcours[carte]
	var f := "res://assets/cartes/%s/parcours.json" % carte
	var r := []
	if FileAccess.file_exists(f):
		for c in JSON.parse_string(FileAccess.get_file_as_string(f)):
			var ch := PackedVector3Array()
			for p in c.chemin:
				ch.append(Vector3(p[0], p[1], p[2]))
			var po := []
			for q in c.portes:
				po.append({"p": Vector3(q[0], q[1], q[2]), "d": Vector3(q[3], q[4], q[5]), "t": float(q[6]), "i": int(q[7])})
			r.append({"nom": c.nom, "evasion": c.evasion, "or": float(c.or), "chemin": ch, "portes": po})
	_parcours[carte] = r
	return r

static func v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])

static func nombre(n: int) -> String:
	var s := str(absi(n))
	var r := ""
	while s.length() > 3:
		r = " " + s.right(3) + r
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + r

static func temps(t: float) -> String:
	return "%d:%02d.%02d" % [int(t) / 60, int(t) % 60, int(t * 100.0) % 100]

static func texte_objectif(o: Dictionary) -> String:
	match o.type:
		"score": return "Marquer %s points" % nombre(o.v)
		"combo": return "Un combo de %s points" % nombre(o.v)
		"passages": return "Franchir %d passages secrets" % o.v
		"vitres": return "Briser %d vitres" % o.v
		"echos": return "Retrouver les %d échos d'Iris" % o.v
	return o.texte
