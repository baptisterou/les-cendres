class_name Drone
extends CharacterBody3D
## Le drone : la physique vient de Quadri (moteurs, poids, air). En « Assisté », un contrôleur de vol
## traduit « va où je regarde » en inclinaison et en poussée ; en « Acro », les manches parlent aux moteurs.

signal choc(force: float)
signal ecrase
signal revenu
signal figure_lancee(nom: String)
signal eclabousse(force: float)
signal plus_de_batterie
signal retourne                       # remis à l'endroit par un demi-tonneau

enum { FLUIDE, ACRO }

const MODELES := {
	"luciole": {"nom": "Luciole", "vmax": 13.5, "turbo": 23.0, "nerf": 4.4, "tour": 2.7, "rayon": 0.20, "coque": 120.0, "masse": 0.65, "force": 7.0, "air": 0.014,
		"mot": "Souple et solide. Parfaite pour découvrir.", "teinte": Color(0.10, 0.12, 0.13), "led": Color(0.2, 1.0, 0.8), "taille": 1.0},
	"frelon": {"nom": "Frelon", "vmax": 17.0, "turbo": 30.0, "nerf": 3.9, "tour": 3.0, "rayon": 0.21, "coque": 90.0, "masse": 0.74, "force": 9.0, "air": 0.013,
		"mot": "Une fusée. Il glisse, il hurle, il pardonne moins.", "teinte": Color(0.42, 0.10, 0.05), "led": Color(1.0, 0.55, 0.12), "taille": 1.08},
	"moustique": {"nom": "Moustique", "vmax": 14.5, "turbo": 24.0, "nerf": 6.0, "tour": 3.5, "rayon": 0.11, "coque": 65.0, "masse": 0.19, "force": 8.0, "air": 0.016,
		"mot": "Minuscule et vif : il passe partout, au moindre choc il souffre.", "teinte": Color(0.13, 0.10, 0.22), "led": Color(0.75, 0.4, 1.0), "taille": 0.6},
	"iris": {"nom": "Iris", "vmax": 16.0, "turbo": 28.0, "nerf": 5.6, "tour": 3.2, "rayon": 0.17, "coque": 110.0, "masse": 0.52, "force": 9.5, "air": 0.015,
		"mot": "Le sien. Réglé à la main, au gramme près.", "teinte": Color(0.70, 0.72, 0.74), "led": Color(1.0, 0.45, 0.75), "taille": 0.9},
}

var spec: Dictionary = MODELES.luciole
var modele_nom := "luciole"
var mode := FLUIDE
# commandes, remplies par l'interface ou par le robot d'essai
var cmd_va := Vector2.ZERO      # x : côté, y : avant
var cmd_vue := Vector2.ZERO     # x : droite, y : haut
var cmd_monte := 0.0               # monter, descendre
var cmd_turbo := false
var cmd_glisse := false

var cap := 0.0
var tangage := 0.0
var attitude := Quaternion.IDENTITY   # mode Acro
var taux := Vector2.ZERO
var roulis := 0.0
var energie := 100.0
var coque := 100.0
var fige := true
var invincible := 0.0
var turbo_actif := false
var turbo_gratuit := false
var glisse := false
var elan := 0.0                        # 0..1 : la grande vitesse, qui vient en tenant le turbo au-dessus de tout
var solide := false                   # vol libre : on rebondit, on ne casse pas
var fig_axe := Vector3.ZERO
var fig_t := -1.0
var fig_duree := 0.5
var fig_nb := 0
var pres := {"g": 9.0, "d": 9.0, "h": 9.0, "b": 9.0, "min": 9.0}
var phare := 0.0
var phare_force := -1.0               # -1 : automatique, 0 éteint, 1 allumé
const GAIN_MISSION := 10.0            # secondes d'autonomie gagnées à chaque mission terminée
var autonomie := 180.0                # secondes : trois minutes
var batterie := 180.0
var infini := false                   # balade : la batterie ne descend pas
var ouverture := 1.0                  # part de ciel visible
var libre := 1.0                      # place devant et autour : règle l'allure
var ciel: Ciel
var bonus_vitesse := 1.0
var secousse := 0.0
var vue_poursuite := false
var champ := 88.0
var inverse_vue := false
var roulis_camera := true
var tours := 0.0                      # régime moteur 0..1
var cam: Camera3D
var visuel: ModeleDrone
var lampe: SpotLight3D
var historique: Array = []
var sains: Array[Vector3] = []        # derniers endroits dégagés
var _forme: SphereShape3D
var _tick := 0
var _mort := -1.0
var _repos := 0.0
var _nudge := Vector3.ZERO
var _cam_pos := Vector3.ZERO
var _demi := 0.0                      # demi-tonneau qui remet la vue à l'endroit
var boucle := 0.0                     # angle de looping parcouru
var _coince := 0.0
var _avant_p := Vector3.ZERO
var _sortie := Vector3.ZERO
var quad := Quadri.new()
var _rafale := 0.0
var _ciel_i := 0
var _ciel_vu := PackedFloat32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])

func _ready() -> void:
	collision_layer = 2
	collision_mask = 1 | 4
	_forme = SphereShape3D.new()
	var c := CollisionShape3D.new()
	c.shape = _forme
	add_child(c)
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	cam = Camera3D.new()
	cam.top_level = true
	cam.near = 0.05
	cam.far = 16000.0
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.make_current()
	lampe = SpotLight3D.new()
	lampe.spot_range = 60.0
	lampe.spot_angle = 38.0
	lampe.spot_attenuation = 0.8
	lampe.light_color = Color(1.0, 0.93, 0.82)
	lampe.shadow_enabled = true
	lampe.light_volumetric_fog_energy = 0.6
	lampe.top_level = true
	lampe.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(lampe)
	choisis(modele_nom)

func choisis(nom: String) -> void:
	modele_nom = nom
	spec = MODELES[nom]
	_forme.radius = spec.rayon
	quad.regle(spec)
	autonomie = 180.0 + 20.0 * Etat.niveau("batterie") + GAIN_MISSION * mini(int(Etat.d.chapitre), Histoire.nb())     # trois minutes, puis chaque mission finie en ajoute
	coque = spec.coque * (1.0 + 0.15 * Etat.niveau("coque"))
	if visuel:
		visuel.queue_free()
	visuel = ModeleDrone.new()
	add_child(visuel)
	visuel.construis(spec, Etat.peau())

func place(p: Vector3, c: float) -> void:
	global_position = p
	cap = c
	tangage = 0.0
	attitude = Quaternion(Vector3.UP, c)
	quad.remise(c)
	velocity = Vector3.ZERO
	taux = Vector2.ZERO
	roulis = 0.0
	fig_t = -1.0
	_mort = -1.0
	_nudge = Vector3.ZERO
	_coince = 0.0
	_forme.radius = spec.rayon
	historique.clear()
	sains.clear()
	_demi = 0.0
	boucle = 0.0
	coque = coque_max()
	energie = 100.0
	elan = 0.0
	visible = true
	_cam_pos = p
	secousse = 0.0
	reset_physics_interpolation()

func coque_max() -> float:
	return spec.coque * (1.0 + 0.15 * Etat.niveau("coque"))

func avant() -> Vector3:
	if mode == ACRO:
		return -(Basis(attitude) * Basis(Vector3.RIGHT, 0.42)).z
	return -(Basis(Vector3.UP, cap) * Basis(Vector3.RIGHT, tangage)).z

func vivant() -> bool:
	return _mort < 0.0

## Lance une figure ; relancée en plein vol, elle s'ajoute.
func lance_figure(sens: Vector2) -> void:
	if fige or not vivant() or mode == ACRO:
		return
	var axe := Vector3.RIGHT
	var nom := "avant"
	if absf(sens.x) > absf(sens.y) and absf(sens.x) > 0.3:
		axe = Vector3(0, 0, -signf(sens.x))
		nom = "droite" if sens.x > 0 else "gauche"
	elif sens.y < -0.3:
		nom = "arriere"
	else:
		axe = Vector3.LEFT
	if fig_t >= 0.0:
		if axe == fig_axe and fig_nb < 4:
			fig_nb += 1
			figure_lancee.emit(nom)
		return
	fig_axe = axe
	fig_t = 0.0
	fig_nb = 1
	figure_lancee.emit(nom)

func _physics_process(dt: float) -> void:
	_tick += 1
	if _mort >= 0.0:
		_mort += dt
		velocity = quad.pas(dt, quad.om * 1.02, 0.0, velocity)      # moteurs coupés : il tombe en tournoyant
		move_and_collide(velocity * dt)
		if _mort > 0.75:
			_ressuscite()
		return
	if fige:
		return
	invincible = maxf(0.0, invincible - dt)
	if not infini:
		var av := batterie
		batterie = maxf(0.0, batterie - dt)
		if batterie <= 0.0 and av > 0.0:
			plus_de_batterie.emit()
	if _tick % 2 == 0:
		_sonde()
	quad.sol = pres.b
	quad.plafond = pres.h
	_vent()
	quad.brasse = mode == ACRO
	if mode == ACRO:
		_vole_acro(dt)
	else:
		_vole_fluide(dt)
	_avance(dt)
	_decoince(dt)
	if _tick % 12 == 0:
		historique.append([global_position, cap, velocity, pres.min])
		if historique.size() > 60:
			historique.pop_front()
		if pres.min > 0.3 and (sains.is_empty() or sains[-1].distance_to(global_position) > 0.6):
			sains.append(global_position)
			if sains.size() > 40:
				sains.pop_front()

func _vole_fluide(dt: float) -> void:
	var t: float = spec.tour
	var vis := Vector2(cmd_vue.x, cmd_vue.y * (-1.0 if inverse_vue else 1.0))
	glisse = cmd_glisse
	var g := 1.45 if glisse else 1.0
	var allure := velocity.length()
	taux = taux.lerp(Vector2(-vis.x * t * g, vis.y * t * 0.72), 1.0 - exp(-13.0 * dt))
	# aucune butée : manche tenu, le drone passe la verticale et enchaîne les loopings.
	# Une fois lancé au-delà de 60°, il tourne plus vite pour boucler franchement.
	var envers := cos(tangage)
	cap = wrapf(cap + taux.x * dt * (1.0 if envers > -0.05 else -1.0), -PI, PI)
	var dt_ := taux.y * dt * (1.0 + 1.3 * smoothstep(0.55, -0.1, envers) * smoothstep(0.35, 0.8, absf(vis.y)))
	tangage = wrapf(tangage + dt_, -PI, PI)
	boucle = boucle + dt_ if signf(dt_) == signf(boucle) or absf(dt_) < 0.002 else dt_
	if absf(vis.y) < 0.05 and absf(tangage) < 0.5:
		boucle = 0.0
	# l'horizon revient doucement quand on lâche
	_repos = 0.0 if absf(vis.y) > 0.05 else _repos + dt
	if _repos > 0.7 and absf(tangage) < 0.55 and cmd_va.y > 0.1:
		tangage *= exp(-0.9 * dt)
	if _repos > 0.30 and absf(tangage) > 1.45:      # manche lâché tête en bas : un drone ne tient pas sur le dos
		if absf(tangage) < 2.2:
			tangage = move_toward(tangage, signf(tangage) * 1.40, 3.0 * dt)
		else:
			tangage = signf(tangage) * PI - tangage
			cap = wrapf(cap + PI, -PI, PI)
			_demi = PI
			boucle = 0.0
			retourne.emit()
	_demi = move_toward(_demi, 0.0, dt * (2.0 + _demi * 3.0))
	var b := Basis(Vector3.UP, cap)
	var dir := avant()
	turbo_actif = cmd_turbo and (energie > 1.0 or turbo_gratuit) and cmd_va.y > -0.2
	var haut := global_position.y - maxf(0.0, Baie.sol(global_position.x, global_position.z, 0.0).y)
	var large := smoothstep(0.55, 0.95, libre) * smoothstep(9.0, 26.0, haut) if turbo_actif and absf(tangage) < 1.2 else 0.0
	elan = move_toward(elan, large, dt * (0.28 if large > elan else 1.6))
	if turbo_actif and not turbo_gratuit:      # au-dessus des toits, l'air porte : le turbo ne s'épuise plus
		energie = clampf(energie - ((24.0 - 3.0 * Etat.niveau("turbo")) * (1.0 - large) - 5.0 * large) * dt, 0.0, 100.0)
	elif not turbo_actif:
		energie = minf(100.0, energie + 6.0 * dt)
	var va := cmd_va
	if turbo_actif:
		va.y = maxf(va.y, 1.0)
	# au large on file, dans un couloir on garde la main
	var vm: float = lerpf(spec.turbo * 0.82, spec.turbo * 1.55, libre) if turbo_actif else lerpf(spec.vmax * 0.85, spec.vmax * 1.45, libre)
	vm = lerpf(vm, spec.turbo * 2.5, elan * elan)
	vm *= bonus_vitesse * (0.45 if batterie <= 0.0 else 1.0)
	vm += maxf(0.0, -dir.y) * 6.5 - maxf(0.0, dir.y) * 2.0
	var veut: Vector3 = dir * va.y * vm * (1.0 if va.y > 0 else 0.6) + b.x * va.x * spec.vmax * lerpf(0.68, 0.95, libre) + Vector3.UP * cmd_monte * lerpf(7.0, 13.0, libre)
	if va.y > 0.15:
		veut += _aide(dir, allure)
	var k: float = spec.nerf * (1.5 if turbo_actif else 1.0)
	if va.length() < 0.08 and absf(cmd_monte) < 0.05:
		k *= 0.85
	if glisse:
		k *= 0.20
	if fig_t >= 0.0:      # une figure emmène le drone de son côté
		veut += b.x * -fig_axe.z * 5.0 + (Vector3.UP * 3.5 if fig_axe == Vector3.RIGHT else Vector3.ZERO)
	_assiste(dt, veut, k, b)
	# la caméra stabilisée ne rend qu'une partie de l'inclinaison réelle
	var penche := asin(clampf((Basis(quad.corps) * rotation_figure().inverse()).y.dot(b.x), -1.0, 1.0))
	roulis = lerpf(roulis, -penche * 0.30, 1.0 - exp(-16.0 * dt))
	if fig_t >= 0.0:
		fig_t += dt / fig_duree
		if fig_t >= float(fig_nb):
			fig_t = -1.0
	attitude = Quaternion(b)

## Contrôleur de vol : de la vitesse voulue à une force, puis à une inclinaison et une poussée.
func _assiste(dt: float, veut: Vector3, k: float, b: Basis) -> void:
	quad.surtension = 1.35 if turbo_actif else 1.0
	var mx := quad.pousse_max()
	var a := (veut - velocity) * k
	if glisse:
		a.y = (veut.y - velocity.y) * spec.nerf
	var f := a.limit_length(mx * 0.86) + Vector3.UP * Quadri.G + quad.trainee(velocity)
	# presque pas de force voulue (chute libre) : on garde l'assiette au lieu de tourner sur place
	var h := quad.haut() if fig_t < 0.0 else Basis(quad.corps * rotation_figure().get_rotation_quaternion().inverse()).y
	var u := (f + h * maxf(0.0, 4.0 - f.length())).normalized()
	# jamais plus loin que 115° : piquer moteurs à fond, oui ; se retourner tout seul, non
	var an := Vector3.UP.angle_to(u)
	if an > 2.0:
		u = Vector3.UP.slerp(u, 2.0 / an).normalized() if an < 3.1 else -b.z
	# dans un looping, le drone boucle pour de vrai : son dos regarde le centre de la boucle
	var w := smoothstep(1.25, 1.65, absf(tangage))
	if w > 0.0:
		var vh := (Basis(Vector3.UP, cap) * Basis(Vector3.RIGHT, tangage - 0.35)).y
		u = (u * (1.0 - w) + vh * w).normalized()
	var x := b.x - u * b.x.dot(u)
	if x.length() < 0.15:
		x = (-b.z).cross(u)
	x = x.normalized()
	var cible := Basis(x, u, x.cross(u)).get_rotation_quaternion()
	var taux_v := quad.vers(cible * rotation_figure().get_rotation_quaternion())
	var up := quad.haut()
	var pousse := maxf(0.0, f.dot(up))
	if fig_t >= 0.0:
		var d := 6.0 * fposmod(fig_t, 1.0) * (1.0 - fposmod(fig_t, 1.0)) if fig_nb == 1 else 1.0
		taux_v += fig_axe * d * TAU / fig_duree
		if up.y > 0.25:      # on pousse avant et après le tour, moteurs coupés sur le dos
			pousse = maxf(pousse, Quadri.G * (7.0 if fig_axe.z != 0.0 else 2.8) * clampf(pres.h - 0.4, 0.2, 1.0))
	velocity = quad.pas(dt, taux_v, minf(pousse, mx), velocity)

## Dehors, l'air bouge un peu ; dedans, non.
func _vent() -> void:
	_rafale = lerpf(_rafale, 1.0 if pres.h > 8.0 else 0.0, 0.01)
	var t := _tick / 120.0
	quad.air = Vector3(sin(t * 0.31) + 0.6 * sin(t * 1.13 + 2.0), 0.3 * sin(t * 0.7), cos(t * 0.23) + 0.5 * sin(t * 0.97)) * (0.9 + (ciel.etat[4] * 3.0 if ciel else 0.4)) * _rafale * (1.0 if mode == ACRO else 0.3)

## Rayons en cône devant le drone : on glisse tout seul vers l'ouverture.
func _aide(dir: Vector3, allure: float) -> Vector3:
	if _tick % 2 == 0:
		var esp := get_world_3d().direct_space_state
		var x := dir.cross(Vector3.UP).normalized()
		var y := x.cross(dir)
		var port := clampf(allure * 0.55, 3.0, 11.0)
		var s := Vector3.ZERO
		var moy := 0.0
		var l: Array[float] = []
		var o: Array[Vector3] = []
		for i in 10:
			var an := TAU * i / 10.0
			var of := x * cos(an) + y * sin(an)
			var q := PhysicsRayQueryParameters3D.create(global_position, global_position + (dir + of * 0.20).normalized() * port, 1)
			var h := esp.intersect_ray(q)
			var d: float = 1.0 if h.is_empty() else global_position.distance_to(h.position) / port
			l.append(d); o.append(of); moy += d * 0.1
		if moy < 0.995 and moy > 0.12:
			for i in 10:
				s += o[i] * (l[i] - moy)
		_nudge = _nudge.lerp(s, 0.35)
	return _nudge * allure * 0.62

func _vole_acro(dt: float) -> void:
	var t := 7.6
	var r := Vector3(-cmd_vue.y, -cmd_va.x * 0.6, -cmd_vue.x)
	var ex := Vector3(signf(r.x) * r.x * r.x * 0.6 + r.x * 0.4, r.y, signf(r.z) * r.z * r.z * 0.6 + r.z * 0.4)
	taux = Vector2(ex.y * t, ex.x * t)
	turbo_actif = cmd_turbo and (energie > 1.0 or turbo_gratuit)
	if turbo_actif and not turbo_gratuit:
		energie = maxf(0.0, energie - (24.0 - 3.0 * Etat.niveau("turbo")) * dt)
	else:
		energie = minf(100.0, energie + 6.0 * dt)
	var gaz := clampf(0.5 + cmd_va.y * 0.5 + cmd_monte * 0.5, 0.0, 1.0)
	quad.surtension = 1.35 if turbo_actif else 1.0
	# manche au milieu : la poussée porte juste le poids ; en haut, tout ce que les moteurs ont
	var mx := quad.pousse_max()
	var pous := gaz * 2.0 * Quadri.G if gaz <= 0.5 else lerpf(Quadri.G, mx * 0.8, pow((gaz - 0.5) * 2.0, 1.6))
	if turbo_actif:
		pous = maxf(pous, mx * 0.7)
	velocity = quad.pas(dt, ex * t, pous, velocity)
	attitude = quad.corps
	var e := Basis(attitude).get_euler()
	cap = e.y
	tangage = e.x

func _avance(dt: float) -> void:
	var reste := velocity * dt
	var av_p := global_position
	for i in 4:
		var c := move_and_collide(reste, false, 0.002)
		if c == null:
			break
		var n := c.get_normal()
		var vn := -velocity.dot(n)
		if vn > 0.0:
			if vn > 3.2 and invincible <= 0.0:
				_heurte(vn, n)
				if not vivant():
					return
			velocity += n * vn * (1.0 + clampf(vn * 0.05, 0.05, 0.45))
			if vn < 3.2:  # frottement
				velocity *= 0.995
		reste = c.get_remainder().slide(n) * 0.9
	# l'eau : on la frôle, elle gifle si l'on plonge dedans
	var eau := niveau_eau(global_position)
	if global_position.y < eau + spec.rayon:
		var f := -velocity.y
		global_position.y = eau + spec.rayon
		velocity.y = maxf(1.5, f * 0.35)
		if f > 3.0:
			velocity *= 0.8
			eclabousse.emit(f)
			if f > 9.0 and invincible <= 0.0:
				_heurte(f * 0.7, Vector3.UP)
	if global_position.y > 950.0:
		velocity.y = minf(velocity.y, 0.0)
	# jamais à travers une paroi, même quand le moteur physique dégage du mauvais côté d'une arête
	if global_position.distance_squared_to(av_p) > 1e-6:
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(av_p, global_position, 1))
		if not h.is_empty():
			global_position = av_p
			velocity = velocity.bounce(h.normal) * 0.3

## La mer est à zéro, le lac de Lorn plus haut.
static func niveau_eau(p: Vector3) -> float:
	var h := Relief.hauteur(p.x, p.z)
	if p.x > 1950.0 and p.z < -1950.0 and h < Mer.LAC and Geometry2D.is_point_in_polygon(Vector2(p.x, p.z), Mer.BORD):
		# derrière le mur du barrage seulement : devant, c'est le vide
		var b: Transform3D = Baie.peuple.poses.barrage[0]
		if (b.affine_inverse() * p).z < -4.0:
			return Mer.LAC
	return 0.0 if h < 0.5 and Relief.masque(p.x, p.z).a > 0.5 else -99.0

## Pris dans une fente plus étroite que lui, le drone rétrécit et recule vers le dernier endroit libre.
func _decoince(dt: float) -> void:
	var p := global_position
	if _forme.radius < spec.rayon * 0.9:      # marge : le rayon est stocké en simple précision
		velocity = (_sortie - p).limit_length(1.0) * 6.0
		_coince -= dt
		var q := PhysicsShapeQueryParameters3D.new()
		var f := SphereShape3D.new()
		f.radius = spec.rayon + 0.02
		q.shape = f
		q.transform.origin = p
		q.collision_mask = 1
		if get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty() or _coince < 0.0:
			_forme.radius = spec.rayon
			if _coince < 0.0:
				global_position = _sortie
			_coince = 0.0
		return
	if (p - _avant_p).length() > 0.25 * dt or cmd_va.length() + absf(cmd_monte) < 0.15:
		_coince = 0.0
	else:
		_coince += dt
	_avant_p = p
	if _coince > 0.22:
		for i in range(sains.size() - 1, -1, -1):
			if sains[i].distance_to(p) > 0.5:
				_sortie = sains[i]
				sains.resize(i)
				_forme.radius = 0.05
				_coince = 0.6
				return
		_coince = 0.0

func _heurte(vn: float, _n: Vector3) -> void:
	secousse = minf(1.0, secousse + vn * 0.055)
	if not solide:
		coque -= maxf(0.0, vn - 3.0) * 4.2
	invincible = 0.22
	fig_t = -1.0
	quad.bouscule(_n, velocity.normalized(), minf(16.0, vn * 1.3))
	choc.emit(vn)
	if not solide and (coque <= 0.0 or vn > 17.5):
		detruis()

func detruis() -> void:
	if _mort >= 0.0:
		return
	_mort = 0.0
	secousse = 1.0
	velocity *= 0.4
	quad.om += Vector3(randf_range(-14, 14), randf_range(-6, 6), randf_range(-14, 14))
	ecrase.emit()

func _ressuscite() -> void:
	var p := global_position
	var c := cap
	# on revient deux secondes en arrière, à un endroit dégagé
	var i := historique.size() - 1
	var n := 0
	while i >= 0:
		n += 1
		if n > 14 and historique[i][3] > 0.55:
			p = historique[i][0]; c = historique[i][1]
			break
		i -= 1
	if i < 0 and historique.size() > 0:
		p = historique[0][0]; c = historique[0][1]
	var h := historique.slice(0, maxi(0, i))
	var en := energie
	place(p, c)
	energie = en
	historique = h
	invincible = 1.6
	revenu.emit()

func _sonde() -> void:
	var esp := get_world_3d().direct_space_state
	var b := Basis(Vector3.UP, cap)
	var o := global_position
	var m := 9.0
	for e in [["g", -b.x], ["d", b.x], ["h", Vector3.UP], ["b", Vector3.DOWN], ["", (b.x + Vector3.UP).normalized()], ["", (b.x + Vector3.DOWN).normalized()], ["", (-b.x + Vector3.UP).normalized()], ["", (-b.x + Vector3.DOWN).normalized()]]:
		var q := PhysicsRayQueryParameters3D.create(o, o + e[1] * 4.0, 1)
		var h := esp.intersect_ray(q)
		var d: float = 9.0 if h.is_empty() else o.distance_to(h.position) - spec.rayon
		if e[0] != "":
			pres[e[0]] = d
		m = minf(m, d)
	pres.min = m
	if _tick % 4 == 0:
		var place := 1.0
		var av := velocity.normalized() if velocity.length() > 2.0 else -b.z
		for d in [av, (av + b.x * 0.35).normalized(), (av - b.x * 0.35).normalized(), -b.z]:
			var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 42.0, 1))
			if not h.is_empty():
				place = minf(place, smoothstep(5.0, 38.0, o.distance_to(h.position)))
		place = minf(place, smoothstep(1.0, 4.5, m) * 0.75 + 0.25)
		libre = lerpf(libre, place, 0.10 if place > libre else 0.30)
	if _tick % 6 == 0:                    # rayons vers le ciel : combien on en voit
		_ciel_i = (_ciel_i + 1) % 24
		var an := _ciel_i * 2.399963
		var el := 0.18 + 0.80 * float((_ciel_i * 7) % 24) / 24.0
		var d := Vector3(cos(an) * sqrt(1.0 - el * el), el, sin(an) * sqrt(1.0 - el * el))
		_ciel_vu[_ciel_i] = 1.0 if esp.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 60.0, 1)).is_empty() else 0.0
		var som := 0.0
		for x in _ciel_vu:
			som += x
		ouverture = som / 24.0

func rotation_figure() -> Basis:
	if fig_t < 0.0:
		return Basis.IDENTITY
	var x := fig_t
	if fig_nb == 1:
		x = x * x * (3.0 - 2.0 * x)
	return Basis(fig_axe, x * TAU)

func _process(dt: float) -> void:
	var p := get_global_transform_interpolated().origin
	var allure := velocity.length()
	secousse = maxf(0.0, secousse - dt * 2.2)
	tours = lerpf(tours, clampf(0.26 + sqrt(quad.regime()) * 1.05 + (0.15 if turbo_actif else 0.0), 0.0, 1.25) if vivant() and not fige else (0.22 if vivant() else 0.0), 1.0 - exp(-7.0 * dt))
	var vue: Basis
	if mode == ACRO:
		vue = Basis(attitude) * Basis(Vector3.RIGHT, 0.42)
	else:
		vue = Basis(Vector3.UP, cap) * Basis(Vector3.RIGHT, tangage)
		var f := rotation_figure()
		vue = vue * Basis(Vector3.BACK, roulis * (0.72 if roulis_camera else 0.0) + _demi)
		if not vue_poursuite and roulis_camera:
			vue = vue * f
	visuel.global_basis = Basis(quad.avant_.slerp(quad.corps, Engine.get_physics_interpolation_fraction())).scaled(Vector3.ONE * spec.taille)
	visuel.tourne(tours, dt)
	visuel.position = Vector3.ZERO
	visuel.energie(batterie / autonomie)
	var tr := secousse * secousse
	var tps := Time.get_ticks_msec() * 0.001
	var bou := Vector3(sin(tps * 71.0), sin(tps * 83.0 + 1.0), sin(tps * 61.0 + 2.0)) * tr * 0.07
	bou += Vector3(sin(tps * 47.0), cos(tps * 53.0), 0) * clampf((allure - 14.0) / 16.0, 0.0, 1.0) * 0.0035
	var ob := vue * Basis.from_euler(bou)
	if vue_poursuite:
		var rec := 1.15 + allure * 0.022
		var cible := p + vue.z * rec + Vector3.UP * 0.32
		var q := PhysicsRayQueryParameters3D.create(p, cible, 1)
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if not h.is_empty():
			cible = p.lerp(h.position, 0.86)
		_cam_pos = _cam_pos.lerp(cible, 1.0 - exp(-22.0 * dt)) if _cam_pos.distance_to(cible) < 6.0 else cible
		cam.global_transform = Transform3D(ob, _cam_pos)
	else:
		cam.global_transform = Transform3D(ob, p + vue * Vector3(0, 0.03, -0.05) * spec.taille)
	visuel.visible = vue_poursuite or not vivant()
	cam.fov = lerpf(cam.fov, champ - 14.0 + clampf(allure / 30.0, 0.0, 1.0) * 24.0 + (6.0 if turbo_actif else 0.0), 1.0 - exp(-5.0 * dt))
	_eclaire(p, dt, vue)

func _eclaire(p: Vector3, dt: float, vue: Basis) -> void:
	var gs := RenderingServer
	gs.global_shader_parameter_set("g_drone", Vector4(p.x, p.y - 0.4, p.z, 0.35 + tours * 0.9))
	var noir := 0.0
	if ciel:
		ciel.ouverture = lerpf(ciel.ouverture, ouverture, 1.0 - exp(-2.5 * dt))
		noir = maxf(ciel.nuit, smoothstep(0.30, 0.06, ciel.ouverture))
	var f := noir if phare_force < 0.0 else phare_force
	phare = lerpf(phare, f, 1.0 - exp(-4.0 * dt))
	lampe.visible = phare > 0.01 and vivant()
	lampe.light_energy = phare * lerpf(0.9, 2.2, 1.0 - noir)
	lampe.global_transform = Transform3D(vue if fig_t < 0.0 else Basis(Vector3.UP, cap), p - vue.y * 0.12)
