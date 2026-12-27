class_name Reflets
extends Node
## Reflets planaires de la mer : une seconde caméra, symétrique de la nôtre par rapport au plan de l'eau,
## filme le monde à demi-définition ; mer_plan.gdshader pose cette image sur les vagues.
## Coupés loin de la baie (Corrèze) et en qualité légère : l'image coûte un second rendu du monde.

const COPIE := ["background_energy_multiplier", "ambient_light_energy", "ambient_light_color", "fog_light_color", "fog_light_energy", "fog_density", "fog_sun_scatter", "fog_aerial_perspective"]
var mer: Mer
var ciel: Ciel
var voulu := true
var _vue := SubViewport.new()
var _cam := Camera3D.new()
var _env: Environment
var _actif := false

func prepare(m: Mer, c: Ciel) -> void:
	mer = m
	ciel = c
	process_priority = 900                      # après toutes les caméras
	_vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_vue.use_hdr_2d = true
	_vue.msaa_3d = Viewport.MSAA_DISABLED
	_vue.positional_shadow_atlas_size = 256
	_vue.mesh_lod_threshold = 6.0
	_vue.audio_listener_enable_3d = false
	add_child(_vue)
	_env = ciel.env.duplicate()
	_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_env.tonemap_exposure = 1.0
	for p in ["ssao_enabled", "ssil_enabled", "ssr_enabled", "sdfgi_enabled", "glow_enabled", "volumetric_fog_enabled", "adjustment_enabled"]:
		_env.set(p, false)
	_cam.environment = _env
	_cam.cull_mask = 0xFFFFF & ~Mer.COUCHE
	_cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_vue.add_child(_cam)

func _process(_dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	var oui := voulu and c != null and c.global_position.y > 0.3 and c.global_position.z > -3500.0
	if oui != _actif:
		_actif = oui
		_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS if oui else SubViewport.UPDATE_DISABLED
		mer.plan(_vue.get_texture() if oui else null)
	if not oui:
		return
	var t := Vector2i(get_viewport().get_visible_rect().size * 0.5).max(Vector2i(320, 180))
	if _vue.size != t:
		_vue.size = t
	for p in COPIE:
		_env.set(p, ciel.env.get(p))
	# symétrie par rapport au plan y = 0 ; l'axe vertical de la caméra est retourné pour garder un repère direct (l'image sort à l'envers, le shader la relit de bas en haut)
	var g := c.global_transform
	var b := Basis(Vector3(g.basis.x.x, -g.basis.x.y, g.basis.x.z), -Vector3(g.basis.y.x, -g.basis.y.y, g.basis.y.z), Vector3(g.basis.z.x, -g.basis.z.y, g.basis.z.z))
	_cam.global_transform = Transform3D(b, Vector3(g.origin.x, -g.origin.y, g.origin.z))
	_cam.fov = c.fov
	_cam.keep_aspect = c.keep_aspect
	_cam.near = 0.3
	_cam.far = minf(c.far, 9000.0)
