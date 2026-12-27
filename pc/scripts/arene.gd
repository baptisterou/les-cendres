class_name Arene
extends Node3D
## L'arène du stade : cinq rangs d'adversaires, quatre armes à ramasser, trois minutes.
## Le score et les joueurs sont séparés de l'affichage : des pilotes en ligne pourront prendre la place des robots.

const RANGS := [
	{"nom": "Rouille", "n": 3, "adresse": 0.10, "vmax": 13.0}, {"nom": "Bronze", "n": 4, "adresse": 0.30, "vmax": 15.0}, {"nom": "Argent", "n": 5, "adresse": 0.50, "vmax": 17.0},
	{"nom": "Or", "n": 5, "adresse": 0.72, "vmax": 19.0}, {"nom": "Tempête", "n": 6, "adresse": 0.95, "vmax": 21.0},
]
const NOMS := ["Ficelle", "Capitaine", "Mistral", "Boulon", "Sardine", "Tante Huguette", "Zéphyr", "Casserole", "Pépin", "Gribouille", "Ouragan", "Biscotte"]
const COULS := ["marin", "manege", "damier", "sapin", "neon", "ecume", "braise", "rouille"]
const DUREE := 180.0
const BUT := 12

var jeu: Partie
var ouverte := false
var rang := 0
var t := 0.0
var depart := 0.0
var bots: Array[Machine] = []
var naissances: Array[Vector3] = []
var caisses := []                  # {p, n, arme, t}
var arme := "impulsion"
var munitions := -1
var centre := Vector3.ZERO
var _mort_t := {}
var _avant := {}
signal journal(a: String, b: String, arme: String, moi: bool)
signal terminee(gagnee: bool, place: int, classement: Array)
signal decompte(n: int)

func prepare(j: Partie) -> void:
	jeu = j
	var r: Dictionary = Baie.peuple.module("stade").infos.reperes
	var tr: Transform3D = Baie.peuple.poses.stade[0]
	centre = tr * Vector3(0, 10, 0)
	for x in r.naissances:
		naissances.append(jeu.decouvertes._degage(tr * Vector3(x.p[0], x.p[1] + 1.5, x.p[2])))
	for i in r.caisses.size():
		var x: Dictionary = r.caisses[i]
		var a: String = ["rafale", "harpon", "essaim", "soin"][i % 4]
		var n := Node3D.new()
		add_child(n)
		n.global_position = jeu.decouvertes._degage(tr * Vector3(x.p[0], x.p[1] + 1.2, x.p[2]))
		var c: Color = Combat.ARMES[a].coul if a != "soin" else Color(0.4, 1.0, 0.5)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color.BLACK; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = 4.0
		var noir := Borne.metal(Color(0.08, 0.08, 0.09), 0.5, 0.4)
		match a:
			"rafale":
				for k in 3:
					Borne.piece(n, ModeleDrone.cyl(0.09, 0.9), Vector3(cos(k * 2.1) * 0.13, sin(k * 2.1) * 0.13, 0), noir if k else m, Vector3(PI / 2, 0, 0))
			"harpon":
				Borne.piece(n, ModeleDrone.boite(0.12, 0.22, 1.3), Vector3.ZERO, noir)
				Borne.piece(n, ModeleDrone.boite(0.04, 0.10, 1.4), Vector3(0, 0.05, 0), m)
			"essaim":
				for k in 4:
					Borne.piece(n, ModeleDrone.cyl(0.10, 0.6, 0.02), Vector3(-0.15 + (k % 2) * 0.3, -0.15 + (k / 2) * 0.3, 0), m, Vector3(-PI / 2, 0, 0))
			"soin":
				Borne.piece(n, ModeleDrone.boite(0.7, 0.22, 0.22), Vector3.ZERO, m)
				Borne.piece(n, ModeleDrone.boite(0.22, 0.7, 0.22), Vector3.ZERO, m)
		var h := MeshInstance3D.new()
		h.mesh = QuadMesh.new()
		h.material_override = Lueurs.halo_mat(c, 1.6, 1.6)
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(h)
		n.visible = false
		caisses.append({"p": n.global_position, "n": n, "arme": a, "t": 0.0})

func ouvre(r: int) -> void:
	rang = r
	ouverte = true
	t = DUREE
	depart = 3.99
	arme = "impulsion"
	munitions = -1
	jeu.pilote.score = 0
	jeu.pilote.morts = 0
	jeu.pilote.camp = -1                       # chacun pour soi
	jeu.argos.vide()
	jeu.combat.vide()
	var noms := NOMS.duplicate()
	noms.shuffle()
	for i in RANGS[r].n:
		var m := Machine.new()
		add_child(m)
		m.global_position = naissances[(i + 1) % naissances.size()]
		m.camp = -1
		m.vie = 70.0 + r * 8.0
		m.vie_max = m.vie
		m.vmax = RANGS[r].vmax
		m.nerf = 3.0 + r * 0.4
		m.adresse = RANGS[r].adresse
		m.arme = "impulsion"
		m.nom = noms[i]
		m.arene = self
		m.prepare(jeu.combat, Peaux.LISTE[COULS[i % COULS.size()]], 1.7)
		m.detruite.connect(_mort)
		m.set_physics_process(false)
		bots.append(m)
	for c in caisses:
		c.n.visible = true
		c.t = 0.0
	var d := centre - naissances[0]
	jeu.drone.place(naissances[0], atan2(-d.x, -d.z))
	jeu.drone.fige = true
	_mort_t.clear()

func ferme() -> void:
	ouverte = false
	for b in bots:
		b.queue_free()
	bots.clear()
	for c in caisses:
		c.n.visible = false
	jeu.pilote.camp = 0
	jeu.combat.vide()
	jeu.drone.fige = false

func classement() -> Array:
	var l := [{"nom": "Toi", "score": jeu.pilote.score, "morts": jeu.pilote.morts, "moi": true}]
	for b in bots:
		l.append({"nom": b.nom, "score": b.score, "morts": b.morts, "moi": false})
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.score > b.score or a.score == b.score and a.morts < b.morts)
	return l

func _nom(o: Object) -> String:
	return o.nom if o else "Le mur"

func _mort(v: Object, par: Object) -> void:
	if not ouverte:
		return
	if par and par != v:
		par.score += 1
	journal.emit(_nom(par), v.nom, arme if par == jeu.pilote else (par.arme if par is Machine else ""), par == jeu.pilote or v == jeu.pilote)
	if par == jeu.pilote:
		jeu.figures.ajoute("Adversaire abattu", 500, "abattu")
		jeu.sons.joue("banque", 0.6, 1.2)
	if v is Machine:
		_mort_t[v] = 3.0
	if par and par.score >= BUT:
		_finis()

func joueur_mort(par: Object) -> void:
	jeu.pilote.morts += 1
	if par:
		par.score += 1
	journal.emit(_nom(par), "Toi", par.arme if par is Machine else "", true)
	arme = "impulsion"
	munitions = -1
	if par and par.score >= BUT:
		_finis()

func naissance() -> Vector3:
	var m := naissances[0]
	var s := -1.0
	for p in naissances:
		var d := 1e9
		for b in bots:
			if b.en_vie():
				d = minf(d, b.global_position.distance_to(p))
		if jeu.drone.vivant():
			d = minf(d, jeu.drone.global_position.distance_to(p))
		if d > s:
			s = d
			m = p
	return m

func choisis_cible(m: Machine) -> Object:
	var r: Object = null
	var s := 1e9
	for c in jeu.combat.cibles:
		if c == m or not c.en_vie():
			continue
		var d: float = m.global_position.distance_to(c.pos()) * (1.0 if jeu.combat.voit(m.global_position, c.pos()) else 2.2)
		if c == jeu.pilote:
			d *= 1.15 - 0.25 * m.adresse
		if c == m.cible:
			d *= 0.75
		if d < s:
			s = d
			r = c
	return r

## Un robot blessé cherche du soin ; un robot mal armé ramasse ce qui est proche.
func butin(m: Machine) -> Variant:
	for c in caisses:
		if not c.n.visible:
			continue
		var d: float = m.global_position.distance_to(c.p)
		if d < 2.6:
			_prend(c, m)
			return null
		if c.arme == "soin" and m.vie < m.vie_max * 0.45 and d < 70.0 or c.arme != "soin" and m.arme == "impulsion" and d < 26.0:
			return c.p
	return null

func _prend(c: Dictionary, qui: Object) -> void:
	c.n.visible = false
	c.t = 14.0
	Effets.onde(self, c.p, Color(0.8, 1.0, 0.9), 5.0, 0.5)
	jeu.sons.joue_la("cellule", c.p, 0.8)
	if qui == jeu.pilote:
		if c.arme == "soin":
			jeu.drone.coque = jeu.drone.coque_max()
			jeu.annonce.emit("Coque réparée", "")
		else:
			arme = c.arme
			munitions = Combat.ARMES[arme].mun
			jeu.annonce.emit(Combat.ARMES[arme].nom, "%d coups" % munitions)
	elif c.arme == "soin":
		qui.vie = qui.vie_max
	else:
		qui.arme = c.arme
		qui.get_tree().create_timer(16.0, false).timeout.connect(func() -> void:
			if is_instance_valid(qui): qui.arme = "impulsion")

func _finis() -> void:
	if not ouverte or t < -100.0:
		return
	t = -1000.0
	var l := classement()
	var place := 1
	for i in l.size():
		if l[i].moi:
			place = i + 1
	var g := place == 1
	jeu.drone.fige = true
	for b in bots:
		b.set_physics_process(false)
	if g:
		Etat.d.arene.victoires = int(Etat.d.arene.victoires) + 1
		if rang >= int(Etat.d.arene.rang):
			Etat.d.arene.rang = mini(rang + 1, RANGS.size())
	terminee.emit(g, place, l)

func _physics_process(dt: float) -> void:
	if not ouverte or t < -100.0:
		return
	if depart > 0.0:
		var a := int(depart)
		depart -= dt
		if int(depart) != a or depart <= 0.0:
			decompte.emit(maxi(0, int(ceil(depart))))
			jeu.sons.joue("compte" if depart > 0.0 else "depart", 0.8)
		if depart <= 0.0:
			jeu.drone.fige = false
			for b in bots:
				b.set_physics_process(true)
		return
	t -= dt
	jeu.drone.batterie = jeu.drone.autonomie
	if t <= 0.0:
		_finis()
		return
	for m in _mort_t.keys():
		_mort_t[m] -= dt
		if _mort_t[m] <= 0.0:
			_mort_t.erase(m)
			m.releve(naissance())
	var p := jeu.drone.global_position
	for c in caisses:
		if not c.n.visible:
			c.t -= dt
			c.n.visible = c.t <= 0.0
		else:
			c.n.rotation.y += dt * 1.6
			if jeu.drone.vivant() and p.distance_to(c.p) < 2.4:
				_prend(c, jeu.pilote)
	# le stade est fermé par un dôme invisible
	var v := p - centre
	if Vector2(v.x / 74.0, v.z / 58.0).length() > 1.0 or v.y > 46.0:
		jeu.drone.velocity += -v.normalized() * 60.0 * dt
