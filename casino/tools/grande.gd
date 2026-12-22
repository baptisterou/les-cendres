extends "res://tools/visite.gd"
# Grande salle bien remplie : --neuf dossier ville
func _jouer() -> void:
	var p = jeu.p
	p.ville = int(OS.get_cmdline_user_args()[2])
	p.argent = 9e6; p.chapitre = 5; p.reputation = 90.0; p.tapis = p.ville
	jeu.reglages.tuto = 99; p.nuit = 40
	while p.ailes.size() < 14: p.acheter_aile(p.ailes_possibles()[p.alea.randi() % p.ailes_possibles().size()])
	var l := ["fontaine", "caisse", "caisse", "scene", "bar", "baccara", "roulette", "poker", "craps", "blackjack", "roulette", "mega", "mega", "roue", "courses", "buffet", "wc", "wc", "bar", "piano", "statue", "aquarium", "neon", "blackjack", "cameras", "coffre", "pause", "distributeur"]
	for i in 12: l.append(["sous1", "sous2", "videopoker"][i % 3])
	for i in 26: l.append(["plante", "palmier", "colonne", "lampadaire", "banquette"][i % 5])
	for id in l:
		for e in 400:
			var x: int = p.alea.randi() % 30; var y: int = p.alea.randi() % 24; var r: int = [0, 1][p.alea.randi() % 2]
			if p.peut_poser(id, x, y, r) == "": p.poser(id, x, y, r); break
	for m in ["croupier", "serveur", "artiste"]:
		while p.nb(m) < p.postes(m): p.recruter(m)
	for m in ["menage", "technicien", "securite"]: p.recruter(m); p.recruter(m)
	jeu.tuto._conseils.clear(); jeu.tuto.etape = -1
	jeu.ui.fermer_modale(); jeu.ui.marges.modulate.a = 1.0
	jeu.cadrer(true)
	jeu.dist = jeu.dist_v
	jeu.ouvrir_portes()
	for i in 90:
		avancer(1.0)
		if jeu.ui.modale: jeu.ui.fermer_modale()
	jeu.tuto._conseils.clear()
	print("clients ", p.clients.size(), " objets ", p.objets.size())
	await attendre(12)
	var t := Time.get_ticks_usec()
	for i in 100: p.avancer(0.05)
	print("sim ms/pas ", (Time.get_ticks_usec() - t) / 100000.0)
	t = Time.get_ticks_usec()
	for i in 20: jeu._foule()
	print("foule ms ", (Time.get_ticks_usec() - t) / 20000.0)
	jeu.ui.fermer_modale(); jeu.ui._file.clear()
	await photo("large")
	print("primitives ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " appels ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	jeu.dist = 30.0; jeu.dist_v = 30.0
	await photo("moyen")
	jeu.dist = 17.0; jeu.dist_v = 17.0
	for o in p.objets:
		if o.id == "poker": jeu.cible = jeu.centre(o); jeu.cible_v = jeu.cible
	await photo("pres")
	quit()
