#!/usr/bin/env python3
"""Peint les 24 matières du jeu (1024 px, raccord parfait) et les range en deux planches 4 x 6 :
assets/matieres/couleur.png (couleur) et relief.png (normale x, y et hauteur).
Usage : python3 tools/gen_matieres.py"""
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import cKDTree

N = 1024
SORTIE = Path(__file__).resolve().parent.parent / "assets/matieres"
Y, X = np.mgrid[0:N, 0:N].astype(np.float32) / N


def bruit(graine, beta=1.0, bas=1, haut=512, ax=1.0, ay=1.0):
    """Bruit spectral raccordable, moyenne 0, écart-type 1. ax/ay étirent le grain."""
    r = np.random.default_rng(graine)
    f = np.fft.rfft2(r.standard_normal((N, N)).astype(np.float32))
    fy = np.fft.fftfreq(N, 1 / N)[:, None] * ay
    fx = np.fft.rfftfreq(N, 1 / N)[None, :] * ax
    d = np.sqrt(fx * fx + fy * fy)
    g = np.where((d >= bas) & (d <= haut), 1 / np.maximum(d, 1) ** beta, 0)
    v = np.fft.irfft2(f * g, s=(N, N)).astype(np.float32)
    return (v - v.mean()) / (v.std() + 1e-9)


def deforme(img, dx, dy):
    return map_coordinates(img, [(Y + dy) * N, (X + dx) * N], order=1, mode="grid-wrap")


def cellules(nb, graine, dx=0, dy=0, k=2, pts=None):
    if pts is None:
        pts = np.random.default_rng(graine).random((nb, 2))
    q = np.stack([((X + dx) % 1).ravel(), ((Y + dy) % 1).ravel()], 1)
    d, i = cKDTree(pts, boxsize=1).query(q, k=k)
    return d.reshape(N, N, k).astype(np.float32), i.reshape(N, N, k), pts


def seuil(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def flou(v, s):
    return gaussian_filter(v, s, mode="wrap")


def fissures(nb, graine, larg=0.0016, force=0.02, part=1.0):
    a, b = bruit(graine + 50, 1.6, 2, 90) * force, bruit(graine + 51, 1.6, 2, 90) * force
    d, _, _ = cellules(nb, graine, a, b)
    bord = d[..., 1] - d[..., 0]
    masque = seuil(bruit(graine + 52, 1.8, 1, 8), 1.2 - 2.4 * part, 1.6 - 2.4 * part)
    return (1 - seuil(bord, larg * 0.3, larg * 1.6)) * masque


def coulures(graine, densite=60, long=0.5):
    """Traînées verticales d'humidité, qui descendent (v vers le bas de l'image)."""
    r = np.random.default_rng(graine)
    s = np.zeros((N, N), np.float32)
    for _ in range(densite):
        x0, y0, l, w = r.integers(N), r.integers(N), int(N * long * r.uniform(.2, 1)), r.uniform(1.5, 14)
        xs = np.arange(-int(w * 3), int(w * 3) + 1)
        t = np.linspace(0, 1, l)[:, None]
        derive = np.cumsum(r.normal(0, .12, l))[:, None]
        p = np.exp(-((xs[None] - derive) / (w * (1 - .45 * t))) ** 2) * (1 - t) ** 1.3 * seuil(t, 0, .03)
        s[np.ix_((y0 + np.arange(l)) % N, (x0 + xs) % N)] += p * r.uniform(.2, 1)
    return np.clip(s, 0, 1.4)


def teinte(*c):
    return np.array(c, np.float32) / 255


def melange(a, b, m):
    return a + (b - a) * m[..., None]


def plat(c):
    return np.broadcast_to(teinte(*c), (N, N, 3)).copy()


def grain(c, *ajouts):
    v = np.ones((N, N), np.float32)
    for b, f in ajouts:
        v += b * f
    return c * v[..., None]


# Chaque matière rend (couleur 0..1, hauteur, force du relief)

def beton_banche():
    h = bruit(1, 1.5) * .12 + bruit(2, .7, 40) * .10
    joint = np.minimum(np.abs(((Y * 4) % 1) - .5), 1) * 0
    planche = np.floor(Y * 16).astype(int) % 16
    ton = np.random.default_rng(3).normal(0, 1, 16)[planche]
    bord = np.abs((Y * 16) % 1 - .5) * 2
    ligne = seuil(bord, .93, 1)
    fil = bruit(4, 1.0, 4, 300, ax=.12, ay=1)
    d, _, _ = cellules(260, 5)
    bulles = 1 - seuil(d[..., 0], .0015, .0045)
    trou = np.zeros((N, N), np.float32)
    for cx in (.25, .75):
        for cy in (.28125, .78125):
            q = np.hypot(X - cx, Y - cy)
            trou = np.maximum(trou, 1 - seuil(q, .008, .011))
    co = coulures(6, 70, .7)
    c = grain(plat((142, 139, 131)), (bruit(7, 1.7, 1, 60), .07), (ton, .035), (fil, .03), (bruit(8, .3, 80), .035))
    c = melange(c, plat((74, 69, 60)), np.clip(co * .55 + ligne * .3, 0, 1))
    c = melange(c, plat((186, 182, 172)), seuil(bruit(9, 1.6, 3, 80), 1.1, 2.2) * .5)
    c = melange(c, plat((38, 35, 32)), np.clip(trou * .9 + bulles * .5 + fissures(9, 10, part=.4) * .8, 0, 1))
    return c, h + ton * .1 + fil * .08 - ligne * .35 - trou * 3 - bulles * .8 + joint, 1.0


def beton_sol():
    f = fissures(14, 20, .0022, .03, .7)
    h = bruit(21, 1.4) * .15 + bruit(22, .4, 60) * .12
    tache = seuil(bruit(23, 1.6, 3, 80), .5, 2.2)
    d, i, _ = cellules(900, 24)
    gravier = (1 - seuil(d[..., 0], .001, .006)) * (np.random.default_rng(1).random(900) > .55)[i[..., 0]]
    c = grain(plat((122, 117, 108)), (bruit(25, 1.6, 1, 90), .10), (bruit(26, .2, 90), .06))
    c = melange(c, plat((66, 60, 52)), tache * .6)
    c = melange(c, plat((168, 160, 146)), gravier * .5 + seuil(bruit(27, 1.3, 5, 200), 1.3, 2.4) * .4)
    c = melange(c, plat((28, 25, 23)), f * .9)
    return c, h - f * 2 + gravier * .9, 1.0


def platre_nu():
    f = fissures(26, 30, .0018, .035, .75)
    b = bruit(31, 1.6, 2, 200)
    ecl = seuil(b, .75, .95)
    co = coulures(32, 60, .6)
    c = grain(plat((183, 172, 152)), (bruit(33, 1.8, 1, 50), .08), (bruit(34, .5, 60), .035))
    c = melange(c, plat((140, 118, 92)), ecl * .75)
    c = melange(c, plat((104, 84, 58)), np.clip(co * .55, 0, 1))
    c = melange(c, plat((52, 44, 36)), f * .8)
    return c, bruit(35, 1.2, 4) * .16 - ecl * .9 - f * 1.6, 1.0


def peinture():
    a, b = bruit(40, 1.4, 3, 120) * .012, bruit(41, 1.4, 3, 120) * .012
    d, i, _ = cellules(1500, 42, a, b)
    bord = 1 - seuil(d[..., 1] - d[..., 0], .0007, .0032)
    zone = seuil(bruit(43, 1.5, 3, 24), .1, 1.6)
    craq = bord * zone
    leve = (np.random.default_rng(2).random(1500)[i[..., 0]] > .5) * zone
    co = coulures(44, 80, .8)
    c = grain(plat((226, 224, 217)), (bruit(45, 1.9, 1, 20), .035), (bruit(46, .4, 80), .012), (leve - .5, .03))
    c = melange(c, plat((150, 126, 90)), np.clip(co * .42, 0, 1))
    c = melange(c, plat((112, 100, 82)), craq * .75)
    # la peinture lève : le bord des écailles accroche la lumière
    q = d[..., 0] / np.maximum(d[..., 1], 1e-4)
    return c, bruit(47, .8, 20) * .05 + leve * q * 1.6 - craq * 1.2, 1.0


def briques(nx=8, ny=24, graine=50, c1=(134, 82, 64), c2=(92, 60, 52), joint=(142, 132, 116), usure=1.0):
    dx, dy = bruit(graine, 1.2, 8, 200) * .0010, bruit(graine + 1, 1.2, 8, 200) * .0010
    yy = ((Y + dy) % 1) * ny
    r = np.floor(yy).astype(int) % ny
    xx = ((X + dx) % 1) * nx + (r % 2) * .5
    q = np.floor(xx).astype(int) % nx
    u, v = xx % 1, yy % 1
    ex, ey = np.minimum(u, 1 - u) / nx, np.minimum(v, 1 - v) / ny
    e = np.minimum(ex, ey)
    corps = seuil(e, .0022, .0052)
    al = np.random.default_rng(graine + 2)
    t, h0 = al.random((ny, nx))[r, q], al.random((ny, nx))[r, q]
    eclat = seuil(bruit(graine + 3, 1.3, 6, 300) + h0 * 1.2, 1.9, 2.3) * usure
    c = melange(plat(c1), plat(c2), t)
    c = grain(c, (bruit(graine + 4, 1.0, 20), .08), (al.normal(0, 1, (ny, nx))[r, q], .07))
    c = melange(c, plat((186, 122, 92)), eclat * .5)
    j = grain(plat(joint), (bruit(graine + 5, .7, 20), .09))
    c = melange(j, c, corps)
    suie = seuil(bruit(graine + 6, 2, 1, 30), .3, 2) * .5
    c = melange(c, plat((50, 44, 40)), suie)
    sel = seuil(bruit(graine + 7, 1.8, 2, 80), 1.3, 2.3) * .4
    c = melange(c, plat((196, 188, 176)), sel)
    return c, corps * (1.5 + h0 * .5 - eclat * .9) + bruit(graine + 8, .8, 20) * .15, 1.2


def carrelage(nx=16, ny=16, graine=60, damier=False):
    u, v = X * nx, Y * ny
    q, r = np.floor(u).astype(int), np.floor(v).astype(int)
    e = np.minimum(np.minimum(u % 1, 1 - u % 1), np.minimum(v % 1, 1 - v % 1))
    al = np.random.default_rng(graine)
    casse = (al.random((ny, nx)) < .12)[r, q]
    f = fissures(120, graine + 9, .0012, .02, 1) * casse
    parti = (al.random((ny, nx)) < (.03 if not damier else .05))[r, q].astype(np.float32)
    corps = seuil(e, .02, .055) * (1 - parti)
    ton = al.normal(0, 1, (ny, nx))[r, q]
    c = plat((214, 214, 206))
    if damier:
        c = melange(plat((196, 188, 170)), plat((50, 50, 52)), ((q + r) % 2).astype(np.float32))
    c = grain(c, (ton, .03), (bruit(graine + 1, 1.8, 1, 60), .05), (bruit(graine + 2, .4, 100), .012))
    j = grain(plat((112, 104, 90)), (bruit(graine + 3, .8, 20), .12))
    c = melange(j, c, corps)
    c = melange(c, plat((112, 88, 58)), np.clip(coulures(graine + 4, 60, .5) * (.12 if damier else .4), 0, 1))
    c = melange(c, plat((88, 80, 68)), seuil(bruit(graine + 6, 1.5, 2, 200), .7, 2.4) * .5)
    c = melange(c, plat((44, 40, 36)), f * .8)
    pente = al.normal(0, .5, (ny, nx, 2))[r, q]
    return c, corps * (1 + .35 * (pente[..., 0] * (u % 1) + pente[..., 1] * (v % 1))) - f + bruit(graine + 7, 1.6, 2, 60) * .03, .8


def lino():
    d, i, _ = cellules(9000, 70, k=1)
    mou = np.random.default_rng(7).random(9000)[i[..., 0]]
    us = seuil(bruit(71, 1.4, 4, 160), .4, 2.4)
    e = np.minimum(np.abs((X * 2) % 1 - .5), np.abs((Y * 2) % 1 - .5))
    joint = seuil(e, .4965, .499)
    dec = fissures(10, 72, .003, .03, .5)
    c = grain(plat((205, 200, 188)), (mou - .5, .12), (bruit(73, 1.8, 1, 40), .06))
    c = melange(c, plat((118, 104, 84)), us * .7)
    c = melange(c, plat((60, 54, 46)), np.clip(joint * .6 + dec * .8, 0, 1))
    return c, mou * .06 - us * .3 - joint * .6 - dec * 1.4 + bruit(74, 1.4, 3, 90) * .12, .7


def parquet(ny=12, graine=80, vieux=False):
    r = np.floor(Y * ny).astype(int)
    al = np.random.default_rng(graine)
    dec = al.random(ny)[r]
    u = (X * 2 + dec) % 2
    q = np.floor(u).astype(int)
    v = (Y * ny) % 1
    e = np.minimum(np.minimum(v, 1 - v) / ny, np.minimum(u % 1, 1 - u % 1) / 2)
    corps = seuil(e, .0006, .003 if not vieux else .005)
    id_ = r * 2 + q
    t = al.normal(0, 1, ny * 2)[id_]
    dy = al.random(ny * 2)[id_]
    veine = bruit(graine + 1, 1.3, 3, 400, ax=9, ay=.55)
    veine = map_coordinates(veine, [((Y + dy) % 1) * N, X * N], order=1, mode="grid-wrap")
    anneau = np.sin((Y * ny * 5 + deforme(bruit(graine + 2, 2, 1, 20, ax=3), 0, 0) * 2.2 + t * 3)) * .5
    c = plat((140, 98, 62) if not vieux else (124, 112, 98))
    c = grain(c, (t, .13), (veine, .10), (anneau, .06), (bruit(graine + 3, 1.7, 1, 50), .07))
    c = melange(c, plat((66, 50, 36) if not vieux else (62, 56, 50)), seuil(bruit(graine + 4, 1.6, 1, 120), .4, 2) * .6)
    c = melange(c, plat((22, 17, 13)), (1 - corps) * .9)
    return c, corps * 1.1 + t * .16 + veine * .12, 1.0


def rouille():
    b = bruit(90, 1.5, 2, 400)
    p = bruit(91, .9, 12)
    c = melange(plat((92, 50, 30)), plat((158, 88, 42)), seuil(b, -1, 1.4))
    c = melange(c, plat((52, 34, 27)), seuil(bruit(92, 1.6, 2, 300), .2, 1.7) * .8)
    c = melange(c, plat((196, 122, 60)), seuil(p, 1.2, 2.6) * .5)
    c = grain(c, (bruit(93, .4, 70), .09))
    return c, b * .22 + p * .16, 1.1


def metal_peint():
    b = bruit(100, 1.35, 3, 420)
    ecl = seuil(b, 1.0, 1.12)
    halo = seuil(b, .4, 1.1)
    c = grain(plat((206, 206, 200)), (bruit(101, 1.8, 1, 40), .05), (bruit(102, .5, 60), .015))
    c = melange(c, plat((146, 98, 60)), np.clip(coulures(103, 90, .6) * .6 + halo * .35, 0, 1))
    ro, _, _ = rouille()
    c = melange(c, ro, ecl)
    return c, bruit(104, .9, 20) * .05 - ecl * (.8 - bruit(105, .8, 20) * .15), 1.0


def tole():
    o = np.sin(X * 2 * np.pi * 14)
    b = bruit(110, 1.6, 1, 300, ay=.4)
    ro = seuil(b, .1, 1.3)
    c = grain(plat((154, 156, 152)), (o, .05), (bruit(111, 1.4, 4), .06))
    r2, _, _ = rouille()
    c = melange(c, r2, ro)
    vis = np.zeros((N, N), np.float32)
    for cy in (.125, .625):
        d = np.hypot(((X * 14 - .25) % 2 - 1) / 14, Y - cy)
        vis = np.maximum(vis, 1 - seuil(d, .003, .0045))
    j = seuil(np.abs(Y - .125), .0, .003)
    c = melange(c, plat((48, 34, 26)), np.clip(vis * .7 + (1 - j) * .7, 0, 1))
    return c, o * 5 + vis * 1.2 - (1 - j) * 1 + bruit(112, 1, 10) * .1, 1.0


def feuilles_mortes():
    c = grain(plat((62, 47, 33)), (bruit(120, 1.2, 2), .2))
    h = bruit(121, 1.2, 4) * .3
    al = np.random.default_rng(122)
    pal = [(134, 86, 42), (112, 66, 34), (158, 112, 56), (86, 58, 36), (142, 72, 36), (104, 92, 48)]
    for n in range(2600):
        cx, cy, a, L = al.integers(N), al.integers(N), al.uniform(0, 6.28), al.uniform(9, 24)
        k = int(L + 2)
        gy, gx = np.mgrid[-k:k + 1, -k:k + 1]
        u, v = (gx * np.cos(a) + gy * np.sin(a)) / L, (-gx * np.sin(a) + gy * np.cos(a)) / L
        larg = .42 * np.sqrt(np.clip(1 - u * u, 0, 1)) * (1 - .35 * u) * (1 + .12 * np.sin(u * 22))
        m = (np.abs(v) < larg)
        if not m.any():
            continue
        iy, ix = np.ix_((cy + gy[:, 0]) % N, (cx + gx[0]) % N)
        ton = teinte(*pal[al.integers(6)]) * al.uniform(.6, 1.2) * (1 - .35 * (np.abs(v) < .035))[..., None]
        ton = ton * (1 + .25 * v / .42)[..., None]
        bloc = c[iy, ix]
        bloc[m] = ton[m]
        c[iy, ix] = bloc
        hb = h[iy, ix]
        hb[m] = (n / 2600 * 1.2 + .5 * np.abs(v) / .42)[m]
        h[iy, ix] = hb
    return c, h * 1.2, 1.0


def herbe_sol():
    al = np.random.default_rng(130)
    c = grain(plat((58, 56, 32)), (bruit(131, 1.4, 2), .2))
    h = bruit(132, 1.3, 3) * .3
    for n in range(9000):
        x, y, a, L = al.random() * N, al.random() * N, al.uniform(0, 6.28), al.uniform(14, 52)
        t = np.linspace(0, 1, int(L * 1.4))
        cb = al.normal(0, .5)
        px = (x + np.cos(a + cb * t) * L * t).astype(int)
        py = (y + np.sin(a + cb * t) * L * t).astype(int)
        ton = teinte(al.integers(72, 128), al.integers(88, 128), al.integers(34, 58)) * al.uniform(.5, 1.15)
        for o in (0, 1):
            c[(py + o) % N, px % N] = ton * (.6 + .6 * t)[:, None]
            h[(py + o) % N, px % N] = n / 9000 + t * .6
    return c, flou(h, .6) * 1.2, 1.0


def mousse():
    d, i, _ = cellules(5200, 140)
    al = np.random.default_rng(141).random(5200)[i[..., 0]]
    d2, _, _ = cellules(240, 142, bruit(143, 1.4, 3, 90) * .01, bruit(144, 1.4, 3, 90) * .01)
    bosse = 1 - np.clip(d2[..., 0] * 14, 0, 1)
    pt = 1 - np.clip(d[..., 0] * 75, 0, 1)
    c = melange(plat((38, 52, 20)), plat((112, 128, 46)), np.clip(pt * .6 + bosse * .45 + al * .15 - .1, 0, 1))
    c = grain(c, (bruit(145, 1.6, 1, 40), .14))
    c = melange(c, plat((96, 84, 48)), seuil(bruit(146, 1.6, 2, 60), 1, 2.4) * .6)
    return c, bosse * 3 + pt * 1.1, 1.0


def gravats():
    c = grain(plat((128, 120, 107)), (bruit(150, 1.5, 1, 200), .12), (bruit(151, .3, 60), .09))
    h = bruit(152, 1.3, 3) * .25
    for nb, g, haut in ((5200, 153, .5), (1500, 154, .9), (420, 155, 1.5)):
        d, i, _ = cellules(nb, g, bruit(g + 9, 1.4, 12, 200) * .0012, bruit(g + 19, 1.4, 12, 200) * .0012)
        al = np.random.default_rng(g)
        pres = (al.random(nb) > .72)[i[..., 0]]
        retrait = al.uniform(.12, .5, nb)[i[..., 0]] / np.sqrt(nb)  # éclats anguleux : cellules rétrécies
        bord = d[..., 1] - d[..., 0] - retrait
        m = seuil(bord, 0, .0012) * pres
        pal = np.array([(158, 149, 133), (134, 127, 116), (138, 104, 88), (170, 163, 150), (112, 106, 98)], np.float32) / 255
        ton = pal[al.integers(0, 5, nb)][i[..., 0]] * al.uniform(.8, 1.08, nb)[i[..., 0]][..., None]
        ombre = flou(m, 5) * (1 - m)
        c = c * (1 - .7 * ombre)[..., None]
        c = c * (1 - m[..., None]) + ton * m[..., None] * (1 + bruit(g + 1, .8, 20) * .07)[..., None]
        pente = al.normal(0, 60, (nb, 2))[i[..., 0]]
        h = np.maximum(h, m * (haut + pente[..., 0] * d[..., 0] * .4) + h * (1 - m))
    return c, h, 1.1


def asphalte():
    d, i, _ = cellules(14000, 160, k=1)
    al = np.random.default_rng(161).random(14000)[i[..., 0]]
    f = fissures(9, 162, .004, .04, .8) + fissures(60, 163, .002, .03, .25)
    c = grain(plat((72, 71, 70)), (al - .5, .5), (bruit(164, 1.7, 1, 40), .12))
    c = melange(c, plat((112, 106, 96)), seuil(bruit(165, 1.6, 1, 60), .4, 2) * .4)
    c = melange(c, plat((26, 24, 22)), np.clip(f, 0, 1) * .9)
    return c, al * .5 - np.clip(d[..., 0] * 90, 0, 1) * .5 - f * 2, .9


def roche():
    h = np.zeros((N, N), np.float32)
    for nb, g, k in ((14, 170, 2.4), (60, 171, 1.2), (260, 172, .5)):
        d, i, _ = cellules(nb, g, bruit(g + 9, 1.5, 2, 90) * .02, bruit(g + 19, 1.5, 2, 90) * .02)
        p = np.random.default_rng(g).normal(0, 1, (nb, 3))[i[..., 0]]
        h += k * (p[..., 2] * .5 + np.clip((d[..., 1] - d[..., 0]) * np.sqrt(nb) * 1.2, 0, 1))
    h += bruit(173, 1.2, 6) * .35
    c = grain(plat((112, 108, 101)), (h - h.mean(), .10), (bruit(174, 1.5, 1), .10), (bruit(175, .4, 60), .05))
    c = melange(c, plat((86, 94, 58)), seuil(bruit(176, 1.7, 2, 200), 1, 2.2) * .5)
    return c, h * 1.6, 1.2


def ecorce():
    r = np.abs(bruit(180, 1.5, 3, 200, ax=.8, ay=3.2))
    r2 = np.abs(bruit(181, 1.3, 8, 400, ax=.8, ay=2.6))
    h = np.minimum(r, 1.2) * 2 + np.minimum(r2, 1) * .6
    c = melange(plat((44, 34, 27)), plat((124, 104, 84)), seuil(h, .2, 2.6))
    c = grain(c, (bruit(182, .7, 30), .08))
    c = melange(c, plat((88, 104, 62)), seuil(bruit(183, 1.8, 1, 60), 1, 2.2) * .5)
    return c, h * 1.6, 1.2


def parpaing():
    return briques(5, 10, 190, (150, 148, 142), (128, 126, 120), (104, 101, 95), .5)


def terrazzo():
    c = grain(plat((186, 180, 168)), (bruit(200, 1.6, 1, 40), .04), (bruit(201, .4, 80), .02))
    pal = np.array([(110, 98, 88), (222, 214, 200), (160, 112, 86), (72, 70, 70), (196, 176, 140)], np.float32) / 255
    for nb, g in ((5200, 202), (1300, 203)):
        d, i, _ = cellules(nb, g, bruit(g + 9, 1, 20, 300) * .0008, bruit(g + 19, 1, 20, 300) * .0008)
        al = np.random.default_rng(g)
        m = seuil(al.uniform(.2, .48, nb)[i[..., 0]] / np.sqrt(nb) - d[..., 0], 0, .0009)
        c = c * (1 - m[..., None]) + pal[al.integers(0, 5, nb)][i[..., 0]] * m[..., None]
    e = np.minimum(np.abs((X * 2) % 1 - .5), np.abs((Y * 2) % 1 - .5))
    j = seuil(e, .494, .497)
    f = fissures(12, 204, .002, .03, .4)
    sale = seuil(bruit(205, 1.7, 1, 150), .3, 2)
    c = melange(c, plat((120, 108, 90)), sale * .55)
    c = melange(c, plat((66, 58, 48)), np.clip(j * .8 + f, 0, 1))
    return c, -j * .8 - f * 1.4 + bruit(206, 1.2, 10) * .03, .7


def faux_plafond():
    u, v = X * 4, Y * 4
    q, r = np.floor(u).astype(int), np.floor(v).astype(int)
    e = np.minimum(np.minimum(u % 1, 1 - u % 1), np.minimum(v % 1, 1 - v % 1))
    al = np.random.default_rng(210)
    cadre = 1 - seuil(e, .018, .026)
    d, _, _ = cellules(7000, 211, k=1)
    pts = 1 - seuil(d[..., 0], .0008, .0022)
    aur = np.zeros((N, N), np.float32)
    for _ in range(9):
        cx, cy, ry = al.random(), al.random(), al.uniform(.05, .16)
        dx, dy = (X - cx + .5) % 1 - .5, (Y - cy + .5) % 1 - .5
        dd = np.hypot(dx, dy) * (1 + .18 * bruit(212, 1.6, 2, 40)) / ry
        aur = np.maximum(aur, np.clip(1 - dd, 0, 1) * .35 + np.exp(-((dd - .95) / .05) ** 2) * .8 * (dd < 1.2))
    noir = (al.random((4, 4)) < .14)[r, q] * (1 - cadre)
    c = grain(plat((196, 192, 180)), (al.normal(0, 1, (4, 4))[r, q], .04), (bruit(213, 1.5, 2), .04))
    c = melange(c, plat((120, 116, 106)), pts * .6)
    c = melange(c, plat((140, 96, 48)), np.clip(aur, 0, 1) * .8)
    c = melange(c, plat((206, 204, 198)), cadre)
    c = melange(c, plat((16, 15, 14)), noir.astype(np.float32) * .95)
    return c, cadre * 1.2 - pts * .3 - noir * 3 + al.normal(0, .25, (4, 4))[r, q] * (u % 1), .8


def tissu():
    t = np.sin(X * 2 * np.pi * 128) * np.sin(Y * 2 * np.pi * 128)
    pli = bruit(220, 1.9, 1, 14, ay=.3)
    c = grain(plat((190, 182, 168)), (t, .06), (pli, .07), (bruit(221, .8, 20), .05))
    c = melange(c, plat((112, 90, 62)), seuil(bruit(222, 1.7, 1, 120), .5, 2) * .7)
    return c, t * .25 + pli * .8, .9


def peinture_rouillee_sol():
    """Tôle larmée des passerelles."""
    k = 24
    h = np.zeros((N, N), np.float32)
    for s in (0, 1):
        u, v = (X * k + s * .5) % 1 - .5, (Y * k + s * .5) % 1 - .5
        a = .785 if s else -.785
        p, q = u * np.cos(a) + v * np.sin(a), -u * np.sin(a) + v * np.cos(a)
        h = np.maximum(h, 1 - seuil((p / .34) ** 2 + (q / .10) ** 2, .5, 1))
    ro, hr, _ = rouille()
    m = seuil(bruit(230, 1.6, 2, 200), -.4, .9)
    c = grain(plat((104, 106, 106)), (h, .22), (bruit(231, 1, 8), .06))
    return melange(c, ro, m * .85), h * 1.6 + hr * .4, 1.0


LISTE = [beton_banche, beton_sol, platre_nu, peinture, briques, carrelage,
         lambda: carrelage(8, 8, 65, True), lino, parquet, lambda: parquet(8, 85, True), rouille, metal_peint,
         tole, feuilles_mortes, herbe_sol, mousse, gravats, asphalte,
         roche, ecorce, parpaing, terrazzo, faux_plafond, peinture_rouillee_sol]


SATURATION = {4: .85, 10: .62, 11: .7, 12: .62, 13: .7, 14: .75, 15: .62, 23: .6}


def une(i):
    c, h, k = LISTE[i]()
    h = h.astype(np.float32) * k
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * .5
    gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * .5
    n = np.stack([-gx, -gy, np.full_like(h, .55)], -1)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    # creux assombris : une occlusion fine peinte dans la couleur
    c = c * np.clip(1 + (h - flou(h, 7)) * .16, .55, 1.25)[..., None]
    gris = c.mean(-1, keepdims=True)
    c = gris + (c - gris) * SATURATION.get(i, .8)
    a, b = np.percentile(h, (1, 99))
    hn = np.clip((h - a) / (b - a + 1e-6), 0, 1)
    rel = np.stack([n[..., 0] * .5 + .5, n[..., 1] * .5 + .5, hn], -1)
    return (np.clip(c, 0, 1) * 255 + .5).astype(np.uint8), (rel * 255 + .5).astype(np.uint8)


if __name__ == "__main__":
    SORTIE.mkdir(parents=True, exist_ok=True)
    with Pool(4) as p:
        r = p.map(une, range(24), chunksize=1)
    for k, nom in enumerate(("couleur", "relief")):
        pl = np.zeros((6 * N, 4 * N, 3), np.uint8)
        for i, t in enumerate(r):
            pl[(i // 4) * N:(i // 4 + 1) * N, (i % 4) * N:(i % 4 + 1) * N] = t[k]
        Image.fromarray(pl).save(SORTIE / f"{nom}.png", compress_level=3)
    # bruit d'ensemble : usure, flaques, variations de ton
    def egal(v):  # répartition uniforme, pour que les seuils soient des proportions
        return np.argsort(np.argsort(v.ravel())).reshape(v.shape).astype(np.float32) / v.size
    b = np.stack([egal(bruit(300, 1.25, 2, 400)), egal(bruit(301, 1.6, 2, 200)), egal(bruit(302, 1.3, 2, 100))], -1)
    Image.fromarray((b[::2, ::2] * 255).astype(np.uint8)).save(SORTIE / "bruit.png")
    if len(sys.argv) > 1:
        Image.open(SORTIE / "couleur.png").resize((1200, 1800)).save(sys.argv[1])
        Image.open(SORTIE / "relief.png").resize((1200, 1800)).save(sys.argv[1].replace(".", "_r."))
