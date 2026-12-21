## État global de la partie. Séparé de l'affichage pour accueillir le coop plus tard.
extends Node

signal changed
## Événements de quête : "step", "mission_done", "side_offer", "side_done", "chapter_done"
signal quest_event(kind: String, data: Dictionary)

const Campaign = preload("res://scripts/campaign.gd")

enum Mode { EXPEDITION, COLONIE, CAMPAGNE }

const SAVE_PATHS := {Mode.COLONIE: "user://colonie.json", Mode.CAMPAGNE: "user://campagne.json"}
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
var story_mode := false  # true = difficulté douce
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
var city_fresh := false  # nouvelle partie dans Grisaille
var stats := {"kills": 0}
var camp := {}
var fox_glow := 1.0  # la lueur de Braise, le renard
var jobs := {}  # nom du colon -> métier
var weapons := {"fusil": 1}  # arme -> niveau
var weapon := "fusil"

## Armes de l'établi. interval = secondes entre deux tirs, dmg = dégâts, life = portée en secondes.
const WEAPONS := {
	"braiseuse": {"name": "La Braiseuse", "desc": "Un fusil qui boit les braises. Il grandit avec toi.", "interval": 0.28, "dmg": 1.2, "pierce": 0, "speed": 1150.0, "spread": 20.0, "life": 2.0, "cost": {}, "story": true},
	"fusil": {"name": "Fusil de fortune", "desc": "Fiable. Rien de plus.", "interval": 0.32, "dmg": 1.0, "pierce": 0, "speed": 1100.0, "spread": 22.0, "life": 2.0, "cost": {}},
	"arbalete": {"name": "Arbalète de rail", "desc": "Lente. Chaque carreau traverse trois Calcinés.", "interval": 0.6, "dmg": 3.0, "pierce": 2, "speed": 1400.0, "spread": 30.0, "life": 2.0, "cost": {"ferraille": 15, "bois": 12}},
	"clous": {"name": "Fusil à clous", "desc": "Une pluie de clous. Faibles, mais innombrables.", "interval": 0.11, "dmg": 0.5, "pierce": 0, "speed": 1200.0, "spread": 14.0, "life": 2.0, "cost": {"ferraille": 28, "braise": 3}},
	"flammes": {"name": "Lance-flammes", "desc": "Courte portée. Brûle tout ce qui est devant.", "interval": 0.05, "dmg": 0.35, "pierce": 99, "speed": 700.0, "spread": 9.0, "life": 0.42, "cost": {"ferraille": 22, "braise": 10}},
}


func weapon_upgrade_cost(id: String) -> Dictionary:
	var l: int = weapons.get(id, 1)
	if id == "braiseuse":
		return {"braise": 4 + 3 * l}
	return {"ferraille": 10 * l, "braise": 2 * l}


## Ce que la Braiseuse gagne à chaque niveau : elle évolue, elle ne fait pas que grossir.
const BRAISEUSE_LEVELS := {
	2: "Deuxième canon : +1 tir.",
	3: "Balles incendiaires : les Calcinés brûlent.",
	4: "Cœur de braise : les tirs traversent.",
	5: "Éruption : chaque 12e tir explose.",
}


func braiseuse_level() -> int:
	return weapons.get("braiseuse", 0) if weapon == "braiseuse" else 0

const JOBS := {
	"repos": {"label": "au repos", "give": {}},
	"bucheron": {"label": "bûcheron (+2 bois)", "give": {"bois": 2}},
	"ferrailleur": {"label": "ferrailleur (+2 ferraille)", "give": {"ferraille": 2}},
	"cueilleur": {"label": "cueilleur (+2 vivres)", "give": {"vivres": 2}},
	"guetteur": {"label": "guetteur (tourelles +20 %)", "give": {}},
}
const JOB_ORDER := ["repos", "bucheron", "ferrailleur", "cueilleur", "guetteur"]


func cycle_job(who: String) -> void:
	var cur: String = jobs.get(who, "repos")
	jobs[who] = JOB_ORDER[(JOB_ORDER.find(cur) + 1) % JOB_ORDER.size()]
	changed.emit()


func guards() -> int:
	var n := 0
	for c in colonists:
		if jobs.get(c, "repos") == "guetteur":
			n += 1
	return n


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
	res = {"ferraille": 10, "bois": 10, "braise": 4, "vivres": 6}
	jobs = {}
	fox_glow = 1.0
	weapons = {"fusil": 1}
	weapon = "fusil"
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
	camp = {"chapter": 0, "mission": 0, "step": 0, "progress": {}, "side_id": "", "side_step": 0, "side_progress": {}, "sides_done": [], "chapter_done": false}
	if m == Mode.CAMPAGNE:
		res = {"ferraille": 4, "bois": 0, "braise": 0, "vivres": 5}
		turrets = [0, 0, 0]
		colonists = ["Maëlle", "Vieux Tobin", "Basile", "Nour"]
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
	var inc := {"ferraille": 3 * collectors, "bois": 2 * collectors, "vivres": 0}
	for c in colonists:
		var give: Dictionary = JOBS[jobs.get(c, "repos")].give
		for k in give:
			inc[k] = inc.get(k, 0) + give[k]
	return inc


## Chaque colon mange un vivre. Renvoie les colons partis faute de nourriture.
func feed_colony() -> Array:
	var need := colonists.size()
	var have: int = res.get("vivres", 0)
	res["vivres"] = maxi(0, have - need)
	var left: Array = []
	var missing := need - have
	while missing >= 2 and colonists.size() > 1:
		var who: String = colonists.pop_back()
		jobs.erase(who)
		left.append(who)
		missing -= 2
	changed.emit()
	return left


func has_save(m: int = Mode.COLONIE) -> bool:
	return FileAccess.file_exists(SAVE_PATHS.get(m, ""))


func save() -> void:
	if not SAVE_PATHS.has(mode):
		return
	var d := {
		"night": night, "res": res, "foyer_level": foyer_level, "foyer_hp": foyer_hp,
		"turrets": turrets, "palisades": palisades, "collectors": collectors,
		"colonists": colonists, "moss": moss, "relics": relics, "radio_chapter": radio_chapter,
		"echoes_found": echoes_found, "world_seed": world_seed, "flags": flags, "stats": stats, "camp": camp, "jobs": jobs, "weapons": weapons, "weapon": weapon,
	}
	var f := FileAccess.open(SAVE_PATHS[mode], FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))


func load_save(m: int = Mode.COLONIE) -> bool:
	if not has_save(m):
		return false
	var f := FileAccess.open(SAVE_PATHS[m], FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return false
	mode = m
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
	camp = d.get("camp", {})
	jobs = d.get("jobs", {})
	weapons = {}
	var ws: Dictionary = d.get("weapons", {"fusil": 1})
	for k in ws:
		weapons[k] = int(ws[k])
	weapon = d.get("weapon", "fusil")
	if not res.has("vivres"):
		res["vivres"] = 5
	for k in ["chapter", "mission", "step", "side_step"]:
		if camp.has(k):
			camp[k] = int(camp[k])
	changed.emit()
	return true


# ---------------------------------------------------------------- quêtes

func is_campaign() -> bool:
	return mode == Mode.CAMPAGNE


## Appelé par le jeu quand il se passe quelque chose : "deposit", "build", "reach", "escort", "night".
func quest_notify(event: String, data: Dictionary = {}) -> void:
	if not is_campaign() or camp.get("chapter_done", false):
		return
	if _check(Campaign.step(), event, data, camp.progress):
		_advance_main()
	if _check(Campaign.side_step(), event, data, camp.side_progress):
		_advance_side()


func _check(st: Dictionary, event: String, data: Dictionary, progress: Dictionary) -> bool:
	if st.is_empty():
		return false
	match st.type:
		"bring":
			if event != "deposit":
				return false
			for k in data:
				progress[k] = progress.get(k, 0) + data[k]
			for k in st.res:
				if progress.get(k, 0) < st.res[k]:
					return false
			return true
		"build":
			return event == "build" and data.get("what", "") == st.what
		"reach":
			return event == "reach" and data.get("poi", "") == st.poi
		"escort":
			return event == "escort" and data.get("who", "") == st.who
		"night", "boss":
			return event == "night"
	return false


func _advance_main() -> void:
	var done_step := Campaign.step()
	if done_step.has("give_weapon"):
		weapons[done_step.give_weapon] = 1
		weapon = done_step.give_weapon
	camp.step += 1
	camp.progress = {}
	var m := Campaign.mission()
	if camp.step >= m.steps.size():
		quest_event.emit("mission_done", {"title": m.title})
		camp.mission += 1
		camp.step = 0
		if Campaign.mission().is_empty():
			camp.chapter_done = true
			quest_event.emit("chapter_done", {})
			save()
			return
	quest_event.emit("step", Campaign.step())
	save()


func _advance_side() -> void:
	camp.side_step += 1
	camp.side_progress = {}
	var q := Campaign.side()
	if camp.side_step >= q.steps.size():
		var rw: Dictionary = q.get("reward", {})
		if rw.has("relic") and not has_relic(rw.relic):
			relics.append(rw.relic)
		if rw.has("foyer"):
			foyer_level += int(rw.foyer)
			foyer_hp = foyer_max()
		camp.sides_done.append(q.id)
		camp.side_id = ""
		quest_event.emit("side_done", {"title": q.title, "say": rw.get("say", [])})
	else:
		quest_event.emit("side_step", Campaign.side_step())
	save()


func delete_save(m: int = Mode.COLONIE) -> void:
	if has_save(m):
		DirAccess.remove_absolute(SAVE_PATHS[m])


func _ints(a: Array) -> Array:
	var out: Array = []
	for v in a:
		out.append(int(v))
	return out
