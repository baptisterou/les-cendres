class_name Histoire
## « Cinquante-deux ». Que des données : missions, étapes, paroles.
## Lieux : ["m", module, numéro, x, y, z] dans le repère d'un bâtiment ; ["g", grand lieu, x, y, z] ; ["s", x, z, hauteur au-dessus du sol].
## Étapes : va, vite (s), suis (ch), fuis, abats (n), radio, photo (d), figure (cle, n), relais (q), trouve (pts), reste (s), borne (id),
## parle (rien à faire qu'écouter), regle (heure, meteo), choix, fin.

const QUI := {
	"iris": ["IRIS", Color(1.0, 0.45, 0.70)], "odette": ["ODETTE", Color(1.0, 0.76, 0.36)], "basile": ["BASILE", Color(0.45, 0.80, 0.95)],
	"milo": ["OPÉRATEUR 7", Color(1.0, 0.38, 0.30)], "habitant": ["VOIX", Color(0.80, 0.86, 0.84)], "baleine": ["52 Hz", Color(0.40, 0.80, 1.0)],
}
const ACTES := ["PROLOGUE", "ACTE I", "ACTE II", "ACTE III", "ACTE IV"]
const TITRES := ["La barrière", "Ce qui reste", "Les voix", "L'oreille", "Cinquante-deux"]

const L := [
	# ================================================================ PROLOGUE
	{"nom": "Un signal faible", "acte": 0, "dep": ["s", 2925, 104, 3.0], "cap": 90.0, "heure": 18.2, "resume": "Derrière la barrière, une vieille balise appelle encore.", "etapes": [
		{"t": "va", "l": ["s", 2886, 97, 4.5], "r": 5.0, "txt": "Avance vers la barrière", "aide": "vole", "dit": [["iris", "Ça enregistre ? Bon. Ici Iris Delcourt."], ["iris", "Si tu captes ça, c'est que tu as passé la tête par-dessus la barrière. Curieux. J'aime ça."]]},
		{"t": "va", "l": ["s", 2840, 92, 22.0], "r": 6.0, "txt": "Monte dans l'anneau", "aide": "monte", "dit": [["iris", "Grimpe un peu. D'en haut, on respire."]]},
		{"t": "borne", "id": "barriere", "txt": "Traverse la borne de recharge", "aide": "borne", "dit": [["iris", "Tu as trois minutes de batterie. Pas une de plus. Alors j'ai laissé des bornes derrière moi."], ["iris", "Passe au travers. Même pas besoin de ralentir."]]},
		{"t": "vite", "l": ["s", 2690, 70, 8.0], "r": 8.0, "s": 16.0, "txt": "Fonce le long de l'autoroute", "aide": "turbo", "dit": [["iris", "Regarde-les, ces voitures. Toutes dans le même sens."]]},
		{"t": "figure", "l": ["s", 2600, 52, 20.0], "r": 120.0, "cle": "flip", "n": 2, "txt": "Fais 2 figures", "aide": "figure", "dit": [["iris", "Onze ans que personne ne s'amuse ici. Fais-moi une pirouette. Pour le principe."]]},
		{"t": "va", "l": ["s", 2510, 40, 60.0], "r": 12.0, "txt": "Prends de la hauteur", "dit": [["iris", "Voilà. Maintenant, monte. Et regarde vers l'ouest."]]},
		{"t": "photo", "l": ["s", 100, 330, 60.0], "d": 9999.0, "a": 0.90, "titre": true, "txt": "Regarde la baie", "dit": [["iris", "La baie de Sainte-Aube. Quarante et une mille personnes."], ["iris", "Elles sont parties en une nuit. Moi, je suis restée. J'ai du son à enregistrer."]]}]},
	{"nom": "La dame de la nuit", "acte": 0, "dep": ["s", 2585, -350, 30.0], "resume": "Quelqu'un parle encore à la radio, chaque nuit, pour personne.", "etapes": [
		{"t": "radio", "l": ["m", "caravane_odette", 0, 0, 5.5, 5], "r": 9.0, "txt": "Cherche d'où vient la voix", "regle": {"heure": 20.6}, "dit": [["odette", "Il est neuf heures, il fait doux, et vous êtes sur Radio Sainte-Aube."], ["odette", "Comme hier. Comme tous les soirs depuis quatre mille nuits. Personne n'appelle. C'est reposant."]]},
		{"t": "reste", "l": ["m", "caravane_odette", 0, 2, 3, 6], "r": 11.0, "s": 5.0, "txt": "Reste près de la caravane", "dit": [["odette", "Oh ! Un insecte. Non. Un appareil."], ["odette", "Approchez, je ne mords plus. C'est Argos qui vous envoie ? Non, vous volez trop mal."]]},
		{"t": "borne", "id": "carriere", "txt": "Ouvre la borne d'Odette", "dit": [["odette", "La petite Iris a posé un de ses engins là-derrière. Servez-vous. Moi, je ne vole pas."]]},
		{"t": "trouve", "txt": "Rallume l'antenne d'Odette", "pts": [["m", "silo", 2, 0, 20, 0], ["s", 2455, -790, 14.0], ["s", 2395, -770, 16.0]], "r": 5.0, "dit": [["odette", "Mon antenne porte à trois cents mètres. Il y a des relais dans la carrière. Un petit coup d'hélice, ça réveille."]]},
		{"t": "parle", "dit": [["odette", "J'ai un auditeur ! Alors écoutez : tant que les mâts d'Argos tournent, la baie reste éteinte."], ["odette", "Éteignez leurs mâts. Rendez-nous la lumière. Et si vous croisez Iris, dites-lui que je lui garde une tisane."]]}]},

	# ================================================================ ACTE I
	{"nom": "La cloche de la Combe", "acte": 1, "dep": ["s", 2290, 1600, 14.0], "resume": "Un village, une église, un mât d'Argos au milieu.", "etapes": [
		{"t": "va", "l": ["m", "fontaine", 1, 0, 9, 0], "r": 8.0, "txt": "Entre dans le village", "dit": [["iris", "La Combe. Trois cents habitants, une fontaine, une cloche fendue."], ["iris", "Les gens d'ici ont laissé leurs portes ouvertes. Pour les chats."]]},
		{"t": "relais", "q": "combe", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Appareil non identifié, ici opérateur 7. Vous survolez une zone interdite."], ["milo", "Merci de faire demi-tour. Bonne journée."], ["iris", "Le mât a un œil en haut. Brouille-le et il s'endort."]]},
		{"t": "va", "l": ["m", "eglise", 0, 0, 29, 26], "r": 5.0, "txt": "Passe dans le clocher", "son": "cloche", "dit": [["habitant", "La lumière est revenue sur la place. Regarde, maman, la lumière."], ["iris", "Ça, c'est une voix que j'ai captée la dernière nuit. Va réveiller la cloche."]]},
		{"t": "borne", "id": "combe", "txt": "Ouvre la borne du village", "dit": [["odette", "Je l'entends ! Je l'entends d'ici ! Elle est toujours aussi fausse."]]}]},
	{"nom": "Le pont des Adieux", "acte": 1, "dep": ["s", 1560, 1760, 20.0], "resume": "On venait y jeter des lettres dans la Lorne.", "etapes": [
		{"t": "va", "l": ["m", "pont", 0, 150, 12, 0], "r": 10.0, "txt": "Rejoins le pont", "dit": [["iris", "On l'appelle le pont des Adieux. On y venait pour se quitter proprement."]]},
		{"t": "trouve", "txt": "Écoute les voix sous le pont", "pts": [["m", "pont", 0, 90, -14, 0], ["m", "pont", 0, 0, -16, 8], ["m", "pont", 0, -90, -14, 0]], "r": 7.0, "voix": ["Je t'écrirai. Enfin, j'essaierai.", "Tiens, garde mes clés. Tu arroseras.", "On se retrouve au bord de l'eau, d'accord ?"], "dit": [["iris", "Leurs mots sont restés coincés dessous, avec l'écho. Passe entre les piles, doucement."]]},
		{"t": "relais", "q": "pont", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Encore vous. Je dois vous signaler, vous savez. C'est la procédure."]]},
		{"t": "va", "l": ["m", "pont", 0, 0, 58, 0], "r": 12.0, "txt": "Monte au-dessus des pylônes", "dit": [["odette", "Le pont est allumé ? D'ici, on dirait une guirlande. Mon mari m'a demandée en mariage dessus."], ["odette", "J'ai dit non. Puis j'ai couru. Il était déjà au milieu, le pauvre."]]}]},
	{"nom": "Le dernier train", "acte": 1, "dep": ["s", 760, 420, 14.0], "resume": "Il est parti à 23 h 52. Il n'est jamais arrivé.", "etapes": [
		{"t": "va", "l": ["m", "gare", 0, 0, 9, 40], "r": 8.0, "txt": "Traverse la gare", "dit": [["iris", "Gare de Sainte-Aube, 23 h 52. Le dernier train. Ils étaient neuf cents pour trois cents places."]]},
		{"t": "suis", "ch": [["m", "gare", 0, 0, 8, -70], ["m", "wagon0", 1, 0, 9, 0], ["m", "wagon3", 2, 0, 10, 0], ["s", 778, -230, 12.0], ["s", 720, -560, 14.0], ["s", 662, -792, 12.0]], "v": 13.0, "txt": "Suis le souvenir d'Iris le long des rails", "dit": [["iris", "J'ai suivi la voie. Mon drone filme encore. Accroche-toi à lui."]]},
		{"t": "va", "l": ["m", "wagon0", 4, 0, 6, 0], "r": 8.0, "txt": "Retrouve le train sur le viaduc", "dit": [["iris", "Et là, plus rien. Le train s'est arrêté au milieu du viaduc. Le courant a été coupé."]]},
		{"t": "reste", "l": ["m", "wagon0", 5, 0, 6, 0], "r": 12.0, "s": 8.0, "txt": "Écoute les wagons", "voix": ["On est arrêtés. C'est normal, sûrement.", "Chut. Tu entends ? On dirait que quelqu'un chante."], "dit": [["habitant", "On est arrêtés. C'est normal, sûrement."], ["habitant", "Chut. Tu entends ? On dirait que quelqu'un chante. Tout en bas."]]},
		{"t": "fuis", "l": ["s", 330, -1270, 40.0], "r": 14.0, "n": 1, "txt": "Sème le robot d'Argos", "dit": [["milo", "Un chasseur est en route. Ne le prenez pas pour vous, il est automatique."], ["iris", "Il va te suivre à la trace. Casse la ligne, passe derrière quelque chose !"]]},
		{"t": "parle", "dit": [["iris", "Ils sont tous descendus à pied, dans la nuit. Personne ne s'est plaint. C'est ça qui m'a fait peur."]]}]},
	{"nom": "Les néons du Mirage", "acte": 1, "dep": ["g", "mirage", 0, 9, 110], "heure": 21.2, "meteo": "pluie", "resume": "Un centre commercial qui refuse de s'éteindre.", "etapes": [
		{"t": "va", "l": ["g", "mirage", 0, 4, 30], "r": 6.0, "txt": "Entre dans le Mirage", "dit": [["iris", "Ils ont coupé le courant de toute la ville. Les néons du Mirage, eux, n'ont pas voulu."]]},
		{"t": "va", "l": ["g", "mirage", 45, 9, 0], "r": 7.0, "txt": "Remonte la galerie", "dit": [["iris", "Attention au verre. Et aux mannequins. Je ne m'y suis jamais faite."]]},
		{"t": "photo", "l": ["g", "mirage", -61.5, 15.5, 0], "de": ["g", "mirage", -82, 13, 0], "d": 42.0, "txt": "Cadre l'écran de la grande salle", "dit": [["iris", "Au bout, il y a un cinéma. Le film tourne toujours. C'est moi qui l'ai branché."]]},
		{"t": "va", "l": ["g", "mirage", 0, -11, 0], "r": 6.0, "txt": "Descends dans le puits", "dit": [["iris", "L'impulseur que je t'ai laissé est en bas. Contre les machines d'Argos, ça aide."]]},
		{"t": "trouve", "txt": "Prends l'impulseur sur le quai", "pts": [["g", "mirage", 14, -20, 0]], "r": 5.0, "gagne": {"arme": true}, "dit": []},
		{"t": "abats", "n": 2, "l": ["g", "mirage", 0, 30, 40], "txt": "Neutralise les robots d'Argos", "aide": "tire", "dit": [["milo", "Unités du Mirage, un intrus. Interceptez. S'il vous plaît."], ["iris", "Remonte et vise l'œil rouge !"]]},
		{"t": "relais", "q": "mirage", "txt": "Éteins le mât d'Argos", "dit": [["iris", "La voie est libre. Le mât est juste devant l'entrée."]]}]},
	{"nom": "La place de la Halle", "acte": 1, "dep": ["s", 330, 30, 40.0], "heure": 21.6, "meteo": "clair", "resume": "Le cœur de la ville. Tout part de là.", "etapes": [
		{"t": "va", "l": ["m", "eglise", 1, 0, 60, 0], "r": 12.0, "txt": "Survole l'église Sainte-Aube", "dit": [["odette", "Vous êtes en ville ? Décrivez-moi. Non. Ne me décrivez pas."], ["odette", "Si. Décrivez-moi."]]},
		{"t": "suis", "rue": [[4, 4], [4, 5], [3, 5], [3, 8], [4, 8], [4, 12], [5, 12]], "h": 9.0, "v": 12.5, "txt": "Suis le drone d'Iris dans les rues", "dit": [["iris", "Je connais un raccourci. Je connais tous les raccourcis."]]},
		{"t": "relais", "q": "centre", "txt": "Éteins le grand mât", "dit": [["iris", "C'est celui-là qui tient toute la ville. Il va se défendre."], ["milo", "Je vous vois. Franchement, à votre place, j'aurais honte. Enfin, non. Mais je dois le dire."]]},
		{"t": "photo", "l": ["s", 100, 330, 30.0], "de": ["s", 240, 60, 110.0], "d": 9999.0, "a": 0.90, "txt": "Prends du recul et regarde", "dit": [["odette", "Mon Dieu. Je vois une lueur, au bout de la vallée. C'est chez nous ?"], ["iris", "Des lampadaires. Juste des lampadaires. Et pourtant."]]},
		{"t": "borne", "id": "centre", "txt": "Ouvre la borne de la Halle", "dit": [["odette", "J'ai dansé sous cette halle. Avec un boucher. Il sentait le savon."]]}]},
	{"nom": "Radio Sainte-Aube", "acte": 1, "dep": ["s", 330, 420, 40.0], "resume": "Porter la voix d'Odette jusqu'à la mer.", "etapes": [
		{"t": "trouve", "txt": "Place les trois répéteurs", "pts": [["m", "chateau_eau", 2, 0, 38, 0], ["m", "cinema", 0, 0, 24, 0], ["m", "eglise", 1, 0, 56, 26]], "r": 6.0, "dit": [["odette", "Je veux qu'on m'entende jusqu'à la plage. C'est vaniteux, je sais."], ["iris", "Il lui faut trois points hauts. Le château d'eau, le cinéma, le clocher."]]},
		{"t": "figure", "l": ["m", "eglise", 1, 0, 60, 0], "r": 90.0, "cle": "looping", "n": 2, "txt": "Trace 2 loopings pour ouvrir l'antenne", "aide": "looping", "dit": [["odette", "On n'entend que du vent. Faites quelque chose de spectaculaire."]]},
		{"t": "va", "l": ["s", -330, 250, 14.0], "r": 10.0, "txt": "Écoute sur la digue", "radio": true, "dit": [["odette", "Ici Radio Sainte-Aube, sur toute la baie ! Pour vous, là-haut, une valse."], ["odette", "La radio est à vous. Allumez-la, éteignez-la. Je serai là."]]},
		{"t": "parle", "dit": [["iris", "Tu sais ce que j'enregistrais, cette nuit-là ? Pas les sirènes. Les gens."], ["iris", "Il y a cinquante-deux voix que j'ai semées dans la baie. Si tu en trouves, garde-les-moi."]]}]},

	# ================================================================ ACTE II
	{"nom": "La grande roue", "acte": 2, "dep": ["s", -760, 60, 20.0], "heure": 19.4, "meteo": "clair", "resume": "Lunapark a fermé un soir d'été, en plein tour.", "etapes": [
		{"t": "va", "l": ["m", "entree_fete", 0, 0, 6, 0], "r": 6.0, "txt": "Passe sous l'arche de Lunapark", "dit": [["iris", "Lunapark. J'y travaillais l'été. Je faisais les voix du train fantôme."]]},
		{"t": "suis", "rail": true, "v": 15.0, "txt": "Descends les montagnes russes", "dit": [["iris", "Le wagon ne marche plus. Toi, si. Suis le rail !"]]},
		{"t": "relais", "q": "fete", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Vous savez que je venais ici, enfant ? Pardon. Je n'ai pas le droit de dire ça."]]},
		{"t": "trouve", "txt": "Débloque les nacelles de la roue", "pts": [["m", "roue", 0, 0, 34, 0], ["m", "roue", 0, 33, 0, 0], ["m", "roue", 0, -33, 0, 0]], "r": 7.0, "apres": "roue", "dit": [["iris", "Le courant est là, mais la roue est coincée. Pousse-la un peu."]]},
		{"t": "reste", "l": ["m", "roue", 0, 0, 0, 22], "r": 26.0, "s": 7.0, "txt": "Regarde-la tourner", "dit": [["habitant", "Encore un tour ! Encore un tour, papi !"], ["iris", "J'ai gardé celle-là pour les mauvais jours."]]}]},
	{"nom": "Les Hautes-Voiles", "acte": 2, "dep": ["s", -480, -930, 16.0], "heure": 17.5, "resume": "Neuf barres, deux mille fenêtres, autant d'histoires.", "etapes": [
		{"t": "va", "l": ["m", "barre2", 0, 0, 30, 12], "r": 9.0, "txt": "Longe les façades", "dit": [["iris", "Les Hautes-Voiles. Un architecte y voyait des bateaux. Les gamins y voyaient des buts."]]},
		{"t": "trouve", "txt": "Recueille les voix aux fenêtres", "pts": [["m", "barre0", 1, -12, 21, 11], ["m", "barre1", 1, 6, 34, 11], ["m", "barre0", 2, 14, 12, 11], ["m", "barre1", 3, -8, 26, 11]], "r": 5.0, "voix": ["Le linge est sec, on le rentrera demain.", "Tu montes le son ? On n'entend plus le voisin.", "Il manque un deux de trèfle à ce jeu, je te l'avais dit.", "Les petits dorment. Ne les réveille pas, on les portera."], "dit": [["iris", "Approche-toi des fenêtres. Doucement. Ce sont des gens."]]},
		{"t": "relais", "q": "cite", "txt": "Éteins le mât d'Argos", "dit": [["milo", "On m'a dit que les habitants avaient demandé à partir. C'est écrit dans mon dossier."], ["milo", "Vous croyez que c'est vrai ?"]]},
		{"t": "vite", "l": ["m", "chateau_eau", 3, 0, 40, 0], "r": 9.0, "s": 20.0, "txt": "Rejoins le château d'eau", "dit": [["iris", "Une patrouille ! File vers le château d'eau, de là on voit tout."]]},
		{"t": "photo", "l": ["m", "barre2", 0, 0, 14, 0], "d": 9999.0, "a": 0.90, "txt": "Regarde la cité s'allumer", "dit": [["habitant", "Au cinquième, ils ont laissé la lumière. Ça fait de la compagnie."]]}]},
	{"nom": "Le match interrompu", "acte": 2, "dep": ["s", -1190, -455, 14.0], "heure": 20.4, "resume": "La 87e minute dure depuis onze ans.", "etapes": [
		{"t": "va", "l": ["m", "stade", 0, 0, 12, 0], "r": 10.0, "txt": "Entre dans le stade", "dit": [["iris", "Un partout à la 87e. Puis les haut-parleurs ont demandé à tout le monde de sortir, dans le calme."]]},
		{"t": "relais", "q": "stade", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Argos se sert du stade pour entraîner ses drones. Entre nous, ils s'ennuient."]]},
		{"t": "abats", "n": 4, "l": ["m", "stade", 0, 0, 14, 0], "txt": "Termine le match", "dit": [["iris", "Ils arrivent. Quatre contre un. On a vu pire, comme arbitrage."]]},
		{"t": "parle", "dit": [["habitant", "But ! But ! Mais regardez-moi ce but !"], ["odette", "L'arène est à vous, mon petit. Revenez vous battre quand vous voulez."]]}]},
	{"nom": "Corne de brume", "acte": 2, "dep": ["s", -1560, 1000, 40.0], "heure": 6.6, "meteo": "brume", "resume": "Au large, quelqu'un répond avec une corne de brume.", "etapes": [
		{"t": "radio", "l": ["m", "phare", 0, 0, 46, 0], "r": 14.0, "txt": "Trouve le phare dans la brume", "son": "corne", "dit": [["basile", "QUI VA LÀ ?"], ["odette", "Basile ! Vieille moule ! Tu es vivant ?"], ["basile", "ÉVIDEMMENT QUE JE SUIS VIVANT."]]},
		{"t": "reste", "l": ["m", "maison_gardien", 0, 0, 7, 9], "r": 13.0, "s": 5.0, "txt": "Présente-toi au gardien", "dit": [["basile", "On m'a dit d'évacuer. J'ai dit : et les bateaux ? On m'a dit : il n'y a plus de bateaux."], ["basile", "Eh ben justement. S'il en revient un."]]},
		{"t": "relais", "q": "phare", "txt": "Éteins le mât d'Argos", "dit": [["basile", "Leur mât m'a grillé la lanterne. Onze ans que j'allume une bougie."]]},
		{"t": "va", "l": ["m", "phare", 0, 0, 38.2, 6.5], "r": 4.0, "txt": "Rallume la lanterne", "son": "corne", "apres": "phare", "dit": [["basile", "Tourne autour de la lanterne. Un tour par éclat. Doucement, elle est vieille."]]},
		{"t": "parle", "dit": [["basile", "Certaines nuits, il y a quelque chose qui chante sous l'eau. Très bas. Ça fait vibrer la soupe."], ["basile", "Personne ne me croit. Toi, tu ne dis rien. C'est déjà ça."]]}]},
	{"nom": "Les chalutiers", "acte": 2, "dep": ["s", -260, 1330, 14.0], "heure": 17.8, "meteo": "nuages", "resume": "Ils sont restés à quai, moteurs froids.", "etapes": [
		{"t": "va", "l": ["m", "cargo", 0, 0, 40, 0], "r": 10.0, "txt": "Survole le cargo échoué", "dit": [["basile", "Le Saint-Elme. Il s'est couché là le lendemain. L'équipage ? Demande à la mer."]]},
		{"t": "suis", "ch": [["m", "cargo", 0, 14, 12, -40], ["s", -22, 1190, 16.0], ["s", -20, 1130, 13.0], ["s", 20, 1130, 9.0], ["s", 60, 1240, 7.0], ["s", 60, 1380, 8.0], ["m", "ponton", 1, 0, 7, 0]], "v": 13.0, "txt": "Suis le drone d'Iris entre les conteneurs", "dit": [["iris", "Les dockers appelaient ça le labyrinthe. Moi, je l'appelle un mardi."]]},
		{"t": "trouve", "txt": "Réveille les radios des chalutiers", "pts": [["m", "chalutier0", 0, 0, 10, 0], ["m", "chalutier0", 1, 0, 10, 0], ["m", "ponton", 5, 0, 7, 0]], "r": 6.0, "voix": ["Belle-Lurette à la capitainerie. On rentre. Gardez-nous la soupe.", "Il y a une bête énorme sous la coque. Elle ne nous veut rien. Elle passe.", "Coupez les moteurs. Coupez tout. Écoutez."], "dit": [["basile", "Les bateaux ont tous une radio. Et une radio, ça se souvient."]]},
		{"t": "relais", "q": "port", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Ils parlent d'une bête. Dans mon dossier, il n'y a pas de bête."]]}]},
	{"nom": "Acier", "acte": 2, "dep": ["s", 440, 860, 14.0], "heure": 19.8, "meteo": "couvert", "resume": "Les Forges n'ont jamais aimé le silence.", "etapes": [
		{"t": "va", "l": ["m", "usine", 0, 0, 8, 0], "r": 9.0, "txt": "Traverse l'usine", "dit": [["iris", "Mon père travaillait ici. Le soir, il parlait encore trop fort. Pour couvrir les machines."]]},
		{"t": "va", "l": ["m", "haut_fourneau", 0, 0, 50, 0], "r": 9.0, "txt": "Grimpe au sommet du haut-fourneau", "dit": [["iris", "La ville faisait un bruit fou. On ne s'en rendait pas compte."]]},
		{"t": "relais", "q": "forges", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Trois chasseurs sur zone. Je suis désolé. Vraiment. Filez."]]},
		{"t": "fuis", "l": ["m", "gare", 0, 0, 6, 0], "r": 14.0, "n": 3, "txt": "Fuis jusqu'à la gare", "dit": [["iris", "Par la voie ferrée ! Reste bas !"]]},
		{"t": "parle", "dit": [["iris", "Réfléchis : on n'évacue pas une ville pour une fuite. Pas en une nuit. Pas en silence."], ["iris", "On a demandé à quarante et une mille personnes de se taire."]]}]},
	{"nom": "Les Hauts-Sapins", "acte": 2, "dep": ["g", "sanatorium", 0, 6, 80], "heure": 8.2, "meteo": "clair", "resume": "Iris a vécu ici onze mois.", "etapes": [
		{"t": "va", "l": ["g", "sanatorium", 0, 4, 3], "r": 6.0, "txt": "Entre dans le grand hall", "dit": [["iris", "Bienvenue chez moi. Enfin, chez les tuberculeux, puis chez moi."]]},
		{"t": "photo", "l": ["g", "sanatorium", 9.8, 13.6, 0], "de": ["g", "sanatorium", 0, 12, 3], "d": 17.0, "txt": "Cadre la baleine peinte", "dit": [["iris", "Ma première baleine. Regarde-la bien. J'en ai peint douze, dans toute la baie."]]},
		{"t": "va", "l": ["g", "sanatorium", -79, 3.4, 0], "r": 6.0, "txt": "Rejoins le petit théâtre", "dit": [["iris", "Il y a un théâtre dans l'aile ouest. J'y donnais des concerts pour les chauves-souris."]]},
		{"t": "figure", "l": ["g", "sanatorium", -79, 4.5, 4], "r": 16.0, "cle": "flip", "n": 3, "txt": "Fais 3 figures sur scène", "dit": [["iris", "À toi. Le public est exigeant."]]},
		{"t": "relais", "q": "sanatorium", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Opérateur 7. J'ai une question qui n'est pas dans la procédure."], ["milo", "À qui parlez-vous ?"]]},
		{"t": "va", "l": ["g", "sanatorium", -55.6, 34, -37.5], "r": 8.0, "txt": "Monte au-dessus du clocher", "dit": [["iris", "Dernière bande. Je l'ai enregistrée là-haut. Monte."]]}]},
	{"nom": "En direct", "acte": 2, "dep": ["g", "sanatorium", -55.6, 40, -20], "heure": 20.3, "resume": "Les enregistrements s'arrêtent ici.", "etapes": [
		{"t": "reste", "l": ["g", "sanatorium", -40, 44, -20], "r": 30.0, "s": 9.0, "txt": "Écoute la dernière bande", "dit": [["iris", "Voilà. Dernière bande. Après ça, je monte vers Val-Noir. Si tu m'écoutes, c'est que…"], ["iris", "C'est que je n'ai pas dû revenir."]]},
		{"t": "figure", "l": ["g", "sanatorium", -40, 50, -20], "r": 90.0, "cle": "looping", "n": 3, "txt": "Réponds-lui : 3 loopings", "dit": [["odette", "Ne restez pas planté là. Faites-lui signe. On ne sait jamais."]]},
		{"t": "parle", "dit": [["iris", "…"], ["iris", "Attends. C'est toi, les loopings ?"], ["iris", "Ce n'est pas une bande. Je te vois. Je te vois !"], ["odette", "IRIS ?"], ["iris", "Bonsoir, Odette. Je veux bien cette tisane."]]},
		{"t": "suis", "ch": [["g", "sanatorium", -10, 48, 10], ["g", "sanatorium", 40, 40, 60], ["s", -480, -1540, 24.0], ["s", -370, -1360, 20.0], ["s", -310, -1200, 20.0], ["s", -330, -1000, 26.0]], "v": 15.0, "txt": "Suis la lueur d'Iris", "gagne": {"modele": "iris"}, "dit": [["iris", "Je suis coincée quelque part où l'on n'entend rien. Mais je peux encore allumer une lampe, et la promener sur la ville."], ["iris", "Suis-la. Au bout, je te donne mes réglages. Ne raye rien."]]}]},

	# ================================================================ ACTE III
	{"nom": "Piste 09", "acte": 3, "dep": ["s", -1500, -940, 16.0], "heure": 16.4, "meteo": "nuages", "resume": "Quatorze avions, et pas un n'a décollé.", "etapes": [
		{"t": "vite", "l": ["s", -2380, -952, 6.0], "r": 12.0, "s": 40.0, "txt": "Remonte la piste à fond", "dit": [["iris", "Mille mètres tout droit. Tu connais la suite."]]},
		{"t": "va", "l": ["m", "hangar", 1, 0, 5, 0], "r": 7.0, "txt": "Fouille le hangar", "dit": [["iris", "Des avions pleins de carburant. Si c'était vraiment une fuite, pourquoi garder les avions au sol ?"]]},
		{"t": "relais", "q": "aerodrome", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Parce que les avions font du bruit."], ["milo", "C'est la première fois que je lis l'ordre en entier. « Supprimer toute source sonore »."]]},
		{"t": "va", "l": ["m", "tour_controle", 0, 0, 33, 0], "r": 9.0, "txt": "Monte à la tour de contrôle", "gagne": {"modele": "frelon"}, "dit": [["iris", "Il y a un Frelon dans l'armoire de la tour. Il hurle. Ils détestaient ça."]]}]},
	{"nom": "Saint-Loup ne dort pas", "acte": 3, "dep": ["s", -1690, -1720, 20.0], "heure": 18.6, "meteo": "couvert", "resume": "Sur la crête, dix éoliennes attendent le vent.", "etapes": [
		{"t": "va", "l": ["m", "halle", 0, 0, 18, 0], "r": 9.0, "txt": "Survole Saint-Loup", "dit": [["odette", "Ma sœur habitait Saint-Loup. Elle est partie avec les autres. Elle m'écrivait qu'elle entendait la mer. À huit cents mètres d'altitude."]]},
		{"t": "borne", "id": "saintloup", "txt": "Ouvre la borne du village", "dit": [["iris", "Recharge ici. Après, ça monte."]]},
		{"t": "trouve", "txt": "Débloque trois éoliennes", "pts": [["m", "eolienne", 0, 0, 53, -9], ["m", "eolienne", 1, 0, 53, -9], ["m", "eolienne", 2, 0, 53, -9]], "r": 8.0, "apres": "vent", "dit": [["iris", "Argos les a freinées. Elles sifflaient. Passe devant le moyeu, le frein saute."]]},
		{"t": "reste", "l": ["m", "eolienne", 1, 0, 58, -30], "r": 34.0, "s": 7.0, "txt": "Écoute le vent", "dit": [["habitant", "J'entends la mer. Je te jure, d'ici, j'entends la mer. Elle dit toujours la même chose."]]}]},
	{"nom": "Le barrage de Lorn", "acte": 3, "dep": ["s", 1900, -1840, 20.0], "heure": 13.0, "meteo": "clair", "resume": "Toute l'électricité de la baie dort derrière ce mur.", "etapes": [
		{"t": "va", "l": ["m", "barrage", 0, 0, -40, 40], "r": 12.0, "txt": "Descends au pied du barrage", "dit": [["iris", "Cent mètres de mur. Et une baleine dessus. Oui, avec une corde. Non, je n'ai pas le vertige."]]},
		{"t": "relais", "q": "barrage", "txt": "Éteins le mât d'Argos", "dit": [["milo", "Si vous touchez au barrage, ils vont m'envoyer quelqu'un. Quelqu'un de vrai, je veux dire."]]},
		{"t": "trouve", "txt": "Ouvre les deux vannes", "pts": [["m", "barrage", 0, -5.9, -76, 16], ["m", "barrage", 0, 5.9, -76, 16]], "r": 5.0, "apres": "eau", "dit": [["iris", "Les vannes sont tout en bas. Frôle les volants et remonte vite."]]},
		{"t": "vite", "l": ["m", "barrage", 0, 0, 24, 0], "r": 12.0, "s": 11.0, "txt": "Remonte le mur !", "dit": [["iris", "Ça vient. Ça vient ! Remonte !"]]},
		{"t": "parle", "dit": [["iris", "Écoute ça. C'est la première fois que la baie respire depuis onze ans."], ["basile", "La mer a changé de couleur. Qu'est-ce que vous avez encore fait ?"]]}]},
	{"nom": "Opérateur 7", "acte": 3, "dep": ["s", -1840, -960, 20.0], "heure": 23.2, "meteo": "clair", "resume": "Il veut parler. Sans témoins.", "etapes": [
		{"t": "va", "l": ["m", "tour_controle", 0, 0, 31, 9], "r": 6.0, "txt": "Rejoins le rendez-vous", "dit": [["milo", "Canal privé. Personne n'écoute celui-là. Venez à la tour. Sans arme, si possible."]]},
		{"t": "suis", "argos": true, "ch": [["m", "tour_controle", 0, 12, 20, 12], ["m", "hangar", 3, 0, 16, 24], ["m", "hangar", 0, 0, 14, 28], ["s", -2300, -1000, 10.0], ["s", -2100, -960, 8.0], ["s", -1850, -950, 8.0], ["m", "avion1", 1, 0, 16, 0]], "v": 12.0, "txt": "Suis la lampe de Milo", "dit": [["milo", "Suivez ma lampe. Je m'appelle Milo. J'ai vingt-six ans. Je surveille une ville où je suis né."]]},
		{"t": "reste", "l": ["m", "avion1", 1, 0, 14, 0], "r": 18.0, "s": 11.0, "txt": "Écoute Milo", "dit": [["milo", "J'avais quinze ans. On m'a porté jusqu'au bus. J'ai cru que je rêvais, parce que tout le monde se taisait."], ["milo", "Val-Noir n'est pas une centrale. C'est une oreille. La plus grande du monde."], ["milo", "Je vais ouvrir une porte. Je dirai que c'était une erreur de procédure."]]},
		{"t": "fuis", "l": ["s", -1560, -640, 30.0], "r": 14.0, "n": 2, "txt": "Disparais", "dit": [["milo", "Patrouille ! Partez ! Je n'ai rien vu !"]]}]},
	{"nom": "Val-Noir", "acte": 3, "dep": ["g", "centrale", -12, 6, 110], "heure": 19.3, "meteo": "orage", "resume": "Ce n'est pas une centrale.", "etapes": [
		{"t": "va", "l": ["g", "centrale", -12, 3, 14], "r": 5.0, "txt": "Entre par la porte de Milo", "dit": [["milo", "La porte sud est ouverte. Vous avez vingt minutes. Bonne journée. Enfin… bonne chance."]]},
		{"t": "va", "l": ["g", "centrale", 0, 12, 0], "r": 7.0, "txt": "Traverse la salle des machines", "dit": [["iris", "Ces turbines n'ont jamais tourné. Regarde l'axe : il est peint."]]},
		{"t": "radio", "l": ["g", "centrale", -90, 11.6, 0], "r": 5.0, "txt": "Trouve la salle de contrôle", "dit": [["iris", "Je suis tout près. J'entends tes hélices à travers le mur."]]},
		{"t": "photo", "l": ["g", "centrale", -101, 11.5, 0], "de": ["g", "centrale", -90, 11.6, 0], "d": 14.0, "txt": "Lis les cadrans", "dit": [["iris", "Pas des mégawatts. Des hertz. Cinquante-deux virgule zéro, encore et encore."]]},
		{"t": "va", "l": ["g", "centrale", 40, -4.6, 14], "r": 5.0, "txt": "Descends dans la galerie", "dit": [["iris", "Je suis en bas. Dans la chambre sourde. C'est l'endroit le plus silencieux du monde. On y devient fou en une heure."], ["iris", "Moi, j'y suis depuis onze mois. J'ai fredonné."]]},
		{"t": "vite", "l": ["g", "centrale", 150, 84, 14], "r": 14.0, "s": 34.0, "txt": "Ouvre la voie jusqu'à la tour", "dit": [["iris", "La porte est ouverte ! Je sors ! Passe devant, je te suis à l'oreille !"]]},
		{"t": "relais", "q": "valnoir", "txt": "Éteins le mât de Val-Noir", "dit": [["iris", "De l'air. De l'air et du bruit. Éteins-moi ce mât."]]}]},
	{"nom": "Cinquante-deux hertz", "acte": 3, "dep": ["s", 900, -2400, 20.0], "heure": 22.4, "meteo": "clair", "resume": "Une voix que personne d'autre n'entend.", "etapes": [
		{"t": "relais", "q": "observatoire", "txt": "Éteins le mât d'Argos", "dit": [["iris", "L'observatoire. Leur première oreille était ici. Pointée vers le bas, pas vers le ciel."]]},
		{"t": "va", "l": ["m", "oreille", 0, 6.2, 38.6, 10.9], "r": 5.0, "txt": "Touche le foyer de l'antenne", "dit": [["iris", "Va au foyer de la parabole. Là où tout se rejoint."]]},
		{"t": "reste", "l": ["m", "oreille", 0, 6.2, 39, 11], "r": 16.0, "s": 14.0, "txt": "Écoute", "son": "baleine0", "dit": [["baleine", "…"], ["iris", "C'est elle. Une baleine. Elle chante à cinquante-deux hertz."], ["iris", "Aucune autre baleine ne chante aussi haut. Aucune ne l'entend. Elle appelle depuis trente ans."], ["iris", "Et la seule baie au monde où sa voix résonne, c'est la nôtre."]]},
		{"t": "parle", "dit": [["milo", "Alors ils ont vidé la ville. Pour qu'elle fasse moins de bruit."], ["iris", "Pour l'écouter. Ils l'ont écoutée onze ans. Et personne n'a pensé à lui répondre."]]}]},
	{"nom": "La nuit où l'on a retiré la ville", "acte": 3, "dep": ["s", 560, 520, 14.0], "heure": 0.2, "meteo": "clair", "resume": "Les bandes d'Iris, mises bout à bout.", "etapes": [
		{"t": "suis", "rue": [[6, 13], [6, 11], [4, 11], [4, 8], [3, 8], [3, 5], [5, 5], [5, 3], [7, 3]], "h": 9.0, "v": 16.0, "txt": "Revis la nuit du départ", "dit": [["habitant", "On ne prend que les manteaux. On revient demain."], ["habitant", "Ferme bien. Non, laisse ouvert. Pour le chat."], ["habitant", "Pourquoi personne ne parle ?"], ["habitant", "Parce qu'on nous l'a demandé gentiment."]]},
		{"t": "trouve", "txt": "Recueille leurs derniers mots", "pts": [["s", -330, -640, 12.0], ["s", -420, -800, 18.0], ["m", "panneau_auto", 3, 0, 14, 0]], "r": 8.0, "voix": ["Regarde les lampadaires. Ils s'éteignent un par un derrière nous.", "Un jour, quelqu'un les rallumera. Tu verras.", "Et il faudra faire un bruit terrible."], "dit": [["iris", "Je les suivais avec mon micro. Je pleurais, on l'entend sur la bande. Ne te moque pas."]]},
		{"t": "parle", "dit": [["iris", "On a les voix. On a la lumière. Il nous manque le courage."], ["odette", "J'en ai plein. J'ai soixante-dix-huit ans, je ne sais plus quoi en faire."]]}]},

	# ================================================================ ACTE IV
	{"nom": "Trois baleines", "acte": 4, "dep": ["s", 60, 900, 20.0], "heure": 17.0, "meteo": "clair", "resume": "Les peintures d'Iris étaient une carte.", "etapes": [
		{"t": "baleines", "n": 3, "txt": "Retrouve et photographie les baleines peintes", "dit": [["iris", "Je ne peignais pas pour faire joli. Chaque baleine regarde dans une direction."], ["iris", "Trouves-en trois. Où elles regardent toutes, c'est là qu'elle remonte respirer."]]},
		{"t": "va", "l": ["m", "phare", 0, 0, 50, 0], "r": 14.0, "txt": "Rejoins Basile au phare", "dit": [["iris", "Au large du phare. Évidemment. Basile avait raison, pour la soupe."]]},
		{"t": "parle", "dit": [["basile", "JE LE SAVAIS."], ["basile", "Pardon. Je le savais."]]}]},
	{"nom": "Argos se réveille", "acte": 4, "dep": ["s", 2440, -640, 24.0], "heure": 21.0, "meteo": "orage", "resume": "Ils ont trouvé la voix d'Odette.", "etapes": [
		{"t": "va", "l": ["m", "caravane_odette", 0, 0, 12, 8], "r": 14.0, "txt": "Rejoins la caravane", "dit": [["odette", "Mon petit, il y a des lumières rouges au-dessus de la carrière. Beaucoup."], ["odette", "Je ne coupe pas l'antenne. Je préviens, c'est tout."]]},
		{"t": "abats", "n": 5, "l": ["s", 2430, -730, 26.0], "txt": "Protège la caravane", "dit": [["iris", "Première vague ! Ne les laisse pas approcher !"]]},
		{"t": "borne", "id": "carriere", "txt": "Recharge vite", "dit": [["odette", "J'ai mis la valse. Si je dois partir, autant que ce soit en mesure."]]},
		{"t": "abats", "n": 7, "l": ["s", 2430, -730, 30.0], "txt": "Tiens bon", "dit": [["milo", "Deuxième vague. J'en ai détourné la moitié. Erreur de procédure."]]},
		{"t": "parle", "dit": [["odette", "Ils sont tombés ? Tous ? Bien. Il est vingt et une heures douze, et vous êtes toujours sur Radio Sainte-Aube."]]}]},
	{"nom": "La dernière oreille", "acte": 4, "dep": ["g", "centrale", 100, 40, 180], "heure": 23.0, "meteo": "couvert", "resume": "Retourner Val-Noir : que l'oreille devienne une bouche.", "etapes": [
		{"t": "abats", "n": 4, "l": ["g", "centrale", 60, 60, 60], "txt": "Dégage le ciel de Val-Noir", "dit": [["iris", "On ne détruit rien. On branche l'oreille à l'envers, et elle parlera."], ["milo", "Quatre chasseurs au-dessus de vous. Ce sont les derniers à m'obéir. Ils ne m'obéissent plus."]]},
		{"t": "va", "l": ["g", "centrale", 0, 14, -92], "r": 9.0, "txt": "Entre au pied de la grande cheminée", "dit": [["iris", "La cheminée est un tube de résonance. Cent dix-huit mètres. Remonte-la, le câble accroché à toi."]]},
		{"t": "vite", "l": ["g", "centrale", 0, 122, -100], "r": 9.0, "s": 18.0, "txt": "Remonte la cheminée", "dit": [["iris", "Tout droit. Sans respirer."]]},
		{"t": "figure", "l": ["g", "centrale", 0, 128, -100], "r": 90.0, "cle": "looping", "n": 3, "txt": "Accorde l'antenne : 3 loopings", "dit": [["iris", "Quarante-neuf hertz. Cinquante. Encore. Tourne encore !"]]},
		{"t": "parle", "dit": [["iris", "Cinquante-deux. On y est."], ["milo", "J'ai coupé les serveurs d'Argos. J'ai démissionné. J'ai peur. C'est formidable."]]}]},
	{"nom": "Le large", "acte": 4, "dep": ["m", "phare", 0, 0, 52, -20], "heure": 5.2, "meteo": "clair", "resume": "Elle remonte respirer à l'aube.", "libre": true, "etapes": [
		{"t": "va", "l": ["o", -1980, 14, 1560], "r": 20.0, "txt": "Vole vers le large", "dit": [["basile", "Cap sud-ouest. Garde le phare dans le dos. Je tiens la lampe."], ["iris", "Ta batterie tiendra. Tout Val-Noir te la donne."]]},
		{"t": "va", "l": ["o", -2300, 8, 1950], "r": 24.0, "txt": "Encore un peu", "son": "baleine1", "dit": [["odette", "Mesdames et messieurs, ici Radio Sainte-Aube. Cette nuit, taisez-vous un peu. Écoutez."]]},
		{"t": "baleine", "l": ["o", -2520, 0, 2240], "r": 60.0, "s": 30.0, "txt": "Accompagne-la", "dit": [["baleine", "…"], ["iris", "Elle est là. Elle est là. Regarde-la."], ["basile", "Ah. Elle est plus grande que la soupe ne le laissait croire."], ["milo", "Je n'ai pas de procédure pour ça."]]},
		{"t": "choix", "txt": "Que doit dire la baie ?", "dit": [["iris", "L'antenne est prête. On n'aura qu'une seule phrase. C'est toi qui la choisis."]]},
		{"t": "fin", "txt": "", "dit": []}]},
]

const FINS := {
	"ville": {"nom": "Rendre la ville", "mot": "Diffuser les voix. Que tout le monde rentre.", "dit": [
		["habitant", "On ne prend que les manteaux. On revient demain."], ["iris", "Demain a mis onze ans. Mais regarde l'autoroute."], ["odette", "Des phares ! Des phares, par dizaines ! Dans l'autre sens !"],
		["milo", "Maman ? Oui. Oui, je suis à la maison."], ["basile", "Elle s'éloigne. Elle reviendra. Elles reviennent toujours là où on leur a parlé."],
		["iris", "La baie va être bruyante, maintenant. J'ai hâte. J'ai tout mon matériel."]]},
	"silence": {"nom": "Garder le silence", "mot": "Lui laisser la baie. Qu'elle chante en paix.", "dit": [
		["iris", "Éteins tout. Non. Laisse les lampes. Coupe juste le reste."], ["baleine", "…"], ["basile", "Elle reste. Regardez-la. Elle fait le tour de la baie, comme si c'était à elle."],
		["odette", "Alors je parlerai tout bas. J'ai toujours eu une jolie voix, tout bas."], ["milo", "Je garderai la barrière. Pour de bon, cette fois. De l'autre côté."],
		["iris", "Il y a des villes pour les gens. Celle-ci sera pour elle. Et pour nous quatre. Et pour toi, quand tu passes."]]},
	"choeur": {"nom": "Le chœur", "mot": "Accorder toutes les voix à 52 hertz, et lui répondre.", "dit": [
		["iris", "Toutes les voix que tu as ramassées. Je les descends d'une octave, puis d'une autre. Cinquante-deux."], ["habitant", "On est là."], ["habitant", "On est là. On t'entend."], ["baleine", "…"],
		["iris", "Elle s'est arrêtée de chanter. Elle écoute."], ["iris", "Trente ans qu'elle appelle. Et c'est une ville entière qui répond."],
		["odette", "Elle répond aussi, mon petit. Écoutez. Elle a pris l'air de ma valse."], ["milo", "Les gens reviennent. À pied. Sans un bruit. Pas parce qu'on le leur a demandé."]]},
}

const RADIO := [
	"Radio Sainte-Aube, il fait un temps à ne rien faire. Faites-le bien.",
	"Aujourd'hui, recette : la soupe de rien. Prenez de l'eau. Pensez à quelqu'un. Servez chaud.",
	"Un auditeur me demande s'il est seul. Réponse : non, puisqu'il me demande.",
	"Circulation fluide sur l'autoroute. Depuis onze ans.",
	"Objets trouvés : un parapluie, une ville, un peu de courage. S'adresser à la caravane.",
	"Météo marine : la mer est là. Elle a dit qu'elle restait.",
	"On me signale un drone qui fait des pirouettes. Continuez. C'est noté dix sur dix.",
	"Mon mari disait : le silence, c'est de la musique qui a peur. Il disait beaucoup de bêtises. Pas celle-là.",
	"Horoscope. Bélier : patience. Taureau : patience. Tous les autres : volez.",
	"Il reste onze bougies, deux boîtes de pêches et une chanson. On tient.",
	"Pour ceux qui dorment : bonne nuit. Pour ceux qui volent : regardez en bas de temps en temps, on vous fait signe.",
	"La valse que vous entendez a été enregistrée un soir de pluie. On entend une chaise tomber à la fin. C'est moi.",
]

static func lieu(l: Array) -> Vector3:
	match l[0]:
		"m": return Baie.dans(l[1], l[2], l[3], l[4], l[5])
		"g": return Baie.grand(l[1], l[2], l[3], l[4])
		"s": return Baie.sol(l[1], l[2], l[3])
	return Vector3(l[1], l[2], l[3])

static func nb() -> int:
	return L.size()
