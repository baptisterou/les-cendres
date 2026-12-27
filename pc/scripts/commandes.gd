class_name Commandes
extends Node
## Clavier, souris et manette. Les touches sont repérées par leur place : WASD et ZQSD marchent sans réglage.

const ACTIONS := {
	"avance": [KEY_W], "recule": [KEY_S], "gauche": [KEY_A], "droite": [KEY_D],
	"monte": [KEY_SPACE], "descend": [KEY_CTRL, KEY_C], "turbo": [KEY_SHIFT], "glisse": [KEY_ALT],
	"agit": [KEY_E], "vue": [KEY_V], "phare": [KEY_F], "carte": [KEY_M, KEY_TAB], "pause": [KEY_ESCAPE], "retour": [KEY_R], "radio": [KEY_T],
	"figure": [KEY_Q], "flip_avant": [KEY_UP], "flip_arriere": [KEY_DOWN], "flip_gauche": [KEY_LEFT], "flip_droite": [KEY_RIGHT],
	"objet": [KEY_X], "objet_suivant": [KEY_G], "photo": [KEY_P], "heure": [KEY_H], "meteo": [KEY_J], "ath": [KEY_F1], "plein": [KEY_F11],
}
const MANETTE := {
	"monte": JOY_BUTTON_A, "descend": JOY_BUTTON_B, "agit": JOY_BUTTON_X, "vue": JOY_BUTTON_Y, "carte": JOY_BUTTON_BACK, "pause": JOY_BUTTON_START,
	"flip_avant": JOY_BUTTON_DPAD_UP, "flip_arriere": JOY_BUTTON_DPAD_DOWN, "flip_gauche": JOY_BUTTON_DPAD_LEFT, "flip_droite": JOY_BUTTON_DPAD_RIGHT,
	"tire": JOY_BUTTON_RIGHT_SHOULDER, "objet": JOY_BUTTON_LEFT_SHOULDER, "phare": JOY_BUTTON_RIGHT_STICK, "glisse": JOY_BUTTON_LEFT_STICK,
}

## Joystick d'avion : la gâchette tire, le bouton du pouce donne le turbo, le chapeau fait les figures.
const JOYSTICK := {
	"tire": 0, "turbo": 1, "agit": 2, "vue": 3, "figure": 4, "objet": 5, "carte": 6, "pause": 7, "phare": 8, "retour": 9,
	"flip_avant": JOY_BUTTON_DPAD_UP, "flip_arriere": JOY_BUTTON_DPAD_DOWN, "flip_gauche": JOY_BUTTON_DPAD_LEFT, "flip_droite": JOY_BUTTON_DPAD_RIGHT,
}
var appareil_n := 0              # le dernier périphérique de jeu qui a bougé
var drone: Drone
var souris := Vector2.ZERO
var manette := false             # dernier appareil utilisé : change les indications à l'écran
var actif := false
var _vue := Vector2.ZERO
signal appareil(manette: bool)

static func installe() -> void:
	for a in ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.2)
		for k in ACTIONS[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(a, e)
	if not InputMap.has_action("tire"):
		InputMap.add_action("tire")
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("tire", m)
	var m2 := InputEventMouseButton.new()
	m2.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("glisse", m2)
	if not InputMap.has_action("retour"):
		InputMap.add_action("retour")
	branche_appareil()

## Boutons de la manette, ou du joystick d'avion quand il est choisi dans les réglages.
static func branche_appareil() -> void:
	for a in InputMap.get_actions():
		if ACTIONS.has(a) or a == "tire":
			for e in InputMap.action_get_events(a):
				if e is InputEventJoypadButton or e is InputEventJoypadMotion:
					InputMap.action_erase_event(a, e)
	var plan: Dictionary = JOYSTICK if Etat.r.get("joystick", false) else MANETTE
	for a in plan:
		if not InputMap.has_action(a):
			continue
		var e := InputEventJoypadButton.new()
		e.button_index = plan[a]
		e.device = -1
		InputMap.action_add_event(a, e)
	if Etat.r.get("joystick", false):
		return
	for x in [["turbo", JOY_AXIS_TRIGGER_RIGHT, 1.0], ["glisse", JOY_AXIS_TRIGGER_LEFT, 1.0]]:
		var e := InputEventJoypadMotion.new()
		e.axis = x[1]
		e.axis_value = x[2]
		e.device = -1
		InputMap.action_add_event(x[0], e)

func _input(e: InputEvent) -> void:
	var m := manette
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			souris += e.relative
			if e.relative.length() > 2.0:
				m = false
	elif e is InputEventKey or e is InputEventMouseButton:
		m = false
	elif e is InputEventJoypadButton or (e is InputEventJoypadMotion and absf(e.axis_value) > 0.4):
		m = true
		appareil_n = e.device
	if m != manette:
		manette = m
		appareil.emit(m)

func _axe(a: int) -> float:
	var v := Input.get_joy_axis(appareil_n, a as JoyAxis)
	return signf(v) * maxf(0.0, absf(v) - 0.12) / 0.88

## La valeur brute d'un axe, pour l'écran de réglage du joystick.
func axe_brut(a: int) -> float:
	return Input.get_joy_axis(appareil_n, a as JoyAxis)

func _physics_process(dt: float) -> void:
	if drone == null or not actif:
		souris = Vector2.ZERO
		return
	var va := Vector2(Input.get_axis("gauche", "droite"), Input.get_axis("recule", "avance"))
	var r := Etat.r
	var joy: bool = r.joystick
	var gaz := 0.0
	var lacet := 0.0
	if joy:                                               # manche : avancer et glisser ; torsion ou palonnier : tourner ; manette des gaz : monter
		va += Vector2(_axe(r.j_roulis), _axe(r.j_tangage) * (1.0 if r.j_inv_tangage else -1.0))
		lacet = _axe(r.j_lacet) * (-1.0 if r.j_inv_lacet else 1.0)
		gaz = _axe(r.j_gaz) * (1.0 if r.j_inv_gaz else -1.0)
	else:
		va += Vector2(_axe(JOY_AXIS_LEFT_X), -_axe(JOY_AXIS_LEFT_Y))
	drone.cmd_va = va.limit_length(1.0)
	drone.cmd_monte = clampf(Input.get_axis("descend", "monte") + gaz, -1.0, 1.0)
	# la souris donne une vitesse de rotation : lissée sur quelques images, jamais bridée brutalement
	var s: float = Etat.r.souris
	var px := souris / maxf(dt, 0.001)
	souris = Vector2.ZERO
	var t: float = drone.spec.tour
	var v := Vector2(px.x * 0.0022 * s / t, -px.y * 0.0022 * s / (t * 0.72))
	_vue = _vue.lerp(v, 1.0 - exp(-38.0 * dt))
	var j := Vector2(lacet, 0.0) if joy else Vector2(_axe(JOY_AXIS_RIGHT_X), -_axe(JOY_AXIS_RIGHT_Y))
	j = Vector2(signf(j.x) * pow(absf(j.x), 1.6), signf(j.y) * pow(absf(j.y), 1.6))
	drone.cmd_vue = _vue.limit_length(3.2) + j
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not manette:
		drone.cmd_vue = j
	drone.cmd_turbo = Input.is_action_pressed("turbo")
	drone.cmd_glisse = Input.is_action_pressed("glisse")
	if Input.is_action_just_pressed("figure"):          # la figure part du côté où l'on va
		drone.lance_figure(drone.cmd_va if drone.cmd_va.length() > 0.3 else Vector2(0, 1))
	for f in [["flip_avant", Vector2(0, 1)], ["flip_arriere", Vector2(0, -1)], ["flip_gauche", Vector2(-1, 0)], ["flip_droite", Vector2(1, 0)]]:
		if Input.is_action_just_pressed(f[0]):
			drone.lance_figure(f[1])

## Nom de la touche, tel qu'écrit sur le clavier du joueur.
func touche(a: String) -> String:
	if manette and Etat.r.joystick:
		if JOYSTICK.has(a):
			return "GÂCHETTE" if a == "tire" else "CHAPEAU" if a.begins_with("flip") else "BOUTON %d" % (int(JOYSTICK[a]) + 1)
		if a == "monte" or a == "descend":
			return "GAZ"
	elif manette:
		match a:
			"agit": return "X"
			"monte": return "A"
			"descend": return "B"
			"turbo": return "RT"
			"glisse": return "LT"
			"vue": return "Y"
			"tire": return "RB"
			"objet": return "LB"
			"carte": return "SELECT"
			"pause": return "START"
			"flip_avant", "figure": return "CROIX"
			"phare": return "R3"
	if a == "tire":
		return "CLIC"
	if a == "glisse":
		return "CLIC DROIT"
	var k: int = ACTIONS[a][0]
	var n := DisplayServer.keyboard_get_label_from_physical(k) if DisplayServer.get_name() != "headless" else k
	match n:
		KEY_SPACE: return "ESPACE"
		KEY_SHIFT: return "MAJ"
		KEY_CTRL: return "CTRL"
		KEY_ESCAPE: return "ÉCHAP"
		KEY_TAB: return "TAB"
	return OS.get_keycode_string(n if n != 0 else k).to_upper()
