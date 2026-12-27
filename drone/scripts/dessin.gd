class_name Dessin
extends Control
## Petit dessin libre fourni par une fonction.
var f: Callable
func _ready() -> void: mouse_filter = MOUSE_FILTER_IGNORE
func _draw() -> void: f.call(self)
