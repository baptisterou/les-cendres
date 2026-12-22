extends "res://tools/visite.gd"
# Essais des gestes et des cas rares, au doigt simulé. Affiche OK / RATE pour chacun.
func ok(n: String, v: bool) -> void:
	print("OK   " if v else "RATE ", n)

func doigt(i: int, q: Vector2, appui) -> void:
	var e = InputEventScreenTouch.new() if appui != null else InputEventScreenDrag.new()
	e.index = i
	e.position = root.get_final_transform() * q
	if appui != null: e.pressed = appui
	Input.parse_input_event(e)
	await attendre(2)

func presser(t: String) -> bool:
	for b in boutons(jeu.ui.racine):
		if b.text.begins_with(t):
			await tap(b.get_global_rect().get_center())
			await attendre(4)
			return true
	print("bouton introuvable : ", t)
	return false

func _jouer() -> void:
	jeu.reglages.tuto = 99
	var ui = jeu.ui
	await attendre(5)
	await tap(Vector2(360, 700))
	await attendre(10)
	await modales()
	jeu.tuto.etape = -1
	var p = jeu.p
	# glisser la salle, pincer
	var c0: Vector3 = jeu.cible
	await doigt(0, Vector2(360, 800), true)
	for i in 6: await doigt(0, Vector2(360 + i * 20, 800), null)
	await doigt(0, Vector2(460, 800), false)
	ok("glisser déplace la vue", jeu.cible.distance_to(c0) > 1.0)
	var d0: float = jeu.dist_v
	await doigt(0, Vector2(300, 800), true)
	await doigt(1, Vector2(420, 800), true)
	for i in 8: await doigt(1, Vector2(420 + i * 25, 800), null)
	await doigt(1, Vector2(595, 800), false)
	await doigt(0, Vector2(300, 800), false)
	ok("pincer zoome (%.0f -> %.0f)" % [d0, jeu.dist_v], jeu.dist_v < d0 * 0.7)
	ok("aucun panneau ouvert par erreur", ui.feuille == null)
	jeu.cadrer(true); jeu.dist = jeu.dist_v
	# poser en glissant le fantôme
	jeu.commencer_pose("sous1")
	await attendre(20)
	var x0: int = jeu.pose.x
	var s: Vector2 = jeu.cam.unproject_position(Salle.centre_objet("sous1", jeu.pose.x, jeu.pose.y, 0) + Vector3(0, 0.4, 0))
	await doigt(0, s, true)
	for i in 8: await doigt(0, s + Vector2(-14, -8) * i, null)
	await doigt(0, s + Vector2(-98, -56), false)
	ok("le fantôme suit le doigt (%d -> %d)" % [x0, jeu.pose.x], jeu.pose.x != x0)
	await presser("Tourner")
	ok("tourner", jeu.pose.r == 1)
	var n0: int = p.objets.size()
	await presser("Poser")
	ok("poser", p.objets.size() == n0 + 1 and jeu.mode == "pose")
	jeu.placer_fantome(p.objets[-1].x, p.objets[-1].y)
	await presser("Poser")
	ok("refus sur une case prise", p.objets.size() == n0 + 1)
	await photo("refus")
	await tap(ui.cartes["fermer"].get_global_rect().get_center())
	ok("fermer quitte la pose", jeu.mode == "" and ui.feuille == null)
	# déplacer puis vendre
	jeu.choisir_objet(p.objets[-1])
	await attendre(3)
	await presser("Déplacer")
	jeu.placer_fantome(8, 14)
	await presser("Poser ici")
	ok("déplacer", p.objets[-1].x == 8 and p.objets[-1].y == 14 and jeu.salle.noeuds[p.objets[-1]].visible)
	jeu.choisir_objet(p.objets[-1])
	await attendre(3)
	await presser(Donnees.euros(p.valeur(p.objets[-1])))
	await photo("question")
	await presser("Vendre")
	ok("vendre", p.objets.size() == n0)
	# agrandir
	p.argent = 60000.0
	jeu.mode_ailes()
	jeu.dist = 80.0; jeu.cible = jeu.cible_v
	await attendre(6)
	await photo("ailes")
	var a: Vector2i = p.ailes_possibles()[0]
	await tap(jeu.cam.unproject_position(Salle.monde(Vector2(a * 6) + Vector2(3, 3))))
	await presser("Construire")
	ok("acheter une aile", p.ailes.has(a))
	jeu.annuler_pose(); ui.fermer(); jeu.cadrer(true)
	# fin de chapitre
	p.stats.servis = 100
	for i in 7: p.poser("sous1", 7 + i, 13, 0)
	p.poser("caisse", 7, 18, 0); p.poser("bar", 15, 16, 0); p.recruter("serveur")
	p.r_nuit["total"] = 950.0
	p.verifier_buts()
	await attendre(40)
	await photo("chapitre")
	ok("chapitre 2", p.chapitre == 1)
	await modales()
	# décisions : toutes les cartes s'affichent et s'appliquent
	var mal := 0
	for l in [Donnees.EVENEMENTS, Donnees.INCIDENTS]:
		for e in l:
			for k in e.choix.size():
				ui.decision(e)
				var b := boutons(ui.modale)
				if b.size() != e.choix.size(): mal += 1; continue
				b[k].pressed.emit()
				if ui.modale == null: mal += 1
				ui.fermer_modale()
	ok("les cartes d'événements", mal == 0)
	ui.decision(Donnees.EVENEMENTS[1])
	await attendre(10)
	await photo("carte")
	ui.fermer_modale()
	# tricheur
	ui._file.clear()
	jeu.ouvrir_portes()
	avancer(14.0)
	ui.fermer_modale(); ui._file.clear()
	var c = p.clients[0]
	c.repere = true; c.tricheur = true; c.doute = 1.0
	p._declic("tricheur")
	await attendre(25)
	jeu.toucher(jeu.cam.unproject_position(Salle.monde(c.pos, 0.85)))
	await attendre(12)
	await photo("tricheur")
	await presser("Expulser")
	ok("expulser", p.stats.tricheurs == 1)
	# retour Android, sauvegarde, reprise
	ui.gestion()
	jeu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ok("retour ferme la feuille", ui.feuille == null)
	jeu.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	ok("retour propose de quitter", ui.modale != null)
	ui.fermer_modale()
	jeu.sauver()
	var q := Partie.new()
	q.depuis_dict(JSON.parse_string(FileAccess.get_file_as_string(Jeu.SAUVE)))
	ok("reprise fidèle", q.objets.size() == p.objets.size() and q.chapitre == p.chapitre and absf(q.argent - p.argent) < 0.01 and q.ailes.size() == p.ailes.size() and q.employes.size() == p.employes.size())
	# fin de l'histoire et voyage
	while p.ouvert: p.avancer(0.1)
	ui.fermer_modale(); ui._file.clear()
	p.chapitre = 5; p.buts_faits = [0, 1]; p.argent = 540000.0; p.verifier_buts()
	await attendre(40)
	await photo("fin")
	ok("histoire finie, Sphinx payé", p.termine and p.argent < 60000)
	await modales()
	ui._onglet["gestion"] = 4
	ui.gestion()
	await attendre(8)
	await photo("voyage")
	await presser("Partir")
	await presser("Partir")
	await attendre(30)
	await photo("arenas")
	ok("nouvelle ville", jeu.p.ville == 1 and jeu.p.chapitre == 0 and jeu.p.objets.is_empty())
	await modales()
	ui._onglet["carnet"] = 2
	ui.carnet()
	await attendre(15)
	await presser("Nouvelle partie")
	await presser("Effacer")
	await attendre(10)
	ok("nouvelle partie", jeu.p.ville == 0 and jeu.p.nuit == 1 and jeu.p.objets.size() == 4)
	quit()
