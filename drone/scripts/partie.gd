class_name Partie
extends Node3D
## Une partie : session de score, course, évasion, traque ou balade.

signal finie(bilan: Dictionary)
signal message(titre: String, sous: String, duree: float)
signal sous_titre(texte: String)
signal defi_change

enum { SESSION, COURSE, TRAQUE, BALADE, PISTE }

const DUREE_SESSION := 150.0

var jeu: Node            # Principal
var carte: Carte
var drone: Drone
var figures: Figures
var sons: Sons
var nom := "sanatorium"
var genre := SESSION
var course := 0
var infos := {}
var temps := 0.0
var batterie := DUREE_SESSION
var lancee := false
var terminee := false
var compte := 3.0
var defi := {}
var defi_attente := 6.0
var defis_reussis := 0
var portes: Array = []
var porte := 0
var manquees := 0
var chemin := PackedVector3Array()
var vitres: Array[Vitre] = []
var nb_vitres := 0
var nouveaux_passages: Array[String] = []
var passages_faits: Array[String] = []
var reussis: Array[String] = []
var cellules: Array = []
var echos: Array = []
var chasseur: Traqueur
var trace: Array = []           # fantôme en cours d'enregistrement
var fantome: Array = []
var hors := 0.0
var piste: Piste
var metres := 0.0
var depose := false
var neufs_lieux := 0
var _iris: ModeleDrone
var danger := 0.0
var fantome_ecart := 0.0
var _noeuds_portes: Array = []
var _passage_t := {}
var _signal: Node3D
var _fantome_n: ModeleDrone
var _fil: MeshInstance3D
var _acc := 0.0
var _mat_lueur := {}

func prepare() -> void:
	infos = Donnees.C[nom]
	portes.clear(); _noeuds_portes.clear(); porte = 0; manquees = 0
	temps = 0.0; batterie = DUREE_SESSION; terminee = false; lancee = false; compte = 3.0
	nb_vitres = 0; passages_faits.clear(); nouveaux_passages.clear(); reussis.clear()
	defi = {}; defi_attente = 7.0; defis_reussis = 0
	trace.clear(); fantome = []; hors = 0.0; danger = 0.0
	figures.remise()
	figures.actif = true
	drone.fige = true
	drone.turbo_gratuit = genre == BALADE
	drone.solide = genre == BALADE
	var dep: Vector3 = infos.depart
	var cap: float = infos.cap
	if genre == COURSE or genre == TRAQUE:
		var c: Dictionary = Donnees.parcours(nom)[course]
		chemin = c.chemin
		if genre == COURSE:
			dep = chemin[0]
			var d := chemin[mini(6, chemin.size() - 1)] - dep
			cap = atan2(-d.x, -d.z)
			_pose_portes(c.portes)
			var cle := "%s_%d" % [nom, course]
			if Carnet.d.fantomes.has(cle):
				fantome = Carnet.d.fantomes[cle]
				_fantome_n = ModeleDrone.new()
				add_child(_fantome_n)
				var s: Dictionary = Drone.MODELES[Carnet.d.drone].duplicate()
				s.led = Color(0.4, 0.7, 1.0)
				_fantome_n.construis(s, carte)
	if genre == PISTE:
		piste = Piste.new()
		piste.partie = self
		piste.drone = drone
		add_child(piste)
		piste.prepare(course)
		dep = piste.depart()[0]
		cap = piste.depart()[1]
	if genre == SESSION:
		_pose_cellules()
	_pose_vitres()
	_pose_echos()
	drone.place(dep, cap)
	if zen():
		compte = 0.6
	if genre == BALADE and int(Carnet.d.piste) >= Chapitres.L.size():      # l'histoire finie, elle vole avec toi
		_iris = ModeleDrone.new()
		add_child(_iris)
		_iris.construis({"teinte": Color(0.70, 0.72, 0.74), "led": Color(1.0, 0.45, 0.75), "taille": 1.25}, carte)
		halo(Vector3.ZERO, Color(1.0, 0.45, 0.75), 1.5, 1.0, _iris)
	if genre == TRAQUE or (genre == COURSE and Donnees.parcours(nom)[course].evasion):
		lache_traqueur()

func lueur(t: Color, f: float, g: int, ph := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/lueur.gdshader")
	m.set_shader_parameter("teinte", t)
	m.set_shader_parameter("force", f)
	m.set_shader_parameter("genre", g)
	m.set_shader_parameter("phase", ph)
	return m

func halo(p: Vector3, t: Color, taille: float, f := 1.0, parent: Node3D = null) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * taille
	i.mesh = q
	i.material_override = lueur(t, f, 1)
	i.position = p
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else self).add_child(i)
	return i

# ------------------------------------------------------------ mise en place
func _pose_portes(l: Array) -> void:
	portes = l
	for i in l.size():
		var g: Dictionary = l[i]
		var n := Node3D.new()
		add_child(n)
		n.position = g.p
		n.look_at(g.p + g.d, Vector3.UP if absf(g.d.y) < 0.95 else Vector3.RIGHT)
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * g.t * 2.0
		mi.mesh = q
		mi.material_override = lueur(infos.accent, 1.0, 2, i * 0.13)
		n.add_child(mi)
		_noeuds_portes.append(mi)
	_fil = MeshInstance3D.new()
	_fil.mesh = ImmediateMesh.new()
	_fil.material_override = lueur(infos.accent, 0.9, 3)
	_fil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_fil)
	_maj_portes()

func _maj_portes() -> void:
	for i in _noeuds_portes.size():
		var k := i - porte
		_noeuds_portes[i].visible = k >= 0 and k < 4
		var m: ShaderMaterial = _noeuds_portes[i].material_override
		m.set_shader_parameter("force", [2.6, 1.0, 0.55, 0.3][clampi(k, 0, 3)])
		m.set_shader_parameter("teinte", Color(0.25, 1.0, 0.78) if k == 0 else infos.accent)

func _dessine_fil() -> void:
	var im := _fil.mesh as ImmediateMesh
	im.clear_surfaces()
	if porte >= portes.size():
		return
	var a := 0 if porte == 0 else int(portes[porte - 1].i)
	var b: int = portes[mini(porte + 1, portes.size() - 1)].i
	# le fil part du point du chemin le plus proche du drone
	var p := drone.global_position
	var k := a
	var m := 1e9
	for i in range(a, b + 1):
		var d := chemin[i].distance_squared_to(p)
		if d < m:
			m = d; k = i
	b = mini(b, k + 42)
	if b - k < 2:
		return
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var cam := drone.cam.global_position
	for i in range(k + 1, b + 1):
		var q := chemin[i] + Vector3.DOWN * 0.28
		var t := (chemin[mini(i + 1, chemin.size() - 1)] - chemin[i - 1]).normalized()
		var x := t.cross((q - cam).normalized()).normalized() * 0.035
		var al := smoothstep(0.0, 5.0, float(i - k)) * (1.0 - float(i - k) / 43.0) * (0.35 + 0.65 * pow(0.5 + 0.5 * sin(i * 0.8 - Time.get_ticks_msec() * 0.018), 3.0))
		im.surface_set_color(Color(1, 1, 1, al * 0.8))
		im.surface_set_uv(Vector2(0, 0))
		im.surface_add_vertex(q - x)
		im.surface_set_color(Color(1, 1, 1, al * 0.8))
		im.surface_set_uv(Vector2(0, 1))
		im.surface_add_vertex(q + x)
	im.surface_end()

func _pose_vitres() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/verre.gdshader")
	carte.regle(m)
	for t in carte.infos.vitres:
		var v := Vitre.new()
		add_child(v)
		v.pose(Vector3(t[0], t[1], t[2]), Vector2(t[3], t[4]), t[5], m)
		v.brisee.connect(_sur_vitre)
		vitres.append(v)

## Cellules d'énergie semées le long des chemins connus : elles rallongent la session et montrent les bons coins.
func _pose_cellules() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(nom)
	var pos: Array[Vector3] = []
	for c in Donnees.parcours(nom):
		var i := 12
		while i < c.chemin.size() - 4:
			var p: Vector3 = c.chemin[i]
			var ok := true
			for q in pos:
				if q.distance_to(p) < 13.0:
					ok = false
			if ok:
				pos.append(p)
			i += rng.randi_range(9, 17)
	for p in pos:
		var n := Node3D.new()
		add_child(n)
		n.position = p
		var mi := MeshInstance3D.new()
		var b := CapsuleMesh.new()
		b.radius = 0.09; b.height = 0.34; b.radial_segments = 12; b.rings = 4
		mi.mesh = b
		mi.material_override = lueur(Color(0.30, 1.0, 0.70), 2.0, 0)
		n.add_child(mi)
		halo(Vector3.ZERO, Color(0.2, 1.0, 0.65), 1.7, 0.9, n)
		cellules.append({"n": n, "t": 0.0})

func _pose_echos() -> void:
	var pris: Array = Carnet.liste("echos", nom)
	for i in infos.echos.size():
		if i in pris and genre != BALADE:
			continue
		if genre != SESSION and genre != BALADE:
			continue
		var p := Donnees.v(infos.echos[i].p)
		var n := Node3D.new()
		add_child(n)
		n.position = p
		var mi := MeshInstance3D.new()
		mi.mesh = ModeleDrone.boite(0.22, 0.14, 0.10)
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/mobile.gdshader")
		carte.regle(m)
		m.set_shader_parameter("teinte", Color(0.75, 0.32, 0.14))
		mi.material_override = m
		n.add_child(mi)
		var h := halo(Vector3(0, 0.12, 0), Color(1.0, 0.42, 0.18), 1.5, 1.3, n)
		echos.append({"i": i, "p": p, "n": n, "h": h})

# ------------------------------------------------------------ déroulé
func _process(dt: float) -> void:
	if terminee or drone == null:
		return
	if not lancee:
		var av := ceili(compte)
		compte -= dt
		if ceili(compte) != av and compte > 0.0 and not zen():
			sons.joue("compte")
		if compte <= 0.0:
			lancee = true
			drone.fige = false
			sons.joue("depart", 0.4 if zen() else 1.0)
			if piste:
				message.emit(Chapitres.L[course].nom.to_upper(), "Chapitre %d" % (course + 1), 2.0)
				piste.commence()
			elif genre != BALADE:
				message.emit("VOLE !", "", 0.7)
		elif av == 3 and compte > 2.95:
			sons.joue("compte")
		if _fil:
			_dessine_fil()
		return
	temps += dt
	var p := drone.global_position
	if drone.vivant():
		metres += drone.velocity.length() * dt
	if piste:
		piste.avance(dt, p)
		if terminee:
			return
	_lieux(p)
	_compagne(dt)
	match genre:
		SESSION:
			batterie -= dt
			if batterie < 10.0 and int(batterie + dt) != int(batterie):
				sons.joue("alarme", 0.6)
			if batterie <= 0.0 and figures.points == 0:
				batterie = 0.0
				termine()
				return
			batterie = maxf(batterie, 0.0)
			_defis(dt, p)
		COURSE:
			_course(dt, p)
	_ramasse(dt, p)
	_passages(p)
	_echos(p)
	_limites(dt, p)
	var ener := 0.0 if genre == BALADE else (0.75 if genre == PISTE else 1.0)
	sons.couches(1.0, clampf(drone.velocity.length() / 9.0 + figures.mult * 0.12, 0.0, 1.0) * ener if drone.vivant() else 0.0, 1.0 if figures.en_flow else clampf((figures.mult - 5) * 0.09, 0.0, 0.6))

func _limites(dt: float, p: Vector3) -> void:
	var l: Array = carte.infos.limite
	var a := Carte.v3(l[0])
	var b := Carte.v3(l[1])
	if p.x < a.x or p.y < a.y or p.z < a.z or p.x > b.x or p.y > b.y or p.z > b.z:
		hors += dt * 0.55
		if hors > 1.0:
			hors = 0.0
			drone.detruis()
	else:
		hors = maxf(0.0, hors - dt * 1.5)

func _ramasse(dt: float, p: Vector3) -> void:
	for c in cellules:
		var n: Node3D = c.n
		if c.t > 0.0:
			c.t -= dt
			if c.t <= 0.0:
				n.visible = true
			continue
		n.rotation.y += dt * 2.5
		if n.position.distance_squared_to(p) < 1.7:
			c.t = 40.0
			n.visible = false
			batterie = minf(DUREE_SESSION, batterie + 6.0)
			drone.energie = minf(100.0, drone.energie + 35.0)
			figures.ajoute("Cellule", 60, "Cellule")
			sons.joue("cellule", 0.8, 1.0 + minf(0.5, figures.mult * 0.03))

func _passages(p: Vector3) -> void:
	for i in infos.passages.size():
		var g: Dictionary = infos.passages[i]
		var da := Donnees.v(g.a).distance_to(p)
		var db := Donnees.v(g.b).distance_to(p)
		for k in 2:
			var d0 := da if k == 0 else db
			var d1 := db if k == 0 else da
			var cle: int = i * 2 + k
			if d0 < g.r:
				_passage_t[cle] = temps
			elif d1 < g.r and _passage_t.has(cle):
				var ok: bool = temps - _passage_t[cle] < g.t
				_passage_t.erase(cle)
				if ok:
					_passage_t.erase(i * 2 + 1 - k)
					_sur_passage(g)
					break

func _sur_passage(g: Dictionary) -> void:
	var l: Array = Carnet.liste("passages", nom)
	var neuf: bool = not (g.nom in l)
	if neuf:
		l.append(g.nom)
		nouveaux_passages.append(g.nom)
		Carnet.sauve()
	if not (g.nom in passages_faits):
		passages_faits.append(g.nom)
	figures.ajoute("« %s »" % g.nom, g.pts * (1.6 if neuf else 1.0), "passage_" + g.nom)
	message.emit(g.nom.to_upper(), "Passage secret découvert" if neuf else "Passage secret", 1.8)
	sons.joue("banque", 0.7, 1.1)

func _echos(p: Vector3) -> void:
	for e in echos:
		if e.n and e.p.distance_to(p) < 2.6 and drone.vivant():
			e.n.queue_free()
			e.n = null
			var l: Array = Carnet.liste("echos", nom)
			if not (e.i in l):
				l.append(e.i)
				Carnet.sauve()
			sons.joue("echo", 0.9)
			figures.ajoute("Écho d'Iris", 400, "echo_%d" % e.i)
			sous_titre.emit(infos.echos[e.i].texte)

func echo_proche() -> Dictionary:
	var r := {}
	var m := 1e9
	for e in echos:
		if e.n:
			var d: float = e.p.distance_to(drone.global_position)
			if d < m:
				m = d
				r = {"p": e.p, "d": d}
	return r

func _sur_vitre(_v: Vitre) -> void:
	nb_vitres += 1
	figures.ajoute("Bris de vitre", 220, "vitre")
	sons.joue(["verre0", "verre1"].pick_random(), 0.9, randf_range(0.9, 1.15))
	sons.vibre(40, 0.6)
	drone.secousse = maxf(drone.secousse, 0.45)
	if piste:
		piste.vitre_brisee()
	if defi.get("type", "") == "vitre":
		_reussit_defi()

# ------------------------------------------------------------ défis éclair
func _defis(dt: float, p: Vector3) -> void:
	if defi.is_empty():
		defi_attente -= dt
		if defi_attente <= 0.0 and batterie > 12.0:
			_nouveau_defi(p)
		return
	defi.t -= dt
	if defi.type == "signal":
		if defi.p.distance_to(p) < 3.2:
			_reussit_defi()
			return
	elif defi.type == "combo" and figures.mult >= defi.n:
		_reussit_defi()
		return
	elif defi.type == "vitesse":
		if drone.velocity.length() > 20.0:
			defi.fait += dt
		if defi.fait > 3.0:
			_reussit_defi()
			return
	if defi.t <= 0.0:
		message.emit("RATÉ", "", 0.8)
		sons.joue("perdu", 0.4)
		_fin_defi(8.0)

func _nouveau_defi(p: Vector3) -> void:
	var r := randf()
	if r < 0.55:
		# un point du réseau de chemins, à bonne distance en vol
		var choix := []
		for c in Donnees.parcours(nom):
			var k := -1
			var m := 14.0
			for i in c.chemin.size():
				var d: float = c.chemin[i].distance_to(p)
				if d < m:
					m = d; k = i
			if k < 0:
				continue
			for s in [-1, 1]:
				var l := 0.0
				var i := k
				while l < 75.0 and i + s >= 0 and i + s < c.chemin.size():
					l += c.chemin[i].distance_to(c.chemin[i + s])
					i += s
				if l > 38.0:
					choix.append([c.chemin[i], l])
		if not choix.is_empty():
			var c = choix.pick_random()
			defi = {"type": "signal", "p": c[0], "t": 5.0 + c[1] / 8.5, "texte": "Rejoins le signal", "pts": 700}
			_signal = Node3D.new()
			add_child(_signal)
			_signal.position = c[0]
			halo(Vector3.ZERO, Color(1.0, 0.36, 0.62), 5.0, 2.2, _signal)
			halo(Vector3.ZERO, Color(1.0, 0.7, 0.85), 1.4, 3.0, _signal)
	if defi.is_empty():
		var l := [
			{"type": "figure", "cle": "flip_droite", "t": 9.0, "texte": "Tonneau droit, vite !", "pts": 350},
			{"type": "figure", "cle": "flip_gauche", "t": 9.0, "texte": "Tonneau gauche, vite !", "pts": 350},
			{"type": "figure", "cle": "flip_avant", "t": 9.0, "texte": "Flip avant, vite !", "pts": 350},
			{"type": "figure", "cle": "vrille", "t": 11.0, "texte": "Vrille à 360", "pts": 450},
			{"type": "figure", "cle": "Rase-mottes", "t": 13.0, "texte": "Rase-mottes", "pts": 500},
			{"type": "figure", "cle": "Frôlement", "t": 13.0, "texte": "Frôle un mur", "pts": 500},
			{"type": "combo", "n": maxi(5, figures.mult + 4), "t": 16.0, "texte": "Enchaîne %d figures" % maxi(5, figures.mult + 4), "pts": 800},
			{"type": "vitesse", "fait": 0.0, "t": 14.0, "texte": "Turbo : 3 s à fond", "pts": 500}]
		if nb_vitres < vitres.size():
			l.append({"type": "vitre", "t": 16.0, "texte": "Brise une vitre", "pts": 600})
		defi = l.pick_random()
	defi.duree = defi.t
	sons.joue("balise", 0.8)
	message.emit("DÉFI", defi.texte, 1.6)
	defi_change.emit()

func figure_faite(cle: String) -> void:
	if piste:
		piste.figure_faite(cle)
	if defi.get("type", "") == "figure" and defi.cle == cle:
		_reussit_defi()

func _reussit_defi() -> void:
	var pts: float = defi.pts
	defis_reussis += 1
	batterie = minf(DUREE_SESSION, batterie + 10.0)
	_fin_defi(5.0)
	figures.ajoute("Défi réussi", pts, "defi")
	message.emit("DÉFI RÉUSSI", "+10 s de batterie", 1.3)
	sons.joue("porte", 0.9)

func _fin_defi(attente: float) -> void:
	defi = {}
	defi_attente = attente
	if _signal:
		_signal.queue_free()
		_signal = null
	defi_change.emit()

# ------------------------------------------------------------ course
func _course(dt: float, p: Vector3) -> void:
	_acc += dt
	if _acc >= 0.1:
		_acc -= 0.1
		trace.append_array([snappedf(p.x, 0.01), snappedf(p.y, 0.01), snappedf(p.z, 0.01), snappedf(drone.cap, 0.01)])
	_dessine_fil()
	if _fantome_n and fantome.size() >= 8:
		var k := temps * 10.0
		var i := mini(int(k), fantome.size() / 4 - 2)
		var f := minf(1.0, k - i)
		var a := Vector3(fantome[i * 4], fantome[i * 4 + 1], fantome[i * 4 + 2])
		var b := Vector3(fantome[i * 4 + 4], fantome[i * 4 + 5], fantome[i * 4 + 6])
		_fantome_n.position = a.lerp(b, f)
		_fantome_n.rotation.y = lerp_angle(fantome[i * 4 + 3], fantome[i * 4 + 7], f)
		_fantome_n.tourne(0.8, dt)
		_fantome_n.visible = _fantome_n.position.distance_to(p) > 1.2
	if porte < portes.size():
		var g: Dictionary = portes[porte]
		var r: Vector3 = p - g.p
		var av: float = r.dot(g.d)
		if r.length() < g.t + 1.0 and av > -0.6:
			porte += 1
			if chasseur:
				chasseur.retard = minf(6.5, chasseur.retard + 0.3)
			figures.ajoute("Porte", 40, "porte")
			sons.joue("porte", 0.7, 1.0 + 0.5 * porte / portes.size())
			_maj_portes()
			if porte == portes.size():
				termine()
		elif porte < portes.size() - 1 and _depasse(p, g):
			porte += 1      # manquée : on ne fait jamais demi-tour, mais ça coûte
			manquees += 1
			temps += 2.0
			message.emit("+2 s", "porte manquée", 0.9)
			sons.joue("perdu", 0.5, 1.3)
			_maj_portes()

## Vrai quand le drone suit déjà le chemin nettement après cette porte.
func _depasse(p: Vector3, g: Dictionary) -> bool:
	if (p - g.p).dot(g.d) < 1.0 and p.distance_to(g.p) < 7.0:
		return false
	var a: int = g.i
	var m := 3.2 * 3.2
	var k := -1
	for i in range(maxi(0, a - 10), mini(chemin.size(), a + 24)):
		var d := chemin[i].distance_squared_to(p)
		if d < m:
			m = d; k = i
	return k > a + 5

func porte_suivante() -> Dictionary:
	return portes[porte] if porte < portes.size() else {}

# ------------------------------------------------------------ fin
func attrape() -> void:
	if piste:
		piste.rate("ATTRAPÉ")
		return
	drone.detruis()
	drone.fige = true
	message.emit("ATTRAPÉ", "", 1.5)
	termine(false)

func termine(gagne := true) -> void:
	if terminee:
		return
	figures.encaisse()
	terminee = true
	drone.fige = true
	drone.velocity *= 0.2
	var b := {"genre": genre, "score": figures.score, "temps": temps, "combo": figures.meilleur_combo, "chaine": figures.plus_longue, "figures": figures.nb_figures,
		"gagne": gagne, "neufs": [], "passages": nouveaux_passages.duplicate(), "record": false, "medaille": 0, "defis": defis_reussis}
	var cle := "%s_%d" % [nom, course]
	var xp := 0
	match genre:
		PISTE:
			b.neuf = course >= int(Carnet.d.piste)
			xp = 350 if b.neuf else 60
			Carnet.d.piste = maxi(Carnet.d.piste, course + 1)
		SESSION:
			var av: int = Carnet.d.scores.get(nom, 0)
			b.ancien = av
			b.record = figures.score > av
			xp = mini(260, 40 + int(sqrt(float(figures.score)) / 3.0))
			if b.record:
				Carnet.d.scores[nom] = figures.score
			var et: Array = Carnet.liste("etoiles", nom)
			for o in infos.objectifs:
				if not (o.id in et) and _atteint(o):
					et.append(o.id)
					b.neufs.append(o)
		COURSE:
			if gagne:
				var av: float = Carnet.d.temps.get(cle, 0.0)
				b.ancien = av
				b.record = av <= 0.0 or temps < av
				xp = 90 + (80 if b.record else 0)
				if b.record:
					Carnet.d.temps[cle] = temps
					Carnet.d.fantomes[cle] = trace.duplicate()
				var o := Donnees.or_de(nom, course)
				b.medaille = 3 if temps <= o * 0.8 else (2 if temps <= o else 1)
		TRAQUE:
			var av: float = Carnet.d.traque.get(nom, 0.0)
			b.ancien = av
			b.record = temps > av
			xp = mini(200, int(temps * 2.0))
			if b.record:
				Carnet.d.traque[nom] = temps
	b.liste = []
	for c in figures.bilan:
		if Figures.NOMS.has(c):
			b.liste.append([Figures.NOMS[c], figures.bilan[c]])
	var ps := 0
	for c in figures.bilan:
		if c.begins_with("passage_"):
			ps += figures.bilan[c]
	if ps > 0:
		b.liste.append(["Passages secrets", ps])
	b.liste.sort_custom(func(x, y): return x[1] > y[1])
	b.xp = range_(xp + 120 * b.neufs.size())
	finie.emit(b)

## Garde ce que le vol a rapporté. Appelé aussi quand on quitte en route : rien n'est perdu.
func range_(xp := 0) -> Dictionary:
	if depose:
		return {}
	depose = true
	for c in figures.bilan:
		if Figures.NOMS.has(c):
			Carnet.d.totaux[c] = Carnet.d.totaux.get(c, 0) + figures.bilan[c]
	var r := Progres.depose(figures.bilan, metres, xp + 80 * neufs_lieux + 100 * nouveaux_passages.size())
	Carnet.sauve()
	return r

func zen() -> bool:
	return genre == BALADE or genre == PISTE

# ------------------------------------------------------------ lieux, traqueur, compagne
func _lieux(p: Vector3) -> void:
	if genre != BALADE and genre != PISTE:
		return
	var pris: Array = Carnet.liste("lieux", nom)
	for l in Chapitres.LIEUX[nom]:
		if not (l[0] in pris) and Vector3(l[1], l[2], l[3]).distance_to(p) < l[4]:
			pris.append(l[0])
			neufs_lieux += 1
			message.emit(l[0], "lieu découvert · %d / %d" % [pris.size(), Chapitres.LIEUX[nom].size()], 2.6)
			sons.joue("flow_fin", 0.45, 1.2)

func lache_traqueur() -> void:
	chasseur = Traqueur.new()
	chasseur.partie = self
	chasseur.course = genre != TRAQUE
	add_child(chasseur)
	chasseur.prepare(drone, carte)
	if piste:
		chasseur.retard = 5.5
		message.emit("ARGOS T'A REPÉRÉ", "", 1.6)

func retire_traqueur() -> void:
	if chasseur:
		chasseur.queue_free()
		chasseur = null
		danger = 0.0

func vitre_proche(p: Vector3) -> Vector3:
	var r := Vector3.INF
	var m := 1e9
	for v in vitres:
		if is_instance_valid(v) and not v.is_queued_for_deletion() and v.entiere():
			var d := v.global_position.distance_to(p)
			if d < m:
				m = d; r = v.global_position
	return r

## Elle suit ta trace, deux secondes derrière, un peu au-dessus.
func _compagne(dt: float) -> void:
	if _iris == null:
		return
	var h := drone.historique
	if h.size() < 14:
		_iris.visible = false
		return
	_iris.visible = true
	var c: Vector3 = h[h.size() - 12][0] + Vector3.UP * 0.25
	var p := _iris.global_position.lerp(c, 1.0 - exp(-4.0 * dt)) if _iris.global_position.distance_to(c) < 25.0 else c
	_iris.global_position = p
	var a := drone.global_position - p
	if a.length() > 1.0:
		_iris.basis = Basis.looking_at(a.normalized(), Vector3.UP if absf(a.normalized().y) < 0.95 else Vector3.RIGHT).scaled(Vector3.ONE * 1.25)
	_iris.tourne(0.8, dt)

func _atteint(o: Dictionary) -> bool:
	match o.type:
		"score": return figures.score >= o.v
		"combo": return figures.meilleur_combo >= o.v
		"passages": return passages_faits.size() >= o.v
		"vitres": return nb_vitres >= o.v
		"figure": return figures.bilan.get(o.cle, 0) >= o.v
		"echos": return Carnet.liste("echos", nom).size() >= o.v
	return false
