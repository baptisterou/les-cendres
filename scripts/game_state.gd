## État global de la partie. Séparé de l'affichage pour accueillir le coop plus tard.
extends Node

signal changed

enum Mode { EXPEDITION, COLONIE }

const SAVE_PATH := "user://colonie.json"
const EXPEDITION_NIGHTS := 7

const RELICS := {
	"salve": {"name": "Salve", "desc": "Ton arme tire une balle de plus."},
	"cadence": {"name": "Gâchette folle", "desc": "Cadence de tir +30 %."},
	"perce": {"name": "Clou de rail", "desc": "Tes tirs traversent un Calciné."},
	"chaleur": {"name": "Manteau de laine", "desc": "Le froid te gagne deux fois moins vite."},
	"glaneur": {"name": "Grand sac", "desc": "Sac +10 places, récolte plus rapide."},
	"rempart": {"name": "Pierres chaudes", "desc": "Foyer +40 points de vie."},
	"mecano": {"name": "Clé de mécano", "desc": "Les tourelles tirent 40 % plus vite."},
	"aimant": {"name": "Souffle-braise", "desc": "Les Calcinés lâchent deux fois plus de braises."},
	"givre": {"name": "Sel gris", "desc": "Les Calcinés avancent 15 % moins vite."},
	"portes": {"name": "Œil de verre", "desc": "Les portes de braise valent +1 de plus."},
}

const COLONIST_NAMES := ["Maëlle", "Joss", "Vieux Tobin", "Sacha", "Ilyès", "Nour", "Basile", "Ondine", "Kerrian", "Lou", "Anouk", "Pétra"]

var mode := Mode.EXPEDITION
var story_mode := true  # difficulté douce
var night := 1
var res := {"ferraille": 10, "bois": 10, "braise": 4}
var foyer_level := 1
var foyer_hp := 100.0
var turrets := [1, 0, 0]
var palisades := [0, 0, 0]
var collectors := 0
var colonists: Array = ["Maëlle", "Joss", "Vieux Tobin"]
var moss := 0.0
var relics: Array = []
var radio_chapter := 0
var echoes_found: Array = []
var world_seed := 0
var flags := {}
var autoplay := false
var stats := {"kills": 0}


func _ready() -> void:
	autoplay = "--autoplay" in OS.get_cmdline_user_args()


func foyer_max() -> float:
	return 100.0 + 25.0 * (foyer_level - 1) + (40.0 if has_relic("rempart") else 0.0)


func light_radius() -> float:
	return 300.0 + 70.0 * (foyer_level - 1)


func has_relic(id: String) -> bool:
	return id in relics


func can_pay(cost: Dictionary) -> bool:
	for k in cost:
		if res.get(k, 0) < cost[k]:
			return false
	return true


func pay(cost: Dictionary) -> bool:
	if not can_pay(cost):
		return false
	for k in cost:
		res[k] -= cost[k]
	changed.emit()
	return true


func add_res(kind: String, n: int) -> void:
	res[kind] = res.get(kind, 0) + n
	changed.emit()


func turret_cost(lane: int) -> Dictionary:
	var l: int = turrets[lane]
	return {"ferraille": 8 + 6 * l, "bois": 3 + 3 * l}


func palisade_cost(lane: int) -> Dictionary:
	var l: int = palisades[lane]
	return {"bois": 8 + 6 * l}


func feed_cost() -> Dictionary:
	return {"braise": 4 + 2 * foyer_level, "bois": 4}


func collector_cost() -> Dictionary:
	return {"ferraille": 14 + 8 * collectors}


func new_game(m: int) -> void:
	mode = m
	night = 1
	res = {"ferraille": 10, "bois": 10, "braise": 4}
	foyer_level = 1
	turrets = [1, 0, 0]
	palisades = [0, 0, 0]
	collectors = 0
	colonists = ["Maëlle", "Joss", "Vieux Tobin"]
	moss = 0.0
	relics = []
	radio_chapter = 0
	echoes_found = []
	flags = {}
	stats = {"kills": 0}
	world_seed = randi()
	foyer_hp = foyer_max()
	changed.emit()


func random_colonist() -> String:
	if colonists.is_empty():
		return "Une voix"
	return colonists[randi() % colonists.size()]


func new_colonist_name() -> String:
	for n in COLONIST_NAMES:
		if not n in colonists:
			return n
	return "Inconnu"


func dawn_income() -> Dictionary:
	return {"ferraille": 3 * collectors, "bois": 2 * collectors}


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save() -> void:
	if mode != Mode.COLONIE:
		return
	var d := {
		"night": night, "res": res, "foyer_level": foyer_level, "foyer_hp": foyer_hp,
		"turrets": turrets, "palisades": palisades, "collectors": collectors,
		"colonists": colonists, "moss": moss, "relics": relics, "radio_chapter": radio_chapter,
		"echoes_found": echoes_found, "world_seed": world_seed, "flags": flags, "stats": stats,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func load_save() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return false
	mode = Mode.COLONIE
	night = int(d.get("night", 1))
	res = {}
	for k in d.get("res", {}):
		res[k] = int(d["res"][k])
	foyer_level = int(d.get("foyer_level", 1))
	foyer_hp = float(d.get("foyer_hp", 100.0))
	turrets = _ints(d.get("turrets", [1, 0, 0]))
	palisades = _ints(d.get("palisades", [0, 0, 0]))
	collectors = int(d.get("collectors", 0))
	colonists = d.get("colonists", [])
	moss = float(d.get("moss", 0.0))
	relics = d.get("relics", [])
	radio_chapter = int(d.get("radio_chapter", 0))
	echoes_found = d.get("echoes_found", [])
	world_seed = int(d.get("world_seed", 0))
	flags = d.get("flags", {})
	stats = d.get("stats", {"kills": 0})
	changed.emit()
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)


func _ints(a: Array) -> Array:
	var out: Array = []
	for v in a:
		out.append(int(v))
	return out
