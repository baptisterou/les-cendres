class_name Textes
extends RefCounted
## Tous les mots du jeu. Des phrases courtes, jamais bloquantes.

const ZONES := [
	"Un matin, la mer est partie. Bernard est resté.",
	"Même les bateaux ont oublié le chemin de l'eau.",
	"Ici, on chargeait le monde entier dans des boîtes.",
	"Tout ce que les vagues ont avalé finit quelque part.",
	"Le phare cherche encore quelqu'un à prévenir.",
	"L'eau s'est endormie. Marche doucement.",
	"Plus de sol. Seulement du vent et de la patience.",
	"La Lune a gardé la mer dans sa poche.",
]

const CHUTES := [
	"Tomber, c'est revoir le paysage dans l'autre sens.",
	"La marée aussi recule avant de monter.",
	"Rien n'est cassé. Sauf peut-être l'élan.",
	"Bernard connaît maintenant cette pierre par son prénom.",
	"Le chemin n'a pas bougé. C'est déjà ça.",
	"On ne perd pas la hauteur. On la prête.",
	"La bouilloire en a vu d'autres.",
	"Ce que tes mains ont appris n'est pas tombé.",
	"Les vagues recommencent depuis toujours.",
	"Une chute de plus, une histoire de plus.",
	"Personne n'a rien vu. Enfin, sauf les mouettes.",
]

# ce que Bernard rapporte de chaque monde : [au moment d'arriver, sur l'écran des temps]
const FIN := [
	["La Lune ouvre la main.", "Et la mer rentre à la maison."],
	["La baleine ouvre un œil.", "La mer a retrouvé son chant."],
	["Grand-Vent s'ébroue et bâille.", "La mer a retrouvé son souffle."],
	["Un coup. Un seul.", "La mer sait enfin quand venir."],
	["Le cœur du volcan se remet à battre.", "La mer a retrouvé sa chaleur."],
]

# une seule fois chacune, au moment où elles servent
const ASTUCES := {
	"air": "En l'air, tire encore : Bernard se relance une fois.",
	"oursin": "Les piquants repoussent. Passe au large.",
	"algues": "L'ancre ne tient pas ici. Ça glisse.",
	"bulle": "Une bulle te porte. Vise, puis bondis.",
	"balise": "Lanterne allumée : si tu tombes, une bulle te ramène ici.",
	"rebond": "Ça renvoie haut. Vise pendant le vol.",
	"friable": "Celle-ci cède sous Bernard. Ne traîne pas.",
	"rouage": "Le rouage t'emporte. Lâche au bon moment.",
	"souffle": "Le courant te porte. Laisse-toi pousser.",
	"lave": "La lave monte. Elle n'attend pas.",
}
