#!/usr/bin/env python3
"""Peuple la baie : rues, quartiers, ports, villages, voitures abandonnées, arbres.
Usage : python3 pc/tools/monde/monde.py   (après terrain.py et batir.py)
Écrit assets/monde/plan.json (objets posés), arbres.bin, reprend hauteur.bin et masques.png sous les bâtiments,
et bâtit les modules « voies » (chaussées, trottoirs, autoroute, rail, câbles)."""
import json
import math
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates
from shapely.geometry import Polygon, box
from shapely.strtree import STRtree
import plan as P
import outils
from outils import Mat, Module, rot_y, norme

RACINE = Path(__file__).resolve().parent.parent.parent
A = RACINE / "assets/monde"
N, PAS, DEMI = P.N, P.PAS, P.DEMI
al = np.random.default_rng(52)
for f in () if "--garde" in sys.argv else ("hauteur.bin", "masques.png"):                   # le relief d'origine, avant nos terrassements
    b = Path("/tmp/pc") / ("brut_" + f)
    if not b.exists() or (A / f).stat().st_mtime > b.stat().st_mtime and not (A / "plan.json").exists():
        shutil.copy2(A / f, b)
H = np.fromfile("/tmp/pc/brut_hauteur.bin", np.float32).reshape(N, N).copy()
MK = np.asarray(Image.open("/tmp/pc/brut_masques.png")).copy()
ROUTES = {r["nom"]: r for r in json.load(open("/tmp/pc/routes.json"))}

objets = {}                                                # nom -> liste de [x, y, z, cap, échelle, r, g, b]
emprises = []                                              # polygones occupés
niveaux = []                                               # (polygone, altitude) à aplanir
INFOS = {}
CREPIS = [(.93, .80, .62), (.88, .66, .50), (.80, .86, .80), (.93, .88, .76), (.70, .80, .86), (.90, .72, .70), (.84, .78, .58), (.78, .62, .54), (.95, .92, .86), (.62, .74, .70)]


def sol(x, z):
    return float(map_coordinates(H, [[(z + DEMI) / PAS], [(x + DEMI) / PAS]], order=1, mode="nearest")[0])


def sols(q):
    q = np.asarray(q, float)
    return map_coordinates(H, [(q[:, 1] + DEMI) / PAS, (q[:, 0] + DEMI) / PAS], order=1, mode="nearest")


def infos(n):
    if n not in INFOS:
        INFOS[n] = json.load(open(f"/tmp/pc/mod/{n}/infos.json"))
    return INFOS[n]


def tourne(x, z, a):
    """Repère du module vers le monde (cap a autour de y, façade vers +z)."""
    return x * math.cos(a) + z * math.sin(a), -x * math.sin(a) + z * math.cos(a)


def emprise(n, x, z, a, marge=-.6):
    i = infos(n)
    (x0, _, z0), (x1, _, z1) = i["min"], i["max"]
    q = [(x0 - marge, z0 - marge), (x1 + marge, z0 - marge), (x1 + marge, z1 + marge), (x0 - marge, z1 + marge)]
    return Polygon([(x + u, z + v) for u, v in (tourne(*p, a) for p in q)])


def pose(n, x, z, a=0.0, y=None, e=1.0, t=None, plat=None, libre=False, marge=-.6, force=False):
    """Pose un module. plat : aplanit le terrain dessous (True, ou altitude). Renvoie False si la place est prise."""
    if not libre:
        g = emprise(n, x, z, a, marge)
        if not force and any(g.intersects(o) for o in _proches(g)):
            return False
        _ajoute(g)
    if y is None:
        y = sol(x, z) if plat is None or plat is True else plat
    if plat:
        niveaux.append((emprise(n, x, z, a, .6), y))
    if t is None:
        t = CREPIS[al.integers(len(CREPIS))]
    objets.setdefault(n, []).append([round(float(v), 3) for v in (x, y, z, a % (2 * math.pi), e, *t)])
    return True


_cases = {}


def _ajoute(g):
    x0, z0, x1, z1 = g.bounds
    for i in range(int(x0 // 60), int(x1 // 60) + 1):
        for j in range(int(z0 // 60), int(z1 // 60) + 1):
            _cases.setdefault((i, j), []).append(g)
    emprises.append(g)


def _proches(g):
    x0, z0, x1, z1 = g.bounds
    for i in range(int(x0 // 60), int(x1 // 60) + 1):
        for j in range(int(z0 // 60), int(z1 // 60) + 1):
            yield from _cases.get((i, j), ())


# ------------------------------------------------------------------ ville
def larg_rayon(i):
    return 9.0 if i == 0 else (8.0 if i in (3, 6) else 5.5)


def larg_angle(j):
    return 8.0 if j in (4, 9, 14) else 5.0


TROT = 3.0
ROUTE = 1.45                                                # hauteur de lampadaire, sans usage direct
places = {}


def ilot(i, j):
    """Coins d'un îlot (r0, r1, a0, a1) au ras des trottoirs."""
    r0, r1 = P.RAYONS[i] + larg_rayon(i), P.RAYONS[i + 1] - larg_rayon(i + 1)
    a0, a1 = P.ANGLES[j], P.ANGLES[j + 1]
    return r0, r1, a0, a1


def bord(i, j, dec):
    """Contour de l'îlot, rentré de dec mètres, dans l'ordre : bas (vers la mer), droite, haut, gauche."""
    r0, r1, a0, a1 = ilot(i, j)
    r0 += dec; r1 -= dec
    def pt(r, a, s, w):
        d = math.degrees((w + dec) / r)
        return P.polaire(r, a + s * d)
    n = 7
    w0, w1 = larg_angle(j), larg_angle(j + 1)
    ang = lambda r, t: (a0 + math.degrees((w0 + dec) / r)) * (1 - t) + (a1 - math.degrees((w1 + dec) / r)) * t
    bas = [P.polaire(r0, ang(r0, t)) for t in np.linspace(0, 1, n)]
    haut = [P.polaire(r1, ang(r1, t)) for t in np.linspace(1, 0, n)]
    dr = [P.polaire(r, ang(r, 1)) for r in np.linspace(r0, r1, 5)][1:-1]
    ga = [P.polaire(r, ang(r, 0)) for r in np.linspace(r1, r0, 5)][1:-1]
    return bas, dr, haut, ga


VILLE = ["immeuble00", "immeuble01", "immeuble02", "immeuble00", "immeuble03", "immeuble10", "immeuble02"]
MOYEN = [f"immeuble{k:02d}" for k in (3, 4, 5, 6, 7, 8, 9, 10, 11, 12)]
VIEUX = [f"immeuble{k:02d}" for k in (13, 14, 15, 4, 6, 8, 13, 15)]
LARGEURS = {f"immeuble{k:02d}": l for k, l in enumerate((20, 16, 24, 14, 18, 12, 16, 16, 20, 14, 22, 18, 24, 11, 13, 10))}


def rangee(p, q, dedans, choix, vide=.10, prof=6.4):
    """Façades alignées de p à q ; dedans : direction du cœur d'îlot."""
    p, q = np.array(p), np.array(q)
    l = np.linalg.norm(q - p)
    d = (q - p) / l
    n = -np.asarray(dedans, float)
    a = math.atan2(n[0], n[1])
    s, dernier = 0.0, None
    while True:
        k = [c for c in choix if LARGEURS[c] <= l - s + 1.5 and c != dernier]
        if not k:
            return
        c = k[al.integers(len(k))]
        w = LARGEURS[c]
        if al.random() < vide:
            s += al.uniform(9, 16)
            continue
        m = p + d * (s + w / 2) - n * prof
        pose(c, m[0], m[1], a, plat=True, marge=-1.6)
        dernier = c
        s += w


def quartier():
    speciaux = {(2, 7): "halle", (3, 4): "eglise", (1, 10): "parc", (4, 11): "cinema", (6, 6): "ecole", (5, 9): "parc", (0, 2): "parc", (6, 12): "parc"}
    for i in range(len(P.RAYONS) - 1):
        for j in range(len(P.ANGLES) - 1):
            bas, dr, haut, ga = bord(i, j, TROT)
            c = np.array(bas + haut).mean(0)
            r0, r1, a0, a1 = ilot(i, j)
            am = math.radians((a0 + a1) / 2)
            rad = np.array([math.cos(am), math.sin(am)])      # s'éloigne de la mer
            tan = np.array([-math.sin(am), math.cos(am)])
            cap = math.atan2(-rad[0], -rad[1])                # façade vers la mer
            g = speciaux.get((i, j))
            places[(i, j)] = dict(c=c, cap=cap, rad=rad, tan=tan, g=g)
            if g == "halle":
                pose("halle", *c, cap, plat=True)
                pose("fontaine", *(c - rad * 26), cap, plat=True)
                for k in (-1, 1):
                    for m in range(5):
                        arbres.append((*(c + tan * k * 32 + rad * (m - 2) * 14), "platane", al.uniform(.8, 1.1)))
                for _ in range(8):
                    q = c + tan * al.uniform(-36, 36) - rad * al.uniform(18, 34)
                    pose("banc", *q, al.uniform(0, 6))
                continue
            if g == "eglise":
                pose("eglise", *c, cap, plat=True)
                for k in (-1, 1):
                    for m in range(4):
                        arbres.append((*(c + tan * k * 30 + rad * (m - 1.5) * 16), "chene0", al.uniform(.9, 1.2)))
                continue
            if g == "parc":
                pose(("kiosque", "fontaine", "jeux")[(i + j) % 3], *c, cap, plat=True)
                pose("jeux", *(c + tan * 24), cap + .4)
                for _ in range(46):
                    u = c + tan * al.uniform(-1, 1) * (r1 * math.radians(a1 - a0) / 2 - 9) + rad * al.uniform(-1, 1) * ((r1 - r0) / 2 - 6)
                    if np.linalg.norm(u - c) > 10:
                        arbres.append((*u, ("chene0", "platane", "bouleau", "chene1", "buisson1", "buisson0", "pin")[al.integers(7)], al.uniform(.75, 1.25)))
                for _ in range(7):
                    pose("banc", *(c + tan * al.uniform(-30, 30) + rad * al.uniform(-25, 25)), al.uniform(0, 6))
                pose("reverbere", *(c + tan * 9), 0); pose("reverbere", *(c - tan * 9), 0)
                continue
            if g == "cinema":
                pose("cinema", *(np.array(bas[3]) + rad * 20.6), cap, plat=True)
            banlieue = i >= 6 or (i == 5 and al.random() < .5)
            if banlieue and al.random() < .75:                # pavillons et jardins
                per = [(np.array(a), np.array(b)) for s in (bas, haut) for a, b in zip(s[:-1], s[1:])]
                for a, b in [(np.array(bas[0]), np.array(bas[-1])), (np.array(haut[0]), np.array(haut[-1]))]:
                    l = np.linalg.norm(b - a); d = (b - a) / l
                    n = -rad if a is not None and np.dot(a - c, rad) < 0 else rad
                    k = int(l // 21)
                    for m in range(k):
                        u = a + d * (l * (m + .5) / k + al.uniform(-2, 2)) - n * al.uniform(10, 14)
                        if al.random() < .9:
                            pose(f"maison{al.integers(5)}", *u, math.atan2(n[0], n[1]) + al.normal(0, .04), plat=True)
                        if al.random() < .35:
                            pose(f"voiture{al.integers(8)}", *(u + d * 8.4 + n * 3), math.atan2(n[0], n[1]))
                        for _ in range(3):
                            v = u - n * al.uniform(9, 22) + d * al.uniform(-9, 9)
                            arbres.append((*v, ("chene1", "bouleau", "buisson1", "buisson0", "chene0", "sapin1")[al.integers(6)], al.uniform(.55, 1.0)))
                continue
            choix = VILLE if i < 2 else (VIEUX if 4 <= j <= 8 and i < 5 else MOYEN)
            vide = .05 if i < 3 else .13
            # bas et haut en deux ou trois pans pour suivre la courbe
            for s, ded in ((bas, rad), (haut, -rad)):
                pts = [np.array(s[0]), np.array(s[3]), np.array(s[-1])] if np.linalg.norm(np.array(s[0]) - s[-1]) > 105 else [np.array(s[0]), np.array(s[-1])]
                for a, b in zip(pts, pts[1:]):
                    if np.cross(np.append(b - a, 0), np.append(-ded, 0))[2] < 0:
                        a, b = b, a
                    rangee(a, b, ded, choix, vide)
            for s, k in ((dr, 1), (ga, -1)):
                a, b = np.array(s[0]), np.array(s[-1])
                d = norme(b - a)
                l = np.linalg.norm(b - a)
                ext = (l + 2 * l / 2) * 0 + 14.8               # laisse l'épaisseur des façades d'angle
                m0, m1 = np.array(bas[-1 if k > 0 else 0]), np.array(haut[0 if k > 0 else -1])
                d = norme(m1 - m0)
                rangee(m0 + d * ext, m1 - d * ext, -k * np.array([-d[1], d[0]]) * (1 if np.dot(np.array([-d[1], d[0]]), tan) > 0 else -1), choix, vide + .06)
            # cœur d'îlot
            for _ in range(9):
                u = c + tan * al.uniform(-18, 18) + rad * al.uniform(-14, 14)
                arbres.append((*u, ("chene0", "platane", "bouleau", "buisson0", "buisson1", "chene1")[al.integers(6)], al.uniform(.6, 1.1)))
            if al.random() < .5:
                pose(f"voiture{al.integers(8)}", *(c + tan * al.uniform(-15, 15)), al.uniform(0, 6))


def rues():
    """Mobilier et voitures le long des rues de la ville."""
    for i, r in enumerate(P.RAYONS):
        w = larg_rayon(i)
        l = r * math.radians(P.ANGLES[-1] - P.ANGLES[0])
        for s in np.arange(6, l, 7.0):
            a = P.ANGLES[0] + math.degrees(s / r)
            carre = min(abs(a - b) for b in P.ANGLES) * math.radians(1) * r
            if carre < 13:
                continue
            am = math.radians(a)
            cap = math.atan2(-math.sin(am), math.cos(am))      # le long de la rue
            for c in (-1, 1):
                if al.random() < (.30 if i < 6 else .16):
                    pose(f"voiture{al.integers(8)}", *P.polaire(r + c * (w - 1.35), a), cap + (0 if c > 0 else math.pi) + al.normal(0, .05))
            if al.random() < .035:
                pose(("autobus", "camion0", "camion1", f"voiture{al.integers(8)}")[al.integers(4)], *P.polaire(r + al.uniform(-2, 2), a), cap + al.normal(0, .5))
        for s in np.arange(18, l, 34.0):
            a = P.ANGLES[0] + math.degrees(s / r)
            if min(abs(a - b) for b in P.ANGLES) * math.radians(1) * r < 12:
                continue
            am = math.radians(a)
            v = math.atan2(math.cos(am), math.sin(am))
            for c in ((-1, 1) if i in (0, 3, 6) else (1 if int(s / 34) % 2 else -1,)):
                if al.random() < .93:
                    pose("lampadaire" if i not in (1, 2) else "reverbere", *P.polaire(r + c * (w + .8), a), v + (math.pi if c > 0 else 0), marge=-.4)
        if i in (0, 3, 6):                                     # boulevards plantés
            for s in np.arange(9, l, 13.0):
                a = P.ANGLES[0] + math.degrees(s / r)
                if min(abs(a - b) for b in P.ANGLES) * math.radians(1) * r < 12:
                    continue
                for c in (-1, 1):
                    if al.random() < .85:
                        arbres.append((*P.polaire(r + c * (w + 1.5), a), "palmier" if i == 0 else "platane", al.uniform(.75, 1.05), True))
    for j, a in enumerate(P.ANGLES):
        w = larg_angle(j)
        am = math.radians(a)
        cap = math.atan2(math.cos(am), math.sin(am))
        for i in range(len(P.RAYONS) - 1):
            r0, r1 = P.RAYONS[i] + larg_rayon(i) + 5, P.RAYONS[i + 1] - larg_rayon(i + 1) - 5
            for r in np.arange(r0, r1, 6.6):
                for c in (-1, 1):
                    if al.random() < .24:
                        q = P.polaire(r, a + c * math.degrees((w - 1.3) / r))
                        pose(f"voiture{al.integers(8)}", *q, cap + (0 if c > 0 else math.pi) + al.normal(0, .05))
            for k, r in enumerate(np.arange(r0 + 8, r1, 30)):
                c = 1 if k % 2 else -1
                pose("reverbere" if i < 3 else "lampadaire", *P.polaire(r, a + c * math.degrees((w + .8) / r)), cap + c * -math.pi / 2, marge=-.4)
            if al.random() < .25:
                pose("abribus", *P.polaire((r0 + r1) / 2, a + math.degrees((w + 1.4) / r1)), cap - math.pi / 2, marge=-.5)
    # la plage : pontons et chalutiers échoués au pied du front de mer
    for a in range(-80, -8, 9):
        q = P.polaire(P.RAYONS[0] - 34, a)
        if al.random() < .5:
            pose(f"chalutier{al.integers(3)}", *q, al.uniform(0, 6), y=sol(*q) + .5)


# ------------------------------------------------------------------ lieux
def lieux():
    p = lambda n, x, z, a=0.0, **k: pose(n, x, z, a, force=True, **k)
    # fête foraine, sur la plage
    X, Z, y = -1010, -90, 4.2
    p("grande_roue", X + 105, Z + 25, .5, y=y); p("roue", X + 105, Z + 25, .5, y=y + 33, libre=True)
    for k in range(20):
        a = 2 * math.pi * k / 20
        u, v = tourne(30 * math.cos(a), 0, .5)
        p(f"nacelle{k % 3}", X + 105 + u, Z + 25 + v, .5, y=y + 33 + 30 * math.sin(a), libre=True)
    p("montagnes_russes", X - 85, Z - 30, 0, y=y)
    p("manege", X + 32, Z - 10, 0, y=y); p("autos", X + 30, Z + 45, .1, y=y); p("chapiteau", X + 62, Z - 55, 0, y=y)
    p("entree_fete", X + 20, Z + 84, 0, y=y)
    for k in range(9):
        pose(f"caravane{al.integers(3)}", X - 140 + k * 13, Z + 62 + al.uniform(-3, 3), al.normal(0, .2), y=y)
    for k in range(7):
        pose(("camion1", "camionnette", "banc", "reverbere")[k % 4], X - 20 + k * 16, Z + 68, al.uniform(0, 6) if k % 4 < 3 else 0, y=y)
    # port
    X, Z, y = 60, 1240, 3.2
    p("cargo", X - 197, Z - 40, 0, y=-1.9)
    for k, z in enumerate((-150, -60, 60)):
        p("portique", X - 148, Z + z, 0, y=y)
    for i in range(7):
        for j in range(9):
            if al.random() < .17:
                continue
            h = al.integers(1, 5)
            for k in range(h):
                pose(f"conteneur{al.integers(5)}", X - 88 + i * 16.5 + (i // 2) * 6, Z - 205 + j * 30 + (j % 2) * 3 + al.normal(0, .1), al.normal(0, .015), y=y + k * 2.62, libre=k > 0)
    p("entrepot0", X + 118, Z - 60, math.pi / 2, y=y); p("entrepot0", X + 118, Z + 10, math.pi / 2, y=y); p("entrepot1", X + 125, Z + 70, math.pi / 2, y=y); p("entrepot1", X + 125, Z + 110, math.pi / 2, y=y)
    for k in range(5):
        pose(("camion0", "camion1")[k % 2], X + 60 + al.uniform(-6, 6), Z - 130 + k * 55, al.uniform(-.3, .3), y=y)
    for k in range(4):
        pose(f"wagon{2 + k % 2}", 211 - .0, 1172 + k * 0 - 0 + 0, 0, y=None, libre=True) if False else None
    for k in range(6):
        pose("ponton", X - 60 + k * 34, Z + 262, 0, y=1.2, force=True); pose(f"chalutier{k % 3}", X - 54 + k * 34, Z + 262 + al.uniform(-3, 3), al.normal(0, .06), y=.1, force=True)
    # chantier naval
    X, Z = 560, 1800
    p("entrepot0", X - 40, Z - 30, 0, y=3.0); p("portique", X + 50, Z + 20, math.pi / 2, y=3.0)
    for k in range(3):
        pose(f"chalutier{k}", X - 60 + k * 26, Z + 40, .1, y=3.9)
    # la zone industrielle des Forges
    X, Z, y = 430, 1000, 8.0
    p("haut_fourneau", X - 40, Z - 62, 0, y=y); p("usine", X - 105, Z + 48, 0, y=y); p("citernes", X + 60, Z - 60, 0, y=y); p("citernes", X + 130, Z - 62, .5, y=y)
    p("cheminee", X - 152, Z + 12, 0, y=y); p("cheminee", X - 60, Z + 12, 0, y=y); p("cheminee", X - 162, Z - 66, 0, y=y)
    p("pont_roulant", X + 16, Z + 8, 0, y=y); p("pont_roulant", X - 128, Z - 36, math.pi / 2, y=y)
    p("entrepot0", X - 158, Z - 60 + 30, math.pi / 2, y=y) if False else None
    p("entrepot1", X + 150, Z + 30, math.pi / 2, y=y); p("silo", X + 104, Z + 34, 0, y=y); p("silo", X + 104, Z + 46, 0, y=y); p("chateau_eau", X + 20, Z - 88, 0, y=y)
    for k in range(16):
        pose(("camion0", "camion1", "conteneur0", "conteneur3", "voiture3", "voiture7", "wagon2")[al.integers(7)], X + al.uniform(-180, 180), Z + al.uniform(-104, 104), al.uniform(0, 6), y=y, marge=1.5)
    # le stade
    p("stade", -1190, -560, 0, y=22.0)
    for k in range(26):
        pose(f"voiture{al.integers(8)}", -1190 + (k % 13 - 6) * 13 + al.uniform(-2, 2), -560 + (74 if k < 13 else -74) + al.uniform(-1, 1), al.normal(0, .1), y=22.0)
    # cité des Hautes-Voiles
    X, Z, y = -560, -1060, 44.0
    for k, (m, u, v, a) in enumerate((("barre0", -170, -70, 0), ("barre1", -95, -78, 0), ("barre0", -10, -70, 0), ("barre1", 75, -80, 0), ("barre2", 165, -64, 0), ("barre2", -150, 40, 0), ("barre1", -60, 46, 0), ("barre0", 40, 40, 0), ("barre1", 150, 30, .0))):
        p(m, X + u, Z + v, a, y=y)
    for k in range(3):
        pose("jeux", X - 100 + k * 110, Z - 14, al.uniform(0, 6), y=y)
    for k in range(34):
        pose(f"voiture{al.integers(8)}", X - 200 + (k % 17) * 25 + al.uniform(-1, 1), Z + (80 if k < 17 else -36), al.normal(0, .06), y=y)
    for k in range(46):
        arbres.append((X + al.uniform(-220, 220), Z + al.uniform(-30, 25), ("platane", "bouleau", "chene1", "pin")[al.integers(4)], al.uniform(.7, 1.1)))
    # gare
    p("gare", 806, 250, 0, y=14.0)
    p("wagon0", 804.6 + 0, 262, 0, y=14.0, libre=True)
    # aérodrome
    X, Z, y = -1950, -1000, 46.0
    for k in range(4):
        p("hangar", X - 300 + k * 42, Z - 84, 0, y=y)
    p("tour_controle", X - 110, Z - 82, 0, y=y)
    for k, (u, v, a, m) in enumerate(((-30, -70, .3, "avion1"), (60, -60, 2.7, "avion0"), (100, -72, 2.2, "avion0"), (-280, -52, .2, "avion0"), (330, 30, 1.9, "avion1"), (420, -60, .8, "avion1"), (140, -75, 3.4, "avion0"))):
        p(m, X + u, Z + v, a, y=y)
    for k in range(5):
        pose(("camionnette", "camion1", "voiture3")[k % 3], X - 150 + k * 19, Z - 48, al.uniform(0, 6), y=y)
    # observatoire
    X, Z, y = 820, -2540, 392.0
    p("oreille", X + 8, Z - 22, 0, y=y); p("coupole", X - 48, Z + 34, .8, y=y); p("maison3", X + 40, Z + 50, 0, y=y)
    # phare
    X, Z, y = -1720, 1230, 15.0
    p("phare", X - 12, Z + 6, 0, y=y); p("maison_gardien", X + 18, Z - 8, .5, y=y); p("relais_argos", X + 34, Z + 20, 0, y=y)
    q = (X + 60, Z - 40)
    p("ponton", X + 78, Z - 46, 1.3, y=1.1)
    # camping et caravane d'Odette
    X, Z, y = -1640, -260, 9.0
    for k in range(20):
        a = al.uniform(0, 6.3)
        pose(f"caravane{al.integers(3)}", X + al.uniform(-98, 98), Z + al.uniform(-50, 50), a, y=y, marge=2)
    for k in range(40):
        arbres.append((X + al.uniform(-105, 105), Z + al.uniform(-55, 55), "pin", al.uniform(.7, 1.15)))
    # Odette, dans la carrière au-dessus de la baie
    X, Z, y = 2480, -760, 58.0
    p("caravane_odette", X - 60, Z + 40, .7, y=y); p("reverbere", X - 52, Z + 46, 0, y=y)
    p("silo", X + 40, Z - 40, .4, y=y); p("camion1", X + 60, Z + 10, 1.2, y=y); p("entrepot1", X + 30, Z + 60, 0, y=y)
    # la barrière
    X, Z, y = 2890, 90, 60.0
    p("guerite", X, Z, 0, y=y)
    for k in range(6):
        pose("camionnette" if k % 3 else "camion0", X + 24 + (k % 3) * 9, Z - 30 + k * 11, al.uniform(-.2, .2), y=y)
    # villages
    village(-1720, -1890, 120, 24, 78.0, False)
    village(2300, 1720, 145, 32, 34.0, True)
    # ferme
    X, Z, y = 2050, 2250, 26.0
    p("grange", X - 60, Z - 40, .2, y=y); p("silo", X - 30, Z - 48, .2, y=y); p("maison1", X - 90, Z + 10, 1.4, y=y); p("silo", X - 18, Z - 34, .2, y=y)
    for k in range(5):
        p("serre_ferme", X + 20 + k * 16, Z + 30, 0, y=y)
    pose("chateau_eau", X + 120, Z - 80, 0, y=y)
    # barrage : la crête vue de l'amont, voûte vers l'aval
    bx, bz = P.BARRAGE
    dv = norme(np.array(P.RIVIERE[1][:2]) - np.array(P.RIVIERE[0][:2], float))
    p("barrage", bx, bz, math.atan2(dv[0], dv[1]), y=105.5, libre=True)
    # pont suspendu
    (x0, z0), (x1, z1) = P.PONT
    p("pont", (x0 + x1) / 2, (z0 + z1) / 2, math.atan2(-(z1 - z0), x1 - x0), y=21.0, libre=True)
    # éoliennes sur les crêtes, châteaux d'eau, stations, relais d'Argos
    for x, z in ((-2480, -2050), (-2280, -2160), (-2090, -2280), (-1900, -2420), (-2650, -1900), (-2820, -1760), (2650, 2300), (2780, 2100), (2850, 2480), (2560, 2560)):
        p("eolienne", x, z, -.7, plat=True)
    for x, z in ((960, 60), (-300, -960), (2560, 900)):
        pose("chateau_eau", x, z, 0, plat=True)
    for r, a in ((1880, -16), (1815, -52)):
        x, z = P.polaire(r, a)
        pose("station_essence", x, z, 0, plat=True)
    pose("station_essence", 1880, 1500, .6, plat=True); pose("station_essence", -1500, -60, 3.0, plat=True)
    for x, z in RELAIS:
        p("relais_argos", x, z, 0, plat=True)


# ------------------------------------------------------------------ terrains de vol : un par vide de la carte
clairieres = []                                            # sans arbres
PISTE = []                                                 # tracé du circuit, dessiné avec les voies
RUISSEAU = [(2950, -2380), (2810, -2210), (2880, -2030), (2770, -1880), (2860, -1700), (2720, -1560), (2790, -1380), (2690, -1230), (2760, -1080), (2690, -940)]


def plateau(x, z, a, b, y=None, doux=50, rond=False):
    """Aplanit le relief d'origine autour d'un lieu. Rend l'altitude."""
    y = sol(x, z) if y is None else y
    i0, i1 = (max(0, int((v + DEMI) / PAS)) for v in (x - a - doux, x + a + doux)); j0, j1 = (max(0, int((v + DEMI) / PAS)) for v in (z - b - doux, z + b + doux))
    X, Z = np.meshgrid(-DEMI + np.arange(i0, min(i1, N - 1) + 1) * PAS, -DEMI + np.arange(j0, min(j1, N - 1) + 1) * PAS)
    d = np.hypot(X - x, Z - z) - a if rond else np.hypot(np.maximum(abs(X - x) - a, 0), np.maximum(abs(Z - z) - b, 0))
    w = np.clip(1 - d / doux, 0, 1); w = w * w * (3 - 2 * w)
    h = H[j0:j0 + X.shape[0], i0:i0 + X.shape[1]]
    h[:] = h * (1 - w) + y * w
    clairieres.append(Polygon([(x - a, z - b), (x + a, z - b), (x + a, z + b), (x - a, z + b)]))
    return y


def _relief(f, x, z, r):
    i0, i1, j0, j1 = (int(np.clip((v + DEMI) / PAS, 0, N)) for v in (x - r, x + r, z - r, z + r))
    X, Z = np.meshgrid(-DEMI + np.arange(i0, i1) * PAS, -DEMI + np.arange(j0, j1) * PAS)
    H[j0:j1, i0:i1] = f(H[j0:j1, i0:i1], X, Z)


def gorges():
    """Un défilé taillé dans la montagne, du haut plateau à la carrière."""
    q = P.lisse(RUISSEAU, 6.0)
    fond = np.linspace(sol(*q[0]) - 26, 88, len(q))
    fond = np.minimum(fond, np.array([sol(*p) for p in q]) - 6)
    fond = np.minimum.accumulate(fond)
    f = np.zeros((N, N), np.float32)
    for (x0, z0), (x1, z1), a, b in zip(q, q[1:], fond, fond[1:]):
        for t in (0, .34, .67, 1):
            f[int((z0 + (z1 - z0) * t + DEMI) / PAS + .5) % N, int((x0 + (x1 - x0) * t + DEMI) / PAS + .5) % N] = a + (b - a) * t
    d, (jz, jx) = distance_transform_edt(f == 0, return_indices=True)
    f = f[jz, jx]
    pres = (f != 0) & (d * PAS < 90)
    g = gaussian_filter(al.standard_normal((N, N)).astype(np.float32), 4); g /= g.std()
    h = f + np.maximum(0, d * PAS - 14 - g * 3) * 1.55
    H[pres] = np.minimum(H[pres], h[pres])
    for k in range(18, len(q) - 12, 34):                   # arches en travers
        t = norme(q[k + 1] - q[k - 1])
        pose(f"arche_roche{('', '1', '')[k // 34 % 3]}", *q[k], math.atan2(t[0], t[1]), y=fond[k] - 3 + (k // 34 % 2) * 8, force=True)
    clairieres.append(__import__("shapely").geometry.LineString(q).buffer(26))
    return q, fond


def couloir(x, z, R, occ, n=16):
    """Une boucle qui serpente dans les vides d'un champ d'obstacles."""
    o = []
    for k in range(n):
        a = 2 * math.pi * k / n
        c = [(x + math.cos(a) * r, z + math.sin(a) * r) for r in np.linspace(R - 26, R + 26, 27)]
        p = max(c, key=lambda c: min(math.hypot(c[0] - u, c[1] - v) for u, v in occ)); o.append((p[0], sol(*p) + 9, p[1]))
    return o + o[:1]


ZONES = {}                                                 # id : nom, x, z, rayon


def zone(i, nom, x, z, r, jeu="", mot="", pts=(), t=0.0, borne=None):
    """jeu : fil (lumières dans l'ordre), nuee (toutes en t secondes), fuyard (la rattraper), ras (t secondes au ras du sol),
    figures (t points), pose (tenir sur place). borne : décalage d'une borne de recharge."""
    ZONES[i] = {"nom": nom, "c": [round(float(x), 1), round(float(z), 1)], "r": r, "jeu": jeu, "mot": mot, "t": t, "pts": [[round(float(v), 2) for v in p] for p in pts]}
    if borne:
        bx, bz = x + borne[0], z + borne[1]
        ZONES[i]["borne"] = [round(bx, 1), round(bz, 1)]; clairieres.append(box(bx - 14, bz - 14, bx + 14, bz + 14)); _ajoute(box(bx - 6, bz - 6, bx + 6, bz + 6))


def la(x, z, a, y, pts, e=1.0):
    """Points du repère d'un module vers le monde."""
    o = []
    for u, v, w in pts: p = tourne(u * e, w * e, a); o.append((x + p[0], y + v * e, z + p[1]))
    return o


def terrains():
    p = lambda n, x, z, a=0.0, **k: pose(n, x, z, a, force=True, **k)
    V = lambda k: f"voiture{k % 8}"
    q, f = gorges(); m = q[len(q) // 2]; zone("gorges", "Les gorges de Lorn", *m, 730, "fil", "Suis la rivière à sec, sous les arches", [(q[k][0], f[k] + 9, q[k][1]) for k in range(8, len(q) - 6, 10)], 9, (q[-1][0] - m[0], q[-1][1] - m[1] + 40))
    # l'aqueduc, en travers de la vallée
    x, z, Y = 1672, -1150, 104.0
    p("aqueduc", x, z, 0, y=Y, libre=True); zone("aqueduc", "L'aqueduc", x, z, 230, "fil", "Couds les arches, une à une", la(x, z, 0, Y, [(-80 + 20 * k, -40 + 3 * math.sin(k), 0) for k in range(8)]), 6, (-190, 40))
    # le pas de tir
    x, z = -2450, -2620; y = plateau(x, z, 75, 65)
    p("fusee", x, z, .3, y=y); p("hangar", x - 58, z + 34, 1.2, y=y); p("citernes", x + 58, z - 46, 0, y=y, e=.7); p("radome", x + 60, z + 44, 0, y=y)
    zone("fusee", "Le pas de tir", x, z, 200, "fil", "Monte en vrille autour de la fusée", la(x, z, .3, y, [(28 * math.cos(k * .9), 8 + 5.6 * k, 28 * math.sin(k * .9)) for k in range(16)]), 6, (-6, 58))
    # le village perché
    x, z = -900, -2330; y = plateau(x, z, 95, 75, doux=60)
    for k, (u, v, a) in enumerate(((0, 0, 0), (-68, 22, 1.9), (62, -26, 4.2), (30, 58, 3.1))): p("arbres_village", x + u, z + v, a, y=y)
    zone("perche", "Le village perché", x, z, 190, "fuyard", "Une lumière file entre les troncs", la(x, z, 0, y, [(11, 7, 4.5), (18, 8, -6), (1, 7, -19), (-19, 9, -6), (-14, 8, 15), (9, 7, 17), (11, 7, 4.5)]), 0, (0, -72))
    # la station de ski
    x, z = 150, -2650; y = plateau(x, z, 46, 95, 172.0, 70)
    p("tremplin", x, z, 0, y=y); p("halle", x - 34, z + 74, .2, y=y); p("maison3", x + 36, z + 78, 1.2, y=y); p("chapelle", x + 30, z - 84, .4, y=y)
    prec = None
    for k in range(7):
        t = np.array([x - 58 - k * 9, z + 88 - k * 62.0]); a = math.atan2(-9, -62)
        pose("telesiege", *t, a, y=sol(*t), force=True); b = np.array([t[0], sol(*t) + 16.6, t[1]]); n = np.array([math.cos(a), 0, -math.sin(a)]) * 3.2
        if prec is not None:
            for s in (-1, 1): cables.append((prec + n * s, b + n * s, .06, 2.0))
        prec = b
    zone("ski", "Les Pistes blanches", x, z, 230, "fil", "Lâche tout dans la pente", la(x, z, 0, y, [(0, 66 * (1 - t) ** 1.9 + 12.5, -46 + 78 * t) for t in np.linspace(.04, 1, 10)] + [(0, 14, 50), (0, 22, 72)]), 4, (-24, -88))
    # le téléphérique
    A_, B_ = np.array([1450., -2050]), np.array([1900., -2850]); d = (B_ - A_) / np.linalg.norm(B_ - A_); a = math.atan2(d[0], d[1])
    ya, yb = plateau(*A_, 26, 26, doux=30), plateau(*B_, 26, 26, doux=30)
    p("gare_tele", *A_, a, y=ya + 1); p("gare_tele", *B_, a + math.pi, y=yb + 1)
    pts = [np.array([A_[0], ya + 11, A_[1]])]
    for t in (.24, .5, .76):
        c = A_ + (B_ - A_) * t; pose("pylone", *c, a, plat=True, force=True); pts.append(np.array([c[0], sol(*c) + 37, c[1]]))
    pts.append(np.array([B_[0], yb + 11, B_[1]])); cab = []
    g = np.array([-d[1], 0, d[0]])
    for i, (u, v) in enumerate(zip(pts, pts[1:])):
        for s in (-1, 1):
            k = 3.0 if 0 < i < 3 else 1.5
            u_, v_ = u + g * s * (1.2 if i == 0 else 4.6), v + g * s * (1.2 if i == 3 else 4.6)
            cables.append((u_, v_, .09, 9))
            for t in ((.3, .72) if s > 0 else (.5, .9)):
                c = u_ * (1 - t) + v_ * t; c[1] -= 9 * 4 * t * (1 - t)
                if c[1] - sol(c[0], c[2]) > 11: cab.append((c[0], c[1] - 6.3, c[2])); pose("cabine", c[0], c[2], a, y=c[1], libre=True)
    zone("tele", "Le téléphérique", *((A_ + B_) / 2), 460, "fil", "Traverse les cabines, portes ouvertes", sorted(cab, key=lambda c: (c[0] - A_[0]) * d[0] + (c[2] - A_[1]) * d[1]), 13, (B_[0] - 1675 - 34, B_[1] + 2450 + 10))
    # les Cercles
    x, z = 250, -1450
    for k, t in enumerate(np.linspace(-1, 1, 13)):
        u = np.array([x + t * 300, z + 85 * math.sin(t * 5.2)]); c = np.array([300, 85 * 5.2 * math.cos(t * 5.2)])
        pose(("cercle0", "cercle1", "cercle2", "cercle0")[k % 4], *u, math.atan2(c[0], c[1]), plat=True, force=True)
    for k in range(3): p("menhirs", x - 120 + k * 130, z + (110, -120, 120)[k], k, plat=True)
    zone("cercles", "Les Cercles", x, z, 330, "fil", "Enfile les anneaux de pierre", [(x + t * 300, sol(x + t * 300, z + 85 * math.sin(t * 5.2)) + (7.4, 11.5, 9.0, 7.4)[k % 4], z + 85 * math.sin(t * 5.2)) for k, t in enumerate(np.linspace(-1, 1, 13))], 6)
    # le cimetière d'avions
    x, z = -2380, -1480; y = plateau(x, z, 150, 95, doux=80)
    for u, v, a, n in ((-110, -40, .2, "fuselage0"), (-40, -58, 1.3, "fuselage1"), (30, -36, -.5, "fuselage0"), (100, -60, .9, "fuselage2"), (-80, 40, 1.9, "fuselage2"), (0, 34, .1, "fuselage1"), (70, 40, 2.4, "fuselage0"), (128, 24, .4, "fuselage1"),
                       (-132, 22, 1, "derive"), (-8, -12, 2.2, "derive"), (62, -8, .5, "derive"), (38, 78, 4, "derive"), (-46, 76, .7, "avion1"), (120, 76, 2.8, "avion1"), (-140, -80, .3, "avion1")): p(n, x + u, z + v, a, y=y)
    zone("carcasses", "Les Carcasses", x, z, 230, "nuee", "Fouille le ventre de chaque avion", [(x + u, y + 4.1, z + v) for u, v in ((-110, -40), (-40, -58), (30, -36), (100, -60), (128, 24), (70, 40), (0, 34), (-80, 40))], 75, (0, 84))
    # l'aquaparc
    x, z = -2150, -500; y = plateau(x, z, 95, 62, 6.0, 45)
    p("toboggan2", x - 48, z - 20, .4, y=y); p("toboggan0", x + 2, z - 26, 2, y=y); p("toboggan1", x + 48, z - 16, 4, y=y); p("bassin", x - 8, z + 34, 0, y=y); p("kiosque", x + 58, z + 40, 0, y=y); p("fontaine", x - 62, z + 34, 0, y=y)
    g = np.linspace(0, 1, 55); zone("aquaparc", "L'Aquaparc", x, z, 170, "fil", "Descends dans le tube bleu", la(x + 2, z - 26, 2, y, [(math.cos(2 * math.pi * 2.5 * t) * 11 * (1 + .25 * t), 22 * (1 - t) + 2.3, math.sin(2 * math.pi * 2.5 * t) * 11 * (1 + .25 * t)) for t in g[1::6]]), 6, (84, 0))
    # le champ de miroirs
    x, z = -2700, -1190; y = plateau(x, z, 128, 128, 64.0, 60, True)
    p("tour_solaire", x, z, 0, y=y)
    for r in range(30, 126, 13):
        n = int(2 * math.pi * r / 11.5)
        for k in range(n):
            a = 2 * math.pi * (k + .5 * (r // 13 % 2)) / n
            if abs(math.sin(a * 2)) > .16 and al.random() < .9: pose("heliostat", x + math.cos(a) * r, z + math.sin(a) * r, math.atan2(-math.cos(a), -math.sin(a)), y=y, force=True)
    zone("miroirs", "Le champ de miroirs", x, z, 180, "ras", "File au ras des miroirs", (), 20, (0, 144))
    # la casse
    x, z = 130, -1060; y = plateau(x, z, 84, 58, 42.0, 40)
    for i in range(9):
        for j in range(12):
            u, v = x - 66 + i * 16.5 + (j % 2) * 1.0, z - 48 + j * 8.4
            if (i, j) in ((2, 5), (4, 2), (4, 8), (6, 6), (1, 9), (7, 3), (3, 0), (5, 11)): continue
            for e in range(int(al.integers(2, 7))): pose(V(al.integers(8)), u + al.normal(0, .25), v + al.normal(0, .2), math.pi / 2 + al.normal(0, .07) if j % 2 else al.normal(0, .1), y=y + e * 1.22, libre=e > 0, force=True)
    p("presse", x + 20, z - 6, .6, y=y); p("pont_roulant", x - 8, z + 66, 0, y=y)
    zone("casse", "La casse", x, z, 150, "fuyard", "Une lumière se cache entre les piles", [(x + u, y + 3.2, z + v) for u, v in ((-57.7, -35), (-57.7, -1.8), (-24.7, -1.8), (-24.7, 32), (-8.2, 32), (-8.2, -35), (-57.7, -35))])
    # le château
    x, z = 2800, 1250; y = plateau(x, z, 52, 44, 62.0, 80)
    p("chateau", x, z, .35, y=y); p("chapelle", x - 78, z + 62, 1, plat=True); p("moulin", x + 92, z - 72, .4, plat=True)
    zone("chateau", "Le château de Lorn", x, z, 190, "nuee", "Du donjon aux tours, avant la nuit", la(x, z, .35, y, [(0, 4, 0), (0, 14.6, 0), (0, 24, 0), (0, 4.5, -26), (34, 9, -26), (0, 9, 32), (-40, 11, 14), (20, 7, 4), (-20, 7, -8)]), 100, (0, -62))
    # les biodômes
    x, z = 1060, 520; y = plateau(x, z, 82, 62, 29.0, 45)
    p("biodome", x - 42, z - 12, 0, y=y); p("biodome", x + 34, z + 20, 1.1, y=y, e=.86); p("biodome", x + 22, z - 44, 2.0, y=y, e=.62)
    p("serre_ferme", x - 62, z + 48, .3, y=y); p("serre_ferme", x - 44, z + 54, .3, y=y)
    zone("biodomes", "Les biodômes", x, z, 170, "fil", "Tourne sous la verrière, au-dessus de la passerelle", la(x - 42, z - 12, 0, y, [(15 * math.cos(k * math.pi / 4), 11.4 + 3 * math.sin(k * 1.56), 15 * math.sin(k * math.pi / 4)) for k in range(9)]), 6)
    # l'échangeur
    x, z = 1640, 190; y = plateau(x, z, 105, 100, 29.0, 60)
    p("echangeur", x, z, .2, y=y)
    for k in range(9): pose(V(k), x + al.uniform(-90, 90), z + al.uniform(-90, 90), al.uniform(0, 6), y=y)
    p("autobus", x - 60, z + 70, 1, y=y); p("camion0", x + 70, z - 60, 2, y=y); zone("echangeur", "L'échangeur", x, z, 190, "fuyard", "Une lumière dévale les bretelles", la(x, z, .2, y, [(43.5 * math.cos(t), 26 * t / 11.0 + 4.0, 43.5 * math.sin(t)) for t in np.linspace(.5, 10.9, 34)]))
    # le village lacustre
    x, z = 880, 1950
    for i in range(5):
        for j in range(5):
            if (i + j) % 7 == 6: continue
            u, v = (i - 2) * 27, (j - 2) * 25; u, v = tourne(u, v, .35)
            pose(f"pilotis{al.integers(3)}", x + u, z + v, .35 + math.pi / 2 * al.integers(2), y=0, force=True)
            if j < 4 and al.random() < .75: s, t = tourne((i - 2) * 27, (j - 1.5) * 25, .35); pose("passerelle", x + s, z + t, .35, y=0, libre=True)
            if i < 4 and al.random() < .6: s, t = tourne((i - 1.5) * 27, (j - 2) * 25, .35); pose("passerelle", x + s, z + t, .35 + math.pi / 2, y=0, libre=True)
    g = [(i, j) for i in range(5) for j in (range(5) if i % 2 == 0 else range(4, -1, -1)) if (i + j) % 7 != 6]
    g = [tourne((i - 2) * 27, (j - 2) * 25, .35) for i, j in g]
    for k in range(6): pose(f"chalutier{k % 3}", x + al.uniform(-80, 80), z + al.uniform(-95, 95), al.uniform(0, 6), y=.1)
    zone("lacustre", "Le village sur l'eau", x, z, 170, "fil", "Passe sous toutes les maisons", [(x + u, 2.3, z + v) for u, v in g], 14)
    # le cimetière de bateaux
    x, z = 1590, 2610
    for u, v, a, n in ((-110, -20, .5, "coque0"), (-40, 30, 1.6, "coque1"), (30, -14, -.4, "coque0"), (100, 44, 1.1, "coque1"), (150, 70, .2, "coque0"), (-50, -60, 2.2, "coque1")): p(n, x + u, z + v, a, y=max(sol(x + u, z + v), .4) + .2)
    for k in range(10): u, v = x + al.uniform(-150, 180), z + al.uniform(-60, 90); pose(f"chalutier{k % 3}", u, v, al.uniform(0, 6), y=max(sol(u, v), 0) + .3)
    clairieres.append(box(x - 160, z - 90, x + 190, z + 100)); zone("epaves", "Le cimetière marin", x, z, 230, "pose", "Reste immobile au cœur des épaves", [(x + u, max(sol(x + u, z + v), .4) + (5.6 if n == "coque0" else 4.4), z + v) for u, v, n in ((-110, -20, "coque0"), (-40, 30, "coque1"), (30, -14, "coque0"), (100, 44, "coque1"), (150, 70, "coque0"))], 2, (60, -72))
    # la Veilleuse
    x, z = 2350, 2780; y = plateau(x, z, 44, 40, 24.0, 60)
    p("statue", x, z, -.9, y=y); p("tetes", x + 52, z - 52, .6, plat=True); zone("veilleuse", "La Veilleuse", x, z, 190, "pose", "Va te poser dans sa lanterne", la(x, z, -.9, y, [(-34, 17, 20), (0, 16, 0), (0, 73.5, 0), (16, 84, 5)]), 2, (-46, 0))
    # le labyrinthe
    x, z = 2080, 1000; y = plateau(x, z, 56, 56, 42.0, 45)
    p("labyrinthe", x, z, 0, y=y); p("kiosque", x, z - 66, 0, y=y); p("fontaine", x, z + 62, 0, y=y); zone("labyrinthe", "Le labyrinthe", x, z, 140, "nuee", "Tout ramasser sans se perdre", [(x + 7 * (i - 6), y + 2.4, z + 7 * (j - 6)) for i, j in ((6, 0), (1, 2), (10, 3), (4, 5), (6, 6), (12, 7), (2, 9), (8, 10), (5, 12))], 75, (-68, 0))
    # le circuit
    x, z = 340, -690; y = plateau(x, z, 118, 66, 39.5, 45)
    t = np.linspace(0, 2 * math.pi, 121)
    for a in t:
        PISTE.append((x + 98 * math.sin(a), y + .14 + 7.0 * math.exp(-(((a - math.pi) / .34) ** 2)), z + 50 * math.sin(2 * a) * (1 - .15 * math.cos(a))))
    for k in range(6, 120, 13):
        if 50 < k < 72: continue
        c = np.array(PISTE[k + 1]) - PISTE[k - 1]; p(f"portail{k % 2}", PISTE[k][0], PISTE[k][2], math.atan2(c[0], c[2]), y=y, libre=True)
    p("tribune", x, z + 66, 0, y=y); p("tribune", x + 4, z - 66, math.pi, y=y)
    for k in range(6): pose(V(k + 2), x + al.uniform(-30, 30) + (55 if k % 2 else -55), z + al.uniform(-8, 8), al.uniform(0, 6), y=y)
    zone("circuit", "Le circuit", x, z, 170, "fil", "Un tour de piste, sans lever", [(a, b + 3, c) for a, b, c in PISTE[6::6]], 4, (0, 0))
    # la base
    x, z = -280, -2150; y = plateau(x, z, 92, 74, doux=60)
    for u, v in ((-40, 10), (34, 22)):
        _relief(lambda h, X, Z: np.where(np.hypot(X - x - u, Z - z - v) < 12.6, y - 60, h), x + u, z + v, 30); p("silo_missile", x + u, z + v, u * .1, y=y)
    p("radome", x - 76, z - 48, 0, y=y); p("radome", x - 20, z - 58, 2, y=y, e=1.35); p("radome", x + 60, z - 50, 4, y=y); p("hangar", x + 78, z + 30, 1.57, y=y, e=.8)
    for k in range(7): pose(("camion0", "camion1", "conteneur3", "guerite")[k % 4], x + al.uniform(-88, 88), z + al.uniform(48, 70), al.uniform(0, 6), y=y)
    zone("base", "La base muette", x, z, 180, "fil", "Plonge au fond du silo", [(x - 40, y + 14, z + 10), (x - 40 + 3.8, y + 2, z + 10)] + [(x - 40 + 4 * math.cos(k * 1.1), y - 5 - 6.4 * k, z + 10 + 4 * math.sin(k * 1.1)) for k in range(6)] + [(x - 40 - 4, y - 41, z + 10)], 6, (0, -30))
    # le festival
    x, z = 1470, 2070; y = plateau(x, z, 84, 84, 19.0, 60)
    p("scene", x, z - 52, 0, y=y); p("chapiteau", x - 60, z + 30, 0, y=y); p("manege", x + 62, z + 34, 0, y=y)
    for u, v in ((-24, 0), (24, 0), (-34, 44), (30, 60), (0, 76)): p("tour_son", x + u, z + v, u, y=y)
    for k in range(18): pose(f"caravane{k % 3}", x + al.uniform(-84, 84), z + al.uniform(48, 84), al.uniform(0, 6), y=y)
    for u, v, w, s in ((-24, 0, 24, 0), (-24, 0, -34, 44), (24, 0, 30, 60), (-34, 44, 0, 76), (30, 60, 0, 76)): cables.append((np.array([x + u, y + 15.5, z + v]), np.array([x + w, y + 15.5, z + s]), .05, 1.4))
    zone("festival", "Le dernier festival", x, z, 170, "figures", "La scène est à toi : fais des figures", (), 2500, (-20, 60))
    # la mine et ses terrils
    x, z = 1880, -700; y = plateau(x, z, 80, 76, 140.0, 60)
    for u, v, r, h in ((-46, -96, 74, 52), (64, -84, 56, 38), (112, 10, 50, 34)):
        _relief(lambda H_, X, Z: np.maximum(H_, y + h * np.clip(1 - np.hypot(X - x - u, Z - z - v) / r, 0, 1) ** 1.15), x + u, z + v, r + 20); clairieres.append(__import__("shapely").geometry.Point(x + u, z + v).buffer(r))
    p("chevalement", x - 10, z + 24, 0, y=y); p("convoyeur", x - 50, z - 22, math.pi, y=y); p("convoyeur", x + 44, z - 30, 2.7, y=y); p("usine", x + 20, z + 76, 0, y=y, e=.6)
    for k in range(8): pose(f"wagon{2 + k % 2}", x - 66 + (k % 4) * 15, z + 44 + (k // 4) * 9, math.pi / 2, y=y + .2)
    g = [(-90, -20), (-86, -62), (-46, -96), (-2, -96), (30, -120), (64, -84), (92, -44), (112, 10), (92, 48), (48, 34), (8, 57)]
    zone("mine", "La mine Sainte-Barbe", x, z, 220, "fil", "Surfe sur les terrils", [(x + u, sol(x + u, z + v) + 3.5, z + v) for u, v in g], 6, (-66, 66))
    # les ballons
    x, z = 2380, 380
    g = []
    for k in range(13):
        a, r = k * 2.4, 34 * math.sqrt(k); g.append((x + math.cos(a) * r, sol(x + math.cos(a) * r, z + math.sin(a) * r) + (34, 52, 22)[k % 3] + 25, z + math.sin(a) * r))
        u, v = x + math.cos(a) * r, z + math.sin(a) * r; pose(f"ballon{k % 3}", u, v, a, y=sol(u, v), force=True)
    zone("ballons", "Les ballons immobiles", x, z, 190, "nuee", "Une lumière sur chaque ballon", g, 80)
    # les orgues
    x, z = 2800, -2800
    for k in range(38):
        a, r = k * 2.4, 25 * math.sqrt(k + .6); u, v = x + math.cos(a) * r, z + math.sin(a) * r; pose(f"orgue{k % 2}", u, v, a, y=sol(u, v), force=True)
    clairieres.append(__import__("shapely").geometry.Point(x, z).buffer(165)); zone("orgues", "Les Orgues", x, z, 210, "fuyard", "Une lumière glisse entre les colonnes", couloir(x, z, 95, [(x + math.cos(k * 2.4) * 25 * math.sqrt(k + .6), z + math.sin(k * 2.4) * 25 * math.sqrt(k + .6)) for k in range(38)]), 0, (-150, 60))
    # le champ d'antennes
    x, z = -1500, -2880
    for k in range(10):
        a, r = k * 2.4, 42 * math.sqrt(k); u, v = x + math.cos(a) * r, z + math.sin(a) * r; pose("antenne", u, v, a, y=sol(u, v), force=True, e=(1, 1.35, .8)[k % 3])
    p("oreille", x + 120, z + 70, .5, plat=True, e=.6); clairieres.append(__import__("shapely").geometry.Point(x, z).buffer(150)); zone("antennes", "Le champ d'antennes", x, z, 200, "pose", "Tiens en équilibre au-dessus des mâts", [(x + math.cos(k * 2.4) * 42 * math.sqrt(k), sol(x + math.cos(k * 2.4) * 42 * math.sqrt(k), z + math.sin(k * 2.4) * 42 * math.sqrt(k)) + 58 * (1, 1.35, .8)[k % 3] + 3, z + math.sin(k * 2.4) * 42 * math.sqrt(k)) for k in (1, 4, 6, 9)], 2, (20, 24))
    # ---- en mer
    F = [(-800, 950), (-762, 924), (-838, 930), (-816, 992), (-770, 975)]
    for k, (x, z) in enumerate(F): pose("fort", x, z, k * .7, y=0, force=True)
    for i, j in ((0, 1), (0, 2), (0, 3), (0, 4)):
        a, b = np.array(F[i], float), np.array(F[j], float); d = b - a; pose("passerelle_mer", *((a + b) / 2), math.atan2(d[0], d[1]), y=0, libre=True, e=1)
    zone("forts", "Les forts de mer", -800, 950, 130, "nuee", "Entre par les fenêtres des cinq forts", [(x, 21.8, z) for x, z in F] + [(x, 9, z) for x, z in F[1:]], 80, (70, 66))
    pose("plateforme", -2350, 800, .5, y=0, force=True); pose("fort", -2250, 850, .3, y=0); zone("plateforme", "La plateforme Horizon", -2350, 800, 170, "fil", "Remonte le puits jusqu'au sommet", [(-2350, h, 800) for h in (12, 20, 29, 38, 48, 58, 68, 78, 90)], 5, (90, -50))
    x, z = -950, 1750                                       # le quartier noyé : les toits dépassent
    for i in range(5):
        for j in range(4):
            if (i, j) == (2, 1): pose("eglise", x, z - 20, .2, y=-15, force=True); continue
            if al.random() < .12: continue
            u, v = tourne((i - 2) * 38, (j - 1.4) * 46, .2); n = f"immeuble{al.integers(16):02d}"
            for s in (0, 1): w = tourne(0, 13 * s, .2); pose(n, x + u + w[0], z + v + w[1], .2 + math.pi * s, y=-al.uniform(8.5, 13), force=True)
    g = [(i, j) for i in range(4) for j in ((-70, -25, 20, 65) if i % 2 == 0 else (65, 20, -25, -70))]
    g = [tourne((i - 1.5) * 38, v, .2) for i, v in g]
    zone("noye", "Le quartier noyé", x, z, 170, "ras", "Glisse sur l'eau, entre les toits", (), 20, (-100, 0))
    for k, (u, v, n) in enumerate(((-150, 0, "2"), (-40, 60, "1"), (60, -30, ""), (150, 50, "2"), (0, -110, "1"), (-90, -120, ""), (110, -130, "1"))): pose("arche_roche" + n, -1900 + u, 2250 + v, k * .9, y=-4, force=True)
    for k in range(16): a, r = k * 2.4, 40 * math.sqrt(k + 1); pose(f"orgue{k % 2}", -1900 + math.cos(a) * r, 2250 + math.sin(a) * r, a, y=-6)
    zone("arches", "Les arches du large", -1900, 2250, 230, "fil", "D'arche en arche, face au large", [(-1900 + u, h, 2250 + v) for u, v, h in ((-150, 0, 16), (-90, -120, 6.5), (0, -110, 12), (110, -130, 12), (60, -30, 6.5), (150, 50, 16), (-40, 60, 12))], 15, (20, 10))
    for k in range(14): pose("eolienne", -100 + (k % 5) * 130 + (k // 5) * 50, 2500 + (k // 5) * 150, -.7, y=0, force=True)
    zone("vent", "Les moulins de la mer", 230, 2650, 330, "figures", "Danse entre les pales", (), 4000, (0, 40))


GENRES = ("moulin", "chapelle", "tour_guet", "menhirs", "tuyaux", "tetes", "cercle2", "arche_roche1", "antenne", "orgue1", "ballon2", "derive", "grange", "station_essence", "kiosque", "chateau_eau", "radome", "halle", "fuselage1", "coupole", "tribune", "eolienne")
ESCARPES = ("orgue1", "antenne", "arche_roche1", "ballon2", "orgue0", "ballon0", "arche_roche", "eolienne")   # sans dalle : ils épousent la pente
MARINS = ("coque1", "arche_roche2", "fort", "orgue0", "arche_roche1", "coque0", "eolienne", "arche_roche")


def petits_lieux(ecart=205.0, ecart_mer=470.0):
    """Tant qu'un point de la baie est loin de tout, on y pose quelque chose, le plus différent possible de ses voisins."""
    c = 12.0; n = int(2 * DEMI / c); u = -DEMI + (np.arange(n) + .5) * c; X, Z = np.meshgrid(u, u)
    h = np.array(H[((Z + DEMI) / PAS).astype(int), ((X + DEMI) / PAS).astype(int)]); gy, gx = np.gradient(h, c); pente = np.hypot(gx, gy)
    route = distance_transform_edt(MK[((Z + DEMI) / PAS).astype(int), ((X + DEMI) / PAS).astype(int), 1] < 40) * c
    D = np.full((n, n), 1e9)
    petits = ("voiture", "lampadaire", "reverbere", "banc", "abribus", "poteau", "panneau", "camion", "conteneur", "heliostat", "guerite", "caravane")
    def ajoute(x, z, r=0.0): np.minimum(D, np.maximum(0, np.hypot(X - x, Z - z) - r), out=D)
    vus = set()
    for k, l in objets.items():
        if not k.startswith(petits):
            for o in l:
                q = (int(o[0] // 40), int(o[2] // 40))
                if q not in vus: vus.add(q); ajoute(o[0], o[2])
    for g in P.GRANDS.values(): ajoute(g["p"][0], g["p"][2], 110)
    mer = h < -3; bord = (abs(X) < DEMI - 60) & (abs(Z) < DEMI - 60); lac = h > 0
    seme = []
    for zone_, genres, e in ((lac & (pente < .55) & (route > 26) & bord, GENRES, ecart), (mer & bord, MARINS, ecart_mer)):
        for _ in range(170):
            s = np.where(zone_, D, -1); i = np.unravel_index(np.argmax(s), s.shape)
            if s[i] < e: break
            x, z = float(X[i]), float(Z[i])
            raide = genres is GENRES and pente[i] > .24
            g = max(ESCARPES if raide else genres, key=lambda t: min([np.hypot(x - a, z - b) for q, a, b in seme if q == t] or [3000 + al.uniform(0, 900)]) + al.uniform(0, 160))
            a = al.uniform(0, 6.28)
            if genres is GENRES: pose(g, x, z, a, plat=None if raide else True, force=True); clairieres.append(__import__("shapely").geometry.Point(x, z).buffer(22 if h[i] < 380 else 1))
            else: pose(g, x, z, a, y=dict(coque0=-4.5, coque1=-3.0, orgue0=-6.0).get(g, 0.0) - (5 if g.startswith("arche") else 0), force=True)
            seme.append((g, x, z)); ajoute(x, z)
    t = D[lac]; print("petits lieux", len(seme), "· terre à plus de 150 m :", round(100 * float((t > 150).mean())), "% ; 250 m :", round(100 * float((t > 250).mean()), 1), "%")
    return seme



# ------------------------------------------------------------------ le tissu : tout ce qui est plat est bâti, seules les rues restent ouvertes
import re
BORNES_XZ = [(float(a), float(b)) for a, b in re.findall(r'"p": Vector2\((-?[\d.]+), (-?[\d.]+)\)', (RACINE / 'scripts/baie.gd').read_text())] + [(float(a), float(b)) for a, b in re.findall(r'"relais": Vector2\((-?[\d.]+), (-?[\d.]+)\)', (RACINE / 'scripts/baie.gd').read_text())]
TISSU = {}                                                 # nom -> [x, y, z, cap] : posés par paquets, hors des rangs de l'histoire
RUES = []                                                  # (x0, z0, x1, z1)
RUE = None                                                 # masque des rues
BATI = None                                                # masque des quartiers bâtis (jardins compris)
GENRES_TISSU = {
    "pavillons": dict(p=.30, bv=46, bu=118, ecart=(2.5, 6.5), mods=["maison0", "maison1", "maison2", "maison3", "maison4"], autos=.5),
    "faubourg": dict(p=.26, bv=50, bu=104, ecart=(.6, 3.5), mods=["maison0", "maison3", "immeuble13", "immeuble14", "immeuble15", "immeuble05", "maison1", "immeuble13"], autos=.8),
    "cite": dict(p=.12, bv=58, bu=132, ecart=(5, 12), mods=["immeuble00", "immeuble10", "immeuble11", "immeuble12", "barre1", "immeuble03", "immeuble08", "barre0", "immeuble06", "barre2"], autos=1.0),
    "ateliers": dict(p=.20, bv=88, bu=150, ecart=(5, 11), mods=["entrepot1", "hangar", "halle", "entrepot0", "silo", "grange", "entrepot1", "citernes", "hangar"], autos=.5),
    "fermes": dict(p=.12, bv=64, bu=140, ecart=(6, 13), mods=["grange", "maison2", "silo", "maison4", "grange", "halle", "chateau_eau"], autos=.3),
}


def aplanis(x, z, r, y):
    i0, i1, j0, j1 = (int(np.clip((v + DEMI) / PAS, 0, N - 1)) for v in (x - r - 9, x + r + 12, z - r - 9, z + r + 12))
    X, Z = np.meshgrid(-DEMI + np.arange(i0, i1) * PAS, -DEMI + np.arange(j0, j1) * PAS)
    w = np.clip(1 - (np.hypot(X - x, Z - z) - r) / 8, 0, 1)
    H[j0:j1, i0:i1] = H[j0:j1, i0:i1] * (1 - w) + y * w


def tissu():
    global RUE, BATI
    from scipy.spatial import cKDTree
    from scipy.ndimage import binary_dilation
    g = np.random.default_rng(91)
    gy, gx = np.gradient(H, PAS)
    pente = gaussian_filter(np.hypot(gx, gy), 2.5)
    im = Image.new("L", (N, N)); d = ImageDraw.Draw(im)
    px = lambda q: [((x + DEMI) / PAS, (z + DEMI) / PAS) for x, z in q]
    d.polygon(px([P.polaire(P.RAYONS[0] - 26, a) for a in np.linspace(-89, 1, 80)] + [P.polaire(P.RAYONS[-1] + 26, a) for a in np.linspace(1, -89, 80)]), fill=255)
    for nom in P.PADS:
        x, z, a, b = P.PADS[nom][:4]; d.rectangle(px([(x - a - 12, z - b - 12), (x + a + 12, z + b + 12)]), fill=255)
    d.rectangle(px([(-2520, -1030), (-1380, -880)]), fill=255)                 # la piste
    for e in emprises:
        d.polygon(px(e.buffer(5).exterior.coords), fill=255)
    for e in clairieres:
        d.polygon(px(e.buffer(4).exterior.coords), fill=255)
    for r in ROUTES.values():
        d.line(px([(p[0], p[2]) for p in r["pts"]]), fill=255, width=int((r.get("larg", 8) + 22) / PAS))
    for z_ in ZONES.values():                              # les lignes de jeu des terrains restent ouvertes
        if len(z_["pts"]) > 1:
            d.line(px([(p[0], p[2]) for p in z_["pts"]]), fill=255, width=14)
        if "borne" in z_:
            bx, bz = z_["borne"]; d.ellipse(px([(bx - 26, bz - 26), (bx + 26, bz + 26)]), fill=255)
    for bx, bz in BORNES_XZ:
        d.ellipse(px([(bx - 24, bz - 24), (bx + 24, bz + 24)]), fill=255)
    pris = (np.asarray(im) > 0) | binary_dilation(MK[..., 1] > 40, iterations=3)
    ok = (H > 3.2) & (pente < .21) & ~pris & (np.abs(np.arange(N) * PAS - DEMI)[None, :] < DEMI - 30) & (np.abs(np.arange(N) * PAS - DEMI)[:, None] < DEMI - 30)
    bon = lambda x, z: ok[int((z + DEMI) / PAS), int((x + DEMI) / PAS)]
    # les axes où les rues viennent se brancher : routes au sol, tour de la ville
    ax = Image.new("L", (N, N)); da = ImageDraw.Draw(ax)
    for r in ROUTES.values():
        if r["nom"] in ("autoroute", "rail", "pont"):
            continue
        q = [(p[0], p[2]) for p, h_ in zip(r["pts"], r["haut"]) if not h_]
        da.line(px(q), fill=255, width=1)
    da.line(px([P.polaire(P.RAYONS[-1], a) for a in np.linspace(P.ANGLES[0], P.ANGLES[-1], 200)]), fill=255, width=1)
    for a in (P.ANGLES[0], P.ANGLES[-1]):
        da.line(px([P.polaire(P.RAYONS[0], a), P.polaire(P.RAYONS[-1], a)]), fill=255, width=1)
    daxe = distance_transform_edt(np.asarray(ax) == 0) * PAS
    couloir = (daxe < 34) & (H > 3.2) & (pente < .3) & ~binary_dilation(MK[..., 1] > 40, iterations=3) | (daxe < 6)
    for e in emprises:                                     # jamais à travers un lieu
        pass
    lieu = Image.new("L", (N, N)); dl = ImageDraw.Draw(lieu)
    for e in emprises:
        dl.polygon(px(e.buffer(5).exterior.coords), fill=255)
    for e in clairieres:
        dl.polygon(px(e.buffer(4).exterior.coords), fill=255)
    for nom in P.PADS:
        x, z, a, b = P.PADS[nom][:4]; dl.rectangle(px([(x - a - 12, z - b - 12), (x + a + 12, z + b + 12)]), fill=255)
    couloir &= ~(np.asarray(lieu) > 0)
    passe = ok | couloir
    # les quartiers : un semis de centres, chacun son genre et son orientation
    pas = 400.0
    u = np.arange(-DEMI + pas / 2, DEMI, pas)
    S = np.array([(x + g.uniform(-130, 130), z + g.uniform(-130, 130)) for x in u for z in u])
    arbre = cKDTree(S)
    noms = list(GENRES_TISSU); poids = np.array([GENRES_TISSU[n]["p"] for n in noms])
    rue = Image.new("L", (N, N)); dr = ImageDraw.Draw(rue)
    nb = 0
    for k, (sx, sz) in enumerate(S):
        if not (abs(sx) < DEMI and abs(sz) < DEMI) or sol(sx, sz) < -6:
            continue
        haut, bois = sol(sx, sz), MK[int((sz + DEMI) / PAS), int((sx + DEMI) / PAS), 0] / 255
        w = poids * np.array([1.3 if haut > 140 else 1, 1, .2 if haut > 160 else 1.2, .4 if haut > 200 else 1.2, 1.6 if bois > .3 or haut > 200 else .8]); w /= w.sum()
        T = GENRES_TISSU[noms[g.choice(len(noms), p=w)]]
        th = g.uniform(0, math.pi)
        U, V = np.array([math.cos(th), math.sin(th)]), np.array([-math.sin(th), math.cos(th)])
        def ici(x, z):                                      # dans le quartier, à 9 m au moins de sa limite
            if not bon(x, z):
                return False
            (d1, d2), (k1, k2) = arbre.query((x, z), k=2)
            return k1 == k and (d2 * d2 - d1 * d1) / (2 * math.hypot(*(S[k1] - S[k2]))) > 9.0
        O = np.array([sx, sz])
        R = 380
        for kv in range(-int(R / T["bv"]), int(R / T["bv"]) + 1):            # les rues, puis leurs deux rangées
            v0 = kv * T["bv"]
            RUES.extend(balaye(O + V * v0, U, R, k, arbre, S, passe, daxe, 0))
            for s in (1, -1):
                a = math.pi - th if s > 0 else -th
                uu = -R + g.uniform(0, 8)
                while uu < R:
                    n = T["mods"][g.integers(len(T["mods"]))]
                    i = infos(n); (x0, _, z0), (x1, _, z1) = i["min"], i["max"]
                    wd = x1 - x0
                    uc = uu + wd / 2
                    if abs(((uc + T["bu"] / 2) % T["bu"]) - T["bu"] / 2) < wd / 2 + 5.5:      # une rue de traverse
                        uu += 6; continue
                    vc = v0 + s * (5.6 + z1 + (0 if n.startswith(("maison", "immeuble")) else 2.5))
                    if abs(vc - v0) + (-z0) > T["bv"] / 2 - 1.2:
                        uu += 6; continue
                    c = np.array([sx, sz]) + U * (uc - (x0 + x1) / 2 * (1 if s < 0 else -1)) + V * vc
                    coins = [np.array([sx, sz]) + U * (uu + f * wd) + V * (v0 + s * (5.6 + h_)) for f in (0, .5, 1) for h_ in (0, (z1 - z0) / 2, z1 - z0)]
                    if not all(abs(q[0]) < DEMI - 40 and abs(q[1]) < DEMI - 40 and ici(*q) for q in coins):
                        uu += 6; continue
                    e = emprise(n, c[0], c[1], a, .4)
                    if any(e.intersects(o) for o in _proches(e)):
                        uu += 6; continue
                    _ajoute(e)
                    y = float(np.median([sol(*q) for q in coins]))
                    aplanis(c[0], c[1], max(wd, z1 - z0) * .56, y)
                    TISSU.setdefault(n, []).append([round(float(v), 2) for v in (c[0], y + .12, c[1], a % (2 * math.pi))])
                    nb += 1
                    if g.random() < T["autos"] * .5:                                   # une auto devant la porte, ou dans la cour
                        q = np.array([sx, sz]) + U * (uc + g.uniform(-wd / 3, wd / 3)) + V * (v0 + s * g.uniform(2.3, 3.2))
                        if ici(*q):
                            TISSU.setdefault(f"voiture{g.integers(8)}", []).append([round(float(v), 2) for v in (q[0], sol(*q) + .1, q[1], (th + math.pi / 2 + g.normal(0, .12) + math.pi * g.integers(2)) % (2 * math.pi))])
                    uu += wd + g.uniform(*T["ecart"])
        for ku in range(-int(R / T["bu"]), int(R / T["bu"]) + 2):            # rues de traverse
            RUES.extend(balaye(O + U * (ku - .5) * T["bu"], V, R, k, arbre, S, passe, daxe, 1))
    # un boulevard sur chaque limite entre deux quartiers : toutes les rues y débouchent
    from scipy.spatial import Voronoi
    vor = Voronoi(S)
    for (ka, kb), (va, vb) in zip(vor.ridge_points, vor.ridge_vertices):
        if va < 0 or vb < 0:
            continue
        A_, B_ = vor.vertices[va], vor.vertices[vb]
        L = math.hypot(*(B_ - A_))
        if L < 12:
            continue
        run = None
        for t in np.r_[np.arange(0, L, 6.0), L]:
            p = A_ + (B_ - A_) * t / L
            if abs(p[0]) < DEMI - 40 and abs(p[1]) < DEMI - 40 and passe[int((p[1] + DEMI) / PAS), int((p[0] + DEMI) / PAS)]:
                run = run or [p]; fin = p
            elif run:
                if math.hypot(*(fin - run[0])) > 20: RUES.append((*run[0], *fin, 2))
                run = None
        if run and math.hypot(*(fin - run[0])) > 20: RUES.append((*run[0], *fin, 2))
    for x0, z0, x1, z1, g_ in RUES:
        dr.line(px([(x0, z0), (x1, z1)]), fill=255, width=4 if g_ == 2 else 3)
        L = math.hypot(x1 - x0, z1 - z0)
        if L > 30:                                          # réverbères
            dx, dz = (x1 - x0) / L, (z1 - z0) / L
            for t in np.arange(g.uniform(8, 30), L - 6, 42.0):
                q = (x0 + dx * t - dz * 4.7, z0 + dz * t + dx * 4.7)
                e = Polygon([(q[0] - 1, q[1] - 1), (q[0] + 1, q[1] - 1), (q[0] + 1, q[1] + 1), (q[0] - 1, q[1] + 1)])
                if bon(*q) and not any(e.intersects(o) for o in _proches(e)):
                    TISSU.setdefault("lampadaire" if g.random() < .7 else "poteau", []).append([round(float(v), 2) for v in (q[0], sol(*q), q[1], (math.atan2(-dz, -dx) + math.pi / 2) % (2 * math.pi))])
    RUE = (np.asarray(rue) > 0) & (ok | (couloir & (daxe > 5)))
    w = gaussian_filter(RUE.astype(np.float32), .8)        # la chaussée ne penche pas en travers
    H[:] = H * (1 - w) + gaussian_filter(H, 2.2) * w
    BATI = binary_dilation(RUE, iterations=9) & ok
    print("tissu", nb, "bâtiments,", len(RUES), "rues, %.1f km² bâtis" % (BATI.sum() * PAS * PAS / 1e6), {n: len(l) for n, l in TISSU.items()})


def balaye(o, d, R, k, arbre, S, passe, daxe, genre):
    """Les tronçons d'une rue droite dans le quartier k : chacun va jusqu'à la limite du quartier, ou jusqu'à l'axe de la route qu'il rejoint."""
    def bout(dedans, dehors):
        p, q = o + d * dedans, o + d * dehors
        k2 = arbre.query(q)[1]
        if k2 != k:                                         # pile sur la médiatrice
            a, b = S[k], S[k2]
            den = 2 * np.dot(q - p, b - a)
            if abs(den) > 1e-6:
                t = (np.dot(b, b) - np.dot(a, a) - 2 * np.dot(p, b - a)) / den
                if 0 <= t <= 1:
                    return dedans + (dehors - dedans) * t
        return dedans
    g = lambda u: (int((o[1] + d[1] * u + DEMI) / PAS), int((o[0] + d[0] * u + DEMI) / PAS))
    def vaut(u):
        p = o + d * u
        return abs(p[0]) < DEMI - 40 and abs(p[1]) < DEMI - 40 and passe[g(u)] and arbre.query(p)[1] == k
    us = np.arange(-R, R + 6, 6.0)
    v = [vaut(u) for u in us]
    out, i = [], 0
    while i < len(us):
        if not v[i]:
            i += 1; continue
        j = i
        while j + 1 < len(us) and v[j + 1]:
            j += 1
        a, b = us[i], us[j]
        for cote in (0, 1):                                 # un bout dans le couloir d'une route : il s'arrête sur l'axe
            e = a if cote == 0 else b
            pas = 3.0 if cote == 0 else -3.0
            if daxe[g(e)] < 34:
                c = [e + pas * n for n in range(0, 14) if a <= e + pas * n <= b]
                m = min(c, key=lambda u: daxe[g(u)])
                if daxe[g(m)] < 7: e = m
            elif cote == 0 and i > 0:
                e = bout(a, us[i - 1])
            elif cote == 1 and j + 1 < len(us):
                e = bout(b, us[j + 1])
            if cote == 0: a = e
            else: b = e
        if b - a > 14:
            out.append((*(o + d * a), *(o + d * b), genre))
        i = j + 1
    return out


RELAIS = [(-1180, 60), (150, 1010), (420, 380), (-330, -1130), (1520, 520), (-500, -1580), (1000, -400), (2080, -1840), (900, -2470), (-1750, -930), (1330, 1560), (2420, 1660), (300, 900), (-1330, -470)]


def village(x, z, r, n, y, clocher):
    if clocher:
        pose("eglise", x + 30, z - 30, 2.4, y=y, plat=y); pose("fontaine", x - 6, z + 6, 0, y=y); pose("station_essence", x - 90, z + 60, 1.2, y=y)
    else:
        pose("fontaine", x + 12, z + 4, 0, y=y); pose("halle", x - 34, z - 40, .3, y=y)
    k = 0
    for _ in range(900):
        a, d = al.uniform(0, 6.3), r * math.sqrt(al.uniform(.06, 1))
        u, v = x + d * math.cos(a) * 1.1, z + d * math.sin(a) * .85
        if lit_route(u, v) > .02:
            continue
        m = f"maison{al.integers(5)}" if al.random() < .8 else ("immeuble13", "immeuble15", "grange")[al.integers(3)]
        if pose(m, u, v, round(al.uniform(0, 4)) * math.pi / 2 + a * .1, y=y, marge=2.0):
            k += 1
            arbres.append((u + 9, v + 8, ("chene1", "platane", "bouleau", "buisson1")[al.integers(4)], al.uniform(.6, 1)))
            if al.random() < .4:
                pose(f"voiture{al.integers(8)}", u - 10, v + 3, al.uniform(0, 6), y=y)
        if k >= n:
            break


def lit_route(x, z):
    return MK[int((z + DEMI) / PAS), int((x + DEMI) / PAS), 1] / 255


# ------------------------------------------------------------------ campagne : autoroute, routes, lignes
def le_long(nom, d0, pas):
    q = np.array(ROUTES[nom]["pts"])
    s = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(q, axis=0), axis=1))])
    for x in np.arange(d0, s[-1] - 2, pas):
        i = min(np.searchsorted(s, x), len(q) - 1)
        i = max(i, 1)
        t = (x - s[i - 1]) / (s[i] - s[i - 1])
        p = q[i - 1] * (1 - t) + q[i] * t
        yield p, norme(q[i] - q[i - 1]), x


def campagne():
    # l'exode : l'autoroute figée, toutes les voitures tournées vers la sortie (est)
    for p, d, s in le_long("autoroute", 10, 7.2):
        dens = .62 * math.exp(-(s / 1500) ** 2) + .16
        n = np.array([-d[2], 0, d[0]])
        for v in (-7.6, -4.2, 3.6, 7.0):
            if al.random() < dens * (1 if v > 0 else .8):
                q = p + n * (v + al.normal(0, .2))
                pose(f"voiture{al.integers(8)}" if al.random() < .9 else ("camion0", "autobus", "camion1")[al.integers(3)], q[0], q[2], math.atan2(-d[0], -d[2]) + al.normal(0, .06), y=q[1] + .16)
    for k, (p, d, s) in enumerate(le_long("autoroute", 700, 1150)):
        pose("panneau_auto", p[0], p[2], math.atan2(-d[0], -d[2]), y=p[1] + .1, libre=True)
    haut = ROUTES["autoroute"]["haut"]
    for p, d, s in le_long("autoroute", 24, 48):
        h = p[1] - sol(p[0], p[2])
        if h > 4.5:
            objets.setdefault("pile", []).append([round(float(v), 3) for v in (p[0], p[1] - 1.0, p[2], math.atan2(-d[2], d[0]) , 1, 1, 1, 1)])
    for nom in ("cote_ouest", "aerodrome", "saint_loup", "val_noir", "combe", "est", "barrage", "observatoire", "mirage", "port", "sanatorium", "pont"):
        w = ROUTES[nom]["larg"] / 2
        for p, d, s in le_long(nom, 30, 9):
            n = np.array([-d[2], 0, d[0]])
            if al.random() < .035:
                q = p + n * al.uniform(-w + 1.2, w - 1.2)
                pose(f"voiture{al.integers(8)}", q[0], q[2], math.atan2(d[0], d[2]) + al.normal(0, .5), y=q[1] + .1)
    for nom in ("cote_ouest", "aerodrome", "val_noir", "combe", "est", "saint_loup"):
        w = ROUTES[nom]["larg"] / 2 + 3.2
        prec = None
        for p, d, s in le_long(nom, 14, 38):
            n = np.array([-d[2], 0, d[0]])
            q = p + n * w
            y = sol(q[0], q[2])
            if lit_route(q[0], q[2]) > .6 and nom == "val_noir":
                prec = None
                continue
            ok = pose("poteau", q[0], q[2], math.atan2(d[0], d[2]), y=y, marge=-.5)
            if ok and prec is not None and np.linalg.norm(q - prec[0]) < 55:
                for k in (-1.1, 0, 1.1):
                    cables.append((prec[0] + prec[1] * k + (0, prec[2] + 8.35 - prec[0][1], 0), q + n * k + (0, y + 8.35 - q[1], 0), .05 if al.random() > .04 else None))
            prec = (q, n, y) if ok else None
    # ligne à haute tension : du barrage à Val-Noir, puis vers la ville
    pts = [(2130, -1720), (2230, -1380), (2210, -1040), (2170, -700), (2120, -360), (2060, -20), (1990, 320), (1900, 590)]
    prec = None
    for i, (x, z) in enumerate(pts):
        d = norme(np.array(pts[min(i + 1, len(pts) - 1)], float) - pts[max(i - 1, 0)])
        n = np.array([-d[1], 0, d[0]])
        pose("pylone", x, z, math.atan2(d[0], d[1]), plat=True, force=True)
        b = np.array([x, sol(x, z), z])
        if prec is not None:
            for u, h in ((-7.6, 24), (7.6, 24), (-6.2, 31), (6.2, 31)):
                cables.append((prec[0] + prec[1] * u + (0, h, 0), b + n * u + (0, h, 0), .06, 9))
        prec = (b, n)
    # trains arrêtés sur le rail
    for s0, k in ((60, 5), (1500, 6), (2700, 4)):
        for i, (p, d, s) in enumerate(le_long("rail", s0, 1)):
            if i % 23 == 0 and i // 23 < k:
                pose(f"wagon{0 if i // 23 < 3 and s0 != 60 else 2 + (i // 23) % 2}", p[0], p[2], math.atan2(d[0], d[2]), y=p[1] + .32)


cables = []
arbres = []                                                 # x, z, espèce, échelle (True : sur trottoir)
ESPECES = ["sapin0", "sapin1", "chene0", "chene1", "pin", "bouleau", "platane", "palmier", "mort", "buisson0", "buisson1", "buisson2"]


# ------------------------------------------------------------------ voies
def voies():
    """Chaussées, trottoirs, autoroute, rail et câbles, taillés par carrés de 384 m."""
    M = Module(7)
    M.densite = 1
    asph, bet, blanc = Mat("beton_sol", "gravats", .25, (.72, .72, .76)), Mat("beton", "mousse", .3, (1.05, 1.03, .98)), Mat("peinture", "asphalte", .40, (1.08, 1.06, 1.0))
    pav = Mat("paves", "mousse", .3, (1.05, 1.02, .98))
    y = lambda q: sols([q])[0]
    def bande(pts, n, u0, u1, m, dy=0.0, col=False, pas=4):
        """Ruban entre les décalages u0 et u1 (droite)."""
        for i in range(len(pts) - 1):
            a, b = pts[i], pts[i + 1]
            M.quad(a + n[i] * u1 + (0, dy, 0), a + n[i] * u0 + (0, dy, 0), b + n[i + 1] * u0 + (0, dy, 0), b + n[i + 1] * u1 + (0, dy, 0), m, 9, collision=col, inverse=True)
    def normales(q):
        d = np.gradient(q, axis=0); d[:, 1] = 0
        d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
        return np.stack([-d[:, 2], 0 * d[:, 0], d[:, 0]], 1)
    # ville : anneaux et avenues
    for i, r in enumerate(P.RAYONS):
        w = larg_rayon(i)
        l = r * math.radians(P.ANGLES[-1] - P.ANGLES[0])
        aa = np.linspace(P.ANGLES[0] - math.degrees(5 / r), P.ANGLES[-1] + math.degrees(5 / r), int(l / 5) + 3)
        for u0, u1 in ((-w, 0), (0, w)):
            for a, b in zip(aa, aa[1:]):
                q = [P.polaire(r + u, t) for t, u in ((a, u0), (b, u0), (b, u1), (a, u1))]
                h = sols(q) + .07
                M.quad(*[(x, k, z) for (x, z), k in zip(q, h)], asph if i not in (1, 2) else pav, 9)
        for s in np.arange(4, l, 7.0):                       # lignes et passages piétons
            a = P.ANGLES[0] + math.degrees(s / r)
            if min(abs(a - b) for b in P.ANGLES) * math.radians(1) * r < larg_angle(4) + 7 or i in (1, 2):
                continue
            for u in ((-3.2, 0, 3.2) if i == 0 else (0,)):
                q = [P.polaire(r + u + v, a + math.degrees(k / r)) for k, v in ((0, -.08), (3, -.08), (3, .08), (0, .08))]
                M.quad(*[(x, k, z) for (x, z), k in zip(q, sols(q) + .088)], blanc, 9)
    for j, a in enumerate(P.ANGLES):
        w = larg_angle(j)
        for i in range(len(P.RAYONS) - 1):
            r0, r1 = P.RAYONS[i] + larg_rayon(i), P.RAYONS[i + 1] - larg_rayon(i + 1)
            rr = np.linspace(r0, r1, int((r1 - r0) / 5) + 1)
            g = lambda r, u: P.polaire(r, a + math.degrees(u / r))
            for u0, u1 in ((-w, 0), (0, w)):
                for ra, rb in zip(rr, rr[1:]):
                    q = [g(ra, u0), g(rb, u0), g(rb, u1), g(ra, u1)]
                    M.quad(*[(x, k, z) for (x, z), k in zip(q, sols(q) + .07)], asph if i not in (0, 1) else pav, 9, inverse=True)
            for rc in (r0 + 3, r1 - 6):                      # passages piétons
                for u in np.arange(-w + .8, w - .6, 1.1):
                    q = [g(rc, u), g(rc + 3, u), g(rc + 3, u + .55), g(rc, u + .55)]
                    M.quad(*[(x, k, z) for (x, z), k in zip(q, sols(q) + .088)], blanc, 9, inverse=True)
    for i in range(len(P.RAYONS) - 1):
        for j in range(len(P.ANGLES) - 1):
            e, d = (sum((list(s) for s in bord(i, j, k)), []) for k in (0.0, TROT))
            n = len(e)
            for k in range(n):
                a, b, c, f = e[k], e[(k + 1) % n], d[(k + 1) % n], d[k]
                ha, hb, hc, hf = sols([a, b, c, f]) + .2
                M.quad((a[0], ha, a[1]), (b[0], hb, b[1]), (c[0], hc, c[1]), (f[0], hf, f[1]), Mat("beton_sol", "mousse", .3), 9)
                M.quad((a[0], ha - .4, a[1]), (b[0], hb - .4, b[1]), (b[0], hb, b[1]), (a[0], ha, a[1]), bet, 9)
    # digue du front de mer
    r = P.RAYONS[0] - larg_rayon(0) - 4
    aa = np.linspace(-88, 0, 180)
    for a, b in zip(aa, aa[1:]):
        p, q = P.polaire(r, a), P.polaire(r, b)
        p2, q2 = P.polaire(r + 4, a), P.polaire(r + 4, b)
        h, k = sols([p2, q2]) + .22
        M.quad((p[0], h, p[1]), (q[0], k, q[1]), (q2[0], k, q2[1]), (p2[0], h, p2[1]), Mat("beton_sol", "mousse", .25), 9)
        M.quad((p[0], h - 5, p[1]), (q[0], k - 5, q[1]), (q[0], k, q[1]), (p[0], h, p[1]), Mat("pierre", "mousse", .35), 4)
        M.poutre((p[0], h + 1.0, p[1]), (q[0], k + 1.0, q[1]), .05, .05, Mat("metal", "rouille", .4, (.9, 1.05, 1.05)), pas=20)
        M.poutre((p[0], h, p[1]), (p[0], h + 1.0, p[1]), .05, .05, Mat("metal", "rouille", .4, (.9, 1.05, 1.05)), (1, 0, 0), 20)
    def Q(*a, inverse=False, **k):                           # les rubans tournent dans l'autre sens
        M.quad(*a, inverse=not inverse, **k)
    # routes de campagne
    for nom, ro in ROUTES.items():
        q = np.array(ro["pts"])
        n = normales(q)
        w = ro["larg"] / 2
        hau = np.array(ro["haut"], bool)
        if nom == "rail":
            r = Mat("rouille", "metal", .3)
            bande(q[::2], n[::2], -2.6, 2.6, Mat("gravats", "herbe", .42), .10)
            for u in (-.75, .75):
                for i in range(0, len(q) - 2, 2):
                    M.poutre(q[i] + n[i] * u + (0, .33, 0), q[i + 2] + n[i + 2] * u + (0, .33, 0), .08, .14, r, pas=20)
            for p, d, s in le_long("rail", 0, 1.3):
                M.boite((p[0], p[1] + .16, p[2]), (2.5, .16, .28), Mat("planches", "gravats", .3, (.7, .62, .55)), rot_y(math.atan2(d[0], d[2])), 9, faces="xXYzZ", collision=False)
            for i in range(0, len(q) - 2, 2):                # viaduc de pierre
                if hau[i] or hau[i + 2]:
                    a, b = q[i], q[i + 2]
                    for s in (-1, 1):
                        Q(*[(a if k in (0, 3) else b) + (n[i] if k in (0, 3) else n[i + 2]) * s * 2.8 + (0, (-3.0 if k < 2 else .9), 0) for k in range(4)], Mat("pierre", "mousse", .3), 4, inverse=s > 0)
                        Q(*[(a if k in (0, 3) else b) + (n[i] if k in (0, 3) else n[i + 2]) * s * 2.5 + (0, (0 if k < 2 else .9), 0) for k in range(4)], Mat("pierre", "mousse", .3), 4, inverse=s < 0)
                    Q(a - n[i] * 2.8 - (0, 3, 0), a + n[i] * 2.8 - (0, 3, 0), b + n[i + 2] * 2.8 - (0, 3, 0), b - n[i + 2] * 2.8 - (0, 3, 0), Mat("pierre", "mousse", .3, (.6, .58, .55)), 4)
                    Q(a + n[i] * 2.8, a - n[i] * 2.8, b - n[i + 2] * 2.8, b + n[i + 2] * 2.8, Mat("gravats"), 9)
            for p, d, s in le_long("rail", 5, 16):
                h = p[1] - sol(p[0], p[2])
                if h > 5:
                    R = rot_y(math.atan2(d[0], d[2]))
                    M.boite((p[0], p[1] - h / 2 - 2.2, p[2]), (5.6, h + 1.4, 2.4), Mat("pierre", "mousse", .35), R, 4)
                    for k in range(8):                       # arches
                        a0, a1 = k * math.pi / 8, (k + 1) * math.pi / 8
                        c = [np.array([p[0], p[1], p[2]]) + np.array(d) * (8 - 6.8 * math.cos(t)) + (0, -9.4 + 6.4 * math.sin(t) - 0, 0) for t in (a0, a1)]
                        nn = np.array([-d[2], 0, d[0]]) * 2.8
                        if h > 12:
                            Q(c[0] + nn, c[0] - nn, c[1] - nn, c[1] + nn, Mat("pierre", "mousse", .3, (.6, .58, .55)), 9, inverse=True)
                            for s_ in (-1, 1):
                                t0, t1 = (np.array([x[0], p[1] - 2.9, x[2]]) for x in c)
                                Q(c[0] + nn * s_, c[1] + nn * s_, t1 + nn * s_, t0 + nn * s_, Mat("pierre", "mousse", .3), 9, inverse=s_ > 0)
            continue
        if nom == "autoroute":
            pts, nn = q[::2], n[::2]
            ha = hau[::2]
            for s in (-1, 1):
                bande(pts, nn, min(s * .8, s * w), max(s * .8, s * w), asph, .09)
                for k, (u, c) in enumerate(((s * 1.6, True), (s * 9.4, True), (s * 5.6, False))):
                    for i in range(len(pts) - 1):
                        if c or i % 2:
                            a, b = pts[i] + nn[i] * u, pts[i + 1] + nn[i + 1] * u
                            if not c:
                                b = a + (b - a) * .5
                            Q(a + nn[i] * .09, a - nn[i] * .09, b - nn[i] * .09, b + nn[i] * .09, blanc, 20) if False else Q(a + nn[i] * .09 + (0, .108, 0), a - nn[i] * .09 + (0, .108, 0), b - nn[i] * .09 + (0, .108, 0), b + nn[i] * .09 + (0, .108, 0), blanc, 20)
            for i in range(len(pts) - 1):                    # séparateur, glissières, tablier
                M.poutre(pts[i] + (0, .5, 0), pts[i + 1] + (0, .5, 0), .5, .9, bet, pas=20)
                pont = ha[i] or ha[i + 1]
                for s in (-1, 1):
                    a, b = pts[i] + nn[i] * s * (w + .1), pts[i + 1] + nn[i + 1] * s * (w + .1)
                    if pont:
                        M.poutre(a + (0, -.1, 0), b + (0, -.1, 0), .5, 2.3, bet, pas=20)
                    else:
                        M.poutre(a + (0, .62, 0), b + (0, .62, 0), .06, .32, Mat("metal", "rouille", .4), pas=20)
                        M.poutre(a - (0, .2, 0), a + (0, .7, 0), .1, .14, Mat("metal", "rouille", .5), (1, 0, 0), 20)
                if pont:
                    a, b = pts[i] - (0, 1.0, 0), pts[i + 1] - (0, 1.0, 0)
                    Q(a - nn[i] * w, a + nn[i] * w, b + nn[i + 1] * w, b - nn[i + 1] * w, bet, 11)
                    Q(pts[i] + nn[i] * w + (0, .08, 0), pts[i] - nn[i] * w + (0, .08, 0), pts[i + 1] - nn[i + 1] * w + (0, .08, 0), pts[i + 1] + nn[i + 1] * w + (0, .08, 0), asph, 11, collision=True)
            continue
        if nom == "pont":                                    # le pont suspendu est un module
            (x0, z0), (x1, z1) = P.PONT
            L2 = (x1 - x0) ** 2 + (z1 - z0) ** 2
            t = ((q[:, 0] - x0) * (x1 - x0) + (q[:, 2] - z0) * (z1 - z0)) / L2
            ok = (t < .0) | (t > 1.0)
        else:
            ok = np.ones(len(q), bool)
        m = Mat("asphalte", "herbe" if nom in ("sanatorium", "saint_loup", "observatoire", "barrage", "combe") else "gravats", .30, (1.45, 1.43, 1.42))
        m = Mat("beton_sol", "herbe" if nom in ("sanatorium", "saint_loup", "observatoire", "barrage", "combe") else "gravats", .28, (.76, .75, .77))
        for i in range(len(q) - 1):
            if not (ok[i] and ok[i + 1]):
                continue
            a, b = q[i], q[i + 1]
            for u0, u1 in ((-w, 0), (0, w)):
                Q(a + n[i] * u1 + (0, .10, 0), a + n[i] * u0 + (0, .10, 0), b + n[i + 1] * u0 + (0, .10, 0), b + n[i + 1] * u1 + (0, .10, 0), m, 9)
            if i % 3 == 0 and nom not in ("sanatorium", "observatoire"):
                e = a + (b - a) * .75
                Q(a + n[i] * .07 + (0, .118, 0), a - n[i] * .07 + (0, .118, 0), e - n[i] * .07 + (0, .118, 0), e + n[i] * .07 + (0, .118, 0), blanc, 9)
            if hau[i] and nom == "pont":
                h = a[1] - sol(a[0], a[2])
                for s in (-1, 1):
                    M.poutre(a + n[i] * s * w - (0, .1, 0), b + n[i + 1] * s * w - (0, .1, 0), .5, 2.4, bet, pas=20)
                Q(a - n[i] * w - (0, 1, 0), a + n[i] * w - (0, 1, 0), b + n[i + 1] * w - (0, 1, 0), b - n[i + 1] * w - (0, 1, 0), bet, 9)
                if i % 8 == 0 and h > 4:
                    M.boite(a - (0, h / 2 + .8, 0), (7, h, 1.6), bet, rot_y(math.atan2(-(q[i + 1] - a)[2] * -1 * 0 + (q[i + 1] - a)[0], (q[i + 1] - a)[2])), 5)
    # rues des faubourgs, boulevards entre les quartiers
    rue_m, boul_m = Mat("beton_sol", "gravats", .28, (.84, .83, .82)), Mat("beton_sol", "gravats", .25, (.72, .72, .76))
    long = 0.0
    for k, (x0, z0, x1, z1, g_) in enumerate(RUES):
        L = math.hypot(x1 - x0, z1 - z0)
        long += L
        nseg = max(1, int(round(L / 8)))
        t = np.linspace(0, 1, nseg + 1)
        q = np.stack([x0 + (x1 - x0) * t, z0 + (z1 - z0) * t], 1)
        d = np.array([x1 - x0, z1 - z0]) / L; nn = np.array([-d[1], d[0]])
        w = 4.0 if g_ == 2 else 3.0
        yy = np.maximum.reduce([sols(q + nn * u) for u in (-w, -w / 2, 0, w / 2, w)]) + (.05, .062, .074)[g_] + (k % 3) * .004
        P3 = lambda i, u, e=0.0: np.array([q[i, 0] + nn[0] * u, yy[i] + e, q[i, 1] + nn[1] * u])
        for i in range(nseg):
            M.quad(P3(i, w), P3(i, -w), P3(i + 1, -w), P3(i + 1, w), boul_m if g_ == 2 else rue_m, 9, inverse=True)
            if g_ == 2 and i % 2 == 0:                       # ligne discontinue des boulevards
                a, b = P3(i, 0, .014), (P3(i, 0, .014) + P3(i + 1, 0, .014)) / 2
                n3 = np.array([nn[0], 0, nn[1]]) * .07
                M.quad(a + n3, a - n3, b - n3, b + n3, blanc, 9, inverse=True)
    print("rues : %.0f km de chaussée" % (long / 1000))
    # piste de l'aérodrome
    X, Z, y0 = -1950, -1000, 46.0
    for i in range(110):
        x = X - 540 + i * 9.8
        for z0, z1 in ((0, 11), (11, 22), (22, 33)):
            M.quad((x, y0 + .08, Z + 30 + z1), (x + 9.8, y0 + .08, Z + 30 + z1), (x + 9.8, y0 + .08, Z + 30 + z0), (x, y0 + .08, Z + 30 + z0), asph, 11)
        if i % 3 == 0:
            M.quad((x, y0 + .1, Z + 47), (x + 6, y0 + .1, Z + 47), (x + 6, y0 + .1, Z + 46), (x, y0 + .1, Z + 46), blanc, 11)
    M.quad((X - 330, y0 + .06, Z - 20), (X + 150, y0 + .06, Z - 20), (X + 150, y0 + .06, Z - 66), (X - 330, y0 + .06, Z - 66), Mat("beton_sol", "herbe", .42), 8)
    for x in (-300, 120):
        M.quad((X + x, y0 + .07, Z + 30), (X + x + 14, y0 + .07, Z + 30), (X + x + 14, y0 + .07, Z - 20), (X + x, y0 + .07, Z - 20), asph, 8)
    # quais du port
    for (x0, z0, x1, z1, yq) in ((60 - 180, 1240 - 255, 60 + 178, 1240 + 252, 3.2), (560 - 112, 1800 - 60, 560 + 112, 1800 + 92, 3.0)):
        for a, b in (((x0, z1), (x1, z1)), ((x1, z0), (x0, z0)), ((x0, z0), (x0, z1)), ((x1, z1), (x1, z0))):
            a, b = np.array([a[0], yq, a[1]], float), np.array([b[0], yq, b[1]], float)
            nb = int(np.linalg.norm(b - a) / 8)
            for k in range(nb):
                p, q = a + (b - a) * k / nb, a + (b - a) * (k + 1) / nb
                if min(sol(p[0], p[2]), sol(q[0], q[2])) > yq + 2:
                    continue
                M.quad(p - (0, 9, 0), q - (0, 9, 0), q + (0, .15, 0), p + (0, .15, 0), Mat("beton", "mousse", .45), 4, collision=True)
                d = norme(np.cross(q - p, (0, 1, 0)))
                M.quad(p + (0, .15, 0), q + (0, .15, 0), q - d * 7 + (0, .1, 0), p - d * 7 + (0, .1, 0), Mat("beton_sol", "gravats", .3), 8)
    for i in range(12):
        for j in range(16):
            x, z = 60 - 172 + i * 28.6, 1240 - 246 + j * 30.6
            M.quad((x, 3.27, z + 30.6), (x + 28.6, 3.27, z + 30.6), (x + 28.6, 3.27, z), (x, 3.27, z), Mat("beton_sol", "gravats", .36), 10)
    import zones
    zones.ruban(M, PISTE, 11.0, Mat("asphalte", "gravats", .2, (.9, .9, .95)), .35, .0, Mat("peinture", "asphalte", .4, (.95, .4, .34)), 8)
    for c in cables:
        a, b, r = c[:3]
        if r is None:
            continue
        f = c[3] if len(c) > 3 else 1.1
        n = 14 if len(c) > 3 else 7
        t = np.linspace(0, 1, n)[:, None]
        q = a * (1 - t) + b * t
        q[:, 1] -= f * 4 * (t * (1 - t))[:, 0]
        M.tube(list(q), r * .6, Mat("metal", t=(.18, .18, .19)), 4, pas=99, collision=True)
    return M


# ------------------------------------------------------------------ arbres sauvages
def forets():
    champs = np.fromfile("/tmp/pc/champs.bin", np.uint8).reshape(N, N) / 255
    F = MK[..., 0] / 255
    occ = Image.new("L", (N, N)); d = ImageDraw.Draw(occ)
    for g in emprises:
        d.polygon([((x + DEMI) / PAS, (z + DEMI) / PAS) for x, z in g.buffer(2).exterior.coords], fill=255)
    for g in clairieres:
        d.polygon([((x + DEMI) / PAS, (z + DEMI) / PAS) for x, z in g.exterior.coords], fill=255)
    occ = np.asarray(occ) > 0
    libre = ~occ & (MK[..., 1] < 40) & (MK[..., 3] > 0) & (H > 3.2) & ~RUE
    gy, gx = np.gradient(H, PAS)
    pente = np.hypot(gx, gy)
    g = gaussian_filter(al.standard_normal((N, N)).astype(np.float32), 14); g /= g.std()
    g2 = gaussian_filter(al.standard_normal((N, N)).astype(np.float32), 40); g2 /= g2.std()
    out = []
    pas = 5.2                                                # grille tremblée
    u = np.arange(-DEMI + 4, DEMI - 4, pas)
    X, Z = np.meshgrid(u, u)
    X = X + al.uniform(-2.3, 2.3, X.shape); Z = Z + al.uniform(-2.3, 2.3, Z.shape)
    ix = ((X + DEMI) / PAS).astype(int).clip(0, N - 1); iz = ((Z + DEMI) / PAS).astype(int).clip(0, N - 1)
    dens = np.clip((F[iz, ix] - .30) * 1.5, 0, .85); h_ = H[iz, ix]
    ville = MK[iz, ix, 2] / 255
    epars = .012 * (1 - champs[iz, ix]) * (ville < .3) * (pente[iz, ix] < .8) * (H[iz, ix] < 380)
    jardin = BATI[iz, ix] & ~RUE[iz, ix]
    epars = np.where(jardin, .075, epars)
    # hors des quartiers : des bois par taches et sur les pentes raides, ailleurs un bocage de prés clos de haies
    bosquet = ((g2 > 1.15) | (pente > .85)) & ~BATI & (H > 3.2) & (H < 430) & (pente < 1.1)
    gh = gaussian_filter(al.standard_normal((N, N)).astype(np.float32), 9); gh /= gh.std()
    uu = (np.arange(N) * PAS)[None, :] + gh * 26; vv = (np.arange(N) * PAS)[:, None] + np.roll(gh, 300, 1) * 26
    haie = (np.minimum(np.abs((uu / 170) % 1 - .5), np.abs((vv / 125) % 1 - .5)) < .028) & ~bosquet & ~BATI & (H > 3.2) & (pente < .55) & (MK[..., 2] < 60)
    raide = bosquet[iz, ix]
    dens = np.where(jardin, 0, np.where(raide, np.maximum(dens, .62 - .25 * np.clip((h_ - 300) / 130, 0, 1)), 0))          # les haies sont plantées par biomes.py
    MK[..., 0] = np.clip(gaussian_filter(bosquet.astype(np.float32), 1.5) * 215, 0, 255).astype(np.uint8)
    hasard = al.random(X.shape)
    foret = hasard < dens
    seul = ~foret & (hasard < dens + epars * 3)
    bois = (foret | seul) & libre[iz, ix]
    h = H[iz, ix]; q = g[iz, ix]; q2 = g2[iz, ix]; r = al.random(X.shape)
    esp = np.where(h + q * 40 > 120, np.where(r < .62, 0, np.where(r < .88, 1, np.where(r < .95, 5, 8))),
                   np.where(q2 > .5, np.where(r < .7, 4, np.where(r < .85, 2, 9)),
                            np.where(q > .3, np.where(r < .4, 5, np.where(r < .7, 3, 1)), np.where(r < .5, 2, np.where(r < .8, 3, np.where(r < .97, 9, 8))))))
    esp = np.where(seul & (r < .5), np.where(q > 0, 9, 11), esp)
    esp = np.where(haie[iz, ix] & ~raide, np.choose((r * 6).astype(int).clip(0, 5), [3, 9, 10, 2, 11, 5]), esp)
    esp = np.where(jardin, np.choose((r * 8).astype(int).clip(0, 7), [3, 6, 5, 9, 10, 11, 2, 6]), esp)
    e = al.uniform(.7, 1.25, X.shape)
    for x, z, k, s in zip(X[bois], Z[bois], esp[bois], e[bois]):
        out.append((x, z, k, s))
    n0 = len(out)
    ville_ok = STRtree(emprises)
    from shapely.geometry import Point
    for a in arbres:
        x, z, nom, s = a[:4]
        p = Point(x, z)
        if len(a) < 5 and (lit_route(x, z) > .3 or any(emprises[k].distance(p) < 2.2 for k in ville_ok.query(p.buffer(3)))):
            continue
        out.append((x, z, ESPECES.index(nom), s))
    q = np.array(out, np.float32)
    # aucun arbre sur une chaussée : on doit pouvoir suivre toutes les routes en vol
    ch = Image.new("L", (N * 3, N * 3)); dc = ImageDraw.Draw(ch)
    pm = lambda l: [(x + DEMI, z + DEMI) for x, z in l]
    for i, r in enumerate(P.RAYONS):
        dc.line(pm([P.polaire(r, a_) for a_ in np.linspace(P.ANGLES[0], P.ANGLES[-1], 400)]), fill=255, width=int(2 * larg_rayon(i) + 2))
    for j, a_ in enumerate(P.ANGLES):
        dc.line(pm([P.polaire(P.RAYONS[0], a_), P.polaire(P.RAYONS[-1], a_)]), fill=255, width=int(2 * larg_angle(j) + 2))
    for r in ROUTES.values():
        dc.line(pm([(p[0], p[2]) for p in r["pts"]]), fill=255, width=int(r["larg"] + 2))
    for x0, z0, x1, z1, g_ in RUES:
        dc.line(pm([(x0, z0), (x1, z1)]), fill=255, width=10 if g_ == 2 else 8)
    ch = np.asarray(ch)
    garde = ch[(q[:, 1] + DEMI).astype(int).clip(0, N * 3 - 1), (q[:, 0] + DEMI).astype(int).clip(0, N * 3 - 1)] == 0
    print("arbres ôtés des chaussées :", int((~garde).sum()))
    q = q[garde]
    # la campagne libre, pour biomes.py : ni bâti, ni jardin, ni chaussée, ni lieu
    np.save("/tmp/pc/baie_campagne.npy", libre & ~BATI & (MK[..., 2] < 60) & (ch.reshape(N, 3, N, 3).max((1, 3)) == 0))
    y = sols(q[:, :2]) - .08
    t = np.stack([q[:, 0], y, q[:, 1], q[:, 2], al.uniform(0, 6.283, len(q)), q[:, 3]], 1).astype(np.float32)
    # rangés par carrés de 256 m
    c = (np.floor((t[:, 2] + DEMI) / 256) * 24 + np.floor((t[:, 0] + DEMI) / 256)) * 16 + t[:, 3]
    t = t[np.argsort(c, kind="stable")]
    t.tofile(A / "arbres.bin")
    print("arbres", len(t), "dont ville", len(t) - n0, np.bincount(t[:, 3].astype(int)))


def terrasse():
    """Aplanit sous les bâtiments."""
    global H
    H0 = H.copy()
    for g, y in niveaux:
        x0, z0, x1, z1 = g.buffer(9).bounds
        i0, i1 = int((x0 + DEMI) / PAS), int((x1 + DEMI) / PAS) + 2
        j0, j1 = int((z0 + DEMI) / PAS), int((z1 + DEMI) / PAS) + 2
        c = np.array(g.exterior.coords)[:-1]
        if np.sum((np.roll(c[:, 0], -1) - c[:, 0]) * (np.roll(c[:, 1], -1) + c[:, 1])) > 0:
            c = c[::-1]
        X, Z = np.meshgrid(-DEMI + np.arange(i0, i1) * PAS, -DEMI + np.arange(j0, j1) * PAS)
        d = np.full(X.shape, -1e9)
        for a, b in zip(c, np.roll(c, -1, 0)):
            t = (b - a) / np.linalg.norm(b - a)
            d = np.maximum(d, (X - a[0]) * t[1] - (Z - a[1]) * t[0])
        w = np.clip(1 - (d - 1.5) / 6, 0, 1)
        w = w * w * (3 - 2 * w)
        H[j0:j1, i0:i1] = H[j0:j1, i0:i1] * (1 - w) + (y - .12) * w
    H.astype(np.float32).tofile(A / "hauteur.bin")
    n = np.stack(np.gradient(H, PAS)[::-1], -1)
    n = -n / np.sqrt(1 + (n ** 2).sum(-1, keepdims=True))
    n.astype(np.float16).tofile(A / "normale.bin")
    print("terrassement", round(float(np.abs(H - H0).max()), 1), "m au plus")


def carte():
    """La carte du joueur : encre, papier bleu nuit, courbes de niveau."""
    h = gaussian_filter(H, 1.2)
    gy, gx = np.gradient(h, PAS)
    om = np.clip(.5 - gx * .55 - gy * .55, 0, 1)
    c = np.zeros((N, N, 3), np.float32)
    terre = np.stack([.105 + om * .10, .150 + om * .11, .175 + om * .10], -1)
    eau = np.stack([.030 + 0 * h, .062 + np.clip(h, -40, 0) * .0006, .095 + np.clip(h, -40, 0) * .0010], -1)
    c = np.where((h > 0)[..., None], terre, eau)
    f = (MK[..., 0] / 255.)[..., None] * (h > 0)[..., None]
    c = c * (1 - .35 * f) + np.array([.08, .20, .15]) * .35 * f
    niv = np.abs((h / 25) % 1 - .5) > .5 - np.clip(np.hypot(gx, gy) * PAS / 25 * .6, .012, .4)
    c += (niv & (h > 6))[..., None] * .035
    c[np.abs(h) < .6] = (.35, .55, .58)
    im = Image.fromarray((np.clip(c, 0, 1) ** .8 * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    px = lambda q: [((x + DEMI) / PAS, (z + DEMI) / PAS) for x, z in q]
    for r in P.RAYONS:
        d.line(px([P.polaire(r, a) for a in np.linspace(P.ANGLES[0], P.ANGLES[-1], 60)]), fill=(92, 112, 118), width=3)
    for a in P.ANGLES:
        d.line(px([P.polaire(P.RAYONS[0], a), P.polaire(P.RAYONS[-1], a)]), fill=(92, 112, 118), width=3)
    for x0, z0, x1, z1, g_ in RUES:
        d.line(px([(x0, z0), (x1, z1)]), fill=(96, 116, 122) if g_ == 2 else (84, 102, 108), width=3 if g_ == 2 else 2)
    for g in emprises:
        q = px(g.exterior.coords)
        if g.area > 40:
            d.polygon(q, fill=(150, 160, 158))
    for r in ROUTES.values():
        d.line(px([(p[0], p[2]) for p in r["pts"]]), fill={"autoroute": (232, 176, 84), "rail": (170, 120, 110)}.get(r["nom"], (150, 168, 168)), width=5 if r["nom"] == "autoroute" else 3)
    d.line(px(P.PONT), fill=(150, 168, 168), width=4)
    im.save(A / "carte.png")


if __name__ == "__main__":
    for nom, g in P.GRANDS.items():
        x, _, z = g["p"]
        x0, z0, x1, z1 = g["rect"]
        _ajoute(box(x + x0, z + z0, x + x1, z + z1))
    al, al0 = np.random.default_rng(77), al
    terrains()
    al = al0; avant = {n: len(l) for n, l in objets.items()}
    lieux()
    quartier()
    rues()
    campagne()
    al, al0 = np.random.default_rng(78), al
    SEMIS = petits_lieux()
    al = al0
    tissu()
    for n, k in avant.items():                             # l'histoire désigne les objets par leur rang : les siens d'abord
        objets[n] = objets[n][k:] + objets[n][:k]
    terrasse()
    forets()
    ras = Image.new("L", (N, N)); dr = ImageDraw.Draw(ras)   # là où l'herbe ne pousse pas
    px = lambda q: [((x + DEMI) / PAS, (z + DEMI) / PAS) for x, z in q]
    dr.polygon(px([P.polaire(P.RAYONS[0] - 8, a) for a in np.linspace(-87, -1, 80)] + [P.polaire(P.RAYONS[-1] + 8, a) for a in np.linspace(-1, -87, 80)]), fill=255)
    for i in range(len(P.RAYONS) - 1):
        for j in range(len(P.ANGLES) - 1):
            dr.polygon(px(sum((list(s) for s in bord(i, j, TROT + 1)), [])), fill=0)
    for nom in ("port", "gare", "chantier_naval", "forges"):
        x, z, a, b = P.PADS[nom][:4]
        dr.rectangle(px([(x - a, z - b), (x + a, z + b)]), fill=255)
    dr.rectangle(px([(-2490, -975), (-1410, -930)]), fill=255)
    for g in emprises:
        dr.polygon(px(g.buffer(.5).exterior.coords), fill=255)
    ville = Image.new("L", (N, N), 45); dr = ImageDraw.Draw(ville)        # dalles : rues pleines, cours mangées par l'herbe
    dr.polygon(px([P.polaire(P.RAYONS[0] - 8, a) for a in np.linspace(-87, -1, 80)] + [P.polaire(P.RAYONS[-1] + 8, a) for a in np.linspace(-1, -87, 80)]), fill=200)
    for i in range(len(P.RAYONS) - 1):
        for j in range(len(P.ANGLES) - 1):
            dr.polygon(px(sum((list(s) for s in bord(i, j, TROT + 1)), [])), fill=int(al.integers(70, 165) if i < 5 else al.integers(20, 90)))
    for nom in ("port", "gare", "chantier_naval", "forges"):
        x, z, a, b = P.PADS[nom][:4]
        dr.rectangle(px([(x - a, z - b), (x + a, z + b)]), fill=200)
    ville = np.maximum(np.asarray(ville), np.where(RUE, 215, np.where(BATI, 96, 0)).astype(np.uint8))
    MK[..., 2] = np.maximum(np.minimum(MK[..., 2], gaussian_filter(np.asarray(ville, np.float32), 1.2)), gaussian_filter(np.where(RUE, 225., np.where(BATI, 70., 0.)), .8)).astype(np.uint8)
    MK[..., 3] = np.where(MK[..., 3] < 128, 0, np.where((np.asarray(ras) > 0) | (MK[..., 1] > 90) | RUE, 170, 255))
    Image.fromarray(MK, "RGBA").save(A / "masques.png", compress_level=3)
    M = voies()
    outils.cuis(M, "voies", .1, (384.0, 4000.0, 384.0), fins=False)
    d = {"objets": objets, "tissu": TISSU, "relais": RELAIS, "places": {f"{i},{j}": [float(v["c"][0]), sol(*v["c"]), float(v["c"][1]), v["cap"], v["g"] or ""] for (i, j), v in places.items()}}
    json.dump(d, open(A / "plan.json", "w"))
    json.dump([[g, round(x, 1), round(z, 1)] for g, x, z in SEMIS], open(A / "semis.json", "w"))
    json.dump(ZONES, open(A / "zones.json", "w"), ensure_ascii=False)
    json.dump({r["nom"]: [[round(v, 1) for v in p] for p in r["pts"][::4]] for r in ROUTES.values()}, open(A / "routes.json", "w"))
    carte()
    print("objets", sum(map(len, objets.values())), {k: len(v) for k, v in sorted(objets.items(), key=lambda t: -len(t[1]))})
    im = Image.new("RGB", (N, N), (200, 205, 190)); dr = ImageDraw.Draw(im)
    dr.bitmap((0, 0), Image.fromarray(((H < 0) * 255).astype(np.uint8)), (90, 130, 160)); dr.bitmap((0, 0), Image.fromarray(MK[..., 1]), (120, 110, 100))
    dr.bitmap((0, 0), Image.fromarray((MK[..., 0] * .6).astype(np.uint8)), (70, 110, 60))
    for g in emprises:
        dr.polygon([((x + DEMI) / PAS, (z + DEMI) / PAS) for x, z in g.exterior.coords], fill=(170, 60, 40))
    im.save("/tmp/v/plan.png")
    im.crop((500, 900, 1200, 1400)).resize((1400, 1000)).save("/tmp/v/plan2.png")
