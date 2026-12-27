#!/usr/bin/env python3
"""Matières scannées : remplace les 32 matières peintes par code par des relevés photo de Poly Haven (licence CC0).

Usage : python3 pc/tools/monde/scans.py   (après matieres.py ; il faut le réseau vers api.polyhaven.com et dl.polyhaven.org)
Chaque matière garde sa couleur moyenne d'avant : toutes les teintes du jeu (crépis, peintures, routes) restent justes.
Écrit assets/matieres/couleur.png et relief.png (normale en rouge et vert, hauteur en bleu) et assets/matieres/SOURCES.txt.
"""
import json
import shutil
import sys
import urllib.request
from pathlib import Path
import numpy as np
from PIL import Image
Image.MAX_IMAGE_PIXELS = None

RACINE = Path(__file__).resolve().parent.parent.parent
OUT = RACINE / "assets/matieres"
CACHE = Path("/tmp/pc/scans")
N = 1024
# case de la planche : (relevé Poly Haven, taille d'une dalle du jeu en mètres)
CHOIX = [("concrete_wall_008", 4), ("concrete_floor_worn_001", 4), ("worn_plaster_wall", 3.2), ("painted_plaster_wall", 3), ("brick_wall_02", 2), ("square_tiles", 2.4),
         ("checkered_pavement_tiles", 3.2), ("old_linoleum_flooring_01", 4), ("rectangular_parquet", 2.4), ("weathered_planks", 2.6), ("rusty_metal_04", 2), ("rusty_painted_metal", 2.4),
         ("corrugated_iron_03", 2.2), ("forest_leaves_03", 1.8), ("leafy_grass", 2.4), ("rock_pitted_mossy", 2), ("gravelly_sand", 2.6), ("asphalt_04", 4),
         ("rock_face_03", 5), ("bark_brown_02", 1.6), ("concrete_block_wall_02", 2.2), ("terrazzo_tiles", 2.4), ("ceiling_interior", 2.4), ("metal_plate_02", 1.2),
         ("clay_roof_tiles_02", 2.4), ("box_profile_metal_sheet", 3.0), ("cobblestone_floor_08", 2.2), ("old_stone_wall", 3.0), ("plastered_wall_03", 5.0), ("sand_02", 3.0),
         ("distressed_painted_planks", 1.6), ("roof_slates_02", 2.6)]


def lis(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "game-asset-build"}), timeout=120).read()


def prends(nom, carte, taille):
    f = CACHE / f"{nom}_{carte}_{taille}.jpg"
    if not f.exists():
        info = CACHE / f"{nom}.json"
        if not info.exists():
            info.write_bytes(lis(f"https://api.polyhaven.com/files/{nom}"))
        d = json.loads(info.read_text())
        f.write_bytes(lis(d[carte][taille]["jpg"]["url"]))
    return Image.open(f)


def une(k, avant_c):
    nom, dalle = CHOIX[k]
    meta = CACHE / f"{nom}.info.json"
    if not meta.exists():
        meta.write_bytes(lis(f"https://api.polyhaven.com/info/{nom}"))
    large = json.loads(meta.read_text())["dimensions"][0] / 1000
    rep = max(1, round(dalle / large))                       # le relevé se répète pour garder sa vraie taille
    taille = "2k" if rep >= 2 else "1k"

    def carte(c, mode):
        im = prends(nom, c, taille).convert(mode).resize((N // rep, N // rep), Image.LANCZOS)
        a = np.asarray(im).astype(np.float32) / 255
        return np.tile(a, (rep, rep) + (1,) * (a.ndim - 2))
    c = carte("Diffuse", "RGB")
    ao = carte("AO", "L")
    nor = carte("nor_gl", "RGB")
    h = carte("Displacement", "L")
    try:                                                     # rugosité mesurée, rapportée à sa moyenne : le jeu garde sa rugosité de base par matière
        ru = np.asarray(prends(nom, "Rough", taille).convert("L").resize((RN // rep, RN // rep), Image.LANCZOS)).astype(np.float32) / 255
        ru = np.tile(ru, (rep, rep))
        RUG[k] = np.clip(ru / max(float(ru.mean()), 1e-3) * 127.5, 0, 255).astype(np.uint8)
    except Exception as e:
        print("  pas de rugosité pour", nom, e)
    c = c * (0.45 + 0.55 * ao)[..., None]                    # l'ombre des creux reste peinte dans la couleur
    c = c * (avant_c / np.maximum(c.reshape(-1, 3).mean(0), 1e-3))        # même couleur moyenne qu'avant
    lo, hi = np.percentile(h, (1, 99))
    h = np.clip((h - lo) / (hi - lo + 1e-6), 0, 1)
    nx = (nor[..., 0] - .5) * 1.25
    ny = -(nor[..., 1] - .5) * 1.25                          # la planche du jeu compte le vert vers le bas
    rel = np.stack([np.clip(nx + .5, 0, 1), np.clip(ny + .5, 0, 1), h], -1)
    return (np.clip(c, 0, 1) * 255 + .5).astype(np.uint8), (rel * 255 + .5).astype(np.uint8), f"{nom} ({large:g} m, x{rep})"


RN = 256                                                     # la rugosité tient en 256 px par matière
RUG = np.full((32, RN, RN), 127, np.uint8)


if __name__ == "__main__":
    CACHE.mkdir(parents=True, exist_ok=True)
    garde = Path("/tmp/pc/matieres_avant")
    if not garde.exists():                                   # la planche peinte par code, pour ses couleurs moyennes et pour revenir en arrière
        garde.mkdir(parents=True)
        for n in ("couleur.png", "relief.png"):
            shutil.copy2(OUT / n, garde / n)
    avant = np.asarray(Image.open(garde / "couleur.png")).astype(np.float32) / 255
    coul = np.asarray(Image.open(garde / "couleur.png")).copy()
    rel = np.asarray(Image.open(garde / "relief.png")).copy()
    notes = []
    for k in range(len(CHOIX)):
        y, x = (k // 4) * N, (k % 4) * N
        try:
            c, r, note = une(k, avant[y:y + N, x:x + N].reshape(-1, 3).mean(0))
        except Exception as e:                               # un relevé manquant : la matière peinte reste en place
            print("  manqué", CHOIX[k][0], e)
            continue
        coul[y:y + N, x:x + N] = c
        rel[y:y + N, x:x + N] = r
        notes.append(note)
        print(k, note)
    Image.fromarray(coul).save(OUT / "couleur.png", compress_level=1)
    Image.fromarray(rel).save(OUT / "relief.png", compress_level=1)
    RUG.tofile(OUT / "rugosite.bin")                        # 32 dalles de 256 x 256, un octet : 127 = la rugosité moyenne de la matière
    (OUT / "SOURCES.txt").write_text("Matières scannées : Poly Haven (polyhaven.com), licence CC0.\n" + "\n".join(notes) + "\n")
    if len(sys.argv) > 1:
        Image.fromarray(coul).resize((1024, 2048)).save(sys.argv[1], quality=88)
