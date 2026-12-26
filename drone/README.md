# Angle Mort

Jeu Android de pilotage de drone en exploration urbaine, rapide, en français, hors ligne.
Projet Godot 4.8 autonome (`fr.baptisterou.anglemort`), rendu GL Compatibility, physique Jolt à 120 Hz.

## Le code

| Fichier | Rôle |
|---|---|
| `scripts/principal.gd` | États du jeu, tactile, caméra, chargement des cartes |
| `scripts/drone.gd` | Vol, turbo, glisse, figures lancées, chocs, déblocage |
| `scripts/figures.gd` | Détection des figures, combo, flow, comptage |
| `scripts/partie.gd` | Session, course (portes, fantôme, +2 s par porte manquée), traque, évasion |
| `scripts/donnees.gd` | Cartes, courses, temps en or, passages, objectifs |
| `scripts/ecrans.gd`, `viseur.gd` | Menus, bilan, carnet de figures ; affichage en vol |
| `scripts/carnet.gd` | Sauvegarde locale |

## Refaire les cartes

Les cartes sont écrites en Python (`tools/batir/`), la lumière est calculée par `lumiere.cpp`
(Embree : `apt install libembree-dev`). Les matières et les fichiers `carte.res` ne sont **pas** dans git.

```sh
python3 tools/gen_matieres.py && python3 tools/gen_decoupes.py
g++ -std=c++17 -O3 -march=native -o /tmp/lumiere tools/batir/lumiere.cpp -lembree4 -pthread
(cd tools/batir && python3 construire.py sanatorium 0.7)      # puis centrale, mirage
python3 tools/ecrire_imports.py
godot --headless --import
godot --headless -s tools/assembler.gd -- sanatorium
godot --headless -s tools/chemins.gd -- sanatorium                 # recalcule ses 3 parcours
```

Après un changement de carte, tout refaire dans cet ordre.

## Vérifier

```sh
# parcours complet au doigt, du titre au bilan (0 faute attendue)
godot --headless --fixed-fps 60 -s tools/doigts.gd -- --essai
# robot : carte, genre (0 session, 1 course, 2 traque), course, durée, dossier de captures
godot --headless --fixed-fps 60 -s tools/essai.gd -- --essai centrale 1 0 95 /tmp/v calme
```

Le robot doit finir les 9 courses. Options : `calme` (sans figures), `trace`, `lent`
(nécessaire pour « Le souffle de la chaudière », où il se coince à pleine vitesse).

## APK

```sh
GODOT=/chemin/godot tools/build_apk.sh 1 0.1.0     # code, nom de version → build/angle-mort.apk
```
