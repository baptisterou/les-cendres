class_name Quadri
## Un quadricoptère réel : quatre moteurs qui montent en régime, un poids, une inertie, l'air qui freine.
## Rien d'autre que la poussée des moteurs, la gravité et l'air ne fait bouger le drone.
## Repère du drone : -Z devant, +Y vers les hélices, +X à droite.

const G := 9.81
const PAS := 4                 # sous-pas par image physique : 480 Hz
const GAIN_ATT := 17.0         # assiette voulue -> vitesse de rotation
const GAIN_TAUX := 60.0        # vitesse de rotation voulue -> couple
const TAUX_MAX := 24.0         # rad/s, environ 1400 °/s comme un drone FPV
# place des moteurs : roulis, tangage, sens de l'hélice (lacet)
const BRAS := [Vector3(1, 1, 1), Vector3(-1, 1, -1), Vector3(-1, -1, 1), Vector3(1, -1, -1)]

var masse := 0.65              # kg
var force_max := 7.5           # poussée totale / poids
var inertie := Vector3(0.0036, 0.0062, 0.0042)   # kg.m²
var bras := 0.078              # m, distance d'un moteur à l'axe
var montee := 0.028            # s, temps de réponse d'un moteur
var k_air := 0.011             # traînée du corps (1/m)
var k_helice := 0.16           # traînée des hélices (1/s)
var rayon_helice := 0.064

var corps := Quaternion.IDENTITY
var avant_ := Quaternion.IDENTITY     # au pas précédent, pour l'affichage
var om := Vector3.ZERO         # rad/s, repère du drone
var moteurs := PackedFloat32Array([0.2, 0.2, 0.2, 0.2])   # poussée de chacun, 0..1
var air := Vector3.ZERO        # vent
var brasse := false            # manuel seulement : l'air déjà brassé secoue le drone en descente
var sol := 9.0                 # m sous le drone
var plafond := 9.0
var surtension := 1.0          # turbo
var _alea := 0.0

func regle(s: Dictionary) -> void:
	masse = s.masse
	force_max = s.force
	var e: float = s.masse / 0.65 * pow(s.taille, 2.0)
	inertie = Vector3(0.0036, 0.0062, 0.0042) * e
	bras = 0.078 * s.taille
	rayon_helice = 0.064 * s.taille
	montee = 0.028 * s.taille
	k_air = s.air

func remise(c: float) -> void:
	corps = Quaternion(Vector3.UP, c)
	avant_ = corps
	om = Vector3.ZERO
	for i in 4:
		moteurs[i] = 1.0 / force_max

func haut() -> Vector3:
	return Basis(corps).y

## Accélération maximale que donnent les moteurs, en m/s².
func pousse_max() -> float:
	return force_max * G * surtension

## Vitesse de rotation pour rejoindre une assiette.
func vers(cible: Quaternion) -> Vector3:
	var e := (corps.inverse() * cible).normalized()
	if e.w < 0.0:
		e = -e
	return Vector3(e.x, e.y * 0.6, e.z) * 2.0 * GAIN_ATT

## Avance d'une image. `taux` : rotation voulue (repère du drone), `pousse` : poussée voulue en m/s².
## Rend la nouvelle vitesse.
func pas(dt: float, taux: Vector3, pousse: float, v: Vector3) -> Vector3:
	avant_ = corps
	taux = taux.limit_length(TAUX_MAX)
	var h := dt / PAS
	var mx := pousse_max()
	var lisse := 1.0 - exp(-h / montee)
	# couple d'un moteur à fond, ramené en accélération angulaire
	var f1 := masse * mx * 0.25
	var kr := f1 * bras / inertie.z
	var kt := f1 * bras / inertie.x
	var kl := f1 * 0.016 / inertie.y
	# l'effet de sol porte le drone, et l'air qu'il a déjà brassé le secoue en descente
	var es := 1.0
	var up := haut()
	if up.y > 0.4:
		es += 0.9 * pow(clampf(1.0 - sol / (rayon_helice * 7.0), 0.0, 1.0), 2.0) + 0.5 * pow(clampf(1.0 - plafond / (rayon_helice * 6.0), 0.0, 1.0), 2.0)
	var remous := clampf((-v.dot(up) - 2.5) * 0.22, 0.0, 1.0) * clampf(1.6 - v.length() * 0.06, 0.0, 1.0)
	for n in PAS:
		var c := clampf(pousse / (mx * es), 0.0, 1.0)
		var e := (taux - om) * GAIN_TAUX
		var r := e.z / (4.0 * kr)
		var t := e.x / (4.0 * kt)
		var l := clampf(e.y / (4.0 * kl), -0.22, 0.22)
		# le mélangeur garde toujours de quoi tourner, quitte à changer un peu la poussée
		var am := absf(r) + absf(t) + absf(l)
		var ech := minf(1.0, 0.5 / maxf(am, 1e-4))
		r *= ech; t *= ech; l *= ech; am *= ech
		c = clampf(c, minf(am, 0.5), 1.0 - minf(am, 0.5))
		var s := 0.0
		var couple := Vector3.ZERO
		for i in 4:
			var b: Vector3 = BRAS[i]
			var u := clampf(c + r * b.x + t * b.y + l * b.z, 0.0, 1.0)
			moteurs[i] += (u - moteurs[i]) * lisse
			var p := moteurs[i]
			s += p
			couple += Vector3(p * b.y * kt, p * b.z * kl, p * b.x * kr)
		if remous > 0.0 and brasse:
			_alea = _alea * 0.9 + randf_range(-1.0, 1.0)
			couple += Vector3(_alea, 0, randf_range(-3.0, 3.0)) * remous * 26.0
		# effet gyroscopique du corps (Euler), puis frottement de l'air
		var li := om * inertie
		couple -= om.cross(li) / inertie
		om += (couple - om * 0.5) * h
		var al := om.length()
		if al > 1e-5:
			corps = (corps * Quaternion(om / al, al * h)).normalized()
		up = haut()
		var rel := v - air
		var plan := rel - up * rel.dot(up)
		v += (up * (s * 0.25 * mx * es) + Vector3.DOWN * G - rel * rel.length() * k_air - plan * k_helice) * h
	return v

## Traînée subie à cette vitesse : l'assistance la compense d'avance.
func trainee(v: Vector3) -> Vector3:
	var rel := v - air
	return rel * rel.length() * k_air + rel * k_helice

func regime() -> float:
	return (moteurs[0] + moteurs[1] + moteurs[2] + moteurs[3]) * 0.25

## Le choc fait basculer le drone ; ses moteurs le rattrapent.
func bouscule(n: Vector3, v: Vector3, f: float) -> void:
	om += corps.inverse() * (n.cross(v)).limit_length(1.0) * f
