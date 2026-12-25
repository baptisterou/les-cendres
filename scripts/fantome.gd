class_name Fantome
extends Node3D
## La meilleure course, rejouée en transparence. Un point toutes les trois images.

var _trace := PackedVector2Array()
var _mat := ShaderMaterial.new()


func construire(b: Bernard) -> void:
	_mat.shader = load("res://shaders/fantome.gdshader")
	for m in b.silhouette():
		var i := MeshInstance3D.new()
		i.mesh = m
		i.material_override = _mat
		i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(i)
	visible = false


func charger(t: PackedVector2Array) -> void:
	_trace = t


func montrer(temps: float) -> void:
	var u := temps * 20.0
	var i := int(u)
	visible = temps >= 0.0 and i + 1 < _trace.size()
	if visible:
		var p := _trace[i].lerp(_trace[i + 1], u - i)
		var d := _trace[i + 1] - _trace[i]
		position = Vector3(p.x, p.y, -0.45)
		rotation.z = lerpf(rotation.z, clampf(-d.x * 0.9, -0.6, 0.6), 0.2)
