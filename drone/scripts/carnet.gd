class_name Carnet
## Sauvegarde locale : scores, temps, étoiles, réglages.

static var d := {}
static var muet := false   # essais : ne rien écrire
const ETOILES := {"luciole": 0, "frelon": 5, "moustique": 12, "iris": 0}
const F := "user://anglemort.save"

static func charge() -> void:
	d = {"scores": {}, "temps": {}, "fantomes": {}, "etoiles": {}, "passages": {}, "echos": {}, "totaux": {}, "traque": {}, "drone": "luciole", "led": 0, "peinture": 0, "image": 0, "vu": {},
		"xp": 0, "metres": 0.0, "contrats": [], "contrats_faits": 0, "lieux": {}, "piste": 0,
		"reglages": {"mode": 0, "sens": 1.0, "inverse": false, "vue": 0, "qualite": 1, "musique": 0.8, "sons": 0.9, "vibre": true, "roulis": true, "gaucher": false}}
	if muet or not FileAccess.file_exists(F):
		return
	var f := FileAccess.open(F, FileAccess.READ)
	var v = f.get_var()
	if v is Dictionary:
		for k in v:
			if k == "reglages":
				for r in v[k]:
					d.reglages[r] = v[k][r]
			else:
				d[k] = v[k]

static func sauve() -> void:
	if muet:
		return
	var f := FileAccess.open(F + ".tmp", FileAccess.WRITE)
	f.store_var(d)
	f.close()
	DirAccess.rename_absolute(F + ".tmp", F)

static func r(cle: String) -> Variant:
	return d.reglages[cle]

static func liste(groupe: String, carte: String) -> Array:
	if not d[groupe].has(carte):
		d[groupe][carte] = []
	return d[groupe][carte]

static func etoiles_carte(carte: String) -> int:
	var n: int = liste("etoiles", carte).size()
	for i in 3:
		n += medaille(carte, i)
	return n

static func etoiles() -> int:
	var n := 0
	for c in Donnees.CARTES:
		n += etoiles_carte(c)
	return n

## 0 rien, 1 argent, 2 or, 3 diamant.
static func medaille(carte: String, i: int) -> int:
	var t: float = d.temps.get("%s_%d" % [carte, i], 0.0)
	if t <= 0.0:
		return 0
	var o := Donnees.or_de(carte, i)
	return 3 if t <= o * 0.8 else (2 if t <= o else 1)

static func drone_ouvert(nom: String) -> bool:
	return int(d.piste) >= Chapitres.L.size() if nom == "iris" else etoiles() >= ETOILES[nom]
