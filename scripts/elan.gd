class_name Elan
extends Physique
## Le mode par défaut : on vise, on lâche, Bernard bondit et l'ancre s'accroche toute seule.
## Une seule relance en l'air, rendue à chaque prise. Uniquement + - * / sqrt, comme
## Physique, pour que tools/elan.cpp rejoue exactement les mêmes bonds.

const PAS_S := 3
const DTE := 1.0 / 180.0
const GE := 22.0
const VBOND := 13.0           # bond maximal : 3,8 m de haut, 7,7 m de large
const VMINI := 0.35           # part de vitesse d'un bond à peine tiré
const RELANCE := 0.88         # force de la relance en l'air
const VCHUTE := 21.0
const RBULLE := 0.95
const REBOND := 13.0
enum { VOL, PRISE, BULLE }

# matières propres à ce mode : 6 algues (on glisse), 7 paroi invisible
var mode := VOL
var relance := true
var sol := 0                  # images restantes où l'on peut bondir d'une surface glissante
var temps := 0.0
var nx := 0.0
var ny := 1.0
var bulles: Array = []        # {x, y, dx, dy, periode, phase, px, py, eteinte}
var oursins: Array = []       # {x, y, r, dx, dy, periode, phase, px, py}
var bulle := -1
var pique := false            # vient de toucher un oursin
var accroche := false         # vient de s'accrocher
var rebondi := false
var _mob := -1
var _ox := 0.0
var _oy := 0.0
var _pb: Array = []           # bulles et oursins proches, triés une fois par image
var _po: Array = []
var _air := 0.0               # temps depuis le dernier bond


func installer(niveau: Niveau) -> void:
	charger(niveau.pieces)
	bulles = niveau.bulles.duplicate(true)
	oursins = niveau.oursins.duplicate(true)
	for b in bulles:
		b.eteinte = 0.0
	for l in [bulles, oursins]:
		for b in l:
			b.px = b.x
			b.py = b.y


## Aide à l'accroche : généreuse en bas, nulle tout en haut. C'est elle qui fait
## venir la difficulté par la précision, sans toucher aux commandes.
static func aide(y: float) -> float:
	var a := 0.30 * (1.0 - (y - 14.0) / 76.0)
	if a > 0.30:
		return 0.30
	if a < 0.02:
		return 0.02
	return a


func placer(x: float, y: float, ox := 0.5, oy := -0.3) -> void:
	super(x, y, ox, oy)
	mode = VOL
	relance = true
	sol = 0
	bulle = -1
	_mob = -1
	_air = 1.0


func peut() -> bool:
	return mode != VOL or sol > 0 or relance


## (dx, dy) : direction et force, longueur 0 à 1.
func vitesse(dx: float, dy: float) -> Vector2:
	var v := _depart(dx, dy)
	return Vector2(v[0], v[1])


func _depart(dx: float, dy: float) -> PackedFloat64Array:
	var p := sqrt(dx * dx + dy * dy)
	if p < 1e-6:
		return PackedFloat64Array([0.0, 0.0])
	dx = dx / p
	dy = dy / p
	if p > 1.0:
		p = 1.0
	if mode == PRISE:
		# jamais vers la paroi : le bond la longe
		var k := dx * nx + dy * ny
		if k < 0.12:
			dx += nx * (0.12 - k)
			dy += ny * (0.12 - k)
			var l := sqrt(dx * dx + dy * dy)
			dx = dx / l
			dy = dy / l
	var v := VBOND * (VMINI + (1.0 - VMINI) * p)
	if mode == VOL and sol <= 0:
		v = v * RELANCE
	return PackedFloat64Array([dx * v, dy * v])


func bondir(dx: float, dy: float) -> bool:
	if not peut():
		return false
	var v := _depart(dx, dy)
	if mode == VOL and sol <= 0:
		relance = false
	if mode == BULLE:
		bulles[bulle].eteinte = 1.6
	bvx = v[0]
	bvy = v[1]
	mode = VOL
	bulle = -1
	_mob = -1
	sol = 0
	_air = 0.0
	return true


func _onde_de(o: Dictionary, t: float) -> float:
	return onde(t / o.periode + o.phase)


## Avance d'une image, ralentie par k (visée en l'air).
func avancer(k := 1.0) -> void:
	choc_h = 0.0; choc_b = 0.0; mat_h = -1; mat_b = -1; glisse = 0.0
	pique = false; accroche = false; rebondi = false
	image += 1
	temps += k / 60.0
	for m in mobiles:
		var o := _onde_de(m, temps)
		m.ox = m.dx * o
		m.oy = m.dy * o
	for b in bulles:
		var o := _onde_de(b, temps)
		b.px = b.x + b.dx * o
		b.py = b.y + b.dy * o
		if b.eteinte > 0.0:
			b.eteinte -= k / 60.0
	_po.clear()
	for b in oursins:
		var o := _onde_de(b, temps)
		b.px = b.x + b.dx * o
		b.py = b.y + b.dy * o
		if absf(bx - b.px) < 2.5 and absf(by - b.py) < 2.5:
			_po.append(b)
	if mode == PRISE:
		var x := _ox
		var y := _oy
		if _mob >= 0:
			x += mobiles[_mob].ox
			y += mobiles[_mob].oy
		bx += (x - bx) * 0.4
		by += (y - by) * 0.4
		mat_h = 0
		_oursins()
		return
	if mode == BULLE:
		bx += (bulles[bulle].px - bx) * 0.3
		by += (bulles[bulle].py - by) * 0.3
		return
	if sol > 0:
		sol -= 1
	_pb.clear()
	for i in bulles.size():
		var b: Dictionary = bulles[i]
		if b.eteinte <= 0.0 and absf(bx - b.px) < 2.0 and absf(by - b.py) < 2.0:
			_pb.append(i)
	var dt := DTE * k
	for s in PAS_S:
		_air += dt
		bvy -= GE * gravite(by) / G * dt
		if bvy < -VCHUTE:
			bvy = -VCHUTE
		bx += bvx * dt
		by += bvy * dt
		_oursins()
		_bulles()
		if mode != VOL:
			return
		_contacts()
		if mode != VOL:
			return


func _oursins() -> void:
	for o in _po:
		var x: float = bx - o.px
		var y: float = by - o.py
		var r: float = o.r + RB
		var d2 := x * x + y * y
		if d2 < r * r and d2 > 1e-9:
			var d := sqrt(d2)
			bx += x / d * (r - d)
			by += y / d * (r - d)
			bvx = x / d * 8.0
			bvy = y / d * 8.0 + 2.5
			mode = VOL
			_mob = -1
			sol = 0
			_air = 0.0
			relance = true
			pique = true
			return


func _bulles() -> void:
	for i in _pb:
		var b: Dictionary = bulles[i]
		var x: float = bx - b.px
		var y: float = by - b.py
		if x * x + y * y < RBULLE * RBULLE:
			mode = BULLE
			bulle = i
			bvx = 0.0
			bvy = 0.0
			relance = true
			accroche = true
			return


func _contacts() -> void:
	for id in _cellule(bx, by):
		if _proche(bx, by, sax[id], say[id], sbx[id], sby[id], RB):
			_toucher(smat[id], -1)
			if mode != VOL:
				return
	for i in mobiles.size():
		var m: Dictionary = mobiles[i]
		var x: float = bx - m.ox
		var y: float = by - m.oy
		if x > m.x0 and x < m.x1 and y > m.y0 and y < m.y1:
			var s: PackedFloat64Array = m.segs
			for k in range(0, s.size(), 4):
				if _proche(bx - m.ox, by - m.oy, s[k], s[k + 1], s[k + 2], s[k + 3], RB):
					_toucher(m.mat, i)
					if mode != VOL:
						return
	# l'ancre rattrape un rebord frôlé en redescendant
	if bvy > 0.0 or _air < 0.15:
		return
	var a := aide(by)
	for id in _cellule(bx, by):
		if smat[id] != 3 and smat[id] != 4 and smat[id] < 6 and _proche(bx, by, sax[id], say[id], sbx[id], sby[id], RB + a) and _ny > 0.15:
			_pen -= a
			_agripper(smat[id], -1)
			return
	for i in mobiles.size():
		var m: Dictionary = mobiles[i]
		var x: float = bx - m.ox
		var y: float = by - m.oy
		if m.mat != 4 and x > m.x0 and x < m.x1 and y > m.y0 and y < m.y1:
			var s: PackedFloat64Array = m.segs
			for k in range(0, s.size(), 4):
				if _proche(bx - m.ox, by - m.oy, s[k], s[k + 1], s[k + 2], s[k + 3], RB + a) and _ny > 0.15:
					_pen -= a
					_agripper(m.mat, i)
					return


func _toucher(mat: int, mob: int) -> void:
	var vn := bvx * _nx + bvy * _ny
	if mat != 3 and mat != 4 and mat < 6:
		if vn < 0.0:
			_agripper(mat, mob)
		return
	bx += _nx * _pen
	by += _ny * _pen
	if mat == 3 and _ny > 0.4:
		sol = 8
		relance = true
		nx = _nx
		ny = _ny
	if vn >= 0.0:
		return
	if -vn > choc_b:
		choc_b = -vn
		mat_b = mat
	if mat == 4:
		var v := -vn * 0.9
		if v < REBOND:
			v = REBOND
		bvx += (v - vn) * _nx
		bvy += (v - vn) * _ny
		relance = true
		rebondi = true
		return
	bvx -= vn * _nx
	bvy -= vn * _ny
	# glace et algues : un frottement léger, on glisse
	var f := 0.02 if mat == 3 else (0.022 if mat == 6 else 0.0)
	bvx -= bvx * f
	bvy -= bvy * f


func _agripper(mat: int, mob: int) -> void:
	choc_h = sqrt(bvx * bvx + bvy * bvy)
	mat_h = mat
	mode = PRISE
	_mob = mob
	nx = _nx
	ny = _ny
	_ox = bx + _nx * _pen
	_oy = by + _ny * _pen
	if mob >= 0:
		_ox -= mobiles[mob].ox
		_oy -= mobiles[mob].oy
	bvx = 0.0
	bvy = 0.0
	relance = true
	accroche = true


## Trajectoire exacte du bond visé : [points, prise trouvée, oursin touché].
func predire(dx: float, dy: float, duree: float) -> Array:
	var s := [bx, by, bvx, bvy, mode, relance, sol, temps, nx, ny, bulle, _mob, _ox, _oy, _air, image, choc_h, choc_b, mat_h, mat_b, pique, accroche, rebondi]
	var et := PackedFloat64Array()
	for b in bulles:
		et.append(b.eteinte)
	var pts := PackedVector2Array([Vector2(bx, by)])
	bondir(dx, dy)
	var pris := false
	var danger := false
	for i in int(duree * 60.0):
		avancer()
		pts.append(Vector2(bx, by))
		if mode != VOL:
			pris = true
			pts.append(Vector2(_ox + (mobiles[_mob].ox if _mob >= 0 else 0.0), _oy + (mobiles[_mob].oy if _mob >= 0 else 0.0)) if mode == PRISE else Vector2(bulles[bulle].px, bulles[bulle].py))
			break
		if pique or by < -6.0:
			danger = pique
			break
	bx = s[0]; by = s[1]; bvx = s[2]; bvy = s[3]; mode = s[4]; relance = s[5]; sol = s[6]; temps = s[7]
	nx = s[8]; ny = s[9]; bulle = s[10]; _mob = s[11]; _ox = s[12]; _oy = s[13]; _air = s[14]; image = s[15]
	choc_h = s[16]; choc_b = s[17]; mat_h = s[18]; mat_b = s[19]; pique = s[20]; accroche = s[21]; rebondi = s[22]
	for i in bulles.size():
		bulles[i].eteinte = et[i]
	# les mobiles reprennent leur place de l'instant présent
	for m in mobiles:
		var o := _onde_de(m, temps)
		m.ox = m.dx * o
		m.oy = m.dy * o
	for l in [bulles, oursins]:
		for b in l:
			var o := _onde_de(b, temps)
			b.px = b.x + b.dx * o
			b.py = b.y + b.dy * o
	return [pts, pris, danger]
