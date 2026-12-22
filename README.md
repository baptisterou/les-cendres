# Marée Haute

La mer est partie. Bernard, un bernard-l'ermite qui vit dans une bouilloire, grimpe avec son ancre pour demander à la Lune de la rendre.

Jeu d'escalade 3D pour Android, gratuit, fait avec [Godot 4.8](https://godotengine.org). On glisse le doigt pour bouger l'ancre ; si on rate, on tombe, et la progression perdue l'est vraiment. Portrait ou paysage.

Tous les modèles, sons et musiques sont créés par le code. Police : Fredoka (licence OFL, `assets/fonts/OFL.txt`).

Les jeux précédents (« Les Cendres », « Ma Vie en Ville ») restent dans l'historique git, jusqu'au commit `0035ef9`.

Ce dépôt contient aussi [Minuit Palace](casino/README.md), un tycoon de casino en 3D, dans `casino/`.

## Code

- `scripts/physique.gd` : solveur 2D (bouilloire + ancre), 8 sous-pas à 60 images/s.
- `scripts/niveau.gd` : la montagne, pièce par pièce (polygones, matières, coquillages, zones).
- `scripts/decor.gd`, `scripts/maille.gd` : habillage 3D de chaque pièce, montagne, lointains, mer.
- `scripts/bernard.gd` : le personnage. `scripts/jeu.gd` : boucle, caméra, lumière, sauvegarde, fin.
- `scripts/interface.gd`, `scripts/textes.gd`, `scripts/son.gd`.

## Vérifier que la montagne est grimpable

Après tout changement de niveau ou de physique (les constantes sont recopiées dans `tools/explore.cpp`) :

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

`tools/build_apk.sh CODE VERSION` (pas de GitHub Actions). Sons : `python3 tools/gen_sons.py`. Icônes : `tools/icone.gd` puis `tools/icone.py`.
