class_name Signature
extends Control
## L'ouverture du studio : le logo de Shotz (shotz.fr), « shotz » en bas de casse et son éclat jaune à trois traits,
## adapté pour le studio avec « GAMES » dessous. Les trois traits s'allument comme trois déclics.

const BLEU := Color("3a2bff")
const BLEU_FONCE := Color("2c1fd6")
const ECLAT := Color("ffe14d")
# l'éclat de shotz.fr, dans un carré de 24 : trois traits ronds de 4,2 d'épaisseur
const TRAITS := [[Vector2(3, 2.5), Vector2(3, 12)], [Vector2(16.4, 7.6), Vector2(9.4, 14.6)], [Vector2(12, 21), Vector2(21.5, 21)]]

var t := 0.0
var part := 0.0          # avancée du chargement, 0..1
var fini := false
signal finie

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

func _process(dt: float) -> void:
	t += minf(dt, 0.05)
	if t > 3.8 and not fini:
		fini = true
		finie.emit()
	queue_redraw()

## L'éclat, coin haut gauche en `o`, de côté `c`. `n` : combien de traits sont allumés (0 à 3, fractionnaire).
func eclat(o: Vector2, c: float, coul: Color, n := 3.0) -> void:
	var k := c / 24.0
	for i in 3:
		var a := clampf(n - i, 0.0, 1.0)
		if a <= 0.0:
			continue
		var p: Vector2 = o + TRAITS[i][0] * k
		var q: Vector2 = p.lerp(o + TRAITS[i][1] * k, 1.0 - pow(1.0 - a, 3.0))
		draw_line(p, q, coul, 4.2 * k, true)
		draw_circle(p, 2.1 * k, coul)
		draw_circle(q, 2.1 * k, coul)

func _draw() -> void:
	var s := size
	draw_rect(Rect2(Vector2.ZERO, s), BLEU)
	var u := minf(s.x / 1920.0, s.y / 1080.0)
	eclat(Vector2(s.x - 620.0 * u, -260.0 * u), 1100.0 * u, BLEU_FONCE)       # le grand éclat du site, en filigrane
	var a := smoothstep(0.15, 0.7, t)
	var taille := int(250 * u)
	var mot := "shotz"
	var esp := -0.02 * taille
	var l := 0.0
	for ch in mot:
		l += Style.gras.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x + esp
	var ce := taille * 0.34
	var x := s.x * 0.5 - (l + ce * 0.6) * 0.5
	var y := s.y * 0.5 + taille * 0.10 + (1.0 - a) * 26.0 * u
	var blanc := Color(1, 1, 1, a)
	for ch in mot:
		draw_string_outline(Style.gras, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, int(taille * 0.045), blanc)
		draw_string(Style.gras, Vector2(x, y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, blanc)
		x += Style.gras.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x + esp
	eclat(Vector2(x + taille * 0.05, y - taille * 0.78), ce, ECLAT, (t - 0.75) / 0.22)
	var g := "GAMES"
	var tg := int(64 * u)
	var eg := lerpf(1.1, 0.62, smoothstep(1.2, 2.2, t)) * tg
	var lg := 0.0
	for ch in g:
		lg += Style.gras.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, tg).x + eg
	var xg := s.x * 0.5 - (lg - eg) * 0.5
	for i in g.length():
		var ch := g[i]
		draw_string(Style.gras, Vector2(xg, y + tg * 1.75), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, tg, Color(1, 1, 1, smoothstep(1.2 + i * 0.07, 1.7 + i * 0.07, t)))
		xg += Style.gras.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, tg).x + eg
	draw_string(Style.fin, Vector2(0, y + tg * 3.2), "présente", HORIZONTAL_ALIGNMENT_CENTER, s.x, int(30 * u), Color(ECLAT, smoothstep(2.0, 2.6, t)))
	# chargement : un trait jaune qui se remplit
	var lb := 360.0 * u
	var pb := Vector2(s.x * 0.5 - lb * 0.5, s.y - 110.0 * u)
	draw_line(pb, pb + Vector2(lb, 0), Color(1, 1, 1, 0.18), 5.0 * u, true)
	if part > 0.002:
		draw_line(pb, pb + Vector2(lb * clampf(part, 0.0, 1.0), 0), ECLAT, 5.0 * u, true)
	for i in 3:                               # un déclic par trait
		var f := 0.75 + i * 0.22
		if t > f and t < f + 0.05:
			draw_rect(Rect2(Vector2.ZERO, s), Color(1, 1, 1, 0.10))
