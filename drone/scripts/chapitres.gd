class_name Chapitres
## La piste d'Iris : quinze chapitres courts, facultatifs, joués dans les cartes. Que des données.
## Étapes : suis (le drone d'Iris), va, radio (sans repère), photo, figure, vite, brise, fuis, fin.

const L := [
	# ---------------------------------------------------- acte I, le sanatorium
	{"nom": "La porte ouverte", "carte": "sanatorium", "dep": [0, 0.0], "resume": "Un vieux message, un drone qui t'attend.", "etapes": [
		{"t": "suis", "c": 0, "a": 0.02, "b": 0.235, "txt": "Suis le drone d'Iris", "dit": "« Si tu captes ça, c'est que ma balise tourne encore. Viens, je te montre. »"},
		{"t": "photo", "p": [9.8, 13.6, 0], "d": 17.0, "txt": "Cadre la baleine peinte", "dit": "« Ma baleine. Regarde-la bien : tu la reverras. »"},
		{"t": "suis", "c": 0, "a": 0.27, "b": 0.47, "txt": "Suis le drone d'Iris", "dit": "« Trois ans que personne ne vole ici. À part eux. »"}]},
	{"nom": "Lever de rideau", "carte": "sanatorium", "dep": [2, 0.16], "resume": "Un émetteur grésille quelque part à l'ouest.", "etapes": [
		{"t": "radio", "p": [-79, 3.4, -2], "r": 4.0, "txt": "Trouve la source du signal", "dit": "« J'ai caché un relais là où on jouait la comédie. Écoute, tu vas chauffer. »"},
		{"t": "figure", "p": [-79, 4.5, 4], "r": 14.0, "cle": "flip", "n": 3, "txt": "Fais 3 figures sur scène", "dit": "« Le relais se recharge au mouvement. Fais le spectacle ! »"},
		{"t": "va", "p": [-79, 10.4, 30], "r": 4.0, "txt": "Remonte au dortoir", "dit": "« Bravo. Une voix de plus dans le noir. »"}]},
	{"nom": "Sous la terre", "carte": "sanatorium", "dep": [1, 0.13], "resume": "Un tunnel relie tout. Iris le connaît par cœur.", "etapes": [
		{"t": "radio", "p": [45, -2.1, 0], "r": 4.0, "txt": "Trouve le relais du sous-sol", "dit": "« Les malades passaient en haut. Le charbon, lui, passait dessous. Descends. »"},
		{"t": "vite", "p": [0, 3, 6], "r": 5.0, "s": 22.0, "txt": "Remonte dans le hall", "dit": "« Ça craque. Ça craque vraiment. Remonte ! »"},
		{"t": "va", "p": [-1, 5, -24], "r": 5.0, "txt": "Traverse la verrière", "dit": "« D'accord. Je l'avais mieux fait que toi, mais d'accord. »"},
		{"t": "va", "p": [62, 4, -58], "r": 5.0, "txt": "Trouve le pied de la cheminée", "dit": "« La chaufferie est derrière. Vise la grande cheminée. »"},
		{"t": "vite", "p": [62, 45, -58], "r": 6.0, "s": 16.0, "txt": "Remonte le conduit", "dit": "« Et maintenant, tout droit. Par l'intérieur. »"}]},
	{"nom": "Le clocher", "carte": "sanatorium", "dep": [1, 0.97], "resume": "De là-haut, le signal porte jusqu'à la centrale.", "etapes": [
		{"t": "va", "p": [-55.6, 2.4, -37.5], "r": 3.0, "txt": "Entre dans le clocher", "dit": "« La cloche est tombée en 58. Il reste la place de passer. »"},
		{"t": "vite", "p": [-55.6, 22, -37.5], "r": 4.0, "s": 14.0, "txt": "Remonte la tour d'une traite", "dit": "« Tout droit vers le ciel. Sans respirer. »"},
		{"t": "figure", "p": [-56, 34, -40], "r": 45.0, "cle": "looping", "n": 2, "txt": "Trace 2 loopings dans le ciel", "dit": "« Tiens le manche. Ne lâche pas. Encore. C'est notre signature. »"}]},
	{"nom": "Argos", "carte": "sanatorium", "dep": [1, 0.90], "resume": "Quelqu'un d'autre a entendu.", "etapes": [
		{"t": "va", "p": [0, 5, -24], "r": 5.0, "txt": "Reviens vers la verrière", "dit": "« Tu entends ce bourdonnement ? Ce n'est pas moi. »"},
		{"t": "fuis", "p": [52, 14, 1.5], "r": 6.0, "txt": "Sème le traqueur", "dit": "« Argos. La sécurité. Ils ne coupent jamais leurs machines. Vole ! »"},
		{"t": "fuis", "p": [36, 36, 2], "r": 9.0, "txt": "Par les toits !", "dit": "« Par le trou du toit ! »"},
		{"t": "photo", "p": [0, 60, -400], "d": 9999.0, "txt": "Regarde vers le nord", "dit": "« Tu vois la fumée, au nord ? Val-Noir. C'est là que je suis allée ensuite. »"}]},
	# ---------------------------------------------------- acte II, la centrale
	{"nom": "Val-Noir", "carte": "centrale", "dep": [0, 0.0], "resume": "La piste reprend au pied des turbines.", "etapes": [
		{"t": "suis", "c": 0, "a": 0.02, "b": 0.20, "txt": "Suis le drone d'Iris", "dit": "« Ils disent que tout est éteint. Alors pourquoi ça bourdonne ? »"},
		{"t": "figure", "p": [21, 11, 0], "r": 16.0, "cle": "tonneau", "n": 4, "txt": "4 tonneaux près du stator", "dit": "« Le champ magnétique fait le reste. Tourne ! »"},
		{"t": "va", "p": [-39, 25, 0], "r": 4.0, "txt": "Passe par l'aiguille du toit", "dit": "« Un voyant s'est allumé. Quelque part. »"}]},
	{"nom": "Le voyant rouge", "carte": "centrale", "dep": [0, 0.50], "resume": "Un seul bouton marche encore.", "etapes": [
		{"t": "radio", "p": [-90, 11.6, 0], "r": 4.0, "txt": "Trouve la salle de contrôle", "dit": "« Douze voyants. Un seul compte. »"},
		{"t": "photo", "p": [-101, 11.5, 0], "d": 13.0, "txt": "Cadre les armoires du fond", "dit": "« Lis les chiffres. Ce n'est pas une centrale. C'est une antenne. »"},
		{"t": "vite", "p": [-12, 4, 24], "r": 6.0, "s": 24.0, "txt": "Ressors avant l'alarme", "dit": "« Oups. L'alarme, elle, est neuve. »"}]},
	{"nom": "Le charbon", "carte": "centrale", "dep": [1, 0.0], "resume": "Iris ne ralentit pas dans le grand conduit.", "etapes": [
		{"t": "suis", "c": 1, "a": 0.02, "b": 0.34, "v": 13.0, "txt": "Reste dans sa roue", "dit": "« Cent mètres de tapis roulant. Le dernier en haut paie sa tournée. »"},
		{"t": "va", "p": [0, 36, -38], "r": 6.0, "txt": "Rejoins le haut du foyer", "dit": "« Égalité. Bon. Presque. »"},
		{"t": "vite", "p": [0, 6, -40], "r": 5.0, "s": 8.0, "txt": "Plonge dans la chaudière", "dit": "« Coupe les gaz et laisse-toi tomber. La gravité fait le travail. »"}]},
	{"nom": "La galerie noyée", "carte": "centrale", "dep": [2, 0.05], "resume": "Les câbles passent sous l'eau.", "etapes": [
		{"t": "radio", "p": [60, -4.6, 14], "r": 4.0, "txt": "Remonte le bourdonnement", "dit": "« Suis les câbles. Ils ne mentent pas. »"},
		{"t": "suis", "c": 2, "a": 0.30, "b": 0.455, "v": 12.0, "txt": "Suis Iris jusqu'à la tour", "dit": "« L'eau monte d'un doigt par an. On a un peu de marge. »"},
		{"t": "vite", "p": [150, 84, 14], "r": 12.0, "s": 14.0, "txt": "Jaillis de la tour", "dit": "« Lève les yeux. Plein gaz ! »"}]},
	{"nom": "Cent dix-huit mètres", "carte": "centrale", "dep": [1, 0.62], "resume": "Le point le plus haut. Argos aussi le sait.", "etapes": [
		{"t": "fuis", "p": [0, 60, -100], "r": 7.0, "txt": "Fuis par la cheminée", "dit": "« Ils t'ont suivi. Dedans ! Grimpe ! »"},
		{"t": "fuis", "p": [0, 122, -100], "r": 8.0, "txt": "Jusqu'au sommet", "dit": "« Ne regarde pas en bas. »"},
		{"t": "figure", "p": [0, 125, -100], "r": 60.0, "cle": "looping", "n": 3, "txt": "Signe : 3 loopings", "dit": "« Personne ne m'a jamais rejointe ici. Sauf toi. Signe avec moi. »"}]},
	# ---------------------------------------------------- acte III, le Mirage
	{"nom": "Néons", "carte": "mirage", "dep": [0, 0.0], "resume": "La ville. Les câbles finissent ici.", "etapes": [
		{"t": "suis", "c": 0, "a": 0.02, "b": 0.27, "txt": "Suis le drone d'Iris", "dit": "« Dernier arrêt. Ils ont fermé le centre et gardé la lumière. »"},
		{"t": "brise", "n": 2, "txt": "Brise 2 vitrines", "dit": "« Le verre coupe les ondes. Fais de la place. »"},
		{"t": "va", "p": [0, 22, 0], "r": 7.0, "txt": "Sors par la verrière", "dit": "« Maintenant, ça passe. »"}]},
	{"nom": "Séance de minuit", "carte": "mirage", "dep": [0, 0.42], "resume": "Un film passe encore dans la grande salle.", "etapes": [
		{"t": "radio", "p": [-80, 13, 0], "r": 6.0, "txt": "Trouve la salle", "dit": "« Un seul film, en boucle, depuis trois ans. »"},
		{"t": "photo", "p": [-61.5, 15.5, 0], "d": 40.0, "txt": "Cadre l'écran", "dit": "« Tu la reconnais ? C'est moi qui l'ai branchée. »"},
		{"t": "figure", "p": [-80, 14, 0], "r": 20.0, "cle": "flip", "n": 5, "txt": "5 figures devant l'écran", "dit": "« Le projecteur te voit. Et derrière le projecteur, il y a moi. »"}]},
	{"nom": "Dernier métro", "carte": "mirage", "dep": [1, 0.14], "resume": "Sous la ville, le réseau ne voit rien.", "etapes": [
		{"t": "suis", "c": 1, "a": 0.16, "b": 0.60, "v": 13.5, "txt": "Reste dans sa roue", "dit": "« Moins deux, moins trois, moins vingt mètres. Accroche-toi. »"},
		{"t": "vite", "p": [130, 4, 0], "r": 5.0, "s": 9.0, "txt": "Remonte la bouche d'air", "dit": "« Suis l'air chaud ! »"}]},
	{"nom": "L'angle mort", "carte": "mirage", "dep": [2, 0.20], "resume": "L'endroit que personne ne surveille.", "etapes": [
		{"t": "radio", "p": [-126, -20.6, 0], "r": 5.0, "txt": "Trouve l'angle mort", "dit": "« Il y a un point, un seul, qu'aucune caméra ne couvre. J'y ai vécu onze mois. »"},
		{"t": "fuis", "p": [0, -9, 0], "r": 7.0, "txt": "Remonte à la station", "dit": "« Tu y es. Et ils viennent de comprendre. Cours ! »"},
		{"t": "fuis", "p": [0, 23, 0], "r": 10.0, "txt": "Vers le ciel !", "dit": "« Plus haut. Encore. Passe la verrière ! »"}]},
	{"nom": "En face", "carte": "mirage", "dep": [1, 0.80], "resume": "La tour. Son dernier message.", "etapes": [
		{"t": "suis", "c": 1, "a": 0.82, "b": 0.985, "txt": "Monte avec Iris", "dit": "« J'ai enregistré tout ça pour quelqu'un que je ne connaissais pas. »"},
		{"t": "figure", "p": [88, 60, -26], "r": 60.0, "cle": "looping", "n": 3, "txt": "3 loopings pour ouvrir l'antenne", "dit": "« Donne tout ce qui te reste. L'antenne a besoin de toi. »"},
		{"t": "fin", "txt": "", "dit": "« … Attends. Ce n'est plus un enregistrement. Je te vois. Je suis là. »"}]},
]
const ACTES := ["ACTE I · LES HAUTS-SAPINS", "ACTE II · VAL-NOIR", "ACTE III · LE MIRAGE"]
const EPILOGUE := ["« C'est toi, alors. »", "« Trois ans à parler dans le vide. Et tu réponds avec des loopings. »", "« Ils surveillent tout, sauf le ciel. On y sera tranquilles. »", "« Allez. On rentre par le chemin le plus long. »"]

## Lieux à découvrir, sans se presser.
const LIEUX := {
	"sanatorium": [["Le grand hall", 0, 4, 3, 7], ["La baleine d'Iris", 0, 13.5, 0, 6], ["L'aile des malades", 36, 14.2, 0, 7], ["Le gouffre", 52, 15, 1.5, 6], ["Les toits", 24, 29, 1, 9], ["La cage", 12, 18, -7.2, 4],
		["Le tunnel", 30, -2.2, -30, 6], ["La chaufferie", 34, 10, -58, 9], ["Le haut de la cheminée", 62, 46, -58, 6], ["La chapelle", -44, 6, -48, 8], ["Le clocher", -55.6, 18, -37.5, 5], ["Le théâtre", -79, 3.5, 4, 8], ["Le dortoir", -79, 10.4, 26, 7], ["Les bains", 87, 3.2, 14, 9]],
	"centrale": [["La salle des machines", 0, 12, 0, 9], ["Le stator", 15, 10.8, 0, 4], ["La salle de contrôle", -90, 11.6, 0, 7], ["Les toits", 0, 34, 32, 12], ["Le tapis à charbon", -100, 23.6, -39, 7], ["Le foyer", 0, 24, -38, 7],
		["Le pied de la cheminée", 0, 5, -92, 7], ["Le sommet", 0, 121, -100, 8], ["La galerie noyée", 40, -4.6, 14, 8], ["La tour qui respire", 150, 40, 14, 18], ["La tour éventrée", 150, 45, -84, 18], ["Le bassin", 108, 4, -84, 8]],
	"mirage": [["Le parvis", 0, 4, 46, 10], ["L'atrium", 0, 5, 2, 8], ["La cour haute", 45, 9, 0, 8], ["La galerie", -30, 15, 0, 8], ["La verrière", 0, 22, 0, 7], ["La grande salle", -82, 13, 0, 10], ["Le parking", 40, -7.5, 18, 8],
		["Le puits", 0, -11, 0, 5], ["Le quai", 14, -20, 0, 7], ["Le tunnel ouest", -100, -20.8, 0, 9], ["Le tunnel est", 100, -20.8, 0, 9], ["La bouche d'air", 130, -4, 0, 6], ["La cage d'acier", 88, 32, -26, 7], ["La flèche", 88, 56, -26, 7]],
}

static func p(e: Dictionary) -> Vector3:
	return Vector3(e.p[0], e.p[1], e.p[2])
