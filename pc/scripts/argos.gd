class_name Argos
extends Node3D
## Le regard d'Argos : patrouilles dans les quartiers éteints, alerte de zéro à cinq, chasseurs.

var jeu: Partie
var niveau := 0.0                   # 0..5
var patrouilles: Array[Machine] = []
var chasseurs: Array[Machine] = []
var actif := true
var vu := 0.0                       # 0..1 : une patrouille est en train de te repérer
var cache := 0.0                    # secondes sans être vu
var forces := 0                     # chasseurs imposés par une mission
var _tic := 0
var _delai := 0.0
signal alerte(n: int)
signal seme

func etoiles() -> int:
	return int(ceil(niveau - 0.05))

func monte(n: float) -> void:
	if not actif or Etat.d.balade:
		return
	var a := etoiles()
	niveau = minf(5.0, niveau + n)
	cache = 0.0
	if etoiles() > a:
		alerte.emit(etoiles())

func calme() -> void:
	niveau = 0.0
	forces = 0
	for m in chasseurs:
		if is_instance_valid(m) and m.en_vie():
			m.chasse = false
			m.cible = null
			m.laisse = 60.0
			m.ancre = m.global_position + Vector3(randf_range(-150, 150), 30, randf_range(-150, 150))
			m.but = m.ancre
			m.get_tree().create_timer(14.0, false).timeout.connect(func() -> void:
				if is_instance_valid(m): m.queue_free())
	chasseurs.clear()

func vide() -> void:
	for m in patrouilles + chasseurs:
		if is_instance_valid(m):
			m.queue_free()
	patrouilles.clear()
	chasseurs.clear()
	niveau = 0.0
	vu = 0.0
	forces = 0

func cree(p: Vector3, chasse := false) -> Machine:
	var m := Machine.new()
	m.vie = 26.0 if not chasse else 38.0 + 4.0 * jeu.acte()
	m.vie_max = m.vie
	m.vmax = 16.0 + (2.0 + jeu.acte() * 1.0 if chasse else 0.0)
	m.adresse = 0.25 + 0.10 * jeu.acte()
	m.chasse = chasse
	add_child(m)
	m.global_position = p
	m.prepare(jeu.combat)
	m.detruite.connect(_detruite)
	if chasse:
		m.cible = jeu.pilote
		chasseurs.append(m)
	else:
		patrouilles.append(m)
	return m

func _detruite(m: Machine, par: Object) -> void:
	patrouilles.erase(m)
	chasseurs.erase(m)
	if par == jeu.pilote:
		jeu.figures.ajoute("Drone d'Argos abattu", 350, "abattu")
		jeu.gagne_eclats(4, m.global_position)
		jeu.recit.abattu()
		if forces == 0 and not jeu.recit.combat_en_cours():
			monte(0.5)

## Un endroit libre à quelque distance du drone, hors de vue si possible.
func place_autour(d0: float, d1: float) -> Vector3:
	var c := jeu.drone.global_position
	for i in 24:
		var a := randf() * TAU
		var p := c + Vector3(cos(a), 0, sin(a)) * randf_range(d0, d1)
		p.y = maxf(maxf(Relief.hauteur(p.x, p.z), 0.0) + 12.0, c.y + randf_range(-4, 14))
		if libre(p) and (i > 12 or not jeu.combat.voit(p, c)):
			return p
	return c + Vector3.UP * d1

func libre(p: Vector3, r := 1.2) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var f := SphereShape3D.new()
	f.radius = r
	q.shape = f
	q.transform.origin = p
	q.collision_mask = 1
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _physics_process(dt: float) -> void:
	_tic += 1
	if jeu == null or not jeu.lancee:
		return
	if Etat.d.balade or not actif:
		if not patrouilles.is_empty() or not chasseurs.is_empty():
			vide()
		return
	var p := jeu.drone.global_position
	if _tic % 60 == 0:
		_peuple(p)
	# repérage par les patrouilles
	if _tic % 6 == 0:
		var repere := false
		var discret := 1.0 if jeu.drone.phare > 0.3 or jeu.monde.ciel.nuit < 0.5 else 0.6
		for m in patrouilles:
			if not is_instance_valid(m) or not m.en_vie() or m.sonne > 0.0:
				continue
			var v := p - m.global_position
			var d := v.length()
			if m.vue_t > 5.0 or (d < 48.0 * discret and m.regard().angle_to(v) < 0.85 or d < 9.0) and jeu.drone.vivant() and jeu.combat.voit(m.global_position, p):
				repere = true
				m.but = p + Vector3.UP * 4.0
				if vu >= 1.0 or m.vue_t > 5.0:
					patrouilles.erase(m)
					m.chasse = true
					m.cible = jeu.pilote
					chasseurs.append(m)
					vu = 0.0
					monte(1.0)
					jeu.sons.joue("reperage", 0.7)
					break
		# les projecteurs des mâts : traverser un faisceau alerte, y rester déclenche la chasse
		var faisceau := false
		if jeu.drone.vivant():
			for q in jeu.mats:
				var mt: Mat = jeu.mats[q]
				if mt.allume and mt.eclaire(p) and jeu.combat.voit(mt.oeil(), p):
					faisceau = true
		if faisceau and not repere:
			vu = clampf(vu + dt * 6.0 * 2.0, 0.0, 1.0)
			if vu >= 1.0:
				vu = 0.0
				monte(1.0)
				jeu.sons.joue("reperage", 0.7)
		vu = clampf(vu + (dt * 6.0 / 1.1 if repere else 0.0 if faisceau else -dt * 6.0 / 2.0), 0.0, 1.0)
	# chasse
	if etoiles() > 0 or forces > 0:
		var v := false
		for m in chasseurs.duplicate():
			if not is_instance_valid(m):
				chasseurs.erase(m)
				continue
			v = v or m.vue_t > 0.0
			if m.global_position.distance_to(p) > 260.0:
				m.global_position = place_autour(70.0, 100.0)
				m.reset_physics_interpolation()
		cache = 0.0 if v else cache + dt
		_delai -= dt
		var veut := maxi(forces, [0, 1, 2, 3, 4, 6][etoiles()])
		if chasseurs.size() < veut and _delai <= 0.0 and (cache < 5.0 or forces > 0):
			_delai = 3.5
			cree(place_autour(55.0, 85.0), true)
		if forces == 0 and cache > 8.0:
			niveau = maxf(0.0, niveau - dt / 5.0)
			if niveau <= 0.0:
				calme()
				seme.emit()

func _peuple(p: Vector3) -> void:
	for m in patrouilles.duplicate():
		if not is_instance_valid(m) or m.global_position.distance_to(p) > 420.0:
			patrouilles.erase(m)
			if is_instance_valid(m):
				m.queue_free()
	var q := Baie.quartier(p)
	if q == "" or Etat.a("relais", q) or jeu.acte() < 1:
		return
	if patrouilles.size() < 2 + mini(2, jeu.acte()) and chasseurs.is_empty():
		var c: Vector2 = Baie.QUARTIERS[q].c
		for i in 8:
			var a := randf() * TAU
			var r: float = Baie.QUARTIERS[q].r * randf_range(0.15, 0.75)
			var x := Baie.sol(c.x + cos(a) * r, c.y + sin(a) * r, randf_range(10, 24))
			if x.distance_to(p) > 90.0 and libre(x):
				var m := cree(x)
				m.ancre = x
				m.laisse = 70.0
				m.but = x
				return

## Impulsion électromagnétique : tout ce qui est proche décroche.
func iem(p: Vector3, r: float) -> int:
	var n := 0
	for m in patrouilles + chasseurs:
		if is_instance_valid(m) and m.en_vie() and m.global_position.distance_to(p) < r:
			m.paralyse(7.0)
			n += 1
	return n
