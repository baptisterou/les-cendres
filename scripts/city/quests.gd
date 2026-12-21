## Quêtes libres de Grisaille : générées à partir de modèles, différentes à chaque fois.
## On les accepte auprès des survivants (camps, marchés, églises) ou des relais radio, et on les fait quand on veut.
extends RefCounted

const GIVERS := ["Maëlle", "Joss", "Vieux Tobin", "Nour", "Basile", "Ondine", "Kerrian", "Pétra", "Anouk", "Ilyès", "Sacha", "Lou"]

const ITEMS := {
	"medicaments": {"name": "médicaments", "from": "pharmacie"},
	"carburant": {"name": "bidons d'essence", "from": "station"},
	"conserves": {"name": "conserves", "from": "jardin"},
}

const FETCH_LINES := [
	"Ma fille a de la fièvre. Il me faut %s, vite.",
	"On n'a plus rien. Ramène-nous %s, je t'en prie.",
	"Si tu trouves %s, la moitié du camp te devra la vie.",
]
const CLEAR_LINES := [
	"Un nid de Calcinés s'est formé près d'ici. Brûle-le.",
	"Ils sortent d'un nid, la nuit. Tant qu'il est là, on ne dort pas.",
]
const DELIVER_LINES := [
	"Ce colis doit arriver avant que la braise refroidisse. Fonce.",
	"Des remèdes pour un autre camp. Ils n'ont pas le temps d'attendre.",
]
const RACE_LINES := [
	"Les Charbonniers parient que personne ne fait le tour en moins d'une minute. Montre-leur.",
	"Une course, à l'ancienne. Les points de passage sont balisés.",
]
const RESCUE_LINES := [
	"Mon frère est coincé dans un immeuble, quelque part par là. Ramène-le.",
	"Une gamine s'est perdue dans les ruines. Trouve-la avant la nuit.",
]
const HUNT_LINES := [
	"Cette nuit, abats %d Calcinés. Ça nous donnera du répit.",
]


## Crée une quête pour un donneur placé en `origin`. `pois` liste les lieux connus du monde.
static func make(rng: RandomNumberGenerator, origin: Vector2, giver_poi: Dictionary) -> Dictionary:
	var giver: String = GIVERS[rng.randi() % GIVERS.size()]
	var roll := rng.randi() % 6
	var q := {"giver": giver, "from": giver_poi.id, "from_p": origin, "done": false, "reward": {"ferraille": rng.randi_range(8, 20), "braise": rng.randi_range(1, 4)}}
	match roll:
		0:
			var keys := ITEMS.keys()
			var item: String = keys[rng.randi() % keys.size()]
			var n := rng.randi_range(2, 4)
			q.merge({"type": "fetch", "item": item, "n": n, "title": "Des %s pour %s" % [ITEMS[item].name, giver],
				"line": FETCH_LINES[rng.randi() % FETCH_LINES.size()] % ("%d %s" % [n, ITEMS[item].name]),
				"goal": "Trouve %d %s (lieu : %s), puis reviens" % [n, ITEMS[item].name, ITEMS[item].from]})
		1:
			q.merge({"type": "clear", "title": "Le nid", "line": CLEAR_LINES[rng.randi() % CLEAR_LINES.size()], "goal": "Détruis le nid de Calcinés le plus proche"})
		2:
			var a := rng.randf() * TAU
			var target := origin + Vector2(cos(a), sin(a)) * rng.randf_range(2500, 4500)
			q.merge({"type": "deliver", "title": "Livraison urgente", "line": DELIVER_LINES[rng.randi() % DELIVER_LINES.size()],
				"goal": "Livre le colis avant la fin du chrono", "target": target, "time": 70.0 + origin.distance_to(target) / 60.0})
			q.reward.ferraille += 10
		3:
			var pts: Array = []
			var p := origin
			for k in 6:
				p += Vector2(640, 0).rotated(rng.randi_range(0, 3) * PI / 2) * rng.randi_range(1, 2)
				pts.append(Vector2(round(p.x / 640.0) * 640.0, round(p.y / 640.0) * 640.0))
			q.merge({"type": "race", "title": "La course des Charbonniers", "line": RACE_LINES[rng.randi() % RACE_LINES.size()],
				"goal": "Passe les 6 points de passage en véhicule", "points": pts, "time": 75.0})
		4:
			var a2 := rng.randf() * TAU
			q.merge({"type": "rescue", "title": "Perdu dans les ruines", "line": RESCUE_LINES[rng.randi() % RESCUE_LINES.size()],
				"goal": "Retrouve le survivant et ramène-le", "target": origin + Vector2(cos(a2), sin(a2)) * rng.randf_range(1500, 2800)})
		5:
			var n2 := rng.randi_range(8, 14)
			q.merge({"type": "hunt", "title": "Chasse de nuit", "line": HUNT_LINES[0] % n2, "goal": "Abats %d Calcinés" % n2, "n": n2, "count": 0})
	return q
