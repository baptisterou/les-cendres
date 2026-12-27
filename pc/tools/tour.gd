extends Node
## Essai : enchaîne des écrans et des situations, photographie chacun. -- essai=tour vues=titre,vol,...
var jeu: Jeu
func demarre(j: Jeu) -> void:
	jeu = j
	Etat.essai = true
	jeu.signature.visible = false
	Etat.r.qualite = 0                   # q=1 : l'image de série, bien plus lente sans carte graphique
	for a in OS.get_cmdline_user_args():
		if a.begins_with("q="): Etat.r.qualite = int(a.trim_prefix("q="))
	jeu.applique_qualite()
	var l := "titre,vol"
	var s := "/tmp/v/t"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("vues="): l = a.trim_prefix("vues=")
		if a.begins_with("sortie="): s = a.trim_prefix("sortie=")
	for v in l.split(","):
		await call("v_" + v.split(":")[0], v.split(":"))
		await photo("%s_%s.jpg" % [s, v.replace(":", "_")])
	if "attente" in OS.get_cmdline_user_args(): await ecoute(s)
	get_tree().quit()
## reste ouvert et exécute les vues écrites dans /tmp/tour.cmd (une ligne ; « fin » pour quitter)
func ecoute(s: String) -> void:
	print("PRET")
	while true:
		RenderingServer.render_loop_enabled = false
		while not FileAccess.file_exists("/tmp/tour.cmd"):
			OS.delay_msec(150)
			await get_tree().process_frame
		var l := FileAccess.get_file_as_string("/tmp/tour.cmd").strip_edges()
		DirAccess.remove_absolute("/tmp/tour.cmd")
		RenderingServer.render_loop_enabled = true
		if l == "fin": return
		for v in l.split(","):
			if v.begins_with("="):          # =expression : exécutée avec « jeu », « p », « d »
				var sc := GDScript.new()
				sc.source_code = "extends RefCounted\nfunc x(jeu, p, d):\n\t" + v.substr(1).replace(";", "\n\t").replace("|", ",") + "\n"
				sc.reload()
				sc.new().x(jeu, jeu.partie, jeu.partie.drone)
				continue
			await call("v_" + v.split(":")[0], v.split(":"))
			await photo("%s_%s.jpg" % [s, v.replace(":", "_")])
		print("FAIT")
func v_ici(a) -> void:       # ici:nom : ce qu'on voit maintenant
	await attends(int(a[2]) if a.size() > 2 else 4)
func attends(n: int) -> void:
	Engine.time_scale = 12.0            # laisse finir les fondus
	for i in mini(n, 6):
		await get_tree().process_frame
	Engine.time_scale = 1.0
func photo(f: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(f, 0.92)
	print(f, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k  vidéo ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20, " textures ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, " tampons ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) >> 20, " Mo  t ", Time.get_ticks_msec())
func v_titre(_a) -> void:
	await attends(12)
func entre(ch := 0, d := {}) -> void:
	if jeu.ecrans.ouvert(): jeu.ecrans.ferme()
	if jeu.partie.lancee: jeu.partie.quitte()
	Etat.nouvelle(0)
	Etat.d.chapitre = ch
	for k in d: Etat.d[k] = d[k]
	jeu._entre()
	await attends(4)
func v_vol(a) -> void:
	await entre(int(a[1]) if a.size() > 1 else 0)
	await attends(14)
func v_pos(a) -> void:       # pos:chapitre:x:h:z:cap:tangage:heure
	await entre(int(a[1]), {"faits": {"arme": true, "radio": true, "roue": true, "phare": true, "eau": true}, "relais": Baie.QUARTIERS.keys() if int(a[1]) > 20 else []})
	var d := jeu.partie.drone
	jeu.partie.monde.ciel.heure = float(a[7])
	jeu.partie.monde.ciel.avance = false
	jeu.partie.recit._heure = -1.0
	d.place(Baie.sol(float(a[2]), float(a[4]), float(a[3])), deg_to_rad(float(a[5])))
	d.tangage = deg_to_rad(float(a[6]))
	d.fige = true
	jeu.partie.monde.ciel.expo = jeu.partie.monde.ciel.cible_expo()
	await attends(10)
func v_cine(a) -> void:      # cine:chapitre:secondes[:fin] : la cinématique d'ouverture (ou de fin) de la mission, arrêtée à cet instant
	Cinema.force = false
	jeu.cinema.passe()
	await entre(int(a[1]))
	jeu.partie.monde.ciel.avance = false
	Cinema.force = true
	if a.size() > 3: jeu.cinema.cloture(int(a[1]))
	else: jeu.cinema.ouverture(int(a[1]))
	var t := 0.0
	while t < float(a[2]) and jeu.cinema.en_cours:       # avance rapide, sans attendre l'image
		jeu.cinema._process(0.1)
		jeu.cinema.humain._process(0.1)
		t += 0.1
	jeu.cinema.set_process(false)
	await attends(4)
	jeu.cinema.set_process(true)
	Cinema.force = false
func v_portrait(a) -> void:  # portrait:distance:hauteur:angle : le pilote vu de près
	jeu.cinema.passe()
	await entre(3)
	jeu.partie.monde.ciel.heure = 17.5
	jeu.partie.monde.ciel.avance = false
	jeu.partie.monde.ciel.expo = jeu.partie.monde.ciel.cible_expo()
	var c := jeu.cinema.camp()
	var an := deg_to_rad(float(a[3]))
	jeu.partie.oeil = jeu.cinema.cam
	jeu.cinema.cam.make_current()
	jeu.cinema.cam.fov = 40
	jeu.cinema.cam.global_position = c + Vector3(-cos(an) * float(a[1]), float(a[2]), sin(an) * float(a[1]))
	jeu.cinema.cam.look_at(c + Vector3(0, 0.95, 0))
	jeu.hud.visible = false
	await attends(6)
func v_ecran(a) -> void:
	await entre(int(a[2]) if a.size() > 2 else 5, {"quartiers": Baie.QUARTIERS.keys(), "relais": ["combe", "pont", "stade"], "bornes": ["barriere", "carriere", "rive", "combe", "pont"], "eclats": 230})
	jeu.ouvre_ecran(a[1])
	await attends(10)
func v_arene(_a) -> void:
	await entre(8)
	jeu.partie.monde.ciel.heure = 20.6
	jeu.partie.arene.ouvre(1)
	await attends(6)
	jeu.partie.arene.depart = 0.01
	await attends(26)

func _la(ch: int, h: float, c: Vector3, dir: float, dist: float, haut: float) -> void:
	await entre(ch, {"faits": {"arme": true, "radio": true, "roue": true, "phare": true, "eau": true}, "relais": Baie.QUARTIERS.keys()} if ch > 20 else {"zones": Baie.ZONES.keys()} if h > 20.0 else {})
	jeu.partie.monde.ciel.heure = h
	jeu.partie.monde.ciel.avance = false
	jeu.partie.recit._heure = -1.0
	var d := jeu.partie.drone
	d.place(c + Vector3(sin(dir) * dist, haut, cos(dir) * dist), dir)
	d.fige = true
	jeu.partie.monde.ciel.expo = jeu.partie.monde.ciel.cible_expo()
	await attends(5)
func v_mat(a) -> void:       # mat:quartier:heure:direction:distance:hauteur
	await _la(8, float(a[2]), jeu.partie.mats[a[1]].global_position, deg_to_rad(float(a[3])), float(a[4]), float(a[5]))
func v_peinte(a) -> void:    # peinte:numéro:heure:recul
	var b: Array = Echos.BALEINES[int(a[1])]
	var c := Histoire.lieu(b[1])
	var dir := 0.0
	if b[2]:
		var tr: Transform3D = Baie.peuple.poses[b[1][1]][b[1][2]]
		var n := tr.basis * -Vector3(b[2][0], b[2][1], b[2][2])
		dir = atan2(n.x, n.z)
	await _la(8, float(a[2]), c, dir, float(a[3]), 1.0)
func v_q(a) -> void:         # q:quartier:chapitre:heure:direction:distance:hauteur
	await _la(int(a[2]), float(a[3]), Baie.v2(Baie.QUARTIERS[a[1]].c), deg_to_rad(float(a[4])), float(a[5]), float(a[6]))
func v_z(a) -> void:         # z:terrain:heure:direction:distance:hauteur
	await _la(8, float(a[2]), Baie.v2(Baie.ZONES[a[1]].c), deg_to_rad(float(a[3])), float(a[4]), float(a[5]))
	jeu.partie.drone.tangage = deg_to_rad(float(a[6]) if a.size() > 6 else 0.0)
	await attends(5)
func v_fil(a) -> void:       # fil:terrain:lumière:heure : dans la ligne, face à la suivante
	var l: PackedVector3Array = Baie.ZONES[a[1]].pts
	var i := int(a[2])
	var v := l[i + 1] - l[i]
	await _la(8, float(a[3]), l[i] - v.normalized() * 7.0, atan2(-v.x, -v.z), 0.0, 0.0)
	jeu.partie.drone.tangage = atan2(v.y, Vector2(v.x, v.z).length())
	await attends(5)

func v_gens(a) -> void:  # gens:genre:x:z:distance:angle : l'habitant du genre voulu le plus proche de (x, z), vu de près
	jeu.cinema.passe()
	await entre(3)
	jeu.partie.monde.ciel.heure = 17.0
	jeu.partie.monde.ciel.avance = false
	jeu.partie.monde.ciel.expo = jeu.partie.monde.ciel.cible_expo()
	jeu.partie.habitants.part = 1.0
	var c: Vector3 = jeu.partie.habitants.plus_proche(Vector3(float(a[2]), 0, float(a[3])), int(a[1]))
	var an := deg_to_rad(float(a[5]))
	jeu.partie.drone.global_position = c + Vector3(6, 4.5, 6)
	jeu.partie.oeil = jeu.cinema.cam
	jeu.cinema.cam.make_current()
	jeu.cinema.cam.fov = 45
	jeu.cinema.cam.global_position = c + Vector3(cos(an) * float(a[4]), 1.5, sin(an) * float(a[4]))
	jeu.cinema.cam.look_at(c + Vector3(0, 1.0, 0))
	jeu.hud.visible = false
	await attends(8)

func v_robot(a) -> void:  # robot:distance:angle : une machine d'Argos vue de près, sur la plage
	jeu.cinema.passe()
	await entre(3)
	jeu.partie.monde.ciel.heure = 17.0
	jeu.partie.monde.ciel.avance = false
	jeu.partie.monde.ciel.expo = jeu.partie.monde.ciel.cible_expo()
	var c: Vector3 = jeu.cinema.camp() + Vector3(-9, 0, 4)
	c.y = Relief.hauteur(c.x, c.z) + 0.45
	var m: Machine = jeu.partie.argos.cree(c)
	m.but = c
	m.ancre = c
	var an := deg_to_rad(float(a[2]))
	jeu.partie.oeil = jeu.cinema.cam
	jeu.cinema.cam.make_current()
	jeu.cinema.cam.fov = 45
	jeu.cinema.cam.global_position = c + Vector3(cos(an) * float(a[1]), 1.3, sin(an) * float(a[1]))
	jeu.cinema.cam.look_at(c + Vector3(0, 0.5, 0))
	jeu.hud.visible = false
	await attends(8)

func v_foyer(a) -> void:  # foyer:genre:distance:angle:hauteur : le premier foyer de ce genre
	jeu.cinema.passe()
	await entre(3)
	jeu.partie.monde.ciel.heure = float(a[5]) if a.size() > 5 else 17.0
	jeu.partie.monde.ciel.avance = false
	jeu.partie.monde.ciel.expo = jeu.partie.monde.ciel.cible_expo()
	jeu.partie.habitants.part = 1.0
	jeu.partie.foyers.part = 1.0
	var d: PackedFloat32Array = jeu.partie.foyers._d
	var c := Vector3.ZERO
	for i in d.size() / 6:
		if int(d[i * 6 + 2]) == int(a[1]):
			c = Vector3(d[i * 6], Relief.hauteur(d[i * 6], d[i * 6 + 1]), d[i * 6 + 1])
			break
	var an := deg_to_rad(float(a[3]))
	jeu.partie.drone.global_position = c + Vector3(3, 6.0, 3)
	jeu.partie.oeil = jeu.cinema.cam
	jeu.cinema.cam.make_current()
	jeu.cinema.cam.fov = 50
	jeu.cinema.cam.global_position = c + Vector3(cos(an) * float(a[2]), float(a[4]), sin(an) * float(a[2]))
	jeu.cinema.cam.look_at(c + Vector3(0, 0.8, 0))
	jeu.hud.visible = false
	await attends(10)
