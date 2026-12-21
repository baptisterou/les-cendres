# Les Cendres

Il neige de la cendre depuis quarante ans. Le jour, tu reconstruis une colonie autour du dernier feu.
La nuit, les Calcinés marchent vers lui par trois couloirs, et tu le défends.

Jeu Android 2D, gratuit, fait avec [Godot 4.8](https://godotengine.org). Tous les visuels sont dessinés par le code.

## Installer sur ton téléphone

1. Ouvre la page [Releases](../../releases/latest) depuis ton téléphone.
2. Télécharge `les-cendres.apk` et ouvre-le (autorise l'installation depuis le navigateur si Android le demande).

L APK est construit localement avec `tools/build_apk.sh` puis déposé sur la page Releases (pas de GitHub Actions).

## Modes

- **Expédition** : 7 nuits pour atteindre la Station Aube, une seule vie, des reliques à chaque aube.
- **Colonie** : sauvegardée à chaque aube, elle ne meurt jamais.

## Développement

- `scripts/main.gd` enchaîne menu → jour → nuit → aube.
- `scripts/game_state.gd` (autoload `GS`) garde tout l'état, séparé de l'affichage pour le futur coop.
- `scripts/story.gd` contient tout le texte narratif (lignes de 15 mots maximum).
- Lancer directement une scène : `godot -- --day`, `-- --night`, `-- --dawn` (ajouter `--autoplay` pour un pilote automatique).
- `android/release.keystore` signe l'APK pour que les mises à jour s'installent par-dessus sans perdre la sauvegarde.
