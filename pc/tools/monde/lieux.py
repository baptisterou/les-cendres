"""Les grands lieux propres à la baie : fête foraine, phare, barrage, pont, église, gare, aérodrome, observatoire, ferme."""
import math
import numpy as np
from shapely import affinity
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
from outils import Mat, arche, breche, creneaux, norme, rot, rot_y
from infra import FER, ROUILLE
from ville import garde_corps_fer, mobilier, toit_pentes
import meubles as F

C = [(.90, .32, .22), (.96, .74, .28), (.24, .58, .62), (.92, .88, .76), (.50, .28, .46)]


def peint(i, u=.35):
    return Mat("metal", "rouille", u, C[i % 5])


# ------------------------------------------------------------------ fête foraine
def grande_roue(M):
    """Pieds et axe ; la roue elle-même tourne (module « roue »)."""
    m = Mat("metal", "rouille", .35, (1.05, 1.02, .95))
    for z in (-4.5, 4.5):
        for s in (-1, 1):
            M.tube([(s * 13, 0, z * 1.5), (0, 33, z)], .55, m, 10, pas=4)
            M.boite((s * 13, .5, z * 1.5), (3, 1.2, 3), Mat("beton", "mousse", .3), pas=2)
        M.tube([(-7.3, 14.5, z * 1.27), (7.3, 14.5, z * 1.27)], .3, m, 8, pas=4)
    M.tube([(0, 33, -6), (0, 33, 6)], .9, ROUILLE, 14, bouts=True, pas=3)
    M.boite((0, .7, 0), (16, .3, 9), Mat("larmee", "rouille", .4), pas=2)
    F.garde_corps(M, (-8, .85, 4.6), (8, .85, 4.6), 1.0, peint(2), 1.6)
    F.garde_corps(M, (-8, .85, -4.6), (8, .85, -4.6), 1.0, peint(2), 1.6)
    for i, x in enumerate((-9.5, 9.5)):
        M.boite((x, 1.6, 6), (2.2, 3.2, 2.2), Mat("bois_peint", "planches", .3, C[i * 2]), pas=1, faces="xXYz")
        M.boite((x, 3.3, 6), (2.8, .2, 2.8), peint(1), pas=1)


def roue(M):
    """Roue de 30 m de rayon, centrée sur son axe (z), sans les nacelles."""
    m = Mat("metal", "rouille", .35, (1.05, 1.02, .95))
    R, n = 30.0, 20
    for z in (-2.2, 2.2):
        for r in (R, R - 2.4, 12):
            pts = [(r * math.cos(a), r * math.sin(a), z) for a in np.linspace(0, 2 * math.pi, 61)]
            M.tube(pts, .16, m, 6, pas=9)
        for i in range(n):
            a = 2 * math.pi * i / n
            M.tube([(0, 0, z * 1.1), (R * math.cos(a), R * math.sin(a), z)], .10, peint(i % 5, .3), 6, pas=8)
            b = a + math.pi / n
            M.tube([((R - 2.4) * math.cos(a), (R - 2.4) * math.sin(a), z), (R * math.cos(b), R * math.sin(b), z)], .07, m, 5, pas=9, collision=False)
            M.tube([((R - 2.4) * math.cos(a + 2 * math.pi / n), (R - 2.4) * math.sin(a + 2 * math.pi / n), z), (R * math.cos(b), R * math.sin(b), z)], .07, m, 5, pas=9, collision=False)
    for i in range(n):
        a = 2 * math.pi * i / n
        M.tube([(R * math.cos(a), R * math.sin(a), -2.2), (R * math.cos(a), R * math.sin(a), 2.2)], .12, m, 6, pas=9)
        for z in (-2.35, 2.35):
            for k in range(4):
                b = a + k * math.pi / n / 2
                M.repere("ampoules", (R + .25) * math.cos(b), (R + .25) * math.sin(b), z, c=[(1, .55, .25), (.3, .85, .9), (1, .85, .5)][(i + k) % 3])
    M.tour((0, 0, 0), [(.01, 0)], m, 3) if False else M.tube([(0, 0, -3), (0, 0, 3)], 1.6, m, 16, bouts=True, pas=3)


def nacelle(M, i=0):
    """Nacelle ronde, suspendue à l'origine."""
    M.densite = 6
    m = peint(i, .3)
    M.tour((0, -3.1, 0), [(.3, 0), (1.25, .35), (1.4, 1.1), (1.38, 1.15), (1.2, .45), (.02, .35)], m, 14)
    M.tour((0, -.75, 0), [(1.65, 0), (1.5, .1), (.1, .75)], peint(i + 1, .3), 14)
    M.tour((0, -.78, 0), [(1.6, 0), (.1, .7)], Mat("planches"), 14, dedans=True)
    for k in range(4):
        a = k * math.pi / 2 + .4
        M.tube([(1.3 * math.cos(a), -2, 1.3 * math.sin(a)), (1.3 * math.cos(a), -.7, 1.3 * math.sin(a))], .035, FER, 5, pas=9)


def montagnes_russes(M):
    """Grand huit de bois : boucle fermée d'environ 520 m, 30 m de haut."""
    al = M.al
    b = Mat("bois_peint", "planches", .45, (1.05, 1.03, .98))
    r = Mat("rouille", "metal", .3)
    ct = [(-70, 4, 24), (-40, 5, 28), (5, 29, 28), (30, 30, 24), (52, 16, 8), (60, 5, -14), (40, 7, -28), (12, 22, -26), (-14, 20, -14), (-20, 6, 2), (0, 5, 12), (26, 15, 8), (32, 17, -8), (12, 9, -12), (-34, 13, -24), (-62, 17, -16), (-76, 8, 4)]
    n = len(ct)
    P = []
    for i in range(n):
        a, c, d, e = (np.array(ct[(i + k) % n], float) for k in (-1, 0, 1, 2))
        for t in np.linspace(0, 1, 12, endpoint=False):
            P.append(.5 * (2 * c + (d - a) * t + (2 * a - 5 * c + 4 * d - e) * t * t + (3 * c - a - 3 * d + e) * t ** 3))
    P = np.array(P)
    m = len(P)
    T = np.roll(P, -1, 0) - np.roll(P, 1, 0)
    T /= np.linalg.norm(T, axis=1, keepdims=True)
    cour = np.roll(T, -1, 0) - np.roll(T, 1, 0)
    rails = []
    for i in range(m):
        cote = norme(np.cross((0, 1, 0), T[i]))
        dev = np.clip((cour[i] @ cote) * 1.6, -.7, .7)
        u = rot(T[i], -dev) @ cote
        rails.append((P[i] - u * .8, P[i] + u * .8, u))
    trou = {60, 61, 62, 63}
    for i in range(m):
        j = (i + 1) % m
        if i in trou:
            continue
        for k in (0, 1):
            M.poutre(rails[i][k], rails[j][k], .14, .14, r, pas=9)
            M.poutre(rails[i][k] - (0, .25, 0), rails[j][k] - (0, .25, 0), .2, .3, b, pas=9)
        for t in (.0, .5):
            q = (rails[i][0] * (1 - t) + rails[j][0] * t, rails[i][1] * (1 - t) + rails[j][1] * t)
            M.poutre(q[0] - (0, .05, 0), q[1] - (0, .05, 0), .18, .1, b, pas=9, collision=False)
        if i % 2 == 0:
            y = P[i][1]
            u = np.array([rails[i][2][0], 0, rails[i][2][2]])
            pieds = [P[i] * (1, 0, 1) + u * s * (1.0 + y * .11) for s in (-1, 1)]
            for s in (0, 1):
                M.poutre(pieds[s], rails[i][s] - (0, .4, 0), .24, .24, b, (0, 0, 1), 6)
            h = 3.0
            while h < y - 1:
                t = h / y
                a, c = (pieds[s] * (1 - t) + rails[i][s] * t for s in (0, 1))
                M.poutre(a, c, .12, .2, b, pas=9, collision=False)
                t2 = max(0, (h - 3.0) / y)
                M.poutre(pieds[0] * (1 - t2) + rails[i][0] * t2, c, .08, .14, b, pas=9, collision=False)
                h += 3.0
            k = (i + 2) % m
            if i not in trou and k not in trou and al.random() < .8:
                u2 = np.array([rails[k][2][0], 0, rails[k][2][2]])
                M.poutre(P[i] * (1, 0, 1) - u * (1 + y * .11), P[k] * (1, .85, 1) - u2 * 1.0, .08, .16, b, pas=9, collision=False)
    M.reperes["rail"] = [dict(p=[round(float(v), 2) for v in p]) for p in P[::2]]
    # gare de départ
    M.boite((-55, 4.2, 26), (22, .3, 9), Mat("planches", "mousse", .3), pas=2)
    for x in np.linspace(-65, -45, 6):
        for z in (22, 30):
            M.boite((x, 4, z), (.3, 8, .3), b, pas=3)
    M.boite((-55, 8.3, 26), (24, .2, 11), Mat("tole", "rouille", .4, C[0]), pas=2)
    M.boite((-55, 9.6, 31.6), (18, 2.4, .2), Mat("bois_peint", "planches", .2, C[2]), pas=2)
    M.calque((-55, 9.6, 31.72), (0, 0, 1), 5, 2.4, "tag_52")
    # un train arrêté au sommet
    for k in range(4):
        i = 27 + k
        p, u, t = P[i], rails[i][2], T[i]
        R = np.stack([u, np.cross(t, u), t], 1)
        M.boite(p + R @ np.array([0, .55, 0]), (1.7, .7, 2.6), peint(k), R, 1, "xXzZy")
        M.boite(p + R @ np.array([0, 1.0, .9]), (1.5, .8, .15), Mat("lino", t=(.3, .16, .14)), R, 1)


def manege(M):
    """Carrousel : douze baleines et chevaux de bois sous un toit de toile."""
    M.densite = 5
    b = Mat("bois_peint", "planches", .25)
    n = 12
    p = Polygon([(6.5 * math.cos(i * math.pi / 12), 6.5 * math.sin(i * math.pi / 12)) for i in range(24)])
    M.dalle(p, .55, .55, Mat("planches", "mousse", .2), None, Mat("bois_peint", "planches", .3, C[2]))
    M.tour((0, .5, 0), [(1.5, 0), (1.5, 4.4)], Mat("bois_peint", "planches", .25, C[1]), 12)
    for i in range(12):
        a = i * math.pi / 6
        M.boite((1.52 * math.cos(a), 2.6, 1.52 * math.sin(a)), (.05, 1.4, .5), Mat("carrelage", t=(.7, .9, .95)), rot_y(-a), 9)
    for i in range(24):
        a, a2 = i * math.pi / 12, (i + 1) * math.pi / 12
        q, r = (np.array([math.cos(x) * 7.1, 4.7, math.sin(x) * 7.1]) for x in (a, a2))
        t = np.array([0, 7.2, 0])
        if i not in (5, 6):
            M.quad(r, q, t, t, Mat("lino", "mousse", .15, C[0] if i % 2 else (1.2, 1.15, 1.0)), 1.6)
            M.quad(q - (0, .05, 0), r - (0, .05, 0), t - (0, .06, 0), t - (0, .06, 0), Mat("lino", t=(.6, .5, .4)), 1.6)
        M.quad(r - (0, .7, 0), q - (0, .7, 0), q + (0, .1, 0), r + (0, .1, 0), Mat("bois_peint", "planches", .2, C[(i % 2) + 1]), 1)
        M.quad(q - (0, .7, 0), r - (0, .7, 0), r + (0, .1, 0), q + (0, .1, 0), Mat("bois_peint", "planches", .2, C[1]), 1)
        M.repere("ampoules", q[0] * 1.02, 4.25, q[2] * 1.02, c=[(1, .7, .4), (1, .9, .6)][i % 2])
    M.tour((0, 7.1, 0), [(.3, 0), (.12, .5), (.3, .9), (.02, 1.6)], Mat("metal", t=(1.1, .8, .3)), 10)
    for i in range(n):
        a = i * 2 * math.pi / n
        r = 5.2 if i % 2 else 3.4
        x, z, y = r * math.cos(a), r * math.sin(a), 1.7 + .35 * math.sin(i * 2.1)
        M.tube([(x, .5, z), (x, 5.2, z)], .035, Mat("metal", t=(1.1, .85, .4)), 6, pas=9)
        d = np.array([-math.sin(a), 0, math.cos(a)])
        u = np.array([math.cos(a), 0, math.sin(a)])
        o = np.array([x, y, z])
        if i % 3 == 0:      # baleine
            M.tube([o - d * .9 + (0, .1, 0), o - d * .4, o, o + d * .55 + (0, .02, 0), o + d * .95 + (0, .3, 0)], [.10, .36, .42, .26, .05], Mat("bois_peint", "planches", .2, (.36, .62, .74)), 10, pas=.3)
            for s in (-1, 1):
                M.poutre(o + d * .92 + (0, .3, 0), o + d * 1.15 + u * s * .35 + (0, .45, 0), .22, .05, Mat("bois_peint", t=(.36, .62, .74)), pas=9)
        else:
            c = Mat("bois_peint", "planches", .2, [(1.1, 1.05, .95), (.6, .4, .3), (.95, .8, .5)][i % 3])
            M.tube([o - d * .55, o, o + d * .5], [.22, .26, .22], c, 8, pas=.4)
            M.tube([o + d * .45 + (0, .1, 0), o + d * .8 + (0, .65, 0)], [.17, .11], c, 7, pas=.4)
            M.tube([o + d * .75 + (0, .68, 0), o + d * 1.12 + (0, .5, 0)], [.12, .07], c, 7, bouts=True, pas=.4)
            for s in (-1, 1):
                for e in (-.45, .45):
                    M.tube([o + d * e + u * s * .14 - (0, .1, 0), o + d * (e * 1.5) + u * s * .16 - (0, .5, 0), o + d * (e * 1.3) + u * s * .16 - (0, .85, 0)], [.07, .05, .04], c, 5, pas=9)
            M.boite(o + (0, .27, 0), np.abs(d) * .4 + np.abs(u) * .34 + (0, .06, 0), Mat("lino", t=C[0]), pas=9)


def autos(M):
    """Autos tamponneuses sous leur grande halle ouverte."""
    al = M.al
    M.densite = 4
    X, Z = 13, 8
    M.dalle(box(-X, -Z, X, Z), .4, .4, Mat("larmee", "rouille", .35), None, peint(0))
    for x in np.linspace(-X + .3, X - .3, 6):
        for z in (-Z + .3, Z - .3):
            M.boite((x, 2.6, z), (.22, 4.6, .22), peint(int(x) % 3), pas=3)
    M.dalle(box(-X - .8, -Z - .8, X + .8, Z + .8).difference(breche(4, 2, 2.2, 1.6, al)), 5.2, .3, Mat("tole", "mousse", .4), Mat("metal", "rouille", .5), peint(2))
    for s in (-1, 1):
        M.boite((0, 5.4, s * (Z + .9)), (2 * X + 1.6, 1.4, .12), peint(1, .25), pas=2)
        for i in range(27):
            M.repere("ampoules", -X + i, 6.15, s * (Z + 1.0), c=[(1, .5, .3), (.4, .9, .9), (1, .85, .5)][i % 3])
    M.calque((0, 5.4, Z + .97), (0, 0, 1), 5.6, 2.8, "tag_danser")
    for i in range(11):
        x, z, a = al.uniform(-X + 2, X - 2), al.uniform(-Z + 2, Z - 2), al.uniform(0, 6.28)
        R = rot_y(a)
        p = np.array([x, .4, z])
        M.boite(p + (0, .3, 0), (1.25, .4, 1.9), peint(i, .3), R, 1)
        M.boite(p + (0, .22, 0), (1.45, .2, 2.1), Mat("asphalte", t=(.4, .4, .4)), R, 2)
        M.boite(p + R @ np.array([0, .75, -.45]), (1.0, .7, .14), Mat("lino", "mousse", .2, (.4, .2, .2)), R, 9)
        M.tube([p + R @ np.array([0, .4, .85]), p + R @ np.array([0, 4.4 if i % 3 else 1.8, .95])], .02, FER, 4, pas=9, collision=False)


def chapiteau(M):
    al = M.al
    n, R = 16, 15.0
    for i in range(n):
        a, a2 = (2 * math.pi * k / n for k in (i, i + 1))
        P = lambda q, r, y: np.array([math.cos(q) * r, y, math.sin(q) * r])
        c = Mat("lino", "mousse", .18, C[0] if i % 2 else (1.2, 1.14, .98))
        ci = Mat("lino", "mousse", .15, (.62, .3, .24) if i % 2 else (.8, .75, .62))
        for r0, y0, r1, y1 in ((R, 4.0, 8, 7.2), (8, 7.2, 1.0, 13.0)):
            if (i, r0) in ((3, R), (9, 8), (10, 8)):
                continue
            q = [P(a2, r0, y0), P(a, r0, y0), P(a, r1, y1), P(a2, r1, y1)]
            M.quad(*q, c, 2)
            M.quad(q[1] - (0, .05, 0), q[0] - (0, .05, 0), q[3] - (0, .05, 0), q[2] - (0, .05, 0), ci, 2)
        if i % 4 != 0:
            q = [P(a2, R, 0), P(a, R, 0), P(a, R, 4), P(a2, R, 4)]
            M.quad(*q, c, 2); M.quad(q[1] * (.995, 1, .995), q[0] * (.995, 1, .995), q[3] * (.995, 1, .995), q[2] * (.995, 1, .995), ci, 2)
        M.tube([P(a, R, 0), P(a, R, 4.1)], .07, "planches", 6, pas=9)
        M.tube([P(a, R, 4), P(a, R + 3.2, 0)], .02, FER, 4, pas=9, collision=False)
        if i % 4:
            for k, r in enumerate((11.5, 12.6, 13.7)):
                M.poutre(P(a, r, .5 + k * .5), P(a2, r, .5 + k * .5), .5, .06, Mat("planches", "mousse", .2), pas=3)
    for s in (-1, 1):
        M.tube([(s * 3, 0, 0), (s * 2.0, 14, 0)], .16, "planches", 8, pas=3)
    M.tour((0, 0, 0), [(6.6, 0), (6.6, .5), (6.2, .5), (6.2, .02)], peint(1), 24)
    for k in (0, 1):
        M.tube([(-1.2 + 2.4 * k, 12, .6), (-1.2 + 2.4 * k, 7.5, .6)], .012, FER, 4, pas=9, collision=False)
    M.tube([(-1.2, 7.5, .6), (1.2, 7.5, .6)], .03, "planches", 6, pas=9)


def entree_fete(M):
    """Portail de Lunapark."""
    M.densite = 5
    for s in (-1, 1):
        M.tour((s * 9, 0, 0), [(2.0, 0), (1.8, 9), (2.3, 9.4), (2.2, 10), (.05, 14)], Mat("bois_peint", "planches", .25, C[0] if s < 0 else C[2]), 16)
        for k in range(8):
            for j in range(3):
                a = k * math.pi / 4
                M.repere("ampoules", s * 9 + math.cos(a) * 1.95, 2 + j * 3, math.sin(a) * 1.95, c=(1, .8, .45))
        M.boite((s * 5, 1.5, 0), (2.4, 3, 2), Mat("bois_peint", "planches", .3, C[1]), pas=1, faces="xXYz")
        M.boite((s * 5, 3.2, 0), (3, .25, 2.8), peint(0), pas=1)
    pts = [(9 * math.cos(a) * .82, 8.2 + 3.4 * math.sin(a), 0) for a in np.linspace(0, math.pi, 19)]
    for a, b in zip(pts, pts[1:]):
        M.poutre(np.array(a), np.array(b), .4, 2.2, Mat("bois_peint", "planches", .25, (1.05, 1, .9)), pas=2)
        M.repere("ampoules", a[0], a[1] + 1.25, .3, c=(1, .55, .3))
    M.calque((0, 9.6, .3), (0, 0, 1), 5, 5, "affiche_fete")


# ------------------------------------------------------------------ mer
def phare(M):
    """Phare de la Sourde : 42 m, escalier en colimaçon praticable par le vide central, lanterne vitrée."""
    al = M.al
    b, r = Mat("crepi", "pierre", .22, (1.1, 1.08, 1.02)), Mat("crepi", "pierre", .22, (.86, .24, .17))
    H, n = 36.0, 20
    ray = lambda y: 4.6 - 1.7 * y / H
    trous = [(.0, 0, 2.6)] + [(1.3 + k * 1.9, 5 + k * 5.0, 1.5) for k in range(6)]
    K = 24
    for k in range(int(H / 1.5)):
        y0, y1 = k * 1.5, (k + 1) * 1.5
        m = r if (k // 4) % 2 else b
        for i in range(K):
            a, a2 = 2 * math.pi * i / K, 2 * math.pi * (i + 1) / K
            am = (a + a2) / 2
            if any(abs((am - q + math.pi) % (2 * math.pi) - math.pi) < (.24 if h > 2 else .17) and y - .1 < (y0 + y1) / 2 < y + h for q, y, h in trous):
                continue
            P = lambda q, y, d=0: np.array([math.cos(q) * (ray(y) - d), y, math.sin(q) * (ray(y) - d)])
            M.quad(P(a2, y0), P(a, y0), P(a, y1), P(a2, y1), m, 9)
            M.quad(P(a, y0, .45), P(a2, y0, .45), P(a2, y1, .45), P(a, y1, .45), Mat("pierre", "mousse", .3), 9)
    for q, y, h in trous:
        for s in (-1, 1):
            a = q + s * (.13 if h < 2 else .27)
            M.boite((math.cos(a) * (ray(y) - .2), y + h / 2, math.sin(a) * (ray(y) - .2)), (.7, h + .2, .16), Mat("pierre"), rot_y(-a), 9)
    ms = int(H / .24)
    for i in range(ms):
        a = i * .245
        y = i * .24
        if al.random() < .05:
            continue
        rr = ray(y) - .45
        M.boite((math.cos(a) * (rr - .65), y + .08, math.sin(a) * (rr - .65)), (1.3, .09, .42), Mat("larmee", "rouille", .4), rot_y(-a), 9)
    M.dalle(Point(0, 0).buffer(4.8, 6).difference(Point(0, 0).buffer(1.6, 6)), H, .4, Mat("beton", "mousse", .3), Mat("beton"), "pierre")
    for i in range(16):
        a, a2 = 2 * math.pi * i / 16, 2 * math.pi * (i + 1) / 16
        garde_corps_fer(M, (4.6 * math.cos(a), 4.6 * math.sin(a)), (4.6 * math.cos(a2), 4.6 * math.sin(a2)), H, 1.05, .3)
    v = Mat("metal", "rouille", .35, (.24, .36, .34))
    for i in range(8):
        a, a2 = 2 * math.pi * i / 8, 2 * math.pi * (i + 1) / 8
        p, q = np.array([2.5 * math.cos(a), H, 2.5 * math.sin(a)]), np.array([2.5 * math.cos(a2), H, 2.5 * math.sin(a2)])
        M.poutre(p, p + (0, 4.0, 0), .12, .12, v, (0, 0, 1), 9)
        for y in (.9, 2.4, 4.0):
            M.poutre(p + (0, y, 0), q + (0, y, 0), .08, .08, v, pas=9)
        if i not in (2, 5):
            M.quad(q, p, p + (0, .9, 0), q + (0, .9, 0), v, 2); M.quad(p, q, q + (0, .9, 0), p + (0, .9, 0), v, 2)
            M.carte(p + (0, .9, 0), q + (0, .9, 0), q + (0, 4, 0), p + (0, 4, 0), "vitre_sale", "G", opacite=.6)
    M.tour((0, H + 4, 0), [(2.9, 0), (2.7, .3), (1.2, 1.7), (.3, 2.1), (.35, 2.6), (.03, 3.6)], v, 16)
    M.tour((0, H + 1.1, 0), [(.5, -1.1), (.5, 0), (.9, .3), (1.0, 1.1), (.9, 1.9), (.3, 2.2)], Mat("carrelage", t=(.85, 1.1, 1.1)), 12)
    M.repere("lanterne", 0, H + 2.2, 0)
    M.feu((0, 1.8, 0), (1.0, .7, .4), 8, .8)


def maison_gardien(M):
    from ville import maison
    maison(M, L=11, P=7.5, niv=1, toit="ardoise", mt=Mat("crepi", "pierre", .15, (1.1, 1.08, 1.02)), veranda=False)
    M.feu((0, 2.4, 1.5), (1.0, .68, .36), 9, 1.3)
    M.feu((3.5, 2.2, 5.0), (1.0, .72, .4), 7, .7)
    for x in (-7, 7.4):          # filets, bouées
        M.tour((x, 1.1, 4.4), [(.28, -.1), (.42, 0), (.28, .1)], Mat("lino", "mousse", .1, C[0]), 14)
        M.carte((x - 1.5, 0, 4.6), (x + 1.5, 0, 4.6), (x + 1.5, 2.0, 4.3), (x - 1.5, 2.0, 4.3), "grillage", teinte=(.5, .8, .7), rep=(2, 2))


def pont(M, L=520.0):
    """Pont suspendu le long de x ; tablier à y = 0 aux extrémités, bombé de 5 m, brèche au milieu."""
    al = M.al
    m = Mat("metal", "rouille", .5, (.34, .52, .50))
    X = L / 2
    y = lambda x: 5 * (1 - (x / X) ** 2)
    tx = 150.0                                             # tours
    pas = 6.5
    n = int(L / pas)
    for i in range(n):
        a, b = -X + L * i / n, -X + L * (i + 1) / n
        c = (a + b) / 2
        if -9 < c < 5:
            continue
        for s in (-1, 1):
            M.poutre((a, y(a) - 1.4, s * 6.2), (b, y(b) - 1.4, s * 6.2), .5, 2.4, m, pas=7)
            M.quad((a, y(a) + .12, s * 5.2 - .8), (b, y(b) + .12, s * 5.2 - .8), (b, y(b) + .12, s * 5.2 + .8), (a, y(a) + .12, s * 5.2 + .8), Mat("beton", "mousse", .3), 9, inverse=True)
            F.garde_corps(M, (a, y(a) + .1, s * 6.4), (b, y(b) + .1, s * 6.4), 1.1, m, pas, 3, manque=.0)
        M.quad((a, y(a), 5), (b, y(b), 5), (b, y(b), -5), (a, y(a), -5), Mat("asphalte", "gravats", .3), 4)
        M.quad((a, y(a) - .4, -6), (b, y(b) - .4, -6), (b, y(b) - .4, 6), (a, y(a) - .4, 6), ROUILLE, 9)
        M.poutre((a, y(a) - 1.2, -6.2), (a, y(a) - 1.2, 6.2), .4, 1.2, m, pas=9)
        if i % 2 == 0:
            M.poutre((a, y(a) - 2.2, -6.2), (b, y(b) - 2.2, 6.2), .2, .2, m, pas=9, collision=False)
    for s in (-1, 1):                                      # tours et câbles
        for t in (-tx, tx):
            M.poutre((t, -34, s * 8), (t, 50, s * 6.6), 2.0, 3.0, m, (1, 0, 0), 6)
        def cable(x):
            return 48.5 - 40 * (1 - (abs(x) / tx) ** 2) if abs(x) <= tx else 48.5 - (48.5 - y(X) - .5) * (abs(x) - tx) / (X - tx)
        xs = np.linspace(-X, X, 81)
        M.tube([(x, cable(x), s * 6.6) for x in xs], .26, m, 8, pas=9)
        for i in range(0, n + 1, 1):
            x = -X + L * i / n
            if abs(abs(x) - tx) < 4 or -9 < x < 5 or al.random() < .06:
                continue
            M.tube([(x, y(x), s * 6.4), (x, cable(x), s * 6.6)], .045, m, 5, pas=40, collision=False)
    for t in (-tx, tx):
        M.boite((t, -30, 0), (14, 16, 26), Mat("pierre", "mousse", .4), pas=4)
        for yy in (-10, 14, 30, 49):
            M.poutre((t, yy, -7.4), (t, yy, 7.4), 1.6, 2.2, m, (1, 0, 0), 4)
        for a, b in ((14, 30), (30, 49)):
            M.poutre((t, a, -7), (t, b, 7), .6, .8, m, (1, 0, 0), 5); M.poutre((t, a, 7), (t, b, -7), .6, .8, m, (1, 0, 0), 5)
        for s in (-1, 1):
            M.repere("feux", t, 51.5, s * 6.6)
    for i in range(16):                                    # ferrailles du tablier rompu
        s = al.choice((-1, 1)); x = -9 if s < 0 else 5
        z = al.uniform(-6, 6)
        M.poutre((x, y(0) - .2, z), (x - s * al.uniform(1, 4), y(0) - al.uniform(.5, 5), z + al.normal(0, .5)), .14, .14, ROUILLE, pas=9)


def barrage(M):
    """Barrage-voûte de Lorn. Repère : amont vers -z, crête à y = 0, 104 m de haut, voûte creuse vers l'aval (+z)."""
    al = M.al
    M.densite = 1.2
    bet = Mat("beton", "mousse", .28, (1.06, 1.04, .98))
    H, R, A = 104.0, 105.0, .92
    n, m = 30, 13
    def P(u, t, face):                # u -1..1, t 0 crête..1 pied, face 0 amont, 1 aval
        a = u * A * (1 - .34 * t)
        e = 6 + 15 * t ** 1.4
        r = R - 6 * t + (0 if face == 0 else -e)
        return np.array([math.sin(a) * r, -H * t, R - 26 * t - math.cos(a) * r + (0 if face == 0 else 0)])
    for i in range(n):
        for j in range(m):
            u0, u1, t0, t1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n, j / m, (j + 1) / m
            M.quad(P(u1, t1, 0), P(u0, t1, 0), P(u0, t0, 0), P(u1, t0, 0), bet, 9)
            if not (j == 9 and i in (13, 16)):
                M.quad(P(u0, t1, 1), P(u1, t1, 1), P(u1, t0, 1), P(u0, t0, 1), bet, 9)
        u0, u1 = -1 + 2 * i / n, -1 + 2 * (i + 1) / n
        a, b, c, d = P(u0, 0, 1), P(u1, 0, 1), P(u1, 0, 0), P(u0, 0, 0)
        M.quad(a, b, c, d, Mat("asphalte", "beton", .4), 5)
        for p, q in ((a, b), (d, c)):
            M.poutre(p + (0, .5, 0), q + (0, .5, 0), .4, 1.0, bet, pas=9)
        if i % 3 == 1:
            M.tube([a, a + (0, 6, 0)], .09, FER, 6, pas=9)
            M.repere("veilleuses", *(a + (0, 6, 0)))
    for i in (13, 16):                  # vannes de fond
        u = -1 + 2 * (i + .5) / n
        p = P(u, 9.5 / m, 1)
        M.tube([p - (0, 0, 8), p + (0, 0, 6)], 3.0, Mat("rouille", "metal", .4), 18, pas=4)
        M.tube([p - (0, 0, 8), p + (0, 0, 5.9)], 2.7, ROUILLE, 18, pas=4, dedans=True)
        M.repere("jet", *(p + (0, 0, 6)))
    for k, u in enumerate((-.45, .45)):  # tours de prise d'eau
        p = P(u, 0, 0)
        M.boite(p + (0, 3, -4), (7, 14, 7), bet, rot_y(-u * A), 3)
        M.boite(p + (0, 11, -4), (8, 1.0, 8), Mat("zinc", "mousse", .3), rot_y(-u * A), 3)
    # usine au pied, creuse, avec ses trois alternateurs
    z0 = P(0, 1, 1)[2] + 3
    X, Z, h = 26, 9, 14
    c = z0 + Z + 2
    y0 = -H + 3
    for a, b, l in (((-X, c + Z), (X, c + Z), 2 * X), ((X, c - Z), (-X, c - Z), 2 * X), ((X, c + Z), (X, c - Z), 2 * Z), ((-X, c - Z), (-X, c + Z), 2 * Z)):
        t = [box(q - 1.4, 3, q + 1.4, 11) for q in np.arange(4, l - 2, 5.5)] + [box(l / 2 - 2.2, -.1, l / 2 + 2.2, 4.5)]
        M.mur(a, b, y0, y0 + h, .5, t, avant=bet, arriere=Mat("peinture", "beton", .4, (.7, .84, .8)), chant=bet)
    M.dalle(box(-X, c - Z, X, c + Z).difference(unary_union([breche(9, c, 3, 2.4, al), breche(-14, c + 3, 1.6, 1.5, al)])), y0 + h, .4, Mat("beton_sol", "mousse", .6), "beton", bet)
    M.dalle(box(-X, c - Z, X, c + Z), y0 + .05, 3, Mat("damier", "gravats", .3), None, "beton")
    for x in (-16, 0, 16):
        M.tour((x, y0, c), [(3.6, 0), (3.6, 1.6), (3.0, 1.9), (3.0, 3.2), (1.4, 3.7), (1.2, 4.6), (.02, 4.9)], Mat("metal", "rouille", .3, (.42, .60, .58)), 26)
        M.tour((x, y0 + 4.8, c), [(.5, 0), (.5, .7), (.02, .8)], Mat("metal", "rouille", .3, C[0]), 12)
    for z in (-Z + 1, Z - 1):
        M.poutre((-X + .5, y0 + 10.5, c + z), (X - .5, y0 + 10.5, c + z), .5, .8, ROUILLE, pas=4, ipn=True)
    M.boite((6, y0 + 11.3, c), (3, .9, 2 * Z - 1.4), Mat("metal", "rouille", .4, C[1]), pas=2)


# ------------------------------------------------------------------ ville
def eglise(M):
    """Notre-Dame-des-Marées : nef, bas-côtés, clocher creux de 46 m avec sa cloche."""
    al = M.al
    M.densite = 3.5
    p = Mat("pierre", "mousse", .22)
    pi = Mat("pierre", "platre", .3)
    L, X, H = 44.0, 7.0, 15.0
    z0, z1 = -L / 2, L / 2
    for s in (1, -1):
        a, b = ((s * X, z1), (s * X, z0)) if s > 0 else ((s * X, z0), (s * X, z1))
        ar = [arche(4 + i * 5.5, 3.4, 7.0) for i in range(8)]
        ha = [affinity.translate(arche(4 + i * 5.5, 1.8, 3.8), 0, 9.6) for i in range(8)]
        M.mur(a, b, 0, H, .8, ar + ha, avant=p, arriere=pi, chant="pierre")
        xb = s * (X + 5)
        a, b = ((xb, z1), (xb, z0)) if s > 0 else ((xb, z0), (xb, z1))
        M.mur(a, b, 0, 7.4, .6, [affinity.translate(arche(4 + i * 5.5, 1.7, 3.9), 0, 1.8) for i in range(8)] + [breche(al.uniform(8, 36), 2, 1.6, 2, al)], avant=p, arriere=pi, chant="pierre")
        for zz in (z0, z1):
            q = ((s * (X + 5), zz), (s * X, zz)) if (s > 0) != (zz > 0) else ((s * X, zz), (s * (X + 5), zz))
            M.mur(q[0], q[1], 0, 9, .6, [affinity.translate(arche(2.5, 1.6, 3.6), 0, 1.6)], avant=p, arriere=pi, chant="pierre")
        pan = box(z0, 0, z1, math.hypot(5.6, 2.4)).difference(unary_union([breche(al.uniform(-18, 18), 3, 2, 1.6, al) for _ in range(2)]))
        v = norme((-s * 5.6, 2.4, 0))
        u = np.array([0, 0, -s * 1.0])
        q = pan if s < 0 else affinity.scale(pan, -1, 1, origin=(0, 0))
        M.plaque(q, (s * (X + 5.6), 7.2, 0), u, v, Mat("ardoise", "mousse", .3))
        M.plaque(affinity.scale(q, -1, 1, origin=(0, 0)), (s * (X + 5.6), 7.05, 0), -u, v, "planches")
        for i in range(9):
            zz = z0 + 1.2 + i * 5.2
            M.boite((s * (X + 5.8), 3.6, zz), (1.3, 7.2, .9), p, pas=2.5)
            M.poutre((s * (X + 5.8), 7.0, zz), (s * (X + .3), 12.6, zz), .6, .7, p, (0, 0, 1), 2)
    # toit de la nef, effondré au milieu
    h = 7.0
    l = math.hypot(X + .7, h)
    for s in (1, -1):
        pan = box(z0, -l, z1, 0).difference(creneaux(breche(-3, -3.4, 7, 3.6, al), al, 1, .3))
        v = norme((-s * (X + .7), h, 0))
        u = np.array([0, 0, -s * 1.0])
        q = pan if s < 0 else affinity.scale(pan, -1, 1, origin=(0, 0))
        M.plaque(q, (0, H + h, 0), u, v, Mat("ardoise", "mousse", .3))
        M.plaque(affinity.scale(q, -1, 1, origin=(0, 0)), (0, H + h - .15, 0), -u, v, "planches")
        for i in range(12):
            zz = z0 + 1 + i * 3.8
            if al.random() < .85:
                M.poutre((0, H + h - .4, zz), (s * (X + .3), H - .2, zz), .25, .35, "planches", (0, 0, 1), 3)
    for i in range(12):
        zz = z0 + 1 + i * 3.8
        if al.random() < .75:
            M.poutre((-X, H, zz), (X, H, zz), .3, .35, "planches", pas=3)
    pg = Polygon([(-X, 0), (X, 0), (X, H), (0, H + h - .2), (-X, H)])
    M.mur((X, z0), (-X, z0), 0, 1, .8, [affinity.translate(Point(0, 0).buffer(3, 12), X, 14), affinity.translate(arche(X, 3, 6), 0, 2.4)], avant=p, arriere=pi, chant="pierre", forme=affinity.translate(pg, X, 0))
    # clocher sur la façade sud (+z)
    T, b = 4.4, z1 + 4.0
    for k, (y0, y1) in enumerate(((0, 12), (12, 24), (24, 34))):
        for (a, c, n) in (((-T, b + T), (T, b + T), 0), ((T, b - T), (-T, b - T), 1), ((T, b + T), (T, b - T), 2), ((-T, b - T), (-T, b + T), 3)):
            if k == 0:
                t = [arche(T, 3.2, 5.6)] if n < 2 else [affinity.translate(arche(T, 1.2, 3), 0, 5)]
            elif k == 1:
                t = [affinity.translate(arche(T, 1.4, 4), 0, 3)]
            else:
                t = [affinity.translate(arche(T - 1.7, 1.9, 6.4), 0, 1.6), affinity.translate(arche(T + 1.7, 1.9, 6.4), 0, 1.6)]
            M.mur(a, c, y0, y1, .9, t, avant=p, arriere=pi, chant="pierre")
        for s in (-1, 1):
            for q in (-1, 1):
                M.boite((s * (T + .2), (y0 + y1) / 2, b + q * (T + .2)), (1.4 - k * .25, y1 - y0, 1.4 - k * .25), p, pas=3)
        M.boite((0, y1, b), (2 * T + 1.6, .5, 2 * T + 1.6), p, pas=2, faces="xXzZ")
        M.dalle(box(-T, b - T, T, b + T).difference(box(-1.8, b - 1.8, 1.8, b + 1.8)), y1, .35, Mat("planches", "mousse", .2), "planches", "planches")
    M.calque((0, 21.5, b + T + .5), (0, 0, 1), 3.4, 3.4, "horloge")
    for i in range(8):
        a, a2 = (k * math.pi / 4 + math.pi / 8 for k in (i, i + 1))
        r = 5.2
        q = [np.array([math.cos(x) * r, 34.2, b + math.sin(x) * r]) for x in (a, a2)]
        t = np.array([0, 48, b])
        if i != 2:
            M.quad(q[1], q[0], t, t, Mat("ardoise", "mousse", .25), 3)
            M.quad(q[0] - (0, .1, 0), q[1] - (0, .1, 0), t - (0, .2, 0), t - (0, .2, 0), "planches", 3)
    M.tube([(0, 47.6, b), (0, 51, b)], .07, FER, 6, pas=9); M.poutre((-.7, 50, b), (.7, 50, b), .1, .1, FER, pas=9)
    M.poutre((-T, 32.4, b), (T, 32.4, b), .5, .5, "planches", pas=3)
    M.tour((0, 28.6, b), [(1.5, 0), (1.35, .3), (1.0, 1.3), (.75, 2.4), (.3, 2.9), (.02, 3.0)], Mat("metal", "mousse", .3, (.42, .52, .44)), 18)
    M.tour((0, 28.6, b), [(1.4, .02), (.9, 1.3), (.6, 2.3), (.02, 2.7)], Mat("metal", "mousse", .3, (.3, .4, .34)), 18, dedans=True)
    M.repere("cloche", 0, 29, b)
    M.dalle(box(-X - 5, z0, X + 5, z1).union(box(-T, b - T, T, b + T)), .1, .6, Mat("beton_sol", "mousse", .4), None, "pierre")
    with M.dedans():
        bn = M.modele(F.banc_eglise)
        for i in range(12):
            for s in (-1, 1):
                if al.random() < .8:
                    M.pose(bn, (s * 3.0, .1, z0 + 9 + i * 2.1), al.normal(math.pi, .12))
        M.boite((0, .9, z0 + 4), (3, 1.4, 1.2), p, pas=1)
        for _ in range(3):
            M.pose(M.modele(F.tas, 2.6, 1.2, 60), (al.uniform(-3, 3), .1, al.uniform(-8, 6)))
    for _ in range(12):
        s = al.choice((-1, 1))
        F.pan_lierre(M, (s * (X + 5.35), 7, al.uniform(z0 + 2, z1 - 2)), (0, 0, 1), 4, 6, (s, 0, 0))
    for _ in range(60):
        M.touffe((al.uniform(-6, 6), .1, al.uniform(z0 + 5, z1 - 2)), al.uniform(.4, .9), ("herbe", "fougere", "fleurs_bleues")[al.integers(3)])


def gare(M):
    """Gare de Sainte-Aube : bâtiment à horloge le long de z, grande verrière sur deux voies (vers +x)."""
    al = M.al
    M.densite = 3
    p = Mat("pierre", "crepi", .2)
    Z, X0, X1 = 32.0, -16.0, -4.0
    for k, (y0, y1) in enumerate(((0, 6), (6, 11))):
        for (a, b, l) in (((X0, -Z), (X0, Z), 2 * Z), ((X1, Z), (X1, -Z), 2 * Z), ((X0, Z), (X1, Z), 12), ((X1, -Z), (X0, -Z), 12)):
            n = int(l / 4)
            t = [arche(l * (i + .5) / n, 2.3, 4.4) if k == 0 else box(l * (i + .5) / n - .8, 1, l * (i + .5) / n + .8, 3.4) for i in range(n)]
            M.mur(a, b, y0, y1, .5, t, avant=p, arriere=Mat("carrelage", "platre", .3, (.9, 1.0, .92)) if k == 0 else Mat("peinture", "platre", .5), chant="pierre")
    M.dalle(box(X0, -Z, X1, Z).difference(unary_union([box(X0 + 2, -8, X1 - 2, 8), breche(-10, 20, 2, 1.7, al), box(-7.5, -28, -5, -24)])), 6, .4, Mat("parquet", "gravats", .4), Mat("platre", "brique", .2), "beton")
    M.dalle(box(X0 - .6, -Z - .6, X1 + .6, Z + .6).difference(breche(-9, -16, 2.4, 2, al)), 11.2, .4, Mat("zinc", "mousse", .4), "platre", "pierre")
    M.dalle(box(X0, -Z, X1, Z), .1, .5, Mat("damier", "gravats", .35), None, None)
    T = 3.2
    for (a, b) in (((X0 - T, T), (X0 + T, T)), ((X0 + T, -T), (X0 - T, -T)), ((X0 + T, T), (X0 + T, -T)), ((X0 - T, -T), (X0 - T, T))):
        M.mur(a, b, 0, 24, .5, [arche(T, 2.6, 4.6), box(T - .8, 7, T + .8, 10), box(T - .8, 12, T + .8, 15)], avant=p, arriere="pierre", chant="pierre")
    M.calque((X0 - T - .27, 19.5, 0), (-1, 0, 0), 4, 4, "horloge")
    M.calque((X0 + T + .27, 19.5, 0), (1, 0, 0), 4, 4, "horloge")
    c = np.array([X0, 24, 0.0])
    q = [c + (s * 3.8, 0, r * 3.8) for s, r in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
    for i in range(4):
        M.quad(q[i], q[(i + 1) % 4], c + (0, 7, 0), c + (0, 7, 0), Mat("ardoise", "mousse", .2), 2, inverse=True)
    M.enseigne("gare", (X0 - .3, 7.4 if False else 5.6, 14), (-1, 0, 0), 5)
    M.enseigne("gare", (X1 + .32, 5.0, -12), (1, 0, 0), 4)
    # quais et verrière
    M.dalle(box(X1, -58, X1 + 7, 58), .95, 1.2, Mat("beton_sol", "mousse", .35), None, "pierre")
    M.dalle(box(13.0, -58, 19, 58), .95, 1.2, Mat("beton_sol", "mousse", .35), None, "pierre")
    a = Mat("metal", "rouille", .4, (.36, .52, .50))
    arc = [(-3.6 + 22.4 * (1 - math.cos(t)) / 2, 6.5 + 7.2 * math.sin(t)) for t in np.linspace(0, math.pi, 13)]
    for i in range(12):
        z = -44 + i * 8
        for k in range(12):
            M.poutre((*arc[k], z), (*arc[k + 1], z), .2, .36, a, (0, 0, 1), 3)
        for x in (-3.6, 18.8):
            M.tour((x, .95, z), [(.24, 0), (.14, .5), (.14, 5), (.3, 5.6)], a, 9)
        if i < 11:
            for k in range(0, 13):
                M.poutre((*arc[k], z), (*arc[k], z + 8), .09, .14, a, pas=8, collision=k % 3 == 0)
            for k in range(12):
                if al.random() < .5:
                    p0, p1 = arc[k], arc[k + 1]
                    M.carte((*p0, z), (*p0, z + 8), (*p1, z + 8), (*p1, z), ("vitre_sale", "vitre_cassee", "vitre_cassee2")[al.integers(3)], "G", rep=(3, 1))
    with M.dedans():
        bn = M.modele(F.banc_eglise)
        for z in (-40, -26, 14, 30, 46):
            M.pose(bn, (0, .95, z), math.pi / 2, .7)
        for z in (-6, 6):
            M.boite((-10, .7, z), (5, 1.3, 1.2), Mat("bois_peint", "planches", .3, C[2]), pas=1)
    for _ in range(50):
        M.touffe((al.uniform(4, 12), .1, al.uniform(-55, 55)), al.uniform(.5, 1.1), ("herbe", "coquelicots", "herbe_seche")[al.integers(3)])


def cinema(M):
    """L'Étoile : la salle où l'écran s'est effondré, balcon, cabine de projection."""
    al = M.al
    M.densite = 4
    X, Z, H = 11.0, 17.0, 14.0
    m = Mat("crepi", "brique", .2, (1.0, .92, .8))
    M.mur((-X, Z), (X, Z), 0, H, .4, [box(3, -.1, 8, 3.2), box(9, -.1, 13, 3.2), box(14, -.1, 19, 3.2)] + [box(3 + i * 4.3, 6, 5.4 + i * 4.3, 10) for i in range(4)], avant=m, arriere="platre", chant=m)
    M.mur((X, -Z), (-X, -Z), 0, H, .4, [breche(11, 6, 5, 4, al)], avant=Mat("brique", "mousse", .3), arriere="platre", chant="brique")
    for s in (1, -1):
        a, b = ((X, Z), (X, -Z)) if s > 0 else ((-X, -Z), (-X, Z))
        M.mur(a, b, 0, H, .4, [box(14, -.1, 15.4, 2.4), breche(22, 7, 1.8, 2, al)], avant=Mat("brique", "mousse", .3), arriere=Mat("lino", "platre", .4, (.52, .14, .14)), chant="brique")
    M.dalle(box(-X, -Z, X, Z).difference(unary_union([breche(-3, -6, 3, 2.4, al), breche(5, 6, 1.6, 1.4, al)])), H, .4, Mat("beton_sol", "mousse", .5), Mat("platre", "planches", .3), "beton")
    M.mur((-X, 9), (X, 9), 0, H, .25, [box(4, -.1, 6, 2.6), box(16, -.1, 18, 2.6), box(3, 6.2, 8.5, 9), box(13.5, 6.2, 19, 9), box(10, 9.8, 12, 10.8)], avant="platre", arriere=Mat("lino", "platre", .3, (.52, .14, .14)), chant="platre")
    M.dalle(box(-X, 1.5, X, Z).difference(box(-X + 1, 11, -X + 3, 16)), 5.6, .3, Mat("lino", "gravats", .3, (.5, .16, .15)), Mat("platre", "peinture", .3), Mat("bois_peint", t=C[1]))
    M.dalle(box(-X, -Z, X, 9), .05, 0, Mat("lino", "gravats", .35, (.5, .16, .15)), None, None)
    M.dalle(box(-X, 9, X, Z), .05, 0, Mat("damier", "gravats", .3), None, None)
    with M.dedans():
        f = Mat("lino", "mousse", .2, (.62, .16, .14))
        for r in range(11):
            for i in range(14):
                if abs(i - 6.5) > 1 and al.random() < .82:
                    x, z = -X + 1.8 + i * 1.42, -9 + r * 1.35
                    M.boite((x, .42, z), (.5, .12, .5), f, pas=9); M.boite((x, .8, z + .26), (.5, .75, .1), f, rot((1, 0, 0), .15), 9)
        for i in range(12):
            for r in range(3):
                x, z = -X + 2.4 + i * 1.5, 3 + r * 1.6
                M.boite((x, 6.0 + r * .0, z), (.5, .12, .5), f, pas=9); M.boite((x, 6.4, z + .26), (.5, .75, .1), f, pas=9)
        F.escalier(M, (-X + 2, .05, 10.6), (0, 0, 1), 1.6, 5.6, 20, .27, Mat("terrazzo"), False, False)
    M.boite((0, .6, -Z + 2), (18, 1.2, 3.4), "planches", pas=2)
    e = creneaux(box(1, 2, 17, 10).difference(breche(13, 3.4, 3, 2.4, al)), al, .6, .1)
    M.mur((8.9, -Z + .8), (-8.9, -Z + .8), .8, 11, .05, (), avant="peinture", arriere=Mat("peinture", t=(1.15, 1.15, 1.1)), forme=e)
    for s in (-1, 1):
        M.carte((s * 9 - 1.4, 1, -Z + 1.2), (s * 9 + 1.4, 1, -Z + 1.2), (s * 9 + 1.4, 11.5, -Z + 1.2), (s * 9 - 1.4, 11.5, -Z + 1.2), "rideau", teinte=(.8, .2, .18), vent=.4, vent_haut=False, pas=2)
    M.repere("ecran", 0, 6, -Z + .75)
    M.boite((0, 4.2, Z + 1.6), (18, .5, 3.0), peint(1, .2), pas=2)
    M.enseigne("cinema_etoile", (0, 5.4, Z + .22), (0, 0, 1), 6, .0)
    for i in range(18):
        M.repere("ampoules", -8.5 + i, 3.9, Z + 3.1, c=(1, .78, .42))
    p = [np.array([math.sin(k * math.pi / 5) * (2.4 if k % 2 == 0 else 1.0), H + 2 + math.cos(k * math.pi / 5) * (2.4 if k % 2 == 0 else 1.0), Z]) for k in range(10)]
    for a, b in zip(p, p[1:] + p[:1]):
        M.poutre(a, b, .3, .2, peint(1, .2), (0, 0, 1), 9)


# ------------------------------------------------------------------ plateau et montagne
def hangar(M):
    """Hangar d'aérodrome à voûte, ouvert vers +z."""
    al = M.al
    M.densite = 2.4
    X, Z, R = 16.0, 17.0, 10.0
    t = [(-X * math.cos(a), R * math.sin(a) ** .8) for a in np.linspace(0, math.pi, 17)]
    m, mi = Mat("tole", "rouille", .5, (.8, .86, .82)), Mat("tole", "rouille", .6)
    for i in range(16):
        for k in range(6):
            z0, z1 = -Z + 2 * Z * k / 6, -Z + 2 * Z * (k + 1) / 6
            if al.random() < .08:
                continue
            a, b = t[i], t[i + 1]
            M.quad((*a, z1), (*a, z0), (*b, z0), (*b, z1), m, 3, inverse=True)
            M.quad((*a, z0), (*a, z1), (*b, z1), (*b, z0), mi, 3, inverse=True)
    for k in range(7):
        z = -Z + 2 * Z * k / 6
        for i in range(16):
            M.poutre((*t[i], z), (*t[i + 1], z), .2, .4, ROUILLE, (0, 0, 1), 3)
    pf = Polygon([(x + X, y) for x, y in t])
    M.mur((X, -Z), (-X, -Z), 0, 1, .15, [box(12, -.1, 20, 5), breche(6, 4, 2, 1.8, al)], avant=m, arriere=mi, forme=pf)
    for s in (-1, 1):
        M.boite((s * 12.6, 3.0, Z + .3), (6.5, 6.0, .16), Mat("tole", "rouille", .5, C[2]), pas=2)
    M.dalle(box(-X, -Z, X, Z), .06, 0, Mat("beton_sol", "gravats", .35), None, None)
    with M.dedans():
        for _ in range(16):
            M.pose(M.modele((F.tonneau, F.caisse, F.palette, F.etagere, F.chariot)[al.integers(5)]), (al.choice((-1, 1)) * al.uniform(10, 14), .06, al.uniform(-Z + 2, Z - 3)), al.uniform(0, 6))


def avion(M, genre=0):
    """0 : petit bimoteur à hélices ; 1 : carcasse de quadrimoteur, creuse."""
    al = M.al
    M.densite = 4
    m = Mat("metal", "rouille", .28, (1.05, 1.05, 1.02))
    b = Mat("metal", "rouille", .3, C[2] if genre == 0 else C[0])
    k = 1.0 if genre == 0 else 2.3
    prof = [(-6.2, .15, 1.6), (-5.6, .55, 1.55), (-4.2, .9, 1.6), (0, .95, 1.7), (2.4, .85, 1.75), (5.2, .4, 2.0), (6.4, .15, 2.2)]
    n = 14
    for (z0, r0, y0), (z1, r1, y1) in zip(prof, prof[1:]):
        nb = max(1, int((z1 - z0) * k / 1.5))
        for j in range(nb):
            u0, u1 = j / nb, (j + 1) / nb
            for i in range(n):
                a, a2 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
                P = lambda q, u, e=0: np.array([math.cos(q) * ((r0 + (r1 - r0) * u) - e), y0 + (y1 - y0) * u + math.sin(q) * ((r0 + (r1 - r0) * u) - e), z0 + (z1 - z0) * u]) * k
                zz = z0 + (z1 - z0) * (u0 + u1) / 2
                if (genre and al.random() < .07) or (-4.6 < zz < -3.9 and i in (3, 4, 2)) or (genre and .2 < zz < .9 and i in (6, 7)):
                    continue
                M.quad(P(a2, u0), P(a, u0), P(a, u1), P(a2, u1), b if i in (0, 6, 7, 13) else m, 3)
                M.quad(P(a, u0, .04), P(a2, u0, .04), P(a2, u1, .04), P(a, u1, .04), Mat("metal", "rouille", .4, (.6, .62, .55)), 3)
    if genre:
        M.boite((0, 1.15 * k, 0), (1.5 * k, .06, 8 * k), Mat("larmee", "rouille", .4), pas=2)
    def aile(p0, p1, c0, c1, e=.14):
        p0, p1 = np.array(p0) * k, np.array(p1) * k
        for s in (1, -1):
            q = [p0 + (0, s * e * k / 2, -c0 * k / 2), p0 + (0, s * e * k / 2, c0 * k / 2), p1 + (0, s * e * k / 4, c1 * k / 2), p1 + (0, s * e * k / 4, -c1 * k / 2)]
            if (p1[0] > p0[0]) == (s > 0):
                q = [q[1], q[0], q[3], q[2]]
            M.quad(*q, m, 1.5)
        d = (p1 - p0)
        for z0_, z1_ in ((-c0 / 2, -c1 / 2), (c0 / 2, c1 / 2)):
            M.poutre(p0 + (0, 0, z0_ * k), p1 + (0, 0, z1_ * k), .1 * k, e * k, m, pas=2)
    for s in (-1, 1):
        aile((s * .7, 1.45, -.8), (s * (7.2 if not (genre and s > 0) else 4.6), 1.8, -.4), 2.0, 1.0)
        aile((s * .3, 2.2, 5.5), (s * 2.4, 2.3, 5.7), 1.2, .7, .1)
        for i, x in enumerate((2.6,) if genre == 0 else (2.3, 4.3)):
            c = np.array([s * x, 1.62, -1.9]) * k
            M.tube([c - (0, 0, .9 * k), c + (0, 0, 1.2 * k)], [.36 * k, .2 * k], b, 12, bouts=True, pas=1)
            if al.random() < .8:
                R = rot((0, 0, 1), al.uniform(0, 3))
                for q in range(3):
                    r = R @ rot((0, 0, 1), q * 2.0944)
                    M.boite(c - (0, 0, 1.0 * k) + r @ np.array([0, .55 * k, 0]), (.14 * k, 1.1 * k, .04), Mat("metal", t=(.25, .25, .26)), r, 9)
        M.tube([(s * 2.4 * k, 1.4 * k, -.9 * k), (s * 2.4 * k, .35 * k, -.9 * k)], .07 * k, FER, 6, pas=9)
        M.tube([(s * 2.4 * k - .1 * k, .32 * k, -.9 * k), (s * 2.4 * k + .1 * k, .32 * k, -.9 * k)], .32 * k, Mat("asphalte", t=(.3, .3, .3)), 12, bouts=True, pas=9)
    q = [np.array(p) * k for p in ((0, 2.1, 4.6), (0, 2.2, 6.4), (0, 4.4, 6.9), (0, 4.4, 6.1))]
    for s in (-1, 1):
        r = [p + (s * .05 * k, 0, 0) for p in q]
        M.quad(*(r if s < 0 else r[::-1]), b, 1)
    M.carte((-.5 * k, 2.0 * k, -5.0 * k), (.5 * k, 2.0 * k, -5.0 * k), (.4 * k, 2.4 * k, -4.4 * k), (-.4 * k, 2.4 * k, -4.4 * k), "vitre_cassee", "G")


def tour_controle(M):
    al = M.al
    M.densite = 5
    m = Mat("crepi", "beton", .25, (1.05, 1.02, .96))
    T = 3.2
    for k in range(5):
        y = k * 3.4
        for i, (a, b) in enumerate((((-T, T), (T, T)), ((T, -T), (-T, -T)), ((T, T), (T, -T)), ((-T, -T), (-T, T)))):
            M.mur(a, b, y, y + 3.4, .25, [box(2.4, -.1, 4, 2.4)] if k == 0 and i < 2 else [box(2.3, 1, 4.1, 2.4)], avant=m, arriere="platre", chant=m)
        M.dalle(box(-T, -T, T, T).difference(box(-1.4, -1.4, 1.4, 1.4)), y + 3.4, .22, Mat("beton_sol", "mousse", .3), "platre", "beton")
    y = 17.0
    M.dalle(box(-5, -5, 5, 5).difference(box(-1.4, -1.4, 1.4, 1.4)), y + .3, .5, Mat("lino", "gravats", .3), "beton", m)
    f = Mat("metal", "rouille", .35, C[0])
    for i in range(8):
        a, b = (k * math.pi / 4 + math.pi / 8 for k in (i, i + 1))
        p, q = np.array([4.4 * math.cos(a), y + .3, 4.4 * math.sin(a)]), np.array([4.4 * math.cos(b), y + .3, 4.4 * math.sin(b)])
        P, Q = p * (1.14, 1, 1.14) + (0, 3.2, 0), q * (1.14, 1, 1.14) + (0, 3.2, 0)
        M.poutre(p, P, .16, .16, f, (0, 0, 1), 9)
        M.poutre(p + (0, .9, 0) + (P - p) * (1, 0, 1) * .28, q + (0, .9, 0) + (Q - q) * (1, 0, 1) * .28, .12, .1, f, pas=9)
        M.quad(q, p, p + (P - p) * .28, q + (Q - q) * .28, f, 2); M.quad(p, q, q + (Q - q) * .28, p + (P - p) * .28, "platre", 2)
        if i not in (1, 4, 6):
            M.carte(p + (P - p) * .28, q + (Q - q) * .28, Q, P, ("vitre_sale", "vitre_cassee")[i % 2], "G")
        F.garde_corps(M, p * (1.3, 1, 1.3), q * (1.3, 1, 1.3), 1.0, f, 1.4) if i % 2 else None
    M.dalle(Polygon([(5.6 * math.cos(k * math.pi / 4 + math.pi / 8), 5.6 * math.sin(k * math.pi / 4 + math.pi / 8)) for k in range(8)]), y + 3.7, .3, Mat("zinc", "mousse", .3), "faux_plafond", f)
    M.tube([(0, y + 3.7, 0), (0, y + 10, 0)], .06, FER, 6, pas=9)
    with M.dedans():
        M.pose(M.modele(F.pupitre, 3.2), (0, y + .3, 3.0), 0)
        M.pose(M.modele(F.chaise), (.6, y + .3, 1.9), .6)


def coupole(M):
    """Observatoire : tambour, coupole entrouverte, lunette."""
    al = M.al
    M.densite = 4
    n, R = 28, 9.0
    m = Mat("pierre", "mousse", .15, (1.06, 1.05, 1.0))
    P = lambda a, r, y: np.array([math.cos(a) * r, y, math.sin(a) * r])
    for i in range(n):
        a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        porte = i in (6, 7)
        fen = i % 4 == 2 and not porte
        for y0, y1 in ((0, 2.6), (2.6, 4.6), (4.6, 7)):
            if (porte and y0 == 0) or (fen and y0 == 2.6):
                continue
            M.quad(P(b, R, y0), P(a, R, y0), P(a, R, y1), P(b, R, y1), m, 3)
            M.quad(P(a, R - .5, y0), P(b, R - .5, y0), P(b, R - .5, y1), P(a, R - .5, y1), "platre", 3)
        M.quad(P(b, R + .4, 7), P(a, R + .4, 7), P(a, R + .4, 7.6), P(b, R + .4, 7.6), ROUILLE, 3)
        M.quad(P(a, R + .4, 7.6), P(b, R + .4, 7.6), P(b, R - .8, 7.6), P(a, R - .8, 7.6), ROUILLE, 3, inverse=True)
        if i in (20, 21, 22):
            continue
        for k in range(6):
            t0, t1 = k * math.pi / 12, (k + 1) * math.pi / 12
            if al.random() < .04:
                continue
            Q = lambda q, t, e: P(q, (R - e) * math.cos(t), 7.6 + (R - e) * math.sin(t))
            M.quad(Q(b, t0, 0), Q(a, t0, 0), Q(a, t1, 0), Q(b, t1, 0), Mat("zinc", "mousse", .15, (1.15, 1.15, 1.12)), 3)
            M.quad(Q(a, t0, .2), Q(b, t0, .2), Q(b, t1, .2), Q(a, t1, .2), Mat("planches"), 3)
    M.dalle(Point(0, 0).buffer(R, 7), .1, .6, Mat("parquet", "gravats", .3), None, "pierre")
    M.dalle(Point(0, 0).buffer(R - .4, 7).difference(Point(0, 0).buffer(5.4, 7)), 4.2, .2, "planches", "planches", "planches")
    d = norme((math.cos(4.72 + .1), .9, math.sin(4.72 + .1)))
    M.tour((0, .1, 0), [(1.6, 0), (1.1, .5), (.8, 4.5), (1.2, 5)], Mat("metal", "rouille", .2, (.3, .4, .42)), 16)
    c = np.array([0, 6.4, 0])
    M.tube([c - d * 4.4, c - d * 2, c + d * 6.5], [.35, .6, .8], Mat("metal", "rouille", .15, (.9, .82, .6)), 18, bouts=True, pas=1.4)
    M.boite(c, (1.8, 1.4, 1.4), Mat("metal", "rouille", .2, (.3, .4, .42)), pas=1)


def oreille(M):
    """Radiotélescope de 46 m : la parabole qui écoutait."""
    al = M.al
    b = Mat("metal", "rouille", .28, (1.12, 1.12, 1.08))
    tr = Mat("metal", "rouille", .4, (.62, .68, .68))
    M.tour((0, 0, 0), [(8, 0), (7, 1), (4.4, 1.4), (3.6, 12), (4.8, 14), (4.8, 15.5)], Mat("beton", "mousse", .2, (1.1, 1.08, 1.02)), 24)
    c = np.array([0, 21, 0.0])
    M.boite((0, 18, 0), (7, 5, 7), b, pas=2)
    d = norme((0.35, 1.0, .62))
    x = norme(np.cross((0, 1, 0), d)); y = np.cross(d, x)
    P = lambda a, r, e=0: c + d * (1.0 + r * r / 62 - e) + (x * math.cos(a) + y * math.sin(a)) * r
    n, R = 32, 23.0
    rs = [1.5, 5, 9, 13, 17, 20, 23]
    for i in range(n):
        a, a2 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        for r0, r1 in zip(rs, rs[1:]):
            if al.random() < .10:
                continue
            q = [P(a, r0), P(a2, r0), P(a2, r1), P(a, r1)]
            M.quad(*q, b, 4)
            M.quad(q[1] - d * .12, q[0] - d * .12, q[3] - d * .12, q[2] - d * .12, tr, 4)
        if i % 2 == 0:
            M.poutre(P(a, 1.5, .2), P(a, R, .2), .2, .3, tr, d, 5)
            M.poutre(c - d * 2.4 + (x * math.cos(a) + y * math.sin(a)) * 3, P(a, 17, .3), .2, .2, tr, d, 6)
            M.poutre(P(a, 9, .3), c - d * .6 + (x * math.cos(a) + y * math.sin(a)) * 6.4, .14, .14, tr, d, 9)
        M.poutre(P(a, R, .1), P(a2, R, .1), .3, .3, tr, d, 9)
        M.poutre(P(a, 13, .25), P(a2, 13, .25), .16, .16, tr, d, 9)
    f = c + d * 17
    for k in range(4):
        M.tube([P(k * math.pi / 2 + .4, 15), f], .16, tr, 7, pas=6)
    M.tube([f - d * 1.2, f + d * 1.4], 1.1, b, 14, bouts=True, pas=1)
    M.repere("foyer", *f)
    M.repere("coeur", *(c + d * 3))
    for k in range(3):
        a = k * 2.0944
        F.garde_corps(M, (4.8 * math.cos(a), 15.5, 4.8 * math.sin(a)), (4.8 * math.cos(a + 1), 15.5, 4.8 * math.sin(a + 1)), 1.0, tr, 1.5)


def serre_ferme(M):
    """Longue serre maraîchère envahie."""
    al = M.al
    X, Z = 5.0, 20.0
    a = Mat("metal", "rouille", .4, (.9, .95, .92))
    for k in range(11):
        z = -Z + 4 * k
        for s in (-1, 1):
            M.poutre((s * X, 0, z), (s * X, 2.8, z), .08, .08, a, (0, 0, 1), 9); M.poutre((s * X, 2.8, z), (0, 4.8, z), .08, .08, a, (0, 0, 1), 9)
            if k < 10:
                for q in (.5, 1.5):
                    if al.random() < .6:
                        M.carte((s * X, 0 if q < 1 else 1.4, z), (s * X, 0 if q < 1 else 1.4, z + 4), (s * X, 1.4 if q < 1 else 2.8, z + 4), (s * X, 1.4 if q < 1 else 2.8, z), ("vitre_sale", "vitre_cassee", "vitre_cassee2")[al.integers(3)], "G", rep=(3, 1))
                if al.random() < .6:
                    M.carte((s * X, 2.8, z), (s * X, 2.8, z + 4), (0, 4.8, z + 4), (0, 4.8, z), ("vitre_sale", "vitre_cassee")[al.integers(2)], "G", rep=(3, 2))
        if k < 10:
            for x, y in ((-X, 2.8), (X, 2.8), (0, 4.8), (-X, 1.4), (X, 1.4)):
                M.poutre((x, y, z), (x, y, z + 4), .06, .06, a, pas=9)
    for s in (-1, 1):
        M.boite((s * 2.8, .5, 0), (2.2, .9, 2 * Z - 3), Mat("planches", "mousse", .4), pas=3)
        for _ in range(150):
            M.touffe((s * 2.8 + al.uniform(-1.2, 1.2), .9, al.uniform(-Z + 2, Z - 2)), al.uniform(.6, 1.7), ("fougere", "coquelicots", "buisson", "laurier", "fleurs_bleues")[al.integers(5)])


def grange(M):
    M.densite = 3.5
    al = M.al
    L, P, H = 20.0, 12.0, 5.5
    b = Mat("bois_peint", "planches", .5, (.64, .24, .18))
    X, Z = L / 2, P / 2
    M.mur((-X, Z), (X, Z), 0, H, .16, [box(7, -.1, 13, 4.6), box(2, 2, 3.4, 3.4), box(16.6, 2, 18, 3.4)], avant=b, arriere="planches", chant="planches")
    M.mur((X, -Z), (-X, -Z), 0, H, .16, [box(8, -.1, 12, 4.2), breche(16, 2, 1.5, 1.4, al)], avant=b, arriere="planches", chant="planches")
    for s in (1, -1):
        M.mur((s * X, s * Z), (s * X, -s * Z), 0, H, .16, [box(5, 2, 7, 4)], avant=b, arriere="planches", chant="planches")
    toit_pentes(M, L, P, H, Mat("tuiles", "mousse", .35), 5.0, trou=lambda s, l, h: [creneaux(breche(al.uniform(4, l - 4), -h * .45, 2.4, 2, al), al)], tc=b)
    M.dalle(box(-X + .2, -Z + .2, -2, Z - .2), 3.6, .16, "planches", "planches", "planches")
    M.dalle(box(-X, -Z, X, Z), .05, 0, Mat("gravats", "feuilles", .4), None, None)
    f = Mat("feuilles", "herbe", .1, (1.5, 1.3, .7))
    with M.dedans():
        for _ in range(26):
            M.boite((al.uniform(-X + 1, X - 1), .35, -Z + al.uniform(1, 3)), (1.1, .7, .7), f, rot_y(al.uniform(0, 3)), 9)
        for _ in range(10):
            M.boite((al.uniform(-X + 1, -3), 3.95, al.uniform(-Z + 1, Z - 1)), (1.1, .7, .7), f, rot_y(al.uniform(0, 3)), 9)
        for x in (-3, 3):
            for z in (-2.5, 2.5):
                M.boite((x, H / 2 + .6, z), (.26, H + 1.2, .26), "planches", pas=3)


def silo(M):
    m = Mat("tole", "rouille", .3)
    for k, x in enumerate((-3.4, 3.4)):
        M.tour((x, 0, 0), [(2.9, 0), (2.9, 13), (3.1, 13.1), (.3, 15.4), (.3, 15.9)], m, 20)
        for y in range(2, 13, 2):
            M.tour((x, y, 0), [(2.93, 0), (3.0, .06), (2.93, .12)], ROUILLE, 20)
        for y in np.arange(.4, 13, .4):
            M.boite((x, y, 3.05), (.5, .04, .04), FER, pas=9, collision=False)
    M.poutre((-3.4, 16, 0), (3.4, 16, 0), 1.0, .1, "larmee", pas=2)
    F.garde_corps(M, (-3.4, 16, .5), (3.4, 16, .5), 1.0, FER)


def halle(M):
    """Marché couvert, fonte et brique, sur la grande place."""
    al = M.al
    M.densite = 3
    X, Z = 17.0, 11.0
    a = Mat("metal", "rouille", .35, (.34, .54, .50))
    for x in np.linspace(-X, X, 7):
        for z in (-Z, -Z / 3, Z / 3, Z):
            h = 6 if abs(z) > 5 else 9.5
            M.tour((x, 0, z), [(.34, 0), (.18, .6), (.14, h - .8), (.34, h)], a, 10)
        for z0, z1, h in ((-Z, -Z / 3, 6), (Z / 3, Z, 6)):
            M.poutre((x, h, z0), (x, h, z1), .2, .4, a, pas=3)
        M.poutre((x, 9.5, -Z / 3), (x, 9.5, Z / 3), .2, .4, a, pas=3)
        for s in (-1, 1):
            M.poutre((x, 9.5, s * Z / 3), (x, 12.2, 0), .16, .26, a, pas=3)
    for s in (-1, 1):
        for z0, y0, z1, y1 in ((Z + 1, 5.7, Z / 3, 8.4), (Z / 3 + .8, 9.3, 0, 12.4)):
            l = math.hypot(z0 - z1, y1 - y0)
            pan = box(-X - 1, 0, X + 1, l).difference(unary_union([breche(al.uniform(-X + 3, X - 3), l / 2, 2, 1.4, al) for _ in range(2)]))
            v = norme((0, y1 - y0, -s * (z0 - z1)))
            u = np.array([s * 1.0, 0, 0])
            M.plaque(pan, (0, y0, s * z0), u, v, Mat("zinc", "mousse", .3))
            M.plaque(affinity.scale(pan, -1, 1, origin=(0, 0)), (0, y0 - .1, s * z0), -u, v, "planches")
    M.dalle(box(-X - 1, -Z - 1, X + 1, Z + 1), .3, .5, Mat("paves", "mousse", .25), None, "pierre")
    with M.dedans():
        for i in range(12):
            x, z = -14 + (i % 6) * 5.6, (-7.5, 7.5)[i // 6]
            c = Mat("lino", "mousse", .2, C[i % 4])
            M.boite((x, 1.0, z), (3.2, .1, 1.4), "planches", pas=2)
            for s in (-1.4, 1.4):
                M.boite((x + s, .65, z), (.1, .7, 1.2), "planches", pas=9)
                M.tube([(x + s, .3, z - .8), (x + s, 3, z - .8)], .03, FER, 5, pas=9)
            M.quad((x - 1.8, 2.6, z + .9), (x + 1.8, 2.6, z + .9), (x + 1.8, 3.1, z - .9), (x - 1.8, 3.1, z - .9), c, 2); M.quad((x + 1.8, 2.58, z + .9), (x - 1.8, 2.58, z + .9), (x - 1.8, 3.08, z - .9), (x + 1.8, 3.08, z - .9), c, 2)
            for _ in range(4):
                M.pose(M.modele(F.caisse, .5), (x + al.uniform(-1.3, 1.3), 1.05 if al.random() < .5 else .3, z + al.uniform(-.4, .4)), al.uniform(0, 6))


def pile(M, h=30.0):
    """Pile de viaduc d'autoroute, sommet à y = 0."""
    b = Mat("beton", "mousse", .25, (1.05, 1.04, 1.0))
    M.boite((0, -h / 2 - 1.4, 0), (2.0, h, 4.4), b, pas=4)
    M.boite((0, -.75, 0), (2.6, 1.5, 19), b, pas=3)
    for s in (-1, 1):
        M.poutre((0, -1.4, s * 9), (0, -5.0, s * 2), 1.8, 1.4, b, (1, 0, 0), 3)
    M.calque((1.02, -7, 0), (1, 0, 0), 4, 2, "tag_52") if False else None


def panneau_auto(M):
    m = Mat("metal", "rouille", .3, (.8, .84, .84))
    for s in (-1, 1):
        M.tube([(s * 10.4, 0, 0), (s * 10.4, 7.4, 0)], .2, m, 9, pas=4)
    for y in (6.0, 7.2):
        M.poutre((-10.6, y, 0), (10.6, y, 0), .16, .16, m, pas=6)
    for i in range(14):
        M.poutre((-10.4 + i * 1.5, 6, 0), (-9.6 + i * 1.5, 7.2, 0), .08, .08, m, pas=9, collision=False)
    M.calque((-5.2, 6.6, .12), (0, 0, 1), 7, 3.5, "route1"); M.calque((5.2, 6.6, .12), (0, 0, 1), 7, 3.5, "route2")
    for x in (-5.2, 5.2):
        M.boite((x, 6.6, .05), (6.9, 2.95, .06), m, pas=3)
