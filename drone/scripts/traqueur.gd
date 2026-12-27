class_name Traqueur
extends Node3D
## Le drone de sécurité : il suit ta trace, gagne du terrain et tire. Les figures le sèment.

var partie: Partie
var drone: Drone
var course := false
var retard := 4.5              # secondes derrière toi
var trace: Array[Vector3] = []
var temps_trace: Array[float] = []
var t := 0.0
var charge_ := -1.0            # tir en préparation
var prochain := 6.0
var modele: ModeleDrone
var niveau := 1.0
var _rayon: MeshInstance3D
var _mat: ShaderMaterial
var _halo: MeshInstance3D

func prepare(d: Drone, c: Carte) -> void:
	drone = d
	modele = ModeleDrone.new()
	add_child(modele)
	modele.construis({"teinte": Color(0.05, 0.05, 0.06), "led": Color(1.0, 0.08, 0.04), "taille": 2.1}, c, true)
	_halo = partie.halo(Vector3.ZERO, Color(1.0, 0.10, 0.05), 2.4, 1.4, self)
	_rayon = MeshInstance3D.new()
	_rayon.mesh = ImmediateMesh.new()
	_mat = partie.lueur(Color(1.0, 0.08, 0.05), 2.5, 3)
	_rayon.material_override = _mat
	_rayon.top_level = true
	add_child(_rayon)
	global_position = d.global_position + Vector3(0, 6, 14)

func seme(points: int) -> void:
	retard = minf(6.5, retard + clampf(points / 9000.0, 0.15, 2.2))

func _process(dt: float) -> void:
	if partie == null or not partie.lancee or partie.terminee:
		return
	t += dt
	niveau = 1.0 + partie.temps / 55.0
	trace.append(drone.global_position)
	temps_trace.append(t)
	if drone.vivant():
		var al := drone.velocity.length()
		retard -= dt * (0.10 * niveau + clampf((9.0 - al) * 0.12, 0.0, 1.0)) * (0.26 if course else 1.0)
		if al > 19.0:
			retard = minf(6.0, retard + dt * 0.16)
	elif course:
		retard = maxf(retard, 2.2)      # un crash coûte du terrain, pas la course
	else:
		retard -= dt * 0.25
	retard = maxf(retard, 0.0)
	while temps_trace.size() > 2 and temps_trace[1] < t - retard:
		trace.pop_front()
		temps_trace.pop_front()
	var p := global_position.lerp(trace[0], 1.0 - exp(-9.0 * dt))
	var v := (p - global_position) / maxf(dt, 1e-4)
	global_position = p
	if (drone.global_position - p).length() > 0.5:
		var dir := (drone.global_position - p).normalized()
		modele.basis = modele.basis.orthonormalized().slerp(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT), 1.0 - exp(-7.0 * dt)).orthonormalized()
		modele.scale = Vector3.ONE * 2.1
	modele.tourne(0.9, dt)
	partie.danger = clampf(1.0 - (retard - 0.5) / 3.5, 0.0, 1.0)
	RenderingServer.global_shader_parameter_set("g_balise_pos", p)
	RenderingServer.global_shader_parameter_set("g_balise", Vector4(1.4, 0.10, 0.05, 9.0))
	if retard < 0.45 and p.distance_to(drone.global_position) < 2.4 and drone.invincible <= 0.0 and drone.vivant():
		partie.attrape()
		return
	_tire(dt, p, v)

func _tire(dt: float, p: Vector3, _v: Vector3) -> void:
	var im := _rayon.mesh as ImmediateMesh
	im.clear_surfaces()
	var c := drone.global_position
	var vu := p.distance_to(c) < 34.0 and get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, c, 1)).is_empty()
	if charge_ < 0.0:
		prochain -= dt * (1.0 if vu else 0.35) * minf(2.0, niveau)
		if prochain <= 0.0 and vu and drone.vivant():
			charge_ = 0.0
			partie.sons.joue("alarme", 0.9, 0.8)
			partie.message.emit("VERROUILLÉ", "Fais une figure pour esquiver !", 0.9)
		return
	charge_ += dt
	if int(charge_ * 8.0) != int((charge_ - dt) * 8.0):
		partie.sons.joue("alarme", 0.5, 1.0 + charge_ * 0.6)
	var x := (c - p).cross(drone.cam.global_position - p).normalized() * (0.015 + 0.05 * charge_)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for k in [[p, 0.0], [c, 0.0]]:
		for s in [-1.0, 1.0]:
			im.surface_set_color(Color(1, 1, 1, 0.25 + 0.6 * charge_))
			im.surface_set_uv(Vector2(0, 0.5 + 0.5 * s))
			im.surface_add_vertex(k[0] + x * s)
	im.surface_end()
	if charge_ > 1.15:
		charge_ = -1.0
		prochain = randf_range(4.0, 7.5)
		partie.sons.joue("tir")
		if not vu or drone.fig_t >= 0.0 or drone.invincible > 0.0 or not drone.vivant():
			partie.figures.ajoute("Esquive", 450, "esquive")
			retard = minf(6.5, retard + 0.9)
		else:
			drone.coque -= 34.0
			drone.secousse = 1.0
			drone.velocity *= 0.45
			retard = maxf(0.6, retard - 0.7)
			partie.figures.casse(9.0)
			partie.sons.joue("choc0")
			partie.jeu.parasite = 1.0
			if drone.coque <= 0.0:
				drone.detruis()

func _exit_tree() -> void:
	RenderingServer.global_shader_parameter_set("g_balise", Vector4(0, 0, 0, 1))
