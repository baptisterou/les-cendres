extends Node
## Essai : enchaîne des écrans et des situations, photographie chacun. -- essai=tour vues=titre,vol,...
var jeu: Jeu
func demarre(j: Jeu) -> void:
	jeu = j
	Etat.essai = true
	Etat.r.qualite = 1
	jeu.applique_qualite()
	var l := "titre,vol"
	var s := "/tmp/v/t"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("vues="): l = a.trim_prefix("vues=")
		if a.begins_with("sortie="): s = a.trim_prefix("sortie=")
	for v in l.split(","):
		await call("v_" + v.split(":")[0], v.split(":"))
		await photo("%s_%s.jpg" % [s, v.replace(":", "_")])
	get_tree().quit()
func attends(n: int) -> void:
	# sans carte graphique : on ne dessine que les dernières images
	RenderingServer.render_loop_enabled = false
	for i in n * 3:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await get_tree().process_frame
func photo(f: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(f, 0.92)
	print(f, " ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, "k")
func v_titre(_a) -> void:
	await attends(12)
func entre(ch := 0, d := {}) -> void:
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
