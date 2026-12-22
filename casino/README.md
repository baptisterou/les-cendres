# Minuit Palace

Tycoon de casino en 3D pour Android, gratuit, sans publicité, sans achat et sans argent réel. Projet Godot 4.8 indépendant de Marée Haute (paquet `fr.baptisterou.minuitpalace`).

- `scripts/donnees.gd` : objets, clients, métiers, chapitres, événements, talents, villes, aide.
- `scripts/partie.gd` : toute la simulation, sans affichage. `scripts/jeu.gd` : caméra, gestes, nuits, sauvegarde.
- `scripts/modeles.gd`, `salle.gd`, `foule.gd` : rendu 3D. `scripts/ui.gd`, `bulles.gd`, `tuto.gd` : interface et tutoriel.

## Vérifier

```
godot --headless -s tools/robot.gd -- 1 60         # joue l'histoire entière (graine, nuits)
xvfb-run -a -s "-screen 0 2000x2000x24" godot --rendering-driver opengl3 --resolution 540x1200 --fixed-fps 30 --audio-driver Dummy -s tools/essais.gd -- --neuf /tmp/captures
```

`tools/visite.gd` suit le tutoriel au doigt, `tools/essais.gd` teste les gestes et les cas rares, `tools/grande.gd` remplit une grande salle.

## Fabriquer

Sons : `python3 tools/gen_sons.py`. Images : `tools/planche.gd -- vignettes`, `tools/portraits.gd`, `tools/icones.gd`, `tools/icone.gd` puis `tools/icone.py`. APK : `tools/build_apk.sh CODE VERSION`.
