## Chef d'orchestre : menu → jour → nuit → aube → jour...
extends Node

const UI = preload("res://scripts/ui.gd")
const Pal = preload("res://scripts/pal.gd")
const Menu = preload("res://scripts/menu.gd")
const Day = preload("res://scripts/day.gd")
const Night = preload("res://scripts/night.gd")
const Dawn = preload("res://scripts/dawn.gd")
const Cinematic = preload("res://scripts/cinematic.gd")
const Story = preload("res://scripts/story.gd")
const Campaign = preload("res://scripts/campaign.gd")
const City = preload("res://scripts/city.gd")
const Life = preload("res://scripts/life/game.gd")

var current: Node
var mods := {}
var fade: ColorRect
var post: ColorRect
const POST_DEFAULT := {"vignette": 0.42, "grain": 0.035, "warmth": 1.0, "aberration": 0.0012, "saturation": 1.08}


func _ready() -> void:
	get_window().theme = UI.make_theme()
	# Étalonnage cinéma par-dessus tout le jeu.
	var post_layer := CanvasLayer.new()
	post_layer.layer = 1  # sous l'interface (couche 2) : le texte reste net
	add_child(post_layer)
	post = Pal.shader_rect("res://shaders/post.gdshader")
	post.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	post_layer.add_child(post)
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fade)
	var args := OS.get_cmdline_user_args()
	if "--life" in args:
		GS.new_game(GS.Mode.CAMPAGNE)
		GS.city_fresh = true
		_switch(Life.new())
	elif "--night" in args:
		GS.new_game(GS.Mode.EXPEDITION)
		GS.night = 6
		GS.weapons["flammes"] = 1
		GS.weapon = "flammes" if "--flame" in args else "fusil"
		GS.turrets = [1, 1, 0]
		GS.palisades = [0, 1, 0]
		_night()
	elif "--day" in args:
		GS.new_game(GS.Mode.COLONIE)
		_day()
	elif "--city" in args:
		GS.new_game(GS.Mode.CAMPAGNE)
		GS.city_fresh = true
		_switch(City.new())
	elif "--intro" in args:
		GS.new_game(GS.Mode.CAMPAGNE)
		_chapter_intro()
	elif "--camp" in args:
		GS.new_game(GS.Mode.CAMPAGNE)
		_day()
	elif "--boss" in args:
		GS.new_game(GS.Mode.CAMPAGNE)
		GS.camp.mission = 4
		GS.camp.step = 1
		GS.turrets = [1, 1, 1]
		_night()
	elif "--dawn" in args:
		GS.new_game(GS.Mode.EXPEDITION)
		_dawn({"kills": 23, "braises": 6, "echo": Story.ECHOES[0]})
	elif "--menu" in args:
		_menu()
	else:
		# Ma Vie en Ville : on entre directement dans le jeu.
		GS.new_game(GS.Mode.CAMPAGNE)
		GS.city_fresh = false
		_switch(Life.new())


func _switch(n: Node) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.35)
	await tw.finished
	if current:
		current.queue_free()
	current = n
	var params: Dictionary = n.post_params() if n.has_method("post_params") else POST_DEFAULT
	for k in params:
		post.material.set_shader_parameter(k, params[k])
	add_child(n)
	move_child(n, 0)
	var tw2 := create_tween()
	tw2.tween_property(fade, "color:a", 0.0, 0.5)


func _menu() -> void:
	var m := Menu.new()
	m.start_city.connect(func(fresh: bool):
		GS.new_game(GS.Mode.CAMPAGNE)
		GS.city_fresh = fresh
		_switch(City.new())
	)
	m.start_expedition.connect(func():
		GS.new_game(GS.Mode.EXPEDITION)
		_intro()
	)
	m.start_campagne.connect(func(fresh: bool):
		if fresh or not GS.load_save(GS.Mode.CAMPAGNE):
			GS.new_game(GS.Mode.CAMPAGNE)
			GS.save()
			_chapter_intro()
		else:
			_day()
	)
	m.start_colonie.connect(func(fresh: bool):
		if fresh or not GS.load_save(GS.Mode.COLONIE):
			GS.new_game(GS.Mode.COLONIE)
			GS.save()
			_intro()
		else:
			_day()
	)
	_switch(m)


func _chapter_intro() -> void:
	var c := Cinematic.new()
	c.setup(Campaign.chapter().intro, [], Campaign.chapter().get("intro_scenes", []))
	c.done.connect(_day)
	_switch(c)


func _chapter_outro() -> void:
	var c := Cinematic.new()
	c.setup(Campaign.chapter().outro, [{"label": "RETOUR AU MENU", "cb": _menu}], Campaign.chapter().get("outro_scenes", []))
	_switch(c)


func _intro() -> void:
	var c := Cinematic.new()
	c.setup([
		"Il y a quarante ans, le ciel a brûlé.",
		"Depuis, il neige de la cendre. Sans arrêt.",
		"La nuit, la cendre se lève. Elle marche vers tout ce qui est chaud.",
		"Toi, tu gardes le dernier feu.",
		"...ici Station Aube... nous avons rallumé le ciel...",
	])
	c.done.connect(_day)
	_switch(c)


func _day() -> void:
	var d := Day.new()
	d.setup(mods)
	mods = {}
	d.finished.connect(_night)
	_switch(d)


func _night() -> void:
	var n := Night.new()
	n.setup(mods)
	mods = {}
	n.finished.connect(_on_night_end)
	_switch(n)


func _on_night_end(won: bool, report: Dictionary) -> void:
	if won and GS.is_campaign():
		GS.quest_notify("night")
		if GS.camp.get("chapter_done", false):
			GS.night += 1
			GS.save()
			_chapter_outro()
			return
	if not won:
		if GS.mode == GS.Mode.EXPEDITION:
			_defeat()
			return
		# En Colonie et en Campagne, le feu ne meurt jamais tout à fait.
		for k in GS.res:
			GS.res[k] = int(GS.res[k] / 2)
		GS.foyer_hp = GS.foyer_max() * 0.3
		report["echo"] = "Le feu a vacillé. On a brûlé la moitié des réserves pour le sauver."
	if GS.mode == GS.Mode.EXPEDITION and GS.night >= GS.EXPEDITION_NIGHTS:
		_victory()
		return
	_dawn(report)


func _dawn(report: Dictionary) -> void:
	var d := Dawn.new()
	d.setup(report)
	d.done.connect(func(m: Dictionary):
		mods = m
		GS.night += 1
		GS.save()
		_day()
	)
	_switch(d)


func _defeat() -> void:
	var c := Cinematic.new()
	c.setup([
		"Le Foyer s'est éteint à la nuit %d." % GS.night,
		"Les Calcinés se sont assis autour des braises froides.",
		"Ils avaient l'air... apaisés.",
	], [
		{"label": "RECOMMENCER L'EXPÉDITION", "cb": func():
			GS.new_game(GS.Mode.EXPEDITION)
			_day()},
		{"label": "MENU", "cb": _menu},
	])
	_switch(c)


func _victory() -> void:
	var c := Cinematic.new()
	c.setup([
		"Sept nuits. Tu as atteint la Station Aube.",
		"Ce n'est qu'un relais brûlé. Une bande tourne en boucle depuis quarante ans.",
		"...suivez les feux... on vous attend...",
		"Dehors, des milliers de Calcinés attendent. Immobiles.",
		"Autour du relais, la mousse a repoussé.",
	], [
		{"label": "ÉTEINDRE LE SIGNAL", "cb": func(): _epilogue(true)},
		{"label": "LE LAISSER TOURNER", "cb": func(): _epilogue(false)},
	])
	_switch(c)


func _epilogue(off: bool) -> void:
	var c := Cinematic.new()
	var lines := [
		"Le silence tombe. Pour la première fois, la cendre ne bouge plus.",
		"Un à un, les Calcinés s'effondrent en poussière douce.",
		"Au matin, il ne neige plus. Le ciel est gris. Mais il est vide.",
	] if off else [
		"Tu laisses la voix parler. Quelqu'un, ailleurs, l'entendra peut-être.",
		"Les Calcinés reprennent leur marche. Vers ton feu.",
		"Il faudra le garder allumé. Longtemps.",
	]
	c.setup(lines, [{"label": "RETOUR AU MENU", "cb": _menu}])
	_switch(c)
