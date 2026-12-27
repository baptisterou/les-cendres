class_name Baleine
extends Node3D
## Cinquante-Deux. Quarante mètres de corps façonnés par sections, qui ondulent.

var mat: ShaderMaterial
var saut := 0.0
var _souffle: CPUParticles3D

## (position le long du corps 0..1, demi-largeur, dessus, dessous)
const PROFIL := [[0.0, 0.05, 0.1, 0.2], [0.03, 0.9, 0.5, 0.9], [0.08, 1.75, 0.95, 1.7], [0.16, 2.35, 1.45, 2.5], [0.26, 2.7, 1.95, 2.95], [0.36, 2.75, 2.25, 2.9], [0.48, 2.45, 2.25, 2.4], [0.60, 1.85, 1.85, 1.7], [0.72, 1.15, 1.35, 1.0], [0.84, 0.55, 0.85, 0.55], [0.93, 0.24, 0.45, 0.35], [1.0, 0.10, 0.18, 0.15]]
const LONG := 38.0

static func _p(t: float) -> Array:
	for i in PROFIL.size() - 1:
		if t <= PROFIL[i + 1][0]:
			var k := smoothstep(0.0, 1.0, (t - PROFIL[i][0]) / (PROFIL[i + 1][0] - PROFIL[i][0]))
			k = lerpf((t - PROFIL[i][0]) / (PROFIL[i + 1][0] - PROFIL[i][0]), k, 0.35)
			return [lerpf(PROFIL[i][1], PROFIL[i + 1][1], k), lerpf(PROFIL[i][2], PROFIL[i + 1][2], k), lerpf(PROFIL[i][3], PROFIL[i + 1][3], k)]
	return [0.1, 0.18, 0.15]

static func maille() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 72
	var m := 40
	for i in n + 1:
		var t := float(i) / n
		var q := _p(t)
		for j in m + 1:
			var a := TAU * j / m
			var y := cos(a)
			var x := sin(a)
			var v := Vector3(x * q[0], (y * q[1] if y > 0 else y * q[2]), t * LONG)
			if t < 0.42 and y < -0.15:           # sillons de la gorge
				v *= Vector3(1.0 + 0.022 * sin(a * 34.0) * smoothstep(0.42, 0.3, t) * smoothstep(0.0, 0.06, t), 1.0 + 0.016 * sin(a * 34.0) * smoothstep(0.42, 0.3, t), 1.0)
			st.set_uv(Vector2(float(j) / m, t))
			st.set_color(Color(clampf(-y * 1.2, 0, 1), 0, 0))
			st.add_vertex(v)
	for i in n:
		for j in m:
			var a := i * (m + 1) + j
			for k in [a, a + 1, a + m + 1, a + 1, a + m + 2, a + m + 1]:
				st.add_index(k)
	# nageoires : plaques effilées à double face
	var base := (n + 1) * (m + 1)
	for f in [[Vector3(2.3, -1.3, 9.5), Vector3(11.5, -3.4, 15.5), 3.0, 0.34], [Vector3(-2.3, -1.3, 9.5), Vector3(-11.5, -3.4, 15.5), 3.0, 0.34], [Vector3(0, 0.1, 36.2), Vector3(5.6, 0.5, 40.4), 3.0, 0.22], [Vector3(0, 0.1, 36.2), Vector3(-5.6, 0.5, 40.4), 3.0, 0.22], [Vector3(0, 1.7, 26.5), Vector3(0, 3.1, 29.6), 2.8, 0.18]]:
		var d: Vector3 = f[1] - f[0]
		var ax := Vector3(0, 0, 1)
		var nn := d.cross(ax).normalized()
		var pas := 14
		for s in pas + 1:
			var u := float(s) / pas
			var c: Vector3 = f[0] + d * u + ax * sin(u * PI) * -1.2
			var larg: float = f[2] * sqrt(maxf(0.0, 1.0 - u * u * 0.98)) * (1.0 - 0.35 * u)
			for e in 10:
				var an := TAU * e / 10.0
				st.set_uv(Vector2(0.1, 0.2))
				st.set_color(Color(0.8 if nn.y * sin(an) < 0 else 0.1, 1, u))
				st.add_vertex(c + ax * cos(an) * larg * 0.5 + nn * sin(an) * f[3] * (1.0 - u * 0.8))
		for s in pas:
			for e in 10:
				var a := base + s * 10 + e
				var b := base + s * 10 + (e + 1) % 10
				for k in ([a, b, a + 10, b, b + 10, a + 10] if d.x >= 0.0 else [a, a + 10, b, b, a + 10, b + 10]):
					st.add_index(k)
		base += (pas + 1) * 10
	st.generate_normals()
	return st.commit()

func _ready() -> void:
	var i := MeshInstance3D.new()
	i.mesh = maille()
	mat = ShaderMaterial.new()
	var s := Shader.new()
	s.code = "shader_type spatial; render_mode cull_disabled; global uniform float g_temps; global uniform float g_nuit; varying float v; varying vec3 o;
uniform sampler2D bruit : repeat_enable;
void vertex() { o = VERTEX; float t = VERTEX.z / 38.0; float w = g_temps * 1.15 - t * 3.0; float a = t * t * 2.6; VERTEX.y += sin(w) * a; if (COLOR.g > 0.5 && abs(VERTEX.x) > 2.5 && VERTEX.z < 20.0) { VERTEX.y += sin(g_temps * 0.9) * (abs(VERTEX.x) - 2.3) * 0.16; } v = COLOR.r; }
void fragment() { float n = texture(bruit, UV * vec2(5.0, 7.0)).r; float n2 = texture(bruit, UV * vec2(23.0, 31.0)).g; vec3 c = mix(vec3(0.030, 0.050, 0.075), vec3(0.34, 0.40, 0.43), smoothstep(0.35, 0.85, v + (n - 0.5) * 0.5)); c *= 0.75 + 0.5 * n2; float b = smoothstep(0.71, 0.76, n2 * 0.6 + n * 0.45); c = mix(c, vec3(0.52, 0.53, 0.48), b * 0.6);
 ALBEDO = c; ROUGHNESS = 0.22 + 0.4 * b; SPECULAR = 0.6; float l = smoothstep(0.55, 0.62, n2) * smoothstep(0.45, 0.6, n) * (0.5 + 0.5 * sin(g_temps * 1.3 - o.z * 0.35)); EMISSION = vec3(0.10, 0.45, 0.75) * l * (0.15 + 0.9 * g_nuit) + vec3(0.05,0.10,0.14) * pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0); }"
	mat.shader = s
	mat.set_shader_parameter("bruit", load("res://assets/matieres/bruit.png"))
	i.material_override = mat
	i.extra_cull_margin = 8.0
	add_child(i)
	for x in [-1, 1]:
		var o := MeshInstance3D.new()
		var b := SphereMesh.new()
		b.radius = 0.16; b.height = 0.32
		o.mesh = b
		o.material_override = Borne.metal(Color(0.01, 0.01, 0.012), 0.1, 0.05)
		o.position = Vector3(x * 2.08, -0.35, 5.6)
		add_child(o)

func souffle() -> void:
	var p := to_global(Vector3(0, 2.0, 7.5))
	for k in 3:
		Effets.gerbe(get_parent(), p, Color(0.35, 0.42, 0.46), 60, 13.0 - k * 3.0, 2.2, 0.55, 5.0, Vector3.UP, 14.0 + k * 6)
