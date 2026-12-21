## L'aube : bilan éclair, un dilemme à deux boutons, et en Expédition un tirage de reliques.
extends Control

signal done(mods: Dictionary)

const Pal = preload("res://scripts/pal.gd")
const UI = preload("res://scripts/ui.gd")
const Story = preload("res://scripts/story.gd")
const Ash = preload("res://scripts/ash.gd")

var report := {}
var box: VBoxContainer
var mods := {}


func setup(r: Dictionary) -> void:
	report = r


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	size = get_viewport_rect().size
	get_viewport().size_changed.connect(func(): size = get_viewport_rect().size)
	var bg := ColorRect.new()
	bg.color = Color("1a1513")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var ash := Ash.new()
	ash.tint = Color(1, 0.85, 0.7, 0.35)
	add_child(ash)
	box = VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 50
	box.offset_right = -50
	box.offset_top = 120
	box.offset_bottom = -60
	box.add_theme_constant_override("separation", 22)
	add_child(box)
	_show_summary()


func _clear() -> void:
	for c in box.get_children():
		c.queue_free()


func _show_summary() -> void:
	_clear()
	box.add_child(UI.label("L'AUBE", 80, Pal.EMBER_HOT))
	box.add_child(UI.label("Nuit %d survécue." % GS.night, 34))
	var lines := "%d Calcinés tombés · +%d braises" % [report.get("kills", 0), report.get("braises", 0)]
	var inc := GS.dawn_income()
	var gained: Array = []
	for k in inc:
		if inc[k] > 0:
			GS.add_res(k, inc[k])
			gained.append("+%d %s" % [inc[k], k])
	if not gained.is_empty():
		lines += "\nLe travail de la colonie : " + ", ".join(gained)
	var eaters := GS.colonists.size()
	var gone := GS.feed_colony()
	lines += "\nLa colonie a mangé %d vivres (reste %d)." % [eaters, GS.res.vivres]
	box.add_child(UI.label(lines, 26, Color(Pal.BONE, 0.75)))
	# La colonie grandit si le feu a bien tenu.
	if gone.is_empty() and GS.foyer_hp / GS.foyer_max() > 0.5 and GS.night % 2 == 0:
		var n := GS.new_colonist_name()
		GS.colonists.append(n)
		box.add_child(UI.label("%s a vu ton feu et rejoint la colonie." % n, 28, Pal.MOSS))
	for who in gone:
		box.add_child(UI.label("%s est parti dans la cendre. Il n'y avait plus rien à manger." % who, 26, Pal.BLOOD_EMBER))
	GS.moss = minf(1.0, GS.moss + 0.06)
	if report.get("echo", "") != "":
		box.add_child(UI.label("« %s »" % report.echo, 28, Pal.EMBER))
	GS.foyer_hp = minf(GS.foyer_max(), GS.foyer_hp + GS.foyer_max() * 0.3)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp)
	box.add_child(UI.button("CONTINUER", _show_dilemma))


func _show_dilemma() -> void:
	_clear()
	var d: Dictionary = Story.DILEMMAS[(GS.night - 1 + GS.world_seed) % Story.DILEMMAS.size()]
	box.add_child(UI.label("UN CHOIX", 40, Pal.EMBER_HOT))
	box.add_child(UI.label(d.text, 34))
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp)
	for key in ["a", "b"]:
		var opt: Dictionary = d[key]
		var b := UI.button("%s\n%s" % [opt.label, opt.hint], func(): _apply(opt), 28)
		b.custom_minimum_size = Vector2(0, 120)
		var cost: Dictionary = opt.get("res", {})
		var neg := {}
		for k in cost:
			if cost[k] < 0:
				neg[k] = -cost[k]
		b.disabled = not GS.can_pay(neg)
		box.add_child(b)


func _apply(opt: Dictionary) -> void:
	var r: Dictionary = opt.get("res", {})
	for k in r:
		GS.add_res(k, r[k])
	if opt.get("colonist", 0) > 0:
		GS.colonists.append(GS.new_colonist_name())
	if opt.has("foyer"):
		GS.foyer_hp = minf(GS.foyer_max(), GS.foyer_hp + opt.foyer)
	if opt.has("moss"):
		GS.moss = minf(1.0, GS.moss + opt.moss)
	if opt.has("turret"):
		GS.turrets[1] += opt.turret
	if opt.has("enemies"):
		mods.enemies = opt.enemies
	if opt.has("gates"):
		mods.gates = opt.gates
	if opt.get("short_day", false):
		mods.short_day = true
	if opt.get("relic", false) or GS.mode == GS.Mode.EXPEDITION:
		_show_relics()
	else:
		done.emit(mods)


func _show_relics() -> void:
	_clear()
	box.add_child(UI.label("LES DÉS DE CENDRE", 44, Pal.EMBER_HOT))
	box.add_child(UI.label("Trois reliques remontent des braises. Garde-en une.", 26, Color(Pal.BONE, 0.7)))
	var pool: Array = []
	for id in GS.RELICS:
		if not GS.has_relic(id):
			pool.append(id)
	pool.shuffle()
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(sp)
	if pool.is_empty():
		done.emit(mods)
		return
	for i in mini(3, pool.size()):
		var id: String = pool[i]
		var rel: Dictionary = GS.RELICS[id]
		var b := UI.button("%s\n%s" % [rel.name.to_upper(), rel.desc], func():
			GS.relics.append(id)
			if id == "rempart":
				GS.foyer_hp += 40
			done.emit(mods)
		, 28)
		b.custom_minimum_size = Vector2(0, 130)
		box.add_child(b)
