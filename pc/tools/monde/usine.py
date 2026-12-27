"""La zone industrielle des Forges et le stade de Sainte-Aube, devenu arène."""
import math
import numpy as np
from shapely.geometry import Point, box
from outils import Mat, breche, norme, rot_y
from infra import FER, ROUILLE
import meubles as F

AC = Mat("metal", "rouille", .62, (.50, .46, .42))
TO = Mat("tole", "rouille", .62, (.62, .60, .56))
BR = Mat("brique", "mousse", .24)


def cheminee(M, h=58.0, r=3.0):
    M.tour((0, 0, 0), [(r * 1.5, 0), (r * 1.4, 4), (r, 5), (r * .68, h), (r * .8, h + .2), (r * .8, h + 1.6), (r * .55, h + 1.6)], BR, 22)
    M.tour((0, 0, 0), [(r * .95, 4), (r * .55, h + 1.6)], Mat("brique", t=(.35, .30, .28)), 22, dedans=True)
    for y in range(9, int(h), 7):
        k = r * (1 - .32 * (y - 5) / (h - 5))
        M.tour((0, y, 0), [(k + .03, 0), (k + .10, .02), (k + .10, .2), (k + .03, .22)], ROUILLE, 22)
    for y in np.arange(5, h, .45):
        k = r * (1 - .32 * (y - 5) / (h - 5)) + .2
        M.boite((0, y, k), (.5, .04, .04), FER, pas=9, collision=False)


def haut_fourneau(M):
    """Haut-fourneau de 52 m : cuve, cowpers, monte-charge, passerelles, halle de coulée ouverte."""
    al = M.al
    M.tour((0, 0, 0), [(6.0, 0), (6.0, 7), (7.2, 9), (7.4, 14), (5.4, 27), (4.6, 34), (4.8, 35), (3.0, 38), (2.4, 42), (.02, 43)], AC, 26)
    for y, r in ((9, 9.6), (18, 9.4), (27, 8.4), (35, 7.8)):
        t = Point(0, 0).buffer(r, 5).difference(Point(0, 0).buffer(r - 2.6, 5))
        M.dalle(t.difference(breche(r - 1, .5, 1.2, 1.3, al)), y, .12, Mat("larmee", "rouille", .5), None, FER)
        for i in range(12):
            a, b = i * math.pi / 6, (i + 1) * math.pi / 6
            F.garde_corps(M, (r * math.cos(a), y, r * math.sin(a)), (r * math.cos(b), y, r * math.sin(b)), 1.05, FER, 2.6, manque=.2)
    for i in range(8):
        a = i * math.pi / 4 + .2
        M.boite((9.0 * math.cos(a), 17.5, 9.0 * math.sin(a)), (.7, 35, .7), AC, rot_y(-a), 5)
    a0 = 0
    M.tube([(7.9 * math.cos(a), 6.2, 7.9 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 25)], .9, ROUILLE, 10, pas=9)
    for i in range(10):
        a = i * math.pi / 5
        M.tube([(7.9 * math.cos(a), 6.2, 7.9 * math.sin(a)), (6.6 * math.cos(a), 4.2, 6.6 * math.sin(a)), (5.6 * math.cos(a), 4.0, 5.6 * math.sin(a))], .3, ROUILLE, 7, pas=9)
    for i, x in enumerate((-22, -31, -40)):                    # cowpers
        M.tour((x, 0, -5), [(3.9, 0), (3.9, 27), (3.6, 29), (2.2, 31), (.02, 31.8)], TO, 20)
        for y in (7, 14, 21):
            M.tour((x, y, -5), [(3.93, 0), (4.05, .05), (3.93, .3)], ROUILLE, 20)
        M.tube([(x, 29, -5), (x, 34, -5), (x + 4, 36, -3)], .8, AC, 10, pas=4)
    M.tube([(-44, 36, -3), (-8, 36, -3), (-4, 40, 0), (0, 41, 0)], 1.2, ROUILLE, 12, pas=4)
    M.tube([(-44, 4.6, 0), (-10, 4.6, 0), (-7.8, 6.2, 0)], 1.1, AC, 12, pas=4)
    for x in (-42, -30, -18):
        M.boite((x, 2, 0), (.6, 4, 2.4), AC, pas=4)
    for s in (-1.5, 1.5):                                      # rampe du monte-charge
        M.poutre((38, 1, s), (3, 40, s), .5, 1.1, AC, (0, 0, 1), 5, ipn=True)
    for k in range(18):
        t = k / 18
        p = np.array([38 - 35 * t, 1 + 39 * t, 0])
        M.poutre(p + (0, 0, -1.5), p + (0, 0, 1.5), .2, .2, AC, pas=9)
        if k in (5, 10, 14):
            for s in (-1.5, 1.5):
                M.poutre(p + (0, 0, s), (p[0], 0, s * 2.2), .4, .4, AC, (0, 0, 1), 5)
    M.boite((24, 17.6, 0), (2.4, 1.8, 2.2), ROUILLE, pas=2)
    # halle de coulée, vers +z
    for x in np.linspace(-13, 13, 5):
        for z in (9, 20, 31):
            M.boite((x, 5.5, z), (.55, 11, .55), AC, pas=5)
        M.poutre((x, 11, 7), (x, 11, 32), .4, .8, AC, pas=4, ipn=True)
        M.poutre((x, 11, 7), (x, 15, 19.5), .3, .5, AC, (1, 0, 0), 4); M.poutre((x, 15, 19.5), (x, 11, 32), .3, .5, AC, (1, 0, 0), 4)
    for x0 in np.arange(-14, 14, 2.8):
        for z0, y0, z1, y1 in ((6.6, 10.9, 19.5, 15.1), (32.4, 10.9, 19.5, 15.1)):
            for k in range(4):
                if al.random() < .24:
                    continue
                a, b = k / 4, (k + 1) / 4
                p = lambda x, t: (x, y0 + (y1 - y0) * t, z0 + (z1 - z0) * t)
                q = [p(x0, a), p(x0 + 2.8, a), p(x0 + 2.8, b), p(x0, b)]
                M.quad(*q, TO, 4, inverse=z0 < 19); M.quad(*q, Mat("tole", "rouille", .7), 4, inverse=z0 > 19)
    M.dalle(box(-15, 6.5, 15, 33), .5, .5, Mat("beton_sol", "gravats", .5), None, "beton")
    for z in (12, 18, 24):
        M.boite((0, .55, z), (1.2, .2, 6), Mat("rouille"), pas=3)
    for x in (-9, 9):
        M.tour((x, .5, 27), [(1.0, 0), (1.6, .3), (1.9, 2.6), (2.0, 2.6), (1.6, .5), (.02, .4)], ROUILLE, 16)
    M.repere("feux", 0, 44, 0)


def citernes(M):
    """Trois cuves d'hydrocarbures dans leur bac, reliées par des passerelles ; l'une est éventrée."""
    al = M.al
    for i, (x, z, r, h, c) in enumerate(((-15, -9, 9, 13, (1.02, 1.0, .94)), (13, -11, 11, 15, (.80, .92, .90)), (0, 14, 8.5, 11, (1.0, .90, .74)))):
        m = Mat("metal", "rouille", .42, c)
        n = 30
        for k in range(n):
            a, b = 2 * math.pi * k / n, 2 * math.pi * (k + 1) / n
            for j in range(int(h / 2.5)):
                y0, y1 = j * h / int(h / 2.5), (j + 1) * h / int(h / 2.5)
                if i == 1 and k in (6, 7, 8, 9) and j < 3 and not (k in (6, 9) and j == 2):
                    continue
                P = lambda t, y, e=0: (x + (r - e) * math.cos(t), y, z + (r - e) * math.sin(t))
                M.quad(P(b, y0), P(a, y0), P(a, y1), P(b, y1), m, 3)
                M.quad(P(a, y0, .08), P(b, y0, .08), P(b, y1, .08), P(a, y1, .08), Mat("rouille", "metal", .3, (.6, .5, .45)), 3)
        toit = Point(x, z).buffer(r, 8)
        M.dalle(toit.difference(breche(x + r * .3, z, 2.2, 1.9, al)) if i != 2 else toit, h, .1, m, ROUILLE, m)
        for k in range(16):
            a, b = 2 * math.pi * k / 16, 2 * math.pi * (k + 1) / 16
            F.garde_corps(M, (x + r * math.cos(a), h, z + r * math.sin(a)), (x + r * math.cos(b), h, z + r * math.sin(b)), 1.0, FER, 3, manque=.2)
        for k in range(26):                                    # escalier hélicoïdal
            a = k * .07 + i
            M.boite((x + (r + .5) * math.cos(a), (k + .5) * h / 26, z + (r + .5) * math.sin(a)), (1.0, .06, .7), Mat("larmee", "rouille", .4), rot_y(-a), 9)
    for a, b in (((-30, -26), (30, -26)), ((30, -26), (30, 27)), ((30, 27), (-30, 27)), ((-30, 27), (-30, -26))):
        a, b = np.array([a[0], .6, a[1]], float), np.array([b[0], .6, b[1]], float)
        if a[1] and b[2] == 27 and a[2] == 27:
            M.poutre(a, a + (b - a) * .42, .4, 1.3, Mat("beton", "mousse", .4), pas=4); M.poutre(a + (b - a) * .58, b, .4, 1.3, Mat("beton", "mousse", .4), pas=4)
        else:
            M.poutre(a, b, .4, 1.3, Mat("beton", "mousse", .4), pas=4)
    for z in (0, .9, 1.8):
        M.tube([(-30, 1.2 + z * .2, 2 + z), (-6, 1.2 + z * .2, 2 + z), (-4, 1.2 + z * .2, 4 + z)], .24, FER, 8, pas=5)


def pont_roulant(M, L=60.0):
    """Rack de tuyauteries aérien, le long de x."""
    al = M.al
    for x in np.arange(-L / 2, L / 2 + 1, 10):
        for z in (-2.4, 2.4):
            M.boite((x, 4, z), (.35, 8, .35), AC, pas=4)
        for y in (5.6, 8):
            M.poutre((x, y, -2.8), (x, y, 2.8), .3, .4, AC, pas=4, ipn=True)
    for y in (5.9, 8.4):
        for z in (-2, -1, .1, 1.1, 2):
            r = al.uniform(.16, .42)
            if al.random() < .85:
                M.tube([(-L / 2 - 1, y + r, z), (0, y + r, z), (L / 2 + 1, y + r, z)], r, (ROUILLE, AC, Mat("metal", "rouille", .4, (.9, .72, .3)), Mat("metal", "rouille", .4, (.4, .62, .6)))[al.integers(4)], 9, pas=5)
    for s in (-3, 3):
        M.poutre((-L / 2, 8, s), (L / 2, 8, s), .7, .06, Mat("larmee", "rouille", .4), pas=4)


def usine(M):
    """Grande usine de brique à trois nefs vitrées, creuse et traversable."""
    al = M.al
    M.densite = 2.6
    L, P, H, n = 72.0, 45.0, 12.0, 3
    X, Z = L / 2, P / 2
    inte = Mat("brique", "peinture", .4)
    for s in (1, -1):
        a, b = ((-X, s * Z), (X, s * Z)) if s > 0 else ((X, s * Z), (-X, s * Z))
        t = []
        for i in range(9):
            c = 4 + i * 8
            t.append(box(c - 2.6, -.1, c + 2.6, 5.4) if i in (1, 4, 7) else box(c - 2.4, 1.6, c + 2.4, 5.0))
            t.append(box(c - 2.4, 6.8, c + 2.4, 10.6))
        M.mur(a, b, 0, H, .5, t + [breche(al.uniform(10, L - 10), 5.6, 2.6, 2.2, al)], avant=BR, arriere=inte, chant="brique")
    from shapely.geometry import Polygon
    pts = [(0, 0), (P, 0)]
    for i in range(n):
        z1 = P - P * i / n
        pts += [(z1, H), (z1 - P / n / 2, H + 5.5)]
    pts += [(0, H)]
    for s in (1, -1):
        M.mur((s * X, s * Z), (s * X, -s * Z), 0, H, .5, [box(P / 2 - 3.4, -.1, P / 2 + 3.4, 6.2), box(4, 2, 9, 9), box(P - 9, 2, P - 4, 9)] + [Point(P * (i + .5) / n, H + 1.2).buffer(1.7, 8) for i in range(n)], avant=BR, arriere=inte, chant="brique", forme=Polygon(pts))
    l = math.hypot(P / n / 2, 5.5)
    for i in range(n):
        for s in (1, -1):
            zc = -Z + P * (i + .5) / n
            v = norme((0, 5.5, -s * P / n / 2))
            pan = box(-X, 0, X, l)
            for _ in range(3):
                pan = pan.difference(breche(al.uniform(-X + 4, X - 4), al.uniform(2, 7), 2.6, 1.9, al))
            lan = [box(-X + 5 + k * 16, 4.4, -X + 15 + k * 16, 7.6) for k in range(4)]
            for q in lan:
                pan = pan.difference(q)
            o = np.array([0, H, zc + s * P / n / 2])
            u = np.array([s * 1.0, 0, 0])
            from shapely import affinity
            M.plaque(pan, o, u, v, TO); M.plaque(affinity.scale(pan, -1, 1, origin=(0, 0)), o - (0, .1, 0), -u, v, Mat("planches", "suie") if False else Mat("tole", "rouille", .5))
            for q in lan:
                x0, y0, x1, y1 = q.bounds
                for k in range(5):
                    if al.random() < .6:
                        c = [o + u * x + v * y for x, y in ((x0 + k * 2, y0), (x0 + k * 2 + 2, y0), (x0 + k * 2 + 2, y1), (x0 + k * 2, y1))]
                        M.carte(*c, ("vitre_sale", "vitre_cassee", "vitre_cassee2")[al.integers(3)], "G")
    for i in range(1, 9):
        x = -X + 8 * i
        for z in (-Z / 3, Z / 3):
            M.boite((x, H / 2, z), (.5, H, .5), AC, pas=4)
        for k in range(n):
            zc = -Z + P * (k + .5) / n; d = P / n / 2
            M.poutre((x, H, zc - d), (x, H, zc + d), .3, .45, AC, pas=4, ipn=True)
            M.poutre((x, H, zc - d), (x, H + 5.3, zc), .2, .3, AC, (1, 0, 0), 5); M.poutre((x, H + 5.3, zc), (x, H, zc + d), .2, .3, AC, (1, 0, 0), 5)
    M.dalle(box(-X, -Z, X, Z), .08, .3, Mat("beton_sol", "gravats", .4), None, "beton")
    for k in range(n):                                         # ponts roulants
        zc = -Z + P * (k + .5) / n
        x = al.uniform(-24, 24)
        M.boite((x, H - 1.6, zc), (2.0, 1.0, P / n - 1.4), Mat("metal", "rouille", .4, (.92, .70, .24)), pas=3)
        M.tube([(x, H - 2, zc), (x, H - 6, zc)], .04, FER, 5, pas=9); M.boite((x, H - 6.3, zc), (.5, .7, .3), FER, pas=9)
    M.dalle(box(-X, -Z, -X + 20, -Z / 3), 5.6, .3, Mat("larmee", "rouille", .4), ROUILLE, AC)
    with M.dedans():
        mods = [M.modele(f) for f in (F.tonneau, F.caisse, F.palette, F.cuve, F.pompe, F.chariot, F.etagere)]
        for _ in range(60):
            z = al.choice((-1, 0, 1)) * P / 3 + al.choice((-1, 1)) * al.uniform(4.2, 6.4)
            M.pose(mods[al.integers(7)], (al.uniform(-X + 3, X - 3), .08, z), al.uniform(0, 6))
        for x in (-22, -6, 10, 26):
            for z in (-P / 3, 0, P / 3):
                M.boite((x, 1.0, z), (4, 1.9, 1.8), Mat("metal", "rouille", .4, (.42, .60, .54)), pas=2)
                M.tour((x + 1, 1.9, z), [(.7, 0), (.7, .9), (.02, 1.0)], Mat("metal", "rouille", .5, (.42, .60, .54)), 12)
        for _ in range(8):
            M.pose(M.modele(F.tas, 2.4, .9, 50), (al.uniform(-X + 4, X - 4), .08, al.uniform(-Z + 4, Z - 4)), al.uniform(0, 6))


def stade(M):
    """Stade ovale de 150 x 116 m : gradins, coursives, quatre mâts, pelouse mangée d'obstacles."""
    al = M.al
    b, be = Mat("beton", "mousse", .3, (1.04, 1.02, .98)), Mat("beton_sol", "mousse", .3)
    n = 48
    A, B = 48.0, 32.0
    P = lambda t, d, y: np.array([math.cos(t) * (A + d), y, math.sin(t) * (B + d)])
    portes = {0, 1, 12, 13, 24, 25, 36, 37}
    for i in range(n):
        t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        rang = 0
        for (d0, y0, k) in ((0, 1.6, 9), (12.6, 9.2, 8)):
            for r in range(k):
                if d0 == 0 and i in portes and r < 9:
                    continue
                if al.random() < .012:
                    continue
                e0, e1, h = d0 + r * 1.15, d0 + (r + 1) * 1.15, y0 + r * .62
                M.quad(P(t1, e0, h), P(t0, e0, h), P(t0, e1, h), P(t1, e1, h), be, 6, inverse=False)
                M.quad(P(t1, e0, h - .62 if r or d0 else 0), P(t0, e0, h - .62 if r or d0 else 0), P(t0, e0, h), P(t1, e0, h), Mat("beton", "peinture", .45, ((.75, .32, .24), (.25, .52, .56), (.9, .74, .4), (.85, .82, .74))[(i // 6) % 4]), 6, inverse=True)
        if i not in portes:
            M.quad(P(t0, 0, 1.0), P(t1, 0, 1.0), P(t1, 10.4, 6.1), P(t0, 10.4, 6.1), b, 6, inverse=True)
        M.quad(P(t0, 12.6, 8.0), P(t1, 12.6, 8.0), P(t1, 21.8, 13.0), P(t0, 21.8, 13.0), b, 6, inverse=True)
        M.quad(P(t1, 10.4, 6.6), P(t0, 10.4, 6.6), P(t0, 22, 6.6), P(t1, 22, 6.6), be, 6)   # coursive
        M.quad(P(t0, 10.4, 6.2), P(t1, 10.4, 6.2), P(t1, 22, 6.2), P(t0, 22, 6.2), b, 6)
        for y0, y1 in ((13.4, 15.0),):
            M.quad(P(t1, 22, y0 - .4), P(t0, 22, y0 - .4), P(t0, 22, y1), P(t1, 22, y1), b, 6); M.quad(P(t0, 21.8, y0 - .4), P(t1, 21.8, y0 - .4), P(t1, 21.8, y1), P(t0, 21.8, y1), b, 6)
        M.poutre(P(t0, 21.6, 0), P(t0, 21.6, 14), .9, .6, b, (0, 0, 1), 5)
        M.poutre(P(t0, 11.6, 0), P(t0, 11.6, 8.4), .7, .5, b, (0, 0, 1), 5)
        if i % 2 == 0 and not 14 < i < 22:                       # auvent
            M.poutre(P(t0, 21.6, 14), P(t0, 23, 21), .3, .5, AC, (0, 0, 1), 5)
            M.poutre(P(t0, 23, 21), P(t0, 8, 18.4), .3, .6, AC, (0, 1, 0), 5)
            t2 = 2 * math.pi * (i + 2) / n
            for d0, y0, d1, y1 in ((23.5, 21.3, 15.8, 20), (15.8, 20, 8, 18.7)):
                if al.random() < .82:
                    q = [P(t2, d0, y0), P(t0, d0, y0), P(t0, d1, y1), P(t2, d1, y1)]
                    M.quad(*q, TO, 5, inverse=True); M.quad(*q, Mat("tole", "rouille", .5), 5)
    for s in (-1, 1):
        for r in (-1, 1):
            x, z = s * 66, r * 50
            M.tube([(x, 0, z), (x, 40, z)], [.8, .4], AC, 10, pas=5)
            q = norme((-x, 0, -z))
            t = np.cross((0, 1, 0), q)
            for j in range(4):
                M.poutre(np.array([x, 37 + j * 1.6, z]) - t * 4, np.array([x, 37 + j * 1.6, z]) + t * 4, .2, .2, AC, pas=9)
                for k in range(5):
                    M.tour(np.array([x, 36.8 + j * 1.6, z]) + t * (k - 2) * 1.7 + q * .3, [(.5, 0), (.6, .4), (.02, .8)], AC, 8)
            M.repere("projecteurs", x + q[0], 40, z + q[2])
    # obstacles : murs, tours, arches de conteneurs, tranchées couvertes
    pt = Mat("beton", "mousse", .25)
    for s in (-1, 1):
        for (x, z, w, h, d) in ((14, 9, 9, 5, 1.0), (14, -9, 1.0, 7, 9), (30, 0, 1.2, 9, 12), (28, 17, 8, 3.4, 1), (28, -17, 8, 3.4, 1)):
            M.boite((s * x, h / 2, s * z), (w, h, d), pt, pas=3)
        M.tour((s * 21, 0, s * -15), [(2.2, 0), (2.2, 12), (2.8, 12), (2.8, 12.6), (.02, 12.6)], TO, 14)
        for k, z in enumerate((-4, 4)):
            M.boite((s * 38, 1.35, z), (6, 2.6, 2.5), Mat("tole", "rouille", .4, ((.7, .3, .2), (.24, .44, .58))[k]), pas=2, faces="yYzZ")
        M.boite((s * 38, 4.0, 0), (2.5, 2.6, 12), Mat("tole", "rouille", .4, (.86, .64, .26)), pas=2, faces="yYxX")
    M.dalle(Point(0, 0).buffer(7, 8).difference(Point(0, 0).buffer(3, 8)), 9, .6, pt, pt, pt)   # l'anneau central
    for k in range(4):
        a = k * math.pi / 2 + math.pi / 4
        M.boite((5.4 * math.cos(a), 4.3, 5.4 * math.sin(a)), (1.1, 8.6, 1.1), pt, rot_y(-a), 3)
    M.repere("centre", 0, 0, 0)
    for k in range(8):
        a = k * math.pi / 4 + .39
        M.repere("naissances", 40 * math.cos(a), 3, 25 * math.sin(a), cap=a)
    for k, (x, y, z) in enumerate(((0, 10.5, 0), (0, 2, 0), (21, 14, -15), (-21, 14, 15), (38, 6.4, 0), (-38, 6.4, 0), (0, 3, 26), (0, 3, -26))):
        M.repere("caisses", x, y, z)
