class_name Interface
extends CanvasLayer
## Tout l'habillage : accueil et choix du niveau, chrono, pause, écran des temps.

signal jouer(i: int)
signal reprendre
signal recommencer
signal niveaux
signal pause
signal reglage(nom: String, valeur: float)
signal couleur(i: int)

const CREME := Color("fffaf0")
const DORE := Color("ffd166")
const CORAIL := Color("ff7a4d")
const NUIT := Color(0.075, 0.065, 0.15, 0.80)
const VERT := Color("8ff0a4")
const ROSE := Color("ff9d9d")

var carnet: Carnet
var racine := Control.new()
var chrono := Chrono.new()
var jauge := Jauge.new()
var visee := Visee.new()
var aide := Aide.new()
var geste: Label
var conteur: Label
var zone: Label
var passage: Label
var combo: Label
var b_pause: Button
var b_refaire := Tenu.new()
var voile := ColorRect.new()
var rideau := ColorRect.new()
var attente: Label
var panneau: Control
var _bords_: TextureRect
var _tw := {}
var _liste: VBoxContainer


func _ready() -> void:
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)
	var th := Theme.new()
	th.default_font = _graisse(600)
	racine.theme = th
	_bords_ = _vignette()
	racine.add_child(_bords_)
	for c in [jauge, visee, aide, chrono]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		racine.add_child(c)
	chrono.police = _graisse(700)
	passage = _label("", 40)
	zone = _label("", 50)
	conteur = _label("", 32)
	geste = _label("", 36)
	combo = _label("", 54)
	combo.add_theme_color_override("font_color", DORE)
	for l in [zone, conteur]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [zone, conteur, passage, combo]:
		l.modulate.a = 0
	b_pause = _bouton("", func(): pause.emit())
	b_pause.draw.connect(func():
		for x in [-9.0, 9.0]:
			b_pause.draw_line(b_pause.size * 0.5 + Vector2(x, -13), b_pause.size * 0.5 + Vector2(x, 13), CREME, 8.0))
	racine.add_child(b_pause)
	b_refaire.valide.connect(func(): recommencer.emit())
	racine.add_child(b_refaire)
	for r in [voile, rideau]:
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	voile.color = Color(1, 1, 1, 0)
	racine.add_child(voile)
	rideau.color = Color("141230")
	add_child(rideau)
	attente = _label("", 44)
	racine.remove_child(attente)
	attente.theme = th
	attente.set_anchors_preset(Control.PRESET_FULL_RECT)
	attente.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rideau.add_child(attente)
	get_viewport().size_changed.connect(placer)
	placer()
	en_course(false)


func _graisse(w: int) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fonts/Fredoka.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): w}
	return f


## Assombrit doucement les bords : l'oeil reste sur Bernard.
func _vignette() -> TextureRect:
	var g := GradientTexture2D.new()
	g.width = 128
	g.height = 128
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.08, 1.0)
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gr.colors = PackedColorArray([Color(0.06, 0.02, 0.14, 0), Color(0.06, 0.02, 0.14, 0), Color(0.06, 0.02, 0.14, 0.50)])
	g.gradient = gr
	var t := TextureRect.new()
	t.texture = g
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.set_anchors_preset(Control.PRESET_FULL_RECT)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


# ---------- briques ----------

func _label(t: String, taille: int, col := CREME) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.10, 0.05, 0.20, 0.40))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 3)
	l.add_theme_constant_override("shadow_outline_size", 9)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(l)
	return l


func _style(c: Color, r := 28, marge := 16) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.corner_detail = 12
	s.set_content_margin_all(marge)
	s.content_margin_left = marge + 10
	s.content_margin_right = marge + 10
	return s


func _bouton(t: String, f: Callable, taille := 34, fond := NUIT, encre := CREME) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.add_theme_font_size_override("font_size", taille)
	var s := _style(fond)
	s.border_color = Color(1, 1, 1, 0.13)
	s.set_border_width_all(2)
	for e in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(e, s)
	var p: StyleBoxFlat = s.duplicate()
	p.bg_color = fond.lightened(0.22)
	b.add_theme_stylebox_override("pressed", p)
	for e in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(e, encre)
	b.pressed.connect(f)
	return b


func _plein(t: String, f: Callable, taille := 38) -> Button:
	var b := _bouton(t, f, taille, CORAIL)
	b.custom_minimum_size.y = 92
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
	_cadre(chrono, 0, m.y + 6, t.x, 74)
	_cadre(passage, 0, m.y + 82, t.x, 50)
	_cadre(zone, (t.x - larg) / 2, m.y + (150 if portrait else 140), larg, 64)
	_cadre(conteur, (t.x - larg) / 2, m.y + (218 if portrait else 206), larg, 90)
	_cadre(geste, 0, t.y * (0.89 if portrait else 0.90), t.x, 50)
	_cadre(combo, 0, t.y * 0.30, t.x, 70)
	aide.position = Vector2(t.x * 0.5, t.y * 0.80)
	_cadre(b_pause, t.x - m.z - 84, m.y, 84, 84)
	_cadre(b_refaire, m.x, m.y, 84, 84)
	_cadre(jauge, m.x + 4, t.y * 0.30, 30, t.y * 0.40)
	if panneau:
		panneau.set_deferred("size", t)


func _cadre(l: Control, x: float, y: float, w: float, h: float) -> void:
	l.position = Vector2(x, y)
	l.size = Vector2(w, h)


# ---------- pendant la course ----------

func en_course(oui: bool) -> void:
	for c in [chrono, jauge, b_pause, b_refaire]:
		c.visible = oui


func dire(t: String, duree := 4.0) -> void:
	conteur.text = t
	_fondu(conteur, duree)


func annoncer(nom: String, phrase: String, duree := 2.6) -> void:
	zone.text = nom
	_fondu(zone, duree)
	dire(phrase, duree)


func _fondu(l: Label, duree: float) -> void:
	if _tw.has(l):
		_tw[l].kill()
	var tw := create_tween()
	_tw[l] = tw
	l.modulate.a = 0
	tw.tween_property(l, "modulate:a", 1.0, 0.35)
	tw.tween_interval(duree)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)


func enchainer(n: int) -> void:
	combo.text = "×%d" % n
	_surgir(combo, 0.6)


## Écart avec le record à une lanterne.
func passer(d: float) -> void:
	passage.text = Carnet.ecart(d)
	passage.add_theme_color_override("font_color", VERT if d <= 0.0 else ROSE)
	_surgir(passage, 2.2)


func _surgir(l: Label, duree: float) -> void:
	l.pivot_offset = l.size * 0.5
	if _tw.has(l):
		_tw[l].kill()
	var tw := create_tween()
	_tw[l] = tw
	l.modulate.a = 1.0
	l.scale = Vector2.ONE * 1.35
	tw.tween_property(l, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(duree)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)


func montrer_geste(oui: bool) -> void:
	for l in [aide, geste]:
		create_tween().tween_property(l, "modulate:a", 1.0 if oui else 0.0, 0.5)


func ouvrir_rideau(duree := 0.7) -> void:
	create_tween().tween_property(rideau, "modulate:a", 0.0, duree).set_ease(Tween.EASE_OUT)


func tirer_rideau(i: int) -> void:
	attente.text = Niveau.MONDES[i].nom
	var tw := create_tween()
	tw.tween_property(rideau, "modulate:a", 1.0, 0.22)
	await tw.finished
	# une image pour que le rideau soit bien à l'écran pendant la construction
	await get_tree().process_frame


# ---------- panneaux ----------

func fermer() -> void:
	if panneau:
		panneau.queue_free()
		panneau = null


func _ouvrir(fond: Color) -> Control:
	fermer()
	var c := ColorRect.new()
	c.color = fond
	c.size = racine.size
	racine.add_child(c)
	racine.move_child(c, voile.get_index() - 1)
	panneau = c
	c.modulate.a = 0.0
	c.create_tween().tween_property(c, "modulate:a", 1.0, 0.18)
	return c


## Feuille centrée : le contenu s'ajoute ensuite dans _liste.
func _feuille(fond := Color(0.05, 0.04, 0.12, 0.55)) -> void:
	var c := _ouvrir(fond)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(cc)
	var p := PanelContainer.new()
	var s := _style(Color(0.105, 0.09, 0.20, 0.95), 44, 30)
	s.border_color = Color(1, 1, 1, 0.12)
	s.set_border_width_all(2)
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 30
	p.add_theme_stylebox_override("panel", s)
	cc.add_child(p)
	_liste = VBoxContainer.new()
	_liste.add_theme_constant_override("separation", 14)
	_liste.custom_minimum_size.x = 540
	p.add_child(_liste)


func _ligne(t: String, taille: int, col := CREME, dans: Control = null) -> Label:
	var l := _label(t, taille, col)
	racine.remove_child(l)
	l.add_theme_constant_override("shadow_outline_size", 0)
	l.add_theme_constant_override("shadow_offset_y", 0)
	(dans if dans else _liste).add_child(l)
	return l


func accueil() -> void:
	en_course(false)
	montrer_geste(false)
	var c := _ouvrir(Color(0.05, 0.04, 0.13, 0.42))
	var t := racine.size if racine.size.x > 1.0 else get_viewport().get_visible_rect().size
	var m := _marges()
	var portrait := t.y > t.x
	var larg := (t.x - m.x - m.z) if portrait else minf(t.x - m.x - m.z, 1500.0)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.position = Vector2((t.x - larg) * 0.5, m.y + (26 if portrait else 6))
	v.size = Vector2(larg, t.y - m.y - m.w - 30)
	c.add_child(v)
	var titre := _ligne("Marée Haute", 88, CREME, v)
	titre.add_theme_font_override("font", _graisse(700))
	titre.add_theme_constant_override("shadow_outline_size", 14)
	_ligne("Choisis ton niveau. Bats ton temps.", 30, Color("ffdcb4"), v)
	var esp := Control.new()
	esp.custom_minimum_size.y = 22
	v.add_child(esp)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.scroll_deadzone = 14
	v.add_child(sc)
	var g := GridContainer.new()
	g.columns = 1 if portrait else 2
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 16)
	sc.add_child(g)
	var rangs := 5 if portrait else 3
	var h := clampf((v.size.y - 160.0 - 118.0) / rangs - 16.0, 176.0, 250.0)
	for i in Niveau.MONDES.size():
		var k := _carte(i, h)
		g.add_child(k)
		k.modulate.a = 0.0
		var tw := k.create_tween()
		tw.tween_interval(0.05 * i)
		tw.tween_property(k, "modulate:a", 1.0, 0.25)
	var b := HBoxContainer.new()
	b.add_theme_constant_override("separation", 16)
	b.alignment = BoxContainer.ALIGNMENT_CENTER
	var e2 := Control.new()
	e2.custom_minimum_size.y = 16
	v.add_child(e2)
	v.add_child(b)
	for q in [["Réglages", func(): ouvrir_reglages(accueil)], ["Bouilloires", func(): ouvrir_couleurs(accueil)]]:
		var bt := _bouton(q[0], q[1], 32)
		bt.custom_minimum_size = Vector2(250, 84)
		b.add_child(bt)


## Une carte de niveau : vue du monde, meilleur temps, médaille. Un toucher et on joue.
func _carte(i: int, h: float) -> Control:
	var n: Dictionary = Niveau.MONDES[i]
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size.y = h
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	var s := _style(Color(n.teinte), 34, 0)
	for e in ["normal", "hover", "pressed", "disabled"]:
		b.add_theme_stylebox_override(e, s)
	b.pressed.connect(func(): jouer.emit(i))
	var im := "res://assets/mondes/%s.webp" % n.id
	if ResourceLoader.exists(im):
		var r := TextureRect.new()
		r.texture = load(im)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(r)
	# dégradé sombre à gauche, pour lire le nom
	var g := GradientTexture2D.new()
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.45, 0.85])
	gr.colors = PackedColorArray([Color(0.06, 0.04, 0.14, 0.86), Color(0.06, 0.04, 0.14, 0.55), Color(0.06, 0.04, 0.14, 0.0)])
	g.gradient = gr
	var o := TextureRect.new()
	o.texture = g
	o.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	o.set_anchors_preset(Control.PRESET_FULL_RECT)
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(o)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 28
	v.offset_right = -96
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := carnet.meilleur(i)
	var rang := carnet.medaille(i)
	var gauche := func(l: Label): l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gauche.call(_ligne("%d.  %s" % [i + 1, n.nom], 36, CREME, v))
	var l2 := HBoxContainer.new()
	l2.add_theme_constant_override("separation", 14)
	l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l2)
	l2.add_child(Medaille.new(rang, 26))
	_ligne(Carnet.ecrit(t) if t > 0.0 else "Pas encore de temps", 44 if t > 0.0 else 30, CREME if t > 0.0 else Color(1, 1, 1, 0.65), l2)
	var bas := ""
	if int(carnet.encours.get("monde", -1)) == i:
		bas = "Reprendre à %s" % Carnet.ecrit(float(carnet.encours.temps))
	elif t > 0.0 and rang < 4:
		bas = "%s sous %s" % [Carnet.MEDAILLES[rang + 1], Carnet.ecrit(n.temps[rang - 1])]
	elif rang == 4:
		bas = "Toutes les médailles"
	else:
		bas = n.quete
	gauche.call(_ligne(bas, 26, DORE, v))
	var p := _bouton("", func(): ouvrir_temps(i), 30, Color(0.06, 0.04, 0.14, 0.62))
	p.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	p.offset_left = -92
	p.offset_right = -20
	p.offset_top = -36
	p.offset_bottom = 36
	p.draw.connect(func():
		# podium
		var q := p.size * 0.5 + Vector2(0, 14)
		for r in [Rect2(-20, -14, 12, 14), Rect2(-6, -26, 12, 26), Rect2(8, -9, 12, 9)]:
			p.draw_rect(Rect2(q + r.position, r.size), CREME))
	b.add_child(p)
	return b


## Les cinq meilleurs temps d'un niveau, et ce que vaut chaque médaille.
func ouvrir_temps(i: int) -> void:
	_feuille()
	var n: Dictionary = Niveau.MONDES[i]
	_ligne(n.nom, 42)
	_objectifs(i)
	_tableau(i, -1)
	_liste.add_child(_plein("Jouer", func(): jouer.emit(i)))
	_liste.add_child(_bouton("Retour", accueil, 30))


func _objectifs(i: int) -> void:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 22)
	_liste.add_child(h)
	var eu := carnet.medaille(i)
	for r in [2, 3, 4]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 6)
		h.add_child(v)
		var m := Medaille.new(r, 30)
		m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		m.modulate.a = 1.0 if eu >= r else 0.35
		v.add_child(m)
		_ligne(Carnet.ecrit(Niveau.MONDES[i].temps[r - 2]), 26, CREME if eu >= r else Color(1, 1, 1, 0.6), v).custom_minimum_size.x = 140


func _tableau(i: int, neuf: int) -> void:
	var l: Array = carnet.fiche(i).temps
	if l.is_empty():
		_ligne("Aucun temps pour l'instant.", 28, Color(1, 1, 1, 0.6))
	for k in l.size():
		var p := PanelContainer.new()
		var s := _style(Color(DORE, 0.20) if k == neuf else Color(1, 1, 1, 0.06), 18, 8)
		p.add_theme_stylebox_override("panel", s)
		_liste.add_child(p)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 16)
		p.add_child(h)
		_ligne(str(k + 1), 28, Color(1, 1, 1, 0.55), h).custom_minimum_size.x = 26
		var m := Medaille.new(Carnet.medaille_pour(i, float(l[k][0])), 16)
		m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(m)
		var t := _ligne(Carnet.ecrit(float(l[k][0])), 32, DORE if k == neuf else CREME, h)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		var ch := int(l[k][1])
		_ligne("%d chute%s" % [ch, "s" if ch > 1 else ""], 24, Color(1, 1, 1, 0.55), h)


func ouvrir_pause(temps: float, i: int) -> void:
	_feuille()
	_ligne("Pause", 46)
	var m := carnet.meilleur(i)
	_ligne(Carnet.ecrit(temps) + ("   ·   record %s" % Carnet.ecrit(m) if m > 0.0 else ""), 30, DORE)
	_liste.add_child(_plein("Continuer", func(): reprendre.emit()))
	_liste.add_child(_bouton("Recommencer la course", func(): recommencer.emit(), 30))
	_liste.add_child(_bouton("Réglages", func(): ouvrir_reglages(func(): ouvrir_pause(temps, i)), 30))
	_liste.add_child(_bouton("Choisir un autre niveau", func(): niveaux.emit(), 30))


func ouvrir_reglages(retour: Callable) -> void:
	_feuille()
	_ligne("Réglages", 44)
	_curseur("Sensibilité", "sens", carnet.sens, 0.5, 2.0)
	_curseur("Musique", "musique", carnet.musique, 0.0, 1.0)
	_curseur("Sons", "sons", carnet.sons, 0.0, 1.0)
	_choix("pousser", "Geste : pousser vers la cible", "Geste : tirer en arrière")
	_choix("fantome", "Fantôme du record : oui", "Fantôme du record : non")
	_choix("fluide", "Image : légère et fluide", "Image : la plus belle")
	_liste.add_child(_plein("Retour", retour, 34))


func _choix(cle: String, oui: String, non: String) -> void:
	var b := _bouton(oui if carnet.get(cle) else non, func(): pass, 28)
	b.custom_minimum_size.y = 74
	b.pressed.connect(func():
		var v: bool = not carnet.get(cle)
		b.text = oui if v else non
		reglage.emit(cle, 1.0 if v else 0.0))
	_liste.add_child(b)


func ouvrir_couleurs(retour: Callable) -> void:
	_feuille()
	_ligne("Bouilloires", 44)
	for i in Bernard.COULEURS.size():
		var k: Dictionary = Bernard.COULEURS[i]
		var ok := carnet.couleur_ouverte(i)
		var but := "Offerte"
		if int(k.faut) > 0 and k.rang == 1:
			but = "Finir %d niveau%s" % [k.faut, "x" if k.faut > 1 else ""]
		elif int(k.faut) > 0:
			but = "%s sur %d niveaux" % [Carnet.MEDAILLES[k.rang], k.faut]
		var b := _bouton("", func(): pass, 28, Color(1, 1, 1, 0.16) if i == carnet.couleur else Color(1, 1, 1, 0.05))
		b.custom_minimum_size.y = 78
		b.disabled = not ok
		var c: Color = k.corps
		c.a = 1.0
		b.draw.connect(func():
			b.draw_circle(Vector2(50, 39), 24, c if ok else Color(1, 1, 1, 0.14), true, -1.0, true)
			b.draw_circle(Vector2(43, 31), 6, Color(1, 1, 1, 0.55 if ok else 0.0), true, -1.0, true))
		var h := HBoxContainer.new()
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 96
		h.offset_right = -22
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(h)
		var n := _ligne(k.nom, 30, CREME if ok else Color(1, 1, 1, 0.45), h)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_ligne("Choisie" if i == carnet.couleur else ("" if ok else but), 24, DORE, h)
		b.pressed.connect(func():
			couleur.emit(i)
			ouvrir_couleurs(retour))
		_liste.add_child(b)
	_liste.add_child(_plein("Retour", retour, 34))


func _curseur(nom: String, cle: String, v: float, mini: float, maxi_: float) -> void:
	var h := HBoxContainer.new()
	_liste.add_child(h)
	var l := _ligne(nom, 28, CREME, h)
	l.custom_minimum_size.x = 190
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var s := HSlider.new()
	s.min_value = mini
	s.max_value = maxi_
	s.step = 0.05
	s.value = v
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.custom_minimum_size.y = 62
	var rond := GradientTexture2D.new()
	rond.width = 46
	rond.height = 46
	rond.fill = GradientTexture2D.FILL_RADIAL
	rond.fill_from = Vector2(0.5, 0.5)
	rond.fill_to = Vector2(0.5, 0.0)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.9, 1.0])
	g.colors = PackedColorArray([CREME, CREME, Color(CREME, 0)])
	rond.gradient = g
	for e in ["grabber", "grabber_highlight"]:
		s.add_theme_icon_override(e, rond)
	var fs := _style(Color(1, 1, 1, 0.18), 6)
	fs.set_content_margin_all(6)
	s.add_theme_stylebox_override("slider", fs)
	var fa := _style(CORAIL, 6)
	fa.set_content_margin_all(6)
	for e in ["grabber_area", "grabber_area_highlight"]:
		s.add_theme_stylebox_override(e, fa)
	s.value_changed.connect(func(x): reglage.emit(cle, x))
	h.add_child(s)


## Fin de course. avant : l'ancien record (0 s'il n'y en avait pas), rang : place dans le tableau.
func ouvrir_fin(i: int, temps: float, chutes: int, avant: float, rang: int, mot: String) -> void:
	_feuille(Color(0.05, 0.04, 0.12, 0.30))
	_ligne(mot, 28, Color("ffdcb4"))
	var med := Carnet.medaille_pour(i, temps)
	var m := Medaille.new(med, 64)
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_liste.add_child(m)
	m.apparaitre()
	var t := _ligne(Carnet.ecrit(temps), 84)
	t.add_theme_font_override("font", _graisse(700))
	if rang == 0 and avant > 0.0:
		_ligne("Nouveau record !  %s" % Carnet.ecart(temps - avant), 34, VERT)
	elif rang == 0:
		_ligne("Premier temps enregistré", 32, VERT)
	elif avant > 0.0:
		_ligne("%s sur ton record" % Carnet.ecart(temps - avant), 30, ROSE)
	if med < 4:
		_ligne("%s sous %s" % [Carnet.MEDAILLES[med + 1], Carnet.ecrit(Niveau.MONDES[i].temps[med - 1])], 27, DORE)
	_tableau(i, rang)
	_liste.add_child(_plein("Rejouer", func(): recommencer.emit()))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	_liste.add_child(h)
	var l := [["Niveaux", func(): niveaux.emit()]]
	if i + 1 < Niveau.MONDES.size():
		l.append(["Niveau suivant", func(): jouer.emit(i + 1)])
	for q in l:
		var b := _bouton(q[0], q[1], 30)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 80
		h.add_child(b)


# ---------- dessins ----------

class Chrono extends Control:
	## Chiffres à largeur fixe : le temps ne danse pas.
	var police: Font
	var temps := 0.0
	var fige := false
	var _vu := -1

	func montrer(t: float) -> void:
		temps = t
		var c := int(t * 100.0)
		if c != _vu:
			_vu = c
			queue_redraw()

	func _draw() -> void:
		if not police:
			return
		var s := Carnet.ecrit(temps)
		var gros := 60
		var petit := 40
		var n := s.length()
		var l := 0.0
		for i in n:
			l += _pas(s[i], petit if i >= n - 3 else gros)
		var x := (size.x - l) * 0.5
		for passe in 2:
			var q := x
			for i in n:
				var t := petit if i >= n - 3 else gros
				var p := _pas(s[i], t)
				var w := police.get_string_size(s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, t).x
				var o := Vector2(q + (p - w) * 0.5, 56)
				if passe == 0:
					draw_string_outline(police, o + Vector2(0, 3), s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, t, 12, Color(0.08, 0.04, 0.18, 0.42))
				else:
					draw_string(police, o, s[i], HORIZONTAL_ALIGNMENT_LEFT, -1, t, CREME if i < n - 3 else Color(1, 0.98, 0.94, 0.78))
				q += p

	func _pas(c: String, t: int) -> float:
		return police.get_string_size("0" if c.is_valid_int() else c, HORIZONTAL_ALIGNMENT_LEFT, -1, t).x + 2.0


class Jauge extends Control:
	## La montée en un trait : lanternes, Bernard, fantôme du record.
	var marques: Array = []       # hauteurs des lanternes, de 0 à 1
	var allumees := 0
	var ici := 0.0
	var fantome := -1.0

	func regler(u: float, f: float, a: int) -> void:
		if absf(u - ici) > 0.002 or absf(f - fantome) > 0.002 or a != allumees:
			ici = u
			fantome = f
			allumees = a
			queue_redraw()

	func _draw() -> void:
		var h := size.y
		draw_line(Vector2(12, 0), Vector2(12, h), Color(0.06, 0.04, 0.14, 0.35), 8.0, true)
		draw_line(Vector2(12, h * (1.0 - ici)), Vector2(12, h), Color(CREME, 0.75), 4.0, true)
		for i in marques.size():
			draw_circle(Vector2(12, h * (1.0 - marques[i])), 5.5, DORE if i < allumees else Color(1, 1, 1, 0.45), true, -1.0, true)
		if fantome >= 0.0:
			draw_circle(Vector2(12, h * (1.0 - fantome)), 8, Color("9fe8ff", 0.75), true, -1.0, true)
		draw_circle(Vector2(12, h * (1.0 - ici)), 11, CREME, true, -1.0, true)
		draw_circle(Vector2(12, h * (1.0 - ici)), 7, CORAIL, true, -1.0, true)


class Tenu extends Control:
	## Recommencer : on garde le doigt dessus un court instant, pour ne jamais le faire par erreur.
	signal valide
	var u := 0.0
	var tenu := false

	func _gui_input(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			tenu = ev.pressed
			accept_event()

	func _process(dt: float) -> void:
		var v := clampf(u + (dt / 0.45 if tenu else -dt * 5.0), 0.0, 1.0)
		if v != u:
			u = v
			queue_redraw()
		if u >= 1.0:
			tenu = false
			u = 0.0
			valide.emit()

	func _draw() -> void:
		var c := size * 0.5
		var s := StyleBoxFlat.new()
		s.bg_color = NUIT
		s.set_corner_radius_all(28)
		s.border_color = Color(1, 1, 1, 0.13)
		s.set_border_width_all(2)
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		draw_arc(c, 16, deg_to_rad(-50), deg_to_rad(230), 28, CREME, 6.0, true)
		var p := c + Vector2(cos(deg_to_rad(-50)), sin(deg_to_rad(-50))) * 16
		draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 3), p + Vector2(7, 7), p + Vector2(4, -13)]), CREME)
		if u > 0.0:
			draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * u, 40, DORE, 7.0, true)


class Medaille extends Control:
	var rang := 0
	var r := 24.0

	func _init(rang_ := 0, r_ := 24.0) -> void:
		rang = rang_
		r = r_
		custom_minimum_size = Vector2(r, r) * 2.0
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func apparaitre() -> void:
		pivot_offset = Vector2(r, r)
		scale = Vector2.ZERO
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_property(self, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	func _draw() -> void:
		var c := size * 0.5
		var t: Color = Carnet.TEINTES[rang]
		if rang == 0:
			draw_arc(c, r * 0.8, 0, TAU, 32, Color(1, 1, 1, 0.35), r * 0.12, true)
			return
		if rang == 4:
			# diamant taillé
			var p := PackedVector2Array([Vector2(-0.55, -0.72), Vector2(0.55, -0.72), Vector2(0.98, -0.18), Vector2(0, 0.95), Vector2(-0.98, -0.18)])
			for i in p.size():
				p[i] = c + p[i] * r
			draw_colored_polygon(p, t)
			var m := [c + Vector2(-0.38, -0.18) * r, c + Vector2(0.38, -0.18) * r]
			draw_colored_polygon(PackedVector2Array([p[0], p[1], m[1], m[0]]), t.lightened(0.55))
			draw_colored_polygon(PackedVector2Array([m[0], m[1], p[3]]), t.lightened(0.25))
			draw_colored_polygon(PackedVector2Array([m[1], p[2], p[3]]), t.darkened(0.18))
			p.append(p[0])
			draw_polyline(p, Color(1, 1, 1, 0.8), r * 0.06, true)
			return
		draw_circle(c, r * 0.96, t.darkened(0.30), true, -1.0, true)
		draw_circle(c, r * 0.82, t, true, -1.0, true)
		draw_circle(c - Vector2(r, r) * 0.10, r * 0.62, t.lightened(0.18), true, -1.0, true)
		# une vague
		var v := PackedVector2Array()
		for i in 17:
			var u := i / 16.0
			v.append(c + Vector2((u - 0.5) * 1.1, 0.12 - 0.20 * sin(u * TAU * 1.0)) * r)
		draw_polyline(v, t.darkened(0.42), r * 0.16, true)


class Visee extends Control:
	## L'élastique sous le doigt : il dit la force, jamais où Bernard va tomber.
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
		var c := CREME.lerp(DORE, force)
		draw_arc(depart, 32, 0, TAU, 32, Color(1, 1, 1, 0.28), 4, true)
		draw_circle(depart, 10, Color(1, 1, 1, 0.40), true, -1.0, true)
		draw_line(depart, bout, Color(c, 0.45), 4 + 8 * force, true)
		draw_circle(bout, 28, Color(c, 0.30), true, -1.0, true)
		draw_circle(bout, 15, Color(c, 0.55), true, -1.0, true)


class Aide extends Control:
	## Doigt fantôme : montre le geste sans un mot de trop.
	func _process(_d: float) -> void:
		if modulate.a > 0.01:
			queue_redraw()

	func _draw() -> void:
		var u := fmod(Time.get_ticks_msec() / 1000.0, 2.4)
		var k := smoothstep(0.2, 1.1, u)
		var lache := u > 1.6
		var alpha := 1.0 - smoothstep(1.6, 2.1, u)
		var tire := Vector2(-90, 78) * k
		draw_line(Vector2.ZERO, tire, Color(1, 1, 1, 0.5 * alpha), 10, true)
		draw_circle(Vector2.ZERO, 14, Color(1, 1, 1, 0.5 * alpha), true, -1.0, true)
		draw_circle(tire, 40 if lache else 32, Color(1, 1, 1, 0.30 * alpha), true, -1.0, true)
		if not lache:
			draw_circle(tire, 24, Color(1, 1, 1, 0.92), true, -1.0, true)
