# Marée Haute

La mer est partie. Bernard, un bernard-l'ermite qui vit dans une bouilloire, grimpe avec son ancre pour demander à la Lune de la rendre.

Jeu d'escalade 3D pour Android, gratuit, sans publicité, fait avec [Godot 4.8](https://godotengine.org). On tire en arrière n'importe où sur l'écran, on lâche : Bernard bondit et l'ancre s'accroche toute seule. Une relance est possible en l'air. La trajectoire n'est pas affichée. Portrait ou paysage.

Le but est d'aller vite. Cinq niveaux au choix dès le départ (la montagne sans mer, le Grand Récif, la forêt des champignons, la ville-horloge, le volcan qui ronfle), un chrono qui part au premier bond, des médailles jusqu'au diamant, les cinq meilleurs temps de chaque niveau gardés sur le téléphone et le fantôme du record. Une lanterne rallumée sert de point de retour après une chute.

Tous les modèles, sons et musiques sont créés par le code. Police : Fredoka (licence OFL, `assets/fonts/OFL.txt`).

Les jeux précédents (« Les Cendres », « Ma Vie en Ville ») restent dans l'historique git, jusqu'au commit `0035ef9`.

Ce dépôt contient aussi [Minuit Palace](casino/README.md), un tycoon de casino en 3D, dans `casino/`.

Le premier mode (ancre à la main) reste dans l'historique, jusqu'à la version 0.7.0.

## Code

- `scripts/jeu.gd` : boucle, états (menu, jeu, pause, fin), chrono, lanternes, fantôme.
- `scripts/physique.gd`, `scripts/elan.gd` : solveur 2D à 60 images/s, puis bond, prises, bulles, oursins, aide à l'accroche.
- `scripts/niveau.gd` et `scripts/mondes/` : les niveaux, pièce par pièce, et les temps des médailles (`MONDES`).
- `scripts/carnet.gd` : sauvegarde locale (temps, médailles, partie en cours, fantômes).
- `scripts/ambiance.gd` : couleurs, lumière et matières de chaque niveau. `scripts/fond.gd`, `scripts/murs.gd` : lointains et arrière-plans.
- `scripts/decor.gd`, `scripts/habits.gd`, `scripts/habits_mondes.gd`, `scripts/maille.gd` : habillage 3D des pièces.
- `scripts/bernard.gd`, `scripts/fantome.gd`, `scripts/effets.gd`, `scripts/jouets.gd` : personnage, fantôme, effets, bulles, oursins, lanternes.
- `scripts/interface.gd`, `scripts/textes.gd`, `scripts/son.gd`.

## Vérifier qu'un niveau est faisable

À refaire après tout changement de niveau ou de physique. `tools/elan.cpp` recopie le solveur, cherche un chemin sans la relance en l'air, chiffre la réussite de chaque bond et simule des joueurs plus ou moins précis. Exemple pour le récif (monde 1) :

```
godot --headless -s tools/export_elan.gd -- /tmp/ne.txt 1
g++ -std=c++17 -O2 -ffp-contract=off -pthread -o /tmp/elan tools/elan.cpp
/tmp/elan /tmp/ne.txt tools/routes/recif.txt
godot --headless -s tools/verifier_elan.gd -- tools/routes/recif.txt 1
```

`tools/routes/` garde une ascension complète connue par niveau.

## Essais

`godot --headless --fixed-fps 60 -s tools/essai_elan.gd -- --nosave` joue avec un doigt simulé et vérifie les règles (menu, chrono, lanternes, pause, reprise, classement, médailles).

`godot -- --nosave --monde=1 --at=x,y --shots=50 --dir=/tmp` place Bernard et prend une capture. `--route=fichier` rejoue une ascension, `--menu` ouvre le menu.

## APK

`tools/build_apk.sh CODE VERSION` (pas de GitHub Actions). Sons : `python3 tools/gen_sons.py` et `python3 tools/gen_sons_elan.py`. Icônes : `tools/icone.gd` puis `tools/icone.py`.
