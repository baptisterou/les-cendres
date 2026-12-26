class_name Donnees
## Cartes, courses, objectifs, passages et échos. Les points de passage sont reliés par tools/chemins.gd.

const CARTES := ["sanatorium", "centrale", "mirage"]

const C := {
	"sanatorium": {
		"titre": "LES HAUTS-SAPINS", "sous": "Sanatorium · matin", "musique": "sanatorium", "ambiance": "amb_foret", "accent": Color(1.0, 0.72, 0.36),
		"depart": Vector3(0, 3.2, 62), "cap": 0.0,
		"courses": [
			{"nom": "Visite du matin", "or": 37.0, "points": [[0, 3.2, 62], [0, 2.6, 9], [0, 9.8, 2], [0, 14.4, 5], [16, 14.2, 0], [38, 14.2, 0], [52, 14.5, 1.5], [52, 27.5, 1.5], [34, 28.5, 2], [9, 28.5, -3], [11.6, 26.5, -4.6], [12, 26.4, -7.2], [12, 14.0, -7.2], [12, 9.7, -7.2], [12, 9.6, -4], [6, 9.8, 0], [0, 12, -12], [0, 5, -26], [0, 3, -50]]},
			{"nom": "Le souffle de la chaudière", "or": 46.0, "points": [[0, 3.2, 62], [0, 2.6, 9], [0, 1.6, 0.3], [0, -2.0, 0.3], [20, -2.4, 0], [30, -2.4, -4], [30, -2.4, -44], [30, -2.4, -48.4], [34, 5.0, -55], [34, 10, -60], [28, 18, -60], [44, 20, -54], [62, 48, -58], [62, 30, -58], [62, 3, -58], [57, 2.2, -58], [52, 3, -40], [0, 5, -18], [-44, 2.6, -31], [-44, 6, -50], [-44, 9, -70]]},
			{"nom": "Évasion : le toit s'effondre", "or": 52.0, "evasion": true, "points": [[-79, 10.4, 30], [-79, 10.2, 18], [-79, 3, 18], [-79, 3, 6], [-79, 3, 40], [-79, 2.4, 50], [-60, 3, 30], [-14, 11, 14], [-20, 10.2, 5], [-20, 9.8, 0], [-52, 9.8, 0], [-52, 5.6, 5.4], [-45, 5.6, 0], [-14, 5.6, 0], [0, 6, 0], [16, 5.6, 0], [46, 5.6, 0], [52, 9, 1.5], [53, 15, 14], [86, 3.5, 40], [87, 3, 20], [87, 3, -14]]},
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
			{"id": "s1", "type": "score", "v": 25000}, {"id": "s2", "type": "score", "v": 90000}, {"id": "s3", "type": "score", "v": 300000},
			{"id": "c1", "type": "combo", "v": 20000}, {"id": "p1", "type": "passages", "v": 4}, {"id": "v1", "type": "vitres", "v": 8},
			{"id": "f1", "type": "figure", "cle": "pique", "v": 3, "texte": "Réussir 3 piqués"}, {"id": "e1", "type": "echos", "v": 5},
		],
	},
	"centrale": {
		"titre": "VAL-NOIR", "sous": "Centrale thermique · fin de journée", "musique": "centrale", "ambiance": "amb_usine", "accent": Color(1.0, 0.45, 0.22),
		"depart": Vector3(-12, 4, 52), "cap": 0.0,
		"courses": [
			{"nom": "Pleine puissance", "or": 41.0, "points": [[-12, 4, 60], [-12, 3, 19], [-12, 3, 12], [0, 4, 2], [0, 12, 0], [8, 10.8, 0], [21, 10.4, 0], [38, 15, 0], [60, 17, 8], [74, 16, 0], [40, 24, -10], [-30, 26, 8], [-70, 18, 6], [-72, 12, 0], [-90, 11, 0], [-104, 10.5, 3], [-110, 14, 24], [-60, 22, 40], [0, 34, 34], [36, 38, 12], [36, 24, 6], [0, 14, -8], [0, 11, -19]]},
			{"nom": "Le grand conduit", "or": 50.0, "points": [[-154, 3, -20], [-154, 3, -36], [-154, 8, -40], [-146, 8.6, -39], [-100, 23.6, -39], [-64, 35, -39], [-56, 36, -39], [-20, 38, -52], [0, 44, -46], [0, 50, -38], [0, 36, -38], [0, 14, -38], [0, 5, -38], [0, 4, -58], [0, 4, -92], [0, 14, -100], [0, 60, -100], [0, 122, -100]]},
			{"nom": "Évasion : montée en pression", "or": 52.0, "evasion": true, "points": [[-92, 12, -4], [-76, 12, -2], [-72, 14, 12], [-40, 12, 12], [-30, 4, 13], [-30, -4.6, 14], [20, -4.6, 14], [80, -4.6, 14], [140, -4.6, 14], [148, -3.6, 14], [149, 6, 14], [146, 30, 22], [150, 60, 14], [150, 94, 14], [150, 98, -30], [150, 90, -84], [150, 50, -84], [146, 14, -84], [128, 3, -80], [108, 4, -84], [92, 6, -60]]},
		],
		"passages": [
			{"nom": "Le Stator", "a": [11, 10.8, 0], "b": [20.5, 10.8, 0], "r": 2.3, "t": 3.0, "pts": 1100},
			{"nom": "La Grande Cheminée", "a": [0, 12, -100], "b": [0, 116, -100], "r": 6.5, "t": 14.0, "pts": 2600},
			{"nom": "Le Foyer", "a": [0, 12, -38], "b": [0, 39, -38], "r": 7.5, "t": 8.0, "pts": 1700},
			{"nom": "La Galerie noyée", "a": [-20, -5, 14], "b": [130, -5, 14], "r": 2.4, "t": 14.0, "pts": 1800},
			{"nom": "La Tour qui respire", "a": [150, 84, 14], "b": [150, 12, 14], "r": 19.0, "t": 9.0, "pts": 1400},
			{"nom": "La Brèche", "a": [150, 48, -84], "b": [127, 48, -92], "r": 9.0, "t": 5.0, "pts": 1300},
			{"nom": "Le Charbon", "a": [-140, 10, -39], "b": [-70, 32, -39], "r": 2.8, "t": 8.0, "pts": 1200},
			{"nom": "Salle de contrôle", "a": [-90, 11.5, 0], "b": [-77, 12.2, 0], "r": 3.0, "t": 3.0, "pts": 700},
			{"nom": "L'Aiguille", "a": [-39, 20, 0], "b": [-39, 28, 0], "r": 1.6, "t": 2.5, "pts": 900},
		],
		"echos": [
			{"p": [-96, 9.6, -6], "texte": "« Douze voyants rouges, un seul bouton qui marche encore. Je l'ai laissé tranquille. »"},
			{"p": [0, 11.2, -38], "texte": "« Ici, il faisait mille degrés. Aujourd'hui des oiseaux y dorment. »"},
			{"p": [60, -5.0, 14], "texte": "« J'ai suivi les câbles. Tout ce courant partait vers la ville. Vers le Mirage. »"},
			{"p": [150, 3.5, 22], "texte": "« Chante. Vas-y, chante. L'écho met neuf secondes à mourir. »"},
			{"p": [0, 119.5, -100], "texte": "« Cent dix-huit mètres. Personne ne m'a jamais rejointe ici. Sauf toi. »"},
		],
		"objectifs": [
			{"id": "s1", "type": "score", "v": 40000}, {"id": "s2", "type": "score", "v": 140000}, {"id": "s3", "type": "score", "v": 500000},
			{"id": "c1", "type": "combo", "v": 35000}, {"id": "p1", "type": "passages", "v": 5}, {"id": "v1", "type": "vitres", "v": 8},
			{"id": "f1", "type": "figure", "cle": "chandelle", "v": 4, "texte": "Réussir 4 chandelles"}, {"id": "e1", "type": "echos", "v": 5},
		],
	},
	"mirage": {
		"titre": "LE MIRAGE", "sous": "Centre commercial et métro · nuit", "musique": "mirage", "ambiance": "amb_pluie", "accent": Color(0.95, 0.30, 0.75),
		"depart": Vector3(0, 4, 66), "cap": 0.0,
		"courses": [
			{"nom": "Lèche-vitrines", "or": 32.0, "points": [[0, 4, 66], [0, 3, 30], [0, 4, 16], [20, 4, 0], [40, 8, 0], [50, 8.5, 0], [40, 15, 0], [0, 16, 0], [-40, 15, 0], [-54, 8.6, 0], [-64, 9, 0], [-80, 13, 6], [-94, 15, -6], [-80, 12, -14], [-66, 9, 0], [-48, 3, 0], [-20, 3, 0], [0, 3, -16], [0, 4, -40]]},
			{"nom": "Dernier métro", "or": 32.0, "points": [[0, 4, 66], [0, 3, 30], [0, 6, 2], [0, -3, 0], [0, -10, 0], [0, -18, 0], [14, -20.5, 0], [44, -20.5, 0], [60, -20.8, 0], [100, -20.8, 0], [130, -20.8, 0], [130, -12, 0], [130, 4, 0], [118, 10, -10], [98, 14, -26], [88, 30, -26], [88, 44, -26], [88, 56, -26]]},
			{"nom": "Évasion : l'eau monte", "or": 42.0, "evasion": true, "points": [[-130, -20.6, 0], [-100, -20.8, 0], [-60, -20.8, 0], [-30, -20.5, 0], [0, -19, 0], [0, -10, 0], [8, -8, 8], [40, -7.5, 18], [54, -7.5, 0], [54, -3, -10], [40, -2.5, -18], [0, -2.5, -18], [-50, -2.5, -10], [-54, -2, 14], [-54, 4, 14], [-40, 4, 6], [-20, 9, 0], [0, 15, 0], [0, 21, 0], [30, 24, 0], [70, 26, -20], [88, 34, -26]]},
		],
		"passages": [
			{"nom": "Le Grand Puits", "a": [0, 2, 0], "b": [0, -17, 0], "r": 4.5, "t": 5.0, "pts": 1500},
			{"nom": "La Rame fantôme", "a": [22, -20.6, 4.6], "b": [-14, -20.6, 4.6], "r": 1.5, "t": 7.0, "pts": 1500},
			{"nom": "Souffle d'air", "a": [130, -18, 0], "b": [130, 3, 0], "r": 3.0, "t": 5.0, "pts": 1100},
			{"nom": "Séance de minuit", "a": [-70, 9.5, 0], "b": [-97, 13, 0], "r": 7.0, "t": 5.0, "pts": 800},
			{"nom": "La Verrière", "a": [0, 16, 0], "b": [0, 22, 0], "r": 9.0, "t": 2.5, "pts": 700},
			{"nom": "La Cage d'acier", "a": [88, 12, -26], "b": [88, 50, -26], "r": 3.0, "t": 10.0, "pts": 1600},
			{"nom": "La Flèche", "a": [70, 56, -26], "b": [36, 56, -26], "r": 1.3, "t": 5.0, "pts": 1500},
			{"nom": "Niveau -2", "a": [-40, -7.5, 18], "b": [40, -7.5, 18], "r": 5.0, "t": 9.0, "pts": 900},
			{"nom": "Tunnel ouest", "a": [-60, -20.8, 0], "b": [-125, -20.8, 0], "r": 2.8, "t": 7.0, "pts": 900},
		],
		"echos": [
			{"p": [0, 1.4, 6], "texte": "« Ils ont coupé le courant un mardi. Les néons, eux, n'ont jamais voulu s'éteindre. »"},
			{"p": [-94, 13.5, 0], "texte": "« Rangée M, siège 12. Je regarde l'écran vide. C'est le meilleur film du monde. »"},
			{"p": [-128, -20.4, 0], "texte": "« Écoute. La rame passe encore, certaines nuits. Enfin, je crois. »"},
			{"p": [4, -20.4, 4.6], "texte": "« Terminus. Tout le monde descend. Moi, je remonte. »"},
			{"p": [88, 54.2, -26], "texte": "« Voilà. Toute la ville. Si tu m'entends, éteins ta lampe et regarde. Je suis juste en face. »"},
		],
		"objectifs": [
			{"id": "s1", "type": "score", "v": 50000}, {"id": "s2", "type": "score", "v": 180000}, {"id": "s3", "type": "score", "v": 700000},
			{"id": "c1", "type": "combo", "v": 45000}, {"id": "p1", "type": "passages", "v": 5}, {"id": "v1", "type": "vitres", "v": 15},
			{"id": "f1", "type": "figure", "cle": "aiguille", "v": 6, "texte": "Passer 6 trous d'aiguille"}, {"id": "e1", "type": "echos", "v": 5},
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
			r.append({"nom": c.nom, "evasion": c.evasion, "or": float(C[carte].courses[r.size()].or), "chemin": ch, "portes": po})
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
