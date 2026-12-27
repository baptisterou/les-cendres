class_name Ecrans
extends Control
## Titre, pause, carte, atelier, arène, réglages, choix, générique. Clavier, souris et manette partout.

var jeu: Jeu
var page := ""
var _pile: Array[String] = []
var _boite: Control
var _fond: ColorRect
var _premier: Control
var _carte_d := {}
var _apercu: SubViewport
var _apercu_d: ModeleDrone
var _onglet := "drones"
var _prompt := ""

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_fond = ColorRect.new()
	_fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_fond.mouse_filter = MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	var s := Shader.new()
	s.code = "shader_type canvas_item; uniform float gauche = 0.0; uniform float force = 0.6; void fragment() { float a = mix(force, force * smoothstep(0.75, 0.0, UV.x) * 1.35, gauche); COLOR = vec4(0.012, 0.018, 0.026, min(a, 0.93)); }"
	m.shader = s
	_fond.material = m
	add_child(_fond)
	_fond.visible = false

func ouvert() -> bool:
	return page != ""

func ouvre(p: String, garde := true) -> void:
	if page != "" and garde and page != p:
		_pile.append(page)
	_montre(p)

func retour() -> void:
	if page in ["choix", "resultat", "generique"]:
		return
	jeu.sons.joue("page", 0.5)
	if _pile.is_empty():
		if page != "titre":
			ferme()
		return
	_montre(_pile.pop_back())

func ferme() -> void:
	_pile.clear()
	_vide()
	page = ""
	_fond.visible = false
	jeu.ferme_ecran()

func _vide() -> void:
	if _boite:
		_boite.queue_free()
		_boite = null
	_premier = null
	_apercu = null
	_apercu_d = null

func _montre(p: String) -> void:
	_vide()
	page = p
	_boite = Control.new()
	_boite.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_boite)
	_boite.modulate.a = 0.0
	create_tween().tween_property(_boite, "modulate:a", 1.0, 0.18)
	_fond.visible = true
	_fond.material.set_shader_parameter("gauche", 1.0 if p in ["titre", "pause", "arene"] else 0.0)
	_fond.material.set_shader_parameter("force", 0.72 if p in ["titre", "pause", "arene"] else 0.0 if p in ["choix"] else 0.86)
	call("_page_" + p)
	if _premier:
		_premier.grab_focus.call_deferred()

# ------------------------------------------------------------ briques
func _bouton(t: String, f: Callable, taille := 38, parent: Node = null, c := Style.BLANC) -> Button:
	var b := Button.new()
	b.text = t
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_font_override("font", Style.demi)
	b.add_theme_font_size_override("font_size", taille)
	var v := StyleBoxEmpty.new()
	v.content_margin_left = 22; v.content_margin_top = taille * 0.16; v.content_margin_bottom = taille * 0.16
	var h := StyleBoxFlat.new()
	h.bg_color = Color(1, 1, 1, 0.0)
	h.border_color = Style.ORANGE
	h.border_width_left = 4
	h.content_margin_left = 22; h.content_margin_top = taille * 0.16; h.content_margin_bottom = taille * 0.16; h.content_margin_right = 14
	for k in ["normal", "disabled"]:
		b.add_theme_stylebox_override(k, v)
	for k in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(k, h)
	b.add_theme_color_override("font_color", c)
	for k in ["font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Style.ORANGE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.30))
	b.mouse_entered.connect(func() -> void:
		if not b.disabled: b.grab_focus())
	b.focus_entered.connect(func() -> void: jeu.sons.joue("clic", 0.18, 0.8))
	b.pressed.connect(func() -> void: jeu.sons.joue("clic", 0.6); f.call())
	(parent if parent else _boite).add_child(b)
	if _premier == null and not b.disabled:
		_premier = b
	return b

func _texte(t: String, p: Vector2, taille: int, c := Style.BLANC, f: Font = null, l := 0.0) -> Label:
	var x := Style.texte(t, taille, c, f)
	x.position = p
	if l > 0.0:
		x.size.x = l
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boite.add_child(x)
	return x

func _colonne(p: Vector2, l := 520.0, ecart := 4) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.position = p - Vector2(22, 0)
	v.custom_minimum_size.x = l
	v.add_theme_constant_override("separation", ecart)
	_boite.add_child(v)
	return v

func _pied(t: String) -> void:
	_texte(t, Vector2(120, size.y - 74), 22, Style.GRIS, Style.fin)

func _entete(t: String, s := "") -> void:
	_texte(t, Vector2(120, 78), 64, Style.BLANC, Style.gras)
	if s != "":
		_texte(s, Vector2(122, 152), 26, Style.ORANGE, Style.fin)

# ------------------------------------------------------------ titre et pause
func _page_titre() -> void:
	_texte("ANGLE MORT", Vector2(116, 150), 132, Style.BLANC, Style.gras)
	_texte("La Baie", Vector2(122, 288), 62, Style.ORANGE, Style.main_)
	var v := _colonne(Vector2(120, 430))
	if Etat.existe(0):
		var x := Etat.lis(0)
		var i := mini(int(x.chapitre), Histoire.nb() - 1)
		_bouton("Continuer", func() -> void: jeu.joue(0, false), 46, v)
		var l := Style.texte("%s, la baie revit à %d %%" % [Histoire.L[i].nom, int(75.0 * x.relais.size() / 15.0 + 25.0 * float(x.chapitre) / Histoire.nb())], 24, Style.GRIS, Style.fin)
		v.add_child(l)
		_bouton("Nouvelle histoire", func() -> void: ouvre("ecrase"), 38, v)
	else:
		_bouton("Commencer l'histoire", func() -> void: jeu.joue(0, true), 46, v)
	_bouton("Balade", func() -> void: jeu.joue(1, not Etat.existe(1)), 38, v)
	_bouton("Arène", func() -> void: ouvre("arene"), 38, v)
	_bouton("Réglages", func() -> void: ouvre("reglages"), 38, v)
	_bouton("Quitter", func() -> void: jeu.get_tree().quit(), 38, v)
	_texte("Un jeu Shotz Games", Vector2(120, size.y - 74), 24, Style.GRIS, Style.demi)
	_texte("Corrèze : données cartographiques © les contributeurs d'OpenStreetMap, via Overture Maps", Vector2(120, size.y - 40), 15, Color(Style.GRIS, 0.6), Style.fin)

func _page_ecrase() -> void:
	_entete("Nouvelle histoire", "La partie en cours sera remplacée.")
	var v := _colonne(Vector2(120, 260))
	_bouton("Garder ma partie", retour, 42, v)
	_bouton("Tout recommencer", func() -> void: jeu.joue(0, true), 38, v, Style.ROUGE)

func _page_pause() -> void:
	_entete("Pause", Baie.nom_lieu(jeu.partie.drone.global_position))
	var v := _colonne(Vector2(120, 230))
	_bouton("Reprendre", ferme, 46, v)
	if jeu.partie.arene.ouverte:
		_bouton("Quitter l'arène", func() -> void: jeu.quitte_arene(), 38, v)
	elif jeu.partie.courses.en_cours >= 0:
		_bouton("Recommencer la course", func() -> void: jeu.partie.courses.commence(jeu.partie.courses.en_cours); ferme(), 38, v)
		_bouton("Abandonner la course", func() -> void: jeu.partie.courses.arrete(); ferme(), 38, v)
	else:
		_bouton("Carte", func() -> void: ouvre("carte"), 38, v)
		_bouton("Carnet", func() -> void: ouvre("carnet"), 38, v)
		if Etat.d.balade:
			_bouton("Heure et temps", func() -> void: ouvre("temps"), 38, v)
	_bouton("Commandes", func() -> void: ouvre("commandes"), 38, v)
	_bouton("Réglages", func() -> void: ouvre("reglages"), 38, v)
	_bouton("Retour au titre", func() -> void: jeu.titre(), 38, v)

func _page_commandes() -> void:
	_entete("Commandes")
	var c := jeu.commandes
	var l := [
		["Voler", "Stick gauche" if c.manette else "%s %s %s %s" % [c.touche("avance"), c.touche("gauche"), c.touche("recule"), c.touche("droite")]], ["Regarder", "Stick droit" if c.manette else "Souris"],
		["Monter, descendre", "%s, %s" % [c.touche("monte"), c.touche("descend")]], ["Turbo", c.touche("turbo")], ["Glisser", c.touche("glisse")],
		["Figures", "Croix" if c.manette else "Flèches, ou %s dans le sens du vol" % c.touche("figure")], ["Looping", "Regarder vers le haut sans lâcher"], ["Tirer", c.touche("tire")], ["Objet, objet suivant", c.touche("objet") + ("" if c.manette else ", " + c.touche("objet_suivant"))],
		["Agir", c.touche("agit")], ["Vue", c.touche("vue")], ["Phare", c.touche("phare")], ["Carte", c.touche("carte")]]
	if not c.manette:
		l += [["Radio d'Odette", c.touche("radio")], ["Photo", c.touche("photo")], ["Heure, météo (balade)", "%s, %s" % [c.touche("heure"), c.touche("meteo")]], ["Masquer l'affichage", "F1"]]
	for i in l.size():
		var x := 120 + (i / 9) * 780
		_texte(l[i][0], Vector2(x, 210 + (i % 9) * 62), 30, Style.GRIS, Style.fin)
		_texte(l[i][1], Vector2(x + 300, 210 + (i % 9) * 62), 30, Style.BLANC, Style.demi)
	var v := _colonne(Vector2(120, 210 + 9 * 62 + 30))
	_bouton("Retour", retour, 38, v)

# ------------------------------------------------------------ réglages
func _page_reglages() -> void:
	_entete("Réglages")
	var g := _colonne(Vector2(120, 200), 760, 2)
	var d := _colonne(Vector2(1000, 200), 760, 2)
	_choix(g, "Image", "qualite", ["Légère", "Équilibrée", "Belle", "Extrême"], func() -> void: Etat.r.choisie = true; jeu.applique_qualite())
	_choix(g, "Netteté", "echelle", [0.6, 0.75, 0.9, 1.0], func() -> void: jeu.applique_qualite(), ["60 %", "75 %", "90 %", "100 %"])
	_choix(g, "Écran", "fenetre", [false, true], func() -> void: jeu.applique_ecran(), ["Plein écran", "Fenêtre"])
	_choix(g, "Synchro verticale", "vsync", [true, false], func() -> void: jeu.applique_ecran(), ["Oui", "Non"])
	_choix(g, "Images par seconde", "images", [false, true], Callable(), ["Masquées", "Affichées"])
	_choix(g, "Champ de vision", "champ", [70.0, 77.0, 84.0, 92.0, 100.0], func() -> void: jeu.partie.regle_drone(), ["70", "77", "84", "92", "100"])
	_choix(g, "Secousses et roulis", "roulis", [0.0, 0.6], func() -> void: jeu.partie.regle_drone(), ["Non", "Oui"])
	_choix(g, "Sous-titres", "sous_titres", [true, false], Callable(), ["Oui", "Non"])
	_choix(d, "Vue", "poursuite", [true, false], func() -> void: jeu.partie.regle_drone(), ["Derrière le drone", "Embarquée"])
	_choix(d, "Souris", "souris", [0.4, 0.6, 0.8, 1.0, 1.3, 1.6, 2.0], Callable(), ["40 %", "60 %", "80 %", "100 %", "130 %", "160 %", "200 %"])
	_choix(d, "Axe vertical", "inverse", [false, true], func() -> void: jeu.partie.regle_drone(), ["Normal", "Inversé"])
	_choix(d, "Pilotage", "acro", [false, true], func() -> void: jeu.partie.regle_drone(), ["Assisté", "Acro (manuel)"])
	_choix(d, "Vibrations", "vibre", [true, false], Callable(), ["Oui", "Non"])
	_choix(d, "Cinématiques", "cinema", [true, false], Callable(), ["Oui", "Non"])
	_choix(d, "Rendu film", "film", [true, false], func() -> void: jeu.applique_qualite(), ["Oui", "Non"])
	_choix(d, "Reflets sur l'eau", "reflets", [true, false], func() -> void: jeu.applique_qualite(), ["Oui", "Non"])
	var vol := [0.0, 0.2, 0.4, 0.6, 0.8, 0.9, 1.0]
	var vn := ["0", "20", "40", "60", "80", "90", "100"]
	_choix(d, "Musique", "musique", vol, func() -> void: jeu.sons.volumes(), vn)
	_choix(d, "Sons", "sons", vol, func() -> void: jeu.sons.volumes(), vn)
	_choix(d, "Voix", "voix", vol, func() -> void: jeu.sons.volumes(), vn)
	var v := _colonne(Vector2(120, size.y - 230))
	_bouton("Joystick d'avion", func() -> void: ouvre("joystick"), 40, v)
	_bouton("Retour", retour, 40, v)
	_pied("Gauche et droite pour changer, ou clique sur la valeur")

## Un joystick d'avion range ses axes à sa façon : on choisit ici lequel fait quoi, en les regardant bouger.
func _page_joystick() -> void:
	_entete("Joystick d'avion")
	var g := _colonne(Vector2(120, 200), 760, 2)
	var axes := [0, 1, 2, 3, 4, 5, 6, 7]
	var na := ["Axe 1", "Axe 2", "Axe 3", "Axe 4", "Axe 5", "Axe 6", "Axe 7", "Axe 8"]
	_choix(g, "Piloter avec", "joystick", [false, true], func() -> void: Commandes.branche_appareil(), ["Clavier ou manette", "Joystick d'avion"])
	_choix(g, "Manche gauche-droite : glisser", "j_roulis", axes, Callable(), na)
	_choix(g, "Manche avant-arrière : avancer", "j_tangage", axes, Callable(), na)
	_choix(g, "Sens avant-arrière", "j_inv_tangage", [false, true], Callable(), ["Normal", "Inversé"])
	_choix(g, "Torsion ou palonnier : tourner", "j_lacet", axes, Callable(), na)
	_choix(g, "Sens de rotation", "j_inv_lacet", [false, true], Callable(), ["Normal", "Inversé"])
	_choix(g, "Manette des gaz : monter", "j_gaz", axes, Callable(), na)
	_choix(g, "Sens des gaz", "j_inv_gaz", [false, true], Callable(), ["Normal", "Inversé"])
	_texte("Bouge ton joystick : la barre qui bouge te dit quel axe choisir.", Vector2(1000, 200), 26, Style.GRIS, Style.fin)
	var vu := Control.new()
	vu.position = Vector2(1000, 250)
	_boite.add_child(vu)
	vu.draw.connect(func() -> void:
		for k in 8:
			var x: float = jeu.commandes.axe_brut(k)
			var y := k * 46.0
			vu.draw_string(Style.demi, Vector2(0, y + 24), "Axe %d" % (k + 1), HORIZONTAL_ALIGNMENT_LEFT, 90, 24, Style.BLANC)
			vu.draw_rect(Rect2(100, y + 6, 400, 22), Color(1, 1, 1, 0.10))
			vu.draw_rect(Rect2(300, y + 6, x * 200.0, 22), Style.VERT)
			vu.draw_rect(Rect2(299, y + 2, 2, 30), Color(1, 1, 1, 0.5))
		vu.draw_string(Style.fin, Vector2(0, 8 * 46.0 + 40), "Gâchette : tirer    Bouton 2 : turbo    Bouton 3 : agir    Chapeau : figures", HORIZONTAL_ALIGNMENT_LEFT, 800, 24, Style.GRIS)
		vu.draw_string(Style.fin, Vector2(0, 8 * 46.0 + 74), "Manette des gaz au milieu : le drone garde son altitude.", HORIZONTAL_ALIGNMENT_LEFT, 800, 24, Style.GRIS))
	var tic := Timer.new()
	tic.wait_time = 0.05
	tic.autostart = true
	tic.process_mode = Node.PROCESS_MODE_ALWAYS
	tic.timeout.connect(vu.queue_redraw)
	vu.add_child(tic)
	var v := _colonne(Vector2(120, size.y - 170))
	_bouton("Retour", retour, 40, v)
	_pied("Gauche et droite pour changer, ou clique sur la valeur")

func _choix(p: Node, nom: String, cle: String, vals: Array, f: Callable, noms := []) -> void:
	if noms.is_empty():
		noms = vals
		vals = range(vals.size())
	var i := 0
	var m := 1e9
	for k in vals.size():
		var e := 0.0 if typeof(vals[k]) == TYPE_BOOL and vals[k] == Etat.r[cle] else (absf(float(vals[k]) - float(Etat.r[cle])) if typeof(vals[k]) != TYPE_BOOL else 1.0)
		if e < m:
			m = e
			i = k
	var etat := [i]
	var b := _bouton("", Callable(self, "_rien"), 32, p)
	var dessine := func() -> void:
		b.text = nom
	var l := Style.texte("", 32, Style.BLANC, Style.demi)
	l.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(l)
	b.custom_minimum_size = Vector2(700, 58)
	dessine.call()
	l.text = "‹  %s  ›" % noms[i]
	var va := func(dir: int) -> void:
		etat[0] = posmod(etat[0] + dir, vals.size())
		l.text = "‹  %s  ›" % noms[etat[0]]
		Etat.r[cle] = vals[etat[0]]
		Etat.garde_reglages()
		if f.is_valid():
			f.call()
	b.pressed.connect(func() -> void: va.call(1))
	b.gui_input.connect(func(e: InputEvent) -> void:
		if e.is_action_pressed("ui_left"):
			va.call(-1); b.accept_event()
		elif e.is_action_pressed("ui_right"):
			va.call(1); b.accept_event()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			va.call(-1); b.accept_event())

func _mot(v: Control, l: Label) -> void:       # une ligne d'explication, alignée sur les boutons
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 22)
	m.add_child(l)
	v.add_child(m)
func _rien() -> void:
	pass

# ------------------------------------------------------------ la carte
func _page_carte() -> void:
	var p := jeu.partie
	var cote := size.y
	var fond := Control.new()
	fond.clip_contents = true
	fond.position = Vector2(560, 0)
	fond.size = Vector2(size.x - 560, size.y)
	_boite.add_child(fond)
	var nuit := ColorRect.new()
	nuit.color = Color(0.05, 0.08, 0.09)
	nuit.size = fond.size
	fond.add_child(nuit)
	var im := TextureRect.new()
	im.texture = load("res://assets/monde/carte.png")
	im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fond.add_child(im)
	# la carte est toujours orientée le nord en haut : les quatre points cardinaux sur ses bords
	for k in [["NORD", Vector2(0.5, 0.0), Vector2(-60, 18)], ["SUD", Vector2(0.5, 1.0), Vector2(-60, -58)], ["OUEST", Vector2(0.0, 0.5), Vector2(22, -20)], ["EST", Vector2(1.0, 0.5), Vector2(-142, -20)]]:
		var cardinal := Style.texte(k[0], 34, Style.ORANGE if k[0] == "NORD" else Style.BLANC, Style.gras)
		cardinal.size = Vector2(120, 40)
		cardinal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cardinal.position = fond.size * k[1] + k[2]
		cardinal.z_index = 5
		cardinal.add_theme_constant_override("outline_size", 8)
		cardinal.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
		fond.add_child(cardinal)
	var z := 1.35
	var d := p.drone.global_position
	_carte_d = {"im": im, "fond": fond, "z": z, "c": Vector2((d.x + 3072) / 6144.0, (d.z + 7488) / 10560.0), "tire": false, "pts": []}
	_texte("La baie", Vector2(80, 70), 60, Style.BLANC, Style.gras)
	_texte("Elle revit à %d %%" % int(p.part() * 100.0), Vector2(82, 142), 28, Style.ORANGE, Style.fin)
	var y := 210
	for l in [["Quartiers rallumés", "%d / 15" % Etat.d.relais.size()], ["Bornes ouvertes", "%d / %d" % [Etat.d.bornes.size(), Baie.BORNES.size()]], ["Terrains conquis", "%d / %d" % [Etat.d.zones.size(), Baie.ZONES.size()]], ["Voix retrouvées", "%d / 52" % Etat.d.echos.size()], ["Baleines peintes", "%d / 12" % Etat.d.baleines.size()], ["Peintures", "%d / %d" % [Etat.d.peaux.size(), Peaux.LISTE.size()]], ["Éclats", Hud.nombre(int(Etat.d.eclats))]]:
		_texte(l[0], Vector2(82, y), 26, Style.GRIS, Style.fin)
		var v := _texte(l[1], Vector2(340, y), 26, Style.BLANC, Style.demi)
		v.size.x = 130
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		y += 42
	var libre := p.argos.etoiles() == 0 and p.drone.vivant()
	_texte("Choisis une borne ouverte pour t'y rendre" if libre else "Sème Argos avant de voyager", Vector2(82, y + 24), 24, Style.VERT if libre else Style.ROUGE, Style.demi, 420)
	var co := _colonne(Vector2(80, size.y - 150))
	var re := _bouton("Fermer", retour, 38, co)
	_premier = re
	for q in p.mats:
		if p.mats[q].allume:
			_repere(p.mats[q].position, Style.ROUGE, 9, Baie.QUARTIERS[q].nom if Etat.a("quartiers", q) else "?", Callable())
	for i in p.courses.departs.size():
		_repere(p.courses.departs[i].global_position, Color(0.55, 0.75, 1.0), 6, Courses.L[i].nom, Callable())
	for id in Baie.ZONES:                          # terrains de vol : pleins une fois conquis
		if Etat.a("quartiers", "z_" + id):
			_repere(Baie.v2(Baie.ZONES[id].c), Terrains.OR if Etat.a("zones", id) else Color(0.62, 0.50, 0.30), 6, Baie.ZONES[id].nom, Callable())
	if Etat.a("relais", "stade"):
		_repere(p.arene.centre, Color(1.0, 0.45, 0.7), 10, "L'arène", Callable())
	for id in p.bornes:
		var o: bool = p.bornes[id].ouverte
		if o:
			_repere(p.bornes[id].position, Style.VERT, 9, Baie.BORNES[id].nom, (func() -> void: p.voyage(id); ferme()) if libre else Callable())
		elif Etat.a("quartiers", Baie.BORNES[id].q) or p.bornes[id].position.distance_to(d) < 700.0:
			_repere(p.bornes[id].position, Style.GRIS, 7, "Borne à ouvrir", Callable())
	if p.recit.marque != Vector3.INF and not Etat.d.balade:
		_repere(p.recit.marque, Style.ORANGE, 12, p.recit.mission().get("nom", "") if not p.recit.active else p.recit.texte, Callable())
	_repere(d, Color.WHITE, 10, "Toi", Callable())
	_place_carte()

func _repere(p: Vector3, c: Color, r: float, nom: String, f: Callable) -> void:
	var b := Button.new()
	b.flat = true
	b.size = Vector2.ONE * 40
	b.focus_mode = FOCUS_ALL if f.is_valid() else FOCUS_NONE
	for k in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(k, StyleBoxEmpty.new())
	_carte_d.fond.add_child(b)
	var survol := [false]
	b.draw.connect(func() -> void:
		var m := Vector2.ONE * 20
		var rr := r * (1.35 if survol[0] else 1.0)
		for o in [[rr + 3, Color(0, 0, 0, 0.55)], [rr, c]]:
			b.draw_colored_polygon(PackedVector2Array([m + Vector2(0, -o[0]), m + Vector2(o[0], 0), m + Vector2(0, o[0]), m + Vector2(-o[0], 0)]), o[1])
		if survol[0] or c == Style.ORANGE:
			b.draw_string_outline(Style.demi, Vector2(44, 28), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Color(0, 0, 0, 0.8))
			b.draw_string(Style.demi, Vector2(44, 28), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Style.BLANC))
	var m2 := func(x: bool) -> void:
		survol[0] = x
		b.z_index = 5 if x else 0
		b.queue_redraw()
	b.mouse_entered.connect(m2.bind(true)); b.mouse_exited.connect(m2.bind(false))
	b.focus_entered.connect(func() -> void:
		m2.call(true)
		if jeu.commandes.manette:
			_carte_d.c = Vector2((p.x + 3072) / 6144.0, (p.z + 7488) / 10560.0)
			_place_carte())
	b.focus_exited.connect(m2.bind(false))
	if f.is_valid():
		b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		b.pressed.connect(func() -> void: jeu.sons.joue("recharge", 0.6, 1.4); f.call())
	_carte_d.pts.append([b, p])

func _place_carte() -> void:
	var f: Control = _carte_d.fond
	var t := f.size.y * float(_carte_d.z)
	var im: TextureRect = _carte_d.im
	var tt := Vector2(t, t * 3520.0 / 2048.0)
	var bord := (f.size * 0.5 / tt).min(Vector2(0.5, 0.5))
	_carte_d.c = Vector2(_carte_d.c).clamp(bord, Vector2.ONE - bord)
	im.size = tt
	im.position = f.size * 0.5 - Vector2(_carte_d.c) * tt
	for x in _carte_d.pts:
		x[0].position = im.position + Vector2((x[1].x + 3072) / 6144.0, (x[1].z + 7488) / 10560.0) * tt - Vector2.ONE * 20

func _input(e: InputEvent) -> void:
	if page == "":
		return
	if e.is_action_pressed("ui_cancel") or e.is_action_pressed("pause") or (page == "carte" and e.is_action_pressed("carte")):
		get_viewport().set_input_as_handled()
		retour()
		return
	if page == "carte" and not _carte_d.is_empty():
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var f: Control = _carte_d.fond
			var u: Vector2 = (f.get_local_mouse_position() - f.size * 0.5) / (f.size.y * float(_carte_d.z) * Vector2(1.0, 3520.0 / 2048.0))
			var z2 := clampf(float(_carte_d.z) * (1.2 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.2), 1.0, 7.0)
			_carte_d.c = Vector2(_carte_d.c) + u - u * float(_carte_d.z) / z2
			_carte_d.z = z2
			_place_carte()
		elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_carte_d.tire = e.pressed and e.position.x > 560
		elif e is InputEventMouseMotion and _carte_d.tire:
			_carte_d.c = Vector2(_carte_d.c) - e.relative / (_carte_d.fond.size.y * float(_carte_d.z) * Vector2(1.0, 3520.0 / 2048.0))
			_place_carte()

# ------------------------------------------------------------ carnet
func _page_carnet() -> void:
	_entete("Carnet", "Cinquante-deux")
	var d := ScrollContainer.new()
	d.position = Vector2(120, 210)
	d.size = Vector2(760, size.y - 390)
	d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_boite.add_child(d)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.custom_minimum_size.x = 740
	d.add_child(v)
	var a := -1
	for i in Histoire.nb():
		var m: Dictionary = Histoire.L[i]
		if i > int(Etat.d.chapitre):
			break
		if m.acte != a:
			a = m.acte
			v.add_child(Style.texte("%s · %s" % [Histoire.ACTES[a], Histoire.TITRES[a]], 22, Style.ORANGE, Style.demi))
		var ici: bool = i == int(Etat.d.chapitre)
		v.add_child(Style.texte(m.nom, 32 if ici else 27, Style.BLANC if ici else Style.GRIS, Style.demi if ici else Style.fin))
		if ici:
			var l := Style.texte(m.resume, 24, Style.GRIS, Style.fin)
			v.add_child(l)
	(func() -> void: d.scroll_vertical = 100000).call_deferred()
	_texte("Courses", Vector2(1000, 210), 26, Style.ORANGE, Style.demi)
	for i in Courses.L.size():
		var r: float = Etat.d.records.get("course%d" % i, -1.0)
		var med := int(Etat.d.records.get("med%d" % i, 0))
		_texte(Courses.L[i].nom, Vector2(1000, 250 + i * 40), 25, Style.BLANC if r > 0 else Style.GRIS, Style.fin)
		_texte("%s   %s" % [Hud.temps(r), ["", "bronze", "argent", "or"][med]] if r > 0 else "", Vector2(1390, 250 + i * 40), 25, [Style.GRIS, Color(0.80, 0.52, 0.32), Color(0.80, 0.85, 0.90), Color(1.0, 0.80, 0.30)][med], Style.demi)
	var c := _colonne(Vector2(120, size.y - 160))
	_bouton("Retour", retour, 40, c)

func _page_temps() -> void:
	_entete("Heure et temps", "La balade n'est pas pressée")
	var g := _colonne(Vector2(120, 220), 500)
	for h in [["Aube", 6.6], ["Matin", 9.0], ["Midi", 13.0], ["Après-midi", 16.5], ["Heure dorée", 19.3], ["Crépuscule", 20.4], ["Nuit", 23.0]]:
		_bouton(h[0], func() -> void: jeu.partie.monde.ciel.heure = h[1], 36, g)
	var d := _colonne(Vector2(720, 220), 500)
	for m in [["Ciel clair", "clair"], ["Nuages", "nuages"], ["Couvert", "couvert"], ["Brume", "brume"], ["Pluie", "pluie"], ["Orage", "orage"]]:
		_bouton(m[0], func() -> void: jeu.partie.monde.ciel.pose_meteo(m[1]), 36, d)
	_bouton("Le temps s'écoule" if not jeu.partie.monde.ciel.avance else "Arrêter le temps", func() -> void: jeu.partie.monde.ciel.avance = not jeu.partie.monde.ciel.avance; _montre("temps"), 36, d)
	var c := _colonne(Vector2(120, size.y - 160))
	_bouton("Retour", retour, 40, c)

# ------------------------------------------------------------ atelier
const AMELIO := {
	"batterie": ["Batterie", "+20 secondes de vol", 5], "coque": ["Coque", "+15 % de solidité", 5], "turbo": ["Turbo", "Consomme moins", 4],
	"impulseur": ["Impulseur", "+20 % de dégâts", 5], "aimant": ["Aimant", "Attire les éclats de plus loin", 3],
}

static func prix(cle: String) -> int:
	return [40, 80, 140, 220, 320, 999][Etat.niveau(cle)]

func _page_atelier() -> void:
	_entete("Atelier", Baie.BORNES[Etat.d.borne].nom)
	_fond.material.set_shader_parameter("force", 0.90)
	var ec := _texte("%s éclats" % Hud.nombre(int(Etat.d.eclats)), Vector2(size.x - 520, 92), 34, Style.ORANGE, Style.demi)
	ec.size.x = 400
	ec.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var h := HBoxContainer.new()
	h.position = Vector2(98, 200)
	h.add_theme_constant_override("separation", 34)
	_boite.add_child(h)
	for o in [["drones", "Drones"], ["peintures", "Peintures"], ["ameliorations", "Améliorations"], ["objets", "Objets"]]:
		_bouton(o[1], func() -> void: _onglet = o[0]; _montre("atelier"), 32, h, Style.ORANGE if _onglet == o[0] else Style.GRIS)
	_premier = null
	var s := ScrollContainer.new()
	s.position = Vector2(98, 290)
	s.size = Vector2(700, size.y - 480)
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.follow_focus = true
	_boite.add_child(s)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 680
	s.add_child(v)
	match _onglet:
		"drones":
			for id in Drone.MODELES:
				var a := Etat.a("modeles", id)
				var m: Dictionary = Drone.MODELES[id]
				var b := _bouton(m.nom if a else "À trouver", func() -> void: _prend_modele(id), 38, v, Style.VERT if Etat.d.modele == id else Style.BLANC)
				b.disabled = not a
				if a: _mot(v, Style.texte(m.mot, 23, Style.GRIS, Style.fin))
		"peintures":
			for id in Peaux.LISTE:
				var a := Etat.a("peaux", id)
				var m: Dictionary = Peaux.LISTE[id]
				var b := _bouton(m.nom if a else "Cachée : " + m.ou, func() -> void: _prend_peau(id), 32, v, Style.VERT if Etat.d.peau == id else Style.BLANC)
				b.disabled = not a
				if a:
					b.focus_entered.connect(func() -> void: _montre_drone(Etat.d.modele, id))
		"ameliorations":
			for id in AMELIO:
				var n := Etat.niveau(id)
				var mx: int = AMELIO[id][2]
				var b := _bouton("%s   %s%s" % [AMELIO[id][0], "●".repeat(n), "○".repeat(mx - n)], func() -> void: _achete(id), 36, v)
				_mot(v, Style.texte("%s   %s" % [AMELIO[id][1], "au maximum" if n >= mx else "%d éclats" % prix(id)], 23, Style.GRIS if n >= mx or int(Etat.d.eclats) >= prix(id) else Style.ROUGE, Style.fin))
				b.disabled = n >= mx
		"objets":
			for id in Decouvertes.OBJETS:
				var o: Dictionary = Decouvertes.OBJETS[id]
				_bouton("%s   ×%d" % [o.nom, int(Etat.d.sac.get(id, 0))], func() -> void: _achete_objet(id), 36, v)
				_mot(v, Style.texte("%s   15 éclats" % o.mot, 23, Style.GRIS, Style.fin))
	var c := _colonne(Vector2(120, size.y - 150))
	_bouton("Repartir", func() -> void: _pile.clear(); ferme(), 40, c)
	# le drone sur son plateau
	var ct := SubViewportContainer.new()
	ct.position = Vector2(880, 190)
	ct.size = Vector2(size.x - 960, size.y - 300)
	ct.stretch = true
	ct.mouse_filter = MOUSE_FILTER_IGNORE
	_boite.add_child(ct)
	_apercu = SubViewport.new()
	_apercu.own_world_3d = true
	_apercu.transparent_bg = true
	_apercu.msaa_3d = Viewport.MSAA_4X
	ct.add_child(_apercu)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.26, 0.62)
	cam.fov = 38
	_apercu.add_child(cam)
	cam.look_at(Vector3(0, 0.0, 0))
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0, 0, 0, 0)
	var ci := ProceduralSkyMaterial.new()           # un ciel de studio, seulement pour les reflets
	ci.sky_top_color = Color(0.75, 0.82, 0.92)
	ci.sky_horizon_color = Color(0.10, 0.12, 0.15)
	ci.ground_horizon_color = Color(0.10, 0.10, 0.11)
	ci.ground_bottom_color = Color(0.30, 0.20, 0.12)
	ci.sky_curve = 0.35
	env.environment.sky = Sky.new()
	env.environment.sky.sky_material = ci
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.environment.ambient_light_energy = 1.1
	env.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	_apercu.add_child(env)
	for l in [[Vector3(-35, 40, 0), Color(1.0, 0.88, 0.72), 4.5], [Vector3(-20, -130, 0), Color(0.55, 0.72, 1.0), 3.2], [Vector3(30, 170, 0), Color(1, 1, 1), 1.4]]:
		var x := DirectionalLight3D.new()
		x.rotation_degrees = l[0]
		x.light_color = l[1]
		x.light_energy = l[2]
		_apercu.add_child(x)
	_montre_drone(Etat.d.modele, Etat.d.peau)

func _montre_drone(m: String, peau: String) -> void:
	if _apercu == null:
		return
	if _apercu_d:
		_apercu_d.queue_free()
	_apercu_d = ModeleDrone.new()
	_apercu.add_child(_apercu_d)
	_apercu_d.construis(Drone.MODELES[m], Peaux.LISTE[peau])

func _prend_modele(id: String) -> void:
	Etat.d.modele = id
	jeu.partie.drone.choisis(id)
	Etat.garde()
	_montre("atelier")

func _prend_peau(id: String) -> void:
	Etat.d.peau = id
	jeu.partie.drone.choisis(Etat.d.modele)
	jeu.sons.joue("trouve", 0.4)
	Etat.garde()
	_montre("atelier")

func _achete(id: String) -> void:
	var p := prix(id)
	if int(Etat.d.eclats) < p:
		jeu.sons.joue("perdu", 0.4)
		return
	Etat.d.eclats = int(Etat.d.eclats) - p
	Etat.d.ameliorations[id] = Etat.niveau(id) + 1
	jeu.partie.drone.choisis(Etat.d.modele)
	jeu.partie.drone.batterie = jeu.partie.drone.autonomie
	jeu.sons.joue("trouve", 0.6)
	Etat.garde()
	_montre("atelier")

func _achete_objet(id: String) -> void:
	if int(Etat.d.eclats) < 15:
		jeu.sons.joue("perdu", 0.4)
		return
	Etat.d.eclats = int(Etat.d.eclats) - 15
	Etat.d.sac[id] = int(Etat.d.sac.get(id, 0)) + 1
	Etat.garde()
	_montre("atelier")

func _process(dt: float) -> void:
	if _apercu_d:
		_apercu_d.rotation.y += dt * 0.6
		_apercu_d.tourne(0.35, dt)

# ------------------------------------------------------------ arène
func _page_arene() -> void:
	_entete("L'arène", "Le stade de Sainte-Aube. Premier à %d, en trois minutes." % Arene.BUT)
	var v := _colonne(Vector2(120, 250))
	for i in Arene.RANGS.size():
		var r: Dictionary = Arene.RANGS[i]
		var b := _bouton("%s   %d robots" % [r.nom, r.n], func() -> void: jeu.lance_arene(i), 40, v)
		b.disabled = i > int(Etat.d.arene.rang)
	var c := _colonne(Vector2(120, size.y - 160))
	_bouton("Retour", retour, 38, c)

func _page_resultat() -> void:
	var r: Dictionary = jeu.resultat
	_entete("Victoire" if r.gagnee else "%de" % r.place if r.place > 1 else "1er", Arene.RANGS[jeu.partie.arene.rang].nom)
	for i in r.classement.size():
		var l: Dictionary = r.classement[i]
		var c := Style.ORANGE if l.moi else Style.BLANC
		_texte(str(i + 1), Vector2(124, 240 + i * 54), 34, Style.GRIS, Style.fin)
		_texte(l.nom, Vector2(180, 240 + i * 54), 34, c, Style.demi)
		_texte("%d" % l.score, Vector2(560, 240 + i * 54), 34, c, Style.demi)
	var v := _colonne(Vector2(120, size.y - 260))
	_bouton("Rejouer", func() -> void: jeu.lance_arene(mini(jeu.partie.arene.rang + (1 if r.gagnee else 0), Arene.RANGS.size() - 1)), 42, v)
	_bouton("Quitter l'arène", func() -> void: jeu.quitte_arene(), 38, v)

# ------------------------------------------------------------ fin
func _page_choix() -> void:
	var t := _texte("Que doit dire la baie ?", Vector2(0, size.y * 0.16), 56, Style.BLANC, Style.gras)
	t.size.x = size.x
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var h := HBoxContainer.new()
	h.position = Vector2(size.x * 0.5 - 780, size.y * 0.62)
	h.add_theme_constant_override("separation", 60)
	_boite.add_child(h)
	for k in Histoire.FINS:
		var f: Dictionary = Histoire.FINS[k]
		var v := VBoxContainer.new()
		v.custom_minimum_size.x = 480
		h.add_child(v)
		var ok: bool = k != "choeur" or Etat.d.echos.size() >= 26
		var b := _bouton(f.nom, func() -> void:
			jeu.partie.recit.choisis(k)
			ferme(), 44, v)
		b.disabled = not ok
		var l := Style.texte(f.mot if ok else "Il faut avoir retrouvé 26 voix. Tu en as %d." % Etat.d.echos.size(), 26, Style.GRIS, Style.fin)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = 460
		v.add_child(l)

func _page_generique() -> void:
	_fond.material.set_shader_parameter("force", 0.45)
	var l := ["", "ANGLE MORT", "La Baie", "", "Un jeu", "SHOTZ GAMES", "", "Une idée de", "Baptiste", "", "Iris   ·   Odette   ·   Basile   ·   Milo", "et Cinquante-Deux", "", "Écriture, monde, images, musique et code", "Claude", "", "Moteur", "Godot Engine", "Polices Barlow et Caveat, licence OFL", "",
		"Une baleine qui chante à 52 hertz existe vraiment.", "On l'écoute depuis 1989.", "Personne ne l'a jamais vue.", "", "Merci d'avoir répondu.", "", "", "%d voix retrouvées" % Etat.d.echos.size(), "%d km parcourus" % int(Etat.d.km), "%d figures" % int(Etat.d.figures)]
	var v := VBoxContainer.new()
	v.size.x = size.x
	v.position.y = size.y
	_boite.add_child(v)
	for i in l.size():
		var gros: bool = l[i] in ["ANGLE MORT", "SHOTZ GAMES"]
		var x := Style.texte(l[i], 84 if gros else 36, Style.BLANC if gros else Style.GRIS, Style.gras if gros else Style.fin)
		x.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		x.custom_minimum_size = Vector2(size.x, 52)
		v.add_child(x)
	var t := create_tween()
	t.tween_property(v, "position:y", -float(l.size()) * 62.0 - 100.0, 48.0)
	t.tween_callback(func() -> void: _fin_generique())
	var c := _colonne(Vector2(size.x - 360, size.y - 100), 260)
	_bouton("Retourner voler", _fin_generique, 28, c, Style.GRIS)

func _fin_generique() -> void:
	if page == "generique":
		jeu.apres_fin()
