class_name Ui
extends CanvasLayer
## Toute l'interface. Une seule feuille ouverte à la fois, une seule fenêtre au premier plan.

const FOND := Color("1f1533")
const CARTE := Color("33244f")
const CLAIR := Color("4a3670")
const OR := Color("f6c560")
const CREME := Color("fff4e0")
const DOUX := Color("bfaedb")
const VERT := Color("5fd08a")
const ROUGE := Color("ff6b6b")
const ONGLETS_CONST := [["jeux", "Jeux"], ["verre", "Services"], ["deco", "Décors"]]

var jeu: Jeu
var racine := Control.new()
var bulles := Bulles.new()
var modale: Control = null
var police: FontVariation
var gras: FontVariation
var marges := MarginContainer.new()
var colonne := VBoxContainer.new()
var haut := VBoxContainer.new()
var bas := VBoxContainer.new()
var feuille: PanelContainer
var nav: HBoxContainer
var b_ouvrir: Button
var boutons_nav := {}
var cartes := {}                  # repères pour le tutoriel
var _l_argent: Label
var _l_rep: Label
var _l_heure: Label
var _l_clients: Label
var _l_etoiles: Label
var _l_trefles: Label
var _b_vit: Button
var _b_pause: Button
var _mission: Button
var _m_titre: Label
var _m_texte: Label
var _m_barre: ProgressBar
var _m_detail: VBoxContainer
var _avis: VBoxContainer
var _annonce: Label
var _argent_vu := 0.0
var _file: Array[Callable] = []
var _vivants: Array[Callable] = []
var _t := 0.0
var _onglet := {}
var _feuille_nom := ""
var _refaire := Callable()
var _pose_raison: Label
var _b_poser: Button
var _i := {}


func _ready() -> void:
	var tag := TextServerManager.get_primary_interface().name_to_tag("wght")
	police = FontVariation.new()
	police.base_font = load("res://assets/fonts/Fredoka.ttf")
	police.variation_opentype = {tag: 500}
	gras = FontVariation.new()
	gras.base_font = police.base_font
	gras.variation_opentype = {tag: 650}
	var th := Theme.new()
	th.default_font = police
	th.default_font_size = 26
	th.set_color("font_color", "Label", CREME)
	var sb := _boite(Color(1, 1, 1, 0.18), 4)
	sb.set_content_margin_all(3)
	th.set_stylebox("grabber", "VScrollBar", sb)
	th.set_stylebox("grabber_highlight", "VScrollBar", sb)
	th.set_stylebox("grabber_pressed", "VScrollBar", sb)
	th.set_stylebox("scroll", "VScrollBar", StyleBoxEmpty.new())
	racine.theme = th
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(racine)
	bulles.jeu = jeu
	bulles.police = gras
	racine.add_child(bulles)
	marges.set_anchors_preset(Control.PRESET_FULL_RECT)
	marges.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(marges)
	colonne.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marges.add_child(colonne)
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haut.add_theme_constant_override("separation", 8)
	colonne.add_child(haut)
	var vide := Control.new()
	vide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	colonne.add_child(vide)
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas.add_theme_constant_override("separation", 12)
	colonne.add_child(bas)
	_faire_haut()
	_faire_bas()
	get_viewport().size_changed.connect(_placer)
	_placer()
	a_jour()


func _placer() -> void:
	var m := Vector4(20, 20, 20, 20)
	if OS.has_feature("mobile"):
		var t := get_viewport().get_visible_rect().size
		var s := Vector2(DisplayServer.window_get_size())
		var r := DisplayServer.get_display_safe_area()
		var k := t.x / maxf(s.x, 1.0)
		m.y = maxf(m.y, r.position.y * k + 6)
		m.w = maxf(m.w, (s.y - r.end.y) * k + 16)
	for q in [["left", m.x], ["top", m.y], ["right", m.z], ["bottom", m.w]]:
		marges.add_theme_constant_override("margin_" + q[0], int(q[1]))


# ---------- petites pièces ----------

func icone(n: String) -> Texture2D:
	if not _i.has(n):
		_i[n] = load("res://assets/icones/%s.png" % n)
	return _i[n]


func _boite(c: Color, r := 22, bord := Color(0, 0, 0, 0), marge := 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	s.set_content_margin_all(marge)
	s.anti_aliasing = true
	if bord.a > 0:
		s.border_color = bord
		s.set_border_width_all(2)
	return s


func texte(t: String, taille := 26, c := CREME, fort := false, retour := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	if fort:
		l.add_theme_font_override("font", gras)
	if retour:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func image(tx: Texture2D, cote: float, c := Color.WHITE) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tx
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(cote, cote)
	r.modulate = c
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return r


func boutonner(b: Button, f: Callable, c := CLAIR, encre := CREME, r := 20, marge := 14) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	var n := _boite(c, r, Color(0, 0, 0, 0), marge)
	n.border_color = c.darkened(0.28)
	n.border_width_bottom = 5
	var a := _boite(c.lightened(0.14), r, Color(0, 0, 0, 0), marge)
	a.border_color = c.darkened(0.1)
	a.border_width_bottom = 2
	var d := _boite(c.darkened(0.45), r, Color(0, 0, 0, 0), marge)
	for e in ["normal", "hover"]:
		b.add_theme_stylebox_override(e, n)
	b.add_theme_stylebox_override("pressed", a)
	b.add_theme_stylebox_override("hover_pressed", a)
	b.add_theme_stylebox_override("disabled", d)
	for e in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(e, encre)
	b.add_theme_color_override("font_disabled_color", Color(encre, 0.45))
	for e in ["icon_normal_color", "icon_hover_color", "icon_pressed_color"]:
		b.add_theme_color_override(e, encre)
	b.add_theme_font_override("font", gras)
	b.pressed.connect(func():
		jeu.son.jouer("clic")
		f.call())


func bouton(t: String, f: Callable, ic := "", c := CLAIR, taille := 26) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_size_override("font_size", taille)
	if ic != "":
		b.icon = icone(ic)
		b.add_theme_constant_override("icon_max_width", int(taille * 1.25))
		b.add_theme_constant_override("h_separation", 10)
		if t == "":
			b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 72
	boutonner(b, f, c, Color("33204a") if c in [OR, VERT] else CREME)
	return b


func bandeau(c := FOND, r := 22, marge := 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _boite(Color(c, 0.94), r, Color(0, 0, 0, 0), marge))
	return p


func rang(sep := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


func pile(sep := 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return v


func ressort(parent: Control) -> void:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)


func barre(v: float, ma: float, c: Color, h := 12) -> ProgressBar:
	var b := ProgressBar.new()
	b.max_value = ma
	b.step = 0.0
	b.value = v
	b.show_percentage = false
	b.custom_minimum_size.y = h
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var f := _boite(c, h / 2, Color(0, 0, 0, 0), 0)
	b.add_theme_stylebox_override("fill", f)
	b.add_theme_stylebox_override("background", _boite(Color(0, 0, 0, 0.35), h / 2, Color(0, 0, 0, 0), 0))
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func carte(parent: Control, c := CARTE) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _boite(c, 20, Color(0, 0, 0, 0), 16))
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := pile()
	p.add_child(v)
	return v


func ligne(parent: Control, a: String, b: String, c := CREME, taille := 25) -> Label:
	var h := rang()
	h.add_child(texte(a, taille, DOUX))
	ressort(h)
	var l := texte(b, taille, c, true)
	h.add_child(l)
	parent.add_child(h)
	return l


func segments(parent: Control, noms: Array, actif: int, f: Callable) -> void:
	var h := rang(8)
	for i in noms.size():
		var b := bouton(noms[i], func(): f.call(i), "", OR if i == actif else CLAIR, 23)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size.y = 62
		b.clip_text = true
		h.add_child(b)
	parent.add_child(h)


# ---------- haut de l'écran ----------

func _faire_haut() -> void:
	var p := bandeau()
	haut.add_child(p)
	var v := pile(8)
	p.add_child(v)
	var h := rang(10)
	v.add_child(h)
	h.add_child(image(icone("piece"), 40, OR))
	_l_argent = texte("", 40, CREME, true)
	h.add_child(_l_argent)
	ressort(h)
	_l_heure = texte("", 28, CREME, true)
	h.add_child(_l_heure)
	_b_pause = bouton("", func():
		jeu.pause = not jeu.pause
		a_jour(), "pause", CLAIR, 24)
	_b_pause.custom_minimum_size = Vector2(66, 60)
	h.add_child(_b_pause)
	_b_vit = bouton("x1", func():
		jeu.vitesse = jeu.vitesse % 3 + 1
		jeu.pause = false
		a_jour(), "", CLAIR, 26)
	_b_vit.custom_minimum_size = Vector2(72, 60)
	h.add_child(_b_vit)
	var k := rang(8)
	v.add_child(k)
	for q in [["clients", DOUX], ["reputation", OR], ["etoile", OR], ["trefle", VERT]]:
		k.add_child(image(icone(q[0]), 26, q[1]))
		var l := texte("", 25, CREME)
		k.add_child(l)
		if q[0] != "trefle":
			ressort(k)
		match q[0]:
			"clients": _l_clients = l
			"reputation": _l_rep = l
			"etoile": _l_etoiles = l
			"trefle": _l_trefles = l
	# mission suivie
	_mission = Button.new()
	boutonner(_mission, func():
		_m_detail.visible = not _m_detail.visible
		a_jour(), Color("33244f"), CREME, 22, 0)
	_mission.mouse_filter = Control.MOUSE_FILTER_STOP
	haut.add_child(_mission)
	var mc := MarginContainer.new()
	for c in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + c, 14 if c != "bottom" else 18)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.set_anchors_preset(Control.PRESET_FULL_RECT)
	_mission.add_child(mc)
	mc.minimum_size_changed.connect(func(): _mission.custom_minimum_size.y = mc.get_combined_minimum_size().y)
	var mv := pile(6)
	mc.add_child(mv)
	var mh := rang(10)
	mv.add_child(mh)
	mh.add_child(image(icone("cible"), 34, OR))
	_m_texte = texte("", 27, CREME, true, true)
	mh.add_child(_m_texte)
	_m_titre = texte("", 25, OR, true)
	mh.add_child(_m_titre)
	_m_barre = barre(0, 1, OR, 10)
	mv.add_child(_m_barre)
	_m_detail = pile(8)
	_m_detail.visible = false
	mv.add_child(_m_detail)
	# les avis flottent : ils ne poussent jamais les autres panneaux
	var flot := Control.new()
	flot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haut.add_child(flot)
	_avis = pile(8)
	_avis.set_anchors_preset(Control.PRESET_TOP_WIDE)
	flot.add_child(_avis)
	_annonce = texte("", 58, CREME, true)
	_annonce.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_annonce.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_annonce.add_theme_color_override("font_outline_color", Color("3a1244"))
	_annonce.add_theme_constant_override("outline_size", 18)
	_annonce.anchor_right = 1.0
	_annonce.anchor_top = 0.36
	_annonce.anchor_bottom = 0.36
	_annonce.offset_left = 40
	_annonce.offset_right = -40
	_annonce.modulate.a = 0.0
	racine.add_child(_annonce)


func _faire_bas() -> void:
	b_ouvrir = bouton("Ouvrir les portes", func(): _demander_ouverture(), "porte", OR, 34)
	b_ouvrir.custom_minimum_size.y = 92
	bas.add_child(b_ouvrir)
	b_ouvrir.mouse_filter = Control.MOUSE_FILTER_STOP
	nav = rang(10)
	bas.add_child(nav)
	for q in [["construire", "Construire", func(): construire()], ["personnel", "Équipe", func(): personnel()], ["gestion", "Gestion", func(): gestion()], ["carnet", "Carnet", func(): carnet()]]:
		var b := Button.new()
		boutonner(b, func():
			if _feuille_nom == q[0]:
				fermer()
			else:
				q[2].call(), Color("2b1e47"), CREME, 22, 6)
		b.mouse_filter = Control.MOUSE_FILTER_STOP
		b.custom_minimum_size = Vector2(0, 112)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := pile(4)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		b.add_child(v)
		var im := image(icone(q[0]), 46, OR)
		im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(im)
		var l := texte(q[1], 23, CREME, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		nav.add_child(b)
		boutons_nav[q[0]] = b


func _demander_ouverture() -> void:
	var p := jeu.p
	var manque := ""
	if p.compte(Donnees.est_machine) + p.compte(Donnees.est_table) == 0:
		manque = "Il n'y a encore aucun jeu dans la salle."
	elif p.compte(func(i): return i == "caisse") == 0:
		manque = "Sans caisse, personne ne peut acheter de jetons."
	if manque != "":
		jeu.son.jouer("erreur")
		avis(manque, "mal")
		return
	jeu.ouvrir_portes()


func _process(dt: float) -> void:
	var p := jeu.p
	if absf(_argent_vu - p.argent) > 0.5:
		_argent_vu = lerpf(_argent_vu, p.argent, minf(1.0, dt * 9.0))
		if absf(_argent_vu - p.argent) < 1.0:
			_argent_vu = p.argent
		_l_argent.text = Donnees.euros(_argent_vu)
		_l_argent.add_theme_color_override("font_color", ROUGE if p.argent < 0 else CREME)
	_t -= dt
	if _t < 0.0:
		_t = 0.25
		_vite_a_jour()
	if modale == null and not _file.is_empty() and jeu.mode == "":
		var f: Callable = _file.pop_front()
		f.call()


func _vite_a_jour() -> void:
	var p := jeu.p
	_l_heure.text = p.texte_heure() if p.ouvert else "Nuit %d" % p.nuit
	_l_clients.text = str(p.clients.size()) if p.ouvert else "~%d" % int(p.attendus())
	_l_rep.text = "%d" % int(p.reputation)
	_l_etoiles.text = "%d / 6" % (6 if p.termine else p.chapitre)
	_l_trefles.text = str(p.trefles)
	_maj_mission()
	for f in _vivants:
		f.call()


func a_jour() -> void:
	var p := jeu.p
	b_ouvrir.visible = not p.ouvert and feuille == null and (jeu.tuto == null or jeu.tuto.etape < 0 or jeu.tuto.etape >= 7)
	_b_pause.visible = p.ouvert
	_b_vit.visible = p.ouvert
	_b_pause.icon = icone("jouer" if jeu.pause else "pause")
	_b_vit.text = "x%d" % jeu.vitesse
	_mission.visible = feuille == null or _feuille_nom in ["pose", "objet", "client"]
	for k in boutons_nav:
		boutons_nav[k].modulate = Color(1.25, 1.2, 1.35) if k == _feuille_nom else Color.WHITE
	_vite_a_jour()


func _but_texte(b: Array) -> String:
	return "%s / %s" % [_n(jeu.p.valeur_but(b[0])), _n(b[1])]


func _n(v: float) -> String:
	return Donnees.euros(v).trim_suffix(" €")


func _maj_mission() -> void:
	var p := jeu.p
	if p.termine:
		_m_texte.text = "Le palace est à toi. Relève les défis de la nuit."
		_m_titre.text = ""
		_m_barre.visible = false
	else:
		var ch: Dictionary = Donnees.CHAPITRES[p.chapitre]
		var suivi := -1
		for i in ch.buts.size():
			if not p.buts_faits.has(i):
				suivi = i
				break
		if suivi < 0:
			return
		var b: Array = ch.buts[suivi]
		_m_texte.text = b[2]
		_m_titre.text = _but_texte(b) if b[1] > 1 else ""
		_m_barre.visible = b[1] > 1
		_m_barre.max_value = b[1]
		_m_barre.value = p.valeur_but(b[0])
	if _m_detail.visible:
		for c in _m_detail.get_children():
			c.free()
		if not p.termine:
			var ch: Dictionary = Donnees.CHAPITRES[p.chapitre]
			_m_detail.add_child(texte("Chapitre %d : %s" % [p.chapitre + 1, ch.titre], 24, OR, true))
			for i in ch.buts.size():
				_coche(_m_detail, ch.buts[i][2], p.buts_faits.has(i), _but_texte(ch.buts[i]))
		if not p.defis.is_empty():
			_m_detail.add_child(texte("Défis de la nuit", 24, VERT, true))
			for d in p.defis:
				_defi(_m_detail, d)


func _coche(parent: Control, t: String, fait: bool, v := "") -> void:
	var h := rang(10)
	h.add_child(image(icone("valider" if fait else "cible"), 24, VERT if fait else DOUX))
	h.add_child(texte(t, 24, DOUX if fait else CREME, false, true))
	if not fait and v != "":
		h.add_child(texte(v, 22, DOUX))
	parent.add_child(h)


func _defi(parent: Control, d: Dictionary, final := false) -> void:
	var p := jeu.p
	var h := rang(8)
	var ok: bool = d.fait if final else (p.ouvert and p.valeur_defi(d.t) >= d.cible)
	h.add_child(image(icone("valider" if ok else ("fermer" if final else "cible")), 24, VERT if ok else DOUX))
	h.add_child(texte(Donnees.DEFIS[d.t] % int(d.cible), 24, CREME, false, true))
	if p.ouvert and not final:
		h.add_child(texte(_n(p.valeur_defi(d.t)), 22, DOUX))
	var vert := DOUX.darkened(0.4) if final and not ok else VERT
	h.add_child(texte("+%d" % int(d.prime), 24, vert, true))
	h.add_child(image(icone("trefle"), 22, vert))
	parent.add_child(h)


# ---------- messages ----------

func avis(t: String, genre := "info") -> void:
	while _avis.get_child_count() >= 3:
		_avis.get_child(0).free()
	var c: Color = {"bien": VERT, "mal": ROUGE}.get(genre, OR)
	var p := bandeau(FOND, 18, 12)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = c
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_width_left = 7
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(texte(t, 25, CREME, false, true))
	_avis.add_child(p)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func annonce(t: String, _ic := "") -> void:
	_annonce.text = t
	_annonce.pivot_offset = _annonce.size * 0.5
	_annonce.scale = Vector2.ONE * 0.6
	var tw := _annonce.create_tween()
	tw.set_parallel()
	tw.tween_property(_annonce, "modulate:a", 1.0, 0.25)
	tw.tween_property(_annonce, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.chain().tween_interval(1.6)
	tw.chain().tween_property(_annonce, "modulate:a", 0.0, 0.6)


# ---------- feuilles ----------

func ouverte() -> bool:
	return feuille != null


func fermer(garde_mode := false) -> void:
	if feuille:
		feuille.queue_free()
		bas.remove_child(feuille)
		feuille = null
	_vivants.clear()
	cartes.clear()
	_feuille_nom = ""
	_refaire = Callable()
	nav.visible = true
	if not garde_mode and jeu.mode != "":
		jeu.annuler_pose()
	if not garde_mode and jeu.salle:
		jeu.salle.sans_apercu()
	a_jour()


## Ouvre une feuille en bas ; onglets : [[icone, nom], ...]. remplir(boite, onglet)
func ouvrir_feuille(nom: String, titre: String, onglets: Array, remplir: Callable, part := 0.56, defile := true) -> void:
	var meme := _feuille_nom == nom
	fermer(nom in ["pose", "ailes"] or nom == "objet")
	_feuille_nom = nom
	feuille = bandeau(FOND, 28, 16)
	bas.add_child(feuille)
	bas.move_child(feuille, 0)
	var v := pile(10)
	feuille.add_child(v)
	var h := rang(12)
	v.add_child(h)
	h.add_child(texte(titre, 32, CREME, true, true))
	var x := bouton("", func():
		jeu.choix_client = null
		jeu.choix_objet = null
		fermer(), "fermer", CLAIR, 22)
	x.custom_minimum_size = Vector2(64, 58)
	h.add_child(x)
	cartes["fermer"] = x
	var o: int = _onglet.get(nom, 0)
	if onglets.size() > 0:
		o = mini(o, onglets.size() - 1)
		segments(v, onglets.map(func(q): return q[1]), o, func(i):
			_onglet[nom] = i
			ouvrir_feuille(nom, titre, onglets, remplir, part, defile))
	var boite := pile(10)
	if defile:
		var s := ScrollContainer.new()
		s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		s.custom_minimum_size.y = get_viewport().get_visible_rect().size.y * part - 160
		s.scroll_deadzone = 14
		v.add_child(s)
		s.add_child(boite)
	else:
		v.add_child(boite)
	_refaire = func():
		_vivants.clear()
		for c in boite.get_children():
			c.queue_free()
			boite.remove_child(c)
		remplir.call(boite, o)
		_vite_a_jour()
	_refaire.call()
	a_jour()
	if not meme:
		feuille.modulate.a = 0.0
		feuille.create_tween().tween_property(feuille, "modulate:a", 1.0, 0.14)


func refaire() -> void:
	if _refaire.is_valid():
		_refaire.call()


func accessible(chap: int) -> bool:
	return chap <= jeu.p.chapitre + 1 or jeu.p.termine


func construire() -> void:
	ouvrir_feuille("construire", "Construire", [["jeux", "Jeux"], ["verre", "Services"], ["deco", "Décors"], ["agrandir", "Agrandir"]], _remplir_construire)


func _remplir_construire(b: Control, o: int) -> void:
	var p := jeu.p
	if o == 3:
		var v := carte(b)
		v.add_child(texte("Ajouter une aile", 30, OR, true))
		v.add_child(texte("36 cases de plus. La salle peut compter jusqu'à 20 ailes. Tu en as %d." % p.ailes.size(), 25, CREME, false, true))
		var plein := p.ailes_possibles().is_empty()
		var k := bouton("Choisir l'emplacement : " + Donnees.euros(p.prix_aile()) if not plein else "La salle est au maximum", func(): jeu.mode_ailes(), "agrandir", OR, 27)
		k.disabled = plein
		cartes["aile"] = k
		v.add_child(k)
		return
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(g)
	var cat: String = ["jeux", "services", "deco"][o]
	for id in Donnees.OBJETS:
		var d: Dictionary = Donnees.OBJETS[id]
		if d.cat != cat:
			continue
		var ok := accessible(d.chap)
		var c := Button.new()
		boutonner(c, func():
			if ok:
				jeu.commencer_pose(id)
			else:
				avis("Se débloque au chapitre %d." % d.chap), CARTE if ok else Color("261a3c"), CREME, 20, 8)
		c.custom_minimum_size = Vector2(0, 224)
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(c)
		cartes[id] = c
		var v := pile(0)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.offset_top = 6
		v.offset_bottom = -10
		c.add_child(v)
		var im := image(load("res://assets/vignettes/%s.png" % id), 128, Color.WHITE if ok else Color(0.30, 0.24, 0.46))
		im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		v.add_child(im)
		var n := texte(d.nom, 21, CREME if ok else DOUX, true)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n.size_flags_vertical = Control.SIZE_EXPAND_FILL
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.add_theme_constant_override("line_spacing", -4)
		v.add_child(n)
		var l := texte(Donnees.euros(p.prix(id)) if ok else "Chapitre %d" % d.chap, 23, OR, true)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		if ok:
			_vivants.append(func(): l.add_theme_color_override("font_color", OR if p.argent >= p.prix(id) else ROUGE))


func barre_pose() -> void:
	var id: String = jeu.pose.id
	var d := Donnees.objet(id)
	ouvrir_feuille("pose", ("Déplacer : " if jeu.pose.objet else "") + d.nom, [], func(b, _o):
		var h := rang(14)
		b.add_child(h)
		h.add_child(image(load("res://assets/vignettes/%s.png" % id), 110))
		var v := pile(4)
		h.add_child(v)
		v.add_child(texte(d.desc, 24, DOUX, false, true))
		_pose_raison = texte("", 25, VERT, true, true)
		v.add_child(_pose_raison)
		var k := rang(10)
		b.add_child(k)
		var a := bouton("Tourner", func(): jeu.tourner(), "tourner", CLAIR, 26)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_child(a)
		cartes["tourner"] = a
		_b_poser = bouton("Poser ici" if jeu.pose.objet else "Poser  " + Donnees.euros(jeu.p.prix(id)), func(): jeu.valider_pose(), "valider", VERT, 28)
		_b_poser.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_b_poser.size_flags_stretch_ratio = 1.5
		k.add_child(_b_poser)
		cartes["poser"] = _b_poser, 0.3, false)
	nav.visible = false
	maj_pose()


func maj_pose() -> void:
	if _feuille_nom != "pose" or not is_instance_valid(_pose_raison):
		return
	var ok: bool = jeu.pose.raison == ""
	_pose_raison.text = "Fais glisser l'objet, ou touche le sol." if ok else jeu.pose.raison
	_pose_raison.add_theme_color_override("font_color", VERT if ok else ROUGE)
	_b_poser.modulate.a = 1.0 if ok else 0.5


func barre_ailes() -> void:
	ouvrir_feuille("ailes", "Agrandir la salle", [], func(b, _o):
		b.add_child(texte("Touche une zone dorée. Prix : %s." % Donnees.euros(jeu.p.prix_aile()), 26, CREME, false, true)), 0.3, false)
	nav.visible = false


func demander_aile(a: Vector2i) -> void:
	var p := jeu.p
	if p.argent < p.prix_aile():
		jeu.son.jouer("erreur")
		avis("Il te faut %s." % Donnees.euros(p.prix_aile()), "mal")
		return
	question("Construire cette aile ?", "Elle coûte %s." % Donnees.euros(p.prix_aile()), "Construire", func():
		p.acheter_aile(a)
		jeu.son.jouer("poser")
		jeu.fete(Salle.monde(Vector2(a * 6) + Vector2(3, 3)))
		jeu.sauver()
		if p.ailes_possibles().is_empty():
			fermer()
		else:
			jeu.salle.montrer_ailes(p, true)
			refaire())


func panneau_objet(o: Partie.Objet) -> void:
	var p := jeu.p
	var d := Donnees.objet(o.id)
	ouvrir_feuille("objet", "%s  %s" % [d.nom, "★".repeat(o.niveau) if o.niveau > 1 else ""], [], func(b, _x):
		if not p.objets.has(o):
			return
		var h := rang(14)
		b.add_child(h)
		h.add_child(image(load("res://assets/vignettes/%s.png" % o.id), 110))
		var v := pile(4)
		h.add_child(v)
		if d.has("beaute"):
			v.add_child(texte(d.desc, 24, DOUX, false, true))
			ligne(v, "Beauté", "+%d" % d.beaute)
		elif d.cat == "jeux" or d.has("tarif"):
			var l1 := ligne(v, "Cette nuit", "")
			var l2 := ligne(v, "Depuis toujours", "")
			var l3 := ligne(v, "Mise" if d.cat == "jeux" else "Prix", Donnees.euros(p.mise_de(o) if d.cat == "jeux" else float(d.tarif)))
			_vivants.append(func():
				l1.text = Donnees.euros(o.gain_nuit)
				l1.add_theme_color_override("font_color", VERT if o.gain_nuit >= 0 else ROUGE)
				l2.text = Donnees.euros(o.gain_total)
				if d.cat == "jeux":
					l3.text = Donnees.euros(p.mise_de(o)))
			if o.id == "mega":
				ligne(v, "Jackpot", Donnees.euros(o.pot), OR)
		else:
			v.add_child(texte(d.desc, 24, DOUX, false, true))
		if d.has("staff") and p.nb(d.staff) < p.postes(d.staff):
			var k := bouton("Il manque un %s. Recruter" % Donnees.METIERS[d.staff].nom.to_lower(), func():
				_onglet["personnel"] = 1
				personnel(), "personnel", ROUGE, 24)
			b.add_child(k)
		if o.panne:
			var k := bouton("En panne. Réparer : %s" % Donnees.euros(p.prix_reparation(o)), func():
				if p.reparer(o):
					jeu.son.jouer("repare")
					jeu.sauver()
				panneau_objet(o), "cle", ROUGE, 25)
			b.add_child(k)
		if d.cat == "jeux":
			segments(b, Donnees.NIVEAUX_MISE.map(func(q): return q[0]), o.mise, func(i):
				o.mise = i
				refaire())
			if d["var"] != "rake":
				segments(b, Donnees.REGLAGES.map(func(q): return q[0]), o.reglage, func(i):
					o.reglage = i
					refaire())
				b.add_child(texte(["Les clients gagnent plus, ils repartent contents.", "Un juste milieu.", "Rapporte plus, mais fâche les clients et intrigue l'inspectrice."][o.reglage], 23, DOUX, false, true))
		var k := rang(10)
		b.add_child(k)
		if not d.has("beaute") and o.niveau < 3 and not o.id in ["caisse", "wc", "distributeur"]:
			var a := bouton(Donnees.euros(p.prix_amelioration(o)), func():
				if p.ameliorer(o):
					jeu.son.jouer("succes")
					jeu.fete(jeu.centre(o))
					jeu.sauver()
					panneau_objet(o)
				else:
					jeu.son.jouer("erreur")
					avis("Pas assez d'argent pour l'améliorer.", "mal"), "ameliorer", OR, 25)
			a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			k.add_child(a)
			_vivants.append(func(): a.modulate.a = 1.0 if p.argent >= p.prix_amelioration(o) else 0.5)
		var m := bouton("Déplacer", func(): jeu.commencer_pose(o.id, o), "deplacer", CLAIR, 24)
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_child(m)
		var w := bouton(Donnees.euros(p.valeur(o)), func():
			question("Vendre ?", "%s te rapportera %s." % [d.nom, Donnees.euros(p.valeur(o))], "Vendre", func():
				p.vendre(o)
				jeu.choix_objet = null
				jeu.son.jouer("vendre")
				fermer()
				jeu.sauver()), "vendre", CLAIR, 24)
		w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		k.add_child(w), 0.4, false)
	jeu.choix_objet = o
	jeu.salle.surligner(o.id, o.x, o.y, o.r)
	jeu.tuto.vu("objet")


func panneau_client(c: Partie.Client) -> void:
	var p := jeu.p
	ouvrir_feuille("client", c.nom, [], func(b, _o):
		b.add_child(texte("%s   %s" % [Donnees.CLIENTS[c.genre].nom, "Repéré !" if c.repere else ""], 25, ROUGE if c.repere else OR, true))
		var t := texte("", 28, CREME, false, true)
		b.add_child(t)
		var h := rang(12)
		b.add_child(h)
		h.add_child(image(icone("coeur"), 28, Color("ff6fa3")))
		var hu := barre(c.humeur, 100, Color("ff6fa3"), 14)
		h.add_child(hu)
		var l := ligne(b, "Dans ses poches", "")
		var g := ligne(b, "Parties gagnées", "")
		b.add_child(texte("La chance normale : une partie sur deux aux tables, une sur quatre aux machines.", 22, DOUX, false, true))
		_vivants.append(func():
			t.text = "« %s »" % c.pensee
			hu.value = c.humeur
			l.text = Donnees.euros(c.argent)
			g.text = "%d sur %d" % [c.gagnees, c.parties]
			if c.retire:
				jeu.choix_client = null
				fermer())
		if p.chapitre >= 1 or c.repere:
			var k := bouton("Expulser pour triche", func():
				var ok := p.expulser(c)
				jeu.choix_client = null
				fermer()
				if ok:
					jeu.vibrer(40), "oeil", ROUGE if c.repere else CLAIR, 26)
			b.add_child(k)
			cartes["expulser"] = k, 0.34, false)
	jeu.choix_client = c
	jeu.tuto.vu("client")


func personnel() -> void:
	ouvrir_feuille("personnel", "Équipe", [["", "Mon équipe (%d)" % jeu.p.employes.size()], ["", "Recruter"]], _remplir_personnel)


func _remplir_personnel(b: Control, o: int) -> void:
	var p := jeu.p
	if o == 1:
		for m in Donnees.METIERS:
			var d: Dictionary = Donnees.METIERS[m]
			var ok := accessible(d.chap)
			var v := carte(b, CARTE if ok else Color("261a3c"))
			var h := rang(12)
			v.add_child(h)
			h.add_child(image(icone("clients"), 48, d.couleur.lightened(0.25)))
			var w := pile(2)
			h.add_child(w)
			w.add_child(texte(d.nom, 27, CREME, true))
			w.add_child(texte(d.desc, 22, DOUX, false, true))
			if not ok:
				h.add_child(texte("Chapitre %d" % d.chap, 23, OR, true))
				continue
			var k := bouton(Donnees.euros(d.prime), func():
				if p.recruter(m):
					jeu.son.jouer("jetons")
					jeu.sauver()
					refaire()
				else:
					jeu.son.jouer("erreur")
					avis("Pas assez d'argent.", "mal"), "plus", OR, 25)
			cartes["r_" + m] = k
			h.add_child(k)
			var n := p.nb(m)
			var po := p.postes(m)
			var info := "Tu en as %d.  Salaire : %s par nuit." % [n, Donnees.euros(d.salaire * [0.8, 1.0, 1.3][p.politique])]
			if po > 0:
				info = "Postes tenus : %d sur %d.  Salaire : %s." % [mini(n, po), po, Donnees.euros(d.salaire * [0.8, 1.0, 1.3][p.politique])]
			v.add_child(texte(info, 22, ROUGE if po > n else DOUX, false, true))
		return
	var s := carte(b)
	s.add_child(texte("Salaires", 26, OR, true))
	segments(s, ["Serrés", "Corrects", "Généreux"], p.politique, func(i):
		p.politique = i
		jeu.sauver()
		refaire())
	var tot := 0.0
	for e in p.employes:
		tot += p.salaire(e)
	ligne(s, "Total par nuit", Donnees.euros(tot))
	if p.employes.is_empty():
		b.add_child(texte("Personne pour l'instant. Passe par Recruter.", 25, DOUX, false, true))
	for e in p.employes:
		var v := carte(b)
		var h := rang(10)
		v.add_child(h)
		h.add_child(image(icone("clients"), 44, Donnees.METIERS[e.metier].couleur.lightened(0.25)))
		var w := pile(2)
		h.add_child(w)
		w.add_child(texte("%s  %s" % [e.nom, "★".repeat(e.niveau)], 26, CREME, true))
		w.add_child(texte(Donnees.METIERS[e.metier].nom, 22, DOUX))
		if e.niveau < 3:
			h.add_child(bouton(Donnees.euros(p.prix_formation(e)), func():
				if p.former(e):
					jeu.son.jouer("succes")
					refaire()
				else:
					jeu.son.jouer("erreur")
					avis("Pas assez d'argent pour le former.", "mal"), "ameliorer", OR, 23))
		var r := bouton("", func():
			question("Renvoyer %s ?" % e.nom, "Son poste sera vide dès maintenant.", "Renvoyer", func():
				p.renvoyer(e)
				personnel()), "fermer", CLAIR, 20)
		r.custom_minimum_size.x = 60
		h.add_child(r)
		var q := rang(10)
		q.add_child(texte("Moral", 22, DOUX))
		q.add_child(barre(e.moral, 100, VERT if e.moral > 45 else (OR if e.moral > 25 else ROUGE), 12))
		v.add_child(q)


func gestion() -> void:
	var l := [["", "Argent"], ["", "Pub"], ["", "Talents"], ["", "Salle"]]
	if jeu.p.termine or not jeu.p.villes_finies.is_empty() or jeu.p.ville > 0:
		l.append(["", "Voyage"])
	ouvrir_feuille("gestion", "Gestion", l, _remplir_gestion, 0.6)


func _bilan(v: Control, r: Dictionary) -> void:
	for q in [["Machines", "machines"], ["Tables", "tables"], ["Bar et services", "services"], ["Divers", "divers"]]:
		if absf(r.get(q[1], 0.0)) >= 1.0:
			ligne(v, q[0], ("+" if r[q[1]] > 0 else "") + Donnees.euros(r[q[1]]), VERT if r[q[1]] > 0 else ROUGE)
	for q in [["Salaires", "salaires"], ["Entretien", "entretien"], ["Remboursement", "pret"], ["Vol dans la nuit", "vol"]]:
		if r.get(q[1], 0.0) >= 1.0:
			ligne(v, q[0], "-" + Donnees.euros(r[q[1]]), ROUGE)


func _remplir_gestion(b: Control, o: int) -> void:
	var p := jeu.p
	match o:
		0:
			if p.historique.size() > 0:
				var v := carte(b)
				v.add_child(texte("Bénéfice par nuit", 26, OR, true))
				v.add_child(Courbe.new(p.historique))
				ligne(v, "Meilleure nuit", Donnees.euros(p.stats.record))
			var c := carte(b)
			c.add_child(texte("Coffre et sécurité", 26, OR, true))
			ligne(c, "Argent protégé la nuit", Donnees.euros(p.capacite_coffre()), VERT if p.argent <= p.capacite_coffre() else ROUGE)
			ligne(c, "Surveillance", "%d" % int(p.surveillance()))
			var h := rang(12)
			h.add_child(texte("Soupçons", 25, DOUX))
			h.add_child(barre(p.soupcons, 100, VERT if p.soupcons < 30 else (OR if p.soupcons < 55 else ROUGE), 14))
			c.add_child(h)
			var d := carte(b)
			d.add_child(texte("La banque", 26, OR, true))
			if p.dette > 0.0:
				ligne(d, "Reste à rendre", Donnees.euros(p.dette), ROUGE)
				ligne(d, "Chaque nuit", Donnees.euros(p.rembours))
				var k := bouton("Tout rembourser", func():
					if p.rembourser_tout():
						jeu.son.jouer("vendre")
						jeu.sauver()
						refaire()
					else:
						avis("Pas assez d'argent.", "mal"), "piece", CLAIR, 25)
				d.add_child(k)
			else:
				d.add_child(texte("Emprunter %s, à rendre en 12 nuits avec 10 %% d'intérêt." % Donnees.euros(p.emprunt_possible()), 24, CREME, false, true))
				d.add_child(bouton("Emprunter", func():
					p.emprunter()
					jeu.son.jouer("jetons")
					jeu.sauver()
					refaire(), "piece", CLAIR, 25))
		1:
			for i in Donnees.PUBS.size():
				var d: Dictionary = Donnees.PUBS[i]
				var ok := accessible(d.chap)
				var v := carte(b, CARTE if ok else Color("261a3c"))
				var h := rang(12)
				v.add_child(h)
				var w := pile(2)
				h.add_child(w)
				w.add_child(texte(d.nom, 27, CREME, true))
				w.add_child(texte(d.desc, 23, DOUX, false, true))
				if not ok:
					h.add_child(texte("Chapitre %d" % d.chap, 23, OR, true))
				elif p.pub_active(i):
					h.add_child(texte("En cours", 25, VERT, true))
				else:
					h.add_child(bouton(Donnees.euros(d.prix), func():
						if p.lancer_pub(i):
							jeu.son.jouer("succes")
							jeu.sauver()
							refaire()
						else:
							jeu.son.jouer("erreur")
							avis("Pas assez d'argent.", "mal"), "", OR, 25))
		2:
			var t := rang(10)
			t.add_child(image(icone("trefle"), 34, VERT))
			t.add_child(texte("%d trèfle%s. On en gagne en réussissant les défis de la nuit." % [p.trefles, "s" if p.trefles > 1 else ""], 24, CREME, false, true))
			b.add_child(t)
			for k in Donnees.TALENTS:
				var d: Dictionary = Donnees.TALENTS[k]
				var n: int = p.talents.get(k, 0)
				var v := carte(b)
				var h := rang(12)
				v.add_child(h)
				var w := pile(2)
				h.add_child(w)
				var q := rang(6)
				q.add_child(texte(d.nom, 26, CREME, true))
				for i in 3:
					q.add_child(image(icone("etoile"), 20, OR if i < n else Color(1, 1, 1, 0.15)))
				w.add_child(q)
				w.add_child(texte(d.desc + " par niveau", 22, DOUX, false, true))
				if n < 3:
					var a := bouton(str(Donnees.PRIX_TALENT[n]), func():
						if p.apprendre(k):
							jeu.son.jouer("succes")
							jeu.sauver()
							refaire()
						else:
							jeu.son.jouer("erreur")
							avis("Il te faut plus de trèfles.", "mal"), "trefle", VERT, 26)
					a.modulate.a = 1.0 if p.trefles >= Donnees.PRIX_TALENT[n] else 0.45
					h.add_child(a)
		3:
			var v := carte(b)
			v.add_child(texte("État de la salle", 26, OR, true))
			ligne(v, "Ambiance", "%d" % int(p.ambiance))
			ligne(v, "Propreté", "%d %%" % int(p.proprete))
			ligne(v, "Clients attendus", "%d" % int(p.attendus()))
			b.add_child(texte("Moquette", 26, OR, true))
			for i in Donnees.TAPIS.size():
				var d: Dictionary = Donnees.TAPIS[i]
				var c := carte(b)
				var h := rang(14)
				c.add_child(h)
				for q in [d.a, d.b, d.c]:
					var r := Panel.new()
					r.add_theme_stylebox_override("panel", _boite(q, 14))
					r.custom_minimum_size = Vector2(30, 44)
					h.add_child(r)
				var w := pile(0)
				h.add_child(w)
				w.add_child(texte(d.nom, 26, CREME, true))
				w.add_child(texte("Ambiance +%d" % d.beaute, 22, DOUX))
				if p.tapis == i:
					h.add_child(texte("Posée", 25, VERT, true))
				else:
					var a := p.tapis_acquis.has(i)
					h.add_child(bouton("Poser" if a else Donnees.euros(d.prix), func():
						if not a and p.argent < d.prix:
							jeu.son.jouer("erreur")
							avis("Pas assez d'argent.", "mal")
							return
						if not a:
							p.argent -= d.prix
							p.tapis_acquis.append(i)
						p.tapis = i
						p.recalculer()
						jeu.tout_redessiner()
						jeu.son.jouer("poser")
						jeu.sauver()
						refaire(), "", OR, 25))
		4:
			b.add_child(texte("Ouvre un nouveau casino ailleurs. Tes trèfles et tes talents te suivent, le reste recommence.", 24, CREME, false, true))
			for i in Donnees.VILLES.size():
				var d: Dictionary = Donnees.VILLES[i]
				var c := carte(b)
				var h := rang(12)
				c.add_child(h)
				var w := pile(2)
				h.add_child(w)
				w.add_child(texte(d.nom + ("  ★" if p.villes_finies.has(i) or (p.ville == i and p.termine) else ""), 27, CREME, true))
				w.add_child(texte(d.desc, 23, DOUX, false, true))
				if p.ville == i:
					h.add_child(texte("Tu es ici", 24, VERT, true))
				elif p.termine and not p.ouvert:
					h.add_child(bouton("Partir", func():
						question("Partir pour %s ?" % d.nom, "Le casino actuel sera vendu. Tu gardes trèfles et talents.", "Partir", func(): jeu.voyager(i)), "", OR, 25))


func carnet() -> void:
	ouvrir_feuille("carnet", "Carnet", [["", "Histoire"], ["", "Aide"], ["", "Réglages"]], _remplir_carnet, 0.6)


func _remplir_carnet(b: Control, o: int) -> void:
	var p := jeu.p
	match o:
		0:
			for i in Donnees.CHAPITRES.size():
				var ch: Dictionary = Donnees.CHAPITRES[i]
				var fait := i < p.chapitre or p.termine
				var ici := i == p.chapitre and not p.termine
				var v := carte(b, CARTE if fait or ici else Color("261a3c"))
				var h := rang(10)
				v.add_child(h)
				h.add_child(image(icone("etoile" if fait else ("cible" if ici else "cadenas")), 32, OR if fait or ici else DOUX))
				h.add_child(texte("%d. %s" % [i + 1, ch.titre if fait or ici else "..."], 27, CREME if fait or ici else DOUX, true, true))
				if ici:
					for k in ch.buts.size():
						_coche(v, ch.buts[k][2], p.buts_faits.has(k), _but_texte(ch.buts[k]))
			var s := carte(b)
			s.add_child(texte("Souvenirs", 26, OR, true))
			ligne(s, "Clients reçus", _n(p.stats.servis))
			ligne(s, "Tricheurs attrapés", _n(p.stats.tricheurs))
			ligne(s, "Flambeurs ravis", _n(p.stats.flambeurs))
			ligne(s, "Plus belle nuit", Donnees.euros(p.stats.record))
		1:
			for g in Donnees.GUIDE:
				var v := carte(b)
				v.add_child(texte(g[0], 27, OR, true))
				v.add_child(texte(g[1], 24, CREME, false, true))
		2:
			for q in [["Sons", "sons", "volume_sons"], ["Musique", "musique", "volume_musique"]]:
				var v := carte(b)
				v.add_child(texte(q[0], 26, OR, true))
				segments(v, ["Coupé", "Doux", "Normal", "Fort"], int(round(float(jeu.reglages[q[1]]) * 3.0)), func(i):
					jeu.reglages[q[1]] = [0.0, 0.35, 0.7, 1.0][i]
					jeu.son.set(q[2], jeu.reglages[q[1]])
					jeu.sauver()
					refaire())
			b.add_child(bouton("Revoir les conseils de Basile", func():
				p._declics.clear()
				avis("Basile te reparlera au bon moment.", "bien"), "carnet", CLAIR, 25))
			b.add_child(bouton("Nouvelle partie", func():
				question("Tout recommencer ?", "Ta partie actuelle sera effacée pour de bon.", "Effacer", func(): jeu.recommencer()), "tourner", CLAIR, 25))


# ---------- fenêtres au premier plan ----------

func _voile(sombre := 0.55) -> Control:
	fermer_modale()
	var v := ColorRect.new()
	v.color = Color(0.05, 0.02, 0.10, sombre)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.add_child(v)
	modale = v
	v.modulate.a = 0.0
	v.create_tween().tween_property(v, "modulate:a", 1.0, 0.18)
	return v


func fermer_modale() -> void:
	if modale:
		modale.queue_free()
		modale = null


func _fenetre(v: Control, y := 0.5) -> VBoxContainer:
	var c := MarginContainer.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	for q in ["left", "right"]:
		c.add_theme_constant_override("margin_" + q, 34)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(c)
	var p := bandeau(FOND, 32, 26)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).bg_color.a = 1.0
	(p.get_theme_stylebox("panel") as StyleBoxFlat).border_color = Color(OR, 0.5)
	(p.get_theme_stylebox("panel") as StyleBoxFlat).set_border_width_all(2)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER if y == 0.5 else Control.SIZE_SHRINK_END
	if y != 0.5:
		c.add_theme_constant_override("margin_bottom", 70)
	c.add_child(p)
	var b := pile(14)
	p.add_child(b)
	return b


func question(titre: String, t: String, oui: String, f: Callable) -> void:
	var b := _fenetre(_voile())
	b.add_child(texte(titre, 34, OR, true, true))
	b.add_child(texte(t, 27, CREME, false, true))
	var h := rang(12)
	b.add_child(h)
	var n := bouton("Non", func(): fermer_modale(), "", CLAIR, 28)
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	var k := bouton(oui, func():
		fermer_modale()
		f.call(), "", OR, 28)
	k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(k)


func menu_quitter() -> void:
	question("Quitter le palace ?", "Ta partie est sauvegardée.", "Quitter", func():
		jeu.sauver()
		get_tree().quit())


func accueil() -> void:
	## La salle se dévoile, le titre brille, et on touche pour entrer.
	var v := _voile(0.0)
	marges.modulate.a = 0.0
	var t := pile(4)
	t.anchor_right = 1.0
	t.anchor_top = 0.15
	t.anchor_bottom = 0.15
	v.add_child(t)
	var a := texte("MINUIT", 124, Color("ffe6ae"), true)
	var b := texte("PALACE", 92, Color("ff7db4"), true)
	for l in [a, b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_outline_color", Color("3a1244"))
		l.add_theme_constant_override("outline_size", 26)
		l.custom_minimum_size.y = 96
		t.add_child(l)
	var s := texte("Touche pour entrer" if jeu.nouveau else "Touche pour reprendre la nuit %d" % jeu.p.nuit, 34, CREME, true)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.add_theme_color_override("font_outline_color", Color("2a1238"))
	s.add_theme_constant_override("outline_size", 14)
	s.anchor_right = 1.0
	s.anchor_top = 0.86
	s.anchor_bottom = 0.86
	v.add_child(s)
	var tw := s.create_tween().set_loops()
	tw.tween_property(s, "modulate:a", 0.35, 0.9)
	tw.tween_property(s, "modulate:a", 1.0, 0.9)
	v.gui_input.connect(func(e):
		if e is InputEventScreenTouch and e.pressed or e is InputEventMouseButton and e.pressed:
			if modale != v:
				return
			fermer_modale()
			jeu.son.jouer("ouverture")
			marges.create_tween().tween_property(marges, "modulate:a", 1.0, 0.5)
			if jeu.p.nuit == 1 and jeu.reglages.tuto == 0:
				recit_chapitre()
				_file.append(func(): jeu.tuto.commencer())
			else:
				jeu.tuto.commencer())


func recit_chapitre() -> void:
	var p := jeu.p
	var r: Array = Donnees.CHAPITRES[p.chapitre].recit
	if p.ville > 0:
		r = Jeu.RECITS_VILLE[p.ville] if p.chapitre == 0 else [["basile", "On connaît la musique, patron. Chapitre %d : %s." % [p.chapitre + 1, Donnees.CHAPITRES[p.chapitre].titre]]]
	parler(r)


## Répliques : [[personnage, texte], ...]
func parler(l: Array) -> void:
	for q in l:
		_file.append(func(): _replique(q[0], q[1]))


func _perso(b: Control, qui: String) -> void:
	var d: Dictionary = Donnees.PERSOS[qui]
	var h := rang(16)
	b.add_child(h)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", _boite(Color("54397f"), 30, Color(OR, 0.6), 6))
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(cadre)
	cadre.add_child(image(load("res://assets/portraits/%s.png" % qui), 170))
	var v := pile(0)
	v.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(v)
	v.add_child(texte(d.nom, 36, OR, true, true))
	v.add_child(texte(d.role, 25, DOUX, false, true))


func _replique(qui: String, t: String) -> void:
	var v := _voile(0.35)
	var b := _fenetre(v, 1.0)
	_perso(b, qui)
	var l := texte(t, 31, CREME, false, true)
	b.add_child(l)
	var s := texte("Toucher pour continuer", 22, DOUX)
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_child(s)
	l.visible_ratio = 0.0
	var tw := l.create_tween()
	tw.tween_property(l, "visible_ratio", 1.0, t.length() * 0.022)
	var suite := func(e):
		if e is InputEventScreenTouch and e.pressed and modale == v:
			if l.visible_ratio < 1.0:
				tw.kill()
				l.visible_ratio = 1.0
			else:
				jeu.son.jouer("clic")
				fermer_modale()
	v.gui_input.connect(suite)
	b.get_parent().mouse_filter = Control.MOUSE_FILTER_IGNORE


func decision(e: Dictionary, direct := false) -> void:
	if modale != null:
		if not direct:
			_file.append(func(): decision(e))
		return
	jeu.son.jouer("carte")
	var v := _voile(0.5)
	var b := _fenetre(v)
	_perso(b, e.qui)
	b.add_child(texte(e.texte, 29, CREME, false, true))
	for c in e.choix:
		var k := bouton(c[0], func():
			var l := jeu.p.appliquer(c[1])
			fermer_modale()
			_suites(e.qui, c[2], l), "", CLAIR, 27)
		k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		k.custom_minimum_size.y = 84
		b.add_child(k)


func _suites(qui: String, t: String, l: Array) -> void:
	var v := _voile(0.5)
	var b := _fenetre(v)
	b.add_child(texte(t, 30, CREME, false, true))
	for q in l:
		b.add_child(texte(q, 27, ROUGE if q.contains("-") and not q.contains("Soupçons -") or q.contains("Soupçons +") or q.begins_with("Raté") or q.begins_with("Amende") else VERT, true, true))
	var k := bouton("Continuer", func():
		fermer_modale()
		if not jeu.p.ouvert:
			jeu.sauver(), "", OR, 28)
	b.add_child(k)


func rapport(r: Dictionary) -> void:
	_file.push_front(func(): _rapport(r))
	_file.append(func():
		var e := jeu.p.tirer_evenement()
		if not e.is_empty():
			decision(e))


func _rapport(r: Dictionary) -> void:
	var p := jeu.p
	jeu.son.jouer("succes" if r.total >= 0 else "erreur")
	var b := _fenetre(_voile(0.62))
	var h := rang(10)
	b.add_child(h)
	h.add_child(texte("Nuit %d" % r.nuit, 34, OR, true, true))
	h.add_child(texte("%d clients" % r.clients, 26, DOUX))
	var t := texte("", 62, VERT if r.total >= 0 else ROUGE, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(t)
	t.create_tween().tween_method(func(x): t.text = ("+" if r.total >= 0 else "") + Donnees.euros(x), 0.0, r.total, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	var c := carte(b)
	_bilan(c, r)
	if r.has("secours"):
		ligne(c, "Prêt de secours", "+" + Donnees.euros(r.secours), OR)
	var m := rang(12)
	m.add_child(image(icone("coeur"), 30, Color("ff6fa3")))
	m.add_child(texte("Satisfaction", 25, DOUX))
	m.add_child(barre(r.satisfaction, 100, Color("ff6fa3"), 14))
	m.add_child(texte("%d" % int(r.satisfaction), 25, CREME, true))
	b.add_child(m)
	var d := carte(b)
	d.add_child(texte("Défis", 25, VERT, true))
	for q in r.defis:
		_defi(d, q, true)
	if p.historique.size() > 2:
		b.add_child(Courbe.new(p.historique))
	var conseil := _conseil(r)
	if conseil != "":
		b.add_child(texte("Basile : « %s »" % conseil, 25, OR, false, true))
	b.add_child(bouton("Continuer", func():
		fermer_modale()
		a_jour(), "", OR, 30))


func _conseil(r: Dictionary) -> String:
	## Le problème le plus utile à régler, en une phrase.
	var p := jeu.p
	for m in ["croupier", "serveur", "artiste"]:
		if p.nb(m) < p.postes(m):
			return "Il nous manque un %s." % Donnees.METIERS[m].nom.to_lower()
	if r.vol > 0:
		return "On nous a volés. Il faut un coffre plus grand, ou un vigile de plus."
	if p.compte(func(i): return i == "wc") == 0:
		return "Des toilettes, patron. Vite."
	if p.compte(func(i): return i == "bar") == 0:
		return "Un bar ferait du bien à tout le monde."
	if p.proprete < 65:
		return "La salle est sale. Un agent d'entretien de plus ?"
	if r.pannes > 2 and p.nb("technicien") == 0:
		return "Les machines cassent. Il faut un technicien."
	var places := 0
	for o in p.objets:
		if Donnees.objet(o.id).cat == "jeux":
			places += o.sieges.size()
	if r.clients > places * 5:
		return "Beaucoup ont attendu une place. Ajoutons des jeux."
	if p.ambiance < 6 + p.chapitre * 3:
		return "Quelques plantes et des lumières, et ce serait un autre endroit."
	if p.moral_moyen() < 40:
		return "L'équipe est fatiguée. Un geste sur les salaires ?"
	if p.trefles >= 3 and p.talents.is_empty():
		return "Tu as des trèfles. Dépense-les dans Gestion, onglet Talents."
	return ""


func chapitre_fini(i: int) -> void:
	_file.push_front(func(): _etoile(i))


func _etoile(i: int) -> void:
	var p := jeu.p
	var ch: Dictionary = Donnees.CHAPITRES[i]
	jeu.son.jouer("etoile")
	jeu.vibrer(60)
	jeu.fete(jeu.cible)
	var b := _fenetre(_voile(0.55))
	var h := rang(6)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	b.add_child(h)
	for k in 6:
		var s := image(icone("etoile"), 74 if k == i else 50, OR if k <= i else Color(1, 1, 1, 0.13))
		h.add_child(s)
		if k == i:
			s.pivot_offset = Vector2(37, 37)
			s.scale = Vector2.ZERO
			s.create_tween().tween_property(s, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).set_delay(0.2)
	var t := texte("La baie est à toi" if p.termine else "Chapitre %d terminé" % (i + 1), 42, OR, true, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_child(t)
	if ch.prime > 0:
		var q := texte("Prime : +%s" % Donnees.euros(ch.prime), 30, VERT, true)
		q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_child(q)
	var neufs := []
	for id in Donnees.OBJETS:
		if Donnees.OBJETS[id].chap == i + 2:
			neufs.append(id)
	if not neufs.is_empty() and not p.termine:
		b.add_child(texte("Nouveautés à construire", 25, DOUX))
		var g := GridContainer.new()
		g.columns = 5
		for id in neufs.slice(0, 10):
			g.add_child(image(load("res://assets/vignettes/%s.png" % id), 112))
		b.add_child(g)
	b.add_child(bouton("Continuer", func():
		fermer_modale()
		jeu.sauver()
		a_jour(), "", OR, 30))
	var suite: Array = ch.fin.duplicate()
	if p.ville > 0:
		suite = [["basile", "Une étoile de plus, patron."]]
	if p.termine:
		suite.append(["basile", "Le jeu continue autant que tu veux. Et si l'air du large te manque, regarde Gestion, onglet Voyage."])
	for q in range(suite.size() - 1, -1, -1):
		var s = suite[q]
		_file.push_front(func(): _replique(s[0], s[1]))
	if not p.termine:
		_file.insert(suite.size(), func(): recit_chapitre())
