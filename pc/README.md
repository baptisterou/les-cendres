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
3. `godot --headless --import`.

`monde.py` garantit qu'il ne reste pas de vide : `petits_lieux()` ajoute un lieu tant qu'un point de terre plat est à plus de 205 m de tout.
Les objets désignés par l'histoire le sont par leur rang : les terrains ajoutés sont rangés après eux.

## Vérifier

Arguments après `--` :

- `essai=robot de=0 a=27` : un pilote joue l'histoire.
- `essai=epreuve quoi=vol|batterie|argos|menus|terrains|arene:rang|courses:de:a|jouer:terrain:terrain…`
- `essai=tour vues=titre,z:chateau:18:40:110:26 sortie=/tmp/v/a` : photographies (sans carte graphique : pilote Vulkan lavapipe).

## Assembler

`godot --headless --path pc --export-release Windows "build/windows/Angle Mort - La Baie.exe"` (préréglage dans `export_presets.cfg`).
