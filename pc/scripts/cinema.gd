class_name Cinema
extends Node
## Les cinématiques : le pilote à son campement, les plans d'ouverture et de fin de mission.
## Bandes noires, légende, et n'importe quelle touche de validation pour passer.

const CAMP := Vector2(2936.0, 104.0)       # derrière la barrière, là où tout commence
static var force := false                    # les essais automatiques passent les cinématiques, sauf demande

signal finie
var jeu: Jeu
var cam: Camera3D
var humain: Humain
var en_cours := false
var _plans: Array = []
var _i := 0
var _t := 0.0
var _bandes: Array[ColorRect] = []
var _couche: CanvasLayer
var _sur: Label
var _nom: Label
var _mot: Label
var _passe: Label
var _ouv := 0.0
var _fige_avant := false

func prepare(j: Jeu) -> void:
	jeu = j
	process_mode = Node.PROCESS_MODE_PAUSABLE
	cam = Camera3D.new()
	cam.far = 16000
	cam.near = 0.08
	var obj := CameraAttributesPractical.new()   # profondeur de champ : le lointain se fond, comme dans un objectif
	obj.dof_blur_far_enabled = true
	obj.dof_blur_far_distance = 70.0
	obj.dof_blur_far_transition = 160.0
	obj.dof_blur_amount = 0.045
	cam.attributes = obj
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	humain = Humain.new()
	jeu.partie.add_child(humain)
	humain.construis()
	humain.position = Vector3(CAMP.x, Relief.hauteur(CAMP.x, CAMP.y), CAMP.y)
	humain.rotation.y = PI / 2                # il regarde vers l'ouest : la baie
	_couche = CanvasLayer.new()
	_couche.layer = 6
	add_child(_couche)
	for k in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_couche.add_child(b)
		_bandes.append(b)
	_sur = Style.texte("", 26, Style.ORANGE, Style.demi)
	_nom = Style.texte("", 58, Style.BLANC, Style.gras)
	_mot = Style.texte("", 28, Style.BLANC, Style.fin)
	_passe = Style.texte("Espace : passer", 20, Style.GRIS, Style.fin)
	for l in [_sur, _nom, _mot, _passe]:
		_couche.add_child(l)
	_couche.visible = false

func camp() -> Vector3:
	return humain.global_position

## Avant la mission : le pilote (longuement la première fois), puis le lieu où elle se joue.
func ouverture(i: int) -> void:
	var m: Dictionary = Histoire.L[i]
	var sur := "%s  ·  %s" % [Histoire.ACTES[m.acte], Histoire.TITRES[m.acte]]
	var c := camp()
	var o := Vector3(-1, 0, 0)                 # devant lui
	var cote := Vector3(0, 0, 1)
	var plans := []
	var d := jeu.partie.drone
	if i == 0:
		plans.append({"d": 5.5, "p0": c + o * 1.0 + cote * 8.5 + Vector3.UP * 2.4, "p1": c - o * 0.5 + cote * 5.0 + Vector3.UP * 1.5, "c0": c + o * 3.0 + Vector3.UP * 1.0, "c1": c + o * 2.0 + Vector3.UP * 1.0, "fov": 50.0,
			"sur": "SAINTE-AUBE", "nom": "Onze ans après la nuit du départ", "mot": "", "debut": func() -> void: humain.visiere = 0.0})
		plans.append({"d": 5.0, "p0": c - o * 2.1 + cote * 0.9 + Vector3.UP * 1.75, "p1": c - o * 1.6 + cote * 0.6 + Vector3.UP * 1.6, "c0": c + o * 12.0 + Vector3.UP * 0.6, "c1": c + o * 12.0 + Vector3.UP * 1.3, "fov": 44.0,
			"sur": "", "nom": "", "mot": "Un casque sur les yeux, et la barrière n'existe plus.", "visiere": 1.0})
		plans.append({"d": 4.5, "p0": c + o * 3.5 - cote * 2.2 + Vector3.UP * 0.7, "p1": c + o * 5.0 - cote * 1.4 + Vector3.UP * 1.1, "c0": d.global_position, "c1": d.global_position, "fov": 30.0,
			"sur": sur, "nom": m.nom, "mot": m.get("resume", "")})
	else:
		plans.append({"d": 3.2, "p0": c + o * 3.4 + cote * 2.2 + Vector3.UP * 1.0, "p1": c + o * 2.9 + cote * 2.8 + Vector3.UP * 1.2, "c0": c + Vector3.UP * 0.95, "c1": c + Vector3.UP * 1.0, "fov": 44.0,
			"sur": sur, "nom": "", "mot": ""})
		var e: Dictionary = m.etapes[0]
		var but: Vector3 = Histoire.lieu(e.l) if e.has("l") else Histoire.lieu(m.dep)
		var a := atan2(d.global_position.z - but.z, d.global_position.x - but.x)
		var haut := maxf(but.y, Relief.hauteur(but.x, but.z)) + 26.0
		var p0 := but + Vector3(cos(a - 0.5) * 95.0, 0, sin(a - 0.5) * 95.0)
		var p1 := but + Vector3(cos(a + 0.1) * 80.0, 0, sin(a + 0.1) * 80.0)
		p0.y = maxf(haut, Relief.hauteur(p0.x, p0.z) + 14.0)
		p1.y = maxf(haut - 6.0, Relief.hauteur(p1.x, p1.z) + 12.0)
		plans.append({"d": 5.0, "p0": p0, "p1": p1, "c0": but, "c1": but, "fov": 50.0, "sur": sur, "nom": m.nom, "mot": m.get("resume", "")})
	joue(plans)

## Après la mission : le drone s'élève ; à la fin d'un acte, le pilote relève son casque.
func cloture(i: int) -> void:
	if i >= Histoire.nb() - 1:
		return
	var m: Dictionary = Histoire.L[i]
	var d := jeu.partie.drone
	var q := d.global_position
	var a := d.cap
	var plans := [{"d": 3.6, "p0": q + Vector3(sin(a) * 6.0, 1.2, cos(a) * 6.0), "p1": q + Vector3(sin(a + 0.9) * 11.0, 4.5, cos(a + 0.9) * 11.0), "c0": q, "c1": q + Vector3.UP * 0.6, "fov": 50.0,
		"sur": "MISSION ACCOMPLIE", "nom": m.nom, "mot": ""}]
	if Histoire.L[i + 1].acte != m.acte:
		var c := camp()
		plans.append({"d": 5.5, "p0": c + Vector3(2.4, 1.55, 1.1), "p1": c + Vector3(3.4, 1.9, 1.7), "c0": c + Vector3(-20, 0.2, -3.0), "c1": c + Vector3(-20, 1.2, -3.0), "fov": 48.0,
			"sur": "FIN  ·  %s" % Histoire.ACTES[m.acte], "nom": Histoire.TITRES[m.acte], "mot": "Il relève son casque. La baie a changé de couleur.", "visiere": 0.0, "fin": func() -> void: humain.visiere = 1.0})
	joue(plans)

func joue(plans: Array) -> void:
	if (Etat.essai and not force) or plans.is_empty() or not Etat.r.get("cinema", true):
		finie.emit()
		return
	if en_cours:
		_plans.append_array(plans)
		return
	_plans = plans
	_i = -1
	en_cours = true
	var p := jeu.partie
	_fige_avant = p.drone.fige
	p.drone.fige = true
	p.drone.invincible = 9999.0
	p.recit.set_physics_process(false)
	p.oeil = cam
	jeu.hud.visible = false
	jeu.commandes.actif = false
	_couche.visible = true
	cam.make_current()
	_suivant()

func _suivant() -> void:
	if _i >= 0 and _plans[_i].has("fin"):
		_plans[_i].fin.call()
	_i += 1
	_t = 0.0
	if _i >= _plans.size():
		_arrete()
		return
	var pl: Dictionary = _plans[_i]
	if pl.has("debut"):
		pl.debut.call()
	_sur.text = pl.get("sur", "")
	_nom.text = pl.get("nom", "")
	_mot.text = pl.get("mot", "")
	_cadre(0.0)

func _arrete() -> void:
	en_cours = false
	var p := jeu.partie
	p.oeil = null
	p.drone.fige = _fige_avant
	p.drone.invincible = 2.0
	p.recit.set_physics_process(true)
	_couche.visible = false
	_ouv = 0.0
	humain.visiere = 1.0
	if not jeu.au_titre:
		jeu.hud.visible = true
		jeu.commandes.actif = true
		p.drone.cam.make_current()
	finie.emit()

func passe() -> void:
	if en_cours:
		for k in range(_i, _plans.size()):
			if _plans[k].has("fin"):
				_plans[k].fin.call()
		_plans.clear()
		_i = 0
		_arrete()

func _cadre(u: float) -> void:
	var pl: Dictionary = _plans[_i]
	var s := u * u * (3.0 - 2.0 * u)
	cam.global_position = (pl.p0 as Vector3).lerp(pl.p1, s)
	var sol := Relief.hauteur(cam.global_position.x, cam.global_position.z)
	cam.global_position.y = maxf(cam.global_position.y, sol + 0.35)
	cam.look_at((pl.c0 as Vector3).lerp(pl.c1, s))
	cam.fov = pl.get("fov", 50.0)

func _process(dt: float) -> void:
	humain.regarde = jeu.partie.drone.global_position if jeu.partie.lancee else Vector3.INF
	if not en_cours:
		return
	if jeu.au_titre or not jeu.partie.lancee:
		passe()
		return
	var pl: Dictionary = _plans[_i]
	_t += dt
	if pl.has("visiere"):
		humain.visiere = move_toward(humain.visiere, pl.visiere, dt / 1.6) if _t > 1.2 else humain.visiere
	_cadre(clampf(_t / pl.d, 0.0, 1.0))
	# bandes noires et légende
	_ouv = minf(1.0, _ouv + dt * 1.6)
	var v := _couche.get_viewport().get_visible_rect().size
	var h := v.y * 0.115 * _ouv
	_bandes[0].position = Vector2.ZERO; _bandes[0].size = Vector2(v.x, h)
	_bandes[1].position = Vector2(0, v.y - h); _bandes[1].size = Vector2(v.x, h + 2.0)
	var a := clampf(minf(_t / 0.7, (pl.d - _t) / 0.6), 0.0, 1.0)
	var y := v.y - h - 150.0
	_sur.position = Vector2(90, y); _sur.modulate.a = a
	_nom.position = Vector2(88, y + 30.0); _nom.modulate.a = a
	_mot.position = Vector2(90, y + (104.0 if _nom.text != "" else 40.0)); _mot.modulate.a = a
	_passe.position = Vector2(v.x - 230.0, v.y - h * 0.5 - 14.0); _passe.modulate.a = 0.7 * _ouv
	if _t >= pl.d:
		_suivant()

func _unhandled_input(e: InputEvent) -> void:
	if en_cours and (e.is_action_pressed("ui_accept") or e.is_action_pressed("ui_cancel") or (e is InputEventJoypadButton and e.pressed and e.button_index in [JOY_BUTTON_A, JOY_BUTTON_B])):
		get_viewport().set_input_as_handled()
		passe()
