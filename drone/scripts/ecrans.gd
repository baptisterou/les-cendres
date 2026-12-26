class_name Ecrans
extends Control
## Titre, choix des cartes, hangar, réglages, pause et bilan.

var jeu: Principal
var _page: Control
var _nom := ""
var _apercu: ModeleDrone
var _vue_apercu: SubViewport
var _carte_choisie := "sanatorium"
var _libre := false

const GENRES := ["SESSION", "COURSE", "TRAQUE", "BALADE"]

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func vide() -> void:
	if _page:
		_page.queue_free()
		_page = null
	_nom = ""

func _neuve(nom: String, voile := 0.0) -> Control:
	vide()
	_nom = nom
	_page = Control.new()
	_page.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_page)
	if voile > 0.0:
		var g := TextureRect.new()
		var t := GradientTexture2D.new()
		var gr := Gradient.new()
		gr.set_color(0, Color(0.015, 0.02, 0.026, voile))
		gr.set_color(1, Color(0.015, 0.02, 0.026, voile * 0.45))
		t.gradient = gr
		g.texture = t
		g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		g.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		g.mouse_filter = MOUSE_FILTER_IGNORE
		_page.add_child(g)
	_page.modulate.a = 0.0
	create_tween().tween_property(_page, "modulate:a", 1.0, 0.18)
	return _page

func _clic(b: BaseButton, f: Callable) -> void:
	b.pressed.connect(func():
		jeu.sons.joue("clic", 0.8)
		f.call())

func _mets(n: Control, x: float, y: float, w := 0.0, h := 0.0, parent: Control = null) -> Control:
	(parent if parent else _page).add_child(n)
	n.position = Vector2(x, y)
	if w > 0.0:
		n.custom_minimum_size = Vector2(w, h)
		n.size = Vector2(w, h)
	return n

func _larg() -> float:
	return get_viewport_rect().size.x

func _marge() -> float:
	return 70.0 + maxf(0.0, (_larg() - 1600.0) * 0.18)

func retour() -> void:
	match _nom:
		"cartes", "hangar", "figures", "reglages", "piste": titre()
		"atelier": hangar()
		"modes": cartes()
		"bilan": _quitte(_apres)

## Où revenir après un vol, selon ce qu'on faisait.
func _apres() -> void:
	match int(jeu._dernier.get("genre", 0)):
		Partie.PISTE: piste()
		Partie.BALADE: cartes(true)
		_: modes(_carte_choisie)

func _quitte(f: Callable) -> void:
	jeu.quitte_vol()
	f.call()

# ------------------------------------------------------------ titre
func titre() -> void:
	jeu.etat = Principal.TITRE
	var m := _marge()
	_neuve("titre", 0.72)
	var l := Style.texte("ANGLE\nMORT", 180, Style.BLANC, Style.gras)
	l.add_theme_constant_override("line_spacing", -58)
	_mets(l, m, 24)
	var b := ColorRect.new()
	b.color = Style.VERT
	_mets(b, m + 6, 372, 120, 6)
	_mets(Style.texte("Drone urbex. Vite, bas, sans toucher.", 32, Color(1, 1, 1, 0.8), Style.fin), m + 4, 386)
	var n: int = Carnet.d.piste
	var fini := n >= Chapitres.L.size()
	var v := Style.bouton("", 40, Style.VERT, true)
	_clic(v, piste)
	_mets(v, m, 452, 420, 116)
	_mets(Style.texte("LA PISTE D'IRIS", 50, Style.NOIR, Style.gras), 26, 10, 0, 0, v)
	_mets(Style.texte("Terminée. Elle vole avec toi." if fini else "%d / %d · %s" % [n + 1, Chapitres.L.size(), Chapitres.L[n].nom], 27, Color(0.03, 0.05, 0.05, 0.85)), 27, 68, 0, 0, v)
	for q in [["DÉFIS", "score, courses, traque", func(): cartes(false), 440.0], ["VOL LIBRE", "sans but, sans chrono", func(): cartes(true), 716.0]]:
		var d := Style.bouton("", 40)
		_clic(d, q[2])
		_mets(d, m + q[3], 452, 256, 116)
		_mets(Style.texte(q[0], 46, Style.BLANC, Style.gras), 24, 13, 0, 0, d)
		_mets(Style.texte(q[1], 24, Color(1, 1, 1, 0.6), Style.fin), 25, 69, 0, 0, d)
	var x := m
	for q in [["HANGAR", hangar], ["FIGURES", figures], ["RÉGLAGES", func(): reglages(titre)]]:
		var h := Style.bouton(q[0], 30)
		_clic(h, q[1])
		_mets(h, x, 588, 200, 66)
		x += 216.0
	_etoiles(_larg() - m, 32)
	_mets(Style.texte("version " + str(ProjectSettings.get_setting("application/config/version")), 20, Color(1, 1, 1, 0.4)), m, 676)
	_pilote(_larg() - m - 400, 104)

## Niveau et contrats, discrets, à droite du titre.
func _pilote(x: float, y: float) -> void:
	var n := Progres.niveau()
	var p := Panel.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Style.panneau(Color(0.03, 0.04, 0.05, 0.72), Color(1, 1, 1, 0.10)))
	_mets(p, x, y, 400, 322)
	_mets(Style.texte("NIVEAU %d" % n, 38, Style.VERT, Style.gras), 22, 10, 0, 0, p)
	var g := Style.texte(Progres.grade(n), 27, Color(1, 1, 1, 0.7), Style.fin)
	_mets(g, 180, 19, 198, 36, p)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var d := Dessin.new()
	d.f = func(k: Control): _barre_xp(k, 356.0)
	_mets(d, 22, 66, 0, 0, p)
	var r := Progres.nom_recompense(n + 1)
	_mets(Style.texte("Niveau suivant : " + (r if r != "" else "rien que la gloire"), 22, Color(1, 1, 1, 0.55), Style.fin), 22, 80, 0, 0, p)
	_mets(Style.texte("CONTRATS", 26, Style.ORANGE, Style.gras), 22, 122, 0, 0, p)
	var yy := 160.0
	for c in Progres.contrats():
		_mets(Style.texte(Progres.texte(c), 25), 22, yy - 6, 0, 0, p)
		var xl := Style.texte("+%d" % c.xp, 22, Style.VERT, Style.gras)
		_mets(xl, 300, yy - 4, 78, 30, p)
		xl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var j := Dessin.new()
		j.f = func(k: Control):
			k.draw_rect(Rect2(0, 0, 356, 5), Color(1, 1, 1, 0.12))
			k.draw_rect(Rect2(0, 0, 356.0 * c.fait / c.n, 5), Style.ORANGE)
		_mets(j, 22, yy + 28, 0, 0, p)
		yy += 52.0

func _barre_xp(k: Control, l: float) -> void:
	var n := Progres.niveau()
	var a := Progres.seuil(n)
	k.draw_rect(Rect2(0, 0, l, 8), Color(1, 1, 1, 0.12))
	k.draw_rect(Rect2(0, 0, l * (Carnet.d.xp - a) / float(Progres.seuil(n + 1) - a), 8), Style.VERT)

# ------------------------------------------------------------ la piste d'Iris
func piste() -> void:
	jeu.etat = Principal.MENU
	_neuve("piste", 0.93)
	_barre_haut("LA PISTE D'IRIS", titre)
	var m := _marge()
	var sous := Style.texte("Facultative. Reprends où tu veux, quand tu veux.", 28, Color(1, 1, 1, 0.6), Style.fin)
	_mets(sous, _larg() - m - 620, 54, 620, 40)
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var w := (_larg() - m * 2 - 48) / 3.0
	var n: int = Carnet.d.piste
	for a in 3:
		var co: Color = Donnees.C[Donnees.CARTES[a]].accent
		_mets(Style.texte(Chapitres.ACTES[a], 27, co, Style.gras), m + a * (w + 24), 132)
		for i in 5:
			var k := a * 5 + i
			var c: Dictionary = Chapitres.L[k]
			var ici := k == mini(n, Chapitres.L.size() - 1) and n < Chapitres.L.size()
			var b := Style.bouton("", 30, co, ici)
			b.disabled = k > n
			_clic(b, func(): jeu.lance(c.carte, Partie.PISTE, k))
			_mets(b, m + a * (w + 24), 172 + i * 102, w, 92)
			var enc := Style.NOIR if ici else (Style.BLANC if k <= n else Color(1, 1, 1, 0.35))
			_mets(Style.texte(("%d  " % (k + 1)) + (c.nom if k <= n else "?"), 34, enc, Style.gras), 22, 9, 0, 0, b)
			_mets(Style.texte(c.resume if k <= n else "Termine le chapitre %d" % k, 22, Color(enc, 0.72 if k <= n else 0.3), Style.fin), 23, 51, 0, 0, b)
			if k < n:
				_mets(Style.texte("fait", 22, Style.VERT, Style.gras), w - 60, 14, 0, 0, b)

func _etoiles(x: float, y: float) -> void:
	var d := Dessin.new()
	d.f = func(c: Control):
		Style.etoile(c, Vector2(-24, 24), 21, Style.ORANGE)
		var t := str(Carnet.etoiles())
		c.draw_string(Style.gras, Vector2(-60 - Style.gras.get_string_size(t, 0, -1, 44).x, 40), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 44, Style.BLANC)
	_mets(d, x, y)

func _barre_haut(t: String, f: Callable) -> void:
	var m := _marge()
	var b := Style.bouton("‹", 54)
	_clic(b, f)
	_mets(b, m, 30, 84, 84)
	_mets(Style.texte(t, 62, Style.BLANC, Style.gras), m + 108, 30)

# ------------------------------------------------------------ cartes
func cartes(libre := false) -> void:
	_libre = libre
	jeu.etat = Principal.MENU
	_neuve("cartes", 0.88)
	_barre_haut("VOL LIBRE" if libre else "OÙ VOLER ?", titre)
	_etoiles(_larg() - _marge(), 48)
	var m := _marge()
	var n := Donnees.CARTES.size()
	var w := (_larg() - m * 2 - 28.0 * (n - 1)) / n
	for i in n:
		var nom: String = Donnees.CARTES[i]
		if not Donnees.C.has(nom):
			continue
		var inf: Dictionary = Donnees.C[nom]
		var b := Button.new()
		b.focus_mode = FOCUS_NONE
		b.clip_contents = true
		var s := Style.panneau(Color(0.05, 0.06, 0.07, 0.95), Color(1, 1, 1, 0.14))
		b.add_theme_stylebox_override("normal", s)
		b.add_theme_stylebox_override("hover", s)
		b.add_theme_stylebox_override("pressed", Style.panneau(Color(inf.accent, 0.5), inf.accent))
		_mets(b, m + i * (w + 28), 150, w, 510)
		var im := TextureRect.new()
		im.texture = load("res://assets/vignettes/%s.webp" % nom)
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		im.mouse_filter = MOUSE_FILTER_IGNORE
		_mets(im, 4, 4, w - 8, 340, b)
		var ba := ColorRect.new()
		ba.color = inf.accent
		ba.mouse_filter = MOUSE_FILTER_IGNORE
		_mets(ba, 4, 344, w - 8, 5, b)
		_mets(Style.texte(inf.titre, 46, Style.BLANC, Style.gras), 24, 360, 0, 0, b)
		_mets(Style.texte(inf.sous, 27, Color(1, 1, 1, 0.65), Style.fin), 24, 412, 0, 0, b)
		if libre:      # juste les lieux, pour les curieux
			_mets(Style.texte("%d / %d lieux · %d / %d échos" % [Carnet.liste("lieux", nom).size(), Chapitres.LIEUX[nom].size(), Carnet.liste("echos", nom).size(), inf.echos.size()], 26, Color(1, 1, 1, 0.75)), 24, 456, 0, 0, b)
			_clic(b, func(): jeu.lance(nom, Partie.BALADE))
			continue
		var et := Carnet.etoiles_carte(nom)
		var mx: int = inf.objectifs.size() + 9
		var d := Dessin.new()
		d.f = func(c: Control):
			Style.etoile(c, Vector2(12, 12), 14, Style.ORANGE)
			c.draw_string(Style.gras, Vector2(34, 22), "%d / %d" % [et, mx], HORIZONTAL_ALIGNMENT_LEFT, -1, 28, Style.BLANC)
		_mets(d, 24, 458, 0, 0, b)
		var rec: int = Carnet.d.scores.get(nom, 0)
		if rec > 0:
			var lr := Style.texte("record " + Donnees.nombre(rec), 26, Color(1, 1, 1, 0.6))
			_mets(lr, w - 250, 452, 226, 40, b)
			lr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_clic(b, func(): jeu.charge_carte(nom, func(): modes(nom)))

func chargement(nom: String) -> void:
	_neuve("chargement")
	var f := ColorRect.new()
	f.color = Style.NOIR
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_page.add_child(f)
	_page.modulate.a = 1.0
	var i: Dictionary = Donnees.C[nom]
	_mets(Style.texte(i.titre, 90, Style.BLANC, Style.gras), _marge(), 430)
	_mets(Style.texte("Connexion au drone…", 32, i.accent, Style.fin), _marge() + 4, 536)

# ------------------------------------------------------------ modes
func modes(nom: String) -> void:
	jeu.etat = Principal.MENU
	_carte_choisie = nom
	var inf: Dictionary = Donnees.C[nom]
	_neuve("modes", 0.84)
	_barre_haut(inf.titre, func(): cartes())
	_etoiles(_larg() - _marge(), 48)
	var m := _marge()
	var w := _larg() - m * 2
	var g := w * 0.42
	# session et objectifs
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Style.panneau(Color(0.03, 0.04, 0.05, 0.8), Color(1, 1, 1, 0.12), 22))
	_mets(p, m, 142, g, 536)
	var c := Control.new()
	p.add_child(c)
	_mets(Style.texte("SESSION", 48, inf.accent, Style.gras), 0, -8, 0, 0, c)
	_mets(Style.texte("2 min 30 de batterie. Marque un maximum.", 26, Color(1, 1, 1, 0.75), Style.fin), 0, 48, 0, 0, c)
	var pris: Array = Carnet.liste("etoiles", nom)
	var y := 94.0
	for o in inf.objectifs:
		var fait: bool = o.id in pris
		var d := Dessin.new()
		d.f = func(k: Control): Style.etoile(k, Vector2(12, 14), 12, Style.ORANGE if fait else Color(1, 1, 1, 0.18))
		_mets(d, 0, y, 0, 0, c)
		_mets(Style.texte(Donnees.texte_objectif(o), 27, Color(1, 1, 1, 0.5) if fait else Style.BLANC), 38, y - 4, 0, 0, c)
		y += 36.0
	var b := Style.bouton("DÉCOLLER", 46, inf.accent, true)
	_clic(b, func(): jeu.lance(nom, Partie.SESSION))
	_mets(b, 0, 402, g - 44, 88, c)
	# courses
	var x := m + g + 26
	var lw := w - g - 26
	y = 142.0
	var l := Donnees.parcours(nom)
	for i in l.size():
		var cb := Style.bouton("", 34, inf.accent)
		_clic(cb, func(): jeu.lance(nom, Partie.COURSE, i))
		_mets(cb, x, y, lw, 104)
		_mets(Style.texte(l[i].nom, 36, Style.BLANC, Style.gras), 24, 10, 0, 0, cb)
		var t: float = Carnet.d.temps.get("%s_%d" % [nom, i], 0.0)
		var md := Carnet.medaille(nom, i)
		var s := "Course · or %s · diamant %s" % [Donnees.temps(l[i].or), Donnees.temps(l[i].or * 0.8)]
		_mets(Style.texte(s, 24, Color(1, 1, 1, 0.6), Style.fin), 24, 56, 0, 0, cb)
		if t > 0.0:
			var lt := Style.texte(Donnees.temps(t), 40, Style.BLANC, Style.gras)
			_mets(lt, lw - 330, 24, 180, 50, cb)
			lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var d := Dessin.new()
		d.f = func(k: Control):
			for q in 3:
				Style.etoile(k, Vector2(q * 34, 0), 14, Style.ORANGE if q < md else Color(1, 1, 1, 0.18))
		_mets(d, lw - 110, 52, 0, 0, cb)
		y += 118.0
	var tr := Style.bouton("", 34, Style.ROUGE)
	_clic(tr, func(): jeu.lance(nom, Partie.TRAQUE))
	_mets(tr, x, y, lw, 128)
	_mets(Style.texte("LA TRAQUE", 38, Style.ROUGE, Style.gras), 24, 12, 0, 0, tr)
	var re: float = Carnet.d.traque.get(nom, 0.0)
	_mets(Style.texte("Un drone de sécurité te suit. Tiens bon.\n" + ("Record : " + Donnees.temps(re) if re > 0 else "Esquive ses tirs avec des flips."), 24, Color(1, 1, 1, 0.65), Style.fin), 24, 58, 0, 0, tr)

# ------------------------------------------------------------ hangar
func hangar() -> void:
	jeu.etat = Principal.MENU
	_neuve("hangar", 0.90)
	_barre_haut("HANGAR", titre)
	var at := Style.bouton("PEINTURE, DIODES, IMAGE", 32, Style.ORANGE)
	_clic(at, atelier)
	_mets(at, _larg() * 0.5 - 200, 36, 420, 70)
	_etoiles(_larg() - _marge(), 48)
	var m := _marge()
	var noms: Array = Drone.MODELES.keys()
	var w := (_larg() - m * 2 - 60) / 4.0
	for i in noms.size():
		var nom: String = noms[i]
		var s: Dictionary = Drone.MODELES[nom]
		var ouvert := Carnet.drone_ouvert(nom)
		var choisi: bool = Carnet.d.drone == nom
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Style.panneau(Color(0.03, 0.04, 0.05, 0.85), s.led if choisi else Color(1, 1, 1, 0.13)))
		_mets(p, m + i * (w + 20), 142, w, 536)
		var vc := SubViewportContainer.new()
		vc.stretch = true
		vc.mouse_filter = MOUSE_FILTER_IGNORE
		_mets(vc, 6, 6, w - 12, 206, p)
		var v := SubViewport.new()
		v.own_world_3d = true
		v.transparent_bg = true
		v.msaa_3d = Viewport.MSAA_4X
		vc.add_child(v)
		var md := ModeleDrone.new()
		v.add_child(md)
		md.construis(Progres.habille(s), jeu.carte)
		md.studio()
		var ca := Camera3D.new()
		ca.fov = 30
		v.add_child(ca)
		ca.look_at_from_position(Vector3(0, 0.38, 0.62), Vector3(0, 0.01, 0))
		var tw := md.create_tween().set_loops()
		tw.tween_property(md, "rotation:y", TAU, 9.0).from(0.0)
		if not ouvert:
			vc.modulate = Color(0.12, 0.13, 0.15)
		_mets(Style.texte(s.nom.to_upper(), 46, s.led, Style.gras), 24, 212, 0, 0, p)
		var mo := Style.texte(s.mot, 25, Color(1, 1, 1, 0.75), Style.fin)
		mo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_mets(mo, 24, 268, w - 48, 96, p)
		var d := Dessin.new()
		d.f = func(k: Control):
			var y := 0.0
			for q in [["VITESSE", s.turbo / 31.0], ["AGILITÉ", (s.nerf * s.tour) / 22.0], ["COQUE", s.coque / 125.0]]:
				k.draw_string(Style.demi, Vector2(0, y + 9), q[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(1, 1, 1, 0.6))
				k.draw_rect(Rect2(100, y - 3, w - 150, 9), Color(1, 1, 1, 0.12))
				k.draw_rect(Rect2(100, y - 3, (w - 150) * q[1], 9), s.led)
				y += 27.0
		_mets(d, 24, 378, 0, 0, p)
		var b := Style.bouton("CHOISI" if choisi else ("CHOISIR" if ouvert else ("FINIS LA PISTE" if nom == "iris" else "%d ÉTOILES" % Carnet.ETOILES[nom])), 34, s.led, choisi)
		b.disabled = not ouvert
		_clic(b, func():
			Carnet.d.drone = nom
			Carnet.sauve()
			hangar())
		_mets(b, 24, 456, w - 48, 62, p)

# ------------------------------------------------------------ atelier
func atelier() -> void:
	jeu.etat = Principal.MENU
	_neuve("atelier", 0.92)
	_barre_haut("ATELIER", hangar)
	var m := _marge()
	var n := Progres.niveau()
	var nl := Style.texte("niveau %d" % n, 38, Style.VERT, Style.gras)
	_mets(nl, _larg() - m - 300, 44, 300, 50)
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var y := 140.0
	for q in [["DIODES", "led", Progres.LEDS], ["PEINTURE", "peinture", Progres.PEINTURES], ["IMAGE DE LA CAMÉRA", "image", Progres.IMAGES]]:
		_mets(Style.texte(q[0], 30, Style.BLANC, Style.gras), m, y)
		var l: Array = q[2]
		var nb := Progres.ouverts(q[1], n)
		var w := (_larg() - m * 2 - 12.0 * (l.size() - 1)) / l.size()
		for i in l.size():
			var nom: String = l[i] if l[i] is String else l[i][0]
			var ouvert := i < nb
			var co: Color = Style.VERT if l[i] is String or i == 0 else l[i][1]
			var b := Style.bouton("", 24, co)
			b.disabled = not ouvert
			if int(Carnet.d[q[1]]) == i:
				b.add_theme_stylebox_override("normal", Style.panneau(Color(0.06, 0.08, 0.09, 0.95), Style.VERT))
			_clic(b, func():
				Carnet.d[q[1]] = i
				Carnet.sauve()
				atelier())
			_mets(b, m + i * (w + 12), y + 44, w, 104)
			if not (l[i] is String) and i > 0:
				var c := ColorRect.new()
				c.color = l[i][1] if ouvert else Color(1, 1, 1, 0.08)
				c.mouse_filter = MOUSE_FILTER_IGNORE
				_mets(c, 14, 16, w - 28, 34, b)
			var niv := 0
			for k in range(2, Progres.ORDRE.size() + 2):
				if niv == 0 and Progres.ouverts(q[1], k) > i:
					niv = k
			var t := Style.texte(nom if ouvert else "niveau %d" % niv, 23, Style.BLANC if ouvert else Color(1, 1, 1, 0.4))
			_mets(t, 0, 60, w, 30, b)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y += 180.0

# ------------------------------------------------------------ carnet de figures
func figures() -> void:
	jeu.etat = Principal.MENU
	_neuve("figures", 0.92)
	var n := 0
	for k in Carnet.d.totaux:
		n += Carnet.d.totaux[k]
	_barre_haut("CARNET DE FIGURES", titre)
	var tot := Style.texte("%s réussies" % Donnees.nombre(n), 40, Style.VERT, Style.gras)
	_mets(tot, _larg() - _marge() - 420, 44, 420, 60)
	tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var m := _marge()
	var w := (_larg() - m * 2 - 64) / 5.0
	var i := 0
	for k in Figures.NOMS:
		var c: int = Carnet.d.totaux.get(k, 0)
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Style.panneau(Color(0.03, 0.04, 0.05, 0.8), Color(Style.VERT, 0.45) if c > 0 else Color(1, 1, 1, 0.08)))
		_mets(p, m + (i % 5) * (w + 16), 142 + (i / 5) * 90, w, 78)
		_mets(Style.texte(Figures.NOMS[k], 28, Style.BLANC if c > 0 else Color(1, 1, 1, 0.45)), 18, 20, 0, 0, p)
		var l := Style.texte("×%d" % c if c > 0 else "·", 34, Style.VERT if c > 0 else Color(1, 1, 1, 0.25), Style.gras)
		_mets(l, w - 118, 17, 100, 44, p)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		i += 1

# ------------------------------------------------------------ réglages
func reglages(f: Callable) -> void:
	_neuve("reglages", 0.92)
	_barre_haut("RÉGLAGES", func():
		Carnet.sauve()
		f.call())
	var m := _marge()
	var w := (_larg() - m * 2 - 40) / 2.0
	var l := [
		["Pilotage", "mode", ["Assisté", "Acro (expert)"], "Même drone. Assisté : il va où tu regardes. Acro : tout à la main."],
		["Vue", "vue", ["Embarquée", "Poursuite"], ""],
		["Image", "qualite", ["Fluide", "Auto", "Maximum"], ""],
		["Sensibilité", "sens", [0.7, 0.85, 1.0, 1.2, 1.4], ""],
		["Haut / bas inversé", "inverse", [false, true], ""],
		["La caméra penche et tourne", "roulis", [true, false], "À couper en cas de mal au cœur."],
		["Musique", "musique", [0.0, 0.2, 0.4, 0.6, 0.8, 1.0], ""],
		["Sons", "sons", [0.0, 0.3, 0.5, 0.7, 0.9, 1.0], ""],
		["Vibrations", "vibre", [true, false], ""],
	]
	for i in l.size():
		var r: Array = l[i]
		var x := m + (i % 2) * (w + 40)
		var y := 146.0 + (i / 2) * 106.0
		var p := Panel.new()
		p.add_theme_stylebox_override("panel", Style.panneau(Color(0.03, 0.04, 0.05, 0.75), Color(1, 1, 1, 0.10)))
		_mets(p, x, y, w, 94)
		_mets(Style.texte(r[0], 32), 22, 8 if r[3] != "" else 24, 0, 0, p)
		if r[3] != "":
			_mets(Style.texte(r[3], 21, Color(1, 1, 1, 0.55), Style.fin), 22, 50, 0, 0, p)
		var b := Style.bouton(_valeur(r), 30, Style.VERT)
		_clic(b, func():
			var v: Array = r[2]
			if v[0] is String:
				Carnet.d.reglages[r[1]] = (int(Carnet.r(r[1])) + 1) % v.size()
			else:
				var k := 0
				for q in v.size():
					if (v[q] is bool and v[q] == Carnet.r(r[1])) or (v[q] is float and absf(v[q] - float(Carnet.r(r[1]))) < 0.01):
						k = q
				Carnet.d.reglages[r[1]] = v[(k + 1) % v.size()]
			b.text = _valeur(r)
			jeu.sons.volumes()
			jeu.qualite()
			if jeu.drone:
				jeu.drone.inverse_vue = Carnet.r("inverse")
				jeu.drone.roulis_camera = Carnet.r("roulis")
				jeu.drone.vue_poursuite = Carnet.r("vue") == 1
				jeu.drone.mode = Drone.ACRO if Carnet.r("mode") == 1 else Drone.FLUIDE)
		_mets(b, w - 216, 16, 200, 62, p)

func _valeur(r: Array) -> String:
	var v = Carnet.r(r[1])
	if r[2][0] is String:
		return r[2][int(v)]
	if v is bool:
		return "Oui" if v else "Non"
	return "%d %%" % int(roundf(float(v) * 100.0))

# ------------------------------------------------------------ pause et bilan
func pause() -> void:
	_neuve("pause", 0.82)
	var m := _marge()
	_mets(Style.texte("PAUSE", 110, Style.BLANC, Style.gras), m, 70)
	var y := 230.0
	for q in [["REPRENDRE", func(): jeu.pause(false), true], ["RECOMMENCER", func(): jeu.relance(), false], ["RÉGLAGES", func(): reglages(pause), false], ["QUITTER LE VOL", func(): _quitte(func(): jeu.charge_carte(jeu.carte_nom, _apres)), false]]:
		var b := Style.bouton(q[0], 44, Style.VERT, q[2])
		_clic(b, q[1])
		_mets(b, m, y, 460, 92)
		y += 106.0

func bilan(b: Dictionary) -> void:
	_carte_choisie = jeu.carte_nom
	var inf: Dictionary = Donnees.C[jeu.carte_nom]
	_neuve("bilan", 0.86)
	var m := _marge()
	var gr := ""
	var ti := "BATTERIE VIDE"
	match b.genre:
		Partie.SESSION:
			gr = Donnees.nombre(b.score)
		Partie.COURSE:
			ti = "ARRIVÉE" if b.gagne else "ATTRAPÉ"
			gr = Donnees.temps(b.temps)
		Partie.PISTE:
			ti = "CHAPITRE %d TERMINÉ" % (jeu.partie.course + 1)
			gr = Chapitres.L[jeu.partie.course].nom
		Partie.TRAQUE:
			ti = "ATTRAPÉ"
			gr = Donnees.temps(b.temps)
		_:
			ti = "ATTERRISSAGE"
			gr = Donnees.nombre(b.score)
	_mets(Style.texte(ti, 44, inf.accent, Style.gras), m, 44)
	var gt := 170
	while gt > 60 and Style.gras.get_string_size(gr, 0, -1, gt).x > 590.0:
		gt -= 6
	_mets(Style.texte(gr, gt, Style.BLANC, Style.gras), m - 4, 70 + (170 - gt) * 0.55)
	if b.record:
		_mets(Style.texte("NOUVEAU RECORD", 40, Style.VERT, Style.gras), m, 258)
	elif b.get("ancien", 0) > 0:
		_mets(Style.texte("record : " + (Donnees.nombre(b.ancien) if b.genre == Partie.SESSION else Donnees.temps(b.ancien)), 32, Color(1, 1, 1, 0.6)), m, 262)
	var x := m + 640.0
	var y := 60.0
	for l in [["Meilleur combo", Donnees.nombre(b.combo)], ["Plus longue chaîne", "%d d'affilée" % b.chaine], ["Figures", str(b.figures)], ["Score", Donnees.nombre(b.score)]] if b.genre != Partie.PISTE else [["Figures", str(b.figures)], ["Distance", "%.1f km" % (jeu.partie.metres / 1000.0)], ["Durée", Donnees.temps(b.temps)]]:
		_mets(Style.texte(l[0], 30, Color(1, 1, 1, 0.6), Style.fin), x, y)
		_mets(Style.texte(l[1], 36, Style.BLANC, Style.gras), x + 270, y - 4)
		y += 48.0
	if b.genre == Partie.COURSE and b.gagne:
		var md: int = b.medaille
		var d := Dessin.new()
		d.f = func(k: Control):
			for q in 3:
				Style.etoile(k, Vector2(30 + q * 76, 34), 34, Style.ORANGE if q < md else Color(1, 1, 1, 0.16))
		_mets(d, m, 330)
		var suiv: String = ["", "or : " + Donnees.temps(Donnees.or_de(jeu.carte_nom, jeu.partie.course)), "diamant : " + Donnees.temps(Donnees.or_de(jeu.carte_nom, jeu.partie.course) * 0.8), "Diamant ! Personne ne vole plus vite."][md]
		_mets(Style.texte(suiv, 30, Color(1, 1, 1, 0.7)), m + 260, 344)
	y += 14.0
	for o in b.neufs:
		var d := Dessin.new()
		d.f = func(k: Control): Style.etoile(k, Vector2(14, 16), 15, Style.ORANGE)
		_mets(d, x, y)
		_mets(Style.texte(Donnees.texte_objectif(o), 32, Style.ORANGE), x + 42, y - 4)
		y += 44.0
	for n in b.passages:
		_mets(Style.texte("Passage secret : " + n, 30, Style.VERT), x + 42, y - 4)
		y += 42.0
	var li: Array = b.get("liste", [])
	if li.size() > 0:       # le détail des figures, comptées une à une
		var fx := m + 1130.0
		_mets(Style.texte("TES FIGURES", 30, Style.VERT, Style.gras), fx, 58)
		for q in mini(li.size(), 11):
			_mets(Style.texte(li[q][0], 27, Color(1, 1, 1, 0.8), Style.fin), fx, 102 + q * 36)
			var nb := Style.texte("×%d" % li[q][1], 29, Style.BLANC, Style.gras)
			_mets(nb, fx + 250, 100 + q * 36, 70, 34)
			nb.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_gains(b.get("xp", {}), m, 404)
	var suite: bool = b.genre == Partie.PISTE and jeu.partie != null and jeu.partie.course + 1 < Chapitres.L.size()
	var r := Style.bouton("SUITE" if suite else "REVOLER", 56, Style.VERT, true)
	if suite:
		var k: int = jeu.partie.course + 1
		_clic(r, func(): jeu.lance(Chapitres.L[k].carte, Partie.PISTE, k))
	else:
		_clic(r, func(): jeu.relance())
	_mets(r, m, 540, 380, 116)
	var c := Style.bouton("CHANGER", 40)
	_clic(c, func(): _quitte(_apres))
	_mets(c, m + 404, 540, 240, 116)
	jeu.sons.joue("banque" if b.gagne else "perdu", 0.8)

## Ce que le vol a rapporté : expérience, niveau, récompenses, contrats remplis.
func _gains(g: Dictionary, x: float, y: float) -> void:
	if g.is_empty():
		return
	_mets(Style.texte("+%d XP" % g.gain, 36, Style.VERT, Style.gras), x, y)
	_mets(Style.texte("niveau %d" % g.apres, 28, Color(1, 1, 1, 0.75)), x + 170, y + 6)
	var d := Dessin.new()
	d.f = func(k: Control): _barre_xp(k, 520.0)
	_mets(d, x, y + 46)
	var l := []
	for n in range(g.avant + 1, g.apres + 1):
		var r := Progres.nom_recompense(n)
		l.append("Niveau %d%s" % [n, " · " + r if r != "" else ""])
	for c in g.contrats:
		l.append("Contrat rempli · " + Progres.texte(c))
	for i in mini(2, l.size()):
		_mets(Style.texte(l[i] if i == 0 or l.size() == 2 else "%s (+%d)" % [l[i], l.size() - 2], 26, Style.ORANGE), x, y + 62 + i * 32)
	if g.apres > g.avant:
		jeu.sons.joue("flow", 0.8)
