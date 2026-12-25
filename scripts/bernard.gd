class_name Bernard
extends Node3D
## Bernard l'ermite, sa bouilloire et son ancre.

const COULEURS := [      # ouverte quand « faut » niveaux ont au moins la médaille « rang »
	{"nom": "Émail bleu", "corps": Color("2fa3a8"), "bas": Color("23808a"), "faut": 0, "rang": 1},
	{"nom": "Rouge cerise", "corps": Color("d8433f"), "bas": Color("a9302f"), "faut": 1, "rang": 1},
	{"nom": "Jaune soleil", "corps": Color("f3b52e"), "bas": Color("cf8c1c"), "faut": 3, "rang": 1},
	{"nom": "Nuit étoilée", "corps": Color("39407f"), "bas": Color("272c5c"), "faut": 5, "rang": 1},
	{"nom": "Nacre", "corps": Color("f7dfe6"), "bas": Color("dcb6cc"), "faut": 3, "rang": 3},
	{"nom": "Or de Lune", "corps": Color(1.0, 0.80, 0.33, 0.85), "bas": Color("d99a2b"), "faut": 3, "rang": 4},
]
const LONGUEUR := 2.35
const CRABE := Color("ff7a45")

var mat: ShaderMaterial
var mat_doux: ShaderMaterial
var corps := Node3D.new()
var bouilloire: MeshInstance3D
var yeux: Array = []
var _bete: MeshInstance3D
var pupilles: Array = []
var paupieres: Array = []
var bras: Array = []
var ancre := Node3D.new()
var _incl := 0.0
var _vclin := 2.0
var _peur := 0.0
var _regard := Vector3.ZERO
var _secousse := 0.0
var _etire := 0.0
var tension := 0.0            # le ressort qu'on arme en visant
var joie := 0.0               # il saute sur place à l'arrivée
var vrille := 0.0             # tour complet de la relance, en radians


func construire(amb: Ambiance) -> void:
	mat = amb.matiere({"rugosite": 0.16, "brillance": 0.8, "relief": 0.0, "force_lisere": 0.45, "reflet": 0.75, "echelle": 0.02, "caustique": 0.0, "vent": 0.0})
	mat_doux = amb.matiere({"rugosite": 0.5, "brillance": 0.5, "relief": 0.0, "force_lisere": 0.55, "reflet": 0.16, "echelle": 0.02, "caustique": 0.0, "vent": 0.0})
	add_child(corps)
	add_child(ancre)
	peindre(0)
	_crabe()
	_ancre()


func peindre(i: int) -> void:
	if bouilloire:
		bouilloire.queue_free()
	var k: Dictionary = COULEURS[i]
	var m := Maille.new(2)
	var t := Transform3D.IDENTITY
	var h: Color = k.corps
	m.tour(t, [Vector2(0, -0.47), Vector2(0.30, -0.47), Vector2(0.36, -0.44)], Color("3a3440"), 28, false)
	m.tour(t, [Vector2(0.36, -0.44), Vector2(0.46, -0.32), Vector2(0.50, -0.14)], k.bas, 28)
	m.tour(t, [Vector2(0.50, -0.14), Vector2(0.505, -0.02), Vector2(0.48, 0.12), Vector2(0.42, 0.24), Vector2(0.33, 0.32)], h, 28)
	# filet blanc, col doré
	m.tour(t, [Vector2(0.503, -0.17), Vector2(0.522, -0.14), Vector2(0.508, -0.11)], Color("fff6e6"), 28)
	m.tour(t, [Vector2(0.33, 0.31), Vector2(0.37, 0.335), Vector2(0.34, 0.37), Vector2(0.27, 0.36), Vector2(0.24, 0.20)], Color("efc25a"), 28)
	m.tour(t, [Vector2(0.25, 0.26), Vector2(0.0, 0.26)], Color("241a22"), 20, false)
	# pois d'émail
	for a in [[0.35, 0.05, 0.055], [0.9, 0.13, 0.04], [1.45, 0.03, 0.06], [2.0, 0.14, 0.045], [2.6, 0.04, 0.05], [1.15, -0.04, 0.03], [1.8, -0.02, 0.03]]:
		var r := 0.492
		m.sphere(Vector3(cos(a[0]) * r, a[1], sin(a[0]) * r) * Vector3(0.985, 1, 0.985), Vector3(a[2], a[2], a[2]) * 0.75, Color("fff6e6"), 10, 6)
	# bec et anse
	var q := Vector3(0.42, -0.08, 0.05)
	for p in [[Vector3(0.60, 0.02, 0.05), 0.12, 0.09], [Vector3(0.70, 0.17, 0.05), 0.09, 0.07], [Vector3(0.78, 0.30, 0.05), 0.07, 0.075]]:
		m.cylindre(q, p[0], p[1], p[2], h, 12)
		m.sphere(p[0], p[2] * 0.99, h, 10, 6)
		q = p[0]
	m.cylindre(q, q + Vector3(0.03, 0.03, 0), 0.085, 0.085, Color("efc25a"), 12)
	var qa := Vector3(-0.40, 0.20, 0)
	for i2 in 8:
		var a := deg_to_rad(60 + i2 * 30)
		var q2 := Vector3(-0.50 + cos(a) * 0.20, 0.0 + sin(a) * 0.22, 0)
		m.cylindre(qa, q2, 0.045, 0.045, Color("efc25a"), 8)
		m.sphere(q2, 0.045, Color("efc25a"), 8, 5)
		qa = q2
	bouilloire = m.instance(mat)
	corps.add_child(bouilloire)


func _crabe() -> void:
	var m := Maille.new(4)
	m.sphere(Vector3(0, 0.36, 0.02), Vector3(0.25, 0.22, 0.22), CRABE, 18, 10)
	m.sphere(Vector3(0, 0.33, 0.16), Vector3(0.15, 0.10, 0.09), Color("ffc49a"), 14, 8)
	# joues, moustaches
	for s in [-1.0, 1.0]:
		m.sphere(Vector3(s * 0.15, 0.37, 0.18), Vector3(0.045, 0.03, 0.02), Color("ff4f5e"), 8, 5)
		m.cylindre(Vector3(s * 0.08, 0.48, 0.12), Vector3(s * 0.30, 0.74, 0.22), 0.014, 0.006, Color("d9502e"), 5)
		m.cylindre(Vector3(s * 0.09, 0.52, 0.0), Vector3(s * 0.12, 0.70, 0.04), 0.035, 0.03, CRABE, 8)
		# petites pattes sur le rebord
		for i in 2:
			var a := Vector3(s * (0.16 + 0.05 * i), 0.36, 0.14 - i * 0.2)
			var b := Vector3(s * (0.36 + 0.03 * i), 0.44, 0.20 - i * 0.24)
			var c := Vector3(s * (0.47 + 0.02 * i), 0.22, 0.24 - i * 0.26)
			m.cylindre(a, b, 0.035, 0.03, CRABE.darkened(0.08), 7)
			m.cylindre(b, c, 0.03, 0.01, CRABE.darkened(0.15), 7)
	_bete = m.instance(mat_doux)
	corps.add_child(_bete)
	for s in [-1.0, 1.0]:
		var o := Maille.new(1)
		o.sphere(Vector3.ZERO, 0.115, Color(1, 1, 1, 0.92), 16, 10)
		var n := o.instance(mat)
		n.position = Vector3(s * 0.125, 0.76, 0.05)
		corps.add_child(n)
		yeux.append(n)
		var p := Maille.new(1)
		p.sphere(Vector3.ZERO, Vector3(0.058, 0.066, 0.03), Color("1d1626"), 12, 8)
		p.sphere(Vector3(0.02, 0.025, 0.026), 0.017, Color(1, 1, 1, 0.3), 8, 5)
		var pn := p.instance(mat, false)
		n.add_child(pn)
		pupilles.append(pn)
		var l := Maille.new(1)
		l.sphere(Vector3.ZERO, 0.122, CRABE.darkened(0.05), 14, 8)
		var ln := l.instance(mat_doux, false)
		n.add_child(ln)
		paupieres.append(ln)
	# bras : deux segments et une pince chacun
	for i in 2:
		var seg := []
		for k in 2:
			var b := Maille.new(1)
			b.tour(Transform3D.IDENTITY, [Vector2(0.0, -0.04), Vector2(0.06, 0.02), Vector2(0.05, 0.5), Vector2(0.06, 0.98), Vector2(0.0, 1.04)], CRABE.darkened(0.04 * k), 9)
			var bn := b.instance(mat_doux)
			add_child(bn)
			seg.append(bn)
		var p := Maille.new(1)
		p.sphere(Vector3.ZERO, Vector3(0.12, 0.10, 0.09), CRABE, 12, 8)
		p.sphere(Vector3(0.07, 0.03, 0.08), Vector3(0.05, 0.10, 0.07), CRABE.lightened(0.1), 10, 6)
		p.sphere(Vector3(-0.07, 0.03, 0.08), Vector3(0.045, 0.085, 0.06), CRABE.darkened(0.08), 10, 6)
		var pn := p.instance(mat_doux)
		add_child(pn)
		seg.append(pn)
		bras.append(seg)


func _ancre() -> void:
	var m := Maille.new(6)
	var fer := Color("5f6b80")
	var bois := Color("c98d57")
	m.cylindre(Vector3(0, -LONGUEUR, 0), Vector3(0, -0.30, 0), 0.042, 0.046, bois, 10)
	for i in 5:
		var y := -0.5 - i * 0.05
		m.cylindre(Vector3(0, y, 0), Vector3(0, y + 0.03, 0), 0.055, 0.055, Color("fff0d6"), 10)
	m.sphere(Vector3(0, -LONGUEUR, 0), 0.065, Color("efc25a"), 10, 6)
	m.cylindre(Vector3(0, -0.34, 0), Vector3(0, 0.16, 0), 0.055, 0.06, fer, 10)
	m.tore(Vector3(0, -0.34, 0), 0.06, 0.025, Color("efc25a"), 12, 6)
	# verge et bras recourbés, tout tient dans le cercle de collision
	var q := Vector3(-0.235, -0.09, 0)
	for i in 13:
		var a := deg_to_rad(200.0 - i * 220.0 / 12.0)
		var p := Vector3(cos(a) * 0.215, sin(a) * 0.215 - 0.015, 0)
		if i > 0:
			m.cylindre(q, p, 0.05, 0.05, fer, 9)
		m.sphere(p, 0.05, fer, 9, 5)
		q = p
	for s in [-1.0, 1.0]:
		var o := Vector3(s * 0.215, -0.09, 0)
		for z in [-1.0, 1.0]:
			m.tri(o + Vector3(s * 0.035, -0.10, 0), o + Vector3(-s * 0.13, 0.05, 0.0), o + Vector3(s * 0.05, 0.08, z * 0.06), fer.lightened(0.18), Vector3(0, 0, z))
			m.tri(o + Vector3(s * 0.035, -0.10, 0), o + Vector3(s * 0.05, 0.08, z * 0.06), o + Vector3(s * 0.055, 0.05, 0), fer.lightened(0.1), Vector3(s, 0, z))
	m.sphere(Vector3(0, 0.2, 0), 0.062, fer.lightened(0.15), 10, 6)
	ancre.add_child(m.instance(mat_doux))


## Bouilloire et bête, sans l'ancre : la forme du fantôme.
func silhouette() -> Array:
	return [bouilloire.mesh, _bete.mesh]


func choc(f: float) -> void:
	_secousse = minf(1.0, f / 10.0)


func poser(b: Vector2, h: Vector2, vit: Vector2, appui: bool, dt: float) -> void:
	corps.position = Vector3(b.x, b.y + joie * absf(sin(Time.get_ticks_msec() * 0.007)) * 0.45, 0)
	var d := h - b
	var l := d.length()
	var u := d / l if l > 0.08 else Vector2.UP * -1.0
	var cible := clampf(-vit.x * 0.05 - u.x * 0.16, -0.6, 0.6)
	if not appui:
		cible += clampf(-vit.x * 0.06, -0.5, 0.5)
	_incl = lerp_angle(_incl, cible, 1.0 - exp(-dt * 9.0))
	corps.rotation = Vector3(0, -0.25 + u.x * 0.15, _incl + vrille)
	_secousse = move_toward(_secousse, 0.0, dt * 4.0)
	corps.scale = Vector3(1.0 + _secousse * 0.12, 1.0 - _secousse * 0.16, 1.0 + _secousse * 0.12)
	corps.scale *= Vector3(1.0 + tension * 0.14, 1.0 - tension * 0.22, 1.0 + tension * 0.14)
	# étiré par la vitesse
	_etire = lerpf(_etire, 0.0 if appui else clampf(absf(vit.y) * 0.013 - 0.02, 0.0, 0.16), 1.0 - exp(-dt * 10.0))
	corps.scale *= Vector3(1.0 - _etire * 0.6, 1.0 + _etire, 1.0 - _etire * 0.6)
	# ancre : proche du plan de jeu, manche devant la bouilloire
	var pa := Vector3(h.x, h.y, 0.12)
	var poignee := Vector3(b.x + u.x * 0.1, b.y + 0.22 + u.y * 0.1, 0.56)
	var dir := pa - poignee
	if dir.length() < 0.15:
		dir = Vector3(u.x, u.y, -0.4)
	dir = dir.normalized()
	ancre.position = pa
	ancre.basis = Maille.base_vers(dir)
	var y := dir
	var z := (Vector3.BACK - y * y.z).normalized()
	ancre.basis = Basis(y.cross(z), y, z)
	# mains sur le manche
	var dist := pa.distance_to(poignee)
	var mains := [pa - dir * clampf(dist - 0.38, 0.42, LONGUEUR - 0.1), pa - dir * clampf(dist + 0.20, 0.62, LONGUEUR - 0.05)]
	if u.x < 0.0:
		mains.reverse()
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		var e := corps.transform * Vector3(s * 0.19, 0.38, 0.12)
		var mn: Vector3 = mains[i]
		var mil := (e + mn) * 0.5
		var lg := e.distance_to(mn)
		mil += Vector3(s * 0.75, -0.35, 0.55).normalized() * sqrt(maxf(0.0, 0.30 * 0.30 - lg * lg * 0.25)) + Vector3(0, 0, 0.05)
		_seg(bras[i][0], e, mil)
		_seg(bras[i][1], mil, mn)
		bras[i][2].position = mn
		bras[i][2].basis = ancre.basis
	# regard, peur, clignement
	_peur = lerpf(_peur, clampf((-vit.y - 7.0) / 6.0, 0.0, 1.0), 1.0 - exp(-dt * 8.0))
	_vclin -= dt
	var clin := 0.0
	if _vclin < 0.12:
		clin = 1.0
	if _vclin < 0.0:
		_vclin = randf_range(1.5, 4.5)
	var vise := Vector3(u.x, u.y, 0.0) * minf(l, 1.0) if _peur < 0.5 else Vector3(0, -1, 0)
	_regard = _regard.lerp(vise, 1.0 - exp(-dt * 14.0))
	for i in 2:
		yeux[i].position = Vector3((i * 2 - 1) * (0.125 + 0.02 * _peur), 0.76 + _peur * 0.07 + sin(Time.get_ticks_msec() * 0.003 + i) * 0.008, 0.05)
		yeux[i].scale = Vector3.ONE * (1.0 + _peur * 0.28)
		var r := Vector3(_regard.x * 0.6, _regard.y * 0.6, 1.0).normalized()
		pupilles[i].position = r * 0.098
		pupilles[i].scale = Vector3.ONE * (1.0 - _peur * 0.4)
		paupieres[i].position = Vector3(0, 0.0 if clin > 0.5 else 0.075 + _peur * 0.1, -0.03 + 0.03 * clin)
		paupieres[i].visible = _peur < 0.3


func _seg(n: Node3D, a: Vector3, b: Vector3) -> void:
	var l := maxf(a.distance_to(b), 0.02)
	var bb := Maille.base_vers((b - a) / l)
	n.transform = Transform3D(Basis(bb.x, bb.y * l, bb.z), a)
