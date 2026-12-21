## Tout le texte narratif. Règle : jamais plus de ~15 mots par ligne.
extends RefCounted

## Émissions de la Station Aube, une par jour. La dernière ligne de chaque chapitre est la plus forte.
const RADIO := [
	["...ici Station Aube... nous avons rallumé le ciel...", "Venez au nord. Suivez les feux. On vous attend."],
	["...Station Aube, jour quatorze mille...", "Les cendres ne tombent plus, ici. Il y a de l'herbe."],
	["...à tous les survivants... ne restez pas dans le noir...", "Allumez des feux. Les feux nous guident jusqu'à vous."],
	["...le docteur Varenne vous parle...", "Si vous entendez ce message, marchez vers la lumière. Toujours."],
	["...grésillement... ...ils sont nombreux à venir, Élise...", "Trop nombreux. Le relais ne tiendra pas. Coupe l'enregistrement."],
	["...Élise, c'est Varenne. Le message tourne en boucle.", "J'ai appelé tout le monde vers le feu. Et le feu a tout pris."],
	["...si quelqu'un trouve le relais...", "Éteignez le signal. Laissez-les enfin rentrer chez eux."],
]

## Fragments laissés par les Calcinés en s'effondrant.
const ECHOES := [
	"J'avais promis de rentrer avant la neige.",
	"Maman a dit : suis les feux, on nous attend.",
	"Le manteau jaune. Tu as vu un manteau jaune ?",
	"La radio disait qu'il y avait de l'herbe, au nord.",
	"Il fait si froid. Juste un peu de chaleur.",
	"J'ai laissé la porte ouverte pour le chien.",
	"On marchait tous ensemble. Des milliers.",
	"Je ne me souviens plus de mon nom. Seulement du feu.",
	"Quarante ans que je marche vers cette lumière.",
	"Élise ? Élise, c'est toi qui parles dans la radio ?",
	"Mon frère est parti devant. Il a dit qu'il garderait le feu.",
	"Je voulais juste voir le ciel rallumé.",
	"Le relais. Quelqu'un doit éteindre le relais.",
	"Les enfants chantaient en marchant. Au début.",
	"Ne me tire pas dessus. Je veux juste me réchauffer.",
	"On n'avait pas peur du feu. C'était ça, l'erreur.",
	"Station Aube. Station Aube. Station Aube.",
	"J'ai encore la clé de la maison dans ma poche.",
	"Tu brûles comme nous, avant.",
	"Je t'ai reconnu. On jouait aux billes, rue des Tanneurs.",
]

## Ce que disent les colons, selon ce qui arrive.
const VOICES := {
	"day_start": [
		"Le ciel est encore gris. Comme hier.",
		"Va chercher du bois, on gèle ici.",
		"Il y a un signal radio, au loin. Tu l'entends ?",
		"Ne t'éloigne pas trop de la lumière.",
		"J'ai rêvé d'herbe verte cette nuit.",
	],
	"cold": [
		"Reviens ! Tu vas geler là-bas !",
		"Tes mains tremblent. Rentre au feu.",
		"Le froid mord. Fais demi-tour.",
	],
	"braise": [
		"Des braises ! Le Foyer va adorer.",
		"Ça brille encore, sous la cendre.",
	],
	"bag_full": [
		"Ton sac est plein. Rapporte tout au Foyer.",
	],
	"night_start": [
		"Ils arrivent. Je les sens dans le vent.",
		"Tout le monde au Foyer. Maintenant.",
		"Garde le feu allumé. Quoi qu'il arrive.",
		"Écoute... des pas. Des milliers de pas.",
	],
	"gate_good": [
		"Ça, c'est une belle arme !",
		"Encore ! Prends-en encore !",
		"Le feu est avec toi ce soir.",
	],
	"gate_bad": [
		"Mauvaise porte ! Fais attention !",
		"Aïe. Celle-là était maudite.",
	],
	"foyer_hit": [
		"Ils touchent le Foyer !",
		"Le feu faiblit ! Arrête-les !",
		"Protège la flamme !",
	],
	"big": [
		"Une Carcasse ! Vise-la, vite !",
		"Celui-là est énorme...",
	],
	"radio": [
		"Le signal est plus clair, ici.",
		"Écoute... la radio parle encore.",
	],
}

## Dilemmes de l'aube. Effets : res, colonist, foyer, relic, gates, enemies.
const DILEMMAS := [
	{
		"text": "Une femme frappe à la palissade. Elle porte un enfant endormi.",
		"a": {"label": "Les accueillir", "hint": "+1 colon, -4 braises", "res": {"braise": -4}, "colonist": 1},
		"b": {"label": "Leur donner du bois", "hint": "-6 bois, elle bénira tes armes", "res": {"bois": -6}, "relic": true},
	},
	{
		"text": "Joss a trouvé une cache de ferraille. Mais elle est près d'un nid de Calcinés.",
		"a": {"label": "Tout prendre", "hint": "+15 ferraille, nuit plus dure", "res": {"ferraille": 15}, "enemies": 1.3},
		"b": {"label": "Laisser tomber", "hint": "Nuit normale", "res": {}},
	},
	{
		"text": "Vieux Tobin veut nourrir le Foyer avec ses souvenirs : ses vieilles lettres.",
		"a": {"label": "Brûler les lettres", "hint": "Foyer soigné à fond", "foyer": 999},
		"b": {"label": "Il doit les garder", "hint": "Il te confie son porte-bonheur", "relic": true},
	},
	{
		"text": "Une trace de pas mène vers l'est. Des pas d'enfant.",
		"a": {"label": "Suivre la trace", "hint": "-1 heure de jour, +1 colon", "colonist": 1, "short_day": true},
		"b": {"label": "C'est un piège", "hint": "+5 bois récupérés", "res": {"bois": 5}},
	},
	{
		"text": "Un Calciné est resté figé à la lisière. Il ne bouge plus. Il fredonne.",
		"a": {"label": "L'écouter", "hint": "Un Écho, portes de braise renforcées", "gates": 1},
		"b": {"label": "L'abattre", "hint": "+6 braises", "res": {"braise": 6}},
	},
	{
		"text": "Les colons veulent planter la mousse près du feu. Il faut du bois pour l'abriter.",
		"a": {"label": "Planter", "hint": "-8 bois, la Repousse grandit", "res": {"bois": -8}, "moss": 0.15},
		"b": {"label": "Plus tard", "hint": "Rien ne change", "res": {}},
	},
	{
		"text": "Des marchands de ferraille passent avec un chariot. Ils veulent des braises.",
		"a": {"label": "Échanger", "hint": "-5 braises, +18 ferraille", "res": {"braise": -5, "ferraille": 18}},
		"b": {"label": "Les chasser", "hint": "Ils laissent tomber 6 ferraille", "res": {"ferraille": 6}},
	},
	{
		"text": "Sacha veut monter la garde dehors cette nuit, pour voir d'où ils viennent.",
		"a": {"label": "Accepter", "hint": "Tourelle gratuite au centre", "turret": 1},
		"b": {"label": "Trop dangereux", "hint": "Le Foyer gagne 20 PV", "foyer": 20},
	},
]


static func pick(arr: Array) -> String:
	return arr[randi() % arr.size()]


static func voice(event: String) -> String:
	var lines: Array = VOICES.get(event, [])
	if lines.is_empty():
		return ""
	return pick(lines)
