class_name Etat
## Ce que le jeu retient : partie en cours, découvertes, réglages. Rien ici ne touche à l'affichage,
## pour qu'une partie à plusieurs puisse un jour partager les mêmes données.

const FICHIER := "user://partie_%d.json"
const REGLAGES := "user://reglages.json"

const VIDE := {
	"version": 1, "chapitre": 0, "etape": 0, "faits": {}, "eclats": 0, "bornes": ["barriere"], "borne": "barriere",
	"relais": [], "quartiers": [], "echos": [], "baleines": [], "peaux": ["carbone"], "peau": "carbone", "modeles": ["luciole"], "modele": "luciole",
	"ameliorations": {}, "sac": {"cellule": 1, "impulsion": 0, "blindage": 0}, "records": {}, "defis": [], "zones": [], "caisses": [], "vues": [],
	"heure": 17.6, "position": null, "temps": 0.0, "km": 0.0, "score": 0, "figures": 0, "arene": {"victoires": 0, "rang": 0}, "fin": "", "balade": false,
}
const DEFAUT := {
	"qualite": 2, "choisie": false, "fenetre": false, "vsync": true, "echelle": 1.0, "souris": 1.0, "inverse": false, "champ": 84.0, "roulis": 0.6, "poursuite": true, "acro": false,
	"musique": 0.8, "sons": 0.9, "voix": 0.9, "sous_titres": true, "images": false, "secousses": 1.0, "vibre": true,
	"cinema": true, "film": true, "reflets": true, "joystick": false, "j_roulis": 0, "j_tangage": 1, "j_lacet": 2, "j_gaz": 3, "j_inv_tangage": false, "j_inv_lacet": false, "j_inv_gaz": false,
}

static var d: Dictionary = VIDE.duplicate(true)
static var r: Dictionary = DEFAUT.duplicate(true)
static var place := 0
static var arene_seule := false      # arène ouverte depuis le titre : seule sa progression est gardée
static var essai := false            # pendant les essais, rien n'est écrit

static func charge_reglages() -> void:
	r = DEFAUT.duplicate(true)
	if FileAccess.file_exists(REGLAGES):
		var x: Variant = JSON.parse_string(FileAccess.get_file_as_string(REGLAGES))
		if x is Dictionary:
			for k in x:
				if DEFAUT.has(k):
					r[k] = x[k]

static func garde_reglages() -> void:
	if not essai:
		FileAccess.open(REGLAGES, FileAccess.WRITE).store_string(JSON.stringify(r, "\t"))

static func existe(n: int) -> bool:
	return FileAccess.file_exists(FICHIER % n)

static func lis(n: int) -> Dictionary:
	if existe(n):
		var x: Variant = JSON.parse_string(FileAccess.get_file_as_string(FICHIER % n))
		if x is Dictionary:
			var o := VIDE.duplicate(true)
			for k in x:
				o[k] = x[k]
			return o
	return {}

static func ouvre(n: int) -> bool:
	place = n
	arene_seule = false
	var x := lis(n)
	if x.is_empty():
		d = VIDE.duplicate(true)
		return false
	d = x
	return true

static func nouvelle(n: int) -> void:
	place = n
	arene_seule = false
	d = VIDE.duplicate(true)

static func garde() -> void:
	if essai:
		return
	if arene_seule:
		var h := lis(0)
		if h.is_empty():
			return
		h.arene = d.arene
		for k in d.peaux:
			if not k in h.peaux:
				h.peaux.append(k)
		_ecris(0, h)
		return
	_ecris(place, d)

static func _ecris(n: int, x: Dictionary) -> void:
	# écrit à côté puis remplace : une coupure de courant n'abîme pas la partie
	var f := FICHIER % n
	var g := FileAccess.open(f + ".tmp", FileAccess.WRITE)
	if g == null:
		return
	g.store_string(JSON.stringify(x))
	g.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(f + ".tmp"), ProjectSettings.globalize_path(f))

static func niveau(nom: String) -> int:
	return int(d.ameliorations.get(nom, 0))

static func peau() -> Dictionary:
	return Peaux.LISTE.get(d.peau, Peaux.LISTE.carbone)

static func a(liste: String, id: String) -> bool:
	return id in d[liste]

## Ajoute une fois ; rend vrai si c'est nouveau.
static func trouve(liste: String, id: String) -> bool:
	if id in d[liste]:
		return false
	d[liste].append(id)
	return true

static func fait(cle: String) -> bool:
	return d.faits.get(cle, false)

static func marque(cle: String) -> void:
	d.faits[cle] = true

static func record(cle: String, t: float, plus_petit := true) -> bool:
	var av: float = d.records.get(cle, -1.0)
	if av < 0.0 or (t < av) == plus_petit and t != av:
		d.records[cle] = t
		return true
	return false
