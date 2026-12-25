# Marée Haute

La mer est partie. Bernard, un bernard-l'ermite qui vit dans une bouilloire, grimpe avec son ancre pour demander à la Lune de la rendre.

Jeu d'escalade 3D pour Android, gratuit, fait avec [Godot 4.8](https://godotengine.org). On tire en arrière n'importe où sur l'écran, la trajectoire s'affiche, on lâche : Bernard bondit et l'ancre s'accroche toute seule. Une relance est possible en l'air, et des lanternes gardent la progression. Le bas pardonne tout, le haut demande de viser juste. Portrait ou paysage.

Le mode d'origine (ancre à la main, sans filet) reste accessible dans la pause.

Tous les modèles, sons et musiques sont créés par le code. Police : Fredoka (licence OFL, `assets/fonts/OFL.txt`).

Les jeux précédents (« Les Cendres », « Ma Vie en Ville ») restent dans l'historique git, jusqu'au commit `0035ef9`.

Ce dépôt contient aussi [Minuit Palace](casino/README.md), un tycoon de casino en 3D, dans `casino/`.

## Code

- `scripts/physique.gd` : solveur 2D (bouilloire + ancre), 8 sous-pas à 60 images/s.
- `scripts/elan.gd` : le mode par défaut (bond visé, prises, bulles, oursins, aide à l'accroche qui diminue avec l'altitude). Hérite de `physique.gd`, qui reste le solveur du mode d'origine.
- `scripts/jouets.gd` : bulles, oursins, lanternes, perles, trajectoire affichée.
- `scripts/niveau.gd` : la montagne, pièce par pièce (polygones, matières, coquillages, zones).
- `scripts/decor.gd`, `scripts/maille.gd` : habillage 3D de chaque pièce, montagne, lointains, mer.
- `scripts/bernard.gd` : le personnage. `scripts/jeu.gd` : boucle, caméra, lumière, sauvegarde, fin.
- `scripts/interface.gd`, `scripts/textes.gd`, `scripts/son.gd`.

## Vérifier que la montagne est grimpable

Mode Élan. `tools/elan.cpp` recopie le solveur, cherche un chemin sans la relance en l'air, chiffre la réussite de chaque bond, simule des joueurs plus ou moins précis (retours à la lanterne par zone) et sème les perles :

```
godot --headless -s tools/export_elan.gd -- /tmp/ne.txt
g++ -std=c++17 -O2 -ffp-contract=off -pthread -o /tmp/elan tools/elan.cpp
/tmp/elan /tmp/ne.txt tools/route_elan.txt /tmp/perles.txt && python3 tools/perles.py /tmp/perles.txt
godot --headless -s tools/verifier_elan.gd -- tools/route_elan.txt
godot --headless --fixed-fps 60 -s tools/essai_elan.gd -- --nosave
```

Mode d'origine. Après tout changement de niveau ou de physique (les constantes sont recopiées dans `tools/explore.cpp`) :

```
godot --headless -s tools/export_niveau.gd -- /tmp/niveau.txt
g++ -O2 -ffp-contract=off -pthread -o /tmp/explore tools/explore.cpp
/tmp/explore /tmp/niveau.txt 60 /tmp/route.txt 0 0.5 113.5 6
godot --headless -s tools/verifier_route.gd -- /tmp/route.txt
```

`tools/route_temoin.txt` est une ascension complète connue.

## Essais

`godot -- --nosave --at=x,y --shots=50 --dir=/tmp` place Bernard et prend une capture ; `--route=fichier` rejoue une ascension.

## APK

`tools/build_apk.sh CODE VERSION` (pas de GitHub Actions). Sons : `python3 tools/gen_sons.py` et `python3 tools/gen_sons_elan.py`. Icônes : `tools/icone.gd` puis `tools/icone.py`.
