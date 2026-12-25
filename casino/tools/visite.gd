extends SceneTree
# Joue pour de vrai, au doigt : suit la flèche du tutoriel, ouvre les écrans, photographie.
# xvfb-run -a -s "-screen 0 2000x2000x24" godot --rendering-driver opengl3 --resolution 720x1600 --fixed-fps 30 --audio-driver Dummy -s tools/visite.gd -- --neuf [dossier]
var jeu
var n := 0
var dossier := "/tmp/visite"

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 1: dossier = a[1]
	DirAccess.make_dir_recursive_absolute(dossier)
	change_scene_to_file("res://scenes/jeu.tscn")
	await process_frame
	await process_frame
	jeu = current_scene
	seed(3)
	jeu.p.alea.seed = 3
	root.disable_3d = true
	_jouer()

func attendre(f: int) -> void:
	for i in f: await process_frame

func avancer(s: float) -> void:
	for i in int(s * 20):
		if jeu.ui.modale == null and jeu.p.ouvert: jeu.p.avancer(0.05)

func tap(q: Vector2) -> void:
	q = root.get_final_transform() * q
	for b in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = b
		e.position = q
		e.global_position = q
		Input.parse_input_event(e)
		await attendre(2)

func photo(nom: String) -> void:
	root.disable_3d = false
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [dossier, n, nom], 0.85)
	n += 1
	root.disable_3d = true

func modales() -> void:
	# ferme tout ce qui attend, en touchant au bon endroit
	var g := 0
	while g < 30:
		g += 1
		await attendre(4)
		var m = jeu.ui.modale
		if m == null: return
		var b := boutons(m)
		if b.is_empty(): await tap(Vector2(360, 300))
		else: await tap(b[-1].get_global_rect().get_center())

func boutons(c: Node) -> Array:
	var l := []
	for q in c.find_children("*", "Button", true, false):
		if q.is_visible_in_tree(): l.append(q)
	return l

func _jouer() -> void:
	await attendre(40)
	await photo("accueil")
	await tap(Vector2(360, 700))
	await attendre(60)
	await photo("odette")
	await modales()
	var vu := -1
	var g := 0
	while not jeu.p.ouvert and g < 45:
		g += 1
		await attendre(12)
		var t = jeu.tuto
		if t.etape != vu:
			vu = t.etape
			await photo("tuto%d" % vu)
		if t._cible.size.x > 0: await tap(t._cible.get_center())
		elif jeu.ui._feuille_nom == "construire" or jeu.ui._feuille_nom == "personnel":
			# mauvais onglet : on touche le bon
			var id := 1
			for b in boutons(jeu.ui.feuille):
				if b.text == ("Services" if jeu.ui._feuille_nom == "construire" else "Recruter"): await tap(b.get_global_rect().get_center()); break
	print("tuto etape ", jeu.tuto.etape, " ouvert ", jeu.p.ouvert, " argent ", jeu.p.argent, " tours ", g)
	avancer(12.0)
	await attendre(5)
	await photo("nuit")
	avancer(80.0)
	await attendre(5)
	await modales()
	await photo("nuit_pleine")
	for c in jeu.p.clients:
		if c.etat == 2 and not c.cache:
			await tap(jeu.cam.unproject_position(Salle.monde(c.pos, 0.85)))
			break
	await attendre(10)
	await photo("client")
	print("client ouvert ", jeu.ui._feuille_nom)
	await tap(jeu.cam.unproject_position(jeu.centre(jeu.p.objets[5]) + Vector3(0, 1.2, 0)))
	await attendre(10)
	await photo("objet")
	print("objet ouvert ", jeu.ui._feuille_nom)
	jeu.ui.fermer()
	await attendre(20)
	await tap(jeu.ui._mission.get_global_rect().get_center())
	await attendre(20)
	await photo("mission")
	jeu.ui._m_detail.visible = false
	g = 0
	while jeu.p.ouvert and g < 400:
		g += 1
		avancer(1.0)
		if g % 10 == 0 or jeu.ui.modale or not jeu.ui._file.is_empty(): await attendre(2)
		if jeu.ui.modale:
			if g > 10: await photo("incident")
			await modales()
	await attendre(35)
	await photo("rapport")
	await modales()
	for q in [["construire", 0], ["construire", 1], ["construire", 2], ["construire", 3], ["personnel", 0], ["personnel", 1], ["gestion", 0], ["gestion", 1], ["gestion", 2], ["gestion", 3], ["carnet", 0], ["carnet", 1], ["carnet", 2]]:
		jeu.ui._onglet[q[0]] = q[1]
		jeu.ui.call(q[0])
		await attendre(12)
		await photo("%s%d" % q)
	quit()
