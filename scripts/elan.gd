class_name Elan
extends Physique
## On vise, on lâche, Bernard bondit et l'ancre s'accroche toute seule.
## Une seule relance en l'air, rendue à chaque prise. Uniquement + - * / sqrt, comme
## Physique, pour que tools/elan.cpp rejoue exactement les mêmes bonds.

const PAS_S := 3
const DTE := 1.0 / 180.0
const GE := 22.0              # avec un bond à 13 m/s : 3,8 m de haut, 7,7 m de large
const VMINI := 0.35           # part de vitesse d'un bond à peine tiré
const RELANCE := 0.88         # force de la relance en l'air
const TENUE := 1.7            # secondes avant qu'une prise friable cède
const VCOURANT := 9.0         # un courant n'accélère pas au-delà
const RBULLE := 0.95
const REBOND := 13.0
enum { VOL, PRISE, BULLE }

# matières en plus : 6 algues (on glisse), 7 paroi invisible
var mode := VOL
var relance := true
var sol := 0                  # images restantes où l'on peut bondir d'une surface glissante
var temps := 0.0
var nx := 0.0
var ny := 1.0
var bulles: Array = []        # {x, y, dx, dy, periode, phase, px, py, eteinte}
var oursins: Array = []       # {x, y, r, dx, dy, periode, phase, px, py}
var courants: Array = []
var niv: Niveau
var bulle := -1
var pique := false            # vient de toucher un oursin
var accroche := false         # vient de s'accrocher
var rebondi := false
var cede := false             # la prise vient de lâcher
var porte := false            # un courant le pousse
var _mob := -1
var _ox := 0.0
var _oy := 0.0
var _pb: Array = []           # bulles et oursins proches, triés une fois par image
var _po: Array = []
var _air := 0.0               # temps depuis le dernier bond


func installer(niveau: Niveau) -> void:
	niv = niveau
	courants = niveau.courants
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
func aide(y: float) -> float:
	var u := (y - niv.aide_y.x) / (niv.aide_y.y - niv.aide_y.x)
	if u < 0.0:
		u = 0.0
	elif u > 1.0:
		u = 1.0
	return niv.aide_bas + (niv.aide_haut - niv.aide_bas) * u


func _poids(y: float) -> float:
	return GE * niv.pesanteur * (gravite(y) / G if niv.lune else 1.0)


func placer(x: float, y: float, ox := 0.5, oy := -0.3) -> void:
	super(x, y, ox, oy)
	mode = VOL
	relance = true
	sol = 0
	bulle = -1
	_mob = -1
	_air = 1.0


## Tout revient à l'instant zéro, pour une nouvelle course.
func remise() -> void:
	temps = 0.0
	for m in mobiles:
		m.absent = 0.0
		m.use = 0.0
	for b in bulles:
		b.eteinte = 0.0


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
	var v := niv.vbond * (VMINI + (1.0 - VMINI) * p)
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


## Un courant à période (geyser) souffle la moitié du temps.
static func souffle(c: Dictionary, t: float) -> bool:
	return c.periode <= 0.0 or onde(t / c.periode + c.phase) > 0.0


func _onde_de(o: Dictionary, t: float) -> float:
	return onde(t / o.periode + o.phase)


## Avance d'une image, ralentie par k (visée en l'air).
func avancer(k := 1.0) -> void:
	choc_h = 0.0; choc_b = 0.0; mat_h = -1; mat_b = -1;
	pique = false; accroche = false; rebondi = false; cede = false; porte = false
	image += 1
	temps += k / 60.0
	for m in mobiles:
		var o := _onde_de(m, temps)
		var o2 := onde(temps / m.periode + m.phase + 0.25)
		m.ox = m.dx * o + m.dx2 * o2
		m.oy = m.dy * o + m.dy2 * o2
		if m.absent > 0.0:
			m.absent -= k / 60.0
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
			var m: Dictionary = mobiles[_mob]
			if m.tour != 0.0:
				# l'engrenage emporte la prise
				var rx: float = _ox - m.cx
				var ry: float = _oy - m.cy
				_ox = m.cx + rx * m.tc - ry * m.ts
				_oy = m.cy + rx * m.ts + ry * m.tc
				rx = nx
				nx = rx * m.tc - ny * m.ts
				ny = rx * m.ts + ny * m.tc
				x = _ox
				y = _oy
			x += m.ox
			y += m.oy
			if m.friable:
				m.use += k / 60.0
				if m.use > TENUE:
					m.use = 0.0
					m.absent = 2.5
					mode = VOL
					_mob = -1
					cede = true
					return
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
		bvy -= _poids(by) * dt
		for c in courants:
			if bx > c.x0 and bx < c.x1 and by > c.y0 and by < c.y1 and souffle(c, temps) and bvx * c.ux + bvy * c.uy < VCOURANT:
				bvx += c.ux * c.force * dt
				bvy += c.uy * c.force * dt
				porte = true
		if bvy < -niv.vchute:
			bvy = -niv.vchute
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
		if m.absent <= 0.0 and x > m.x0 and x < m.x1 and y > m.y0 and y < m.y1:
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
		if m.absent <= 0.0 and m.mat != 4 and x > m.x0 and x < m.x1 and y > m.y0 and y < m.y1:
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
		mobiles[mob].use = 0.0
		_ox -= mobiles[mob].ox
		_oy -= mobiles[mob].oy
	bvx = 0.0
	bvy = 0.0
	relance = true
	accroche = true
