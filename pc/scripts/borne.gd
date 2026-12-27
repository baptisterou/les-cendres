class_name Borne
extends Node3D
## Borne de recharge rapide : on passe au travers de l'anneau, la batterie se remplit.

var id := ""
var infos: Dictionary
var ouverte := false
var _an: MeshInstance3D
var _mat: StandardMaterial3D
var _lum: OmniLight3D
var _trait: MeshInstance3D
var _faisceau: MeshInstance3D
var _t := 0.0

static func metal(c: Color, m := 0.8, r := 0.45) -> StandardMaterial3D:
	var x := StandardMaterial3D.new()
	x.albedo_color = c; x.metallic = m; x.roughness = r
	return x

static func piece(p: Node3D, mesh: Mesh, o: Vector3, m: Material, r := Vector3.ZERO) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh; i.position = o; i.rotation = r; i.material_override = m
	p.add_child(i)
	return i

func construis(cle: String) -> void:
	id = cle
	infos = Baie.BORNES[cle]
	position = Baie.v2(infos.p)
	var gris := metal(Color(0.16, 0.18, 0.19))
	if Relief.hauteur(position.x, position.z) < 0.0:       # en mer : un radeau, haubané sur quatre fûts
		position.y = 1.0
		piece(self, ModeleDrone.boite(7.0, 0.5, 7.0), Vector3(0, -0.25, 0), metal(Color(0.34, 0.27, 0.19), 0.0, 0.9))
		for k in 4:
			piece(self, ModeleDrone.cyl(0.75, 1.5, 0.75, 16), Vector3(2.8 * (1 if k % 2 else -1), -0.9, 2.8 * (1 if k < 2 else -1)), metal(Color(0.75, 0.32, 0.12), 0.2, 0.7))
	var clair := metal(Color(0.78, 0.76, 0.68), 0.3, 0.6)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color.BLACK
	_mat.emission_enabled = true
	piece(self, ModeleDrone.cyl(1.7, 0.30, 1.5, 32), Vector3(0, 0.15, 0), gris)
	piece(self, ModeleDrone.cyl(1.25, 0.06, 1.2, 32), Vector3(0, 0.33, 0), clair)
	var t := TorusMesh.new()
	t.inner_radius = 1.05; t.outer_radius = 1.15; t.rings = 48; t.ring_segments = 8
	piece(self, t, Vector3(0, 0.37, 0), _mat)
	for s in [-1, 1]:
		piece(self, ModeleDrone.boite(0.20, 3.4, 0.34), Vector3(s * 1.55, 1.9, 0), clair, Vector3(0, 0, s * -0.06))
		piece(self, ModeleDrone.boite(0.06, 2.6, 0.10), Vector3(s * 1.45, 1.9, 0.14), _mat, Vector3(0, 0, s * -0.06))
	var g := TorusMesh.new()
	g.inner_radius = 1.32; g.outer_radius = 1.46; g.rings = 64; g.ring_segments = 10
	_an = piece(self, g, Vector3(0, 2.3, 0), _mat, Vector3(PI / 2, 0, 0))
	_lum = OmniLight3D.new()
	_lum.position = Vector3(0, 2.3, 0)
	_lum.omni_range = 13.0
	add_child(_lum)
	_trait = MeshInstance3D.new()
	var q := QuadMesh.new()
	_trait.mesh = q
	_trait.material_override = Lueurs.halo_mat(Color(0.3, 1.0, 0.8), 2.0, 0.9)
	_trait.position = Vector3(0, 4.6, 0)
	_trait.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_trait)
	# le faisceau : une colonne de lumière qui monte dans le ciel, allumée sur la borne la plus proche du drone
	_faisceau = MeshInstance3D.new()
	var col := QuadMesh.new()
	col.size = Vector2(1, 1)
	col.center_offset = Vector3(0, 0.5, 0)
	_faisceau.mesh = col
	var sh := Shader.new()
	sh.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;
uniform vec3 coul : source_color; uniform float force = 1.0; global uniform float g_temps; varying float haut;
void vertex() { vec3 o = MODEL_MATRIX[3].xyz; vec3 v = CAMERA_POSITION_WORLD - o; v.y = 0.0; float d = length(v); vec3 x = normalize(cross(vec3(0.0, 1.0, 0.0), v + vec3(1e-4, 0.0, 0.0)));
 float l = max(4.0, d * 0.022); haut = VERTEX.y; vec3 p = o + x * VERTEX.x * l + vec3(0.0, VERTEX.y * 650.0, 0.0); VERTEX = (inverse(MODEL_MATRIX) * vec4(p, 1.0)).xyz; }
void fragment() { float r = abs(UV.x * 2.0 - 1.0); float h = exp(-r * r * 6.0) * 0.6 + exp(-r * r * 40.0) * 1.8; float monte = 0.75 + 0.25 * sin(haut * 40.0 - g_temps * 3.0);
 ALBEDO = coul * h * force * monte * smoothstep(1.0, 0.55, haut) * smoothstep(0.0, 0.004, haut); }"
	var fm := ShaderMaterial.new()
	fm.shader = sh
	_faisceau.material_override = fm
	_faisceau.position = Vector3(0, 3.6, 0)
	_faisceau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_faisceau.extra_cull_margin = 16000.0
	_faisceau.visible = false
	add_child(_faisceau)
	regle(false)

## La plus proche du drone porte seule le faisceau.
func phare(oui: bool) -> void:
	_faisceau.visible = oui

func regle(o: bool, verrou := false) -> void:
	ouverte = o
	var c := Color(0.25, 1.0, 0.78) if o else (Color(1.0, 0.16, 0.08) if verrou else Color(1.0, 0.72, 0.30))
	_mat.emission = c
	_mat.emission_energy_multiplier = 3.4 if o else 1.3
	_lum.light_color = c
	_lum.light_energy = 2.2 if o else 0.6
	_trait.material_override.set_shader_parameter("coul", c)
	_trait.material_override.set_shader_parameter("force", 2.6 if o else 0.9)
	_faisceau.material_override.set_shader_parameter("coul", c)
	_faisceau.material_override.set_shader_parameter("force", 1.5 if o else 1.1)

func centre() -> Vector3:
	return global_position + Vector3.UP * 2.3

func _process(dt: float) -> void:
	_t += dt
	_an.rotation.y += dt * (0.9 if ouverte else 0.15)
	_lum.visible = _lum.global_position.distance_squared_to(get_viewport().get_camera_3d().global_position) < 14400.0 if get_viewport().get_camera_3d() else false
