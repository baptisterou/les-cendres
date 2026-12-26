class_name DonneesCarte
extends Resource
## Une carte prête à charger : maillages par bloc, collisions, volume de lumière, visibilité.

@export var infos: Dictionary
@export var opaques: Array[ArrayMesh]
@export var decoupes: Array[ArrayMesh]
@export var calques: Array[ArrayMesh]
@export var formes: Array[ConcavePolygonShape3D]
@export var volume: PackedByteArray
@export var volume_taille: Vector3i
@export var visible: PackedByteArray
@export var cases: Vector3i
@export var octets: int
