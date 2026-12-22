class_name Bulles
extends Control
## Ce qui flotte au-dessus de la salle : pensées, pannes, sommes gagnées.

const COULEURS := {"fache": Color("ff6b6b"), "attente": Color("ffb04d"), "wc": Color("5ec8e8"), "verre": Color("ff9a5a"), "faim": Color("e8a13c"), "note": Color("c88aff"), "coeur": Color("ff6fa3"), "piece": Color("f0b93c"), "oeil": Color("ff3b4e"), "cle": Color("ff8a3c"), "personnel": Color("8a7ab8")}
var jeu: Jeu
var police: Font
var _icones := {}
var _flots: Array = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in COULEURS:
		_icones[k] = load("res://assets/icones/%s.png" % k)


func flotter(o: Vector3, v: float) -> void:
	if _flots.size() < 26:
		_flots.append([o, v, 0.0])


func _process(dt: float) -> void:
	var i := _flots.size() - 1
	while i >= 0:
		_flots[i][2] += dt
		if _flots[i][2] > 1.5:
			_flots.remove_at(i)
		i -= 1
	queue_redraw()


func _bulle(o: Vector3, icone: String, r: float, bat := 0.0) -> void:
	var s := jeu.cam.unproject_position(o)
	if s.x < -40 or s.y < 60 or s.x > size.x + 40 or s.y > size.y + 40:
		return
	r *= 1.0 + bat * 0.12 * sin(jeu.temps * 7.0)
	var c := s - Vector2(0, r + 8)
	draw_circle(c + Vector2(0, 3), r + 3, Color(0.08, 0.04, 0.14, 0.4))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.4, r * 0.8), c + Vector2(r * 0.4, r * 0.8), c + Vector2(0, r + 9)]), Color("fff6e6"))
	draw_circle(c, r + 2.5, Color("fff6e6"))
	draw_circle(c, r, COULEURS[icone])
	draw_texture_rect(_icones[icone], Rect2(c - Vector2.ONE * r * 0.64, Vector2.ONE * r * 1.28), false)


func _draw() -> void:
	var p := jeu.p
	var k := clampf(46.0 / jeu.dist, 0.55, 1.5)
	for o in p.objets:
		if o.panne:
			_bulle(jeu.centre(o) + Vector3(0, 1.9, 0), "cle", 19 * k, 1.0)
		elif Donnees.objet(o.id).has("staff") and p.nb(Donnees.objet(o.id).staff) < p.postes(Donnees.objet(o.id).staff) and o.employe == null:
			_bulle(jeu.centre(o) + Vector3(0, 1.4, 0), "personnel", 19 * k)
	var n := 0
	for c in p.clients:
		if c.cache:
			continue
		if c.repere and c.etat != 3:
			_bulle(Salle.monde(c.pos, 1.55), "oeil", 23 * k, 1.0)
		elif c.t_bulle > 0.0 and n < 16 and _icones.has(c.bulle):
			n += 1
			_bulle(Salle.monde(c.pos, 1.5), c.bulle, 14 * k * minf(1.0, c.t_bulle * 3.0))
	for f in _flots:
		var u: float = f[2] / 1.5
		var s := jeu.cam.unproject_position(f[0] + Vector3(0, u * 1.1, 0))
		var t := ("+" if f[1] > 0 else "") + Donnees.euros(f[1])
		var col := Color("ffe08a") if f[1] > 0 else Color("ff8a8a")
		col.a = minf(1.0, (1.0 - u) * 2.5)
		var ta := int(25 * k)
		var l := police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, ta).x
		draw_string_outline(police, s - Vector2(l / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, ta, 8, Color(0.10, 0.04, 0.16, col.a * 0.8))
		draw_string(police, s - Vector2(l / 2, 0), t, HORIZONTAL_ALIGNMENT_LEFT, -1, ta, col)
