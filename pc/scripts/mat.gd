class_name Mat
extends Node3D
## Un mât d'Argos. Trois verrous à traverser, puis on brouille l'œil : le quartier se rallume.

signal eteint(q: String)
signal change

var q := ""
var jeu: Partie
var allume := true
var entame := false
var verrous: Array[Node3D] = []
var charge_ := 0.0                 # 0..1 : brouillage de l'œil
var _oeil: MeshInstance3D
var _faisceau: Array[SpotLight3D] = []
var _bulle: MeshInstance3D
var _bm: ShaderMaterial
var _t := 0.0
const H := 24.8
const R := 9.0

func prepare(cle: String, j: Partie, p: Vector3) -> void:
	q = cle
	jeu = j
	position = p
	_oeil = MeshInstance3D.new()
	_oeil.mesh = QuadMesh.new()
	_oeil.material_override = Lueurs.halo_mat(Color(1.0, 0.10, 0.05), 4.0, 2.2)
	_oeil.position.y = H
	_oeil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_oeil)
	for i in 2:
		var s := SpotLight3D.new()
		s.position.y = H
		s.light_color = Color(1.0, 0.18, 0.10)
		s.spot_range = 90.0
		s.spot_angle = 9.0
		s.light_energy = 14.0
		s.light_volumetric_fog_energy = 9.0
		add_child(s)
		_faisceau.append(s)
	_bulle = MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = R; b.height = R * 2; b.radial_segments = 48; b.rings = 24
	_bulle.mesh = b
	_bm = ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled; uniform vec3 coul : source_color = vec3(0.3,1.0,0.8); uniform float force = 0.3; global uniform float g_temps;
void fragment() { float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0); float l = step(0.93, fract(UV.y * 22.0 - g_temps * 0.6)) * 0.35; ALBEDO = coul * (f + l * (0.2 + f)) * force; }"
	_bm.shader = sh
	_bulle.material_override = _bm
	_bulle.position.y = H
	_bulle.visible = false
	_bulle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bulle)
	regle(not Etat.a("relais", q))

## Vrai si le point est pris dans l'un des deux faisceaux.
func eclaire(p: Vector3) -> bool:
	var v := p - oeil()
	if v.length() > 90.0:
		return false
	for f in _faisceau:
		if f.visible and (-f.global_basis.z).angle_to(v) < 0.11:
			return true
	return false

func oeil() -> Vector3:
	return global_position + Vector3.UP * H

func regle(a: bool) -> void:
	allume = a
	_oeil.visible = a
	for f in _faisceau:
		f.visible = a
	if not a:
		_bulle.visible = false

func _commence() -> void:
	entame = true
	charge_ = 0.0
	for v in verrous:
		v.queue_free()
	verrous.clear()
	var n := 3
	var tour := hash(q) % 100 * 0.0628
	for i in n:
		var a := tour + i * TAU / n * 1.0
		var h := 6.0 + i * 7.0
		var p := Vector3.ZERO
		for k in 16:
			p = global_position + Vector3(cos(a), 0, sin(a)) * 6.0 + Vector3.UP * (h + 0.3 * k)
			if jeu.argos.libre(p, 1.4):
				break
			a += 0.4
		var m := Marque.new()
		add_child(m)
		m.pose(p, 1.9, Color(1.0, 0.35, 0.18), false)
		verrous.append(m)
	if jeu.acte() >= 1:
		jeu.argos.monte(1.0 if jeu.acte() < 3 else 2.0)
	jeu.sons.joue("alarme", 0.5)
	change.emit()

func texte() -> String:
	if not verrous.is_empty():
		return "Traverse les verrous du mât  %d / 3" % (3 - verrous.size())
	return "Reste près de l'œil et enchaîne les figures"

func prochain(p: Vector3) -> Vector3:
	var m := oeil()
	var d := 1e9
	for v in verrous:
		if v.global_position.distance_to(p) < d:
			d = v.global_position.distance_to(p)
			m = v.global_position
	return m

func figure_faite() -> void:
	if entame and verrous.is_empty() and jeu.drone.global_position.distance_to(oeil()) < R + 8.0:
		charge_ += 0.22
		jeu.sons.joue("porte", 0.6, 0.9 + charge_ * 0.5)

func _physics_process(dt: float) -> void:
	if not allume or jeu == null or not jeu.lancee:
		return
	var p := jeu.drone.global_position
	var d := p.distance_to(oeil())
	if not entame:
		if d < 60.0 and jeu.mat_permis(q):
			_commence()
		return
	if d > 260.0:
		entame = false
		for v in verrous:
			v.queue_free()
		verrous.clear()
		_bulle.visible = false
		return
	for v in verrous:
		if v.global_position.distance_to(p) < 2.3 and jeu.drone.vivant():
			Effets.onde(get_parent(), v.global_position, Color(0.3, 1.0, 0.8), 6.0)
			Effets.eclair(get_parent(), v.global_position, Color(0.3, 1.0, 0.8))
			jeu.sons.joue("porte", 0.9, 1.0 + 0.12 * (3 - verrous.size()))
			verrous.erase(v)
			v.queue_free()
			change.emit()
			break
	_bulle.visible = verrous.is_empty()
	if verrous.is_empty():
		if d < R and jeu.drone.vivant():
			charge_ += dt / 7.0
		else:
			charge_ = maxf(0.0, charge_ - dt / 40.0)
		_bm.set_shader_parameter("force", 0.35 + charge_ * 1.6)
		if charge_ >= 1.0:
			_eteins()

func _eteins() -> void:
	regle(false)
	entame = false
	jeu.sons.joue("extinction", 1.0)
	Effets.onde(get_parent(), oeil(), Color(0.3, 1.0, 0.8), 60.0, 1.6)
	Effets.onde(get_parent(), global_position + Vector3.UP * 2.0, Color(1.0, 0.85, 0.5), 160.0, 3.0, true)
	Effets.eclair(get_parent(), oeil(), Color(0.5, 1.0, 0.9), 14.0, 60.0, 1.2, 10.0)
	eteint.emit(q)

func _process(dt: float) -> void:
	_t += dt
	if not allume:
		return
	for i in 2:
		_faisceau[i].rotation = Vector3(-0.42, _t * (0.55 + charge_ * 6.0) + i * PI, 0)
		_faisceau[i].visible = verrous.is_empty() == false or randf() > charge_ * 0.6
	_oeil.material_override.set_shader_parameter("force", 3.0 + sin(_t * 3.0) + charge_ * randf() * 6.0)
