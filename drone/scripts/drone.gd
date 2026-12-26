class_name Drone
extends CharacterBody3D
## Le drone : pilotage assisté « Fluide » (on va où on regarde) ou « Acro » (manuel), chocs, aides, caméra.

signal choc(force: float)
signal ecrase
signal revenu
signal figure_lancee(nom: String)

enum { FLUIDE, ACRO }

const MODELES := {
	"luciole": {"nom": "Luciole", "vmax": 13.5, "turbo": 23.0, "nerf": 3.4, "tour": 2.7, "rayon": 0.20, "coque": 120.0, "poids": 1.0,
		"mot": "Souple et solide. Parfaite pour découvrir.", "teinte": Color(0.10, 0.12, 0.13), "led": Color(0.2, 1.0, 0.8), "taille": 1.0},
	"frelon": {"nom": "Frelon", "vmax": 17.0, "turbo": 30.0, "nerf": 3.0, "tour": 3.0, "rayon": 0.21, "coque": 90.0, "poids": 1.25,
		"mot": "Une fusée. Il glisse, il hurle, il pardonne moins.", "teinte": Color(0.42, 0.10, 0.05), "led": Color(1.0, 0.55, 0.12), "taille": 1.08},
	"moustique": {"nom": "Moustique", "vmax": 14.5, "turbo": 24.0, "nerf": 5.2, "tour": 3.5, "rayon": 0.11, "coque": 65.0, "poids": 0.6,
		"mot": "Minuscule et vif : il passe partout, au moindre choc il souffre.", "teinte": Color(0.13, 0.10, 0.22), "led": Color(0.75, 0.4, 1.0), "taille": 0.6},
}

var carte: Carte
var spec: Dictionary = MODELES.luciole
var modele_nom := "luciole"
var mode := FLUIDE
# commandes, remplies par l'interface ou par le robot d'essai
var cmd_va := Vector2.ZERO      # x : côté, y : avant
var cmd_vue := Vector2.ZERO     # x : droite, y : haut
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
var fig_axe := Vector3.ZERO
var fig_t := -1.0
var fig_duree := 0.5
var fig_nb := 0
var pres := {"g": 9.0, "d": 9.0, "h": 9.0, "b": 9.0, "min": 9.0}
var phare := 0.0
var expo := 0.7
var secousse := 0.0
var vue_poursuite := false
var champ := 88.0
var inverse_vue := false
var roulis_camera := true
var tours := 0.0                      # régime moteur 0..1
var cam: Camera3D
var visuel: ModeleDrone
var historique: Array = []
var sains: Array[Vector3] = []        # derniers endroits dégagés
var _forme: SphereShape3D
var _tick := 0
var _mort := -1.0
var _repos := 0.0
var _nudge := Vector3.ZERO
var _cam_pos := Vector3.ZERO
var _tilt := 0.0
var _coince := 0.0
var _avant_p := Vector3.ZERO
var _sortie := Vector3.ZERO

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
	cam.near = 0.04
	cam.far = 1200.0
	add_child(cam)
	cam.make_current()
	choisis(modele_nom)

func choisis(nom: String) -> void:
	modele_nom = nom
	spec = MODELES[nom]
	_forme.radius = spec.rayon
	coque = spec.coque
	if visuel:
		visuel.queue_free()
	visuel = ModeleDrone.new()
	add_child(visuel)
	visuel.construis(spec, carte)

func place(p: Vector3, c: float) -> void:
	global_position = p
	cap = c
	tangage = 0.0
	attitude = Quaternion(Vector3.UP, c)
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
	coque = spec.coque
	energie = 100.0
	visible = true
	_cam_pos = p
	secousse = 0.0
	reset_physics_interpolation()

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
		velocity += Basis(Vector3.UP, cap).x * signf(sens.x) * 6.5
	elif sens.y < -0.3:
		nom = "arriere"
		velocity += Vector3.UP * 3.0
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
		velocity = velocity * 0.96 + Vector3.DOWN * 14.0 * dt
		move_and_collide(velocity * dt)
		if _mort > 0.75:
			_ressuscite()
		return
	if fige:
		return
	invincible = maxf(0.0, invincible - dt)
	if _tick % 2 == 0:
		_sonde()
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
	cap = wrapf(cap + taux.x * dt, -PI, PI)
	tangage = clampf(tangage + taux.y * dt, -1.45, 1.40)
	# l'horizon revient doucement quand on lâche
	_repos = 0.0 if absf(vis.y) > 0.05 else _repos + dt
	if _repos > 0.7 and absf(tangage) < 0.55 and cmd_va.y > 0.1:
		tangage *= exp(-0.9 * dt)
	var b := Basis(Vector3.UP, cap)
	var dir := avant()
	turbo_actif = cmd_turbo and (energie > 1.0 or turbo_gratuit) and cmd_va.y > -0.2
	if turbo_actif and not turbo_gratuit:
		energie = maxf(0.0, energie - 26.0 * dt)
	elif not turbo_actif:
		energie = minf(100.0, energie + 4.0 * dt)
	var va := cmd_va
	if turbo_actif:
		va.y = maxf(va.y, 1.0)
	var vm: float = spec.turbo if turbo_actif else spec.vmax
	vm += maxf(0.0, -dir.y) * 6.5 - maxf(0.0, dir.y) * 2.0
	var veut: Vector3 = dir * va.y * vm * (1.0 if va.y > 0 else 0.6) + b.x * va.x * spec.vmax * 0.68
	if va.y > 0.15:
		veut += _aide(dir, allure)
	var k: float = spec.nerf * (1.5 if turbo_actif else 1.0)
	if va.length() < 0.08:
		k *= 0.72
	if glisse:
		k *= 0.20
	var a: Vector3 = (veut - velocity) * k
	velocity += a.limit_length(62.0 if turbo_actif else 44.0) * dt
	var lat := b.x.dot(velocity)
	var vise := taux.x * clampf(allure / 14.0, 0.0, 1.3) * 0.26 - va.x * 0.26 - lat * (0.018 if glisse else 0.004)
	roulis = lerpf(roulis, vise, 1.0 - exp(-8.0 * dt))
	_tilt = lerpf(_tilt, -clampf(allure / 24.0, 0.0, 1.0) * 0.55 * signf(cmd_va.y + 0.01), 1.0 - exp(-6.0 * dt))
	if fig_t >= 0.0:
		fig_t += dt / fig_duree
		if fig_t >= float(fig_nb):
			fig_t = -1.0
	attitude = Quaternion(b)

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
	attitude = (attitude * Quaternion(Vector3.RIGHT, ex.x * t * dt) * Quaternion(Vector3.UP, ex.y * t * dt) * Quaternion(Vector3.BACK, ex.z * t * dt)).normalized()
	turbo_actif = cmd_turbo and (energie > 1.0 or turbo_gratuit)
	if turbo_actif and not turbo_gratuit:
		energie = maxf(0.0, energie - 26.0 * dt)
	else:
		energie = minf(100.0, energie + 4.0 * dt)
	var gaz := clampf(0.5 + cmd_va.y * 0.5, 0.0, 1.0)
	var pous := gaz * 2.0 * 9.8 * (1.0 if gaz <= 0.5 else 1.0 + (gaz - 0.5) * 1.9) * (1.7 if turbo_actif else 1.0)
	velocity += (Basis(attitude).y * pous + Vector3.DOWN * 9.8) * dt
	velocity -= velocity * (0.28 + velocity.length() * 0.012) * dt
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
		var obj := c.get_collider()
		if obj is Vitre:
			obj.brise(velocity)
			velocity *= 0.93
			reste = c.get_remainder()
			continue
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
	# jamais à travers une paroi, même quand le moteur physique dégage du mauvais côté d'une arête
	if global_position.distance_squared_to(av_p) > 1e-6:
		var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(av_p, global_position, 1))
		if not h.is_empty():
			global_position = av_p
			velocity = velocity.bounce(h.normal) * 0.3

## Pris dans une fente plus étroite que lui, le drone rétrécit et recule vers le dernier endroit libre.
func _decoince(dt: float) -> void:
	var p := global_position
	if _forme.radius < spec.rayon:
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
	if (p - _avant_p).length() > 0.25 * dt or cmd_va.length() < 0.15:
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
	coque -= maxf(0.0, vn - 3.0) * 4.2
	invincible = 0.22
	fig_t = -1.0
	choc.emit(vn)
	if coque <= 0.0 or vn > 17.5:
		detruis()

func detruis() -> void:
	if _mort >= 0.0:
		return
	_mort = 0.0
	secousse = 1.0
	velocity *= 0.4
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
	tours = lerpf(tours, clampf(0.30 + allure / 34.0 + (0.25 if turbo_actif else 0.0) + cmd_vue.length() * 0.08, 0.0, 1.2) if vivant() and not fige else (0.22 if vivant() else 0.0), 1.0 - exp(-7.0 * dt))
	var vue: Basis
	if mode == ACRO:
		vue = Basis(attitude) * Basis(Vector3.RIGHT, 0.42)
		visuel.global_basis = Basis(attitude)
	else:
		vue = Basis(Vector3.UP, cap) * Basis(Vector3.RIGHT, tangage)
		var f := rotation_figure()
		visuel.global_basis = Basis(Vector3.UP, cap) * Basis(Vector3.RIGHT, tangage * 0.35 + _tilt) * Basis(Vector3.BACK, roulis * 1.7) * f
		vue = vue * Basis(Vector3.BACK, roulis * (0.72 if roulis_camera else 0.0))
		if not vue_poursuite and roulis_camera:
			vue = vue * f
	visuel.tourne(tours, dt)
	visuel.position = Vector3.ZERO
	var tr := secousse * secousse
	var tps := Time.get_ticks_msec() * 0.001
	var bou := Vector3(sin(tps * 71.0), sin(tps * 83.0 + 1.0), sin(tps * 61.0 + 2.0)) * tr * 0.07
	bou += Vector3(sin(tps * 47.0), cos(tps * 53.0), 0) * clampf((allure - 14.0) / 16.0, 0.0, 1.0) * 0.0035
	var ob := vue * Basis.from_euler(bou)
	if vue_poursuite:
		var rec := 1.05 + allure * 0.016
		var cible := p + vue.z * rec + Vector3.UP * 0.30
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
	if carte == null or carte.donnees == null:
		return
	var l := carte.lumiere(p)
	var l2 := carte.lumiere(p - vue.z * 5.0)
	l = l.lerp(l2, 0.45)
	var v := Ambiance.exposition(l)
	expo = lerpf(expo, v, 1.0 - exp(-(3.2 if v < expo else 1.7) * dt))
	phare = lerpf(phare, Ambiance.force_phare(l), 1.0 - exp(-4.0 * dt))
	var gs := RenderingServer
	gs.global_shader_parameter_set("g_expo", expo)
	gs.global_shader_parameter_set("g_temps", fmod(Time.get_ticks_msec() * 0.001, 3600.0))
	gs.global_shader_parameter_set("g_drone", Vector4(p.x, p.y - 0.4, p.z, 0.35 + tours * 0.9))
	gs.global_shader_parameter_set("g_phare_pos", p + Vector3.UP * 0.05)
	gs.global_shader_parameter_set("g_phare_dir", -vue.z if fig_t < 0.0 or vue_poursuite else avant())
	gs.global_shader_parameter_set("g_phare", Vector4(phare, phare * 0.93, phare * 0.80, 0.52))
	carte.vois(cam.global_position)
