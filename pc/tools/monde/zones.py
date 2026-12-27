"""Terrains de vol : un lieu par vide de la carte, chacun avec sa façon de voler.
Origine au sol, y vers le haut. Les passages font au moins 2,5 m : un drone tient dedans à pleine vitesse."""
import math
import numpy as np
from shapely.geometry import Point, box
from shapely.ops import unary_union
from outils import Mat, rot, rot_y, norme, arche, breche, creneaux, rect

PI2 = 2 * math.pi
PIERRE, ROCHE = Mat("pierre", "mousse", .32), Mat("roche", "mousse", .30, (1.05, 1.0, .94))
METAL, ROUILLE = Mat("metal", "rouille", .38), Mat("rouille", "metal", .25)
BOIS, BETON = Mat("planches", "mousse", .25), Mat("beton", "mousse", .30)
FENETRES = ("vitre_sale", "vitre_cassee", "vitre_cassee2")


def rond(r, k, n, y=0.0):
    a = PI2 * k / n
    return np.array([math.cos(a) * r, y, math.sin(a) * r])


def ruban(M, pts, w, m, ep=.6, bord=.9, mb=None, pas=5):
    """Tablier le long d'une ligne : dessus, dessous, rives et parapets."""
    p = np.array(pts, float)
    d = np.gradient(p, axis=0); d[:, 1] = 0
    d /= np.linalg.norm(d, axis=1, keepdims=True) + 1e-9
    n = np.stack([-d[:, 2], 0 * d[:, 0], d[:, 0]], 1) * w / 2
    mb = mb or m
    for i in range(len(p) - 1):
        a, b, na, nb = p[i], p[i + 1], n[i], n[i + 1]
        M.quad(a + na, b + nb, b - nb, a - na, m, pas)
        e = np.array([0, ep, 0])
        M.quad(a - na - e, b - nb - e, b + nb - e, a + na - e, mb, pas)
        for s in (1, -1):
            u, v = a + na * s, b + nb * s
            h = np.array([0, bord, 0])
            M.quad(u - e, v - e, v + h, u + h, mb, pas, inverse=s < 0)
            if bord:
                k = .94
                M.quad(a + na * s * k, b + nb * s * k, b + nb * s * k + h, a + na * s * k + h, mb, pas, inverse=s > 0)
                M.quad(u + h, v + h, b + nb * s * k + h, a + na * s * k + h, mb, pas, inverse=s < 0)


def treillis(M, a, b, l, m, n, e=.12):
    """Poutre carrée en treillis entre deux points."""
    a, b = np.array(a, float), np.array(b, float)
    z = norme(b - a)
    x = norme(np.cross((0, 1, 0) if abs(z[1]) < .9 else (1, 0, 0), z)); y = np.cross(z, x)
    c = [(x * i + y * j) * l / 2 for i, j in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for q in c:
        M.poutre(a + q, b + q, e, e, m, pas=12)
    for i in range(n):
        p, r = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
        for k in range(4):
            M.poutre(p + c[k], r + c[(k + 1) % 4], e * .6, e * .6, m, pas=12, collision=False)
            M.poutre(r + c[k], r + c[(k + 1) % 4], e * .6, e * .6, m, pas=12, collision=False)


# ------------------------------------------------------------------ 1. L'aqueduc : slalom dans les arches
def aqueduc(M, L=300.0, H=96.0):
    """Trois étages d'arches en travers des gorges ; origine en haut, au milieu du canal."""
    M.densite = 1.6
    et = [(0, 20, 12.0), (20, 54, 20.0), (54, H, 20.0)]
    for k, (h0, h1, pas) in enumerate(et):
        w = 4.0 + k * 1.8
        n = int(L / pas)
        t = [arche(pas * (i + .5), pas * .70, (h1 - h0) - (3.0 if k < 2 else 1.5)) for i in range(n) if not (k == 1 and i in (4, 9)) or True]
        if k == 0:
            t.append(breche(L * .42, 14, 9, 9, M.al))
        for s in (1, -1):
            a, b = (-L / 2, s * w / 2), (L / 2, s * w / 2)
            M.mur(a if s > 0 else b, b if s > 0 else a, -h1, -h0, .8, t if s > 0 else [type(q)([(L - x, y) for x, y in q.exterior.coords]) for q in t], avant=PIERRE, chant="pierre")
        for i in range(n + 1):                              # joues des piles
            for s in (-1, 1):
                x = -L / 2 + pas * i + s * pas * .15
                M.quad((x, -h1, w / 2), (x, -h1, -w / 2), (x, -h0 - 6, -w / 2), (x, -h0 - 6, w / 2), PIERRE, 7, inverse=s < 0)
        M.dalle(box(-L / 2, -w / 2 - .4, L / 2, w / 2 + .4), -h0 + (0 if k else .1), 1.0, Mat("gravats", "herbe", .5) if k else Mat("pierre", "herbe", .5), "pierre", "pierre")


# ------------------------------------------------------------------ 2. Les gorges : arches de roche
def arche_roche(M, l=34.0, h=24.0, e=6.0):
    al = M.al
    n, c = 22, 11
    q = []
    for i in range(n + 1):
        a = math.pi * i / n
        r = e * (1.0 + .5 * abs(math.cos(a)) ** 3) * al.uniform(.8, 1.15)
        o = np.array([-math.cos(a) * l / 2, math.sin(a) * h - 5 * abs(math.cos(a)) ** 8, al.normal(0, .5)])
        t = np.array([math.sin(a), math.cos(a) * h / l * 2, 0]); t /= np.linalg.norm(t)
        u = np.array([t[1], -t[0], 0])
        q.append([o + (u * math.cos(b) + np.array([0, 0, 1.0]) * math.sin(b)) * r * al.uniform(.74, 1.16) for b in np.linspace(0, PI2, c, endpoint=False)])
    for i in range(n):
        for k in range(c):
            M.quad(q[i][k], q[i][(k + 1) % c], q[i + 1][(k + 1) % c], q[i + 1][k], ROCHE, 4, inverse=True)


def orgue(M, n=34, h=24.0, r=13.0):
    """Orgues de basalte : colonnes hexagonales, couloirs entre les bouquets."""
    al = M.al
    m = Mat("roche", "mousse", .25, (.62, .62, .68))
    for _ in range(n):
        p = al.normal(0, r * .55, 2)
        k = h * math.exp(-(p @ p) / (r * r) * 1.3) * al.uniform(.75, 1.1) + 3
        M.tour((p[0], -16, p[1]), [(1.7, 0), (1.6, k + 16)], m, 6)
        M.disque((p[0], k, p[1]), (0, 1, 0), 1.6, m, 6)


# ------------------------------------------------------------------ 3. Le pas de tir : spirale autour de la fusée
def fusee(M):
    al = M.al
    b, n = Mat("peinture", "rouille", .20, (1.1, 1.08, 1.04)), Mat("peinture", "rouille", .3, (.16, .17, .2))
    M.dalle(box(-34, -26, 34, 26), 3.2, 3.2, Mat("beton_sol", "gravats", .3), None, "beton")
    M.tour((0, 9, 0), [(3.0, 0), (3.6, 1), (3.6, 20), (3.6, 21), (3.6, 38)], b, 26)
    M.tour((0, 47, 0), [(3.6, 0), (2.7, 4), (2.7, 14)], n, 26)
    M.tour((0, 61, 0), [(2.7, 0), (2.5, 4), (1.6, 8), (.4, 11.5), (.1, 13)], Mat("peinture", "rouille", .1, (.95, .32, .16)), 26)
    for k in range(4):
        q = rot_y(k * math.pi / 2 + .785)
        M.quad(q @ (3.4, 10, 0), q @ (8, 7, 0), q @ (8, 10, 0), q @ (3.5, 20, 0), Mat("peinture", "rouille", .2, (.95, .32, .16)), 4); M.quad(q @ (8, 7, 0), q @ (3.4, 10, 0), q @ (3.5, 20, 0), q @ (8, 10, 0), Mat("peinture", "rouille", .2, (.95, .32, .16)), 4)
        M.tour(q @ (2, 6, 0), [(1.4, 0), (.8, 2), (.7, 3.4)], Mat("metal", t=(.4, .4, .42)), 14)
        M.poutre(q @ (5, 3, 0), q @ (3.6, 9.5, 0), .5, .5, METAL)
    # tour de service : treillis ouvert, un palier tous les 9 m, qu'on monte en vrille
    X = 15.0
    r = Mat("rouille", "metal", .35, (.95, .52, .40))
    for x in (X - 5, X + 5):
        for z in (-5, 5):
            M.poutre((x, 3, z), (x, 74, z), .6, .6, r, (1, 0, 0), 9)
    for i in range(8):
        y = 3 + 9 * i
        for a, c in (((X - 5, -5), (X + 5, -5)), ((X + 5, -5), (X + 5, 5)), ((X + 5, 5), (X - 5, 5)), ((X - 5, 5), (X - 5, -5))):
            M.poutre((a[0], y + 9, a[1]), (c[0], y + 9, c[1]), .4, .4, r, pas=9)
            if al.random() < .8:
                M.poutre((a[0], y, a[1]), (c[0], y + 9, c[1]), .2, .2, r, pas=9)
        k = i % 4
        t = [(X - 5, -5, X + 5, 0), (X, -5, X + 5, 5), (X - 5, 0, X + 5, 5), (X - 5, -5, X, 5)][k]
        M.dalle(box(*t), y + 9, .15, "larmee", "larmee", "metal")
        if i in (2, 4, 6):                                # bras vers la fusée
            for z in (-1.4, 1.4):
                treillis(M, (X - 5, y + 9.6, z), (4.4, y + 9.6, z), 1.0, r, 4)
    M.poutre((X, 74, 0), (X, 92, 0), .5, .5, r, (1, 0, 0), 9)
    for k in range(3):                                    # paratonnerres
        p = rond(38, k + .3, 3)
        treillis(M, p, p + (0, 84, 0), 2.2, METAL, 14, .2)
        M.feu(p + (0, 84, 0), (1, .15, .1), 20, 1.2)
    M.feu((0, 30, 9), (1, .85, .6), 40, 2.2); M.feu((-9, 12, 0), (.7, .85, 1), 30, 1.6)


# ------------------------------------------------------------------ 4. Le village perché : entre les troncs, sous les passerelles
def arbres_village(M):
    al = M.al
    ec = Mat("ecorce", "mousse", .35)
    P = [(0, 0), (22, 9), (13, -21), (-14, -17), (-24, 6), (-4, 24), (30, -16), (-30, -24), (34, 30), (-28, 30)]
    H = [16, 13, 19, 12, 18, 21, 24, 15, 17, 14]
    for i, ((x, z), h) in enumerate(zip(P, H)):
        T = h + 17
        M.tube([(x, -2, z), (x, 3, z), (x + al.normal(0, .3), T * .6, z), (x + al.normal(0, .8), T, z)], [2.4, 1.6, 1.15, .3], ec, 12, pas=5)
        for k in range(5):
            a = rot_y(PI2 * k / 5) @ np.array([2.1, 0, 0])
            M.tube([(x + a[0] * .4, 1.5, z + a[2] * .4), (x + a[0] * 1.6, -.6, z + a[2] * 1.6)], [.7, .3], ec, 6, pas=9)
        for y in np.arange(h + 6.0, T, 1.3):              # houppier
            for k in range(9):
                a = al.uniform(0, PI2); l = (T - y) * .32 + 2.2
                p = np.array([x, y, z]); d = np.array([math.cos(a), -.18, math.sin(a)]) * l; g = np.array([-math.sin(a), 0, math.cos(a)]) * l * .42
                M.carte(p - g, p + g, p + g + d, p - g + d, "sapin", teinte=(1.5, 1.45, 1.1), vent=.5, normale=(0, 1, 0))
        rp = 4.2
        M.dalle(Point(x, z).buffer(rp, 5).difference(Point(x, z).buffer(1.2)), h, .25, "planches", "planches", "planches")
        for k in range(10):
            a, b = rond(rp - .1, k, 10) + (x, h, z), rond(rp - .1, k + 1, 10) + (x, h, z)
            if k % 5:
                M.poutre(a + (0, .95, 0), b + (0, .95, 0), .07, .07, BOIS, pas=9, collision=False)
            M.poutre(a, a + (0, 1, 0), .07, .07, BOIS, (1, 0, 0), 9, collision=False)
            if k % 2:
                M.poutre(a - (0, .2, 0), (x + (a[0] - x) * .3, h - 3.2, z + (a[2] - z) * .3), .14, .14, BOIS, pas=9)
        if i % 2 == 0:                                    # cabane ouverte des deux côtés
            c = Mat("planches", "bois_peint", .3)
            for s in (-1, 1):
                M.mur((x + s * 3, z + s * 3), (x + s * 3, z - s * 3), h, h + 3.2, .12, [rect(1.6, .6, 2.6, 1.9)], avant=c)
            for s in (-1, 1):
                M.quad((x - 3.8, h + 3.0, z + s * 3.8), (x + 3.8, h + 3.0, z + s * 3.8), (x + 3.8, h + 5.2, z), (x - 3.8, h + 5.2, z), Mat("tuiles", "mousse", .5), 4, inverse=s < 0)
            M.feu((x, h + 2.4, z + 1.6), (1, .66, .32), 12, 1.0)
    for i, j in ((0, 1), (0, 2), (0, 3), (3, 4), (4, 5), (5, 0), (2, 6), (3, 7), (1, 8), (5, 9), (6, 1), (9, 4)):
        a, b = np.array([P[i][0], H[i], P[i][1]], float), np.array([P[j][0], H[j], P[j][1]], float)
        d = norme((b - a) * (1, 0, 1)); a, b = a + d * 4, b - d * 4
        t = np.linspace(0, 1, 12)[:, None]
        q = a * (1 - t) + b * t; q[:, 1] -= (1.8 * 4 * t * (1 - t))[:, 0]
        ruban(M, q, 1.1, BOIS, .08, 0, pas=3)
        g = np.array([-d[2], 0, d[0]]) * .6
        for s in (-1, 1):
            M.tube(list(q + g * s + (0, 1, 0)), .035, Mat("ecorce"), 4, pas=9, collision=False)


# ------------------------------------------------------------------ 5. Le tremplin : la grande descente
def tremplin(M):
    """Tremplin de saut : on plonge le long de la piste, on ressort par la tour ; piste vers +z."""
    M.densite = 2
    piste = [(0, 62 * (1 - t) ** 1.9 + 9 - 2.2 * math.sin(t * math.pi) * t, -46 + 78 * t) for t in np.linspace(0, 1, 26)]
    ruban(M, piste, 7.0, Mat("planches", "mousse", .3, (.9, .95, 1.0)), .7, 1.1, Mat("peinture", "rouille", .3, (.9, .28, .22)), 4)
    for i in (2, 6, 10, 14, 19, 25):
        p = np.array(piste[i])
        for s in (-1, 1):
            M.poutre((s * 3, -3, p[2]), (s * 2.6, p[1] - .6, p[2]), .8, .8, BETON, (1, 0, 0), 6)
        for y in np.arange(9, p[1] - 6, 11):
            M.poutre((-3, y, p[2]), (3, y, p[2]), .5, .5, BETON, pas=9)
    for i, j in ((2, 6), (6, 10), (10, 14)):
        a, b = piste[i], piste[j]
        for s in (-1, 1):
            M.poutre((s * 3, b[1] - 1, b[2]), (s * 3, 2, a[2]), .3, .3, METAL, pas=9)
    # tour de départ : creuse, on entre par le haut, on sort par le bas
    c = Mat("beton", "mousse", .22, (1.05, 1.03, 1))
    for (a, b, t) in (((-6, -48), (6, -48), [rect(3, 6, 6, 40)]), ((6, -58), (-6, -58), [rect(3, 2, 6, 8), rect(3, 30, 6, 8), rect(3, 56, 6, 10)]), ((6, -48), (6, -58), [rect(2.5, 18, 5, 6), rect(2.5, 44, 5, 6)]), ((-6, -58), (-6, -48), [rect(2.5, 30, 5, 6), rect(2.5, 57, 5, 8)])):
        M.mur(a, b, -3, 76, .5, t, avant=c, arriere=c)
    M.dalle(box(-8, -60, 8, -46), 77, .6, Mat("zinc", "rouille", .3), "beton", "zinc")
    M.enseigne("hotel", (0, 72, -47.7), (0, 0, 1), 7)
    M.feu((0, 66, -45), (.7, .85, 1), 30, 2); M.feu((0, 6, 36), (1, .8, .55), 30, 1.6)
    for s in (-1, 1):                                    # gradins
        for k in range(6):
            M.boite((s * (16 + k * 1.6), .6 + k * .8, 56), (1.6, 1.2 + k * 1.6, 44), Mat("beton", "mousse", .4), pas=6)


def telesiege(M):
    """Pylône de remontée : une potence en T où passe le câble."""
    M.tube([(0, -3, 0), (0, 17, 0)], [.55, .38], METAL, 12, pas=6)
    M.poutre((-3.4, 16.6, 0), (3.4, 16.6, 0), .4, .5, METAL, pas=9)
    for s in (-1, 1):
        for k in range(-2, 3):
            M.tube([(s * 3.2 - .1, 16.2, k * .5), (s * 3.2 + .1, 16.2, k * .5)], .22, ROUILLE, 10, bouts=True, pas=9)


def cabine(M):
    """Cabine de téléphérique suspendue, portes ouvertes de part en part : on la traverse. Origine au câble."""
    r = Mat("peinture", "rouille", .24, (.90, .30, .20))
    M.poutre((0, 0, 0), (0, -4, 0), .18, .18, METAL, (1, 0, 0), 9)
    M.boite((0, .1, 0), (.4, .5, 2.6), METAL)
    X, Z, b = 1.9, 2.8, -8.2
    for s in (-1, 1):
        M.mur((s * X, s * Z), (s * X, -s * Z), b, b + 3.6, .1, [rect(.5, 1.3, 1.4, 1.5), rect(2.1, 1.3, 1.4, 1.5), rect(3.7, 1.3, 1.4, 1.5)], avant=r, arriere=Mat("metal", "rouille", .3))
        for w in (-1, 1):
            M.poutre((s * X, b, w * Z), (s * X, b + 3.6, w * Z), .16, .16, r, (1, 0, 0), 9)
    M.dalle(box(-X - .1, -Z - .1, X + .1, Z + .1), b, .25, "larmee", r, r); M.dalle(box(-X - .2, -Z - .3, X + .2, Z + .3), b + 3.8, .25, r, "metal", r)
    M.feu((0, b + 3.2, 0), (1, .8, .5), 12, 1.0)


def gare_tele(M):
    """Gare de téléphérique : halle ouverte aux deux bouts, câble au milieu, vers +z."""
    M.densite = 3
    c = Mat("beton", "mousse", .28)
    for s in (-1, 1):
        M.mur((s * 9, s * 13), (s * 9, -s * 13), -4, 11, .4, [rect(3, 6, 5, 4), rect(10, 6, 6, 4), rect(18, 6, 5, 4)], avant=c, arriere=Mat("peinture", "platre", .4, (.9, .95, .9)))
        M.quad((s * 10.5, 10.5, -14), (s * 10.5, 10.5, 14), (0, 16, 14), (0, 16, -14), Mat("zinc", "rouille", .4), 5, inverse=s > 0)
        M.quad((s * 10.5, 10.3, -14), (s * 10.5, 10.3, 14), (0, 15.8, 14), (0, 15.8, -14), "planches", 5, inverse=s < 0)
    M.dalle(unary_union([box(-9, -13, -3.2, 13), box(3.2, -13, 9, 13), box(-9, -13, 9, -8)]), 2.0, 5, Mat("carrelage", "gravats", .3), None, "beton")
    for z in (-7, 7):
        M.poutre((-9, 10, z), (9, 10, z), .4, .7, METAL, pas=9, ipn=True)
    M.tube([(0, 9.2, -6.5), (0, 9.9, -6.5)], 2.6, ROUILLE, 24, bouts=True, pas=9)
    M.feu((0, 8, 0), (1, .82, .55), 24, 1.4)


# ------------------------------------------------------------------ 7. Les Cercles : de grands anneaux de pierre à enfiler
def cercle(M, R=9.0, e=1.5, brise=0.0):
    n = 40
    m = Mat("pierre", "mousse", .30, (1.02, 1.0, .95))
    k0, k1 = (0, n) if not brise else (int(n * brise), n)
    for k in range(k0, k1):
        a, b = PI2 * (k / n - .25), PI2 * ((k + 1) / n - .25)
        P = lambda r, t, z: np.array([math.cos(t) * r, math.sin(t) * r + R * .82, z])
        for (r, z), (r2, z2) in zip(((R, -e), (R, e), (R + 1.7, e), (R + 1.7, -e)), ((R, e), (R + 1.7, e), (R + 1.7, -e), (R, -e))):
            M.quad(P(r, a, z), P(r2, a, z2), P(r2, b, z2), P(r, b, z), m, 3)
        if k in (k0, k1 - 1) and brise:
            t = a if k == k0 else b
            M.quad(P(R, t, -e), P(R + 1.7, t, -e), P(R + 1.7, t, e), P(R, t, e), m, 3, inverse=k != k0)
    if not brise:
        M.dalle(Point(0, 0).buffer(R * .9, 8), .25, .8, m, None, m)


# ------------------------------------------------------------------ 8. Les carcasses : voler dans le ventre des avions
def fuselage(M, L=44.0, r=3.6, aile=1):
    """Tronçon de gros porteur ouvert aux deux bouts, couché dans l'herbe, le long de z."""
    al = M.al
    m, i_ = Mat("peinture", "rouille", .28, (1.05, 1.06, 1.08)), Mat("metal", "rouille", .4, (.62, .64, .58))
    b = Mat("peinture", "rouille", .3, ((.20, .40, .62), (.75, .28, .2), (.3, .5, .4))[al.integers(3)])
    n, N = 20, int(L / 2)
    P = lambda k, z, q: np.array([math.cos(PI2 * k / n) * q, r * .78 + math.sin(PI2 * k / n) * q, z])
    trous = [(al.integers(3, N - 3), al.integers(0, n), al.integers(2, 4)) for _ in range(6)]
    for j in range(N):
        z0, z1 = -L / 2 + 2 * j, -L / 2 + 2 * j + 2
        for k in range(n):
            if any(abs(j - a) <= 1 and (k - c) % n < w for a, c, w in trous) or (j in (0, N - 1) and al.random() < .4):
                continue
            hublot = k in (0, 1, n // 2 - 1, n // 2 - 2) and j % 1 == 0
            mm = b if k in (n - 1, n // 2) else m
            M.quad(P(k, z0, r), P(k + 1, z0, r), P(k + 1, z1, r), P(k, z1, r), mm, 4)
            M.quad(P(k + 1, z0, r - .08), P(k, z0, r - .08), P(k, z1, r - .08), P(k + 1, z1, r - .08), i_, 4)
            if hublot and k in (1, n // 2 - 2):
                for u in (.5, 1.5):
                    c = (P(k, z0 + u, r + .02) + P(k + 1, z0 + u, r + .02)) / 2
                    M.boite(c, (.05, .42, .3), Mat("metal", t=(.05, .06, .08)), rot((0, 0, 1), PI2 * (k + .5) / n), 9, collision=False)
        if j % 3 == 0:
            for k in range(n):
                M.poutre(P(k, z0, r - .16), P(k + 1, z0, r - .16), .12, .16, i_, (0, 0, 1), 9, collision=False)
    M.dalle(box(-r * .8, -L / 2 + 2, r * .8, L / 2 - 6).difference(breche(0, 2, 2.4, 3, al)), r * .5, .1, Mat("larmee", "mousse", .3), "metal", None)
    if aile:
        for s in (-1, 1):
            q = [(s * r * .8, r * .55, -4), (s * r * .8, r * .55, 5), (s * 21, r * .9, 12), (s * 21, r * .9, 9)]
            for d in (0, -.5):
                w = [np.array(x) + (0, d, 0) for x in q]
                M.quad(*w, m, 6, inverse=(s > 0) == (d == 0))
            M.quad(np.array(q[0]) - (0, .5, 0), q[3] - np.array((0, .5, 0)), q[3], q[0], m, 6, inverse=s < 0); M.quad(np.array(q[1]) - (0, .5, 0), q[2] - np.array((0, .5, 0)), q[2], q[1], m, 6, inverse=s > 0)
            M.tube([(s * 10, r * .15, -1), (s * 10, r * .15, 5)], [1.5, 1.1], b, 16, pas=3); M.tube([(s * 10, r * .15, 5), (s * 10, r * .15, -1)], [1.0, 1.4], i_, 16, pas=3, dedans=True)


def derive(M):
    """Queue d'avion plantée dans le sol."""
    m, b = Mat("peinture", "rouille", .25, (1.05, 1.06, 1.08)), Mat("peinture", "rouille", .25, (.75, .28, .2))
    for s in (-1, 1):
        q = [np.array(p, float) + (s * .25, 0, 0) for p in ((0, 2, -6), (0, 2, 3), (0, 15, 8), (0, 15, 4))]
        M.quad(*q, b, 4, inverse=s < 0)
        M.quad(*[np.array(p, float) for p in ((s * .3, 4, 0), (s * .3, 4, 5), (s * 9, 4.6, 8), (s * 9, 4.6, 5.5))], m, 4, inverse=s > 0); M.quad(*[np.array(p, float) for p in ((s * .3, 3.8, 0), (s * .3, 3.8, 5), (s * 9, 4.5, 8), (s * 9, 4.5, 5.5))], m, 4, inverse=s < 0)
    M.tube([(0, 1.6, -9), (0, 2.4, 6)], [2.6, 1.0], m, 18, pas=3); M.tube([(0, 2.4, 6), (0, 1.6, -9)], [.95, 2.5], METAL, 18, pas=3, dedans=True)


# ------------------------------------------------------------------ 9. L'aquaparc : voler dans les toboggans
def toboggan(M, c=(.20, .55, .75), tours=2.5, H=22.0, R=11.0, sens=1):
    """Tube de 1,9 m de rayon enroulé autour de sa tour, ouvert par endroits."""
    al = M.al
    m, d = Mat("peinture", "mousse", .22, c), Mat("peinture", "mousse", .3, tuple(x * .75 + .2 for x in c))
    n = int(tours * 22)
    p = [np.array([math.cos(sens * PI2 * tours * t) * R * (1 + .25 * t), H * (1 - t) + 2.3, math.sin(sens * PI2 * tours * t) * R * (1 + .25 * t)]) for t in np.linspace(0, 1, n)]
    e = norme(p[-1] - p[-2]) * (1, 0, 1)
    p += [p[-1] + e * 3.5 * k for k in (1, 2, 3)]
    trous = [int(n * u) for u in (.22, .47, .74)]
    i = 0
    for f in trous + [len(p) - 1]:
        M.tube(p[i:f + 1], 1.95, m, 16, pas=9); M.tube(p[i:f + 1], 1.85, d, 16, pas=9, dedans=True)
        i = f + 2
        if f < len(p) - 1:                                # demi-tube à ciel ouvert entre deux morceaux
            for k in range(8):
                pass
    for k in range(0, n, 6):
        q = p[k]
        M.poutre((q[0] * 1.0, -2, q[2]), (q[0], q[1] - 1.8, q[2]), .3, .3, METAL, (1, 0, 0), 9)
    for x in (-2.6, 2.6):
        for z in (-2.6, 2.6):
            M.poutre((x, -2, z), (x, H + 4, z), .3, .3, METAL, (1, 0, 0), 9)
    for y in np.arange(4, H + 3, 4.5):
        M.dalle(box(-2.8, -2.8, 2.8, 2.8).difference(box(-1.5, -1.5, 1.5, 1.5)), y, .12, "larmee", "larmee", "metal")
    a, b = np.array([2.6, H + 2.3, 0]), p[0]
    M.dalle(box(2, -1.4, R - 1.2, 1.4), H + .4, .15, "larmee", "larmee", "metal")
    M.tour((0, H + 5, 0), [(4.6, 0), (.1, 3)], Mat("peinture", "rouille", .3, (.95, .75, .3)), 8); M.tour((0, H + 4.95, 0), [(4.5, 0), (.1, 2.9)], METAL, 8, dedans=True)
    M.feu((0, H + 3.4, 0), c, 26, 1.8)


def bassin(M, L=56.0, l=30.0):
    """Piscine vide, carrelée, avec plongeoir et arceaux."""
    e = Mat("carrelage", "mousse", .3, (.7, 1.0, 1.1))
    for a, b in (((-L / 2, -l / 2), (L / 2, -l / 2)), ((L / 2, -l / 2), (L / 2, l / 2)), ((L / 2, l / 2), (-L / 2, l / 2)), ((-L / 2, l / 2), (-L / 2, -l / 2))):
        M.mur(b, a, -.2, 2.4, .5, avant=Mat("beton", "mousse", .3), arriere=e)
    M.dalle(box(-L / 2, -l / 2, L / 2, l / 2), .15, .3, e, None, None)
    for k in range(7):
        x = -L / 2 + 6 + k * (L - 12) / 6
        t = [np.array([x, math.sin(a) * 9 + 2, -math.cos(a) * l / 2]) for a in np.linspace(0, math.pi, 13)]
        M.tube(t, .22, Mat("peinture", "rouille", .3, ((.95, .4, .3), (.95, .8, .3), (.3, .7, .8))[k % 3]), 8, pas=5)
    M.poutre((-L / 2 - 3, 0, 0), (-L / 2 - 3, 11, 0), .9, .9, BETON, (1, 0, 0), 5)
    for y, x in ((5, 3.5), (8, 5), (11, 6.5)):
        M.boite((-L / 2 - 3 + x / 2, y, 0), (x + 2, .22, 1.6), BETON)


# ------------------------------------------------------------------ 10. Le champ de miroirs : rase-mottes
def heliostat(M):
    m = Mat("metal", "mousse", .10, (.95, 1.05, 1.15))
    M.tube([(0, -1, 0), (0, 3.4, 0)], .22, METAL, 10, pas=9)
    R = rot((1, 0, 0), -.62)
    M.boite((0, 3.6, 0), (6.4, .14, 4.8), m, R, 4)
    for x in (-1.6, 1.6):
        M.poutre(np.array([x, 3.5, 0]) + R @ (0, -.1, -2.2), np.array([x, 3.5, 0]) + R @ (0, -.1, 2.2), .12, .16, ROUILLE, pas=9)


def tour_solaire(M):
    M.densite = 2
    M.tour((0, -3, 0), [(5.5, 0), (4.2, 14), (3.6, 55)], Mat("beton", "mousse", .18), 26)
    c = Mat("metal", "rouille", .3, (.25, .25, .27))
    for k in range(12):                                   # tête creuse : un anneau à seize fenêtres
        a, b = rond(6.2, k, 12), rond(6.2, k + 1, 12)
        if k % 3:
            M.quad(a + (0, 55, 0), b + (0, 55, 0), b + (0, 66, 0), a + (0, 66, 0), c, 5); M.quad(b * .97 + (0, 55, 0), a * .97 + (0, 55, 0), a * .97 + (0, 66, 0), b * .97 + (0, 66, 0), c, 5)
        else:
            M.quad(a + (0, 63, 0), b + (0, 63, 0), b + (0, 66, 0), a + (0, 66, 0), c, 5); M.quad(b * .97 + (0, 63, 0), a * .97 + (0, 63, 0), a * .97 + (0, 66, 0), b * .97 + (0, 66, 0), c, 5)
    M.dalle(Point(0, 0).buffer(6.4, 6), 54.5, .6, "beton", "beton", "beton"); M.dalle(Point(0, 0).buffer(6.4, 6).difference(Point(0, 0).buffer(3)), 66.6, .6, "zinc", "beton", "beton")
    M.feu((0, 60, 0), (1, .9, .6), 60, 3.0); M.feu((0, 70, 0), (1, .15, .1), 20, 1)


# ------------------------------------------------------------------ 11. La casse : couloirs de voitures empilées
def presse(M):
    """Grue à grappin de la casse."""
    j = Mat("peinture", "rouille", .35, (.95, .72, .18))
    M.boite((0, 1.2, 0), (5, 2.4, 6), ROUILLE); M.boite((0, 4, 0), (3.4, 3.2, 4.4), j)
    treillis(M, (0, 5, 1), (0, 21, 15), 1.3, j, 9); treillis(M, (0, 21, 15), (0, 15, 25), .9, j, 5)
    M.tube([(0, 15, 25), (0, 9, 25)], .07, METAL, 5, pas=9)
    for k in range(5):
        a = rond(1.6, k, 5)
        M.tube([(0, 9, 25), a + (0, 7.6, 25), a * .5 + (0, 6, 25)], [.25, .22, .06], ROUILLE, 6, pas=9)
    M.feu((0, 21, 15), (1, .8, .5), 30, 1.6)


# ------------------------------------------------------------------ 12. Le château : tours, cours et remparts
def chateau(M):
    al = M.al
    M.densite = 2
    p = Mat("pierre", "mousse", .28, (1.03, 1.0, .94))
    T = [(-34, -26), (34, -26), (40, 14), (0, 32), (-40, 14)]
    crene = lambda L, h: box(0, 0, L, h).difference(unary_union([box(k * 2.4 + .8, h - 1.1, k * 2.4 + 1.9, h + 1) for k in range(int(L / 2.4))]))
    for i in range(5):
        a, b = np.array(T[i], float), np.array(T[(i + 1) % 5], float)
        L = np.linalg.norm(b - a); d = (b - a) / L; n = np.array([d[1], -d[0]])
        t = [arche(L / 2, 6, 7.5)] if i in (2, 0) else [breche(L * .5, 9, 7, 5, al)] if i == 3 else [rect(L * f, 5, 1.6, 2.6) for f in (.3, .5, .7)]
        for s in (1, -1):
            q = a + n * s * 1.3, b + n * s * 1.3
            tr = t if s < 0 else [type(g)([(L - x, y) for x, y in g.exterior.coords]) for g in t]
            M.mur(*(q if s < 0 else q[::-1]), -3, 11.5, .7, [type(g)([(x, y + 3) for x, y in g.exterior.coords]) for g in tr], avant=p, chant="pierre", forme=crene(L, 14.5))
        if i != 3:
            c = a + d * 5.5, b - d * 5.5
            M.quad((c[0][0] - n[0], 10.2, c[0][1] - n[1]), (c[1][0] - n[0], 10.2, c[1][1] - n[1]), (c[1][0] + n[0], 10.2, c[1][1] + n[1]), (c[0][0] + n[0], 10.2, c[0][1] + n[1]), p, 5); M.quad((c[0][0] + n[0], 9.8, c[0][1] + n[1]), (c[1][0] + n[0], 9.8, c[1][1] + n[1]), (c[1][0] - n[0], 9.8, c[1][1] - n[1]), (c[0][0] - n[0], 9.8, c[0][1] - n[1]), p, 5)
    for i, (x, z) in enumerate(T):                       # tours creuses, percées sur toute leur hauteur
        h, r = (24, 19, 31, 17, 22)[i], (5.6, 5, 6.2, 5, 5.4)[i]
        n = 14
        for k in range(n):
            for y in np.arange(-3, h, 3.4):
                o = (k + i) % 7 == 0 and 3 < y < h - 2 and (int(y / 3.4) % 2 == 0) or (i == 3 and y > 9 and k in (3, 4, 5, 6)) or (y > 0 and y < 5 and k in (i * 3 % n, (i * 3 + 7) % n))
                if o:
                    continue
                a, b = rond(r, k, n) + (x, y, z), rond(r, k + 1, n) + (x, y, z); e = np.array([0, min(3.4, h - y), 0])
                a2, b2 = rond(r - .9, k, n) + (x, y, z), rond(r - .9, k + 1, n) + (x, y, z)
                M.quad(b, a, a + e, b + e, p, 4); M.quad(a2, b2, b2 + e, a2 + e, Mat("pierre", "suie" if False else "mousse", .2, (.7, .68, .64)), 4)
        for k in range(n):
            if k % 2:
                a = rond(r - .4, k + .5, n) + (x, h + .6, z)
                M.boite(a, (1.2, 1.5, .9), p, -PI2 * (k + .5) / n + math.pi / 2, 4)
        if i in (0, 2):
            M.tour((x, h + 1, z), [(r + .8, 0), (.2, 10)], Mat("ardoise", "mousse", .25), 14); M.tour((x, h + .95, z), [(r + .7, 0), (.15, 9.8)], "planches", 14, dedans=True)
    # donjon : trois étages crevés, grande salle traversante
    q = [(-9, -8), (9, -8), (9, 8), (-9, 8)]
    for i in range(4):
        a, b = q[(i + 1) % 4], q[i]
        L = 18 if i % 2 == 0 else 16
        M.mur(b, a, -2, 30, 1.0, [arche(L / 2, 4.4, 8), rect(L / 2 - 1.6, 13, 3.2, 4.6), rect(3, 21, 2, 4), rect(L - 5, 21, 2, 4)] + ([breche(L * .7, 28, 5, 5, al)] if i == 1 else []), avant=p, arriere=Mat("pierre", "platre", .3, (.8, .78, .72)), chant="pierre", forme=crene(L, 32))
    for y in (10.6, 19.2):
        M.dalle(box(-8.6, -7.6, 8.6, 7.6).difference(breche(2, 1, 4.6, 4, al)), y, .4, "planches", "planches", "planches")
    for x, z in ((0, 0), (-18, 4), (20, -2), (0, 22)):
        M.feu((x, 5, z), (1, .62, .28), 20, 1.3)


# ------------------------------------------------------------------ 13. Les biodômes : la jungle sous verre
def biodome(M, R=30.0):
    al = M.al
    a = Mat("metal", "rouille", .25, (1.0, 1.05, 1.05))
    n, K = 20, 7
    P = lambda k, j: np.array([math.cos(PI2 * (k + .5 * (j % 2)) / (n)) * R * math.cos(j * math.pi / 2 / K), math.sin(j * math.pi / 2 / K) * R * .86, math.sin(PI2 * (k + .5 * (j % 2)) / n) * R * math.cos(j * math.pi / 2 / K)])
    for j in range(K):
        for k in range(n):
            if j == K - 1:
                M.poutre(P(k, j), (0, R * .86, 0), .22, .3, a, pas=9)
                continue
            g = k if j % 2 == 0 else k + 1
            porte = j == 0 and k % 5 == 0
            M.poutre(P(k, j), P(k, j + 1), .22, .3, a, pas=9); M.poutre(P(k + 1, j) if j % 2 == 0 else P(k, j), P(k, j + 1) if j % 2 == 0 else P(k + 1, j + 1), .22, .3, a, pas=9)
            M.poutre(P(k, j + 1), P(k + 1, j + 1), .22, .3, a, pas=9)
            if not porte and al.random() < .62:
                M.carte(P(k, j), P(k + 1, j), P(g, j + 1), P(k if j % 2 == 0 else k, j + 1), FENETRES[al.integers(3)], "G", rep=(2, 2))
    for k in range(n):
        if k % 5:
            M.boite(rond(R, k + .5, n, .5), (R * PI2 / n, 1.4, .5), BETON, -PI2 * (k + .5) / n + math.pi / 2, 5)
    M.tour((0, -1, 0), [(6.5, 0), (6.5, 1.6)], BETON, 24); M.disque((0, .5, 0), (0, 1, 0), 6.5, Mat("gravats", "mousse", .5), 24)
    M.tube([(0, 0, 0), (0, 12, 0), (.8, 19, .4)], [1.5, 1.1, .4], Mat("ecorce", "mousse", .5), 12, pas=4)
    for k in range(34):                                   # grand arbre et jungle
        q = np.array([al.normal(0, 4.5), al.uniform(11, 21), al.normal(0, 4.5)])
        M.touffe(q, al.uniform(3, 5.5), ("laurier", "chene", "buisson")[al.integers(3)], (1.1, 1.25, .9), .4)
    for _ in range(210):
        r, t = R * math.sqrt(al.uniform(.07, .86)), al.uniform(0, PI2)
        M.touffe((math.cos(t) * r, 0, math.sin(t) * r), al.uniform(1.2, 3.6), ("fougere", "palme", "laurier", "fougere", "fleurs_bleues", "coquelicots")[al.integers(6)], (1.1, 1.3, .9), .5)
    for k in range(10):
        q = P(al.integers(n), 3)
        M.touffe(q * .97 - (0, 4, 0), 5, "lierre_tombe", (1, 1.15, .85), .6)
    t = [rond(15, k, 24, 8 + 3 * math.sin(k * .52)) for k in range(25)]     # passerelle suspendue
    ruban(M, t, 1.6, Mat("larmee", "rouille", .3), .1, .9, METAL, 6)
    for k in range(0, 24, 4):
        M.poutre((t[k][0], 0, t[k][2]), t[k], .2, .2, METAL, (1, 0, 0), 9)
    M.feu((0, 9, 7), (.75, 1, .6), 30, 1.8); M.feu((14, 6, 0), (1, .7, .9), 24, 1.2); M.feu((-12, 5, -8), (.6, .9, 1), 24, 1.2)


# ------------------------------------------------------------------ 14. L'échangeur : rubans de béton
def echangeur(M):
    al = M.al
    a, b = Mat("asphalte", "herbe", .36), Mat("beton", "mousse", .26)
    def helice(R, y0, y1, t0, t1, c=(0, 0), n=40, w=9.0):
        return [(c[0] + math.cos(t) * R, y0 + (y1 - y0) * i / (n - 1), c[1] + math.sin(t) * R) for i, t in enumerate(np.linspace(t0, t1, n))]
    R = [helice(34, 0, 26, 0, PI2 * 1.75, (0, 0), 64), helice(70, 1, 15, .4, 3.6, (6, -8), 34), helice(58, 2, 20, 3.4, 6.0, (0, 6), 30),
         [(-105 + 210 * t, 17 + 3 * math.sin(t * 3.1), 26 * math.sin(t * 4)) for t in np.linspace(0, 1, 34)], [(-20 + 26 * math.sin(3 * t), 8 + 5 * t, -100 + 190 * t) for t in np.linspace(0, .86, 30)]]
    for k, r in enumerate(R):
        if k == 3:                                       # tablier rompu : on saute dans la brèche
            ruban(M, r[:19], 9, a, 1.5, .9, b, 6); ruban(M, r[22:], 9, a, 1.5, .9, b, 6)
        else:
            ruban(M, r, 9, a, 1.5, .9, b, 6)
        for i in range(2, len(r), 6):
            p = np.array(r[i])
            if k == 3 and 18 <= i <= 22 or p[1] < 5:
                continue
            M.tube([(p[0], -3, p[2]), (p[0], p[1] - 3, p[2]), (p[0], p[1] - 1.4, p[2])], [1.1, 1.1, 2.6], b, 14, pas=6)
        i = len(r) - 1                                   # fers à béton
        p, d = np.array(r[i]), norme(np.array(r[i]) - np.array(r[i - 1])); g = np.array([-d[2], 0, d[0]])
        for u in np.arange(-4, 4.1, .8):
            M.tube([p + g * u - (0, .7, 0), p + g * u - (0, .7, 0) + d * al.uniform(1, 2.6) + (0, al.uniform(-.9, .5), 0)], .04, ROUILLE, 4, pas=9, collision=False)
    M.feu((0, 34, 0), (1, .72, .4), 50, 2.4); M.feu((60, 22, 10), (1, .72, .4), 34, 1.6)


# ------------------------------------------------------------------ 15. Les pilotis : sous les maisons
def pilotis(M, L=9.0, P=7.0, h=4.2, c=(.42, .58, .62)):
    """Maison lacustre : on passe dessous, à travers, ou par le toit crevé. Eau à y = 0."""
    al = M.al
    b = Mat("bois_peint", "planches", .45, c)
    for x in np.linspace(-L / 2 - 1.5, L / 2 + 1.5, 4):
        for z in (-P / 2 - 1.5, P / 2 + 1.5):
            M.tube([(x, -9, z), (x + al.normal(0, .06), h, z)], .2, BOIS, 7, pas=9)
    M.dalle(box(-L / 2 - 2, -P / 2 - 2, L / 2 + 2, P / 2 + 2), h, .2, "planches", "planches", "planches")
    for s in (-1, 1):
        M.mur((-s * L / 2, s * P / 2), (s * L / 2, s * P / 2), h, h + 3.2, .14, [rect(L / 2 - 1.4, 0, 2.8, 2.7), rect(1, 1, 1.4, 1.3)], avant=b, arriere="planches", chant="planches")
        M.mur((s * L / 2, s * P / 2), (s * L / 2, -s * P / 2), h, h + 3.2, .14, [rect(P / 2 - 1.1, .8, 2.2, 1.6)], avant=b, arriere="planches", chant="planches")
        M.quad((-s * (L / 2 + .7), h + 3.0, s * (P / 2 + .7)), (s * (L / 2 + .7), h + 3.0, s * (P / 2 + .7)), (s * (L / 2 + .7), h + 5.6, 0), (-s * (L / 2 + .7), h + 5.6, 0), Mat("tole", "rouille", .4), 4) if al.random() < .75 else None
        M.quad((s * (L / 2 + .7), h + 2.95, s * (P / 2 + .7)), (-s * (L / 2 + .7), h + 2.95, s * (P / 2 + .7)), (-s * (L / 2 + .7), h + 5.55, 0), (s * (L / 2 + .7), h + 5.55, 0), "planches", 4)
    M.feu((L / 2 + 1.4, h + 2.2, P / 2 + 1.4), (1, .66, .34), 13, 1.0)


def passerelle(M, L=16.0, h=4.2):
    ruban(M, [(0, h - .5 * math.sin(math.pi * t), -L / 2 + L * t) for t in np.linspace(0, 1, 9)], 1.8, BOIS, .12, 0, pas=3)
    for z in (-L / 2 + 1, L / 2 - 1):
        for x in (-.8, .8):
            M.tube([(x, -9, z), (x, h + 1, z)], .14, BOIS, 6, pas=9)


# ------------------------------------------------------------------ 16. Le cimetière de bateaux : dans les coques
def coque(M, L=62.0, l=13.0, h=12.0, c=(.55, .22, .16)):
    """Coque échouée, couchée sur le flanc, étrave ouverte : couple après couple jusqu'à la poupe."""
    al = M.al
    m, i_ = Mat("metal", "rouille", .55, c), Mat("rouille", "metal", .3)
    R = rot((0, 0, 1), .22)
    n, K = 22, 9
    def P(j, k, e=0.0):
        t = j / n
        w = (l / 2 - e) * min(1, (math.sin(min(t, .5) * math.pi) ** .55 if t < .5 else (1 - (t - .5) * .5)))
        u = k / K * 2 - 1                                # -1 bâbord haut, 0 quille, 1 tribord haut
        return R @ np.array([math.copysign(abs(u) ** .75, u) * w, (h - e) * abs(u) ** 1.7 - 1.5 + e, -L / 2 + L * t])
    trous = [(al.integers(4, n - 4), al.integers(0, K)) for _ in range(9)]
    for j in range(n):
        for k in range(K):
            if j < 3 or any(abs(j - a) <= 1 and k == b for a, b in trous):
                continue
            q = [P(j, k), P(j, k + 1), P(j + 1, k + 1), P(j + 1, k)]
            M.quad(*q, m, 4); M.quad(*[P(a, b, .12) for a, b in ((j, k + 1), (j, k), (j + 1, k), (j + 1, k + 1))], i_, 4)
        if j % 2 == 0:
            for k in range(K):
                M.poutre(P(j, k, .3), P(j, k + 1, .3), .3, .4, i_, (0, 0, 1), 9)
            if j > 8 and j % 4 == 0:
                M.poutre(P(j, 0, .2), P(j, K, .2), .35, .5, i_, pas=9)
    for j in range(15, n):                               # pont arrière et château
        if j != 18:
            M.quad(P(j, K), P(j, 0), P(j + 1, 0), P(j + 1, K), Mat("larmee", "rouille", .5), 5, inverse=True); M.quad(P(j, 0) - (0, .1, 0), P(j, K) - (0, .1, 0), P(j + 1, K) - (0, .1, 0), P(j + 1, 0) - (0, .1, 0), i_, 5, inverse=True)
    b = Mat("peinture", "rouille", .4, (1, .98, .92))
    for (x0, z0, x1, z1) in ((-3.6, 0, 3.6, 0), (3.6, 0, 3.6, -7), (3.6, -7, -3.6, -7), (-3.6, -7, -3.6, 0)):
        o = R @ np.array([0, h - 1.4, L / 2 - 4])
        M.mur((x0 + o[0], z0 + o[2]), (x1 + o[0], z1 + o[2]), o[1], o[1] + 5.4, .14, [rect(2, 1, 3, 3)], avant=b)
    M.tube([R @ np.array([0, h + 3, L / 2 - 8]), R @ np.array([0, h + 9, L / 2 - 8])], 1.0, Mat("peinture", "rouille", .4, c), 14, pas=4)
    M.feu((0, 5, 8), (1, .5, .25), 20, 1.3)


# ------------------------------------------------------------------ 17. La Veilleuse : une géante de pierre, une lanterne à la main
def statue(M):
    al = M.al
    p = Mat("pierre", "mousse", .26, (1.05, 1.04, 1.0))
    M.tour((0, -3, 0), [(17, 0), (16, 6), (13, 7), (13, 10)], p, 8); M.disque((0, 7, 0), (0, 1, 0), 13, p, 8)
    # robe creuse : quatre ogives à la base, un puits de jour au centre
    n = 28
    prof = [(9.6, 7), (8.8, 15), (7.4, 24), (6.0, 33), (5.2, 40), (6.4, 46), (6.9, 51), (5.2, 55), (2.6, 57.5)]
    for (r0, y0), (r1, y1) in zip(prof, prof[1:]):
        for k in range(n):
            if y0 < 20 and k % 7 in (0, 1) or (y0 == 40 and k % 14 in (3, 4)):
                continue
            f = lambda r, q: r * (1 + .07 * math.cos(q * PI2 * 9 / n * 1.0))
            a, b, c, d = rond(f(r0, k), k, n, y0), rond(f(r0, k + 1), k + 1, n, y0), rond(f(r1, k + 1), k + 1, n, y1), rond(f(r1, k), k, n, y1)
            M.quad(b, a, d, c, p, 5); M.quad(a * (.9, 1, .9), b * (.9, 1, .9), c * (.9, 1, .9), d * (.9, 1, .9), Mat("pierre", "mousse", .2, (.75, .74, .72)), 5)
    # tête, visage simple, chignon, couronne à traverser
    M.tour((0, 57, 0), [(2.3, 0), (2.2, 2.5), (3.4, 4.5), (4.0, 7.5), (3.7, 10.5), (2.2, 12.8), (.1, 13.6)], p, 22)
    M.boite((0, 64, 3.9), (.9, 2.4, 1.0), p, rot((1, 0, 0), .25)); M.boite((0, 61.8, 3.6), (1.7, .4, .5), Mat("pierre", t=(.75, .7, .68)))
    for s in (-1, 1):
        M.boite((s * 1.5, 65.3, 3.35), (1.3, .28, .6), Mat("pierre", t=(.55, .52, .5)), rot((0, 0, 1), s * -.12))
    for k in range(14):
        a = rond(5.6, k, 14, 70); M.poutre(a, rond(5.6, k + 1, 14, 70), .7, .8, p, pas=9); M.poutre(a, a * 1.22 + (0, 3.0, 0), .6, .6, p, pas=9)
        if k % 7 == 0:
            M.poutre(a, (a[0] * .5, 67.5, a[2] * .5), .5, .5, p, pas=9)
    # bras droit levé et lanterne creuse
    M.tube([(5.5, 51, 0), (12, 55, 3), (15.5, 66, 5), (16, 74, 5)], [2.7, 2.2, 1.7, 1.3], p, 14, pas=4)
    L = np.array([16, 84, 5.0])
    for k in range(6):
        M.poutre(L + rond(4, k, 6, -7), L + rond(4, k, 6, 5), .5, .5, METAL, (1, 0, 0), 9)
    M.tour(L - (0, 8, 0), [(1, 0), (4.6, 1)], METAL, 12); M.tour(L + (0, 5, 0), [(5, 0), (.4, 5)], Mat("zinc", "mousse", .4), 12); M.tour(L + (0, 4.95, 0), [(4.9, 0), (.4, 4.9)], METAL, 12, dedans=True)
    M.feu(L, (1, .72, .34), 60, 4.0)
    # bras gauche brisé : la main est tombée dans l'herbe, doigts en l'air
    M.tube([(-5.5, 51, 0), (-10, 45, 3), (-10.5, 40, 5)], [2.7, 2.1, 1.7], p, 14, bouts=True, pas=4)
    h = np.array([-34, 0, 20.0])
    M.tube([h + (0, -3, 0), h + (0, 5, 0)], [3.4, 4.4], p, 12, bouts=True, pas=4)
    for k in range(5):
        a = -.9 + k * .45
        q = h + (math.sin(a) * 3.8, 4 if k else 1, 0)
        M.tube([q, q + (math.sin(a) * 2.2, 5 + 1.4 * math.sin(k * .8), .8), q + (math.sin(a) * 3, 9.5 + 2 * math.sin(k * .8), -.8)], [1.15, 1.0, .5], p, 10, bouts=True, pas=3)


# ------------------------------------------------------------------ 18. Le labyrinthe : haies hautes, murs qui cachent la sortie
def labyrinthe(M, n=13, c=7.0, h=5.2):
    al = M.al
    f = Mat("feuilles", "herbe", .3, (.62, .95, .55))
    vus = np.zeros((n, n), bool); mur = np.ones((2, n + 1, n + 1), bool)     # 0 : mur au nord, 1 : mur à l'ouest
    pile = [(n // 2, 0)]; vus[n // 2, 0] = True
    while pile:
        x, z = pile[-1]
        v = [(x + a, z + b) for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= x + a < n and 0 <= z + b < n and not vus[x + a, z + b]]
        if not v:
            pile.pop(); continue
        u, w = v[al.integers(len(v))]
        if u != x: mur[1, max(u, x), z] = False
        else: mur[0, x, max(w, z)] = False
        vus[u, w] = True; pile.append((u, w))
    for _ in range(26):
        mur[al.integers(2), al.integers(1, n), al.integers(1, n)] = False     # quelques boucles : jamais de cul-de-sac trop long
    m = n // 2
    mur[0, m, 0] = mur[0, m, n] = mur[1, 0, m] = mur[1, n, m] = False
    o = -n * c / 2
    for x in range(m - 1, m + 2):
        for z in range(m - 1, m + 2):
            if x > m - 1: mur[1, x, z] = False
            if z > m - 1: mur[0, x, z] = False
    for x in range(n + 1):
        for z in range(n + 1):
            for k in (0, 1):
                if not mur[k, x, z] or (k == 0 and x == n) or (k == 1 and z == n):
                    continue
                q = (o + (x + .5) * c, h / 2 - .3, o + z * c) if k == 0 else (o + x * c, h / 2 - .3, o + (z + .5) * c)
                hh = h + al.normal(0, .25)
                M.boite(q, (c + 1.3, hh, 1.4) if k == 0 else (1.4, hh, c + 1.3), f, None, 2.4, faces="xXYzZ")
                for _ in range(5):
                    M.touffe((q[0] + al.uniform(-3, 3) * (k == 0), hh - .7, q[2] + al.uniform(-3, 3) * (k == 1)), al.uniform(.9, 1.6), "buisson", (.95, 1.25, .8), .4)
    M.tour((0, 0, 0), [(3, 0), (3, .8), (2.4, .9)], PIERRE, 20)              # kiosque central à colonnes
    for k in range(8):
        a = rond(6.5, k, 8); M.tube([a, a + (0, 7, 0)], .42, PIERRE, 12, pas=5)
    M.dalle(Point(0, 0).buffer(7.3, 8).difference(Point(0, 0).buffer(3.4, 8)), 7.8, .8, PIERRE, "platre", PIERRE)
    M.feu((0, 4, 0), (1, .75, .42), 24, 1.6)


# ------------------------------------------------------------------ 19. Le circuit : portiques, tunnel et tribune
def tribune(M):
    M.densite = 2.5
    for k in range(9):
        M.boite((0, .5 + k * .85, k * 1.5), (60, .5, 1.6), Mat("beton", "mousse", .3), pas=6)
    for x in np.linspace(-30, 30, 7):
        M.poutre((x, 0, 13), (x, 14, 13), .6, .6, METAL, (1, 0, 0), 6); M.poutre((x, 14, 14), (x, 11.5, -3), .4, .7, METAL, pas=9); M.poutre((x, 0, 13), (x, 7, 12), .5, .5, BETON, pas=9)
    M.quad((-31, 14.6, 14), (31, 14.6, 14), (31, 12, -4), (-31, 12, -4), Mat("tole", "rouille", .4, (.9, .3, .25)), 6); M.quad((31, 14.4, 14), (-31, 14.4, 14), (-31, 11.8, -4), (31, 11.8, -4), "tole", 6)
    for x in (-20, 0, 20):
        M.feu((x, 11, -2), (.8, .9, 1), 26, 1.3)


def portail(M, c=(.9, .25, .2)):
    """Portique de circuit, en pneus et en toile."""
    m = Mat("peinture", "rouille", .3, c)
    for s in (-1, 1):
        for k in range(7):
            M.tour((s * 6.5, k * .75, 0), [(.5, 0), (1.0, .1), (1.0, .62), (.5, .72)], Mat("asphalte", t=(.35, .35, .36) if k % 2 else c), 14)
        M.poutre((s * 6.5, 0, 0), (s * 6.5, 8, 0), .35, .35, METAL, (1, 0, 0), 9)
    M.boite((0, 7.4, 0), (14, 1.8, .4), m, pas=4)
    for k in range(10):
        M.boite((-6.3 + k * 1.4, 7.4 + (.45 if k % 2 else -.45), .22), (1.4, .9, .06), Mat("peinture", t=(.08, .08, .08)), pas=9); M.boite((-6.3 + k * 1.4, 7.4 + (.45 if k % 2 else -.45), -.22), (1.4, .9, .06), Mat("peinture", t=(.08, .08, .08)), pas=9)


# ------------------------------------------------------------------ 20. La base : plonger dans les silos
def silo_missile(M, R=9.0, P=46.0):
    """Puits vertical : on tombe, on freine, on remonte. Origine au bord."""
    b = Mat("beton", "mousse", .2, (.8, .8, .78))
    M.tour((0, -P, 0), [(R, 0), (R, P + .6)], b, 28, dedans=True); M.disque((0, -P + .3, 0), (0, 1, 0), R, Mat("larmee", "rouille", .5), 28)
    M.dalle(Point(0, 0).buffer(R + 7, 8).difference(Point(0, 0).buffer(R, 8)), .7, 2.5, Mat("beton_sol", "mousse", .3), None, "beton")
    for y in (-8, -18, -28, -38):
        t = int(-y / 10)
        M.dalle(Point(0, 0).buffer(R, 8).difference(Point(0, 0).buffer(R - 2.2, 8)).difference(box(-3, -R - 1, 3, 0) if t % 2 else box(-3, 0, 3, R + 1)), y, .2, "larmee", "larmee", "metal")
        for k in range(0, 16, 2):
            a = rond(R - 2.3, k, 16, y); M.poutre(a, a + (0, 1, 0), .06, .06, METAL, (1, 0, 0), 9, collision=False)
        for s in (-1, 1):
            M.feu((s * (R - .8), y + 3, 0), (1, .35, .2), 16, 1.2)
    M.tour((0, -P, 0), [(1.6, 0), (1.6, 16), (1.2, 19), (.1, 23)], Mat("peinture", "rouille", .3, (.75, .8, .72)), 18)
    for s in (-1, 1):                                    # vantaux ouverts
        M.boite((s * (R + 5), 5.6, 0), (1.2, 10, R * 1.9), Mat("metal", "rouille", .4, (.6, .64, .5)), rot((0, 0, 1), -s * .25), 4)
        M.poutre((s * (R + 1), .7, 3), (s * (R + 4.4), 6, 3), .4, .4, METAL)


def radome(M, R=8.5, troue=1):
    """Grande boule blanche à facettes, percée, posée sur sa tourelle : on y entre et on en sort."""
    al = M.al
    m, i_ = Mat("peinture", "mousse", .16, (1.12, 1.12, 1.1)), Mat("metal", "rouille", .3, (.8, .82, .8))
    n, K = 14, 9
    c = np.array([0, 6 + R * .8, 0])
    P = lambda k, j, r: c + np.array([math.cos(PI2 * k / n) * math.cos(j) * r, math.sin(j) * r, math.sin(PI2 * k / n) * math.cos(j) * r])
    js = np.linspace(-.95, math.pi / 2, K + 1)
    for j in range(K):
        for k in range(n):
            if (j in (2, 3, 4) and k in (2, 3)) or (j in (2, 3, 4) and k in (9, 10)) or (troue and al.random() < .12):
                continue
            q = [(k, js[j]), (k + 1, js[j]), (k + 1, js[j + 1]), (k, js[j + 1])]
            M.quad(*[P(a, b, R) for a, b in (q[1], q[0], q[3], q[2])], m, 5); M.quad(*[P(a, b, R - .15) for a, b in q], i_, 5)
    M.tour((0, -2, 0), [(R * .62, 0), (R * .6, 8.4)], BETON, 16); M.disque((0, 6.4, 0), (0, 1, 0), R * .7, "larmee", 16)
    M.tube([(0, 6.4, 0), (0, 11, 0)], .5, METAL, 10, pas=9)
    M.feu((0, 6 + R * .8, 0), (.7, .9, 1), 20, 1.6)


# ------------------------------------------------------------------ 21. Le festival : scène, tours de son, guirlandes
def scene(M):
    n = Mat("metal", "rouille", .25, (.32, .33, .36))
    M.dalle(box(-20, -10, 20, 8), 2.0, 2.0, Mat("planches", "mousse", .3), None, "planches")
    for x in (-20, -7, 7, 20):
        for z in (-10, 8):
            treillis(M, (x, 0, z), (x, 19, z), 1.2, n, 8, .14)
    for z in (-10, 8):
        treillis(M, (-20, 19, z), (20, 19, z), 1.4, n, 16, .14)
    for x in (-20, -7, 7, 20):
        treillis(M, (x, 19, -10), (x, 19, 8), 1.2, n, 7, .14)
    t = [(x, 24 + 2.5 * math.cos(x / 20 * 1.5)) for x in np.linspace(-23, 23, 9)]
    for (x0, y0), (x1, y1) in zip(t, t[1:]):
        if abs(x0 + x1) > 8:
            M.quad((x0, y0, 10), (x1, y1, 10), (x1, y1 - 5, -12), (x0, y0 - 5, -12), Mat("peinture", "mousse", .3, (.55, .25, .5)), 6); M.quad((x1, y1 - .1, 10), (x0, y0 - .1, 10), (x0, y0 - 5.1, -12), (x1, y1 - 5.1, -12), Mat("peinture", t=(.4, .2, .38)), 6)
    for s in (-1, 1):
        for k in range(8):
            M.boite((s * 25, 17 - k * 1.25, 8 + .04 * k * k), (3.2, 1.15, 1.6), Mat("metal", "mousse", .15, (.12, .12, .13)), rot((1, 0, 0), .05 * k), 9)
        M.poutre((s * 25, 0, 9), (s * 25, 20, 8), .3, .3, n, (1, 0, 0), 9)
    for i, (x, c) in enumerate(((-14, (1, .3, .6)), (0, (.4, .8, 1)), (14, (1, .75, .3)))):
        M.feu((x, 17, 4), c, 30, 2.0)
    M.enseigne("musique", (0, 21, 10.8), (0, 0, 1), 12)


def tour_son(M):
    n = Mat("metal", "rouille", .3, (.4, .4, .42))
    for x in (-3, 3):
        for z in (-3, 3):
            M.poutre((x, 0, z), (x, 16, z), .18, .18, n, (1, 0, 0), 9)
    for i, y in enumerate((5, 10, 15)):
        M.dalle(box(-3.2, -3.2, 3.2, 3.2).difference(box(-1.6, -1.6, 1.6, 1.6) if i < 2 else box(9, 9, 10, 10)), y, .12, "planches", "planches", "metal")
        for a, b in (((-3, -3), (3, -3)), ((3, 3), (-3, 3))):
            M.poutre((a[0], y - 5, a[1]), (b[0], y, b[1]), .08, .08, n, pas=9, collision=False)
    M.feu((0, 14, 0), (.8, .5, 1), 22, 1.6)


# ------------------------------------------------------------------ 22. En mer : les forts, la plateforme
def fort(M, R=9.0):
    """Fort sur quatre jambes, comme un insecte ; on passe dessous et par les fenêtres. Eau à y = 0."""
    m = Mat("metal", "rouille", .62, (.62, .44, .34))
    H = 19
    for k in range(4):
        a = rond(1, k + .5, 4)
        M.tube([a * 15 + (0, -44, 0), a * 12 + (0, 0, 0), a * 7.4 + (0, H, 0)], [1.5, 1.3, 1.1], Mat("beton", "mousse", .4), 12, pas=8)
        b = rond(1, k + 1.5, 4)
        M.poutre(a * 11 + (0, 5, 0), b * 11 + (0, 5, 0), .5, .5, METAL, pas=9)
    n = 8
    for (y0, y1) in ((H, H + 5), (H + 5, H + 10)):
        for k in range(n):
            a, b = rond(R, k + .5, n), rond(R, k + 1.5, n)
            t = [rect(1.9, 1.0, 2.9, 2.8)] if (k + int(y0)) % 2 else [rect(1.2, 1.6, 1.4, 1.4), rect(4.2, 1.6, 1.4, 1.4)]
            M.mur((b[0], b[2]), (a[0], a[2]), y0, y1, .3, t, avant=m, arriere=Mat("peinture", "rouille", .5, (.7, .8, .72)), chant="metal")
    O = Point(0, 0).buffer(R + .1, 2)
    for y in (H, H + 5, H + 10):
        M.dalle(O.difference(Point(1.5, 0).buffer(2.4)), y, .3, Mat("larmee", "rouille", .5), "metal", "rouille")
    M.boite((-4, H + 11.4, -3), (4, 2.6, 3.4), m); M.tube([(4, H + 10, 3), (4, H + 20, 3)], .16, METAL, 7, pas=9)
    M.feu((0, H + 3, 0), (1, .62, .3), 18, 1.4); M.feu((4, H + 20, 3), (1, .15, .1), 18, 1.0)


def passerelle_mer(M, L=38.0, h=20.0):
    treillis(M, (0, h + 1.2, -L / 2), (0, h + 1.2, L / 2), 2.4, ROUILLE, 12, .16)
    M.dalle(box(-1.1, -L / 2, 1.1, L / 2).difference(box(-2, 4, 2, 8)), h + .15, .1, "larmee", "larmee", "metal")


def plateforme(M):
    al = M.al
    j, m = Mat("peinture", "rouille", .42, (.95, .68, .20)), Mat("metal", "rouille", .5)
    for x in (-24, 24):
        for z in (-18, 18):
            M.tube([(x, -45, z), (x, 24, z)], 2.2, j, 16, pas=8)
        treillis(M, (x, 8, -18), (x, 8, 18), 2.2, j, 7, .3)
    for z in (-18, 18):
        treillis(M, (-24, 8, z), (24, 8, z), 2.2, j, 9, .3); M.poutre((-24, 8, z), (24, 22, z), .7, .7, j); M.poutre((24, 8, z), (-24, 22, z), .7, .7, j)
    S = box(-32, -25, 32, 25)
    M.dalle(S.difference(unary_union([box(-6, -6, 6, 6), box(14, -20, 22, -10)])), 24, 1.2, Mat("larmee", "rouille", .4), m, j)
    M.dalle(S.difference(unary_union([box(-6, -6, 6, 6), box(-28, 8, -14, 20)])), 34, 1.0, Mat("larmee", "rouille", .4), m, j)
    for x in np.linspace(-30, 30, 6):
        for z in (-23, 23):
            M.poutre((x, 24, z), (x, 33, z), .5, .5, j, (1, 0, 0), 9)
    for _ in range(15):                                  # usine à tuyaux entre les ponts
        z = al.uniform(-20, 20); y = al.uniform(25.5, 32)
        if abs(z) < 7: continue
        M.tube([(-29, y, z), (al.uniform(-8, 0), y, z), (al.uniform(1, 8), y, z + al.uniform(-3, 3)), (29, y, z)], al.uniform(.2, .55), Mat("peinture", "rouille", .4, ((.9, .9, .85), (.3, .5, .7), (.8, .3, .2))[al.integers(3)]), 10, pas=6)
    for k in range(4):
        M.tour((-20 + k * 7, 34, -16), [(2.6, 0), (2.6, 7), (1.2, 8.5)], Mat("peinture", "rouille", .35, (.92, .92, .9)), 18)
    treillis(M, (0, 34, 0), (0, 86, 0), 8.5, j, 9, .5)   # derrick creux : on monte dedans
    a, b = np.array([30, 35, -22.0]), np.array([62, 62, -40.0])
    treillis(M, a, b, 2.0, m, 12, .2); M.feu(b, (1, .45, .12), 60, 4.0)
    M.tour((-38, 40, 14), [(1, -14), (10, 0), (10, .8)], Mat("beton_sol", "mousse", .2, (.5, .7, .55)), 24); M.disque((-38, 40.8, 14), (0, 1, 0), 10, Mat("beton_sol", "mousse", .2, (.5, .7, .55)), 24)
    M.boite((22, 40, 14), (16, 12, 16), Mat("peinture", "rouille", .35, (.95, .95, .92)), pas=5)
    for s in (-1, 1):
        treillis(M, (s * 30, 35, 20), (s * 30, 50, 20), 1.6, j, 5, .2); treillis(M, (s * 30, 50, 20), (s * 48, 58, 42), 1.4, j, 9, .16)
    for x, z in ((0, 0), (-26, -20), (26, 20)):
        M.feu((x, 31, z), (1, .8, .5), 34, 2.0)
    M.feu((0, 87, 0), (1, .12, .08), 30, 1.4)


# ------------------------------------------------------------------ 23. La mine : chevalement, bande transporteuse, terril
def chevalement(M):
    r = Mat("rouille", "metal", .3, (.9, .55, .45))
    H = 40
    for x in (-5, 5):
        for z in (-5, 5):
            M.poutre((x, -2, z), (x * .6, H, z * .6), .7, .7, r, (1, 0, 0), 8)
        M.poutre((x, -2, 26), (x * .6, H - 3, 3), .9, .9, r, (1, 0, 0), 8)
    for y in np.arange(8, H, 8):
        k = 5 - 2 * y / H
        for a, b in (((-k, -k), (k, -k)), ((k, -k), (k, k)), ((k, k), (-k, k)), ((-k, k), (-k, -k))):
            M.poutre((a[0], y, a[1]), (b[0], y, b[1]), .35, .35, r, pas=9)
    for s in (-1, 1):                                    # molettes : deux grandes roues à rayons
        for k in range(20):
            P = lambda q: np.array([s * 1.8, H + 3.4 + math.cos(q) * 3.4, math.sin(q) * 3.4])
            M.poutre(P(PI2 * k / 20), P(PI2 * (k + 1) / 20), .35, .4, ROUILLE, (1, 0, 0), 9)
            if k % 4 == 0:
                M.poutre((s * 1.8, H + 3.4, 0), P(PI2 * k / 20), .14, .14, ROUILLE, (1, 0, 0), 9)
        M.poutre((s * 3, H, 0), (s * 3, H + 3.4, 0), .5, .5, r, (1, 0, 0), 9)
    M.dalle(box(-4, -4, 4, 5).difference(box(-1.6, -1.6, 1.6, 1.6)), H, .3, "larmee", "larmee", "metal")
    b = Mat("brique", "suie" if False else "mousse", .2)
    for a, c, t in (((-11, 40), (11, 40), [arche(11, 6, 7)]), ((11, 26), (-11, 26), [arche(11, 6, 7)]), ((11, 40), (11, 26), [rect(4, 2, 6, 5)]), ((-11, 26), (-11, 40), [rect(4, 2, 6, 5)])):
        M.mur(a, c, -2, 11, .5, [type(g)([(x, y + 2) for x, y in g.exterior.coords]) for g in t], avant=b, chant="brique")
    for s in (-1, 1):
        M.quad((-12, 10.8, 33 + s * 8), (12, 10.8, 33 + s * 8), (12, 15, 33), (-12, 15, 33), Mat("tole", "rouille", .5), 6, inverse=s < 0); M.quad((12, 10.7, 33 + s * 8), (-12, 10.7, 33 + s * 8), (-12, 14.9, 33), (12, 14.9, 33), "planches", 6, inverse=s < 0)
    M.feu((0, H + 8, 0), (1, .15, .1), 20, 1); M.feu((0, 7, 33), (1, .75, .45), 26, 1.6)


def convoyeur(M, L=78.0, H=24.0):
    """Galerie inclinée sur pattes, creuse sur toute sa longueur : un tunnel qui monte."""
    a, b = np.array([0, 3.0, -L / 2]), np.array([0, H, L / 2])
    n = 13
    d = b - a
    for i in range(n):
        p, q = a + d * i / n, a + d * (i + 1) / n
        for s in (-1, 1):
            M.poutre(p + (s * 2, 0, 0), q + (s * 2, 0, 0), .3, .3, ROUILLE, pas=9); M.poutre(p + (s * 2, 3.8, 0), q + (s * 2, 3.8, 0), .3, .3, ROUILLE, pas=9); M.poutre(p + (s * 2, 0, 0), p + (s * 2, 3.8, 0), .25, .25, ROUILLE, (1, 0, 0), 9)
            if M.al.random() < .62:
                w = [p + (s * 2.1, 0, 0), q + (s * 2.1, 0, 0), q + (s * 2.1, 3.8, 0), p + (s * 2.1, 3.8, 0)]
                M.quad(*w, Mat("tole", "rouille", .55), 6, inverse=s > 0); M.quad(*[x - (s * .06, 0, 0) for x in w], Mat("tole", "rouille", .55), 6, inverse=s < 0)
        if i not in (4, 9):
            M.quad(p + (-2, 0, 0), q + (-2, 0, 0), q + (2, 0, 0), p + (2, 0, 0), BOIS, 6); M.quad(p + (2, -.1, 0), q + (2, -.1, 0), q + (-2, -.1, 0), p + (-2, -.1, 0), BOIS, 6)
        if M.al.random() < .8:
            M.quad(p + (-2.3, 4, 0), q + (-2.3, 4, 0), q + (2.3, 4, 0), p + (2.3, 4, 0), Mat("tole", "rouille", .5), 6); M.quad(p + (2.3, 3.9, 0), q + (2.3, 3.9, 0), q + (-2.3, 3.9, 0), p + (-2.3, 3.9, 0), "tole", 6)
        if i % 4 == 2:
            for s in (-1, 1):
                M.poutre((s * 4, -4, p[2]), p + (s * 1.8, -.2, 0), .4, .4, ROUILLE, (1, 0, 0), 9)


# ------------------------------------------------------------------ 24. Les ballons : un slalom dans le ciel
def ballon(M, H=34.0, c=((.85, .28, .22), (.96, .82, .5))):
    """Montgolfière retenue par ses cordes ; l'enveloppe est trouée, on peut voler dedans. Origine au piquet."""
    al = M.al
    R, n = 9.5, 20
    prof = [(2.6, 0), (5.4, 3.6), (8.2, 7.4), (9.5, 12), (9.0, 16.4), (6.6, 20), (3.4, 22.2)]
    for j, ((r0, y0), (r1, y1)) in enumerate(zip(prof, prof[1:])):
        for k in range(n):
            if (j in (2, 3) and (k % n) in (4, 5, 6)) or (j == 3 and k in (14, 15)):
                continue
            m = Mat("peinture", "mousse", .12, c[(k // 2) % 2])
            a, b, d, e = rond(r0, k, n, H + y0), rond(r0, k + 1, n, H + y0), rond(r1, k + 1, n, H + y1), rond(r1, k, n, H + y1)
            M.quad(b, a, e, d, m, 5); M.quad(a * (.985, 1, .985), b * (.985, 1, .985), d * (.985, 1, .985), e * (.985, 1, .985), m, 5)
    for k in range(4):
        a = rond(1.3, k + .5, 4)
        M.tube([a * 1.9 + (0, H, 0), a + (0, H - 4.6, 0)], .04, METAL, 4, pas=9, collision=False)
    o = Mat("planches", "ecorce", .5, (1.0, .8, .55))
    for s in (-1, 1):
        M.boite((s * 1.1, H - 5.3, 0), (.14, 1.4, 2.3), o); M.boite((0, H - 5.3, s * 1.1), (2.3, 1.4, .14), o)
    M.boite((0, H - 6, 0), (2.3, .14, 2.3), o)
    for k in range(3):
        a = rond(13, k, 3); M.tube([a - (0, 1, 0), (a[0] * .08, H - 5.9, a[2] * .08)], .06, METAL, 5, pas=30)
    M.feu((0, H - 1.5, 0), (1, .6, .25), 26, 2.2)


# ------------------------------------------------------------------ 25. Le champ d'antennes : mâts et haubans
def antenne(M, H=58.0):
    r = Mat("peinture", "rouille", .3, (.92, .30, .22))
    treillis(M, (0, -1, 0), (0, H, 0), 1.4, r, 22, .14)
    for y, R in ((H * .45, 5.0), (H * .78, 3.6)):        # couronnes : de quoi enfiler
        for k in range(18):
            M.poutre(rond(R, k, 18, y), rond(R, k + 1, 18, y), .22, .22, METAL, pas=9)
        for k in range(3):
            M.poutre((0, y, 0), rond(R, k, 3, y), .12, .12, METAL, pas=9)
    for k in range(3):
        for f, d in ((.5, 20), (.97, 32)):
            a = rond(d, k + .5, 3); M.tube([a, (a[0] * .02, H * f, a[2] * .02)], .05, METAL, 4, pas=30)
        M.boite(rond(32, k + .5, 3, .3), (1.6, 1.4, 1.6), BETON)
    M.feu((0, H + .5, 0), (1, .12, .08), 26, 1.4)


# ------------------------------------------------------------------ petits lieux : de quoi jouer entre deux grands
def moulin(M):
    p = Mat("platre", "pierre", .35, (1.05, 1.02, .95))
    n = 14
    for j, (y0, y1) in enumerate(((-2, 4), (4, 8), (8, 12))):
        f = lambda y: 4.6 - y * .12
        for k in range(n):
            if (j == 0 and k in (0, 7)) or (j == 1 and k in (3, 10)) or (j == 2 and k in (5, 6)):
                continue
            a, b, c, d = rond(f(y0), k, n, y0), rond(f(y0), k + 1, n, y0), rond(f(y1), k + 1, n, y1), rond(f(y1), k, n, y1)
            M.quad(b, a, d, c, p, 4); M.quad(a * (.88, 1, .88), b * (.88, 1, .88), c * (.88, 1, .88), d * (.88, 1, .88), p, 4)
    M.tour((0, 12, 0), [(3.8, 0), (.1, 4)], Mat("ardoise", "mousse", .3), 14)
    for k in range(4):
        R = rot((0, 0, 1), k * math.pi / 2 + .5); o = np.array([0, 11.5, 4.6])
        M.poutre(o, o + R @ (0, 11, 0), .25, .25, BOIS, (0, 0, 1), 9)
        for u in range(2, 11):
            if M.al.random() < .8: M.poutre(o + R @ (-.1, u, 0), o + R @ (2.1, u, 0), .08, .08, BOIS, pas=9)
    M.tube([(0, 11.5, 0), (0, 11.5, 4.7)], .3, BOIS, 8, pas=9)


def chapelle(M):
    p = Mat("pierre", "mousse", .34)
    X, Z = 4.5, 9.0
    for s in (-1, 1):
        M.mur((s * X, s * Z), (s * X, -s * Z), -2, 6, .6, [arche(4 + 5 * k, 1.9, 5.6) for k in range(3)], avant=p, chant="pierre")
        t = [arche(X, 3.4, 6.4), Point(X, 9.8).buffer(1.3)]
        M.mur((-s * X, s * Z), (s * X, s * Z), -2, 13, .6, t, avant=p, chant="pierre", forme=__import__("shapely").geometry.Polygon([(0, 0), (9, 0), (9, 8), (4.5, 15), (0, 8)]))
    for k in range(4):
        z = -Z + 2 + k * 4.6
        for s in (-1, 1):
            M.poutre((s * X, 5.9, z), (0, 11.6, z), .3, .4, BOIS, pas=9)
    M.quad((-X - .4, 5.6, -Z), (-X - .4, 5.6, 2), (0, 12, 2), (0, 12, -Z), Mat("ardoise", "mousse", .4), 5, inverse=False)
    M.feu((0, 4, -5), (1, .66, .34), 16, 1.0)


def tour_guet(M):
    for x in (-2.4, 2.4):
        for z in (-2.4, 2.4):
            M.poutre((x * 1.4, -2, z * 1.4), (x, 15, z), .35, .35, BOIS, (1, 0, 0), 8)
    for y in (4, 8, 12):
        for a, b in (((-1, -1), (1, -1)), ((1, -1), (1, 1)), ((1, 1), (-1, 1)), ((-1, 1), (-1, -1))):
            k = 3.36 - y * .062
            M.poutre((a[0] * k, y, a[1] * k), (b[0] * k, y, b[1] * k), .2, .2, BOIS, pas=9)
    M.dalle(box(-3.4, -3.4, 3.4, 3.4).difference(box(-1.3, -1.3, 1.3, 1.3)), 13.6, .2, "planches", "planches", "planches")
    for s in (-1, 1):
        M.boite((s * 3.3, 14.1, 0), (.12, .9, 6.6), BOIS); M.boite((0, 14.1, s * 3.3), (6.6, .9, .12), BOIS)
        M.quad((-4, 17, s * 4), (4, 17, s * 4), (4, 19, 0), (-4, 19, 0), Mat("tole", "rouille", .5), 5, inverse=s < 0); M.quad((4, 16.9, s * 4), (-4, 16.9, s * 4), (-4, 18.9, 0), (4, 18.9, 0), "planches", 5, inverse=s < 0)
    for x in (-3.3, 3.3):
        for z in (-3.3, 3.3): M.poutre((x, 13.6, z), (x, 17.2, z), .16, .16, BOIS, (1, 0, 0), 9)
    M.feu((0, 16.4, 0), (1, .7, .4), 14, .9)


def menhirs(M):
    al = M.al
    for k in range(11):
        a = rond(11, k, 11)
        if k == 4: continue
        h = al.uniform(4.5, 7.5)
        M.tour(a - (0, 1.5, 0), [(1.3, 0), (1.45, h * .4), (1.0, h * .85), (.35, h + 1.5)], ROCHE, 7)
        if k % 3 == 0 and k < 9:
            b = rond(11, k + 1, 11)
            M.poutre(a + (0, 5.4, 0), b + (0, 5.4, 0), 1.7, 1.2, ROCHE, pas=3)
    M.boite((0, .5, 0), (3.4, 1.1, 2), ROCHE, .4)


def tuyaux(M):
    """Chantier d'égout : de gros tuyaux de béton posés en vrac, tous traversables."""
    al = M.al
    for x, y, z, a in ((-6, 0, 0, 0), (0, 0, 1, .05), (6.1, 0, -1, -.04), (-3, 4.9, 0, .02), (3, 4.9, 0, 0), (17, 0, 4, 1.2), (-19, 0, -5, .7)):
        d = rot_y(a) @ np.array([0, 0, 5.5]); c = np.array([x, y + 2.7, z])
        M.tube([c - d, c + d], 2.8, BETON, 20, pas=5); M.tube([c + d, c - d], 2.45, Mat("beton", "mousse", .4, (.8, .8, .78)), 20, pas=5, dedans=True)
        for s in (-1, 1): M.disque(c + d * s, d * s, 2.8, BETON, 20, r0=2.45)


def tetes(M):
    """Trois visages de pierre à demi enterrés, bouches ouvertes."""
    for x, z, a, e in ((0, 0, 0, 1.0), (13, 5, .5, .7), (-12, 7, -.4, .8)):
        R = rot_y(a); q = lambda *p: R @ (np.array(p) * e) + (x, 0, z)
        m = Mat("roche", "mousse", .3, (.95, .95, .92))
        for s in (-1, 1): M.boite(q(s * 2.6, 3, 0), np.array((1.8, 8, 4)) * e, m, a, 3); M.boite(q(s * 1.5, 7.0, 2.1), np.array((1.8, .5, .9)) * e, m, a, 3)
        M.boite(q(0, 8.6, -.2), np.array((7, 3.6, 4.4)) * e, m, a, 3); M.boite(q(0, 5.6, 1.9), np.array((1.3, 3, 1.6)) * e, m, a, 3); M.boite(q(0, 4.6, 0), np.array((3.6, 1.2, 4)) * e, m, a, 3)
