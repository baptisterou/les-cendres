class_name Hud
extends Control
## L'affichage en vol : la mini-carte et son anneau de batterie, l'objectif, les figures, les paroles. Le reste apparaît quand il sert.

var jeu: Partie
var visible_ := 1.0
var _carte: ColorRect
var _cm: ShaderMaterial
var _qui: Label
var _dit: Label
var _obj: Label
var _sous: Label
var _tit: Label
var _tit2: Label
var _fig: Label
var _pts: Label
var _invite: Label
var _vit: Label
var _eclats: Label
var _tw: Tween
var _aff := 0.0                 # éclats affichés tant que > 0
var _marques := []              # flèches de dégâts : [position, temps]
var _touche := 0.0
var _abattu := 0.0
var _figs: Array = []           # [texte, âge, points]
var _journal: Array = []        # [texte, âge, moi]
var _gros := ""
var _gros_t := 0.0
var _cont := ["", 0, 0.0]
var _dire_t := 0.0
var _rase := 0.0
var _obj_txt := ""
var _bat := 1.0
var _t := 0.0
var _portee := 0.05
const R := 112.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_carte = ColorRect.new()
	_carte.size = Vector2.ONE * R * 2
	_carte.mouse_filter = MOUSE_FILTER_IGNORE
	_cm = ShaderMaterial.new()
	var s := Shader.new()
	s.code = "shader_type canvas_item; uniform sampler2D carte : filter_linear, source_color, repeat_disable; uniform vec2 c; uniform float cap; uniform float portee = 0.06;
void fragment() { vec2 p = UV * 2.0 - 1.0; float r = length(p); float s = sin(cap), k = cos(cap); vec2 q = vec2(k * p.x + s * p.y, -s * p.x + k * p.y); vec2 u = c + q * portee * vec2(1.0, 0.581818); vec3 t = texture(carte, u).rgb; if (u.x < 0.0 || u.y < 0.0 || u.x > 1.0 || u.y > 1.0) t = vec3(0.03, 0.05, 0.07); t *= mix(1.25, 0.55, r * r); COLOR = vec4(t, 0.86 * smoothstep(1.0, 0.98, r)); }"
	_cm.shader = s
	_cm.set_shader_parameter("carte", load("res://assets/monde/carte.png"))
	_carte.material = _cm
	_carte.show_behind_parent = true       # les repères dessinés par le HUD passent au-dessus de la carte
	add_child(_carte)
	_qui = _l("", 22, Style.ORANGE, Style.gras)
	_dit = _l("", 33, Style.BLANC, Style.fin)
	_dit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_obj = _l("", 30, Style.BLANC, Style.demi)
	_obj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sous = _l("", 22, Style.GRIS, Style.fin)
	_tit = _l("", 74, Style.BLANC, Style.gras)
	_tit2 = _l("", 30, Style.ORANGE, Style.fin)
	_fig = _l("", 40, Style.BLANC, Style.gras)
	_pts = _l("", 30, Style.VERT, Style.demi)
	_invite = _l("", 28, Style.BLANC, Style.demi)
	_vit = _l("", 54, Style.BLANC, Style.demi)
	_eclats = _l("", 30, Style.ORANGE, Style.demi)
	for l in [_qui, _dit, _tit, _tit2, _fig, _pts, _invite]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_eclats.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_tit.modulate.a = 0
	_tit2.modulate.a = 0

func _l(t: String, taille: int, c: Color, f: Font) -> Label:
	var l := Style.texte(t, taille, c, f)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 3)
	add_child(l)
	return l

func branche(j: Partie) -> void:
	jeu = j
	j.recit.parle.connect(func(q: String, t: String, _d: float) -> void:
		_qui.text = Histoire.QUI[q][0]
		_qui.add_theme_color_override("font_color", Histoire.QUI[q][1])
		_dit.text = t
		_dire_t = 1.0)
	j.recit.tait.connect(func() -> void: _dire_t = 0.0)
	j.recit.titre.connect(func(sur: String, n: String) -> void: annonce(n, sur, 4.0))
	j.annonce.connect(func(a: String, b: String) -> void: annonce(a, b, 2.6))
	j.figures.figure.connect(func(n: String, p: int, _g: bool, _c: String) -> void:
		_figs.push_front([n, 0.0, p])
		if _figs.size() > 4: _figs.pop_back())
	j.figures.banque.connect(func(p: int, n: int) -> void:
		if n > 1 or p > 400:
			_gros = "+ " + nombre(p)
			_gros_t = 1.6)
	j.figures.perdu.connect(func(_p: int) -> void: _gros = "Combo perdu"; _gros_t = 1.0)
	j.figures.continue_.connect(func(n: String, p: int) -> void: _cont = [n, p, 0.25])
	j.eclats_gagnes.connect(func(_n: int, _o: Vector3) -> void: _aff = 3.5)
	j.blesse.connect(func(o: Vector3) -> void: _marques.append([o, 1.2]))
	j.combat.touche.connect(func(de: Object, c: Object, _d: float) -> void:
		if de == j.pilote:
			_touche = 0.18
			j.sons.joue("touche", 0.4)
			if not c.en_vie():
				_abattu = 0.6)
	j.arene.journal.connect(func(a: String, b: String, _arme: String, moi: bool) -> void:
		_journal.push_front(["%s  ›  %s" % [a, b], 0.0, moi])
		if _journal.size() > 5: _journal.pop_back())
	j.arene.decompte.connect(func(n: int) -> void: _gros = str(n) if n > 0 else "Vole !"; _gros_t = 0.9)
	j.quartier_rallume.connect(func(q: String, p: float) -> void: annonce("%s se rallume" % Baie.QUARTIERS[q].nom, "La baie revit à %d %%" % int(p * 100.0), 4.5))
	j.borne_ouverte.connect(func(id: String) -> void: annonce("Borne ouverte", Baie.BORNES[id].nom, 2.4))
	j.peau_trouvee.connect(func(id: String) -> void: annonce(Peaux.LISTE[id].nom, "Nouvelle peinture, à poser dans l'atelier d'une borne", 3.5))
	j.modele_trouve.connect(func(id: String) -> void: annonce(Drone.MODELES[id].nom, "Nouveau drone, à choisir dans l'atelier d'une borne", 3.5))
	j.courses.commencee.connect(func(i: int) -> void: annonce(Courses.L[i].nom, "Or en %s" % temps(j.courses.temps_or[i]), 2.4))
	j.courses.finie.connect(func(_i: int, t: float, m: int, r: bool) -> void: annonce(temps(t), ["", "Bronze", "Argent", "Or"][m] + ("  ·  nouveau record" if r else ""), 4.0))

static func temps(t: float) -> String:
	return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

static func nombre(n: int) -> String:
	var s := str(absi(n))
	var r := ""
	while s.length() > 3:
		r = " " + s.right(3) + r
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + r

func annonce(a: String, b: String, d := 3.0) -> void:
	_tit.text = a
	_tit2.text = b
	if _tw:
		_tw.kill()
	_tw = create_tween().set_parallel()
	_tw.tween_property(_tit, "modulate:a", 1.0, 0.35)
	_tw.tween_property(_tit2, "modulate:a", 1.0, 0.7)
	_tw.chain().tween_interval(d)
	_tw.chain().tween_property(_tit, "modulate:a", 0.0, 0.7)
	_tw.tween_property(_tit2, "modulate:a", 0.0, 0.7)

func _process(dt: float) -> void:
	if jeu == null or not visible:
		return
	_t += dt
	var s := size
	var d := jeu.drone
	var p := d.global_position
	_carte.position = Vector2(46, s.y - 46 - R * 2)
	_cm.set_shader_parameter("c", Vector2((p.x + 3072.0) / 6144.0, (p.z + 7488.0) / 10560.0))
	_cm.set_shader_parameter("cap", d.cap)
	_portee = lerpf(0.042, 0.075, clampf(d.velocity.length() / 35.0, 0, 1))
	_cm.set_shader_parameter("portee", _portee)
	_bat = lerpf(_bat, d.batterie / d.autonomie, 1.0 - exp(-8.0 * dt))
	# paroles
	_dit.modulate.a = move_toward(_dit.modulate.a, _dire_t if Etat.r.sous_titres else 0.0, dt * 4.0)
	_qui.modulate.a = _dit.modulate.a
	_dit.position = Vector2(s.x * 0.5 - 520, s.y - 178)
	_dit.size = Vector2(1040, 96)
	_qui.position = Vector2(s.x * 0.5 - 520, s.y - 210)
	_qui.size = Vector2(1040, 28)
	# titres
	_tit.position = Vector2(0, s.y * 0.17)
	_tit.size = Vector2(s.x, 84)
	_tit2.position = Vector2(0, s.y * 0.17 + 86)
	_tit2.size = Vector2(s.x, 40)
	# objectif
	var r := jeu.recit
	var tx := r.texte if r.active else ""
	var so := ""
	if jeu.arene.ouverte:
		tx = "%s      %d  ·  %d" % [temps(maxf(jeu.arene.t, 0)).left(4), jeu.pilote.score, jeu.arene.classement()[0].score]
		so = "Premier à %d" % Arene.BUT
	elif jeu.courses.en_cours >= 0:
		tx = temps(maxf(0.0, jeu.courses.t))
		so = "Porte %d / %d" % [jeu.courses.porte, jeu.courses.pistes[jeu.courses.en_cours].size() - 1]
	elif jeu.terrains.actif() and not r.active:
		tx = Baie.ZONES[jeu.terrains.ici].nom
		so = jeu.terrains.texte()
	elif not r.active and not r.finie() and not Etat.d.balade and jeu.recit.marque != Vector3.INF:
		tx = r.mission().nom
		so = r.mission().resume
	if jeu.recit.reste > 0.0 and r.active:
		so = "%.1f s" % r.reste
	elif r.active and r.e.has("aide"):
		so = aide(r.e.aide)
	_obj.text = tx
	_sous.text = so
	_obj.position = Vector2(66, 44)
	_obj.size = Vector2(560, 40)
	_sous.position = Vector2(66, 44 + _obj.get_line_count() * 36)
	_sous.size = Vector2(620, 60)
	_sous.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# vitesse
	_vit.text = str(int(d.velocity.length() * 3.6))
	_vit.position = Vector2(s.x - 330, s.y - 118)
	_vit.size = Vector2(200, 60)
	# éclats
	_aff = maxf(0.0, _aff - dt)
	_eclats.text = nombre(int(Etat.d.eclats))
	_eclats.modulate.a = minf(1.0, _aff)
	_eclats.position = Vector2(s.x - 300, 40)
	_eclats.size = Vector2(240, 40)
	# figures
	for f in _figs:
		f[1] += dt
	while not _figs.is_empty() and _figs[-1][1] > 2.4:
		_figs.pop_back()
	var fg := jeu.figures
	_fig.text = _figs[0][0] if not _figs.is_empty() and _figs[0][1] < 1.5 else ""
	_fig.scale = Vector2.ONE * (1.0 + 0.25 * maxf(0.0, 0.18 - _figs[0][1]) / 0.18 if not _figs.is_empty() else 1.0)
	_fig.position = Vector2(s.x * 0.5 - 400, s.y * 0.655)
	_fig.size = Vector2(800, 48)
	_fig.pivot_offset = Vector2(400, 24)
	_cont[2] -= dt
	_gros_t -= dt
	if fg.points > 0:
		_pts.text = "%s  ×  %d" % [nombre(fg.points), fg.mult]
		_pts.add_theme_color_override("font_color", Style.ROSE if fg.en_flow else Style.VERT)
	elif _gros_t > 0.0:
		_pts.text = _gros
	elif _cont[2] > 0.0:
		_pts.text = "%s  %d" % [_cont[0], _cont[1]]
	else:
		_pts.text = ""
	_pts.position = Vector2(s.x * 0.5 - 300, s.y * 0.655 + 50)
	_pts.size = Vector2(600, 36)
	# invite
	_invite.position = Vector2(s.x * 0.5 - 400, s.y - 262)
	_invite.size = Vector2(800, 36)
	_touche -= dt
	_abattu -= dt
	for m in _marques:
		m[1] -= dt
	while not _marques.is_empty() and _marques[0][1] <= 0.0:
		_marques.pop_front()
	for j in _journal:
		j[1] += dt
	while not _journal.is_empty() and _journal[-1][1] > 5.0:
		_journal.pop_back()
	queue_redraw()

func invite(t: String) -> void:
	_invite.text = t

func aide(k: String) -> String:
	var c := jeu.commandes
	match k:
		"vole": return ("Stick gauche pour avancer, stick droit pour regarder" if c.manette else "%s %s %s %s pour avancer, la souris pour regarder" % [c.touche("avance"), c.touche("gauche"), c.touche("recule"), c.touche("droite")])
		"monte": return "%s pour monter, %s pour descendre" % [c.touche("monte"), c.touche("descend")]
		"borne": return "Traverse l'anneau vert : la batterie se remplit au passage"
		"turbo": return "%s pour le turbo" % c.touche("turbo")
		"figure": return ("Croix directionnelle pour les figures" if c.manette else "Flèches du clavier, ou %s vers où tu vas" % c.touche("figure"))
		"tire": return "%s pour tirer, une figure dévie les tirs" % c.touche("tire")
		"looping": return ("Tiens le stick droit" if c.manette else "Continue de lever la souris") + " vers le haut, sans lâcher"
	return ""

func _ecran(p: Vector3) -> Array:
	var cam := jeu.drone.cam
	var derriere := cam.is_position_behind(p)
	var q := cam.unproject_position(p) if not derriere else cam.unproject_position(cam.global_position * 2.0 - p)
	var c := size * 0.5
	var e := (get_viewport_rect().size)
	q = q * size / e
	var b := Rect2(Vector2(80, 80), size - Vector2(160, 300))
	if derriere:
		var v := (c - q)
		if v.length() < 1.0: v = Vector2.DOWN
		q = c + v.normalized() * 3000.0
	if b.has_point(q) and not derriere:
		return [q, true, 0.0]
	var v2 := q - c
	var k := minf((b.size.x * 0.5) / maxf(absf(v2.x), 0.01), (b.size.y * 0.5) / maxf(absf(v2.y), 0.01))
	return [b.get_center() + v2 * k, false, v2.angle()]

func _losange(p: Vector2, r: float, c: Color, plein := true) -> void:
	var l := PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)])
	if plein:
		draw_colored_polygon(l, c)
	else:
		l.append(l[0])
		draw_polyline(l, c, 2.0, true)

func _marque(p: Vector3, c: Color, dist := true) -> void:
	var e := _ecran(p)
	var q: Vector2 = e[0]
	var d := p.distance_to(jeu.drone.global_position)
	if e[1]:
		var a := clampf(d / 14.0, 0.0, 1.0)
		_losange(q, 11, Color(0, 0, 0, 0.35 * a))
		_losange(q, 8, Color(c, a))
		if dist and d > 14.0:
			var t := "%d m" % int(d) if d < 1000 else "%.1f km" % (d / 1000.0)
			draw_string_outline(Style.demi, q + Vector2(-60, 34), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 20, 5, Color(0, 0, 0, 0.5 * a))
			draw_string(Style.demi, q + Vector2(-60, 34), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 20, Color(1, 1, 1, 0.9 * a))
	else:
		var u := Vector2.from_angle(e[2])
		var n := u.orthogonal()
		draw_colored_polygon(PackedVector2Array([q + u * 16, q - u * 8 + n * 11, q - u * 8 - n * 11]), c)

func _draw() -> void:
	if jeu == null:
		return
	var d := jeu.drone
	var p := d.global_position
	var s := size
	var c := _carte.position + Vector2.ONE * R
	# batterie : un anneau autour de la carte
	var cb := Style.VERT if _bat > 0.4 else Style.ORANGE if _bat > 0.18 else Style.ROUGE
	if _bat < 0.18:
		cb.a = 0.6 + 0.4 * sin(_t * 9.0)
	draw_arc(c, R + 9, 0, TAU, 96, Color(0, 0, 0, 0.35), 9.0, true)
	if Etat.d.balade:
		draw_arc(c, R + 9, 0, TAU, 96, Color(Style.VERT, 0.35), 5.0, true)
	else:
		draw_arc(c, R + 9, -PI / 2, -PI / 2 + TAU * _bat, 96, cb, 6.0, true)
		var t := "%d:%02d" % [int(d.batterie) / 60, int(d.batterie) % 60]
		draw_string_outline(Style.gras, c + Vector2(-60, R + 38), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 26, 5, Color(0, 0, 0, 0.5))
		draw_string(Style.gras, c + Vector2(-60, R + 38), t, HORIZONTAL_ALIGNMENT_CENTER, 120, 26, cb)
	# repères sur la carte
	var po: float = _portee * 6144.0
	for id in jeu.bornes:
		var b: Borne = jeu.bornes[id]
		if b == jeu.proche:
			continue
		_point(c, b.position - p, po, Style.VERT if b.ouverte else Color(0.6, 0.65, 0.65), 5.5, false)
	if jeu.proche:                                            # la recharge la plus proche : toujours là, ramenée au bord si elle est loin
		var q := _point(c, jeu.proche.position - p, po, Style.VERT if jeu.proche.ouverte else Style.ORANGE, 8.5, true)
		draw_arc(q, 13.0 + 2.5 * sin(_t * 4.0), 0, TAU, 32, Color(Style.VERT if jeu.proche.ouverte else Style.ORANGE, 0.85), 2.0, true)
		draw_colored_polygon(PackedVector2Array([q + Vector2(1.5, -6), q + Vector2(-3.5, 1), q + Vector2(-0.5, 1), q + Vector2(-1.5, 6), q + Vector2(3.5, -1), q + Vector2(0.5, -1)]), Color(0.02, 0.08, 0.07))
	for q in jeu.mats:
		if jeu.mats[q].allume and jeu.acte() > 0:
			_point(c, jeu.mats[q].position - p, po, Style.ROUGE, 5.0, false)
	if not Etat.d.balade:
		for m in jeu.argos.patrouilles + jeu.argos.chasseurs:
			if is_instance_valid(m) and m.en_vie():
				_point(c, m.global_position - p, po, Style.ROUGE, 3.0, false)
	for m in jeu.arene.bots:
		if m.en_vie():
			_point(c, m.global_position - p, po, m.coul, 4.0, false)
	var but := jeu.recit.marque
	if jeu.courses.en_cours >= 0:
		but = jeu.courses.cible()
	elif jeu.arene.ouverte or Etat.d.balade:
		but = Vector3.INF
	if but != Vector3.INF:
		_point(c, but - p, po, Style.ORANGE, 7.0, true)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(7, 8), c + Vector2(0, 4), c + Vector2(-7, 8)]), Color.WHITE)
	var no := Vector2(sin(d.cap), -cos(d.cap)) * (R - 13)
	draw_string(Style.gras, c + no + Vector2(-20, 7), "N", HORIZONTAL_ALIGNMENT_CENTER, 40, 20, Style.ORANGE)
	for k in 3:                                               # est, sud, ouest : plus discrets que le nord
		no = Vector2(-no.y, no.x)
		draw_string(Style.demi, c + no + Vector2(-20, 6), ["E", "S", "O"][k], HORIZONTAL_ALIGNMENT_CENTER, 40, 16, Color(1, 1, 1, 0.6))
	# objectif
	if _obj.text != "":
		_losange(Vector2(46, 66), 7, Style.ORANGE if jeu.recit.active or jeu.courses.en_cours >= 0 else Color(Style.ORANGE, 0.6))
	if but != Vector3.INF and jeu.terrains.cible() == Vector3.INF:
		_marque(but, Style.ORANGE)
	if jeu.terrains.cible() != Vector3.INF:
		_marque(jeu.terrains.cible(), Terrains.OR, false)
	if d.batterie < 50.0 and not Etat.d.balade and jeu.courses.en_cours < 0 and not jeu.arene.ouverte:       # la borne la plus proche se signale
		var m := 1e9
		var bp := Vector3.INF
		for id in jeu.bornes:
			if jeu.bornes[id].ouverte and jeu.bornes[id].position.distance_to(p) < m:
				m = jeu.bornes[id].position.distance_to(p)
				bp = jeu.bornes[id].centre()
		if bp != Vector3.INF:
			_marque(bp, Style.VERT)
	# avancée : signal, cadrage, écoute
	var av := jeu.recit.avance_
	if jeu.recit.active and av > 0.0 or jeu.decouvertes._cadre > 0.0:
		if jeu.decouvertes._cadre > 0.0:
			av = jeu.decouvertes._cadre / 0.9
		var y := s.y * 0.60
		draw_rect(Rect2(s.x * 0.5 - 110, y, 220, 4), Color(0, 0, 0, 0.4))
		draw_rect(Rect2(s.x * 0.5 - 110, y, 220 * clampf(av, 0, 1), 4), Style.ORANGE)
	if jeu.recit.active and jeu.recit.e.get("t", "") == "photo" or jeu.decouvertes._cadre > 0.0:
		var h := Vector2(300, 190)
		for x in [-1, 1]:
			for y in [-1, 1]:
				var k: Vector2 = s * 0.5 + h * Vector2(x, y)
				draw_line(k, k - Vector2(x * 44, 0), Color(1, 1, 1, 0.8), 2.0, true)
				draw_line(k, k - Vector2(0, y * 44), Color(1, 1, 1, 0.8), 2.0, true)
	# turbo, coque, vitesse
	var b0 := Vector2(s.x - 62, s.y - 64)
	draw_string(Style.fin, Vector2(b0.x - 60, b0.y + 2), "km/h", HORIZONTAL_ALIGNMENT_RIGHT, 60, 22, Style.GRIS)
	_barre(b0 + Vector2(-240, 16), 240, d.energie / 100.0, Style.ROSE if d.turbo_gratuit else Style.BLANC, 4)
	var co := d.coque / d.coque_max()
	if co < 0.995:
		_barre(b0 + Vector2(-240, 27), 240, co, Style.ROUGE if co < 0.35 else Color(0.6, 0.72, 0.75), 4)
	if jeu.pilote.protege > 0.0:
		_barre(b0 + Vector2(-240, 38), 240, jeu.pilote.protege / 10.0, Decouvertes.OBJETS.blindage.coul, 4)
	# objet et arme
	var o := jeu.objet()
	var nb := int(Etat.d.sac.get(o, 0))
	var yo := s.y - 150.0
	if jeu.arene.ouverte:
		var a: Dictionary = Combat.ARMES[jeu.arene.arme]
		_ligne(Vector2(b0.x, yo), a.nom + ("" if jeu.arene.munitions < 0 else "   %d" % jeu.arene.munitions), a.coul)
	elif nb > 0:
		_ligne(Vector2(b0.x, yo), "%s   %s  ×%d" % [jeu.touche("objet"), Decouvertes.OBJETS[o].nom, nb], Decouvertes.OBJETS[o].coul)
	if _eclats.modulate.a > 0.0:
		_losange(Vector2(s.x - 44, 62), 8, Color(Style.ORANGE, _eclats.modulate.a))
	# Argos
	var n := jeu.argos.etoiles()
	if n > 0 or jeu.argos.vu > 0.02:
		var x0 := s.x * 0.5 - 4 * 20.0
		for i in 5:
			var q := Vector2(x0 + i * 40, 52)
			var f := i < n
			draw_arc(q, 11, 0, TAU, 24, Color(0, 0, 0, 0.4), 5.0, true)
			draw_arc(q, 11, 0, TAU, 24, Style.ROUGE if f else Color(1, 1, 1, 0.35), 2.0, true)
			if f:
				draw_circle(q, 5.0, Style.ROUGE)
			elif i == n and jeu.argos.vu > 0.02:
				draw_circle(q, 5.0 * jeu.argos.vu, Color(1, 0.7, 0.3))
	# viseur
	if jeu.arme() != "":
		var m := s * 0.5
		var cv := Color(1, 1, 1, 0.75) if jeu.cible_visee == null else Style.ROUGE
		draw_circle(m, 2.2, cv)
		draw_arc(m, 15, 0, TAU, 40, Color(cv, 0.35), 1.5, true)
		if jeu.cible_visee and is_instance_valid(jeu.cible_visee):
			var e := _ecran(jeu.cible_visee.pos())
			if e[1]:
				_losange(e[0], 22, Style.ROUGE, false)
		if _touche > 0.0 or _abattu > 0.0:
			var cc := Style.ROUGE if _abattu > 0.0 else Color.WHITE
			for k in 4:
				var u := Vector2.from_angle(PI / 4 + k * PI / 2)
				draw_line(m + u * 9, m + u * (18 + 8 * maxf(0.0, _abattu)), cc, 2.5, true)
	for m in _marques:
		var v: Vector3 = jeu.drone.cam.global_basis.inverse() * (m[0] - p)
		var a := atan2(v.x, -v.z) - PI / 2
		draw_arc(s * 0.5, 190, a - 0.22, a + 0.22, 14, Color(Style.ROUGE, minf(1.0, m[1])), 6.0, true)
	# journal de l'arène
	for i in _journal.size():
		var j: Array = _journal[i]
		draw_string(Style.demi, Vector2(s.x - 460, 110 + i * 32), j[0], HORIZONTAL_ALIGNMENT_RIGHT, 400, 24, Color(Style.ORANGE if j[2] else Style.BLANC, clampf(5.0 - j[1], 0, 1)))
	# flow et combo
	var f := jeu.figures
	if f.points > 0:
		var w := 150.0 * clampf(f.reste / Figures.DUREE, 0.0, 1.0)
		draw_rect(Rect2(s.x * 0.5 - w, s.y * 0.655 + 92, w * 2, 3), Color(Style.ROSE if f.en_flow else Style.VERT, 0.8))
	if co < 0.3 or _bat < 0.10 and not Etat.d.balade:
		var a := 0.10 + 0.06 * sin(_t * 6.0)
		for i in 8:
			draw_rect(Rect2(Vector2.ONE * i * 7, s - Vector2.ONE * i * 14), Color(Style.ROUGE, a * (1.0 - i / 8.0)), false, 7.0)

func _barre(p: Vector2, l: float, v: float, c: Color, h: float) -> void:
	draw_rect(Rect2(p, Vector2(l, h)), Color(0, 0, 0, 0.4))
	draw_rect(Rect2(p + Vector2(l * (1.0 - clampf(v, 0, 1)), 0), Vector2(l * clampf(v, 0, 1), h)), c)

func _ligne(p: Vector2, t: String, c: Color) -> void:
	draw_string_outline(Style.demi, p - Vector2(400, 0), t, HORIZONTAL_ALIGNMENT_RIGHT, 400, 26, 5, Color(0, 0, 0, 0.5))
	draw_string(Style.demi, p - Vector2(400, 0), t, HORIZONTAL_ALIGNMENT_RIGHT, 400, 26, c)

func _point(c: Vector2, v: Vector3, portee: float, co: Color, r: float, bord: bool) -> Vector2:
	var q := Vector2(v.x, v.z).rotated(jeu.drone.cap) / portee * R
	if q.length() > R - 8:
		if not bord:
			return c
		q = q.normalized() * (R - 8)
	_losange(c + q, r + 1.5, Color(0, 0, 0, 0.6))
	_losange(c + q, r, co)
	return c + q
