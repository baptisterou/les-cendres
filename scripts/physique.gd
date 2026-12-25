class_name Physique
extends RefCounted
## Solveur 2D dédié : deux masses (la bouilloire et l'ancre) reliées par un ressort
## que le doigt commande. Uniquement + - * / sqrt en flottants 64 bits, pour que
## l'explorateur C++ (tools/explore.cpp) rejoue exactement les mêmes trajectoires.

const SOUS_PAS := 8
const DT := 1.0 / 480.0
const RB := 0.48          # rayon de la bouilloire
const RH := 0.26          # rayon de l'ancre
const MB := 1.0
const MH := 0.1
const KR := 420.0
const CR := 24.0
const FMAX := 40.0
const G := 13.0
const PORTEE := 1.95
const VCIBLE := 0.26      # déplacement maximal de la cible par image (m)
const VMAX := 24.0
const CELL := 2.0
const X0 := -40.0
const Y0 := -10.0
const NX := 45
const NY := 80

# matières : adhérence ancre, adhérence bouilloire, rebond
const MU_H := [1.7, 1.8, 1.3, 0.22, 1.2, 1.6]
const MU_B := [0.55, 0.6, 0.45, 0.06, 0.5, 0.6]
const REB := [0.0, 0.0, 0.05, 0.0, 0.92, 0.0]
# 0 roche, 1 bois, 2 métal, 3 glace, 4 caoutchouc, 5 neige

var bx := 0.0
var by := 0.0
var bvx := 0.0
var bvy := 0.0
var hx := 0.0
var hy := 0.0
var hvx := 0.0
var hvy := 0.0
var tx := 0.0             # cible demandée (relative à la bouilloire)
var ty := 0.0
var cx := 0.0             # cible lissée
var cy := 0.0
var image := 0

var sax := PackedFloat64Array()
var say := PackedFloat64Array()
var sbx := PackedFloat64Array()
var sby := PackedFloat64Array()
var smat := PackedInt32Array()
var grille: Array[PackedInt32Array] = []
# mobiles : {segs:[ax,ay,bx,by,...], mat, dx, dy, periode, phase, box, ox, oy, vx, vy}
var mobiles: Array = []

# informations de contact pour le son et les effets (remises à zéro par image)
var choc_h := 0.0
var choc_b := 0.0
var mat_h := -1
var mat_b := -1
var glisse := 0.0
var _px := 0.0
var _py := 0.0


func charger(pieces: Array) -> void:
	grille.resize(NX * NY)
	for i in NX * NY:
		grille[i] = PackedInt32Array()
	for p in pieces:
		var pts: PackedVector2Array = p.pts
		var n := pts.size()
		var mats: Dictionary = p.get("mats", {})
		var mob: Dictionary = p.get("mobile", {})
		if mob.is_empty():
			for i in n:
				var a := pts[i]
				var b := pts[(i + 1) % n]
				_segment(a.x, a.y, b.x, b.y, mats.get(i, p.mat))
		else:
			var m := {"segs": PackedFloat64Array(), "mat": p.mat, "dx": mob.dx, "dy": mob.dy,
				"periode": mob.periode, "phase": mob.phase, "ox": 0.0, "oy": 0.0, "vx": 0.0, "vy": 0.0}
			var r := Rect2(pts[0], Vector2.ZERO)
			for i in n:
				var a := pts[i]
				var b := pts[(i + 1) % n]
				m.segs.append_array([a.x, a.y, b.x, b.y])
				r = r.expand(a)
			m.x0 = float(r.position.x) - 0.8
			m.y0 = float(r.position.y) - 0.8
			m.x1 = float(r.end.x) + 0.8
			m.y1 = float(r.end.y) + 0.8
			mobiles.append(m)


func _segment(ax: float, ay: float, ex: float, ey: float, mat: int) -> void:
	var id := sax.size()
	sax.append(ax); say.append(ay); sbx.append(ex); sby.append(ey); smat.append(mat)
	var m := 0.8
	var i0 := clampi(int(floor((minf(ax, ex) - m - X0) / CELL)), 0, NX - 1)
	var i1 := clampi(int(floor((maxf(ax, ex) + m - X0) / CELL)), 0, NX - 1)
	var j0 := clampi(int(floor((minf(ay, ey) - m - Y0) / CELL)), 0, NY - 1)
	var j1 := clampi(int(floor((maxf(ay, ey) + m - Y0) / CELL)), 0, NY - 1)
	for j in range(j0, j1 + 1):
		for i in range(i0, i1 + 1):
			grille[j * NX + i].append(id)


func placer(x: float, y: float, ox := 0.9, oy := 0.9) -> void:
	bx = x; by = y; bvx = 0.0; bvy = 0.0
	tx = ox; ty = oy; cx = ox; cy = oy
	hx = x + ox; hy = y + oy; hvx = 0.0; hvy = 0.0


func viser(x: float, y: float) -> void:
	var d := sqrt(x * x + y * y)
	if d > PORTEE:
		x = x * PORTEE / d
		y = y * PORTEE / d
	tx = x
	ty = y


## Onde lisse de période 1 (paraboles), entre -1 et 1.
static func onde(t: float) -> float:
	t = t - floor(t)
	if t < 0.5:
		return 16.0 * t * (0.5 - t)
	t = t - 0.5
	return -16.0 * t * (0.5 - t)


static func gravite(y: float) -> float:
	# La Lune allège Bernard tout en haut.
	if y < 106.0:
		return G
	if y > 112.0:
		return G * 0.5
	return G * (1.0 - 0.5 * (y - 106.0) / 6.0)


## Avance d'une image (1/60 s).
func pas() -> void:
	choc_h = 0.0; choc_b = 0.0; mat_h = -1; mat_b = -1; glisse = 0.0
	image += 1
	var ex := tx - cx
	var ey := ty - cy
	var d := sqrt(ex * ex + ey * ey)
	if d > VCIBLE:
		ex = ex * VCIBLE / d
		ey = ey * VCIBLE / d
	var ix := ex / SOUS_PAS
	var iy := ey / SOUS_PAS
	for m in mobiles:
		var t: float = image / (60.0 * m.periode) + m.phase
		var o := onde(t)
		var o2 := onde(t + 1.0 / (60.0 * m.periode))
		m.ox = m.dx * o
		m.oy = m.dy * o
		m.vx = m.dx * (o2 - o) * 60.0
		m.vy = m.dy * (o2 - o) * 60.0
	for s in SOUS_PAS:
		cx += ix
		cy += iy
		_sous_pas()


func _sous_pas() -> void:
	var g := gravite(by)
	var fx := KR * (cx - (hx - bx)) - CR * (hvx - bvx)
	var fy := KR * (cy - (hy - by)) - CR * (hvy - bvy)
	var f := sqrt(fx * fx + fy * fy)
	if f > FMAX:
		fx = fx * FMAX / f
		fy = fy * FMAX / f
	hvx += fx / MH * DT
	hvy += (fy / MH - g * 0.3) * DT
	bvx -= fx / MB * DT
	bvy -= (fy / MB + g) * DT
	# limite de vitesse
	var v := sqrt(bvx * bvx + bvy * bvy)
	if v > VMAX:
		bvx = bvx * VMAX / v
		bvy = bvy * VMAX / v
	v = sqrt(hvx * hvx + hvy * hvy)
	if v > VMAX * 1.5:
		hvx = hvx * VMAX * 1.5 / v
		hvy = hvy * VMAX * 1.5 / v
	bx += bvx * DT
	by += bvy * DT
	hx += hvx * DT
	hy += hvy * DT
	_contacts_corps()
	_contacts_ancre()


func _cellule(x: float, y: float) -> PackedInt32Array:
	var i := int(floor((x - X0) / CELL))
	var j := int(floor((y - Y0) / CELL))
	if i < 0 or j < 0 or i >= NX or j >= NY:
		return PackedInt32Array()
	return grille[j * NX + i]


func _contacts_corps() -> void:
	for id in _cellule(bx, by):
		if _proche(bx, by, sax[id], say[id], sbx[id], sby[id], RB):
			_rep_corps(smat[id], 0.0, 0.0)
	for m in mobiles:
		var x: float = bx - m.ox
		var y: float = by - m.oy
		if x > m.x0 and x < m.x1 and y > m.y0 and y < m.y1:
			var s: PackedFloat64Array = m.segs
			for k in range(0, s.size(), 4):
				if _proche(bx - m.ox, by - m.oy, s[k], s[k + 1], s[k + 2], s[k + 3], RB):
					_rep_corps(m.mat, m.vx, m.vy)


func _contacts_ancre() -> void:
	for id in _cellule(hx, hy):
		if _proche(hx, hy, sax[id], say[id], sbx[id], sby[id], RH):
			_rep_ancre(smat[id], 0.0, 0.0)
	for m in mobiles:
		var x: float = hx - m.ox
		var y: float = hy - m.oy
		if x > m.x0 and x < m.x1 and y > m.y0 and y < m.y1:
			var s: PackedFloat64Array = m.segs
			for k in range(0, s.size(), 4):
				if _proche(hx - m.ox, hy - m.oy, s[k], s[k + 1], s[k + 2], s[k + 3], RH):
					_rep_ancre(m.mat, m.vx, m.vy)


var _nx := 0.0
var _ny := 0.0
var _pen := 0.0

func _proche(x: float, y: float, ax: float, ay: float, ex: float, ey: float, r: float) -> bool:
	var ux := ex - ax
	var uy := ey - ay
	var wx := x - ax
	var wy := y - ay
	var t := (wx * ux + wy * uy) / (ux * ux + uy * uy)
	if t < 0.0:
		t = 0.0
	elif t > 1.0:
		t = 1.0
	wx -= t * ux
	wy -= t * uy
	var d2 := wx * wx + wy * wy
	if d2 >= r * r or d2 < 1e-12:
		return false
	var d := sqrt(d2)
	_nx = wx / d
	_ny = wy / d
	_pen = r - d
	return true


func _rep_corps(mat: int, mx: float, my: float) -> void:
	bx += _nx * _pen
	by += _ny * _pen
	var vx := bvx - mx
	var vy := bvy - my
	var vn := vx * _nx + vy * _ny
	if vn >= 0.0:
		return
	if -vn > choc_b:
		choc_b = -vn
		mat_b = mat
	var e: float = REB[mat] if vn < -1.5 else 0.0
	var jn := -vn * (1.0 + e)
	var vt := -vx * _ny + vy * _nx
	var jt: float = -vt
	var lim: float = MU_B[mat] * -vn
	if jt > lim:
		jt = lim
	elif jt < -lim:
		jt = -lim
	bvx += jn * _nx - jt * _ny
	bvy += jn * _ny + jt * _nx


func _rep_ancre(mat: int, mx: float, my: float) -> void:
	hx += _nx * _pen
	hy += _ny * _pen
	var vx := hvx - mx
	var vy := hvy - my
	var vn := vx * _nx + vy * _ny
	if vn >= 0.0:
		return
	if -vn > choc_h:
		choc_h = -vn
	mat_h = mat
	var jn := -vn
	var vt := -vx * _ny + vy * _nx
	var jt: float = -vt
	var lim: float = MU_H[mat] * -vn
	if jt > lim:
		jt = lim
		glisse = absf(vt)
	elif jt < -lim:
		jt = -lim
		glisse = absf(vt)
	hvx += jn * _nx - jt * _ny
	hvy += jn * _ny + jt * _nx
