# Angle Mort : La Baie

Jeu de drone en monde ouvert pour PC, par **Shotz Games**. Godot 4.8, rendu Forward+ (Vulkan), physique Jolt à 120 Hz.
L'histoire, la carte et les règles sont décrites dans [CONCEPTION.md](CONCEPTION.md).

## Le code

- `scripts/partie.gd` : une partie (monde, drone, histoire, découvertes), sans aucun écran. `scripts/jeu.gd` : le jeu autour (titre, menus, qualité d'image).
- `scripts/drone.gd`, `quadri.gd` : le vol. `figures.gd` : les figures et le score.
- `scripts/histoire.gd`, `recit.gd`, `echos.gd` : les 27 missions, les voix, les baleines peintes.
- `scripts/terrains.gd` : le jeu propre à chacun des 30 terrains de vol (fil, nuée, fuyard, rase-mottes, figures, pose).
- `scripts/courses.gd`, `arene.gd`, `combat.gd`, `argos.gd` : courses, arène, armes, machines d'Argos.
- `scripts/etat.gd` : tout ce qui se sauvegarde, à part de l'affichage pour préparer le jeu à plusieurs.

## Fabriquer le monde

Rien ne vient d'une banque d'images ou de sons : tout est calculé par `tools/`. Les fichiers produits (`assets/monde`, `modules`, `grands`, `matieres`, `sons`) ne sont pas dans le dépôt.

1. `python3 tools/monde/batir.py [noms] [--vite]` bâtit les modules et cuit leur lumière dans `/tmp/pc/mod`, puis l'assembleur Godot les range dans `assets/modules`.
2. `python3 tools/monde/monde.py` sculpte le relief, pose les objets, sème les petits lieux et écrit `plan.json`, `zones.json`, `semis.json`, `hauteur.bin`, `arbres.bin`, la carte et les routes.
3. `python3 tools/monde/correze.py` prolonge la baie au nord avec Corrèze (voir plus bas), puis `python3 tools/monde/correze_bati.py [--vite]` bâtit ses maisons, et l'assembleur range les modules `cz_*`. Relancer `correze.py` après `correze_bati.py` : il inscrit les modules dans `plan.json`.
4. `godot --headless --import`.

`monde.py` garantit qu'il ne reste pas de vide : `petits_lieux()` ajoute un lieu tant qu'un point de terre plat est à plus de 205 m de tout.
Les objets désignés par l'histoire le sont par leur rang : les terrains ajoutés sont rangés après eux.

## Corrèze

Au nord de la baie, le vrai bourg de Corrèze (19800) à taille réelle, du Neupont à la côte du Bech : 6,1 km sur 4,4 km.
Le monde va donc de x = ±3072 et de z = -7488 (nord) à z = 3072 ; la mairie est en (200, -6400), l'altitude réelle est abaissée de 200 m.

- `tools/monde/correze_donnees.py` va chercher les données et les range dans `tools/monde/correze/` (versionné, à ne relancer que pour les rafraîchir) :
  emprises des bâtiments, voies, eaux et bois d'Overture Maps (issus d'OpenStreetMap, © les contributeurs d'OpenStreetMap, licence ODbL), relief des « Terrain Tiles » de Mapzen hébergées par AWS.
- Routes : `plan.py` (`LIENS`) trace les sept routes de la baie qui rejoignent, au raccord, les vraies routes de Corrèze ; `monde.py` pose une chaussée dans chaque rue des faubourgs (`RUES`) et un boulevard sur chaque limite entre deux quartiers. Les chaussées (`voies`, `cz_voies`) ne projettent pas d'ombre : avancées vers l'œil, elles s'en feraient à elles-mêmes.
- `tools/monde/correze.py` : relief, rivière creusée et son plan d'eau (`riviere.bin`), chaussées et ponts (`cz_voies`), bois et bocage, recharges (`correze.json`), puis collage au nord de la baie.
- `tools/monde/correze_bati.py` : chaque bâtiment sur sa vraie emprise, creux, percé de portes et de fenêtres, avec planchers, escalier, cloison, mobilier et toit à croupes. Un module par carré de 128 m.

Les façades ne copient pas les vraies maisons : seules l'emprise, la hauteur quand elle est connue et la place dans le bourg sont réelles.

## Vérifier

Arguments après `--` :

- `essai=robot de=0 a=27` : un pilote joue l'histoire.
- `essai=epreuve quoi=vol|batterie|argos|menus|terrains|correze|arene:rang|courses:de:a|jouer:terrain:terrain…`
- `essai=tour vues=titre,z:chateau:18:40:110:26 sortie=/tmp/v/a` : photographies (sans carte graphique : pilote Vulkan lavapipe).

## Assembler

`godot --headless --path pc --export-release Windows "build/windows/Angle Mort - La Baie.exe"` (préréglage dans `export_presets.cfg`).

## Biomes

`python3 tools/monde/biomes.py` se lance après `correze.py` (et avant l'import Godot). Il découpe la campagne en douze pays (cultures, lavandes, vignes, vergers, lande, marais...), écrit `biomes.png` (teinte du sol lue par `terrain.gdshader`), plante haies, rangs et vergers dans `arbres.bin`, ajoute un terrain de vol par pays et par hameau dans `zones.json` et les guirlandes d'éclats de `guirlandes.json`.

## Matières scannées

`python3 tools/monde/scans.py` se lance après `matieres.py` : il remplace les 32 matières peintes par code par des relevés photo de Poly Haven (licence CC0), en gardant la couleur moyenne de chacune. Il lui faut le réseau vers api.polyhaven.com et dl.polyhaven.org. La liste des relevés est dans `assets/matieres/SOURCES.txt`.

## Habitants et foyers

`python3 tools/monde/habitants.py` (après `correze.py` et `biomes.py`) écrit `assets/monde/habitants.bin` et `foyers.bin` : où l'on croise quelqu'un, et où la société reconstruit (campements, chantiers, potagers, marchés). `scripts/habitants.gd` et `scripts/foyers.gd` ne font exister que les plus proches de la caméra ; un tiers est là dès le début, le reste revient avec l'avancée de l'histoire. Aucun habitant ni aucune machine ne pilote de drone : les machines d'Argos roulent (`scripts/machine.gd`), les guides des missions sont des lueurs.

## Rendu de film

Reflets planaires de la mer : `scripts/reflets.gd` (seconde caméra symétrique, demi-définition, baie seulement, qualité Belle ou Extrême) et `shaders/mer_plan.gdshader`. Étalonnage : table de couleurs 3D calculée dans `Ciel.etalonnage()`. Grain, vignette, aberration : `shaders/pellicule.gdshader`. Réglages « Rendu film » et « Reflets sur l'eau ».
