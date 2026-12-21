## Campagne : chapitres, missions et quêtes. Tout est en données pour en ajouter facilement.
##
## Types d'étapes :
##   bring   : rapporter des ressources au Foyer       {"res": {"bois": 6}}
##   reach   : atteindre un lieu                       {"poi": "id"}
##   escort  : ramener quelqu'un au Foyer              {"who": "Joss"}
##   build   : construire                              {"what": "turret"|"palisade"|"feed"|"collector"}
##   night   : survivre à une nuit
##   boss    : nuit du Gardien                         {"boss": "mere_cendre"}
## Chaque étape a "goal" (texte court affiché en haut) et "say" (répliques jouées au début).
extends RefCounted

const CHAPTERS := [
	{
		"title": "Les Faubourgs Gris",
		"intro": [
			"Il y a quarante ans, le ciel a brûlé.",
			"Depuis, il neige de la cendre. Sans arrêt.",
			"La nuit, la cendre se lève. Elle marche vers tout ce qui est chaud.",
			"Nous sommes les Veilleurs. Nous gardons le dernier feu.",
			"Cette nuit, le feu s'est éteint.",
			"Il reste une braise. Une seule.",
			"CHAPITRE 1 · LES FAUBOURGS GRIS",
		],
		"intro_scenes": ["sky", "snow", "march", "fire", "dying", "ember", "title"],
		"pois": {
			"supermarche": {"name": "Supermarché effondré", "at": Vector2(700, -650)},
			"antenne": {"name": "Antenne de la colline", "at": Vector2(-150, -1250)},
			"chenil": {"name": "Chenil abandonné", "at": Vector2(-1000, 150)},
			"lettre1": {"name": "Maison des Tobin", "at": Vector2(950, 500)},
			"lettre2": {"name": "École", "at": Vector2(-600, 900)},
			"lettre3": {"name": "Gare routière", "at": Vector2(250, 1150)},
		},
		"missions": [
			{
				"id": "braise", "title": "La dernière braise",
				"steps": [
					{"type": "bring", "res": {"bois": 6}, "goal": "Rapporte 6 bois au Foyer",
						"say": [["Maëlle", "Le feu va mourir. Il nous faut du bois, vite."], ["Maëlle", "Glisse ton doigt pour marcher. Approche-toi des arbres morts."]]},
					{"type": "bring", "res": {"braise": 2}, "goal": "Trouve 2 braises dans les roches qui luisent",
						"say": [["Vieux Tobin", "Le bois ne suffit pas. Il faut des braises."], ["Vieux Tobin", "Cherche les roches qui luisent, loin du feu."], ["Maëlle", "Et ce renard... il te suit depuis l'aube. Sa fourrure luit."], ["Maëlle", "Appelons-le Braise. Suis son museau, il sent les braises."]]},
					{"type": "build", "what": "feed", "goal": "Nourris le Foyer (bouton CONSTRUIRE)",
						"say": [["Maëlle", "Maintenant, nourris-le. Bouton CONSTRUIRE."]]},
					{"type": "night", "goal": "Survis à la nuit",
						"say": [["Maëlle", "Il reprend. Écoute... ils l'ont senti, eux aussi."], ["Maëlle", "Quand la nuit tombe, défends le feu."]]},
				],
			},
			{
				"id": "joss", "title": "Le gamin des ruines",
				"steps": [
					{"type": "reach", "poi": "supermarche", "goal": "Cherche Joss au supermarché effondré",
						"say": [["Maëlle", "Joss n'est pas rentré. Il fouillait le vieux supermarché."], ["Maëlle", "Ramène-le. Je t'en prie."]]},
					{"type": "escort", "who": "Joss", "goal": "Ramène Joss au Foyer",
						"say": [["Joss", "T'es venu ! J'ai la jambe coincée... voilà, c'est bon."], ["Joss", "J'ai trouvé deux trucs. Une radio qui parle toute seule..."], ["Joss", "...et ce fusil. Il est chaud. Il ronronne quand on lui donne des braises."], ["Maëlle", "La Braiseuse. Je croyais que c'était une légende."]], "give_weapon": "braiseuse"},
					{"type": "night", "goal": "Survis à la nuit",
						"say": [["Joss", "La radio dit d'aller au nord. Vers une Station Aube."], ["Vieux Tobin", "Des histoires. On verra ça quand on sera vivants."]]},
				],
			},
			{
				"id": "dents", "title": "Des dents pour le feu",
				"steps": [
					{"type": "bring", "res": {"ferraille": 12}, "goal": "Rapporte 12 ferraille",
						"say": [["Maëlle", "Ils étaient plus nombreux cette nuit."], ["Maëlle", "Il nous faut des défenses. Trouve de la ferraille."]]},
					{"type": "build", "what": "turret", "goal": "Construis une tourelle",
						"say": [["Joss", "Je sais monter une tourelle ! Enfin, presque."]]},
					{"type": "build", "what": "palisade", "goal": "Construis une palissade",
						"say": [["Maëlle", "Une palissade les retiendra le temps de tirer."]]},
					{"type": "night", "goal": "Survis à la nuit",
						"say": [["Maëlle", "Cette fois, on est prêts. Je crois."]]},
				],
			},
			{
				"id": "signal", "title": "Le premier signal",
				"steps": [
					{"type": "bring", "res": {"ferraille": 8, "braise": 2}, "goal": "Rapporte 8 ferraille et 2 braises",
						"say": [["Joss", "Ma radio capte mal. Il y a une antenne sur la colline."], ["Joss", "Avec de la ferraille et une braise pour le courant, je la répare."]]},
					{"type": "reach", "poi": "antenne", "goal": "Va réparer l'antenne de la colline",
						"say": [["Joss", "C'est loin, au nord. Couvre-toi, il fait froid là-haut."]]},
					{"type": "night", "goal": "Survis à la nuit",
						"say": [["Radio", "...ici Station Aube... nous avons rallumé le ciel..."], ["Radio", "Venez au nord. Suivez les feux. On vous attend."], ["Vieux Tobin", "Rallumé le ciel... Ma femme croyait à ça."]]},
				],
			},
			{
				"id": "marche", "title": "La Grande Marche",
				"steps": [
					{"type": "bring", "res": {"bois": 10, "ferraille": 10}, "goal": "Prépare-toi : 10 bois et 10 ferraille",
						"say": [["Vieux Tobin", "Le vent a tourné. Je connais ce silence."], ["Vieux Tobin", "Cette nuit, c'est la Grande Marche. Elle vient avec eux."]]},
					{"type": "boss", "boss": "mere_cendre", "goal": "Tiens jusqu'à l'aube face à la Mère-Cendre",
						"say": [["Maëlle", "Tout le monde au feu. On tient, ou on meurt ici."]]},
				],
			},
		],
		"side": [
			{
				"id": "chien", "title": "Le chien de Basile", "giver": "Basile",
				"steps": [
					{"type": "reach", "poi": "chenil", "goal": "Retrouve Cendrillon au chenil, à l'ouest",
						"say": [["Basile", "Mon chien, Cendrillon, a filé vers le vieux chenil."]]},
					{"type": "escort", "who": "Cendrillon", "goal": "Ramène Cendrillon au Foyer",
						"say": [["Cendrillon", "Ouaf !"]]},
				],
				"reward": {"relic": "chaleur", "say": [["Basile", "Merci. Tiens, prends mon manteau. Il est chaud."]]},
			},
			{
				"id": "lettres", "title": "Les lettres de Tobin", "giver": "Vieux Tobin",
				"steps": [
					{"type": "reach", "poi": "lettre1", "goal": "Lettres de Tobin : sa maison, à l'est",
						"say": [["Vieux Tobin", "Ma femme m'écrivait. Les lettres sont restées là-bas."]]},
					{"type": "reach", "poi": "lettre2", "goal": "Lettres de Tobin : l'école, au sud-ouest",
						"say": [["Lettre", "« Élise dit que la Station recrute. Je pars avec elle. »"]]},
					{"type": "reach", "poi": "lettre3", "goal": "Lettres de Tobin : la gare, au sud",
						"say": [["Lettre", "« Ils disent de suivre les feux. Rejoins-moi. Je t'attends. »"]]},
				],
				"reward": {"foyer": 1, "say": [["Vieux Tobin", "Elle est partie vers le feu. Comme les autres."], ["Vieux Tobin", "Si on va au nord... je la retrouverai peut-être."]]},
			},
		],
		"outro": [
			"La Mère-Cendre s'effondre en poussière tiède.",
			"Dans ses bras, des dizaines de petites silhouettes. Des enfants.",
			"« Suivez les feux », grésille la radio.",
			"Au matin, la colonie charge la braise sur un chariot.",
			"Direction : le nord. La Forêt Pétrifiée.",
			"Fin du chapitre 1. La suite arrive bientôt.",
		],
		"outro_scenes": ["march", "march", "radio", "road", "road", "title"],
	},
]


static func chapter() -> Dictionary:
	return CHAPTERS[mini(GS.camp.chapter, CHAPTERS.size() - 1)]


static func mission() -> Dictionary:
	var ms: Array = chapter().missions
	if GS.camp.mission >= ms.size():
		return {}
	return ms[GS.camp.mission]


static func step() -> Dictionary:
	var m := mission()
	if m.is_empty() or GS.camp.step >= m.steps.size():
		return {}
	return m.steps[GS.camp.step]


static func side() -> Dictionary:
	var id: String = GS.camp.get("side_id", "")
	if id == "":
		return {}
	for q in chapter().side:
		if q.id == id:
			return q
	return {}


static func side_step() -> Dictionary:
	var q := side()
	if q.is_empty() or GS.camp.side_step >= q.steps.size():
		return {}
	return q.steps[GS.camp.side_step]


## Propose une quête secondaire s'il n'y en a pas en cours (à partir de la 2e mission).
static func offer_side() -> Dictionary:
	if GS.camp.mission < 1 or not side().is_empty():
		return {}
	for q in chapter().side:
		if not q.id in GS.camp.sides_done:
			GS.camp.side_id = q.id
			GS.camp.side_step = 0
			return q
	return {}


static func poi_pos(id: String, center: Vector2) -> Vector2:
	var p: Dictionary = chapter().pois.get(id, {})
	if p.is_empty():
		return center
	return center + p.at
