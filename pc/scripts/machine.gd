class_name Machine
extends Node3D
## Une machine d'Argos : un robot roulant, avec un mât et un projecteur. Patrouille, chasseur ou cible d'arène.
## Aucune ne vole : le seul drone du monde est celui du joueur.

signal detruite(m: Machine, par: Object)
signal repere(m: Machine)

var combat: Combat
var cible: Object                   # objet « cible » de Combat, ou null
var camp := 1
var rayon := 0.55
var nom := "Argos"
var vie := 40.0
var vie_max := 40.0
var vmax := 15.0
var nerf := 2.6
var arme := "argos"
var adresse := 0.5                  # 0 maladroit, 1 redoutable
var ronde: Array[Vector3] = []
var ancre := Vector3.ZERO
var laisse := 0.0                   # rayon de patrouille autour de l'ancre
var chasse := false
var arene: Node = null
var score := 0
var morts := 0
var vue_t := 0.0                    # temps passé à voir la cible
var perdu_t := 0.0
var sonne := 0.0                    # paralysé
var vitesse := Vector3.ZERO
var modele := Node3D.new()
var _roues: Array[MeshInstance3D] = []
var _tete: Node3D
var but := Vector3.ZERO
var _i := 0
var _tir := 1.0
var _esq := 0.0
var _esq_d := Vector3.ZERO
var _lampe: SpotLight3D
var _halo: MeshInstance3D
var _mort := -1.0
var _tic := randi() % 8
var _evite := Vector3.ZERO
var _strafe := 1.0
var coul := Color(1.0, 0.10, 0.05)

func prepare(c: Combat, peau: Dictionary = {}, taille := 1.9) -> void:
	combat = c
	add_child(modele)
	var argos := peau.is_empty()
	if argos:
		peau = {"a": Color(0.86, 0.87, 0.88), "b": Color(0.09, 0.09, 0.10), "motif": 7, "led": Color(1.0, 0.10, 0.05)}
	coul = peau.led
	_robot(peau, taille / 1.9)
	_halo = MeshInstance3D.new()
	_halo.mesh = QuadMesh.new()
	_halo.material_override = Lueurs.halo_mat(coul, 1.4, 0.7)
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_halo)
	if argos:
		_lampe = SpotLight3D.new()
		_lampe.light_color = Color(1.0, 0.25, 0.15)
		_lampe.spot_range = 55.0
		_lampe.spot_angle = 22.0
		_lampe.light_energy = 5.0
		_lampe.light_volumetric_fog_energy = 5.0
		_tete.add_child(_lampe)
	combat.ajoute(self)

## Châssis à six roues, mât, tête de projecteur qui suit sa cible.
func _robot(peau: Dictionary, k: float) -> void:
	var clair := Humain.mat(peau.a, 0.55, 0.3)
	var sombre := Humain.mat(peau.b, 0.6, 0.5)
	var gomme := Humain.mat(Color(0.03, 0.03, 0.032), 0.95)
	var feu := Humain.mat(Color.BLACK, 0.3, 0.0, coul, 4.0)
	var pose := func(parent: Node3D, mesh: Mesh, o: Vector3, m: Material, r := Vector3.ZERO) -> MeshInstance3D:
		var i := MeshInstance3D.new()
		i.mesh = mesh; i.position = o * k; i.rotation = r; i.material_override = m; i.scale = Vector3.ONE * k
		parent.add_child(i)
		return i
	modele.position.y = -0.45
	pose.call(modele, ModeleDrone.boite(0.95, 0.26, 1.45), Vector3(0, 0.46, 0), clair)
	pose.call(modele, ModeleDrone.boite(0.80, 0.16, 1.05), Vector3(0, 0.66, -0.05), sombre)
	pose.call(modele, ModeleDrone.boite(0.99, 0.07, 0.30), Vector3(0, 0.50, 0.62), sombre)
	for sx in [-1.0, 1.0]:
		for z in [-0.55, 0.0, 0.55]:
			var r: MeshInstance3D = pose.call(modele, ModeleDrone.cyl(0.24, 0.20, 0.24, 18), Vector3(sx * 0.58, 0.24, z), gomme, Vector3(0, 0, PI / 2))
			pose.call(r, ModeleDrone.cyl(0.11, 0.21, 0.11, 10), Vector3.ZERO, clair)
			_roues.append(r)
	pose.call(modele, ModeleDrone.cyl(0.05, 0.75, 0.06, 10), Vector3(0, 1.10, -0.15), sombre)
	pose.call(modele, ModeleDrone.cyl(0.012, 0.9, 0.012, 6), Vector3(0.3, 1.15, -0.55), sombre)
	_tete = Node3D.new()
	_tete.position = Vector3(0, 1.52, -0.15) * k - Vector3(0, 0.45, 0)
	add_child(_tete)
	pose.call(_tete, ModeleDrone.boite(0.34, 0.26, 0.40), Vector3.ZERO, clair)
	pose.call(_tete, ModeleDrone.cyl(0.10, 0.06, 0.12, 16), Vector3(0, 0, -0.22), feu, Vector3(PI / 2, 0, 0))
	pose.call(_tete, ModeleDrone.boite(0.38, 0.03, 0.46), Vector3(0, 0.145, 0), sombre)

## Où porte son projecteur.
func regard() -> Vector3:
	return -_tete.global_basis.z if _tete else -global_basis.z

func pos() -> Vector3: return global_position
func vit() -> Vector3: return vitesse
func en_vie() -> bool: return _mort < 0.0 and is_inside_tree()

func touche(d: float, de: Object, _arme: String) -> void:
	if not en_vie():
		return
	vie -= d
	_esq = 0.0
	Effets.gerbe(get_parent(), global_position, coul, 8, 7.0, 0.35, 0.08)
	if combat.sons:
		combat.sons.joue_la("impact", global_position, 0.7, randf_range(0.9, 1.2))
	if de and de.camp != camp or camp < 0:
		if cible == null or camp < 0 and randf() < 0.5:
			cible = de
		if not chasse and arene == null:
			vue_t = 9.0
	if vie <= 0.0:
		_mort = 0.0
		morts += 1
		detruite.emit(self, de)

func paralyse(s: float) -> void:
	sonne = maxf(sonne, s)

func releve(p: Vector3) -> void:
	_mort = -1.0
	vie = vie_max
	global_position = p
	vitesse = Vector3.ZERO
	visible = true
	sonne = 0.0
	reset_physics_interpolation()

func _exit_tree() -> void:
	if combat:
		combat.retire(self)

func _physics_process(dt: float) -> void:
	_tic += 1
	if _mort >= 0.0:
		if not visible:
			return
		_mort += dt
		vitesse += Vector3.DOWN * 13.0 * dt
		global_position += vitesse * dt
		modele.rotate_object_local(Vector3(0.6, 0.4, 0.7).normalized(), dt * 13.0)
		var sol := maxf(Relief.hauteur(global_position.x, global_position.z), 0.0)
		if _mort > 1.1 or global_position.y < sol + 0.3 or (_tic % 4 == 0 and not combat.voit(global_position, global_position + vitesse.normalized() * 1.2)):
			Effets.explosion(get_parent(), global_position)
			if combat.sons:
				combat.sons.joue_la("explosion", global_position, 0.9, randf_range(0.9, 1.15), 20.0)
			visible = false
			if arene == null:
				queue_free()
		return
	if sonne > 0.0:
		sonne -= dt
		vitesse = vitesse.lerp(Vector3.DOWN * 2.0, dt * 2.0)
		if _tic % 14 == 0:
			Effets.gerbe(get_parent(), global_position, Color(0.4, 0.8, 1.0), 5, 5.0, 0.25, 0.05)
		if not combat.voit(global_position, global_position + Vector3.DOWN * 1.0):
			vitesse.y = maxf(vitesse.y, 0.0)
		global_position += vitesse * dt
		return
	_pense(dt)
	_bouge(dt)

func voit_cible() -> bool:
	return cible != null and cible.en_vie() and combat.voit(global_position + Vector3(0, 1.0, 0), cible.pos())

func _pense(dt: float) -> void:
	var p := global_position
	if arene:
		if _tic % 10 == 0:
			cible = arene.choisis_cible(self)
			var o: Variant = arene.butin(self)
			if o != null:
				but = o
				_esq_d.x = 1.0
			else:
				_esq_d.x = 0.0
	if cible and is_instance_valid(cible) and cible.en_vie() and (chasse or arene):
		var c: Vector3 = cible.pos()
		var d := p.distance_to(c)
		var vu := voit_cible() if _tic % 6 == 0 else vue_t > 0.0
		if _tic % 6 == 0:
			vue_t = 0.4 if vu else 0.0
			perdu_t = 0.0 if vu else perdu_t + dt * 6.0
		if not (arene and _esq_d.x > 0.0):
			# on tourne autour à bonne distance
			_esq -= dt
			if _esq <= 0.0:
				_esq = randf_range(0.8, 2.2)
				_strafe = [-1.0, 1.0].pick_random()
			var r := (p - c).normalized()
			var cote := r.cross(Vector3.UP).normalized() * _strafe
			var dist := lerpf(16.0, 11.0, adresse)
			if vu:
				but = c + r * dist + cote * 9.0 + Vector3.UP * (2.5 + 2.0 * sin(_tic * 0.02 + _i))
			else:
				but = c + Vector3.UP * (3.0 + minf(perdu_t * 3.0, 22.0))
		_tir -= dt
		if vu and d < 75.0 and _tir <= 0.0:
			var a: Dictionary = Combat.ARMES[arme]
			var salve := 0.25 if arme in ["impulsion", "rafale"] and randf() < 0.75 else randf_range(1.0, 2.4) * lerpf(1.5, 0.7, adresse)
			_tir = maxf(a.cadence, salve)
			var ou := Combat.devance(p, cible, a.vitesse)
			var e := lerpf(0.10, 0.022, adresse) * d
			ou += Vector3(randfn(0, e), randfn(0, e), randfn(0, e)) * 0.7
			combat.tire(self, p + (ou - p).normalized() * 0.7, (ou - p).normalized(), arme, null, 1.0)
	elif not ronde.is_empty():
		but = ronde[_i % ronde.size()]
		if p.distance_to(but) < 3.0:
			_i += 1
	elif laisse > 0.0:
		if p.distance_to(but) < 4.0 or _tic % 900 == 0 or but == Vector3.ZERO:
			var a := randf() * TAU
			var q := ancre + Vector3(cos(a), 0, sin(a)) * randf_range(0.3, 1.0) * laisse
			but = Vector3(q.x, maxf(Relief.hauteur(q.x, q.z), 0.0) + randf_range(8.0, 26.0), q.z)

func _bouge(dt: float) -> void:
	var p := global_position
	var v := but - p
	var al := vmax * (1.0 if chasse or arene else 0.45)
	var veut := v.limit_length(1.0) * al * clampf(v.length() / 6.0, 0.25, 1.0) if v.length() > 0.3 else Vector3.ZERO
	if _tic % 4 == 0:
		_evite = Vector3.ZERO
		if veut.length() > 1.0:
			var d := veut.normalized()
			var port := clampf(vitesse.length() * 0.8, 4.0, 14.0)
			if not combat.voit(p, p + d * port):
				var x := d.cross(Vector3.UP).normalized()
				var m := -1.0
				for o in [x, -x, (x - d * 0.5).normalized(), (-x - d * 0.5).normalized()]:
					var q: Vector3 = (d * 0.45 + o).normalized()
					var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + q * port, 1))
					var l := port if h.is_empty() else p.distance_to(h.position)
					if l > m + 0.5:
						m = l
						_evite = q
	if _evite != Vector3.ZERO:
		veut = _evite * al
	veut.y = 0.0                                   # elle roule
	vitesse = vitesse.lerp(veut, 1.0 - exp(-nerf * dt))
	var q2 := p + vitesse * dt
	var h2 := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, q2 + vitesse.normalized() * 0.5, 1))
	if not h2.is_empty():
		vitesse = vitesse.bounce(h2.normal) * 0.5 + h2.normal * 2.0
		q2 = p + vitesse * dt
	# posée sur ce qu'il y a dessous : rue, dalle, pré
	var bas := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(q2 + Vector3(0, 1.2, 0), q2 - Vector3(0, 60.0, 0), 1))
	var sol := maxf(Relief.hauteur(q2.x, q2.z), 0.0) if bas.is_empty() else float(bas.position.y)
	q2.y = move_toward(q2.y, sol + 0.45, maxf(dt * 30.0, absf(q2.y - sol - 0.45) - 40.0))
	vitesse.y = 0.0
	global_position = q2
	var plat := Vector3(vitesse.x, 0, vitesse.z)
	if plat.length() > 0.5:
		basis = basis.orthonormalized().slerp(Basis.looking_at(plat.normalized(), Vector3.UP), 1.0 - exp(-5.0 * dt)).orthonormalized()
	for r in _roues:
		r.rotate_object_local(Vector3.UP, plat.length() * dt / 0.24)
	# la tête suit la cible, ou balaie devant elle
	var vise := -global_transform.basis.z + Vector3(0, -0.25, 0)
	if cible and is_instance_valid(cible) and cible.en_vie() and (chasse or arene or vue_t > 0.0):
		vise = cible.pos() - _tete.global_position
	elif not chasse:
		vise = (-global_transform.basis.z).rotated(Vector3.UP, sin(Time.get_ticks_msec() * 0.0007 + _tic) * 0.9) + Vector3(0, 0.12, 0)
	if vise.length() > 0.1:
		var d3 := vise.normalized()
		_tete.global_basis = _tete.global_basis.orthonormalized().slerp(Basis.looking_at(d3, Vector3.UP if absf(d3.y) < 0.95 else Vector3.RIGHT), 1.0 - exp(-6.0 * dt)).orthonormalized()

func _process(dt: float) -> void:
	if en_vie():
		_halo.material_override.set_shader_parameter("force", (1.4 if not chasse else 1.6 + sin(Time.get_ticks_msec() * 0.02)) if sonne <= 0.0 else 0.2)
		if _lampe:
			_lampe.visible = sonne <= 0.0 and global_position.distance_squared_to(get_viewport().get_camera_3d().global_position) < 40000.0
