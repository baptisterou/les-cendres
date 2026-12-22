extends SceneTree
# Robot joueur : godot --headless -s tools/robot.gd -- graine nuits
# Achète raisonnablement, joue nuit après nuit, imprime l'économie. Sert à équilibrer.
var p: Partie

func place(id: String) -> bool:
	if p.argent < Donnees.objet(id).prix * 1.15 + 400.0:
		return false
	# au hasard dans la salle ; un décor se pose près des joueurs
	var l0 := p.ailes.keys()
	for _k in 220:
		var a: Vector2i = l0[p.alea.randi() % l0.size()] * 6 + Vector2i(p.alea.randi() % 6, p.alea.randi() % 6)
		var r := p.alea.randi() % 2
		if Donnees.objet(id).cat == "deco" and _k < 160:
			var o = p.objets[p.alea.randi() % p.objets.size()]
			if o.sieges.is_empty(): continue
			a = o.sieges[0].c + Vector2i(p.alea.randi() % 5 - 2, p.alea.randi() % 5 - 2)
		if p.peut_poser(id, a.x, a.y, r) == "":
			p.poser(id, a.x, a.y, r)
			return true
	if p.argent > p.prix_aile() * 1.3:
		var l := p.ailes_possibles()
		if not l.is_empty():
			p.acheter_aile(l[0])
	return false

func n(id): return p.compte(func(i): return i == id)

func gerer():
	var ch := p.chapitre + 1
	var plan := [["caisse", 1], ["sous1", 4], ["bar", 1], ["wc", 1], ["sous1", 7]]
	if ch >= 2: plan += [["roulette", 1], ["wc", 1], ["blackjack", 1], ["caisse", 2], ["videopoker", 3], ["pause", 1], ["roulette", 2]]
	if ch >= 3: plan += [["coffre", 1], ["sous2", 5], ["cameras", 1], ["buffet", 1], ["poker", 2], ["roue", 1], ["blackjack", 3], ["wc", 2], ["bar", 2], ["sous2", 9]]
	if ch >= 4: plan += [["baccara", 1], ["craps", 2], ["courses", 1], ["coffre", 2], ["statue", 1], ["caisse", 3], ["poker", 3], ["baccara", 2]]
	if ch >= 5: plan += [["scene", 1], ["mega", 2], ["bar", 3], ["wc", 3], ["roulette", 4], ["buffet", 2], ["sous2", 14], ["craps", 4], ["mega", 4]]
	if ch >= 6: plan += [["fontaine", 1]]
	for q in plan:
		var g := 0
		while n(q[0]) < q[1] and g < 6:
			g += 1
			if not place(q[0]): 
				if p.argent < Donnees.objet(q[0]).prix * 1.15 + 400.0: break
	if ch == 6 and n("fontaine") > 0 and p.reputation >= 88: return   # on économise pour le Sphinx
	for m in ["croupier", "serveur", "artiste"]:
		while p.nb(m) < p.postes(m) and p.argent > Donnees.METIERS[m].prime * 1.5:
			p.recruter(m)
	while p.nb("menage") < 1 + p.ailes.size() / 6 and p.argent > 800: p.recruter("menage")
	if ch >= 2:
		while p.nb("technicien") < 1 + p.compte(Donnees.est_machine) / 14 and p.argent > 1500: p.recruter("technicien")
		while p.nb("securite") < 1 + ch / 3 and p.argent > 2000: p.recruter("securite")
	if ch >= 3 and p.ailes.size() < 6 and p.argent > p.prix_aile() * 1.2: p.acheter_aile(p.ailes_possibles()[0])
	for k in Donnees.TALENTS:
		if p.apprendre(k): break
	for d in ["plante", "lampadaire", "palmier", "colonne", "aquarium", "neon", "statue", "piano"]:
		if Donnees.objet(d).chap <= ch and p.ambiance < 12 + ch * 6 and p.ailes.size() * 6 > p.compte(func(i): return Donnees.objet(i).cat == "deco") and p.argent > Donnees.objet(d).prix * 5: place(d); place(d)
	if p.argent > 12000 * ch:
		for o in p.objets:
			if o.niveau < 3 and Donnees.objet(o.id).get("cat") == "jeux" and p.argent > p.prix_amelioration(o) * 2.5: p.ameliorer(o)
	if p.argent > 60000 and p.tapis < 2 : p.tapis += 1; p.argent -= Donnees.TAPIS[p.tapis].prix; p.recalculer()

func _init():
	var a := OS.get_cmdline_user_args()
	p = Partie.new()
	p.alea.seed = int(a[0]) if a.size() > 0 else 1
	var nuits := int(a[1]) if a.size() > 1 else 40
	p.incident.connect(func(e): p.appliquer(e.choix[p.alea.randi() % e.choix.size()][1]))
	p.chapitre_fini.connect(func(i): print("   *** chapitre %d fini, nuit %d" % [i + 1, p.nuit]))
	var t0 := Time.get_ticks_msec()
	for i in nuits:
		# gros plan : de temps en temps, des mises plus hautes chez les jeux courus
		for o in p.objets:
			o.mise = 2 if p.reputation > 70 and o.id in ["sous2", "roulette", "poker"] else 1
		gerer()
		p.ouvrir()
		var g := 0
		var pic := 0
		while p.ouvert and g < 8000:
			p.avancer(0.1); g += 2
			pic = maxi(pic, p.clients.size())
			if g % 200 == 0:
				for c in p.clients:
					if c.repere and c.tricheur: p.expulser(c); break
		var r: Dictionary = p.r_nuit
		if i < 12 or i % 4 == 0 or p.termine:
			print("N%d ch%d arg %d total %d (mach %d tab %d serv %d sal %d ent %d vol %d) cl %d/%d pic %d sat %d rep %d amb %d prop %d obj %d ail %d dette %d trefles %d | manque %s" % [i + 1, p.chapitre + 1, p.argent, r.total, r.machines, r.tables, r.services, r.salaires, r.entretien, r.vol, r.clients, int(p.attendus()), pic, r.satisfaction, p.reputation, p.ambiance, p.proprete, p.objets.size(), p.ailes.size(), p.dette, r.trefles, "fini" if p.termine else str(range(Donnees.CHAPITRES[p.chapitre].buts.size()).filter(func(k): return not p.buts_faits.has(k)).map(func(k): return "%s=%d/%d" % [Donnees.CHAPITRES[p.chapitre].buts[k][0], p.valeur_but(Donnees.CHAPITRES[p.chapitre].buts[k][0]), Donnees.CHAPITRES[p.chapitre].buts[k][1]]))])
		var e := p.tirer_evenement()
		if not e.is_empty(): p.appliquer(e.choix[p.alea.randi() % e.choix.size()][1])
		if i % 10 == 5:
			var d1 := JSON.stringify(p.en_dict())
			var q := Partie.new()
			q.depuis_dict(JSON.parse_string(d1))
			var d2 := JSON.stringify(JSON.parse_string(JSON.stringify(q.en_dict())))
			if d2 != JSON.stringify(JSON.parse_string(d1)): print("!! SAUVEGARDE DIFFERENTE")
		if p.termine: break
	if p.termine:
		p.changer_ville(1)
		for i in 3:
			gerer(); p.ouvrir()
			while p.ouvert: p.avancer(0.1)
			print("Las Arenas N%d arg %d total %d clients %d" % [i + 1, p.argent, p.r_nuit.total, p.r_nuit.clients])
	print("temps ms ", Time.get_ticks_msec() - t0)
	quit()
