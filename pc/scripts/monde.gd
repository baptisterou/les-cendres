class_name Monde
extends Node3D
## La baie de Sainte-Aube, d'un seul tenant.

var ciel := Ciel.new()
var relief := Relief.new()
var mer := Mer.new()

func _ready() -> void:
	for n in [ciel, relief, mer]:
		add_child(n)

func vois(cam: Camera3D, _tout := false) -> void:
	var p := cam.global_position
	relief.vois(p)
	mer.vois(p)
