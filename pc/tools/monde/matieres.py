#!/usr/bin/env python3
"""Peint les 8 matières ajoutées pour la baie et les range avec les 24 du jeu mobile (planches 4 x 8).
Usage : python3 pc/tools/monde/matieres.py  (après drone/tools/gen_matieres.py)"""
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from PIL import Image

RACINE = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(RACINE.parent / "drone/tools"))
import gen_matieres as G
from gen_matieres import N, X, Y, bruit, seuil, plat, grain, melange, cellules, coulures, fissures
Image.MAX_IMAGE_PIXELS = None


def tuiles():
    """Tuiles rondes en terre cuite, rangs décalés."""
    nx, ny = 10, 8
    y = Y * ny; r = np.floor(y); f = y - r
    x = X * nx + (r % 2) * .5
    i = np.floor(x) % nx; u = x - np.floor(x)
    dos = np.sin(u * np.pi)
    ton = np.random.default_rng(4).normal(0, 1, (ny, nx))[r.astype(int) % ny, i.astype(int)]
    ombre = seuil(f, .86, 1.0)
    c = grain(plat((168, 98, 66)), (ton, .10), (bruit(500, 1.5, 2, 90), .08), (bruit(501, .4, 60), .05))
    c = melange(c, plat((96, 92, 70)), seuil(bruit(502, 1.4, 3, 90), .5, 1.6) * .55)
    c = melange(c, plat((206, 180, 150)), seuil(bruit(503, 1.0, 20, 300), 1.6, 2.6) * .5)
    c = c * (.62 + .45 * dos)[..., None] * (1 - .55 * ombre)[..., None]
    return c, dos * 5 + f * 3.4 + ton * .5, 1.0


def zinc():
    nx = 6
    u = (X * nx) % 1
    joint = np.exp(-((u - .5) / .035) ** 2)
    co = coulures(510, 90, .8)
    feuille_ = np.random.default_rng(3).normal(0, 1, (2, nx))[(Y * 2).astype(int) % 2, (X * nx + .5).astype(int) % nx]
    c = grain(plat((128, 136, 142)), (bruit(511, 1.7, 1, 40), .08), (feuille_, .035), (bruit(512, .5, 60), .03))
    c = melange(c, plat((186, 192, 192)), np.clip(co * .4, 0, 1))
    c = melange(c, plat((84, 76, 64)), seuil(bruit(513, 1.4, 3, 90), 1.0, 2.2) * .6)
    c = c * (1 - .25 * np.exp(-((u - .43) / .04) ** 2))[..., None]
    return c, joint * 6 + bruit(514, 1.8, 1, 12) * .5, 1.0


def paves():
    nx, ny = 12, 16
    y = Y * ny; r = np.floor(y)
    x = X * nx + (r % 2) * .5
    i = np.floor(x) % nx
    u, v = x - np.floor(x) - .5 + bruit(520, 1.6, 4, 60) * .02, y - r - .5 + bruit(521, 1.6, 4, 60) * .02
    d = (np.abs(u) ** 4 + np.abs(v) ** 4) ** .25
    dome = 1 - seuil(d, .30, .47)
    ton = np.random.default_rng(6).normal(0, 1, (ny, nx))[r.astype(int) % ny, i.astype(int)]
    c = grain(plat((112, 108, 104)), (ton, .13), (bruit(522, .9, 10), .06))
    c = melange(plat((62, 60, 44)), c, dome)
    c = melange(c, plat((70, 84, 44)), (1 - dome) * seuil(bruit(523, 1.4, 3, 60), .1, 1.0))
    return c, dome * 5 + ton * .5 + bruit(524, 1.0, 20) * .2, 1.0


def pierre():
    """Pierre de taille claire, assises régulières."""
    nx, ny = 4, 6
    y = Y * ny; r = np.floor(y)
    x = X * nx + (r % 2) * .5
    i = np.floor(x) % nx
    u, v = x - np.floor(x), y - r
    j = np.minimum(np.minimum(u, 1 - u) / nx, np.minimum(v, 1 - v) / ny)
    joint = 1 - seuil(j, .0022, .0062)
    ton = np.random.default_rng(8).normal(0, 1, (ny, nx))[r.astype(int) % ny, i.astype(int)]
    co = coulures(530, 80, .8)
    c = grain(plat((196, 184, 158)), (ton, .045), (bruit(531, 1.6, 2, 90), .05), (bruit(532, .5, 40), .04))
    c = melange(c, plat((92, 84, 70)), np.clip(co * .45 + joint * .75, 0, 1))
    c = melange(c, plat((126, 116, 96)), seuil(bruit(533, 1.2, 6, 200), 1.1, 2.0) * .6)
    return c, -joint * 3 + bruit(534, 1.0, 8) * .5 + ton * .3, 1.0


def crepi():
    """Enduit clair, à teinter : façades de la ville."""
    f = fissures(18, 540, .0016, .035, .45)
    co = coulures(541, 110, .9)
    ecl = seuil(bruit(542, 1.7, 2, 180), 1.35, 1.6)
    c = grain(plat((226, 220, 208)), (bruit(543, 1.9, 1, 14), .05), (bruit(544, .35, 90), .03))
    c = melange(c, plat((150, 136, 114)), np.clip(co * .5, 0, 1))
    c = melange(c, plat((150, 128, 104)), ecl * .8)
    c = melange(c, plat((64, 56, 48)), f * .7)
    return c, bruit(545, .5, 60) * .30 - ecl * 1.4 - f * 1.4, 1.0


def sable():
    r = np.sin((Y * 22 + bruit(550, 1.8, 1, 14) * .55) * 2 * np.pi)
    c = grain(plat((198, 176, 136)), (bruit(551, 1.6, 1, 60), .06), (bruit(552, .1, 120), .06), (r, .035))
    c = melange(c, plat((236, 226, 204)), seuil(bruit(553, .3, 100), 2.2, 3.0) * .7)
    return c, r * .9 + bruit(554, .4, 60) * .35, 1.0


def bois_peint():
    ny = 9
    y = Y * ny; r = np.floor(y); f = y - r
    fil = bruit(560, 1.0, 4, 400, ax=.1)
    ton = np.random.default_rng(9).normal(0, 1, ny)[r.astype(int)]
    ecl = seuil(bruit(561, 1.3, 4, 300, ax=.35), .35, .6)
    c = grain(plat((224, 222, 214)), (ton, .03), (bruit(562, 1.6, 2, 50), .04))
    bois = grain(plat((128, 112, 94)), (fil, .12), (ton, .06))
    c = melange(c, bois, ecl)
    joint = seuil(np.abs(f - .5) * 2, .93, 1)
    c = melange(c, plat((34, 30, 26)), joint * .85)
    return c, -joint * 5 - ecl * .8 + fil * .3 + (f - .5) * 1.2, 1.0


def ardoise():
    nx, ny = 10, 14
    y = Y * ny; r = np.floor(y); f = y - r
    x = X * nx + (r % 2) * .5
    i = np.floor(x) % nx; u = x - np.floor(x)
    ton = np.random.default_rng(10).normal(0, 1, (ny, nx))[r.astype(int) % ny, i.astype(int)]
    j = np.maximum(1 - seuil(np.minimum(u, 1 - u), .01, .05), seuil(f, .93, 1))
    c = grain(plat((84, 92, 102)), (ton, .13), (bruit(570, 1.4, 3, 120), .07), (bruit(571, .5, 60), .04))
    c = melange(c, plat((104, 110, 74)), seuil(bruit(572, 1.4, 3, 80), .8, 1.9) * .55)
    c = c * (1 - .6 * j)[..., None]
    return c, f * 3 + ton * .6 - j * 1.5, 1.0


LISTE = [tuiles, zinc, paves, pierre, crepi, sable, bois_peint, ardoise]


def une(k):
    G.LISTE = LISTE
    G.SATURATION = {}
    return G.une(k)


if __name__ == "__main__":
    src, out = RACINE.parent / "drone/assets/matieres", RACINE / "assets/matieres"
    with Pool(4) as p:
        r = p.map(une, range(8), chunksize=1)
    for k, nom in enumerate(("couleur", "relief")):
        a = np.asarray(Image.open(src / f"{nom}.png").convert("RGB"))
        b = np.concatenate([np.concatenate([t[k] for t in r[:4]], 1), np.concatenate([t[k] for t in r[4:]], 1)])
        Image.fromarray(np.concatenate([a, b])).save(out / f"{nom}.png", compress_level=1)
    if len(sys.argv) > 1:
        Image.fromarray(b * 0 + np.concatenate([np.concatenate([t[0] for t in r[:4]], 1), np.concatenate([t[0] for t in r[4:]], 1)])).resize((1600, 800)).save(sys.argv[1])
