# Angle Mort : La Baie (PC) — conception

## Ce que Baptiste a demandé
Version PC, monde ouvert énorme à la GTA, histoire un peu poétique dans un monde abandonné, scénario très bien
construit que l'on peut suivre ou ignorer pour simplement voler. Des heures de jeu. « Un chef-d'œuvre en tout point »,
très beau. Garder : vraie physique, boucles libres, figures comptées, prise en main facile, interface épurée.

## Le monde
6144 × 6144 m d'un seul tenant (x est, z sud, centre 0,0). Tout est affiché en permanence (niveaux de détail),
seuls les collisions, le mobilier, l'herbe et les arbres proches se chargent autour du joueur.
La baie de Sainte-Aube : la mer au sud-ouest, les montagnes au nord-est.
Régions : la ville (centre), le port, la plage et la fête foraine, la cité des Hautes-Voiles (barres), Val-Noir (la centrale),
les Hauts-Sapins (le sanatorium), le Mirage (galerie et métro), le barrage de Lorn, l'observatoire, le phare, l'aérodrome,
le viaduc et sa voie ferrée, l'autoroute, les hameaux et les bois.

## L'histoire : « Cinquante-deux »
Il y a onze ans, la baie a été vidée en une nuit : 41 000 personnes. Version officielle : une fuite à Val-Noir.
Depuis, Argos, une société de sécurité, garde les lieux avec ses machines.
Le joueur pilote de loin, derrière la barrière. Une ancienne balise lui parle : Iris.
Vérité : Val-Noir n'est pas une centrale, c'est une oreille. Elle a capté un chant à 52 hertz, une baleine seule que
personne n'entend. La ville faisait trop de bruit pour l'écouter. Alors on a retiré la ville.
- **Iris** : preneuse de son, restée pour enregistrer les voix des absents. Drôle, vive. D'abord des enregistrements ;
  à la fin de l'acte II elle répond en direct.
- **Odette**, 78 ans : anime chaque nuit une émission de radio pour personne.
- **Basile** : dernier gardien du phare, bougon, parle par corne de brume et par radio.
- **Opérateur 7 (Milo)** : la voix polie d'Argos. Il te traque, puis il doute, puis il ouvre une porte.
- **Cinquante-Deux** : la baleine.
Prologue La barrière ; I Ce qui reste ; II Les voix ; III L'oreille ; IV Cinquante-deux ; trois fins :
rendre la ville (diffuser les voix), garder le silence (laisser la baie à la baleine), ou, si assez d'échos sont réunis,
le chœur (les voix accordées à 52 Hz lui répondent).

## À côté du scénario
Échos (voix des habitants, partout), baleines peintes à photographier, relais d'Argos à éteindre (un par région),
courses, défis de figures, œil d'Argos (niveau d'alerte de 0 à 5), stations de radio, faune, points de vue, garages.
Mode balade : ni alerte, ni casse, ni objectif ; heure et météo au choix.

## Technique
Godot 4.8, Forward+. Géométrie en Python (réutilise ../drone/tools/batir), transport du ciel calculé par ../drone/tools/batir/lumiere.cpp
(soleil et heure dynamiques par-dessus), terrain en anneaux, arbres et herbe instanciés.

## Signature
Tous les jeux sont signés du studio **Shotz Games** (demande de Baptiste) : écran d'ouverture, générique, éditeur du .exe.

## Pas de vide (demande du 27 décembre, 13 h 35)

« Vérifie qu'il n'y ait aucune zone vide sur la map et que toutes les zones soient fun en drone mais toutes variées. »

- Mesure de départ : 72 % des terres à plus de 150 m d'un endroit où jouer, mer presque vide. Après : 18 %, et aucun point au-delà de 325 m.
- 30 terrains de vol nommés, chacun avec son geste : enfiler, plonger, monter en vrille, raser, rattraper, tenir sur place, danser. Leur jeu est optionnel, commence quand on y touche et rallume le lieu quand il est réussi.
- 189 petits lieux semés là où il manquait quelque chose, le plus différents possible de leurs voisins, chacun avec une ligne d'éclats.
- 23 bornes de recharge de plus, peinture « Plein vent » à 15 terrains, « Horizon » aux 30.
