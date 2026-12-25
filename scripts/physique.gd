class_name Physique
extends RefCounted
## Base du solveur 2D : segments rangés en grille, pièces mobiles, contacts. Uniquement + - * / sqrt en flottants 64 bits, pour que
## l'explorateur C++ (tools/elan.cpp) rejoue exactement les mêmes trajectoires.

const RB := 0.48          # rayon de la bouilloire
const G := 13.0
const CELL := 2.0
const X0 := -40.0
const Y0 := -10.0
const NX := 45
const NY := 80

# matières : 0 roche, 1 bois, 2 métal, 3 glace, 4 caoutchouc, 5 neige

var bx := 0.0
var by := 0.0
var bvx := 0.0
var bvy := 0.0
var hx := 0.0
var hy := 0.0
var cx := 0.0             # où porte le regard, pour la caméra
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
				"periode": mob.periode, "phase": mob.phase, "ox": 0.0, "oy": 0.0, "vx": 0.0, "vy": 0.0,
				"dx2": mob.get("dx2", 0.0), "dy2": mob.get("dy2", 0.0), "tour": mob.get("tour", 0.0), "cx": mob.get("cx", 0.0), "cy": mob.get("cy", 0.0),
				"tc": cos(mob.get("tour", 0.0) / 60.0), "ts": sin(mob.get("tour", 0.0) / 60.0), "friable": mob.get("friable", false), "absent": 0.0, "use": 0.0}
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
	cx = ox; cy = oy
	hx = x + ox; hy = y + oy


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


func _cellule(x: float, y: float) -> PackedInt32Array:
	var i := int(floor((x - X0) / CELL))
	var j := int(floor((y - Y0) / CELL))
	if i < 0 or j < 0 or i >= NX or j >= NY:
		return PackedInt32Array()
	return grille[j * NX + i]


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
