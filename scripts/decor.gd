class_name Decor
extends Node3D
## Pose l'habillage 3D de chaque pièce jouable et le premier plan de chaque monde, puis les anime.

const BRILLANTS := ["bouee", "baignoire", "glace", "meduse", "lanterne", "obsidienne", "rouage", "cloche", "piston", "champignon", "aiguille", "pendule"]

var ambiance: Ambiance
var habits: Habits
var mat: ShaderMaterial
var mat_brillant: ShaderMaterial
var mat_metal: ShaderMaterial
var mer: MeshInstance3D
var animes: Array = []        # [noeud, fonction(noeud, temps)]
var reveil := 0.0             # de 0 à 1 à l'arrivée : la baleine s'éveille, la cloche sonne...
var _mobiles: Array = []      # dans l'ordre de Physique.mobiles
var _molles: Array = []       # pièces en caoutchouc : {noeud, pivot, u}
var _coulee: Node3D
var _niv: Niveau
var _temps_ph := 0.0          # l'heure de la simulation, pour les geysers


func construire(niveau: Niveau, amb: Ambiance) -> void:
	ambiance = amb
	_niv = niveau
	mat = amb.matiere()
	mat_brillant = amb.matiere({"rugosite": 0.22, "brillance": 0.6, "reflet": 0.35, "relief": 0.12})
	mat_metal = amb.matiere({"rugosite": 0.35, "brillance": 0.7, "reflet": 0.55, "relief": 0.30})
	habits = HabitsMondes.new()
	habits.decor = self
	var g := 10
	for p in niveau.pieces:
		g += 7
		if p.skin == "":
			continue
		var m := Maille.new(g)
		# dessinée autour de son centre quand elle doit bouger, tourner ou s'écraser
		var o := Vector3.ZERO
		var q: Dictionary = p
		var bouge: bool = p.has("mobile")
		var molle: bool = p.mat == 4 and p.has("centre")
		if (bouge or molle) and p.has("centre"):
			o = Vector3(p.centre.x, p.centre.y, 0)
			q = p.duplicate()
			q.centre = Vector2.ZERO
			q.monde = p.centre
			q.pts = Transform2D(0, -Vector2(p.centre)) * p.pts
		if p.has("taille") and p.taille.y < 2.0:
			m.ombrage = 0.45
		habits.call("_h_" + p.skin, m, q)
		var n := m.instance(mat_metal if p.skin in ["rouage", "piston", "cloche", "aiguille", "pendule", "balcon"] else (mat_brillant if p.skin in BRILLANTS else mat))
		n.position = o
		add_child(n)
		if bouge:
			_mobiles.append([n, o])
		if molle:
			_molles.append({"noeud": n, "large": (p.taille.x * 0.5 if p.has("taille") else p.rayon), "u": 0.0})
	Murs.new().batir(niveau.monde, self)
	if not niveau.lave.is_empty():
		_lave()
	_courants(niveau)
	_mer()


## Ajoute un maillage au décor.
func poser(m: Maille, matiere: Material = null, ombre := false) -> MeshInstance3D:
	var i := m.instance(matiere if matiere else mat, ombre)
	add_child(i)
	return i


func animer(t: float, ph: Elan, dt: float, lave: float) -> void:
	_temps_ph = ph.temps
	for i in _mobiles.size():
		var n: Node3D = _mobiles[i][0]
		var m: Dictionary = ph.mobiles[i]
		var o := Vector3(m.ox, m.oy, 0)
		if m.friable:
			var u: float = m.use / Elan.TENUE if ph._mob == i else 0.0
			o += Vector3(sin(t * 47.0), cos(t * 39.0), 0) * 0.05 * u
			if m.absent > 0.0:
				# elle tombe, puis repousse
				var a: float = 2.5 - m.absent
				o.y -= 9.0 * a * a if a < 1.2 else 0.0
				n.scale = Vector3.ONE * (1.0 if a < 1.2 else smoothstep(1.6, 2.5, a))
				n.rotation.z = a * 0.7 if a < 1.2 else 0.0
			else:
				n.scale = Vector3.ONE
				n.rotation.z = 0.0
		if m.tour != 0.0:
			n.rotation.z = m.tour * ph.temps
		n.position = _mobiles[i][1] + o
	for q in _molles:
		if q.u > 0.0:
			q.u = maxf(0.0, q.u - dt * 1.9)
			var s: float = sin(q.u * 22.0) * q.u * 0.26
			q.noeud.scale = Vector3(1.0 + s, 1.0 - s * 1.3, 1.0 + s)
	for a in animes:
		a[1].call(a[0], t)
	if _coulee:
		_coulee.position.y = lave


## Un rebond écrase la pièce la plus proche, qui se remet en gelée.
func ecraser(p: Vector2) -> void:
	for q in _molles:
		if p.distance_to(Vector2(q.noeud.position.x, q.noeud.position.y)) < q.large + 1.0:
			q.u = 1.0


func _lave() -> void:
	_coulee = Node3D.new()
	add_child(_coulee)
	var ml := ShaderMaterial.new()
	ml.shader = load("res://shaders/lave.gdshader")
	ml.set_shader_parameter("grain", ambiance.grain)
	ml.set_shader_parameter("profond", 1.0)
	var m := Maille.new(1)
	for i in 60:
		var x := -26.0 + i
		for j in 8:
			var z := 5.0 - j * 1.4
			m.quad(Vector3(x, 0, z), Vector3(x + 1, 0, z), Vector3(x + 1, 0, z - 1.4), Vector3(x, 0, z - 1.4), Color.WHITE, Vector3.UP)
		m.quad(Vector3(x, 0, 5), Vector3(x + 1, 0, 5), Vector3(x + 1, -14, 6), Vector3(x, -14, 6), Color.WHITE, Vector3.BACK)
	var i := m.instance(ml, false)
	_coulee.add_child(i)
	# la chaleur éclaire ce qui surplombe
	var h := Maille.new(1)
	h.voile(Vector3(5, 1.4, 4.0), 70.0, 9.0, 0.0, Color(1.0, 0.34, 0.08, 0.42))
	h.voile(Vector3(5, 0.6, -2.6), 70.0, 13.0, 0.0, Color(1.0, 0.30, 0.06, 0.50))
	_coulee.add_child(h.instance(ambiance.lueur({"voile": 0.45, "defile": Vector2(0.0, -0.09), "maille": Vector2(0.5, 0.12)}), false))
	_coulee.position.y = -9


## Courants, vents et geysers : des filets de lumière dans le sens du souffle.
func _courants(niveau: Niveau) -> void:
	var teinte: Color = [Color.WHITE, Color(0.6, 1.0, 1.0, 0.55), Color(0.95, 1.0, 0.80, 0.20), Color.WHITE, Color(1.0, 0.72, 0.45, 0.75)][niveau.monde]
	for c in niveau.courants:
		var l: float = c.x1 - c.x0
		var h: float = c.y1 - c.y0
		var o := Vector3((c.x0 + c.x1) * 0.5, (c.y0 + c.y1) * 0.5, 0)
		var m := Maille.new(3)
		for z in [-1.0, 0.75]:
			m.voile(o + Vector3(0, 0, z), l * 1.12, h, 0.0, teinte if z < 0.0 else Color(teinte, teinte.a * 0.45))
		var hor: bool = absf(c.ux) > 0.5
		var sens := Vector2(-c.ux, -c.uy) * (0.55 if hor else 0.75)
		var ml := ambiance.lueur({"voile": 1.0, "defile": sens, "maille": Vector2(0.28, 1.6) if hor else Vector2(1.6, 0.28)})
		poser(m, ml)
		var p := CPUParticles3D.new()
		p.mesh = Effets.grain_de_lumiere(0.16 if niveau.monde != 1 else 0.24)
		p.amount = int(clampf(l * h * 0.7, 14, 46))
		p.lifetime = (l if hor else h) / 7.0
		p.preprocess = p.lifetime
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(0.2 if hor else l * 0.42, h * 0.42 if hor else 0.2, 0.7)
		p.position = o - Vector3(c.ux * l, c.uy * h, 0) * 0.46
		p.direction = Vector3(c.ux, c.uy, 0)
		p.spread = 4
		p.gravity = Vector3.ZERO
		p.initial_velocity_min = 5.5
		p.initial_velocity_max = 8.0
		p.scale_amount_min = 0.3
		p.scale_amount_max = 1.0
		p.color = [Color.WHITE, Color(0.85, 1, 1, 0.75), Color(0.90, 0.98, 0.62, 0.8), Color.WHITE, Color(1.0, 0.85, 0.7, 0.85)][niveau.monde]
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		if c.periode > 0.0:
			# bouche du geyser, qui gronde avant de souffler
			var b := Maille.new(5)
			b.cylindre(Vector3(o.x, c.y0 - 0.5, -1.1), Vector3(o.x, c.y0 + 0.05, -1.1), l * 0.55, l * 0.36, Color("5a4550"), 12)
			b.cylindre(Vector3(o.x, c.y0 + 0.04, -1.1), Vector3(o.x, c.y0 + 0.08, -1.1), l * 0.30, l * 0.30, Color(1.0, 0.45, 0.12, 0.1), 12)
			poser(b, null, true)
			animes.append([p, func(q: CPUParticles3D, _t: float):
				var s := Elan.souffle(c, _temps_ph)
				q.emitting = s
				ml.set_shader_parameter("force", move_toward(float(ml.get_shader_parameter("force") if ml.get_shader_parameter("force") != null else 0.0), 1.0 if s else 0.10, 0.07))])


func _mer() -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(260, 190)
	pm.subdivide_width = 90
	pm.subdivide_depth = 50
	mer = MeshInstance3D.new()
	mer.mesh = pm
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/mer.gdshader")
	mer.material_override = sm
	mer.position = Vector3(6, -8, -35)
	mer.visible = false
	mer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mer)
