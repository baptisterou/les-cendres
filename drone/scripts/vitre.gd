class_name Vitre
extends StaticBody3D
## Vitre entière : on passe au travers, elle éclate.

signal brisee(v: Vitre)
var taille := Vector2.ONE
var mat: ShaderMaterial
var _mi: MeshInstance3D
var _forme: CollisionShape3D

func pose(p: Vector3, t: Vector2, cap: float, m: ShaderMaterial) -> void:
	position = p
	rotation.y = cap
	taille = t
	mat = m
	collision_layer = 4
	collision_mask = 0
	_mi = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = t
	_mi.mesh = q
	_mi.material_override = m
	_mi.visibility_range_end = 60.0
	add_child(_mi)
	_forme = CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = Vector3(t.x, t.y, 0.05)
	_forme.shape = b
	add_child(_forme)

func entiere() -> bool:
	return _mi.visible

func remets() -> void:
	_mi.visible = true
	_forme.set_deferred("disabled", false)

func brise(v: Vector3) -> void:
	if not _mi.visible:
		return
	_mi.visible = false
	_forme.set_deferred("disabled", true)
	var ec := Eclats.new()
	get_parent().add_child(ec)
	ec.global_transform = global_transform
	ec.lance(taille, global_basis.inverse() * v, mat)
	brisee.emit(self)
