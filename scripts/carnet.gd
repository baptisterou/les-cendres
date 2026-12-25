class_name Carnet
extends RefCounted
## Tout ce que le jeu retient, sur le téléphone seulement : réglages, meilleurs temps, course en pause, fantômes.

const FICHIER := "user://maree.json"
const GARDES := 5             # temps conservés par niveau
const MEDAILLES := ["", "Bronze", "Argent", "Or", "Diamant"]
const TEINTES := [Color(1, 1, 1, 0.16), Color("d08a58"), Color("cfd9e6"), Color("ffcb45"), Color("7fe6ff")]

var sens := 1.0
var musique := 0.8
var sons := 1.0
var pousser := false
var fantome := true
var fluide := false           # image allégée pour les téléphones qui peinent
var couleur := 0
var monde := 0
var astuces: Array = []
var mondes := {}              # id -> {temps: [[secondes, chutes, date]], passages: [...], fini: n}
var encours := {}             # course laissée en plan : {monde, temps, lanterne, chutes, passages}
var muet := false             # essais automatiques : rien n'est écrit


func charger() -> void:
	if muet or not FileAccess.file_exists(FICHIER):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	if not d is Dictionary:
		return
	for k in ["sens", "musique", "sons", "pousser", "fantome", "fluide", "astuces", "mondes", "encours"]:
		if d.has(k) and typeof(d[k]) == typeof(get(k)):
			set(k, d[k])
	couleur = clampi(int(d.get("couleur", 0)), 0, Bernard.COULEURS.size() - 1)
	monde = clampi(int(d.get("monde", 0)), 0, Niveau.MONDES.size() - 1)
	if int(d.get("version", 0)) < 3:
		# avant 0.8 : un seul niveau, on garde son meilleur temps
		couleur = 0
		astuces = []
		if int(d.get("version", 0)) == 2 and not d.get("ancre", false) and float(d.get("meilleur", 0.0)) > 0.0:
			fiche(0).temps = [[float(d.meilleur), 0, ""]]
			fiche(0).fini = 1


func ecrire() -> void:
	if muet:
		return
	var d := {"version": 3}
	for k in ["sens", "musique", "sons", "pousser", "fantome", "fluide", "couleur", "monde", "astuces", "mondes", "encours"]:
		d[k] = get(k)
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func fiche(i: int) -> Dictionary:
	var id: String = Niveau.MONDES[i].id
	if not mondes.has(id):
		mondes[id] = {"temps": [], "passages": [], "fini": 0}
	return mondes[id]


func meilleur(i: int) -> float:
	var l: Array = fiche(i).temps
	return float(l[0][0]) if l.size() > 0 else 0.0


## 0 rien, 1 bronze (terminé), 2 argent, 3 or, 4 diamant.
static func medaille_pour(i: int, t: float) -> int:
	if t <= 0.0:
		return 0
	var m := 1
	for s in Niveau.MONDES[i].temps:
		if t <= s:
			m += 1
	return m


func medaille(i: int) -> int:
	return medaille_pour(i, meilleur(i))


func combien(mini_: int) -> int:
	var n := 0
	for i in Niveau.MONDES.size():
		if medaille(i) >= mini_:
			n += 1
	return n


func couleur_ouverte(i: int) -> bool:
	var k: Dictionary = Bernard.COULEURS[i]
	return combien(k.rang) >= k.faut


## Range un temps. Rend sa place dans le tableau (0 = record), ou -1 s'il n'y entre pas.
func ajouter(i: int, t: float, chutes: int, passages: Array, trace: PackedVector2Array) -> int:
	var f := fiche(i)
	f.fini = int(f.fini) + 1
	var rang := 0
	for l in f.temps:
		if float(l[0]) <= t:
			rang += 1
	if rang == 0:
		f.passages = passages.duplicate()
		_garder_trace(i, trace)
	if rang >= GARDES:
		return -1
	f.temps.insert(rang, [t, chutes, Time.get_date_string_from_system()])
	f.temps = f.temps.slice(0, GARDES)
	return rang


func _garder_trace(i: int, trace: PackedVector2Array) -> void:
	if muet:
		return
	var f := FileAccess.open_compressed(_trace(i), FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f:
		f.store_var(trace)


func lire_trace(i: int) -> PackedVector2Array:
	if muet or not FileAccess.file_exists(_trace(i)):
		return PackedVector2Array()
	var f := FileAccess.open_compressed(_trace(i), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var v = f.get_var() if f else null
	return v if v is PackedVector2Array else PackedVector2Array()


func _trace(i: int) -> String:
	return "user://fantome_%s.bin" % Niveau.MONDES[i].id


static func ecrit(t: float) -> String:
	var c := int(floor(t * 100.0 + 0.0001))
	return "%d:%02d.%02d" % [c / 6000, (c / 100) % 60, c % 100]


static func ecart(d: float) -> String:
	return ("−" if d < 0.0 else "+") + ("%.2f" % absf(d))
