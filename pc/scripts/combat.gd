class_name Combat
extends Node3D
## Armes et projectiles, communs à la baie et à l'arène. Chaque cible annonce son camp : personne ne blesse le sien.

const ARMES := {
	"impulsion": {"nom": "Impulseur", "cadence": 0.21, "vitesse": 105.0, "degats": 13.0, "guide": 2.4, "coul": Color(0.30, 1.0, 0.85), "son": "arme_impulsion", "mun": -1, "ep": 0.09},
	"rafale": {"nom": "Rafale", "cadence": 0.075, "vitesse": 150.0, "degats": 6.5, "guide": 1.0, "coul": Color(1.0, 0.80, 0.30), "son": "arme_rafale", "mun": 90, "ep": 0.06, "ecart": 0.014},
	"harpon": {"nom": "Harpon", "cadence": 1.05, "vitesse": 0.0, "degats": 62.0, "guide": 0.0, "coul": Color(0.65, 0.75, 1.0), "son": "arme_harpon", "mun": 6, "ep": 0.10},
	"essaim": {"nom": "Essaim", "cadence": 1.3, "vitesse": 34.0, "degats": 24.0, "guide": 5.5, "coul": Color(1.0, 0.42, 0.75), "son": "arme_essaim", "mun": 5, "ep": 0.14, "nb": 3, "souffle": 4.0},
	"argos": {"nom": "Décharge", "cadence": 1.0, "vitesse": 52.0, "degats": 13.0, "guide": 0.5, "coul": Color(1.0, 0.16, 0.10), "son": "tir", "mun": -1, "ep": 0.10},
}

var sons: Sons
var cibles: Array = []              # objets avec : pos(), vit(), rayon, camp, en_vie(), touche(degats, tireur, arme)
var _balles := []
signal touche(tireur: Object, cible: Object, degats: float)

func ajoute(c: Object) -> void:
	cibles.append(c)

func retire(c: Object) -> void:
	cibles.erase(c)

## La cible la plus proche du viseur, visible, dans un cône.
func vise(tireur: Object, p: Vector3, d: Vector3, portee := 130.0, cone := 0.16) -> Object:
	var m: Object = null
	var s := 1e9
	for c in cibles:
		if c == tireur or not c.en_vie() or (c.camp == tireur.camp and c.camp >= 0):
			continue
		var v: Vector3 = c.pos() - p
		var l := v.length()
		if l > portee or l < 0.5:
			continue
		var a := d.angle_to(v)
		if a < cone + c.rayon / l and a + l * 0.0008 < s and voit(p, c.pos()):
			s = a + l * 0.0008
			m = c
	return m

func voit(a: Vector3, b: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1)).is_empty()

## Point à viser pour toucher une cible en mouvement.
static func devance(p: Vector3, c: Object, v: float) -> Vector3:
	if v <= 0.0:
		return c.pos()
	var t: float = p.distance_to(c.pos()) / v
	return c.pos() + c.vit() * t

func tire(tireur: Object, p: Vector3, d: Vector3, nom: String, cible: Object = null, mult := 1.0) -> void:
	var a: Dictionary = ARMES[nom]
	if sons:
		if tireur.camp == 0:
			sons.joue(a.son, 0.5, randf_range(0.95, 1.05))
		else:
			sons.joue_la(a.son, p, 0.8, randf_range(0.92, 1.05), 9.0)
	if cible:
		d = (devance(p, cible, a.vitesse) - p).normalized()
	if a.vitesse <= 0.0:
		_harpon(tireur, p, d, a, mult)
		return
	for i in int(a.get("nb", 1)):
		var dd := d
		var e: float = a.get("ecart", 0.0) + (0.22 if a.has("nb") else 0.0)
		if e > 0.0:
			dd = (d + Vector3(randfn(0, e), randfn(0, e), randfn(0, e))).normalized()
		var n := MeshInstance3D.new()
		var m := BoxMesh.new()
		m.size = Vector3(a.ep, a.ep, 1.6 if a.vitesse > 40.0 else 0.5)
		n.mesh = m
		var x := StandardMaterial3D.new()
		x.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		x.albedo_color = Color(a.coul.r * 6, a.coul.g * 6, a.coul.b * 6)
		n.material_override = x
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var h := MeshInstance3D.new()
		h.mesh = QuadMesh.new()
		h.material_override = Lueurs.halo_mat(a.coul, 1.6, 0.45)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(h)
		add_child(n)
		n.global_position = p + dd * 0.4
		_balles.append({"n": n, "v": dd * float(a.vitesse), "t": 0.0, "de": tireur, "camp": tireur.camp, "a": a, "nom": nom, "cible": cible, "mult": mult})

func _harpon(tireur: Object, p: Vector3, d: Vector3, a: Dictionary, mult: float) -> void:
	var fin := p + d * 220.0
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, fin, 1))
	if not h.is_empty():
		fin = h.position
	var m: Object = null
	var s := p.distance_to(fin)
	for c in cibles:
		if c == tireur or not c.en_vie() or (c.camp == tireur.camp and c.camp >= 0):
			continue
		var q := Geometry3D.get_closest_point_to_segment(c.pos(), p, fin)
		if q.distance_to(c.pos()) < c.rayon + 0.35 and p.distance_to(q) < s:
			s = p.distance_to(q)
			m = c
	if m:
		fin = p + d * s
		_frappe(m, a.degats * mult, tireur, "harpon")
	Effets.trait_(self, p, fin, a.coul, 0.10, 0.4)
	Effets.gerbe(self, fin, a.coul, 16, 10.0, 0.4)

func _frappe(c: Object, d: float, de: Object, arme: String) -> void:
	c.touche(d, de, arme)
	touche.emit(de, c, d)

func _physics_process(dt: float) -> void:
	var esp := get_world_3d().direct_space_state
	var i := 0
	while i < _balles.size():
		var b: Dictionary = _balles[i]
		b.t += dt
		var p: Vector3 = b.n.global_position
		if b.cible and is_instance_valid(b.cible) and b.cible.en_vie():
			var veut: Vector3 = (devance(p, b.cible, b.a.vitesse) - p).normalized()
			var dir: Vector3 = b.v.normalized()
			var an := dir.angle_to(veut)
			if an > 0.001 and an < 1.6:
				b.v = dir.slerp(veut, minf(1.0, b.a.guide * dt / an)) * b.v.length()
		var q: Vector3 = p + b.v * dt
		var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p, q, 1))
		var fini: bool = b.t > (4.5 if b.a.has("souffle") else 1.8)
		var ou := q
		if not h.is_empty():
			fini = true
			ou = h.position
		if not fini or not h.is_empty():
			for c in cibles:
				if not is_instance_valid(b.de):
					b.de = null
				if c == b.de or not c.en_vie() or (c.camp == b.camp and b.camp >= 0):
					continue
				var pr := Geometry3D.get_closest_point_to_segment(c.pos(), p, ou)
				if pr.distance_to(c.pos()) < c.rayon + 0.22:
					fini = true
					ou = pr
					if not b.a.has("souffle"):
						_frappe(c, b.a.degats * b.mult, b.de, b.nom)
					break
		if fini:
			if b.a.has("souffle"):
				Effets.explosion(self, ou, b.a.coul)
				if sons:
					sons.joue_la("explosion", ou, 0.6, 1.4)
				for c in cibles.duplicate():
					if c.en_vie() and c != b.de and (c.camp != b.camp or b.camp < 0) and c.pos().distance_to(ou) < b.a.souffle:
						_frappe(c, b.a.degats * b.mult * (1.0 - 0.5 * c.pos().distance_to(ou) / b.a.souffle), b.de, b.nom)
			elif b.t < 1.8:
				Effets.gerbe(self, ou, b.a.coul, 9, 6.0, 0.3, 0.07)
			b.n.queue_free()
			_balles.remove_at(i)
			continue
		b.n.global_position = q
		b.n.global_basis = Basis.looking_at(b.v.normalized(), Vector3.UP if absf(b.v.normalized().y) < 0.95 else Vector3.RIGHT)
		i += 1

func vide() -> void:
	for b in _balles:
		b.n.queue_free()
	_balles.clear()

## Le joueur vu par les armes.
class Pilote:
	var d: Drone
	var rayon := 0.32
	var camp := 0
	var nom := "Toi"
	var score := 0
	var morts := 0
	var protege := 0.0          # secondes de blindage
	signal touche_(degats: float, de: Object)
	func pos() -> Vector3: return d.global_position
	func vit() -> Vector3: return d.velocity
	func en_vie() -> bool: return d.vivant() and not d.fige and d.visible
	func touche(deg: float, de: Object, _arme: String) -> void:
		if d.invincible > 0.3 or protege > 0.0:
			return
		if d.fig_t >= 0.0:           # une figure au bon moment dévie le tir
			deg *= 0.25
		touche_.emit(deg, de)
