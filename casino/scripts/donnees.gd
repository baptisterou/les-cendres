class_name Donnees
extends RefCounted
## Toutes les données du jeu : objets, clients, métiers, chapitres, événements, tutoriels.

# plan : M/T plein, s place de client, c poste de personnel, . passage réservé. Rangée du haut = fond.
# var : "sous" gros écarts, "table" presque une chance sur deux, "rake" commission sans risque
const OBJETS := {
	# --- machines ---
	"sous1": {"nom": "Machine Cerise", "cat": "jeux", "prix": 900, "plan": ["M", "s"], "duree": 3.0, "mise": 36, "marge": 0.16, "var": "sous", "attrait": 10, "entretien": 12, "chap": 1, "desc": "La bonne vieille machine à sous. Aucun croupier."},
	"videopoker": {"nom": "Vidéo-poker", "cat": "jeux", "prix": 1600, "plan": ["M", "s"], "duree": 3.4, "mise": 52, "marge": 0.15, "var": "sous", "attrait": 13, "entretien": 18, "chap": 2, "desc": "Pour ceux qui aiment réfléchir un peu."},
	"sous2": {"nom": "Machine Phénix", "cat": "jeux", "prix": 2900, "plan": ["M", "s"], "duree": 3.0, "mise": 80, "marge": 0.16, "var": "sous", "attrait": 18, "entretien": 30, "chap": 3, "desc": "Écran courbe, lumières folles, mises plus hautes."},
	"mega": {"nom": "Méga Jackpot", "cat": "jeux", "prix": 14000, "plan": ["MM", "ss"], "duree": 3.2, "mise": 170, "marge": 0.16, "var": "jackpot", "attrait": 34, "entretien": 120, "chap": 5, "desc": "Une part de chaque mise gonfle un pot commun. Il peut tomber."},
	# --- tables ---
	"blackjack": {"nom": "Blackjack", "cat": "jeux", "prix": 3200, "plan": [".c.", "TTT", "sss"], "staff": "croupier", "duree": 4.0, "mise": 80, "marge": 0.115, "var": "table", "attrait": 20, "entretien": 30, "chap": 2, "desc": "Trois places, un croupier, vingt et un."},
	"roulette": {"nom": "Roulette", "cat": "jeux", "prix": 5200, "plan": [".c..", "TTTT", "ssss"], "staff": "croupier", "duree": 5.0, "mise": 110, "marge": 0.115, "var": "table", "attrait": 28, "entretien": 45, "chap": 2, "desc": "Quatre joueurs autour de la reine du casino."},
	"roue": {"nom": "Roue de la Fortune", "cat": "jeux", "prix": 6500, "plan": ["MMMc", "ssss"], "staff": "croupier", "duree": 5.0, "mise": 90, "marge": 0.17, "var": "sous", "attrait": 30, "entretien": 40, "chap": 3, "desc": "Elle se voit de loin et attire les touristes."},
	"poker": {"nom": "Table de poker", "cat": "jeux", "prix": 8500, "plan": ["sscs", "TTTT", "ssss"], "staff": "croupier", "duree": 6.0, "mise": 210, "marge": 0.055, "var": "rake", "attrait": 32, "entretien": 60, "chap": 3, "desc": "Ils jouent entre eux, tu prends ta commission. Zéro risque."},
	"craps": {"nom": "Table de craps", "cat": "jeux", "prix": 11000, "plan": ["ssss", "TTTT", "s.cs"], "staff": "croupier", "duree": 4.5, "mise": 170, "marge": 0.105, "var": "table", "attrait": 38, "entretien": 80, "chap": 4, "desc": "Les dés volent, tout le monde crie."},
	"courses": {"nom": "Salle des courses", "cat": "jeux", "prix": 15000, "plan": ["MMMM", "ssss", "ssss"], "duree": 8.0, "mise": 230, "marge": 0.15, "var": "sous", "attrait": 36, "entretien": 110, "chap": 4, "desc": "Un mur d'écrans et des chevaux. Aucun croupier."},
	"baccara": {"nom": "Baccara privé", "cat": "jeux", "prix": 24000, "plan": [".c..", "TTTT", "ssss"], "staff": "croupier", "duree": 5.0, "mise": 600, "marge": 0.075, "var": "table", "attrait": 46, "entretien": 180, "chap": 4, "vip": true, "desc": "Le jeu des flambeurs. De très grosses mises, dans les deux sens."},
	# --- services ---
	"caisse": {"nom": "Caisse", "cat": "services", "prix": 1200, "plan": ["MM", "ss"], "duree": 1.6, "entretien": 25, "chap": 1, "desc": "Les clients y changent leur argent en jetons. Indispensable."},
	"bar": {"nom": "Bar", "cat": "services", "prix": 2200, "plan": [".c.", "TTT", "sss"], "staff": "serveur", "duree": 5.0, "tarif": 28, "besoin": "soif", "entretien": 35, "chap": 1, "desc": "Un verre, et on reste une heure de plus."},
	"wc": {"nom": "Toilettes", "cat": "services", "prix": 1500, "plan": ["MM", "MM", "ss"], "duree": 5.0, "besoin": "vessie", "cache": true, "entretien": 25, "chap": 1, "desc": "Personne n'en parle, tout le monde les cherche."},
	"buffet": {"nom": "Buffet", "cat": "services", "prix": 4800, "plan": [".c..", "TTTT", "ssss"], "staff": "serveur", "duree": 7.0, "tarif": 60, "besoin": "faim", "entretien": 60, "chap": 3, "desc": "Homards en gelée et montagnes de crevettes."},
	"distributeur": {"nom": "Distributeur", "cat": "services", "prix": 2600, "plan": ["M", "s"], "duree": 3.0, "entretien": 15, "chap": 3, "desc": "Un client à sec peut y retirer de quoi rejouer."},
	"coffre": {"nom": "Coffre-fort", "cat": "services", "prix": 4000, "plan": ["M"], "entretien": 20, "chap": 3, "coffre": 40000, "desc": "Protège 40 000 € de plus contre les vols."},
	"cameras": {"nom": "Poste de surveillance", "cat": "services", "prix": 6000, "plan": ["MM"], "entretien": 60, "chap": 3, "surveillance": 25, "desc": "Repère les tricheurs bien plus vite."},
	"pause": {"nom": "Salle de pause", "cat": "services", "prix": 3500, "plan": ["MM"], "entretien": 30, "chap": 2, "repos": 1, "desc": "Une équipe reposée travaille mieux et démissionne moins."},
	"scene": {"nom": "Scène de spectacle", "cat": "services", "prix": 28000, "plan": ["cMMM", "MMMM", "ssss", "ssss"], "staff": "artiste", "duree": 12.0, "tarif": 90, "besoin": "show", "entretien": 200, "chap": 5, "desc": "Un vrai spectacle chaque soir. Il faut un artiste."},
	# --- décors ---
	"plante": {"nom": "Plante verte", "cat": "deco", "prix": 120, "plan": ["M"], "beaute": 4, "rayon": 3.0, "entretien": 0, "chap": 1, "desc": "Un peu de vie dans tout ce velours."},
	"lampadaire": {"nom": "Lampadaire doré", "cat": "deco", "prix": 220, "plan": ["M"], "beaute": 5, "rayon": 3.5, "entretien": 1, "chap": 1, "desc": "Une lumière chaude qui donne bonne mine."},
	"palmier": {"nom": "Palmier", "cat": "deco", "prix": 380, "plan": ["M"], "beaute": 7, "rayon": 4.0, "entretien": 1, "chap": 2, "desc": "Il ne donne pas de noix de coco. On a vérifié."},
	"colonne": {"nom": "Colonne de marbre", "cat": "deco", "prix": 700, "plan": ["M"], "beaute": 9, "rayon": 4.0, "entretien": 1, "chap": 2, "desc": "Elle ne soutient rien, mais avec quelle classe."},
	"banquette": {"nom": "Banquette", "cat": "deco", "prix": 450, "plan": ["MM"], "beaute": 6, "rayon": 3.0, "entretien": 1, "chap": 2, "desc": "Velours rouge et boutons dorés."},
	"aquarium": {"nom": "Aquarium", "cat": "deco", "prix": 2400, "plan": ["MM"], "beaute": 18, "rayon": 5.0, "entretien": 14, "chap": 3, "desc": "Les poissons ne misent jamais. Ils savent."},
	"neon": {"nom": "Enseigne néon", "cat": "deco", "prix": 1600, "plan": ["M"], "beaute": 13, "rayon": 5.0, "entretien": 8, "chap": 3, "desc": "Rose, bleu, impossible à rater."},
	"statue": {"nom": "Statue dorée", "cat": "deco", "prix": 5200, "plan": ["M"], "beaute": 26, "rayon": 6.0, "entretien": 4, "chap": 4, "desc": "La Chance en personne, coulée dans le bronze."},
	"piano": {"nom": "Piano mécanique", "cat": "deco", "prix": 7800, "plan": ["MM", "MM"], "beaute": 34, "rayon": 7.0, "entretien": 20, "chap": 4, "desc": "Il joue seul, et plutôt bien."},
	"fontaine": {"nom": "Fontaine royale", "cat": "deco", "prix": 18000, "plan": ["MM", "MM"], "beaute": 60, "rayon": 9.0, "entretien": 45, "chap": 5, "desc": "Le genre de chose qu'on photographie."},
}

const METIERS := {
	"croupier": {"nom": "Croupier", "salaire": 130, "prime": 260, "chap": 2, "couleur": Color("8e2f3f"), "desc": "Tient une table. Sans lui, elle reste fermée."},
	"serveur": {"nom": "Serveur", "salaire": 100, "prime": 180, "chap": 1, "couleur": Color("f2e8d8"), "desc": "Tient le bar ou le buffet."},
	"menage": {"nom": "Agent d'entretien", "salaire": 80, "prime": 120, "chap": 1, "couleur": Color("4aa3a0"), "desc": "Nettoie la salle derrière les clients."},
	"technicien": {"nom": "Technicien", "salaire": 120, "prime": 240, "chap": 2, "couleur": Color("e08b3a"), "desc": "Répare les machines en panne."},
	"securite": {"nom": "Vigile", "salaire": 140, "prime": 280, "chap": 2, "couleur": Color("262b3a"), "desc": "Repère les tricheurs, les escorte dehors."},
	"artiste": {"nom": "Artiste", "salaire": 420, "prime": 1500, "chap": 5, "couleur": Color("d94f9a"), "desc": "Fait vivre la scène de spectacle."},
}

# argent [min, max], mise = multiple de la mise de table qu'il aime, séjour en secondes
const CLIENTS := {
	"touriste": {"nom": "Touriste", "argent": [350, 900], "sejour": 85, "niveau": 1, "gout": {"sous1": 1.5, "roue": 1.9, "sous2": 1.3}, "poids": 10, "chap": 1},
	"retraite": {"nom": "Retraité", "argent": [300, 750], "sejour": 125, "niveau": 1, "gout": {"sous1": 2.0, "sous2": 1.7, "videopoker": 1.4, "buffet": 1.4}, "poids": 7, "chap": 1},
	"habitue": {"nom": "Habitué", "argent": [700, 1900], "sejour": 110, "niveau": 1, "gout": {"blackjack": 1.7, "videopoker": 1.5, "courses": 1.9, "craps": 1.4}, "poids": 6, "chap": 2},
	"affaires": {"nom": "Cadre en voyage", "argent": [1300, 3800], "sejour": 80, "niveau": 2, "gout": {"roulette": 1.8, "poker": 1.9, "blackjack": 1.4, "bar": 1.4}, "poids": 4, "chap": 2},
	"mondain": {"nom": "Mondain", "argent": [2600, 7000], "sejour": 95, "niveau": 2, "gout": {"roulette": 1.8, "craps": 1.7, "scene": 1.6, "baccara": 1.2}, "poids": 2, "chap": 3},
	"flambeur": {"nom": "Flambeur", "argent": [16000, 60000], "sejour": 120, "niveau": 3, "gout": {"baccara": 3.5, "poker": 1.4, "roulette": 1.3}, "poids": 0.6, "chap": 4},
}

const PRENOMS := ["Achille", "Agathe", "Alban", "Alma", "Anatole", "Basma", "Blanche", "Camille", "Célestin", "Chiara", "Côme", "Dahlia", "Diego", "Edith", "Elio", "Esther", "Farid", "Félix", "Flora", "Gaspard", "Gina", "Hugo", "Inès", "Ismaël", "Jade", "Joseph", "Kenza", "Léon", "Lila", "Louise", "Malik", "Margot", "Mina", "Nadia", "Nino", "Octave", "Olga", "Paco", "Rita", "Rose", "Samir", "Simone", "Théo", "Ugo", "Victoire", "Yann", "Yuna", "Zoé"]

const TAPIS := [
	{"nom": "Rubis", "prix": 0, "a": Color("7a1f33"), "b": Color("a63a45"), "c": Color("e0a94a"), "beaute": 0},
	{"nom": "Émeraude", "prix": 4000, "a": Color("0f4d45"), "b": Color("1d7263"), "c": Color("e6bd63"), "beaute": 6},
	{"nom": "Minuit", "prix": 12000, "a": Color("1b2358"), "b": Color("33408c"), "c": Color("f0c86e"), "beaute": 12},
	{"nom": "Améthyste", "prix": 30000, "a": Color("43205c"), "b": Color("6f3a8c"), "c": Color("ffd58a"), "beaute": 20},
]

const NIVEAUX_MISE := [["Petites mises", 0.6], ["Mises moyennes", 1.0], ["Grosses mises", 2.0]]
const REGLAGES := [["Généreuse", 0.6], ["Normale", 1.0], ["Gourmande", 1.6]]

const PUBS := [
	{"nom": "Tracts en ville", "prix": 600, "effet": 0.25, "nuits": 1, "chap": 1, "desc": "+25 % de clients cette nuit."},
	{"nom": "Radio Riviera", "prix": 2800, "effet": 0.45, "nuits": 2, "chap": 2, "desc": "+45 % de clients pendant 2 nuits."},
	{"nom": "Cars de touristes", "prix": 7000, "effet": 0.70, "nuits": 3, "chap": 3, "desc": "+70 % de clients pendant 3 nuits."},
	{"nom": "Gala de minuit", "prix": 26000, "effet": 1.0, "nuits": 3, "chap": 4, "desc": "Clients doublés 3 nuits, et bien plus de flambeurs.", "vip": true},
]

const PERSOS := {
	"basile": {"nom": "Basile", "role": "Ton bras droit"},
	"odette": {"nom": "Tante Odette", "role": "Ancienne patronne"},
	"corvo": {"nom": "Monsieur Corvo", "role": "Homme d'affaires"},
	"maren": {"nom": "Inspectrice Maren", "role": "Commission des jeux"},
	"sable": {"nom": "Viktor Sable", "role": "Patron du Sphinx"},
	"lola": {"nom": "Lola Mirage", "role": "Chanteuse"},
}

# but : [identifiant, cible, texte]
const CHAPITRES := [
	{"titre": "La salle d'Odette", "recit": [["odette", "Mon petit, je te laisse le Minuit. Trois murs, une dette, et la plus belle vue de la baie."], ["basile", "Moi c'est Basile. J'ai tout connu ici, même les bonnes années. On va les refaire."]],
		"buts": [["machines", 6, "Avoir 6 machines à sous"], ["servis", 60, "Recevoir 60 clients"], ["gain_nuit", 900, "Gagner 900 € en une nuit"]], "prime": 3000,
		"fin": [["basile", "Première étoile ! La ville recommence à prononcer ton nom."]]},
	{"titre": "Les premières tables", "recit": [["basile", "Les machines nourrissent la maison. Les tables lui donnent une âme. Il nous faut des croupiers."]],
		"buts": [["tables", 2, "Ouvrir 2 tables de jeu"], ["employes", 5, "Avoir 5 employés"], ["reputation", 45, "Atteindre 45 de réputation"], ["gain_nuit", 2500, "Gagner 2 500 € en une nuit"]], "prime": 6000,
		"fin": [["corvo", "Joli petit établissement. Je passerai te voir. Les amis, c'est important, la nuit."]]},
	{"titre": "Les amis de Corvo", "recit": [["corvo", "On m'appelle Corvo. Je prête, je protège, j'oublie rarement."], ["basile", "Installe un coffre et ouvre l'œil. Plus la maison brille, plus elle attire les mains agiles."]],
		"buts": [["ailes", 6, "Agrandir la salle à 6 ailes"], ["tricheurs", 3, "Attraper 3 tricheurs"], ["coffres", 1, "Installer un coffre-fort"], ["gain_nuit", 6000, "Gagner 6 000 € en une nuit"]], "prime": 12000,
		"fin": [["maren", "Inspectrice Maren. Vos comptes sont propres. Pour l'instant, cela me surprend agréablement."]]},
	{"titre": "La nuit des flambeurs", "recit": [["odette", "J'ai revu mes vieux amis de Monaco. Ils viendront, si tu as une table digne d'eux."], ["basile", "Un flambeur peut payer la nuit ou la ruiner. Garde toujours de l'argent d'avance."]],
		"buts": [["objet_baccara", 1, "Installer un Baccara privé"], ["flambeurs", 4, "Satisfaire 4 flambeurs"], ["ambiance", 15, "Atteindre 15 d'ambiance"], ["gain_nuit", 20000, "Gagner 20 000 € en une nuit"]], "prime": 25000,
		"fin": [["sable", "Viktor Sable, du Sphinx, juste en face. Profitez bien. Les lumières d'en face finissent toujours par s'éteindre."]]},
	{"titre": "Le Sphinx", "recit": [["sable", "Je baisse mes prix, j'engage vos croupiers, je vous souhaite bonne chance."], ["lola", "Sable m'a renvoyée. Donne-moi une scène et je lui vide sa salle."]],
		"buts": [["objet_scene", 1, "Construire une scène"], ["reputation", 75, "Atteindre 75 de réputation"], ["clients_nuit", 130, "Recevoir 130 clients en une nuit"], ["gain_nuit", 45000, "Gagner 45 000 € en une nuit"]], "prime": 60000,
		"fin": [["lola", "Tu as entendu ? Ce silence, de l'autre côté de la baie. C'est le Sphinx qui se vide."]]},
	{"titre": "Minuit Palace", "recit": [["odette", "Il ne reste qu'une chose à faire. Rachète-le. Rachète le Sphinx, et rends la baie à ceux qui l'aiment."]],
		"buts": [["objet_fontaine", 1, "Installer la Fontaine royale"], ["reputation", 88, "Atteindre 88 de réputation"], ["argent", 500000, "Réunir 500 000 € pour racheter le Sphinx"]], "prime": 0,
		"fin": [["sable", "Vous avez gagné. Gardez au moins mes palmiers, ils n'y sont pour rien."], ["odette", "Regarde. Toute la baie est allumée, et c'est chez toi. Je savais que tu tiendrais la nuit."]]},
]

# effets : argent, reputation, soupcons, corvo, clients (multiplicateur), nuits, moral, dette
const EVENEMENTS := [
	{"id": "corvo1", "qui": "corvo", "chap": 3, "unique": true, "texte": "Un quartier difficile, une vitrine fragile. Pour 1 500 € par semaine, je peux garantir qu'elle le reste. Enfin, qu'elle ne le soit plus.", "choix": [
		["Payer 1 500 €", {"argent": -1500, "corvo": 25, "soupcons": 8}, "La vitrine restera entière. Basile n'aime pas ça."],
		["Refuser poliment", {"corvo": -20, "reputation": 2}, "Corvo sourit. C'est pire que s'il avait crié."]]},
	{"id": "corvo2", "qui": "corvo", "chap": 3, "texte": "J'ai une valise. Elle a besoin de passer une nuit dans tes comptes. Il en reste toujours un peu au fond.", "choix": [
		["Prendre la valise (+7 000 €)", {"argent": 7000, "soupcons": 26, "corvo": 15}, "L'argent sent le tabac froid."],
		["Laisser la valise", {"corvo": -10}, "La valise repart. Tu dors mieux."]]},
	{"id": "vitrine", "qui": "basile", "chap": 3, "si": "corvo_bas", "texte": "Quelqu'un a brisé la vitrine cette nuit. Aucun témoin, évidemment.", "choix": [
		["Réparer (2 500 €)", {"argent": -2500}, "Le verre neuf brille encore plus."],
		["Porter plainte", {"argent": -2500, "soupcons": -12, "corvo": -8, "reputation": 1}, "L'inspectrice prend des notes. Beaucoup de notes."]]},
	{"id": "bus", "qui": "basile", "chap": 1, "texte": "Un car de touristes est en panne juste devant. Quarante personnes qui s'ennuient !", "choix": [
		["Offrir l'apéritif (300 €)", {"argent": -300, "clients": 0.6, "nuits": 1, "reputation": 1}, "Ils entrent en chantant."],
		["Les laisser attendre", {}, "Le car repart une heure plus tard."]]},
	{"id": "odette_lettre", "qui": "odette", "chap": 1, "unique": true, "texte": "J'ai retrouvé une enveloppe derrière mon miroir. Je te l'envoie. Ne la joue pas, malheureux !", "choix": [
		["Merci, tante Odette (+1 200 €)", {"argent": 1200}, "Il y avait aussi un petit mot : « Souris aux perdants. »"]]},
	{"id": "mariage", "qui": "lola", "chap": 2, "texte": "Des amis se marient ce soir et cherchent un endroit qui a de l'allure. Tu leur prêtes la salle ?", "choix": [
		["Offrir la soirée (800 €)", {"argent": -800, "reputation": 5, "clients": 0.25, "nuits": 1}, "On danse entre les machines."],
		["Faire payer la salle (+1 500 €)", {"argent": 1500, "reputation": -1}, "Ils paient, sans danser."]]},
	{"id": "inspection", "qui": "maren", "chap": 2, "si": "soupcons_haut", "texte": "Contrôle de routine. Vos machines rendent-elles vraiment ce que vous affichez ?", "choix": [
		["Ouvrir les comptes", {"amende": 1.0, "soupcons": -35}, "Elle repart avec un dossier et un chèque."],
		["Offrir un dîner (2 000 €)", {"argent": -2000, "soupcons": 14, "pari": 0.5}, "Elle repose sa fourchette très lentement."]]},
	{"id": "gagnant", "qui": "basile", "chap": 2, "texte": "Un client a gagné gros et demande qu'on le photographie avec son chèque. La presse est là.", "choix": [
		["Champagne pour lui (500 €)", {"argent": -500, "reputation": 4, "clients": 0.2, "nuits": 2}, "Demain, toute la ville croira que c'est facile."],
		["Pas de photo", {"reputation": -2}, "Il repart vexé, et riche."]]},
	{"id": "greve", "qui": "basile", "chap": 2, "si": "moral_bas", "texte": "L'équipe est à bout. Ils parlent de s'arrêter ce soir.", "choix": [
		["Prime générale (150 € chacun)", {"par_employe": -150, "moral": 25}, "Les sourires reviennent, et les chaussures brillent."],
		["Promettre des jours meilleurs", {"moral": -8}, "Ils ont déjà entendu cette chanson."]]},
	{"id": "sable1", "qui": "sable", "chap": 4, "texte": "Un de vos croupiers a beaucoup de talent. Je lui offre le double. Que dites-vous ?", "choix": [
		["S'aligner (3 000 €)", {"argent": -3000, "moral": 10}, "Il reste, et il le raconte à tout le monde."],
		["Le laisser partir", {"perd_croupier": 1, "moral": -5}, "Il part sans se retourner."]]},
	{"id": "sable2", "qui": "sable", "chap": 5, "texte": "Entre gens raisonnables, on peut se partager la baie. Les touristes pour moi, les habitués pour vous.", "choix": [
		["Accepter (+9 000 €)", {"argent": 9000, "clients": -0.3, "nuits": 3, "reputation": -3}, "La salle semble plus grande, d'un coup."],
		["La baie n'est pas à vendre", {"reputation": 4, "clients": -0.1, "nuits": 1}, "Basile applaudit derrière la porte."]]},
	{"id": "tempete", "qui": "basile", "chap": 2, "texte": "Orage sur la baie. Les gens cherchent un abri, mais la toiture fuit.", "choix": [
		["Réparer vite (700 €)", {"argent": -700, "clients": 0.35, "nuits": 1}, "Il pleut dehors, il fait doux dedans."],
		["Poser des seaux", {"clients": 0.15, "nuits": 1, "reputation": -3}, "Plic. Ploc. Ploc."]]},
	{"id": "influence", "qui": "lola", "chap": 3, "texte": "Une star du cinéma veut venir incognito. Donc avec quarante photographes.", "choix": [
		["Dérouler le tapis (2 000 €)", {"argent": -2000, "reputation": 6, "clients": 0.4, "nuits": 2}, "Elle perd avec beaucoup de grâce."],
		["Entrée discrète", {"reputation": 2}, "Personne n'a rien vu. Presque."]]},
	{"id": "vieux_joueur", "qui": "odette", "chap": 2, "texte": "Armand joue sa pension chez toi depuis trois soirs. Ce n'est plus un jeu, mon petit.", "choix": [
		["Le raccompagner et l'aider (400 €)", {"argent": -400, "reputation": 5, "soupcons": -6}, "Il reviendra pour le café. Seulement le café."],
		["Ce sont ses affaires", {"reputation": -4, "soupcons": 5}, "Odette raccroche sans dire au revoir."]]},
	{"id": "fournisseur", "qui": "basile", "chap": 3, "texte": "Un camion de champagne « tombé du chemin ». Moitié prix.", "choix": [
		["Acheter (1 000 €)", {"argent": -1000, "soupcons": 10, "bar": 1.5, "nuits": 3}, "Il pétille très correctement."],
		["Non merci", {"soupcons": -3}, "Le camion repart, tous feux éteints."]]},
	{"id": "gala", "qui": "maren", "chap": 4, "texte": "La Commission organise un gala contre le jeu excessif. Votre présence serait remarquée. Votre absence aussi.", "choix": [
		["Donner 4 000 €", {"argent": -4000, "soupcons": -25, "reputation": 6}, "Maren sourit. Une première."],
		["Envoyer des fleurs", {"soupcons": 4}, "Elle n'aime pas les fleurs."]]},
]

# incidents en pleine nuit. Effets en plus : humeur (toute la salle), panne (casse une machine), sale (saletés)
const INCIDENTS := [
	{"id": "ivre", "qui": "basile", "chap": 1, "texte": "Un client chante debout sur un tabouret. Il chante mal.", "choix": [
		["Lui offrir un café (60 €)", {"argent": -60, "humeur": 3}, "Il s'endort sur le bar, tout sourire."], ["Le laisser finir", {"humeur": -3, "sale": 3}, "Il connaît beaucoup de couplets."]]},
	{"id": "courant", "qui": "basile", "chap": 1, "texte": "Les plombs viennent de sauter dans l'allée des machines !", "choix": [
		["Payer l'électricien de garde (200 €)", {"argent": -200}, "Lumière ! Sous les applaudissements."], ["Taper sur le compteur", {"pari_panne": 0.5}, "Tu tapes. On retient son souffle."]]},
	{"id": "chien", "qui": "lola", "chap": 1, "texte": "Un petit chien s'est glissé dans la salle. Tout le monde le trouve adorable, sauf la plante verte.", "choix": [
		["L'adopter pour la nuit", {"humeur": 5, "sale": 2}, "On l'appelle Jeton."], ["Le raccompagner", {"humeur": -1}, "Il se retourne une dernière fois."]]},
	{"id": "tournee", "qui": "basile", "chap": 1, "texte": "La salle est un peu molle. Une tournée générale, patron ?", "choix": [
		["Tournée générale (25 € par client)", {"par_client": -25, "humeur": 9}, "Les verres tintent, les machines aussi."], ["Une autre fois", {}, "Basile range les verres."]]},
	{"id": "serie", "qui": "basile", "chap": 2, "texte": "Un joueur vient de gagner sept fois de suite. Un cercle se forme autour de lui.", "choix": [
		["Laisser la magie opérer", {"argent": -500, "humeur": 7, "reputation": 1}, "Huit. La salle explose."], ["Changer les cartes", {"humeur": -4}, "La chance n'aime pas les courants d'air."]]},
	{"id": "photographe", "qui": "maren", "chap": 2, "texte": "Un photographe prend les tables en photo. Pour un journal, dit-il.", "choix": [
		["Le laisser faire", {"reputation": 2, "soupcons": 5}, "Les photos sont belles. Trop nettes, même."], ["Confisquer la pellicule", {"soupcons": -3, "reputation": -1}, "Il proteste jusqu'à la porte."]]},
	{"id": "collier", "qui": "lola", "chap": 2, "texte": "Une cliente a perdu son collier dans la salle. Elle est au bord des larmes.", "choix": [
		["Tout le monde cherche", {"humeur": 4, "reputation": 1}, "Il était dans le seau à glaçons."], ["Lui offrir un dîner (150 €)", {"argent": -150, "humeur": 1}, "Le homard console un peu."]]},
	{"id": "pari_fou", "qui": "corvo", "chap": 3, "texte": "Un ami à moi veut jouer sa voiture à pile ou face. Contre 3 000 €. Vous êtes joueur ?", "choix": [
		["Pile ! (une chance sur deux)", {"pari_argent": 3000}, "La pièce tourne, tourne..."], ["La maison ne joue pas", {"corvo": -3}, "« Sage », dit Corvo. Ce n'est pas un compliment."]]},
	{"id": "musicien", "qui": "lola", "chap": 2, "texte": "Un saxophoniste demande à jouer un morceau. Juste un.", "choix": [
		["Un morceau (100 €)", {"argent": -100, "humeur": 6}, "Il en joue quatre. Personne ne s'en plaint."], ["Pas ce soir", {}, "Il joue dehors. On ouvre la porte."]]},
	{"id": "champagne", "qui": "basile", "chap": 3, "texte": "Le mondain de la table 2 réclame un champagne que nous n'avons pas.", "choix": [
		["Envoyer un taxi le chercher (400 €)", {"argent": -400, "reputation": 2, "humeur": 1}, "Il hoche la tête. C'est énorme."], ["Changer l'étiquette", {"pari_rep": 0.5}, "Il goûte. Il fronce un sourcil."]]},
	{"id": "dispute", "qui": "basile", "chap": 2, "texte": "Deux joueurs se disputent la même place. Le ton monte.", "choix": [
		["Envoyer un vigile", {"vigile": 1}, "Tout le monde se rassoit très vite."], ["Offrir 200 € de jetons à l'un", {"argent": -200, "humeur": 2}, "Les deux se découvrent des amis communs."]]},
	{"id": "espion", "qui": "sable", "chap": 5, "texte": "Un homme compte vos tables et note tout dans un carnet du Sphinx.", "choix": [
		["Lui donner de faux chiffres", {"clients": 0.2, "nuits": 2}, "Sable va commander quarante roulettes."], ["Le mettre dehors", {"humeur": -1, "reputation": 1}, "Il oublie son chapeau."]]},
]

# défis proposés chaque nuit : récompense en trèfles
const DEFIS := {
	"clients": "Recevoir %d clients", "services": "Encaisser %d € au bar et aux services", "humeur": "Finir avec %d de satisfaction", "tricheur": "Attraper %d tricheur",
	"gain": "Gagner %d € cette nuit", "propre": "Garder la salle propre à %d %%", "machines": "Gagner %d € aux machines", "tables": "Gagner %d € aux tables", "sans_refus": "Avoir %d clients contents",
}

const TALENTS := {
	"accueil": {"nom": "Sens de l'accueil", "desc": "+7 % de clients", "v": 0.07},
	"charme": {"nom": "Charme", "desc": "Les clients arrivent de meilleure humeur (+3)", "v": 3.0},
	"negoce": {"nom": "Négociation", "desc": "Objets et ailes 5 % moins chers", "v": 0.05},
	"mecano": {"nom": "Mains d'or", "desc": "25 % de pannes en moins", "v": 0.25},
	"oeil": {"nom": "Œil de lynx", "desc": "+10 de surveillance", "v": 10.0},
	"barman": {"nom": "Recettes secrètes", "desc": "Bar et services +15 %", "v": 0.15},
	"patron": {"nom": "Bon patron", "desc": "Le moral de l'équipe monte de 2 par nuit", "v": 2.0},
	"cachette": {"nom": "Double fond", "desc": "15 000 € de plus protégés", "v": 15000.0},
	"comptable": {"nom": "Comptabilité", "desc": "Salaires et entretien -7 %", "v": 0.07},
	"flair": {"nom": "Carnet mondain", "desc": "+35 % de flambeurs et de mondains", "v": 0.35},
	"maths": {"nom": "Probabilités", "desc": "Avantage de la maison +5 %", "v": 0.05},
	"trefle": {"nom": "Porte-bonheur", "desc": "+20 % de chances d'un trèfle en plus par défi", "v": 0.2},
}
const PRIX_TALENT := [3, 6, 10]

const VILLES := [
	{"nom": "La Riviera", "desc": "La baie d'Odette, douce et patiente.", "argent": 9000, "clients": 1.0, "prix": 1.0, "tricheurs": 1.0, "riches": 1.0, "sol": Color("2a2d4a"), "mer": Color("16365c")},
	{"nom": "Las Arenas", "desc": "Le désert. Beaucoup de monde, et beaucoup de tricheurs.", "argent": 12000, "clients": 1.35, "prix": 1.25, "tricheurs": 2.2, "riches": 0.9, "sol": Color("6b4636"), "mer": Color("8a5a3c")},
	{"nom": "Port-Jade", "desc": "Une île de grandes fortunes. Peu de clients, d'énormes mises.", "argent": 20000, "clients": 0.75, "prix": 1.5, "tricheurs": 1.3, "riches": 2.6, "sol": Color("1f4a46"), "mer": Color("0f4a55")},
	{"nom": "Nordlys", "desc": "Une nuit de six mois sous les aurores. Entretien hors de prix.", "argent": 15000, "clients": 1.1, "prix": 1.1, "tricheurs": 1.0, "riches": 1.5, "entretien": 2.2, "sol": Color("8fa6c4"), "mer": Color("27406b")},
]

const GUIDE := [
	["Défis et trèfles", "Chaque nuit propose trois défis. Un défi réussi rapporte des trèfles, à dépenser dans Gestion, onglet Talents."],
	["Bâtir la salle", "Touche Construire, choisis un objet, touche le sol pour le poser. Tourne-le avant de valider. Chaque objet doit rester accessible depuis l'entrée."],
	["La nuit", "Ouvre les portes quand tu es prêt. La nuit dure de 20 h à 4 h. Tu peux construire pendant l'ouverture, et accélérer le temps en haut à droite."],
	["Comment la maison gagne", "Chaque jeu garde une petite part des mises : c'est l'avantage de la maison. Sur une nuit, elle peut perdre. Sur dix nuits, elle gagne."],
	["Régler un jeu", "Touche un jeu pour choisir ses mises et sa générosité. Gourmand rapporte plus, mais fâche les clients et attire l'inspectrice."],
	["Les clients", "Ils ont soif, faim, envie de jouer. Touche quelqu'un pour savoir ce qu'il pense. Un client content revient et parle de toi."],
	["Le personnel", "Une table sans croupier est fermée. Un bar sans serveur aussi. Recrute un peu plus que le strict nécessaire."],
	["Propreté et pannes", "La foule salit et les machines cassent. Un agent d'entretien et un technicien suffisent au début."],
	["Les tricheurs", "Un œil rouge au-dessus d'un client signale un doute. Touche-le pour l'expulser. Un innocent expulsé coûte de la réputation."],
	["Ambiance", "Les décors embellissent tout ce qui les entoure. Une belle salle garde les clients plus longtemps et attire les plus riches."],
	["Réputation", "Elle suit l'humeur des clients qui sortent. Plus elle monte, plus il y a de monde à la porte."],
	["Les flambeurs", "Leurs mises sont énormes. Ils peuvent faire ta nuit ou la vider. Garde une réserve en caisse."],
	["Vols et coffre", "Au-delà de ce que tes coffres protègent, une partie de l'argent peut disparaître la nuit."],
	["Soupçons", "Valises, réglages gourmands, dîners offerts : l'inspectrice Maren finit par venir. Le vert, c'est tranquille."],
	["Agrandir", "Construire puis Agrandir : chaque aile achetée donne 36 cases de plus."],
	["La banque", "Un prêt aide à grandir. Il se rembourse un peu chaque nuit, avec 10 % d'intérêt."],
]


static func objet(id: String) -> Dictionary:
	return OBJETS[id]


static func plan(id: String, r: int) -> Array:
	## Cases [x, y, type] du plan tourné de r quarts de tour.
	var p: Array = OBJETS[id].plan
	var w: int = p[0].length()
	var h: int = p.size()
	var l := []
	for j in h:
		for i in w:
			var x := i
			var y := j
			var ww := w
			var hh := h
			for _k in r:
				var nx := hh - 1 - y
				y = x
				x = nx
				var t := ww
				ww = hh
				hh = t
			l.append([x, y, p[j][i]])
	return l


static func taille(id: String, r: int) -> Vector2i:
	var p: Array = OBJETS[id].plan
	var t := Vector2i(p[0].length(), p.size())
	return t if r % 2 == 0 else Vector2i(t.y, t.x)


static func est_table(id: String) -> bool:
	return OBJETS[id].get("staff", "") == "croupier"


static func est_machine(id: String) -> bool:
	return id in ["sous1", "sous2", "videopoker", "mega"]


static func euros(v: float) -> String:
	var s := str(absi(int(round(v))))
	var o := ""
	while s.length() > 3:
		o = " " + s.right(3) + o
		s = s.left(s.length() - 3)
	return ("-" if v <= -0.5 else "") + s + o + " €"
