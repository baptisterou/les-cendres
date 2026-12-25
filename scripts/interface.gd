class_name Interface
extends CanvasLayer
## Interface volontairement minimale : altitude, pause, et la voix du conteur.

signal reprendre
signal recommencer
signal balise
signal pause
signal reglage(nom: String, valeur: float)
signal couleur(i: int)
signal changer_mode

var racine := Control.new()
var alt: Label
var coquilles: Label
var titre: Label
var sous: Label
var aide: Control
var conteur: Label
var zone: Label
var b_pause: Button
var b_balise: Button
var panneau: Control
var fin: Control
var voile: ColorRect
var _police: FontVariation
var _tw_conteur: Tween
var _liste: VBoxContainer
var _pastilles: HBoxContainer
var _balises: Button
var _b_recommencer: Button
var _confirme := false
var combo: Label
var geste: Label
var visee := Visee.new()
var _tw_combo: Tween


func _ready() -> void:
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)
	_police = FontVariation.new()
	_police.base_font = load("res://assets/fonts/Fredoka.ttf")
	_police.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
	var th := Theme.new()
	th.default_font = _police
	racine.theme = th
	alt = _label("0 m", 44)
	coquilles = _label("", 28)
	zone = _label("", 46)
	conteur = _label("", 32)
	titre = _label("MARÉE HAUTE", 92)
	sous = _label("La mer est partie. Va la chercher.", 34)
	for l in [zone, conteur, titre, sous]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	geste = _label("", 36)
	combo = _label("", 54)
	combo.add_theme_color_override("font_color", Color("ffd35c"))
	combo.modulate.a = 0
	visee.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(visee)
	zone.modulate.a = 0
	conteur.modulate.a = 0
	aide = Aide.new()
	aide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(aide)
	b_pause = _bouton("II", func(): pause.emit(), 34)
	b_pause.custom_minimum_size = Vector2(84, 84)
	racine.add_child(b_pause)
	b_balise = _bouton("Revenir à la balise", func(): balise.emit(), 30)
	b_balise.visible = false
	racine.add_child(b_balise)
	voile = ColorRect.new()
	voile.color = Color(1, 1, 1, 0)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(voile)
	get_viewport().size_changed.connect(placer)
	placer()


func _label(t: String, taille: int) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", Color("fffaf0"))
	l.add_theme_color_override("font_shadow_color", Color(0.25, 0.12, 0.25, 0.45))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 10)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(l)
	return l


func _style(c: Color, r := 28) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(16)
	s.content_margin_left = 26
	s.content_margin_right = 26
	return s


func _bouton(t: String, f: Callable, taille := 34, fond := Color(0.16, 0.10, 0.22, 0.38)) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", taille)
	for e in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(e, _style(fond))
	b.add_theme_stylebox_override("pressed", _style(fond.lightened(0.25)))
	for e in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(e, Color("fffaf0"))
	b.pressed.connect(f)
	return b


func _marges() -> Vector4:
	# encoche et coins arrondis : (gauche, haut, droite, bas) en unités d'interface
	var t := get_viewport().get_visible_rect().size
	var m := Vector4(24, 24, 24, 24)
	if OS.has_feature("mobile"):
		var s := Vector2(DisplayServer.window_get_size())
		var r := DisplayServer.get_display_safe_area()
		var k := t.x / maxf(s.x, 1.0)
		m.x = maxf(m.x, r.position.x * k + 12)
		m.y = maxf(m.y, r.position.y * k + 8)
		m.z = maxf(m.z, (s.x - r.end.x) * k + 12)
		m.w = maxf(m.w, (s.y - r.end.y) * k + 12)
	return m


func placer() -> void:
	var t := get_viewport().get_visible_rect().size
	racine.set_deferred("size", t)
	var m := _marges()
	var portrait := t.y > t.x
	var larg := minf(t.x - 80, 1000)
	_cadre(alt, 0, m.y + 4, t.x, 56)
	_cadre(coquilles, 0, m.y + 60, t.x, 40)
	_cadre(zone, (t.x - larg) / 2, m.y + (120 if portrait else 90), larg, 60)
	_cadre(conteur, (t.x - larg) / 2, m.y + (186 if portrait else 150), larg, 90)
	_cadre(geste, 0, t.y * (0.89 if portrait else 0.90), t.x, 50)
	_cadre(combo, 0, t.y * 0.30, t.x, 70)
	_cadre(titre, (t.x - larg) / 2, t.y * (0.16 if portrait else 0.10), larg, 110)
	_cadre(sous, (t.x - larg) / 2, t.y * (0.16 if portrait else 0.10) + 108, larg, 50)
	aide.position = Vector2(t.x * 0.5, t.y * (0.80 if portrait else 0.80))
	b_pause.position = Vector2(t.x - m.z - 84, m.y)
	b_pause.size = Vector2(84, 84)
	b_balise.size = Vector2(340, 76)
	b_balise.position = Vector2((t.x - 340) / 2, t.y - m.w - 100)
	if panneau:
		panneau.set_deferred("size", t)
	if fin:
		fin.set_deferred("size", t)


func _cadre(l: Control, x: float, y: float, w: float, h: float) -> void:
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)


func dire(t: String, duree := 5.0) -> void:
	conteur.text = t
	if _tw_conteur:
		_tw_conteur.kill()
	_tw_conteur = create_tween()
	conteur.modulate.a = 0
	_tw_conteur.tween_property(conteur, "modulate:a", 1.0, 0.7)
	_tw_conteur.tween_interval(duree)
	_tw_conteur.tween_property(conteur, "modulate:a", 0.0, 1.2)


func enchainer(n: int) -> void:
	combo.text = "Enchaînement ×%d" % n
	combo.pivot_offset = combo.size * 0.5
	if _tw_combo:
		_tw_combo.kill()
	_tw_combo = create_tween()
	combo.modulate.a = 1.0
	combo.scale = Vector2.ONE * 1.35
	_tw_combo.tween_property(combo, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tw_combo.tween_interval(0.7)
	_tw_combo.tween_property(combo, "modulate:a", 0.0, 0.4)


func annoncer(nom: String, phrase: String) -> void:
	zone.text = nom
	var tw := create_tween()
	zone.modulate.a = 0
	tw.tween_property(zone, "modulate:a", 1.0, 0.7)
	tw.tween_interval(4.0)
	tw.tween_property(zone, "modulate:a", 0.0, 1.2)
	dire(phrase, 5.0)


func effacer_titre() -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(titre, "modulate:a", 0.0, 1.2)
	tw.tween_property(sous, "modulate:a", 0.0, 1.0)
	tw.tween_property(aide, "modulate:a", 0.0, 0.8)
	tw.tween_property(geste, "modulate:a", 0.0, 0.8)


func _fond(couleur_: Color) -> Control:
	var c := ColorRect.new()
	c.color = couleur_
	c.size = racine.size
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(Color(0.18, 0.12, 0.26, 0.90), 40))
	cc.add_child(p)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 12 if racine.size.y > racine.size.x else 5)
	_liste.custom_minimum_size.x = 560
	p.add_child(_liste)
	racine.add_child(c)
	return c


func _ligne(t: String, taille: int, col := Color("fffaf0")) -> Label:
	var l := _label(t, taille)
	racine.remove_child(l)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("shadow_outline_size", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_liste.add_child(l)
	return l


func _curseur(nom: String, cle: String, v: float, mini: float, maxi_: float) -> void:
	var h := HBoxContainer.new()
	var l := _ligne(nom, 28)
	_liste.remove_child(l)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.custom_minimum_size.x = 220
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxi_
	s.step = 0.05
	s.value = v
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 58
	var rond := GradientTexture2D.new()
	rond.width = 44
	rond.height = 44
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	g.colors = PackedColorArray([Color("ffb35c"), Color("ffb35c"), Color(1, 0.7, 0.36, 0)])
	rond.gradient = g
	for e in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(e, rond)
	var fs := _style(Color(1, 1, 1, 0.18), 6)
	fs.set_content_margin_all(6)
	s.add_theme_stylebox_override("slider", fs)
	var fa := _style(Color("ffb35c"), 6)
	fa.set_content_margin_all(6)
	for e in ["grabber_area", "grabber_area_highlight"]:
		s.add_theme_stylebox_override(e, fa)
	s.value_changed.connect(func(x): reglage.emit(cle, x))
	h.add_child(s)
	_liste.add_child(h)


func ouvrir_pause(e: Dictionary) -> void:
	fermer_pause()
	_confirme = false
	panneau = _fond(Color(0.12, 0.07, 0.18, 0.45))
	_ligne("Pause", 48)
	_ligne("Record %d m   ·   %s   ·   %d chutes" % [int(e.record), duree(e.temps), int(e.chutes)], 26, Color("ffd9a8"))
	_curseur("Sensibilité", "sens", e.sens, 0.5, 2.0)
	_curseur("Musique", "musique", e.musique, 0.0, 1.0)
	_curseur("Sons", "sons", e.sons, 0.0, 1.0)
	var cle := "balises" if e.ancre else "filet"
	_balises = _bouton("", func():
		e[cle] = not e[cle]
		_balises.text = _t_balises(e[cle])
		reglage.emit(cle, 1.0 if e[cle] else 0.0), 28)
	_balises.text = _t_balises(e[cle])
	_liste.add_child(_balises)
	if not e.ancre:
		var bv := _bouton(_t_visee(e.pousser), func(): pass, 28)
		bv.pressed.connect(func():
			e.pousser = not e.pousser
			bv.text = _t_visee(e.pousser))
		_liste.add_child(bv)
	_ligne("Bouilloires (%d/12 coquillages)" % e.coquilles.size(), 26, Color("ffd9a8"))
	_pastilles = HBoxContainer.new()
	_pastilles.alignment = BoxContainer.ALIGNMENT_CENTER
	_pastilles.add_theme_constant_override("separation", 14)
	for i in Bernard.COULEURS.size():
		var k: Dictionary = Bernard.COULEURS[i]
		var ok: bool = (e.victoires > 0) if k.faut < 0 else e.coquilles.size() >= k.faut
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(74, 74)
		var c: Color = k.corps
		c.a = 1.0
		var st := _style(c if ok else Color(1, 1, 1, 0.12), 37)
		st.set_content_margin_all(0)
		if i == e.couleur:
			st.set_border_width_all(6)
			st.border_color = Color("fffaf0")
		for n in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(n, st)
		b.disabled = not ok
		if not ok:
			b.text = "?" if k.faut < 0 else str(k.faut)
			b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(func():
			couleur.emit(i)
			e.couleur = i
			ouvrir_pause(e))
		_pastilles.add_child(b)
	_liste.add_child(_pastilles)
	_b_recommencer = _bouton("Recommencer depuis la plage", func():
		if _confirme:
			recommencer.emit()
		else:
			_confirme = true
			_b_recommencer.text = "Sûr ? Touche encore pour tout redescendre", 28)
	_liste.add_child(_b_recommencer)
	var sur := [false]
	var bm := _bouton("Revenir au mode Élan" if e.ancre else "Mode d'origine, ancre à la main (très dur)", func(): pass, 28)
	bm.pressed.connect(func():
		if sur[0]:
			changer_mode.emit()
		else:
			sur[0] = true
			bm.text = "Sûr ? On repart de la plage")
	_liste.add_child(bm)
	_liste.add_child(_bouton("Continuer", func(): reprendre.emit(), 36, Color("e8743f")))


func _t_balises(b: bool) -> String:
	return "Retour aux lanternes : oui" if b else "Retour aux lanternes : non (on retombe)"


func _t_visee(b: bool) -> String:
	return "Visée : pousser vers la cible" if b else "Visée : tirer en arrière"


func fermer_pause() -> void:
	if panneau:
		panneau.queue_free()
		panneau = null


func ouvrir_fin(e: Dictionary, duree_: float, chutes: int) -> void:
	fin = _fond(Color(0, 0, 0, 0))
	_ligne("Marée haute", 60)
	_ligne("Bernard a ramené la mer.", 32, Color("ffd9a8"))
	_ligne("Temps : %s" % duree(duree_), 34)
	_ligne("Chutes : %d" % chutes, 34)
	_ligne("Coquillages : %d/12" % e.coquilles.size(), 34)
	if not e.ancre:
		_ligne("Perles : %d/%d" % [e.perles.size(), Perles.LIEUX.size()], 34)
		_ligne("Meilleur enchaînement : ×%d" % int(e.enchaine), 34)
	if e.victoires == 1:
		_ligne("La bouilloire d'or de Lune est à toi.", 28, Color("ffd166"))
	_liste.add_child(_bouton("Regrimper", func():
		fin.queue_free()
		fin = null
		recommencer.emit(), 36, Color("e8743f")))


static func duree(s: float) -> String:
	var t := int(s)
	return "%d h %02d min" % [t / 3600, (t / 60) % 60] if t >= 3600 else "%d min %02d s" % [t / 60, t % 60]


class Visee extends Control:
	## L'élastique sous le doigt.
	var actif := false
	var depart := Vector2.ZERO
	var bout := Vector2.ZERO
	var force := 0.0

	func montrer(a: Vector2, b: Vector2, f: float) -> void:
		actif = true
		depart = a
		bout = b
		force = f
		queue_redraw()

	func cacher() -> void:
		if actif:
			actif = false
			queue_redraw()

	func _draw() -> void:
		if not actif:
			return
		var c := Color.WHITE.lerp(Color("ffd35c"), force)
		draw_circle(depart, 16, Color(1, 1, 1, 0.45))
		draw_arc(depart, 34, 0, TAU, 32, Color(1, 1, 1, 0.35), 4, true)
		draw_line(depart, bout, Color(c, 0.55), 6 + 8 * force, true)
		draw_circle(bout, 30, Color(c, 0.35))


class Aide extends Control:
	## Doigt fantôme : montre le geste sans un mot de trop.
	var ancre := false

	func _process(_d: float) -> void:
		if modulate.a > 0.01:
			queue_redraw()

	func _draw() -> void:
		var t := Time.get_ticks_msec() / 1000.0
		if not ancre:
			# tirer vers le bas à gauche, la trajectoire part à l'opposé, lâcher
			var u := fmod(t, 2.4)
			var k := smoothstep(0.2, 1.1, u)
			var lache := u > 1.6
			var alpha := 1.0 - smoothstep(1.6, 2.1, u)
			var tire := Vector2(-90, 78) * k
			for i in 9:
				var x := (i + 1) / 9.0 * k
				var q := Vector2(230 * x, -260 * x + 170 * x * x)
				draw_circle(q, 9.0 - 0.5 * i, Color(1, 1, 1, 0.9 * alpha))
			draw_line(Vector2.ZERO, tire, Color(1, 1, 1, 0.5 * alpha), 10, true)
			draw_circle(Vector2.ZERO, 14, Color(1, 1, 1, 0.5 * alpha))
			draw_circle(tire, 40 if lache else 32, Color(1, 1, 1, 0.30 * alpha))
			if not lache:
				draw_circle(tire, 24, Color(1, 1, 1, 0.92))
			return
		draw_arc(Vector2.ZERO, 92, 0, TAU, 48, Color(1, 1, 1, 0.35), 5, true)
		var a := t * 2.2
		for i in 14:
			var b := a - i * 0.09
			draw_circle(Vector2(cos(b), sin(b)) * 92, 20.0 * (1.0 - i / 15.0), Color(1, 1, 1, 0.10))
		var p := Vector2(cos(a), sin(a)) * 92
		draw_circle(p, 34, Color(1, 1, 1, 0.30))
		draw_circle(p, 22, Color(1, 1, 1, 0.90))
