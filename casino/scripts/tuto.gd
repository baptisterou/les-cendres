class_name Tuto
extends Control
## Basile montre les premiers gestes, puis intervient une seule fois par nouveauté.

const CONSEILS := {
	"panne": "Une machine est en panne. Touche-la pour la réparer. Dès le chapitre 2, un technicien s'en chargera seul.",
	"salete": "Ça se salit. Un agent d'entretien passera derrière les clients : Équipe, puis Recruter.",
	"tricheur": "Un œil rouge ! Touche ce client et regarde ses gains. S'il gagne beaucoup trop, expulse-le. Attention, il peut être innocent.",
	"flambeur": "Un flambeur ! Ses mises sont énormes, dans les deux sens. Garde de l'argent d'avance.",
	"vol": "On nous a volés cette nuit. Au-delà de ce que le coffre protège, l'argent est à la merci des mains agiles.",
}
var jeu: Jeu
var etape := -1
var _vus := {}
var _carte: PanelContainer
var _texte: Label
var _ok: Button
var _cible := Rect2()
var _t := 0.0
var _conseils: Array = []
var _conseil := ""
var _attente := 0.0


# [texte, condition de réussite, repère à montrer]
func _etapes() -> Array:
	var p := jeu.p
	var ui := jeu.ui
	var nb := func(id): return p.compte(func(i): return i == id)
	var pose := func(id, onglet):
		## où pointer pour construire cet objet
		if jeu.mode == "pose":
			return ui.cartes.get("poser") if jeu.pose.id == id else ui.cartes.get("fermer")
		if ui._feuille_nom == "construire":
			return ui.cartes.get(id) if ui._onglet.get("construire", 0) == onglet else null
		return ui.boutons_nav.construire
	return [
		["Commençons par une machine à sous. Touche Construire, puis la Machine Cerise.", func(): return jeu.mode == "pose" and jeu.pose.id == "sous1" or nb.call("sous1") > 0, func(): return pose.call("sous1", 0)],
		["Fais glisser la machine où tu veux. Tourner la fait pivoter. Puis touche Poser.", func(): return nb.call("sous1") > 0, func(): return pose.call("sous1", 0)],
		["Parfait. Pose encore deux machines, côte à côte si tu veux.", func(): return nb.call("sous1") >= 3, func(): return pose.call("sous1", 0)],
		["Maintenant une Caisse près de l'entrée, dans l'onglet Services. Sans jetons, personne ne joue.", func(): return nb.call("caisse") > 0, func(): return pose.call("caisse", 1)],
		["Un Bar : un client qui a soif s'en va.", func(): return nb.call("bar") > 0, func(): return pose.call("bar", 1)],
		["Et des Toilettes. On n'en parle pas, mais on les cherche.", func(): return nb.call("wc") > 0, func(): return pose.call("wc", 1)],
		["Le bar a besoin d'un serveur. Touche Équipe, puis Recruter.", func(): return p.nb("serveur") > 0, func():
			if ui._feuille_nom == "personnel":
				return ui.cartes.get("r_serveur")
			return ui.boutons_nav.personnel if jeu.mode == "" else ui.cartes.get("fermer")],
		["Tout est prêt. Ouvre les portes !", func(): return p.ouvert, func(): return ui.b_ouvrir if ui.b_ouvrir.visible else ui.cartes.get("fermer")],
		["Glisse un doigt pour te déplacer, pince pour zoomer. Et touche un client : tu liras ses pensées.", func(): return _vus.has("client"), func(): return null],
		["Touche maintenant une machine. Tu peux y régler les mises, la générosité, et l'améliorer.", func(): return _vus.has("objet"), func(): return null],
		["En haut, ta mission. Touche-la pour voir tout le chapitre et les trois défis de la nuit.", func(): return ui._m_detail.visible, func(): return ui._mission],
		["Tu sais l'essentiel. Le bouton x1 accélère la nuit. Tout est aussi expliqué dans le Carnet.", Callable(), func(): return ui._b_vit],
	]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_carte = jeu.ui.bandeau(Color("fff1d6"), 26, 16)
	_carte.visible = false
	var h := jeu.ui.rang(14)
	_carte.add_child(h)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", jeu.ui._boite(Color("54397f"), 22, Color(0, 0, 0, 0), 2))
	cadre.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cadre.add_child(jeu.ui.image(load("res://assets/portraits/basile.png"), 96))
	h.add_child(cadre)
	var v := jeu.ui.pile(8)
	h.add_child(v)
	_texte = jeu.ui.texte("", 26, Color("3a2450"), false, true)
	v.add_child(_texte)
	_ok = jeu.ui.bouton("Compris", func(): _compris(), "", Ui.OR, 25)
	_ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	_ok.custom_minimum_size = Vector2(170, 60)
	v.add_child(_ok)
	jeu.ui.haut.add_child(_carte)
	jeu.ui.haut.move_child(_carte, 2)


func vu(n: String) -> void:
	_vus[n] = true


func commencer() -> void:
	etape = int(jeu.reglages.tuto)
	jeu.ui.a_jour.call_deferred()
	_attente = 0.4
	if etape >= _etapes().size():
		etape = -1


func oublier() -> void:
	_conseils.clear()
	_conseil = ""
	etape = -1
	for a in jeu.ui._avis.get_children():
		a.queue_free()


func declic(n: String) -> void:
	if CONSEILS.has(n):
		_conseils.append(n)


func _compris() -> void:
	if _conseil != "":
		_conseil = ""
	elif etape >= 0:
		_suivante()


func _suivante() -> void:
	etape += 1
	_attente = 0.5
	if etape >= _etapes().size():
		etape = -1
		jeu.reglages.tuto = 99
	else:
		jeu.reglages.tuto = etape
	jeu.ui.a_jour()
	jeu.sauver()


func _process(dt: float) -> void:
	_t += dt
	_attente -= dt
	_cible = Rect2()
	var t := ""
	var bouton := false
	if jeu.ui.modale == null and _attente <= 0.0:
		if etape >= 0:
			var l := _etapes()
			var e: Array = l[etape]
			# après une reprise, l'étape « pendant la nuit » attend que la salle soit ouverte
			var nocturne := etape >= 8
			if e[1].is_valid() and e[1].call():
				jeu.son.jouer("repare")
				_suivante()
			elif not nocturne or jeu.p.ouvert:
				t = e[0]
				bouton = not e[1].is_valid()
				var c = e[2].call()
				if c is Control and is_instance_valid(c) and c.is_visible_in_tree():
					_cible = c.get_global_rect()
		if t == "" and _conseil == "" and not _conseils.is_empty():
			_conseil = _conseils.pop_front()
			jeu.son.jouer("carte")
		if t == "" and _conseil != "" and not jeu.ui._feuille_nom in ["construire", "personnel", "gestion", "carnet"]:
			t = CONSEILS[_conseil]
			bouton = true
	_carte.visible = t != ""
	_texte.text = t
	_ok.visible = bouton
	queue_redraw()


func _draw() -> void:
	if _cible.size.x <= 0.0:
		return
	var o := 4.0 + 5.0 * (0.5 + 0.5 * sin(_t * 5.0))
	var s := StyleBoxFlat.new()
	s.draw_center = false
	s.border_color = Color("ffe27a")
	s.set_border_width_all(6)
	s.set_corner_radius_all(26)
	draw_style_box(s, _cible.grow(o))
	# une flèche qui rebondit
	var bas := _cible.position.y < 260.0
	var p := Vector2(_cible.get_center().x, _cible.end.y + 22 + o * 2.0 if bas else _cible.position.y - 22 - o * 2.0)
	var d := -1.0 if bas else 1.0
	for q in [[1.25, Color("3a1244")], [1.0, Color("ffe27a")]]:
		var k: float = q[0]
		draw_colored_polygon(PackedVector2Array([p + Vector2(0, 10 * d * k), p + Vector2(-30 * k, -26 * d * k), p + Vector2(-11 * k, -26 * d * k), p + Vector2(-11 * k, -58 * d * k), p + Vector2(11 * k, -58 * d * k), p + Vector2(11 * k, -26 * d * k), p + Vector2(30 * k, -26 * d * k)]), q[1])
