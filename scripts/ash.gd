## Cendre qui tombe sans arrêt. Dessinée en espace écran.
extends Node2D

const Pal = preload("res://scripts/pal.gd")

var flakes: Array = []
var count := 140
var wind := 0.0
var tint := Color(0.85, 0.82, 0.78, 0.55)
var embers := false  # quelques flocons rougeoyants


func _ready() -> void:
	var size := get_viewport_rect().size
	for i in count:
		flakes.append(_new_flake(Vector2(randf() * size.x, randf() * size.y)))


func _new_flake(p: Vector2) -> Dictionary:
	return {"p": p, "v": randf_range(25.0, 70.0), "r": randf_range(1.0, 3.2), "ph": randf() * TAU, "hot": embers and randf() < 0.08}


func _process(delta: float) -> void:
	var size := get_viewport_rect().size
	wind = sin(Time.get_ticks_msec() * 0.0003) * 30.0
	for f in flakes:
		f.ph += delta * 1.3
		f.p += Vector2(wind + sin(f.ph) * 14.0, f.v) * delta
		if f.p.y > size.y + 10.0:
			f.p = Vector2(randf() * size.x, -10.0)
		if f.p.x < -10.0:
			f.p.x = size.x + 8.0
		elif f.p.x > size.x + 10.0:
			f.p.x = -8.0
	queue_redraw()


func _draw() -> void:
	for f in flakes:
		var c := tint
		if f.hot:
			c = Color(Pal.EMBER, 0.8)
		draw_circle(f.p, f.r, Color(c, c.a * (0.4 + f.r / 5.0)))
