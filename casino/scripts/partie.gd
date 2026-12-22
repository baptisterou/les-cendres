class_name Partie
extends RefCounted
## La simulation complète, sans aucun affichage (elle tourne aussi sans écran pour l'équilibrage).

signal argent_table(o: Objet, montant: float)
signal jackpot(o: Objet, montant: float)
signal message(texte: String, genre: String)      # genre : info, bien, mal
signal objets_changes
signal nuit_finie(rapport: Dictionary)
signal but_atteint(texte: String)
signal chapitre_fini(i: int)
signal incident(e: Dictionary)
signal son(nom: String)
signal declic(nom: String)                         # première fois : panne, tricheur, salete, flambeur...

const NX := 30
const NY := 24
const HY := 27
const AILE := 6
const PORTE := Vector2i(12, 23)
const DUREE_NUIT := 240.0
const MAX_CLIENTS := 170

class Siege:
	var c: Vector2i
	var dir := Vector2.UP
	var client: Client = null

class Objet:
	var uid := 0
	var id := ""
	var x := 0
	var y := 0
	var r := 0
	var niveau := 1
	var mise := 1
	var reglage := 1
	var panne := false
	var usure := 0.0
	var pot := 5000.0
	var gain_nuit := 0.0
	var gain_total := 0.0
	var sieges: Array[Siege] = []
	var poste := Vector2i(-1, -1)
	var dir_poste := Vector2.DOWN
	var employe: Employe = null
	var cumul := 0.0
	var t_cumul := 0.0
	var anim := 0.0

class Client:
	var uid := 0
	var genre := ""
	var nom := ""
	var forme := 0
	var teinte := Color.WHITE
	var graine := 0.0
	var argent := 0.0
	var depart := 0.0
	var humeur := 62.0
	var soif := 0.0
	var faim := 0.0
	var vessie := 0.0
	var show := 0.0
	var sejour := 0.0
	var etat := 0                  # 0 décide, 1 marche, 2 occupe un siège, 3 sort, 4 flâne
	var objet: Objet = null
	var siege: Siege = null
	var pos := Vector2.ZERO
	var dir := Vector2.UP
	var chemin: Array[Vector2i] = []
	var pi := 0
	var minut := 0.0
	var jetons := false
	var cache := false
	var tricheur := false
	var doute := 0.0
	var repere := false
	var expulse := false
	var parties := 0
	var gagnees := 0
	var pensee := "Voyons voir..."
	var bulle := ""
	var t_bulle := 0.0
	var retire := false

class Employe:
	var uid := 0
	var metier := ""
	var nom := ""
	var niveau := 1
	var moral := 70.0
	var xp := 0.0
	var forme := 0
	var pos := Vector2.ZERO
	var dir := Vector2.DOWN
	var chemin: Array[Vector2i] = []
	var pi := 0
	var objet: Objet = null
	var cible_client: Client = null
	var cible_sale := Vector2i(-1, -1)
	var travaille := false
	var minut := 0.0

var argent := 9000.0
var reputation := 28.0
var soupcons := 5.0
var corvo := 0.0
var dette := 0.0
var rembours := 0.0
var nuit := 1
var heure := 0.0                  # secondes écoulées dans la nuit
var ouvert := false
var fermeture := false
var chapitre := 0
var termine := false              # histoire finie, jeu libre
var tapis := 0
var tapis_acquis: Array = [0]
var politique := 1                # salaires : 0 serré, 1 correct, 2 généreux
var ailes := {}
var objets: Array[Objet] = []
var clients: Array[Client] = []
var employes: Array[Employe] = []
var salete := {}                  # Vector2i -> quantité
var pubs: Array = []              # {effet, nuits, vip}
var bonus_clients: Array = []     # {effet, nuits}
var bonus_bar: Array = []
var stats := {"servis": 0, "tricheurs": 0, "flambeurs": 0, "record": 0.0, "meilleur_clients": 0, "gagne_total": 0.0, "expulses": 0}
var historique: Array = []
var buts_faits: Array = []
var vus: Array = []               # événements uniques déjà vus
var dernier_evt := ""
var nuits_sans_evt := 0
var proprete := 100.0
var ambiance := 0.0
var r_nuit := {}
var ville := 0
var talents := {}
var trefles := 0
var defis: Array = []              # {t, cible, prime, fait}
var villes_finies: Array = []
var _t_incident := 40.0
var _dernier_inc := ""
var uid := 1
var alea := RandomNumberGenerator.new()
var grille := AStarGrid2D.new()
var beaute := PackedFloat32Array()
var solide := {}
var _reserve := {}
var _t_spawn := 0.0
var _t_lent := 0.0
var _declics := {}


func _init() -> void:
	alea.randomize()
	for a in [Vector2i(1, 3), Vector2i(2, 3), Vector2i(1, 2), Vector2i(2, 2)]:
		ailes[a] = true
	grille.region = Rect2i(0, 0, NX, HY)
	grille.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grille.update()
	_vider_nuit()
	recalculer()


func _vider_nuit() -> void:
	r_nuit = {"machines": 0.0, "tables": 0.0, "services": 0.0, "divers": 0.0, "salaires": 0.0, "entretien": 0.0, "pret": 0.0, "vol": 0.0, "pannes": 0, "clients": 0, "contents": 0, "humeur": 0.0, "sortis": 0}


# ---------- grille ----------

static func centre(c: Vector2i) -> Vector2:
	return Vector2(c.x + 0.5, c.y + 0.5)


func a_nous(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < NX and c.y < NY and ailes.has(Vector2i(c.x / AILE, c.y / AILE))


func recalculer() -> void:
	solide.clear()
	_reserve.clear()
	for o in objets:
		for p in Donnees.plan(o.id, o.r):
			var c := Vector2i(o.x + p[0], o.y + p[1])
			_reserve[c] = o
			if p[2] == "M" or p[2] == "T":
				solide[c] = o
	for y in HY:
		for x in NX:
			var c := Vector2i(x, y)
			var libre := (a_nous(c) and not solide.has(c)) if y < NY else (y > NY or x == PORTE.x or x == PORTE.x + 1)
			grille.set_point_solid(c, not libre)
			grille.set_point_weight_scale(c, 3.0 if _reserve.has(c) else 1.0)
	# ambiance par case
	beaute.resize(NX * NY)
	beaute.fill(Donnees.TAPIS[tapis].beaute)
	for o in objets:
		var d := Donnees.objet(o.id)
		if d.has("beaute"):
			var t := Donnees.taille(o.id, o.r)
			var m := Vector2(o.x + t.x * 0.5, o.y + t.y * 0.5)
			var ry: float = d.rayon * 1.3
			for y in range(maxi(0, int(m.y - ry)), mini(NY, int(m.y + ry) + 1)):
				for x in range(maxi(0, int(m.x - ry)), mini(NX, int(m.x + ry) + 1)):
					var q := 1.0 - m.distance_to(Vector2(x + 0.5, y + 0.5)) / ry
					if q > 0.0:
						beaute[y * NX + x] += d.beaute * q
	var s := 0.0
	var n := 0
	for o in objets:
		for sg in o.sieges:
			s += minf(100.0, beaute[sg.c.y * NX + sg.c.x])
			n += 1
	ambiance = s / n if n > 0 else 0.0
	for c in clients:
		if c.etat in [1, 3, 4] and c.pi < c.chemin.size():
			_aller(c, c.chemin[c.chemin.size() - 1])
	for e in employes:
		if e.pi < e.chemin.size():
			_aller(e, e.chemin[e.chemin.size() - 1])


func peut_poser(id: String, x: int, y: int, r: int, ignore: Objet = null) -> String:
	var cases := {}
	for p in Donnees.plan(id, r):
		var c := Vector2i(x + p[0], y + p[1])
		if not a_nous(c):
			return "Hors de la salle"
		if _reserve.has(c) and _reserve[c] != ignore:
			return "Il y a déjà quelque chose ici"
		if c.y == NY - 1 and (c.x == PORTE.x or c.x == PORTE.x + 1):
			return "Laisse l'entrée libre"
		cases[c] = p[2]
	# tout doit rester accessible depuis la porte
	var vus_ := {PORTE: true}
	var pile: Array[Vector2i] = [PORTE]
	while not pile.is_empty():
		var c: Vector2i = pile.pop_back()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + d
			if vus_.has(q) or not a_nous(q):
				continue
			if cases.get(q, "") in ["M", "T"] or (solide.has(q) and solide[q] != ignore):
				continue
			vus_[q] = true
			pile.append(q)
	for c in cases:
		if cases[c] in ["s", "c"] and not vus_.has(c):
			return "Personne ne pourrait y accéder"
	for o in objets:
		if o == ignore:
			continue
		for s in o.sieges:
			if not vus_.has(s.c):
				return "Cela bloquerait : " + Donnees.objet(o.id).nom
		if o.poste.x >= 0 and not vus_.has(o.poste):
			return "Cela bloquerait : " + Donnees.objet(o.id).nom
	return ""


func _installer(o: Objet) -> void:
	o.sieges.clear()
	o.poste = Vector2i(-1, -1)
	var pl := Donnees.plan(o.id, o.r)
	for p in pl:
		if p[2] in ["s", "c"]:
			var ici := Vector2(p[0], p[1])
			var vise := Vector2.ZERO
			var md := 1e9
			for q in pl:
				if q[2] in ["M", "T"]:
					var v := Vector2(q[0], q[1]) - ici
					if v.length() < md - 0.01:
						md = v.length()
						vise = v
			var c := Vector2i(o.x + p[0], o.y + p[1])
			if p[2] == "s":
				var s := Siege.new()
				s.c = c
				s.dir = vise.normalized()
				o.sieges.append(s)
			else:
				o.poste = c
				o.dir_poste = vise.normalized()


func poser(id: String, x: int, y: int, r: int, gratuit := false) -> Objet:
	if not gratuit:
		argent -= prix(id)
	var o := Objet.new()
	o.uid = _uid()
	o.id = id
	o.x = x
	o.y = y
	o.r = r
	_installer(o)
	objets.append(o)
	recalculer()
	objets_changes.emit()
	verifier_buts()
	return o


func tal(k: String) -> float:
	return Donnees.TALENTS[k].v * talents.get(k, 0)


func prix(id: String) -> float:
	return roundf(Donnees.objet(id).prix * Donnees.VILLES[ville].prix * (1.0 - tal("negoce")) / 10.0) * 10.0


func apprendre(k: String) -> bool:
	var n: int = talents.get(k, 0)
	if n >= 3 or trefles < Donnees.PRIX_TALENT[n]:
		return false
	trefles -= Donnees.PRIX_TALENT[n]
	talents[k] = n + 1
	return true


func _liberer(o: Objet) -> void:
	for s in o.sieges:
		if s.client:
			_quitter(s.client)
	if o.employe:
		o.employe.objet = null
		o.employe.travaille = false
		o.employe = null


func deplacer(o: Objet, x: int, y: int, r: int) -> void:
	_liberer(o)
	o.x = x
	o.y = y
	o.r = r
	_installer(o)
	recalculer()
	objets_changes.emit()


func valeur(o: Objet) -> float:
	return Donnees.objet(o.id).prix * (0.6 + 0.35 * (o.niveau - 1))


func vendre(o: Objet) -> void:
	argent += valeur(o)
	_liberer(o)
	objets.erase(o)
	recalculer()
	objets_changes.emit()


func prix_amelioration(o: Objet) -> float:
	return Donnees.objet(o.id).prix * (0.7 if o.niveau == 1 else 1.4)


func ameliorer(o: Objet) -> bool:
	var p := prix_amelioration(o)
	if o.niveau >= 3 or argent < p:
		return false
	argent -= p
	o.niveau += 1
	o.panne = false
	objets_changes.emit()
	return true


func prix_aile() -> float:
	return roundf(3000.0 * pow(1.24, ailes.size() - 4) * (1.0 - tal("negoce")) / 100.0) * 100.0


func ailes_possibles() -> Array:
	var l := []
	for a in ailes:
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = a + d
			if q.x >= 0 and q.y >= 0 and q.x < NX / AILE and q.y < NY / AILE and not ailes.has(q) and not l.has(q):
				l.append(q)
	return l


func acheter_aile(a: Vector2i) -> bool:
	if argent < prix_aile() or ailes.has(a):
		return false
	argent -= prix_aile()
	ailes[a] = true
	recalculer()
	objets_changes.emit()
	verifier_buts()
	return true


func _uid() -> int:
	uid += 1
	return uid


# ---------- personnel ----------

func recruter(metier: String) -> Employe:
	var d: Dictionary = Donnees.METIERS[metier]
	if argent < d.prime:
		return null
	argent -= d.prime
	var e := _creer_employe(metier)
	employes.append(e)
	declic.emit("recrue")
	verifier_buts()
	return e


func _creer_employe(metier: String) -> Employe:
	var e := Employe.new()
	e.uid = _uid()
	e.metier = metier
	e.nom = Donnees.PRENOMS[alea.randi() % Donnees.PRENOMS.size()]
	e.forme = alea.randi() % 2
	e.moral = alea.randf_range(65, 85)
	e.pos = centre(PORTE)
	return e


func renvoyer(e: Employe) -> void:
	if e.objet:
		e.objet.employe = null
	employes.erase(e)


func salaire(e: Employe) -> float:
	return roundf(Donnees.METIERS[e.metier].salaire * [0.8, 1.0, 1.3][politique] * (1.0 + 0.3 * (e.niveau - 1)) * (1.0 - tal("comptable")))


func former(e: Employe) -> bool:
	var p := prix_formation(e)
	if e.niveau >= 3 or argent < p:
		return false
	argent -= p
	e.niveau += 1
	e.moral = minf(100.0, e.moral + 12.0)
	return true


func prix_formation(e: Employe) -> float:
	return Donnees.METIERS[e.metier].prime * 2.0 * e.niveau


func nb(metier: String) -> int:
	var n := 0
	for e in employes:
		if e.metier == metier:
			n += 1
	return n


func compte(test: Callable) -> int:
	var n := 0
	for o in objets:
		if test.call(o.id):
			n += 1
	return n


func postes(metier: String) -> int:
	return compte(func(i): return Donnees.objet(i).get("staff", "") == metier)


func surveillance() -> float:
	var s := 6.0 + tal("oeil")
	for o in objets:
		s += Donnees.objet(o.id).get("surveillance", 0) * o.niveau
	for e in employes:
		if e.metier == "securite":
			s += 7.0 * (0.7 + 0.3 * e.niveau)
	return s


func capacite_coffre() -> float:
	var s := 12000.0 + tal("cachette")
	for o in objets:
		s += Donnees.objet(o.id).get("coffre", 0) * o.niveau
	return s


func disponible(o: Objet) -> bool:
	if o.panne:
		return false
	if Donnees.objet(o.id).has("staff"):
		return o.employe != null and o.employe.travaille
	return true


# ---------- déroulé ----------

func ouvrir() -> void:
	if ouvert:
		return
	ouvert = true
	fermeture = false
	heure = 0.0
	_t_spawn = 0.5
	_t_incident = alea.randf_range(35, 60)
	_vider_nuit()
	if defis.is_empty():
		tirer_defis()
	for o in objets:
		o.gain_nuit = 0.0
	for e in employes:
		e.pos = centre(PORTE) + Vector2(alea.randf_range(-1, 1), alea.randf_range(-1.5, 0))
		e.chemin.clear()
		e.pi = 0
		e.objet = null
		e.travaille = false
	for o in objets:
		o.employe = null
	for _i in 2 + chapitre:
		_creer_client()
	son.emit("ouverture")


func texte_heure() -> String:
	if not ouvert:
		return "Fermé"
	var m := int(minf(heure / DUREE_NUIT, 1.0) * 480.0)
	return "%d h %02d" % [(20 + m / 60) % 24, m % 60]


func multiplicateur() -> float:
	var m := 1.0
	for p in pubs:
		m += p.effet
	for b in bonus_clients:
		m += b.effet
	return maxf(0.3, m) * (1.0 + tal("accueil")) * Donnees.VILLES[ville].clients


func attendus() -> float:
	var at := 0.0
	var types := {}
	for o in objets:
		var d := Donnees.objet(o.id)
		if d.has("attrait") and disponible_theorique(o):
			at += d.attrait * (1.0 + 0.3 * (o.niveau - 1)) / (1.0 + 0.12 * types.get(o.id, 0))
			types[o.id] = types.get(o.id, 0) + 1
	return (10.0 + reputation * 0.42 + 1.9 * sqrt(at) + types.size() * 2.0) * multiplicateur()


func disponible_theorique(o: Objet) -> bool:
	var m: String = Donnees.objet(o.id).get("staff", "")
	return m == "" or nb(m) > 0


func avancer(dt: float) -> void:
	if not ouvert:
		return
	heure += dt
	if heure >= DUREE_NUIT and not fermeture:
		fermeture = true
		for c in clients:
			if c.etat != 3:
				_quitter(c)
				_sortir(c, "La nuit est finie.")
	if not fermeture:
		_arrivees(dt)
		_t_incident -= dt
		if _t_incident <= 0.0:
			_t_incident = alea.randf_range(55, 85)
			_incident()
	for c in clients:
		_client(c, dt)
	var i := clients.size() - 1
	while i >= 0:
		if clients[i].retire:
			clients.remove_at(i)
		i -= 1
	for e in employes:
		_employe(e, dt)
	for o in objets:
		o.anim = maxf(0.0, o.anim - dt)
		if o.cumul != 0.0:
			o.t_cumul += dt
			if o.t_cumul > 3.5:
				argent_table.emit(o, o.cumul)
				o.cumul = 0.0
				o.t_cumul = 0.0
	_t_lent += dt
	if _t_lent > 1.0:
		_t_lent = 0.0
		var sale := 0.0
		for c in salete:
			sale += salete[c]
		proprete = clampf(100.0 - sale * 130.0 / (ailes.size() * 9.0), 0.0, 100.0)
		if proprete < 80.0:
			_declic("salete")
		verifier_buts()
	if fermeture and (clients.is_empty() or heure > DUREE_NUIT + 25.0):
		_finir_nuit()


func _declic(n: String) -> void:
	if not _declics.has(n):
		_declics[n] = true
		declic.emit(n)


func _arrivees(dt: float) -> void:
	_t_spawn -= dt
	if _t_spawn > 0.0:
		return
	var u := heure / DUREE_NUIT
	var courbe := 0.6 + 1.0 * sin(PI * clampf(u * 1.05, 0.0, 1.0)) if u < 0.88 else 0.05
	var rythme := attendus() / DUREE_NUIT * courbe * 1.0
	_t_spawn = alea.randf_range(0.6, 1.4) / maxf(rythme, 0.01)
	# personne n'entre dans une salle déjà pleine à craquer
	var places := 4.0
	for o in objets:
		places += o.sieges.size() * (1.2 if Donnees.objet(o.id).cat == "jeux" else 0.35)
	if clients.size() < mini(MAX_CLIENTS, int(places)):
		_creer_client()


func _creer_client(force := "") -> Client:
	var tot := 0.0
	var poids := {}
	var a_vip := compte(func(i): return i == "baccara") > 0
	for g in Donnees.CLIENTS:
		var d: Dictionary = Donnees.CLIENTS[g]
		if d.chap > chapitre + 1:
			continue
		var p: float = d.poids
		if d.niveau >= 2:
			p *= (0.4 + ambiance / 28.0) * (1.0 + tal("flair")) * Donnees.VILLES[ville].riches
			p *= 0.5 + reputation / 80.0
		if g == "flambeur":
			if not a_vip:
				continue
			for q in pubs:
				if q.get("vip", false):
					p *= 2.5
		poids[g] = p
		tot += p
	var t := alea.randf() * tot
	var genre := "touriste"
	for g in poids:
		t -= poids[g]
		if t <= 0.0:
			genre = g
			break
	if force != "":
		genre = force
	var d: Dictionary = Donnees.CLIENTS[genre]
	var c := Client.new()
	c.uid = _uid()
	c.genre = genre
	c.nom = Donnees.PRENOMS[alea.randi() % Donnees.PRENOMS.size()]
	c.graine = alea.randf()
	c.forme = 2 + (alea.randi() % 2) if genre == "flambeur" else (alea.randi() % 2)
	if genre == "retraite":
		c.forme = 4
	c.teinte = Color.from_hsv(alea.randf(), alea.randf_range(0.35, 0.75), alea.randf_range(0.55, 0.95))
	if d.niveau >= 2:
		c.teinte = [Color("2a2f45"), Color("5a1f33"), Color("1f4a48"), Color("3d2a55"), Color("c9a24a")][alea.randi() % 5]
	c.argent = alea.randf_range(d.argent[0], d.argent[1]) * (1.0 + 0.12 * chapitre)
	c.depart = c.argent
	c.sejour = d.sejour * alea.randf_range(0.75, 1.3)
	c.humeur = 54.0 + tal("charme") + reputation * 0.10 + alea.randf_range(-6, 6)
	c.soif = alea.randf_range(0, 55)
	c.faim = alea.randf_range(0, 45)
	c.vessie = alea.randf_range(0, 45)
	c.show = alea.randf_range(0, 60)
	if chapitre >= 1 and genre != "flambeur" and alea.randf() < (0.035 + 0.006 * chapitre) * Donnees.VILLES[ville].tricheurs:
		c.tricheur = true
		c.sejour *= 1.5
		c.argent = maxf(c.argent, 1500.0)
		c.depart = c.argent
	c.pos = Vector2(PORTE.x + alea.randf_range(-6, 7), NY + 2.4)
	c.dir = Vector2.UP
	_aller(c, PORTE + Vector2i(alea.randi() % 2, 0))
	c.etat = 4
	clients.append(c)
	r_nuit.clients += 1
	stats.servis += 1
	if genre == "flambeur":
		message.emit("Un flambeur vient d'entrer : %s, %s en poche." % [c.nom, Donnees.euros(c.argent)], "bien")
		_declic("flambeur")
	return c


func _aller(qui, but: Vector2i) -> bool:
	var ici := Vector2i(clampi(int(qui.pos.x), 0, NX - 1), clampi(int(qui.pos.y), 0, HY - 1))
	if grille.is_point_solid(ici):
		ici = _libre_proche(ici)
	var p := grille.get_id_path(ici, but)
	qui.chemin = p
	qui.pi = 1 if p.size() > 1 else 0
	return p.size() > 0


func _libre_proche(c: Vector2i) -> Vector2i:
	for d in range(1, 8):
		for y in range(-d, d + 1):
			for x in range(-d, d + 1):
				var q := c + Vector2i(x, y)
				if q.x >= 0 and q.y >= 0 and q.x < NX and q.y < HY and not grille.is_point_solid(q):
					return q
	return PORTE


func _marcher(qui, dt: float, v: float) -> bool:
	## Avance le long du chemin. Vrai quand il est arrivé.
	var reste := v * dt
	while qui.pi < qui.chemin.size():
		var but := centre(qui.chemin[qui.pi])
		var g: float = fmod(qui.uid * 0.618, 1.0)
		if qui.pi < qui.chemin.size() - 1:
			but += Vector2(g - 0.5, fmod(g * 7.3, 1.0) - 0.5) * 0.5
		var d: Vector2 = but - qui.pos
		var l := d.length()
		if l > 0.001:
			qui.dir = qui.dir.lerp(d / l, minf(1.0, dt * 12.0))
		if l > reste:
			qui.pos += d / l * reste
			return false
		qui.pos = but
		reste -= l
		qui.pi += 1
	return true


func _penser(c: Client, t: String, bulle := "") -> void:
	c.pensee = t
	if bulle != "":
		c.bulle = bulle
		c.t_bulle = 3.0


func _client(c: Client, dt: float) -> void:
	c.t_bulle -= dt
	if c.etat != 3:
		c.sejour -= dt
		c.soif += dt * 0.75
		c.faim += dt * 0.42
		c.vessie += dt * 0.40
		c.show += dt * 0.30
		var cell := Vector2i(clampi(int(c.pos.x), 0, NX - 1), clampi(int(c.pos.y), 0, NY - 1))
		var b := minf(beaute[cell.y * NX + cell.x], 60.0)
		c.humeur += dt * ((b - 3.0) * 0.009 - (100.0 - proprete) * 0.006)
		if c.soif > 95.0 or c.faim > 105.0 or c.vessie > 100.0:
			c.humeur -= dt * 0.35
		c.humeur = clampf(c.humeur, 0.0, 100.0)
		if alea.randf() < dt * 0.010 and c.pos.y < NY and a_nous(cell) and not solide.has(cell) and salete.size() < 90:
			salete[cell] = minf(1.0, salete.get(cell, 0.0) + 0.35)
		if c.doute > 0.0 and c.repere:
			c.doute += dt
	match c.etat:
		0:
			_decider(c)
		1:
			if _marcher(c, dt, 2.1):
				if c.siege:
					if c.objet.id == "caisse":
						var file := 0
						for a in clients:
							if a != c and a.etat == 2 and a.siege == c.siege:
								file += 1
						c.pos -= c.siege.dir * 0.6 * mini(file, 3)
					c.etat = 2
					c.minut = 0.0
					c.dir = c.siege.dir
				else:
					c.etat = 0
		2:
			_occuper(c, dt)
		3:
			if _marcher(c, dt, 2.6 if not c.expulse else 2.0):
				_partir(c)
		4:
			if _marcher(c, dt, 1.8):
				c.minut -= dt
				if c.minut <= 0.0:
					c.etat = 0


func _quitter(c: Client) -> void:
	if c.siege:
		if c.siege.client == c:
			c.siege.client = null
		c.siege = null
	c.objet = null
	c.cache = false
	if c.etat != 3:
		c.etat = 0


func _sortir(c: Client, raison: String) -> void:
	_quitter(c)
	c.pensee = raison
	c.etat = 3
	_aller(c, Vector2i(clampi(PORTE.x + (alea.randi() % 13) - 6, 0, NX - 1), NY + 2))


func _partir(c: Client) -> void:
	c.retire = true
	r_nuit.sortis += 1
	r_nuit.humeur += c.humeur
	if c.expulse:
		return
	if c.humeur >= 55.0:
		r_nuit.contents += 1
	# la réputation tend vers ce que mérite l'humeur moyenne
	var d := (c.humeur - (30.0 + reputation * 0.45)) / 50.0 * 0.40
	if c.genre == "flambeur":
		d *= 4.0
		if c.humeur >= 50.0:
			stats.flambeurs += 1
			message.emit("%s, le flambeur, repart ravi." % c.nom, "bien")
	reputation = clampf(reputation + d, 0.0, 100.0)


func _chercher(c: Client, test: Callable) -> Objet:
	var mieux: Objet = null
	var ms := 0.0
	for o in objets:
		if not disponible(o) or o.sieges.is_empty():
			continue
		var libre: bool = o.id == "caisse"   # on y fait la queue, sans réserver sa place de loin
		for s in o.sieges:
			if s.client == null:
				libre = true
				break
		if not libre:
			continue
		var v: float = test.call(o)
		if v > 0.0:
			v *= 1.0 / (1.0 + c.pos.distance_to(Vector2(o.x, o.y)) * 0.035) * alea.randf_range(0.5, 1.0)
			if v > ms:
				ms = v
				mieux = o
	return mieux


func _prendre(c: Client, o: Objet) -> void:
	var l: Array[Siege] = []
	for s in o.sieges:
		if s.client == null or o.id == "caisse":
			l.append(s)
	var s: Siege = l[alea.randi() % l.size()]
	if o.id != "caisse":
		s.client = c
	c.siege = s
	c.objet = o
	c.etat = 1
	if not _aller(c, s.c):
		_quitter(c)
		_flaner(c)


func _flaner(c: Client) -> void:
	c.etat = 4
	c.minut = alea.randf_range(1.0, 2.5)
	var l := ailes.keys()
	for _i in 6:
		var a: Vector2i = l[alea.randi() % l.size()]
		var q := a * AILE + Vector2i(alea.randi() % AILE, alea.randi() % AILE)
		if not _reserve.has(q):
			_aller(c, q)
			return


func mise_de(o: Objet, c: Client = null) -> float:
	var m: float = Donnees.objet(o.id).mise * Donnees.NIVEAUX_MISE[o.mise][1] * (1.0 + 0.4 * (o.niveau - 1))
	if c:
		m *= [1.0, 1.0, 1.5, 2.2][Donnees.CLIENTS[c.genre].niveau]
	return m


func _decider(c: Client) -> void:
	if c.sejour <= 0.0:
		_sortir(c, "Il est tard, je rentre." if c.humeur > 50 else "Je m'en vais.")
		return
	if c.humeur < 14.0:
		_penser(c, "Quel endroit pénible.", "fache")
		_sortir(c, "Quel endroit pénible.")
		return
	var gout: Dictionary = Donnees.CLIENTS[c.genre].gout
	if not c.jetons:
		var k := _chercher(c, func(o): return 1.0 if o.id == "caisse" else 0.0)
		if k:
			_prendre(c, k)
			_penser(c, "Je change mon argent en jetons.")
		elif compte(func(i): return i == "caisse") == 0:
			c.humeur -= 25.0
			_penser(c, "Aucune caisse ? Comment je joue ?", "fache")
			_sortir(c, "Aucune caisse ? Comment je joue ?")
		else:
			c.humeur -= 3.0
			_penser(c, "Quelle file à la caisse !", "attente")
			_flaner(c)
		return
	for b in [["vessie", 62.0, "Où sont les toilettes ?", "wc"], ["soif", 58.0, "J'ai soif.", "verre"], ["faim", 68.0, "J'ai faim.", "faim"], ["show", 85.0, "J'aimerais voir un spectacle.", "note"]]:
		var v: float = c.get(b[0])
		if v > b[1]:
			var s := _chercher(c, func(o): return 1.0 if Donnees.objet(o.id).get("besoin", "") == b[0] and Donnees.objet(o.id).get("tarif", 0) < c.argent else 0.0)
			if s:
				_prendre(c, s)
				c.pensee = b[2]
				return
			elif v > b[1] + 22.0 and b[0] != "show":
				c.humeur -= 1.6
				_penser(c, b[2], b[3])
	var g := _chercher(c, func(o):
		var d := Donnees.objet(o.id)
		if d.get("cat") != "jeux":
			return 0.0
		var m := mise_de(o, c)
		if m * 4.0 > c.argent:
			return 0.0
		if c.tricheur and d["var"] != "table":
			return 0.05
		var aise := clampf(m / (c.argent * 0.035), 0.25, 1.15)
		if d.get("vip", false) and c.genre != "flambeur":
			aise *= 0.5
		return d.attrait * gout.get(o.id, 1.0) * aise * (1.0 + 0.25 * (o.niveau - 1)))
	if g:
		_prendre(c, g)
		c.pensee = "Direction : %s." % Donnees.objet(g.id).nom
		return
	# plus rien à miser ?
	var mini_ := 1e9
	for o in objets:
		if Donnees.objet(o.id).get("cat") == "jeux" and disponible(o):
			mini_ = minf(mini_, mise_de(o, c) * 4.0)
	if c.argent < mini_ and mini_ < 1e8:
		var a := _chercher(c, func(o): return 1.0 if o.id == "distributeur" else 0.0)
		if a and c.humeur > 45.0 and c.depart > 0.0:
			_prendre(c, a)
			c.pensee = "Encore un petit retrait..."
			return
		_sortir(c, "J'ai tout joué. C'était bien." if c.humeur > 45 else "Plus un sou...")
		return
	c.humeur -= 2.4
	_penser(c, "Aucune place libre pour jouer.", "attente")
	_flaner(c)


func _occuper(c: Client, dt: float) -> void:
	var o := c.objet
	if o == null or not disponible(o):
		if o:
			c.humeur -= 5.0
			_penser(c, "C'est en panne !" if o.panne else "Il n'y a plus personne ici ?", "fache")
		_quitter(c)
		return
	var d := Donnees.objet(o.id)
	if o.id == "caisse" and c.siege.client != c:
		if c.siege.client != null:
			c.humeur -= dt * 0.4
			if c.t_bulle <= 0.0:
				_penser(c, "Quelle file à la caisse !", "attente")
			return
		c.siege.client = c
		c.pos = centre(c.siege.c)
	c.minut += dt
	c.cache = d.get("cache", false)
	var duree: float = d.get("duree", 3.0)
	if o.employe:
		duree /= 0.85 + 0.15 * o.employe.niveau + (o.employe.moral - 60.0) * 0.003
	if c.minut < duree:
		return
	c.minut = 0.0
	o.anim = 1.2
	if o.id == "caisse":
		c.jetons = true
		son.emit("jetons")
		_quitter(c)
	elif d.has("besoin"):
		c.set(d.besoin, 0.0 if d.besoin != "soif" else 5.0)
		var t: float = d.get("tarif", 0) * (1.0 + tal("barman")) * (1.0 + 0.3 * (o.niveau - 1))
		if d.besoin == "soif":
			c.vessie += 16.0
			for b in bonus_bar:
				t *= b.effet
		c.argent -= t
		_encaisser(o, t, "services")
		c.humeur = minf(100.0, c.humeur + (14.0 if d.besoin == "show" else 7.0) + 2.0 * (o.niveau - 1))
		_penser(c, {"soif": "Ça fait du bien.", "faim": "Délicieux !", "vessie": "Ah, mieux.", "show": "Quel spectacle !"}[d.besoin], "coeur")
		_quitter(c)
	elif o.id == "distributeur":
		c.argent += c.depart * 0.45
		c.depart = 0.0
		c.humeur -= 4.0
		_encaisser(o, 12.0, "services")
		_quitter(c)
	else:
		_jouer(c, o, d)


func _encaisser(o: Objet, v: float, poste: String) -> void:
	argent += v
	r_nuit[poste] += v
	o.gain_nuit += v
	o.gain_total += v
	o.cumul += v
	stats.gagne_total += v


func _jouer(c: Client, o: Objet, d: Dictionary) -> void:
	var m := mise_de(o, c)
	var marge: float = d.marge * Donnees.REGLAGES[o.reglage][1] * (1.0 + tal("maths"))
	var gain := 0.0
	var poste := "tables" if Donnees.est_table(o.id) else "machines"
	c.parties += 1
	var gagne := false
	match d["var"]:
		"rake":
			var dif := alea.randf_range(-0.8, 0.8) * m
			gagne = dif > 0.0
			c.argent += dif - marge * m * 1.9
			_encaisser(o, marge * m * 1.9, poste)
		_:
			var p := 0.5 if d["var"] == "table" else 0.24
			var rapport := (1.0 - marge) / p
			if d["var"] == "jackpot":
				rapport *= 0.99
				o.pot += m * 0.02
				if alea.randf() < 1.0 / 2600.0:
					gagne = true
					gain = o.pot
					jackpot.emit(o, o.pot)
					o.pot = 5000.0
					reputation = minf(100.0, reputation + 3.0)
			if c.tricheur:
				p += 0.17
			if gain == 0.0 and alea.randf() < p:
				gagne = true
				gain = m * rapport
			c.argent += gain - m
			_encaisser(o, m - gain, poste)
	if gagne:
		c.gagnees += 1
		c.humeur = minf(100.0, c.humeur + (2.6 if d["var"] != "sous" else 3.0))
		if alea.randf() < 0.25:
			_penser(c, "J'ai gagné !", "piece")
	else:
		c.humeur -= (0.95 if d["var"] == "sous" else 1.35) * (0.75 + 0.25 * Donnees.REGLAGES[o.reglage][1] * 1.0)
		if o.reglage == 2:
			c.humeur -= 0.5
			if alea.randf() < 0.08:
				_penser(c, "Cette table ne rend jamais rien...", "fache")
	# usure des machines
	if not Donnees.est_table(o.id):
		o.usure += 1.0
		if alea.randf() < (o.usure - 25.0) * 0.00009 * (1.0 - tal("mecano")) / o.niveau:
			o.panne = true
			o.usure = 0.0
			r_nuit.pannes += 1
			son.emit("panne")
			_declic("panne")
			return
	# surveillance
	if c.parties > 5 and not c.repere and chapitre >= 1:
		var taux := float(c.gagnees) / c.parties
		if c.tricheur:
			c.doute += surveillance() * 0.16 * maxf(0.4, taux * 1.5)
		elif taux > 0.66 and d["var"] == "table":
			c.doute += 1.5
		if c.doute > 26.0:
			c.repere = true
			c.doute = 1.0
			son.emit("alerte")
			_declic("tricheur")
	# continuer ou changer ?
	if c.argent < m * 1.5 or c.sejour <= 0.0 or alea.randf() < 0.075 or c.soif > 88.0 or c.vessie > 85.0 or c.faim > 92.0:
		if c.tricheur and c.sejour > 0.0 and alea.randf() < 0.8:
			return
		_quitter(c)


func expulser(c: Client) -> bool:
	## Vrai si c'était bien un tricheur.
	if c.expulse or c.etat == 3:
		return false
	c.expulse = true
	stats.expulses += 1
	var ok := c.tricheur
	if ok:
		var repris := maxf(0.0, c.argent - c.depart) * 0.8
		argent += repris
		r_nuit.divers += repris
		stats.tricheurs += 1
		r_nuit["tricheurs"] = r_nuit.get("tricheurs", 0) + 1
		reputation = minf(100.0, reputation + 1.0)
		message.emit("Tricheur confondu ! %s récupérés." % Donnees.euros(repris), "bien")
		son.emit("succes")
	else:
		reputation = maxf(0.0, reputation - 4.0)
		message.emit("%s était innocent. Réputation en baisse." % c.nom, "mal")
		son.emit("erreur")
	_sortir(c, "Lâchez-moi, je connais la sortie !")
	c.repere = false
	c.bulle = "fache"
	c.t_bulle = 6.0
	verifier_buts()
	return ok


func reparer(o: Objet) -> bool:
	var p := prix_reparation(o)
	if argent < p or not o.panne:
		return false
	argent -= p
	r_nuit.divers -= p
	o.panne = false
	return true


func prix_reparation(o: Objet) -> float:
	return roundf(60.0 + Donnees.objet(o.id).prix * 0.04)


# ---------- employés ----------

func _employe(e: Employe, dt: float) -> void:
	var v := 2.3
	match e.metier:
		"croupier", "serveur", "artiste":
			if e.objet == null:
				for o in objets:
					if Donnees.objet(o.id).get("staff", "") == e.metier and o.employe == null:
						o.employe = e
						e.objet = o
						e.travaille = false
						_aller(e, o.poste)
						break
				if e.objet == null:
					if _marcher(e, dt, 1.4):
						e.minut -= dt
						if e.minut <= 0.0:
							e.minut = 4.0
							_promener(e)
			elif not e.travaille:
				if _marcher(e, dt, v):
					e.travaille = true
					e.dir = e.objet.dir_poste
			else:
				e.xp += dt
		"menage":
			if e.cible_sale.x < 0:
				var md := 1e9
				for c in salete:
					var dd := centre(c).distance_to(e.pos)
					for a in employes:
						if a != e and a.metier == "menage" and a.cible_sale == c:
							dd += 100.0
					if dd < md:
						md = dd
						e.cible_sale = c
				if e.cible_sale.x >= 0:
					e.minut = 1.6 / (0.7 + 0.3 * e.niveau)
					if not _aller(e, e.cible_sale) or solide.has(e.cible_sale):
						salete.erase(e.cible_sale)
						e.cible_sale = Vector2i(-1, -1)
				elif _marcher(e, dt, 1.2):
					_promener(e)
			elif _marcher(e, dt, v):
				e.travaille = true
				e.minut -= dt
				if e.minut <= 0.0:
					salete.erase(e.cible_sale)
					e.cible_sale = Vector2i(-1, -1)
					e.travaille = false
		"technicien":
			if e.objet == null:
				for o in objets:
					if o.panne and o.employe == null:
						var pris := false
						for a in employes:
							if a != e and a.metier == "technicien" and a.objet == o:
								pris = true
						if not pris:
							e.objet = o
							e.minut = 4.0 / (0.6 + 0.4 * e.niveau)
							_aller(e, o.sieges[0].c)
							break
				if e.objet == null and _marcher(e, dt, 1.2):
					_promener(e)
			elif not e.objet.panne or not objets.has(e.objet):
				e.objet = null
				e.travaille = false
			elif _marcher(e, dt, v):
				e.travaille = true
				e.dir = e.objet.sieges[0].dir
				e.minut -= dt
				if e.minut <= 0.0:
					e.objet.panne = false
					son.emit("repare")
					e.objet = null
					e.travaille = false
		"securite":
			if e.cible_client == null:
				if surveillance() >= 30.0:
					for c in clients:
						if c.repere and c.tricheur and c.doute > 14.0 and c.etat != 3:
							e.cible_client = c
							break
				if _marcher(e, dt, 1.3):
					_promener(e)
			else:
				var c := e.cible_client
				if c.retire or c.etat == 3 or not c.repere:
					e.cible_client = null
				elif e.pos.distance_to(c.pos) < 1.3:
					expulser(c)
					e.cible_client = null
				else:
					e.minut -= dt
					if e.minut <= 0.0:
						e.minut = 0.6
						_aller(e, Vector2i(int(c.pos.x), int(c.pos.y)))
					_marcher(e, dt, 2.8)


func _promener(e: Employe) -> void:
	var l := ailes.keys()
	var a: Vector2i = l[alea.randi() % l.size()]
	var q := a * AILE + Vector2i(alea.randi() % AILE, alea.randi() % AILE)
	if not _reserve.has(q):
		_aller(e, q)


# ---------- fin de nuit ----------

func _finir_nuit() -> void:
	for c in clients:
		_quitter(c)
	clients.clear()
	ouvert = false
	fermeture = false
	for e in employes:
		if e.metier == "technicien":
			e.objet = null
		e.cible_client = null
		e.cible_sale = Vector2i(-1, -1)
		r_nuit.salaires += salaire(e)
	for o in objets:
		r_nuit.entretien += Donnees.objet(o.id).get("entretien", 0) * (1.0 + 0.25 * (o.niveau - 1))
	r_nuit.entretien = roundf((r_nuit.entretien + ailes.size() * 10.0) * (1.0 - tal("comptable")) * Donnees.VILLES[ville].get("entretien", 1.0))
	if dette > 0.0:
		r_nuit.pret = minf(rembours, dette)
		dette -= r_nuit.pret
	argent -= r_nuit.salaires + r_nuit.entretien + r_nuit.pret
	# vol dans la nuit
	var trop := argent - capacite_coffre()
	if trop > 0.0 and chapitre >= 2 and alea.randf() < clampf(0.38 - nb("securite") * 0.07, 0.05, 0.4):
		r_nuit.vol = roundf(minf(trop * 0.12, argent * 0.08))
		argent -= r_nuit.vol
		_declic("vol")
	var recettes: float = r_nuit.machines + r_nuit.tables + r_nuit.services + r_nuit.divers
	r_nuit["total"] = recettes - r_nuit.salaires - r_nuit.entretien - r_nuit.pret
	r_nuit["nuit"] = nuit
	r_nuit["satisfaction"] = r_nuit.humeur / maxf(1.0, r_nuit.sortis)
	_juger_defis()
	# soupçons selon les réglages
	var gourmands := 0
	for o in objets:
		if Donnees.objet(o.id).get("cat") == "jeux" and o.reglage == 2:
			gourmands += 1
	soupcons = clampf(soupcons + gourmands * 1.6 - 3.0, 0.0, 100.0)
	corvo = move_toward(corvo, 0.0, 2.0)
	# moral
	var repos := 0
	for o in objets:
		repos += Donnees.objet(o.id).get("repos", 0) * o.niveau
	for e in employes.duplicate():
		e.moral = clampf(e.moral + [-7.0, -1.0, 5.0][politique] + tal("patron") + minf(6.0, repos * 24.0 / maxf(4.0, employes.size())) - (1.5 if proprete < 60 else 0.0), 0.0, 100.0)
		if e.moral < 12.0 and alea.randf() < 0.35:
			message.emit("%s (%s) a démissionné." % [e.nom, Donnees.METIERS[e.metier].nom], "mal")
			renvoyer(e)
	for l in [pubs, bonus_clients, bonus_bar]:
		for p in l.duplicate():
			p.nuits -= 1
			if p.nuits <= 0:
				l.erase(p)
	stats.record = maxf(stats.record, r_nuit.total)
	stats.meilleur_clients = maxi(stats.meilleur_clients, r_nuit.clients)
	historique.append({"n": nuit, "t": r_nuit.total, "c": r_nuit.clients})
	if historique.size() > 30:
		historique.pop_front()
	# secours : la banque évite l'impasse
	if argent < 0.0:
		var pr := ceilf((-argent + 2500.0) / 1000.0) * 1000.0
		argent += pr
		dette += pr * 1.15
		rembours = maxf(rembours, dette / 12.0)
		r_nuit["secours"] = pr
	nuit += 1
	var r := r_nuit.duplicate()
	verifier_buts()
	tirer_defis()
	nuit_finie.emit(r)


func emprunt_possible() -> float:
	return [4000.0, 9000.0, 20000.0, 45000.0, 90000.0, 150000.0][mini(chapitre, 5)]


func emprunter() -> bool:
	if dette > 0.0:
		return false
	var p := emprunt_possible()
	argent += p
	dette = p * 1.10
	rembours = ceilf(dette / 12.0)
	return true


func rembourser_tout() -> bool:
	if dette <= 0.0 or argent < dette:
		return false
	argent -= dette
	dette = 0.0
	return true


func lancer_pub(i: int) -> bool:
	var p: Dictionary = Donnees.PUBS[i]
	if argent < p.prix or pub_active(i):
		return false
	argent -= p.prix
	pubs.append({"i": i, "effet": p.effet, "nuits": p.nuits, "vip": p.get("vip", false)})
	return true


func pub_active(i: int) -> bool:
	for p in pubs:
		if int(p.i) == i:
			return true
	return false


# ---------- histoire ----------

func valeur_but(b: String) -> float:
	match b:
		"machines": return compte(Donnees.est_machine)
		"tables": return compte(Donnees.est_table)
		"servis": return stats.servis
		"gain_nuit": return maxf(0.0, r_nuit.get("total", 0.0))
		"employes": return employes.size()
		"reputation": return floorf(reputation)
		"ailes": return ailes.size()
		"tricheurs": return stats.tricheurs
		"coffres": return compte(func(i): return i == "coffre")
		"flambeurs": return stats.flambeurs
		"ambiance": return floorf(ambiance)
		"clients_nuit": return r_nuit.clients
		"argent": return argent
	if b.begins_with("objet_"):
		var id := b.trim_prefix("objet_")
		return compte(func(i): return i == id)
	return 0.0


func verifier_buts() -> void:
	if termine:
		return
	var ch: Dictionary = Donnees.CHAPITRES[chapitre]
	for i in ch.buts.size():
		if not buts_faits.has(i) and valeur_but(ch.buts[i][0]) >= ch.buts[i][1]:
			buts_faits.append(i)
			but_atteint.emit(ch.buts[i][2])
	if buts_faits.size() == ch.buts.size():
		buts_faits = []
		argent += ch.prime
		if chapitre == Donnees.CHAPITRES.size() - 1:
			argent -= 500000.0
			termine = true
			reputation = 100.0
		else:
			chapitre += 1
		chapitre_fini.emit(chapitre - 1 if not termine else chapitre)


func tirer_defis() -> void:
	defis = []
	var l := ["clients", "services", "humeur", "gain", "propre", "machines", "sans_refus"]
	if chapitre >= 1 and compte(Donnees.est_table) > 0:
		l.append("tables")
	if chapitre >= 1:
		l.append("tricheur")
	var att := attendus()
	var base := maxf(600.0, historique[-1].t if historique.size() > 0 else 600.0)
	for _i in 3:
		var t: String = l[alea.randi() % l.size()]
		l.erase(t)
		var c := 1.0
		match t:
			"clients": c = ceilf(att * alea.randf_range(0.95, 1.15))
			"services": c = ceilf(att * alea.randf_range(16, 26) / 50.0) * 50.0
			"humeur": c = roundf(clampf(46.0 + reputation * 0.2 + alea.randf_range(-3, 5), 45, 74))
			"gain": c = ceilf(base * alea.randf_range(0.9, 1.35) / 100.0) * 100.0
			"propre": c = [75.0, 85.0, 92.0][alea.randi() % 3]
			"machines": c = ceilf(base * alea.randf_range(0.4, 0.7) / 100.0) * 100.0
			"tables": c = ceilf(base * alea.randf_range(0.3, 0.6) / 100.0) * 100.0
			"sans_refus": c = ceilf(att * alea.randf_range(0.5, 0.75))
		defis.append({"t": t, "cible": c, "prime": 1 if alea.randf() < 0.6 else 2, "fait": false})


func valeur_defi(t: String) -> float:
	match t:
		"clients": return r_nuit.clients
		"services": return r_nuit.services
		"humeur": return r_nuit.humeur / maxf(1.0, r_nuit.sortis)
		"tricheur": return r_nuit.get("tricheurs", 0)
		"gain": return r_nuit.get("total", r_nuit.machines + r_nuit.tables + r_nuit.services + r_nuit.divers)
		"propre": return proprete
		"machines": return r_nuit.machines
		"tables": return r_nuit.tables
		"sans_refus": return r_nuit.contents
	return 0.0


func _juger_defis() -> void:
	var g := 0
	for d in defis:
		if valeur_defi(d.t) >= d.cible:
			d.fait = true
			g += int(d.prime)
			if alea.randf() < tal("trefle"):
				g += 1
	trefles += g
	r_nuit["trefles"] = g
	r_nuit["defis"] = defis.duplicate(true)


func _incident() -> void:
	var l := []
	for v in Donnees.INCIDENTS:
		if v.chap <= chapitre + 1 and v.id != _dernier_inc:
			l.append(v)
	var e: Dictionary = l[alea.randi() % l.size()]
	_dernier_inc = e.id
	incident.emit(e)


func changer_ville(v: int) -> void:
	## Nouvelle partie ailleurs, en gardant talents et trèfles.
	var garde := [talents, trefles + 5, villes_finies]
	if termine and not villes_finies.has(ville):
		villes_finies.append(ville)
	var n := Partie.new()
	n.ville = v
	n.argent = Donnees.VILLES[v].argent
	n.talents = garde[0]
	n.trefles = garde[1]
	n.villes_finies = garde[2]
	n._declics = _declics
	var d := n.en_dict()
	clients.clear()
	ouvert = false
	stats = n.stats
	depuis_dict(d)


func tirer_evenement() -> Dictionary:
	nuits_sans_evt += 1
	if nuit < 3 or alea.randf() > 0.3 + 0.25 * nuits_sans_evt:
		return {}
	var l := []
	for v in Donnees.EVENEMENTS:
		if v.chap > chapitre + 1 or v.id == dernier_evt or (v.get("unique", false) and vus.has(v.id)):
			continue
		var si: String = v.get("si", "")
		if si == "soupcons_haut" and soupcons < 45.0:
			continue
		if si == "corvo_bas" and corvo > -8.0:
			continue
		if si == "moral_bas" and moral_moyen() > 35.0:
			continue
		for _k in (4 if si != "" else 1):
			l.append(v)
	if l.is_empty():
		return {}
	var e: Dictionary = l[alea.randi() % l.size()]
	dernier_evt = e.id
	nuits_sans_evt = 0
	if not vus.has(e.id):
		vus.append(e.id)
	return e


func moral_moyen() -> float:
	if employes.is_empty():
		return 100.0
	var s := 0.0
	for e in employes:
		s += e.moral
	return s / employes.size()


func appliquer(f: Dictionary) -> Array:
	## Applique un choix, renvoie les conséquences lisibles.
	var l := []
	if f.has("argent"):
		argent += f.argent
		l.append(("+" if f.argent > 0 else "") + Donnees.euros(f.argent))
	if f.has("amende"):
		var a := roundf(maxf(500.0, minf(argent * 0.10, soupcons * 120.0)))
		argent -= a
		l.append("Amende : " + Donnees.euros(a))
	if f.has("par_employe"):
		argent += f.par_employe * employes.size()
		l.append(Donnees.euros(f.par_employe * employes.size()))
	if f.has("reputation"):
		reputation = clampf(reputation + f.reputation, 0, 100)
		l.append("Réputation %+d" % f.reputation)
	if f.has("soupcons"):
		soupcons = clampf(soupcons + f.soupcons, 0, 100)
		l.append("Soupçons %+d" % f.soupcons)
	if f.has("corvo"):
		corvo = clampf(corvo + f.corvo, -100, 100)
		l.append("Corvo %+d" % f.corvo)
	if f.has("moral"):
		for e in employes:
			e.moral = clampf(e.moral + f.moral, 0, 100)
		l.append("Moral de l'équipe %+d" % f.moral)
	if f.has("clients"):
		bonus_clients.append({"effet": f.clients, "nuits": f.get("nuits", 1)})
		l.append("Clients %+d %% (%d nuit%s)" % [int(f.clients * 100), f.get("nuits", 1), "s" if f.get("nuits", 1) > 1 else ""])
	if f.has("bar"):
		bonus_bar.append({"effet": f.bar, "nuits": f.nuits})
		l.append("Bar plus rentable (%d nuits)" % f.nuits)
	if f.has("humeur"):
		for c in clients:
			c.humeur = clampf(c.humeur + f.humeur, 0, 100)
		l.append("Humeur de la salle %+d" % f.humeur)
	if f.has("par_client"):
		argent += f.par_client * clients.size()
		r_nuit.divers += f.par_client * clients.size()
		l.append(Donnees.euros(f.par_client * clients.size()))
	if f.has("sale"):
		for _i in f.sale:
			var c := Vector2i(PORTE.x + alea.randi() % 8 - 4, PORTE.y - 1 - alea.randi() % 7)
			if a_nous(c) and not solide.has(c):
				salete[c] = 1.0
		l.append("Du ménage en vue")
	if f.has("pari_panne"):
		var m := objets.filter(func(o): return Donnees.est_machine(o.id) and not o.panne)
		if alea.randf() < f.pari_panne and not m.is_empty():
			for _i in mini(2, m.size()):
				var o: Objet = m[alea.randi() % m.size()]
				o.panne = true
			l.append("Raté ! Des machines ont grillé")
		else:
			l.append("Ça remarche !")
	if f.has("pari_argent"):
		if alea.randf() < 0.5:
			argent += f.pari_argent
			l.append("Gagné ! +" + Donnees.euros(f.pari_argent))
		else:
			argent -= f.pari_argent
			l.append("Perdu. -" + Donnees.euros(f.pari_argent))
	if f.has("pari_rep"):
		var v := 3 if alea.randf() < f.pari_rep else -4
		reputation = clampf(reputation + v, 0, 100)
		l.append(("Il adore ! " if v > 0 else "Il a tout compris. ") + "Réputation %+d" % v)
	if f.has("vigile"):
		if nb("securite") > 0:
			l.append("Calme revenu")
		else:
			reputation = maxf(0.0, reputation - 2.0)
			l.append("Tu n'as pas de vigile... Réputation -2")
	if f.has("perd_croupier"):
		for e in employes:
			if e.metier == "croupier":
				renvoyer(e)
				l.append("%s s'en va" % e.nom)
				break
	if f.has("pari"):
		if alea.randf() < f.pari:
			soupcons = clampf(soupcons - 45.0, 0, 100)
			l.append("Elle ferme les yeux. Soupçons -45")
		else:
			var a := roundf(maxf(1000.0, argent * 0.12))
			argent -= a
			l.append("Elle refuse ! Amende : " + Donnees.euros(a))
	return l


# ---------- sauvegarde ----------

func en_dict() -> Dictionary:
	var lo := []
	for o in objets:
		lo.append([o.id, o.x, o.y, o.r, o.niveau, o.mise, o.reglage, o.panne, o.pot, o.gain_total])
	var le := []
	for e in employes:
		le.append([e.metier, e.nom, e.niveau, e.moral, e.forme])
	var la := []
	for a in ailes:
		la.append([a.x, a.y])
	return {"v": 1, "argent": argent, "reputation": reputation, "soupcons": soupcons, "corvo": corvo, "dette": dette, "rembours": rembours, "nuit": nuit,
		"chapitre": chapitre, "termine": termine, "tapis": tapis, "tapis_acquis": tapis_acquis, "politique": politique, "objets": lo, "employes": le, "ailes": la,
		"pubs": pubs, "bonus_clients": bonus_clients, "bonus_bar": bonus_bar, "stats": stats, "historique": historique, "buts": buts_faits, "vus": vus, "declics": _declics.keys(),
		"total": r_nuit.get("total", 0.0), "sans_evt": nuits_sans_evt, "ville": ville, "talents": talents, "trefles": trefles, "defis": defis, "villes_finies": villes_finies}


func depuis_dict(d: Dictionary) -> void:
	for k in ["argent", "reputation", "soupcons", "corvo", "dette", "rembours"]:
		set(k, float(d[k]))
	nuit = int(d.nuit)
	chapitre = int(d.chapitre)
	termine = d.termine
	tapis = int(d.tapis)
	tapis_acquis = d.tapis_acquis.map(func(v): return int(v))
	politique = int(d.politique)
	ailes.clear()
	for a in d.ailes:
		ailes[Vector2i(int(a[0]), int(a[1]))] = true
	objets.clear()
	for a in d.objets:
		var o := Objet.new()
		o.uid = _uid()
		o.id = a[0]; o.x = int(a[1]); o.y = int(a[2]); o.r = int(a[3]); o.niveau = int(a[4]); o.mise = int(a[5]); o.reglage = int(a[6])
		o.panne = a[7]; o.pot = float(a[8]); o.gain_total = float(a[9])
		_installer(o)
		objets.append(o)
	employes.clear()
	for a in d.employes:
		var e := _creer_employe(a[0])
		e.nom = a[1]; e.niveau = int(a[2]); e.moral = float(a[3]); e.forme = int(a[4])
		employes.append(e)
	pubs = d.pubs
	bonus_clients = d.bonus_clients
	bonus_bar = d.bonus_bar
	for k in stats:
		if d.stats.has(k):
			stats[k] = d.stats[k]
	historique = d.historique
	buts_faits = d.buts.map(func(v): return int(v))
	vus = d.vus
	nuits_sans_evt = int(d.sans_evt)
	ville = int(d.ville)
	talents = {}
	for k in d.talents:
		talents[k] = int(d.talents[k])
	trefles = int(d.trefles)
	defis = d.defis
	villes_finies = d.villes_finies.map(func(v): return int(v))
	salete.clear()
	for k in d.declics:
		_declics[k] = true
	r_nuit["total"] = float(d.total)
	recalculer()
