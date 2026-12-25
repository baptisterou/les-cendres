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
	"Respire. La montagne n'est pas pressée.",
	"Ce que tes mains ont appris n'est pas tombé.",
	"Les vagues recommencent depuis toujours.",
	"Une chute de plus, une histoire de plus.",
	"Personne n'a rien vu. Enfin, sauf les mouettes.",
]

const GRANDES := [
	"Tout en bas. Le sable t'avait gardé la place.",
	"C'était haut. Tu y es allé une fois, tu sais donc le faire.",
	"Pleure un peu si tu veux. L'eau salée manque par ici.",
	"La plus longue des vagues commence par une goutte.",
]

const COQUILLAGES := [
	"« Je t'entends respirer. » La mer",
	"« J'ai laissé du sel sur tes souvenirs. »",
	"« Les bateaux me chatouillaient. »",
	"« Je suis montée trop haut, un soir de grande marée. »",
	"« La Lune m'a tirée par la manche. »",
	"« Elle se sentait seule, là-haut. »",
	"« J'ai emporté le bain, pardon. »",
	"« Ici, il n'y a pas de poissons. Ça me manque. »",
	"« Quelqu'un allume encore le phare ? »",
	"« J'ai froid quand je ne bouge plus. »",
	"« Je vois une petite bouilloire. »",
	"« Encore un peu. Je t'attends. »",
]

const FIN := [
	"La Lune ouvre la main.",
	"Et la mer rentre à la maison.",
]

# mode Élan : une seule fois chacune, au moment où elles servent
const ASTUCES := {
	"air": "En l'air, tire encore : Bernard se relance une fois.",
	"oursin": "Les oursins repoussent. La trajectoire rougit quand elle en touche un.",
	"algues": "L'ancre ne tient pas sur les algues vertes.",
	"bulle": "Une bulle te porte. Prends ton temps, puis bondis.",
	"balise": "Lanterne allumée : si tu tombes, une bulle te ramène ici.",
	"rebond": "Le caoutchouc renvoie haut. Vise pendant le vol.",
	"precision": "Plus on monte, moins l'ancre pardonne. Vise juste.",
}
