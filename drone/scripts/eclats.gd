class_name Eclats
extends MultiMeshInstance3D
## Éclats de verre : de petits triangles lancés dans le sens du choc.

var _v: PackedVector3Array = []
var _w: PackedVector3Array = []
var _p: PackedVector3Array = []
var _r: Array[Basis] = []
var _t := 0.0

func lance(t: Vector2, v: Vector3, mat: ShaderMaterial) -> void:
	var m := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, -0.4, 0), Vector3(0.55, -0.3, 0), Vector3(-0.1, 0.6, 0)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0, 1)])
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = m
	var n := 130
	multimesh.instance_count = n
	material_override = mat
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -14, Vector3.ONE * 28)
	for i in n:
		var p := Vector3(randf_range(-0.5, 0.5) * t.x, randf_range(-0.5, 0.5) * t.y, 0)
		_p.append(p)
		_v.append(v * randf_range(0.15, 0.85) + p * randf_range(0.5, 3.0) + Vector3(randfn(0, 1.2), randfn(0.5, 1.2), randfn(0, 1.0)))
		_w.append(Vector3(randfn(0, 7), randfn(0, 7), randfn(0, 7)))
		_r.append(Basis.from_euler(Vector3(randf() * 0.6, randf() * 0.6, randf() * TAU)).scaled(Vector3.ONE * randf_range(0.03, 0.26)))

func _process(dt: float) -> void:
	_t += dt
	if _t > 2.4:
		queue_free()
		return
	for i in _p.size():
		_v[i] += Vector3.DOWN * 9.0 * dt
		_v[i] *= 1.0 - 0.7 * dt
		_p[i] += _v[i] * dt
		_r[i] = Basis.from_euler(_w[i] * dt) * _r[i]
		multimesh.set_instance_transform(i, Transform3D(_r[i].scaled(Vector3.ONE * clampf((2.4 - _t) * 1.4, 0.001, 1.0)), _p[i]))
