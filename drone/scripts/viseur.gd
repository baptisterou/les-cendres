class_name Viseur
extends Control
## Tout ce qui s'affiche en vol, et les commandes tactiles.

var jeu: Principal
var drone: Drone
var partie: Partie
var figures: Figures
# manches
var g_id := -1
var g_o := Vector2.ZERO
var g_p := Vector2.ZERO
var d_id := -1
var d_o := Vector2.ZERO
var d_p := Vector2.ZERO
var d_t := 0.0
var d_max := 0.0
var turbo_id := -1
var glisse_id := -1
var fig_id := -1
var turbo_pousse := false
var _noms: Array = []        # figures affichées [texte, points, âge, grande]
var _suite := ["", 0, 9.0]   # figure en cours
var _msg := ["", "", 0.0, 0.0]
var _sous := ["", 0.0]
var _banque := [0, 9.0, false]
var _mult_t := 9.0
var _aide := ""
var _aide_t := 0.0
const R := 105.0

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE

func remise() -> void:
	g_id = -1; d_id = -1; turbo_id = -1; glisse_id = -1; fig_id = -1; turbo_pousse = false
	_noms.clear(); _suite = ["", 0, 9.0]; _msg = ["", "", 0.0, 0.0]; _sous = ["", 0.0]; _banque = [0, 9.0, false]
	_aide = ""

func message(t: String, s: String, d: float) -> void:
	_msg = [t, s, d, d]

func sous_titre(t: String) -> void:
	_sous = [t, 5.0 + t.length() * 0.03]

func aide(t: String, d := 6.0) -> void:
	_aide = t
	_aide_t = d

func figure(nom: String, pts: int, grande: bool, c := "") -> void:
	_mult_t = 0.0
	if c in Figures.HORS:
		return
	_noms.append([nom, pts, 0.0, grande])
	if _noms.size() > 5:
		_noms.pop_front()
	_mult_t = 0.0
	_suite[2] = 9.0

func suite(nom: String, pts: int) -> void:
	_suite = [nom, pts, 0.0]

func banque(t: int, ok: bool) -> void:
	_banque = [t, 0.0, ok]
	_noms.clear()

func _boutons() -> Dictionary:
	var s := size
	var m := _marge()
	return {"turbo": [Vector2(s.x - 118 - m, s.y - 118), 74.0], "figure": [Vector2(s.x - 284 - m, s.y - 92), 58.0], "glisse": [Vector2(s.x - 100 - m, s.y - 282), 54.0]}

func _marge() -> float:
	return maxf(0.0, (size.x - 1600.0) * 0.12)

func _dans(p: Vector2, nom: String) -> bool:
	var b: Array = _boutons()[nom]
	return p.distance_to(b[0]) < b[1] * 1.15

func _input(e: InputEvent) -> void:
	if not visible or jeu.etat != Principal.VOL:
		return
	if e is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.pressed:
			if p.y < 96.0 and p.x > size.x - 150.0 - _marge():
				return
			if _dans(p, "turbo"):
				turbo_id = e.index
			elif _dans(p, "figure"):
				fig_id = e.index
				_figure(Vector2(drone.cmd_va.x, 0) if absf(drone.cmd_va.x) > 0.35 else (Vector2(0, -1) if drone.cmd_va.y < -0.4 else Vector2(0, 1)))
			elif _dans(p, "glisse"):
				glisse_id = e.index
			elif p.x < size.x * 0.46 and g_id < 0:
				g_id = e.index; g_o = p; g_p = p
			elif d_id < 0:
				d_id = e.index; d_o = p; d_p = p; d_max = 0.0
				d_t = Time.get_ticks_msec() * 0.001
		else:
			if e.index == g_id:
				g_id = -1; turbo_pousse = false
			elif e.index == d_id:
				d_id = -1
				var dt := Time.get_ticks_msec() * 0.001 - d_t
				var v := d_p - d_o
				if dt < 0.21 and v.length() > 55.0:
					_figure(Vector2(v.x, -v.y).normalized())
			elif e.index == turbo_id:
				turbo_id = -1
			elif e.index == glisse_id:
				glisse_id = -1
			elif e.index == fig_id:
				fig_id = -1
	elif e is InputEventScreenDrag:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * e.position
		if e.index == g_id:
			g_p = p
			var v := g_p - g_o
			turbo_pousse = v.length() > R * 1.55 and v.y < -R
			if v.length() > R * 1.75:
				g_o = g_p - v.limit_length(R * 1.75)
		elif e.index == d_id:
			d_p = p
			var v := d_p - d_o
			d_max = maxf(d_max, v.length())
			if v.length() > R * 1.15:
				d_o = d_p - v.limit_length(R * 1.15)

func _figure(sens: Vector2) -> void:
	drone.lance_figure(sens)

func _courbe(v: Vector2) -> Vector2:
	var l := minf(1.0, v.length())
	if l < 0.07:
		return Vector2.ZERO
	var k := (l - 0.07) / 0.93
	return v.normalized() * (k * 0.45 + k * k * 0.55)

func commandes() -> void:
	var va := Vector2.ZERO
	var vue := Vector2.ZERO
	if g_id >= 0:
		var v := (g_p - g_o) / R
		va = _courbe(Vector2(v.x, -v.y).limit_length(1.0))
	if d_id >= 0:
		var v := (d_p - d_o) / R
		vue = _courbe(Vector2(v.x, -v.y).limit_length(1.0)) * Carnet.r("sens")
	# manette et clavier
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	var k := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), -Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if j.length() > 0.12:
		va = _courbe(j)
	if k.length() > 0.12:
		vue = _courbe(k) * Carnet.r("sens")
	va += Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)))
	vue += Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)), float(Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_DOWN)))
	drone.cmd_va = va.limit_length(1.0)
	drone.cmd_vue = vue.limit_length(1.4)
	drone.cmd_turbo = turbo_id >= 0 or turbo_pousse or Input.is_physical_key_pressed(KEY_SHIFT) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT) > 0.4
	drone.cmd_glisse = glisse_id >= 0 or Input.is_physical_key_pressed(KEY_CTRL) or Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) > 0.4

func _unhandled_input(e: InputEvent) -> void:
	if jeu.etat == Principal.VOL and ((e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A) or (e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_SPACE)):
		_figure(Vector2(0, 1) if absf(drone.cmd_va.x) < 0.4 and drone.cmd_va.y >= -0.4 else drone.cmd_va)

func _process(dt: float) -> void:
	if not visible:
		return
	for n in _noms:
		n[2] += dt
	_suite[2] += dt
	_msg[2] = maxf(0.0, _msg[2] - dt)
	_sous[1] = maxf(0.0, _sous[1] - dt)
	_banque[1] += dt
	_mult_t += dt
	_aide_t = maxf(0.0, _aide_t - dt)
	queue_redraw()

# ------------------------------------------------------------ dessin
func t(p: Vector2, s: String, taille: int, c: Color, al := 0, f: Font = null, ombre := true) -> void:
	f = f if f else Style.demi
	var l := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
	var q := p - Vector2(l * [0.0, 0.5, 1.0][al], 0)
	if ombre:
		draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, maxi(4, taille / 6), Color(0, 0, 0, 0.42 * c.a))
	draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)

func barre(p: Vector2, l: float, h: float, v: float, c: Color) -> void:
	draw_rect(Rect2(p - Vector2(2, 2), Vector2(l + 4, h + 4)), Color(0, 0, 0, 0.38))
	draw_rect(Rect2(p, Vector2(l, h)), Color(1, 1, 1, 0.13))
	draw_rect(Rect2(p, Vector2(l * clampf(v, 0, 1), h)), c)

func _draw() -> void:
	if drone == null or partie == null or not visible:
		return
	var s := size
	var c := s * 0.5
	var m := _marge()
	var tps := Time.get_ticks_msec() * 0.001
	_marqueurs()
	# réticule et instruments
	var al := drone.velocity.length()
	var gr := Color(1, 1, 1, 0.55)
	if drone.vivant():
		draw_arc(c, 13, 0, TAU, 28, Color(0, 0, 0, 0.3), 4.0, true)
		draw_arc(c, 13, 0, TAU, 28, gr, 1.6, true)
		for d in [-1, 1]:
			draw_line(c + Vector2(d * 20, 0), c + Vector2(d * 34, 0), gr, 1.6, true)
		if al > 3.0 and not drone.cam.is_position_behind(drone.global_position + drone.velocity):
			var q := drone.cam.unproject_position(drone.cam.global_position + drone.velocity.normalized() * 20.0) * (s / get_viewport_rect().size)
			draw_circle(q, 4.0, Color(Style.VERT, 0.75))
	if partie.genre == Partie.BALADE:
		pass      # vol libre : l'image, et presque rien d'autre
	else:
		_instruments(s, c, al, tps)
	if partie.zen():
		_doux(s, m)
	else:
		_entete(s, m, tps)
		_combo(s, m, tps)
		_defi(c)
	# messages
	if _msg[2] > 0.0:
		var a := clampf(_msg[2] * 4.0, 0, 1)
		var e := 1.0 + 0.5 * pow(clampf(1.0 - (_msg[3] - _msg[2]) * 6.0, 0, 1), 2.0)
		t(Vector2(c.x, s.y * 0.29), _msg[0], int(76 * e), Color(Style.BLANC, a), 1, Style.gras)
		t(Vector2(c.x, s.y * 0.29 + 40), _msg[1], 30, Color(Style.ORANGE, a), 1)
	if not partie.lancee:
		var n := ceili(partie.compte)
		var f := partie.compte - floorf(partie.compte)
		t(Vector2(c.x, c.y + 60), str(maxi(1, n)), int(170 + f * 90), Color(1, 1, 1, clampf(f * 2.0, 0, 1)), 1, Style.gras)
	if _sous[1] > 0.0:
		var a := clampf(_sous[1] * 2.0, 0, 1)
		var l1: String = _sous[0]
		var l2 := ""
		if Style.main_.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x > 640.0:      # deux lignes : jamais sous les boutons
			var k := l1.find(" ", l1.length() / 2)
			l2 = l1.substr(k + 1)
			l1 = l1.left(k)
		var la := maxf(Style.main_.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x, Style.main_.get_string_size(l2, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x) + 44.0
		var y0 := s.y - (128.0 if l2 != "" else 92.0)
		draw_rect(Rect2(c.x - la / 2, y0 - 34, la, 82.0 if l2 != "" else 46.0), Color(0.02, 0.03, 0.04, 0.5 * a))
		t(Vector2(c.x, y0), l1, 36, Color(1.0, 0.93, 0.80, a), 1, Style.main_)
		t(Vector2(c.x, y0 + 36), l2, 36, Color(1.0, 0.93, 0.80, a), 1, Style.main_)
	if _aide_t > 0.0 and _aide != "":
		var a := clampf(_aide_t * 2.0, 0, 1)
		var l := Style.demi.get_string_size(_aide, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
		draw_rect(Rect2(c.x - l / 2 - 24, s.y * 0.68 - 36, l + 48, 52), Color(0.02, 0.03, 0.04, 0.72 * a))
		draw_rect(Rect2(c.x - l / 2 - 24, s.y * 0.68 - 36, 5, 52), Color(Style.VERT, a))
		t(Vector2(c.x, s.y * 0.68), _aide, 32, Color(1, 1, 1, a), 1, null, false)
	if partie.hors > 0.0:
		t(Vector2(c.x, s.y * 0.42), "SIGNAL PERDU, FAIS DEMI-TOUR", 40, Color(Style.ROUGE, 0.6 + 0.4 * sin(tps * 14.0)), 1, Style.gras)
	if not drone.vivant():
		t(Vector2(c.x, c.y), "NO SIGNAL", 64, Color(1, 1, 1, 0.9), 1, Style.gras)
	_manches(s)

func _instruments(s: Vector2, c: Vector2, al: float, tps: float) -> void:
	t(Vector2(c.x - 260, c.y + 12), "%d" % int(al * 3.6), 34, Color(1, 1, 1, 0.85), 2, Style.gras)
	t(Vector2(c.x - 252, c.y + 12), "km/h", 19, Color(1, 1, 1, 0.55), 0)
	t(Vector2(c.x + 236, c.y + 12), "%+d" % int(roundf(drone.global_position.y)), 34, Color(1, 1, 1, 0.85), 2, Style.gras)
	t(Vector2(c.x + 244, c.y + 12), "m", 19, Color(1, 1, 1, 0.55), 0)
	# jauges
	var y := s.y - 34.0
	barre(Vector2(c.x - 214, y), 200, 9, drone.energie / 100.0, Style.VERT if not drone.turbo_gratuit else Color.from_hsv(fmod(tps * 0.7, 1.0), 0.5, 1.0))
	t(Vector2(c.x - 214, y - 8), "TURBO", 18, Color(1, 1, 1, 0.7))
	var cq: float = drone.coque / drone.spec.coque
	barre(Vector2(c.x + 14, y), 200, 9, cq, Style.BLANC if cq > 0.4 else Style.ROUGE)
	t(Vector2(c.x + 214, y - 8), "COQUE", 18, Color(1, 1, 1, 0.7), 2)

## Vol libre et piste d'Iris : ni score ni combo. Le nom de la figure, l'objectif s'il y en a un.
func _doux(s: Vector2, m: float) -> void:
	var c := s.x * 0.5
	var yy := s.y * 0.72
	if _noms.size() > 0:
		var n: Array = _noms[-1]
		var a := clampf(2.0 - n[2], 0, 1)
		t(Vector2(c, yy), n[0], 34, Color(1, 1, 1, a * 0.9), 1, Style.gras)
	if partie.genre == Partie.BALADE:
		if figures.nb_figures > 0:
			t(Vector2(34 + m, 58), "%d figure%s" % [figures.nb_figures, "s" if figures.nb_figures > 1 else ""], 28, Color(1, 1, 1, 0.55))
		return
	var p := partie.piste
	if p == null or p.texte == "" or not partie.lancee:
		return
	var l := maxf(300.0, Style.demi.get_string_size(p.texte, HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x + 56 + (90 if p.reste > 0.0 else 0))
	draw_rect(Rect2(c - l / 2, 26, l, 52), Color(0.02, 0.03, 0.04, 0.62))
	draw_rect(Rect2(c - l / 2, 26, 5, 52), Style.VERT)
	t(Vector2(c - l / 2 + 26, 63), p.texte, 32, Style.BLANC, 0, null, false)
	if p.reste > 0.0:
		t(Vector2(c + l / 2 - 18, 64), "%.1f" % p.reste, 38, Style.ROUGE if p.reste < 5.0 else Style.ORANGE, 2, Style.gras, false)
	if p.signal_ or p.e.get("t", "") == "suis":
		draw_rect(Rect2(c - l / 2, 78, l, 6), Color(1, 1, 1, 0.12))
		draw_rect(Rect2(c - l / 2, 78, l * clampf(p.avance_, 0, 1), 6), Style.VERT.lerp(Style.ROSE, p.avance_))
	if p.e.get("t", "") == "radio":
		t(Vector2(c, 116), "signal %d %%" % int(p.avance_ * 100.0), 28, Style.ROSE, 1, Style.gras)
	elif p.e.get("t", "") == "photo":      # viseur d'appareil
		var o := Vector2(c, s.y * 0.5)
		var r := 120.0 - 34.0 * clampf(p.avance_, 0, 1)
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var k: Vector2 = o + q * Vector2(r * 1.4, r)
			draw_line(k, k - Vector2(q.x * 34, 0), Style.BLANC, 3.0, true)
			draw_line(k, k - Vector2(0, q.y * 34), Style.BLANC, 3.0, true)
	if partie.chasseur:
		var d := partie.danger
		barre(Vector2(c - 160, 100), 320, 8, d, Style.ORANGE.lerp(Style.ROUGE, d))
		t(Vector2(c, 134), "ARGOS EST SUR TOI" if d > 0.75 else "Argos à %.1f s" % partie.chasseur.retard, 24, Color(Style.ROUGE.lerp(Color.WHITE, 0.35), 0.95), 1)

func _entete(s: Vector2, m: float, tps: float) -> void:
	var c := s.x * 0.5
	t(Vector2(34 + m, 62), Donnees.nombre(figures.score), 50, Style.BLANC, 0, Style.gras)
	match partie.genre:
		Partie.SESSION:
			var ur := partie.batterie < 15.0
			var co := Style.ROUGE if ur and fmod(tps, 0.5) < 0.3 else Style.BLANC
			t(Vector2(c, 64), "%d:%02d" % [int(partie.batterie) / 60, int(partie.batterie) % 60], 58, co, 1, Style.gras)
			barre(Vector2(c - 110, 78), 220, 6, partie.batterie / Partie.DUREE_SESSION, Style.ROUGE if ur else Style.ORANGE)
			t(Vector2(34 + m, 90), "record " + Donnees.nombre(Carnet.d.scores.get(partie.nom, 0)), 22, Color(1, 1, 1, 0.6))
		Partie.COURSE:
			t(Vector2(c, 64), Donnees.temps(partie.temps), 58, Style.BLANC, 1, Style.gras)
			t(Vector2(c, 94), "porte %d / %d" % [partie.porte, partie.portes.size()], 24, Color(1, 1, 1, 0.7), 1)
		Partie.TRAQUE:
			t(Vector2(c, 64), Donnees.temps(partie.temps), 58, Style.BLANC, 1, Style.gras)
	if partie.chasseur:
		var d := partie.danger
		barre(Vector2(c - 160, 108), 320, 8, d, Style.ORANGE.lerp(Style.ROUGE, d))
		t(Vector2(c, 140), "LE TRAQUEUR EST SUR TOI" if d > 0.75 else "traqueur à %.1f s" % partie.chasseur.retard, 24, Color(Style.ROUGE.lerp(Color.WHITE, 0.35), 0.95), 1)

func _combo(s: Vector2, m: float, tps: float) -> void:
	var x := s.x - 40 - m
	var y := 190.0
	if figures.mult > 0:
		var e := 1.0 + 0.45 * pow(clampf(1.0 - _mult_t * 5.0, 0, 1), 2.0)
		var co := Style.VERT if not figures.en_flow else Color.from_hsv(fmod(tps * 0.5, 1.0), 0.45, 1.0)
		t(Vector2(x, y), "x%d" % figures.mult, int(84 * e), co, 2, Style.gras)
		t(Vector2(x, y + 40), Donnees.nombre(figures.points), 38, Style.BLANC, 2, Style.gras)
		barre(Vector2(x - 190, y + 54), 190, 6, figures.reste / Figures.DUREE, co)
	if figures.nb_figures > 0:
		t(Vector2(x, y + 92 if figures.mult > 0 else 160.0), "%d figure%s" % [figures.nb_figures, "s" if figures.nb_figures > 1 else ""], 28, Color(1, 1, 1, 0.8), 2)
	# jauge de flow
	var f := figures.flow / 100.0
	barre(Vector2(x - 190, 104), 190, 12, f, Style.VERT if not figures.en_flow else Color.from_hsv(fmod(tps * 0.7, 1.0), 0.55, 1.0))
	t(Vector2(x - 200, 118), "FLOW", 26, Color(1, 1, 1, 0.95 if figures.en_flow else 0.7), 2, Style.gras)
	# noms des figures
	var c := s.x * 0.5
	var yy := s.y * 0.74
	for i in range(_noms.size() - 1, -1, -1):
		var n: Array = _noms[i]
		var k := _noms.size() - 1 - i
		var a := clampf(2.6 - n[2], 0, 1) * (1.0 - k * 0.22)
		if a <= 0.0:
			continue
		var e := 1.0 + 0.6 * pow(clampf(1.0 - n[2] * 7.0, 0, 1), 2.0)
		var ta := int((46 if n[3] else 36) * (1.0 if k == 0 else 0.75) * e)
		t(Vector2(c, yy), "%s  +%d" % [n[0], n[1]], ta, Color(Style.ORANGE if n[3] else Style.BLANC, a), 1, Style.gras)
		yy -= 40.0 if k == 0 else 30.0
	if _suite[2] < 0.12:
		t(Vector2(c, s.y * 0.74 + 40), "%s  %d" % [_suite[0], _suite[1]], 32, Color(Style.VERT, 0.95), 1)
	if _banque[1] < 1.6:
		var a := clampf((1.6 - _banque[1]) * 3.0, 0, 1)
		if _banque[2]:
			t(Vector2(34 + m, 128 - _banque[1] * 14.0), "+ " + Donnees.nombre(_banque[0]), 46, Color(Style.VERT, a), 0, Style.gras)
		else:
			t(Vector2(c, s.y * 0.40), "COMBO PERDU  " + Donnees.nombre(_banque[0]), 42, Color(Style.ROUGE, a), 1, Style.gras)

func _defi(c: Vector2) -> void:
	if partie.defi.is_empty():
		return
	var d := partie.defi
	var w := 380.0
	draw_rect(Rect2(c.x - w / 2, 100, w, 46), Color(0.02, 0.03, 0.04, 0.6))
	draw_rect(Rect2(c.x - w / 2, 143, w * clampf(d.t / d.duree, 0, 1), 4), Style.ROSE)
	t(Vector2(c.x - w / 2 + 16, 133), d.texte, 28, Style.BLANC, 0, null, false)
	t(Vector2(c.x + w / 2 - 16, 133), "%d s" % ceili(d.t), 28, Style.ROSE, 2, Style.gras, false)

func _marque(p: Vector3, co: Color, txt: String) -> void:
	var cam := drone.cam
	var s := size
	var ech := s / get_viewport_rect().size
	var l := cam.global_transform.affine_inverse() * p
	var q := cam.unproject_position(p) * ech
	var derr := l.z > 0.0
	var b := Rect2(Vector2(90, 170), s - Vector2(180, 330))
	if derr or not b.has_point(q):
		var d := Vector2(l.x, -l.y).normalized()
		if d == Vector2.ZERO:
			d = Vector2.DOWN
		var ce := b.get_center()
		var k := minf(b.size.x * 0.5 / maxf(absf(d.x), 1e-3), b.size.y * 0.5 / maxf(absf(d.y), 1e-3))
		q = ce + d * k
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon(PackedVector2Array([q + d * 20, q - d * 8 + n * 15, q - d * 8 - n * 15]), co)
		q -= d * 34
	else:
		draw_polyline(PackedVector2Array([q + Vector2(0, -15), q + Vector2(15, 0), q + Vector2(0, 15), q + Vector2(-15, 0), q + Vector2(0, -15)]), co, 3.0, true)
		q += Vector2(0, 42)
	t(q + Vector2(0, 4), txt, 24, co, 1, Style.gras)

func _marqueurs() -> void:
	if not partie.lancee:
		return
	var p := drone.global_position
	if partie.defi.get("type", "") == "signal":
		_marque(partie.defi.p, Style.ROSE, "%d m" % int(partie.defi.p.distance_to(p)))
	if partie.genre == Partie.COURSE:
		var g := partie.porte_suivante()
		if not g.is_empty() and g.p.distance_to(p) > 3.0:
			_marque(g.p, Style.VERT, "%d m" % int(g.p.distance_to(p)))
	if partie.piste and partie.piste.marque.is_finite() and partie.piste.marque.distance_to(p) > 2.0:
		_marque(partie.piste.marque, Style.VERT if partie.piste.e.get("t", "") != "suis" else Style.ROSE, "%d m" % int(partie.piste.marque.distance_to(p)))
	if partie.genre == Partie.BALADE or partie.genre == Partie.SESSION:
		var e := partie.echo_proche()
		if not e.is_empty() and e.d < 30.0:
			_marque(e.p, Style.ORANGE, "écho %d m" % int(e.d))

func _manches(s: Vector2) -> void:
	var m := _marge()
	var o := g_o if g_id >= 0 else Vector2(190 + m, s.y - 180)
	var a := 0.5 if g_id >= 0 else 0.20
	draw_arc(o, R, 0, TAU, 56, Color(1, 1, 1, a), 2.0, true)
	draw_arc(o, R * 1.55, -PI * 0.75, -PI * 0.25, 30, Color(Style.VERT, 0.9 if turbo_pousse else a * 0.9), 4.0, true)
	draw_circle(o + ((g_p - g_o).limit_length(R * 1.6) if g_id >= 0 else Vector2.ZERO), 36, Color(1, 1, 1, a * 0.6))
	if d_id >= 0:
		draw_arc(d_o, R, 0, TAU, 56, Color(1, 1, 1, 0.4), 2.0, true)
		draw_circle(d_o + (d_p - d_o).limit_length(R), 34, Color(1, 1, 1, 0.3))
	var b := _boutons()
	for k in [["turbo", "TURBO", turbo_id >= 0, Style.VERT], ["figure", "FIGURE", fig_id >= 0, Style.ORANGE], ["glisse", "GLISSE", glisse_id >= 0, Style.BLANC]]:
		var q: Vector2 = b[k[0]][0]
		var r: float = b[k[0]][1]
		draw_circle(q, r, Color(0.02, 0.03, 0.04, 0.34))
		draw_circle(q, r, Color(k[3], 0.38 if k[2] else 0.07))
		draw_arc(q, r, 0, TAU, 48, Color(k[3], 0.95 if k[2] else 0.55), 2.5, true)
		if k[0] == "turbo":
			draw_arc(q, r - 7, -PI / 2, -PI / 2 + TAU * (1.0 if drone.turbo_gratuit else drone.energie / 100.0), 48, Color(Style.VERT, 0.8), 5.0, true)
		t(q + Vector2(0, 9), k[1], 25, Color(1, 1, 1, 0.92), 1, Style.gras, false)
