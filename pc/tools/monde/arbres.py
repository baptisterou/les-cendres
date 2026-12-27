"""Les arbres de la baie. Chaque feuillage reçoit une normale tournée vers l'extérieur du houppier : la lumière glisse dessus."""
import math
import numpy as np
from outils import Mat, norme
ECORCE = Mat("planches", "mousse", .45, (.62, .52, .44))


def _feuille(M, p, t, nom, centre, teinte=(1, 1, 1), vent=.35):
    al = M.al
    n = norme(np.asarray(p, float) - centre + (0, .35 * t, 0))
    d = norme(n * .8 + al.normal(0, .75, 3))
    x = norme(np.cross(d, al.normal(0, 1, 3)))
    y = np.cross(d, x)
    k = .82 + .30 * al.random()
    M.carte(p - x * t / 2 - y * t / 2, p + x * t / 2 - y * t / 2, p + x * t / 2 + y * t / 2, p - x * t / 2 + y * t / 2, nom,
            teinte=tuple(c * k for c in teinte), vent=vent, normale=tuple(norme(n + (0, .25, 0))))


def _branche(M, a, b, r0, r1, courbe=.12, cotes=5):
    a, b = np.asarray(a, float), np.asarray(b, float)
    l = np.linalg.norm(b - a)
    m = [a + (b - a) * t + M.al.normal(0, courbe * l * .25, 3) * math.sin(t * math.pi) for t in (0, .35, .7, 1)]
    M.tube(m, [r0, r0 * .75 + r1 * .25, (r0 + r1) / 2, r1], ECORCE, cotes, pas=9)
    return m


def sapin(M, h=16.0, t=(1, 1, 1)):
    al = M.al
    _branche(M, (0, -.6, 0), (0, h * .97, 0), .018 * h, .03, .02, 7)
    y = h * .10
    while y < h * .97:
        k = 1 - (y / h)
        r = h * .30 * k ** .85 + .25
        n = max(4, int(4 + 5 * k))
        a0 = al.uniform(0, 6)
        for i in range(n):
            a = a0 + 2 * math.pi * i / n + al.normal(0, .15)
            l = r * al.uniform(.8, 1.15)
            d = np.array([math.cos(a), 0, math.sin(a)])
            s = np.array([-d[2], 0, d[0]])
            p = np.array([0, y, 0])
            q = p + d * l - (0, l * al.uniform(.22, .42), 0)
            w = s * l * .30 + (0, l * .03, 0)
            c = al.uniform(.8, 1.15)
            nn = norme(d * .75 + (0, .8, 0))
            for roul in (-.35, .35):
                ww = w * math.cos(roul) + np.array([0, 1, 0]) * l * .30 * math.sin(roul)
                M.carte(p - ww, q - ww * .9, q + ww * .9, p + ww, "sapin", teinte=(c * t[0], c * t[1], c * t[2]), vent=.18, normale=tuple(nn))
        y += h * (.035 + .020 * k)
    for a in (0, 1.57):
        d = np.array([math.cos(a), 0, math.sin(a)]) * .5
        M.carte((0, h * .9, 0) - d, (0, h * 1.03, 0) - d, (0, h * 1.03, 0) + d, (0, h * .9, 0) + d, "sapin", normale=(0, 1, 0))


def feuillu(M, h=13.0, feuille="chene", ray=5.0, tronc=.3, t=(1, 1, 1), n=130, taille=2.6, creux=.55, aplat=.8):
    al = M.al
    f = np.array([al.normal(0, .3), h * tronc, al.normal(0, .3)])
    _branche(M, (0, -.7, 0), f, .032 * h, .024 * h, .06, 8)
    centre = np.array([0, h * (tronc + 1) / 2 + .3, 0])
    dem = np.array([ray, h * (1 - tronc) / 2 * aplat, ray])
    bouts = []
    for i in range(7):
        a = i * 2 * math.pi / 7 + al.normal(0, .25)
        e = al.uniform(.1, .95)
        d = norme((math.cos(a) * (1.1 - e * .6), e, math.sin(a) * (1.1 - e * .6)))
        q = centre + d * dem * al.uniform(.6, .85)
        m = _branche(M, f, q, .016 * h, .03, .3)
        bouts.append(q)
        for _ in range(2):
            d2 = norme(d + al.normal(0, .6, 3))
            q2 = centre + d2 * dem * .82
            _branche(M, m[2], q2, .007 * h, .015, .3, 4)
            bouts.append(q2)
    for i in range(n):
        if i % 3:
            b = bouts[al.integers(len(bouts))]
            p = b + al.normal(0, .16, 3) * dem * (1, .9, 1)
        else:
            d = norme(al.normal(0, 1, 3))
            p = centre + d * dem * al.uniform(creux, 1.0)
        _feuille(M, p, taille * al.uniform(.75, 1.2), feuille, centre - (0, dem[1] * .5, 0), t)


def pin(M, h=14.0, t=(1, 1, 1)):
    """Pin parasol, penché par le vent du large."""
    al = M.al
    f = np.array([h * .12, h * .66, h * .05])
    _branche(M, (0, -.6, 0), f, .026 * h, .017 * h, .12, 8)
    c = f + (h * .03, h * .17, 0)
    for i in range(9):
        a = i * 2 * math.pi / 9 + al.normal(0, .2)
        r = h * al.uniform(.18, .34)
        b = f + (math.cos(a) * r, h * al.uniform(.14, .26), math.sin(a) * r)
        _branche(M, f - (0, h * al.uniform(0, .1), 0), b, .009 * h, .02, .25)
        for _ in range(9):
            _feuille(M, b + al.normal(0, 1, 3) * (h * .07, h * .022, h * .07), h * .17 * al.uniform(.8, 1.2), "pin", c - (0, h * .25, 0), t, .22)
    for _ in range(26):
        a, r = al.uniform(0, 6.3), h * .27 * math.sqrt(al.random())
        _feuille(M, c + (math.cos(a) * r, h * .09 * (1 - (r / h / .3) ** 2), math.sin(a) * r), h * .18, "pin", c - (0, h * .25, 0), t, .22)


def bouleau(M, h=12.0):
    al = M.al
    b = Mat("peinture", "suie", .3, (.95, .94, .90)) if False else Mat("crepi", "beton", .3, (1.0, .98, .94))
    pts = [(0, -.6, 0), (.15, h * .3, .05), (.05, h * .65, -.1), (.1, h * .97, 0)]
    M.tube(pts, [.15, .12, .07, .02], b, 7, pas=9)
    for i in range(30):
        y = h * al.uniform(.28, .97)
        a = al.uniform(0, 6.3)
        l = h * .2 * (1.15 - y / h) + .7
        q = np.array([math.cos(a) * l, y + l * .5, math.sin(a) * l])
        M.tube([(.08, y, 0), q], [.035, .012], b, 4, pas=9)
        for _ in range(5):
            _feuille(M, q * (.75 + .3 * al.random(), 1, .75 + .3 * al.random()) + al.normal(0, .35, 3) - (0, .2, 0), al.uniform(1.0, 1.7), "chene", np.array([0, h * .5, 0]), (1.15, 1.1, .8), .5)


def palmier(M, h=9.0):
    al = M.al
    p = [(0, -.5, 0), (h * .02, h * .4, 0), (h * .07, h * .8, 0), (h * .12, h, 0)]
    M.tube(p, [.26, .19, .17, .20], Mat("planches", "gravats", .3, (.8, .7, .56)), 8, pas=9)
    c = np.array(p[-1])
    for i in range(22):
        a = i * 2.399 + al.normal(0, .1)
        k = i / 21
        l = al.uniform(2.6, 3.3)
        d = np.array([math.cos(a), 0, math.sin(a)])
        q = c + d * l * (.95 - .15 * k) + (0, l * (.55 - 1.25 * k), 0)
        up = np.array([0, 1, 0]) * l * .52
        M.carte(c - up * .62, q - up * .62, q + up * .38, c + up * .38, "palme", vent=.35, normale=tuple(norme(d * .5 + (0, 1, 0))))
        s = np.cross(d, (0, 1, 0)) * l * .26
        M.carte(c - s, q - s, q + s, c + s, "palme", vent=.35, normale=tuple(norme(d * .4 + (0, 1, 0))))


def buisson(M, r=1.6, feuille="buisson", t=(1, 1, 1), n=20):
    al = M.al
    for _ in range(n):
        d = norme(al.normal(0, 1, 3) * (1, .8, 1) + (0, .3, 0))
        _feuille(M, np.array([0, r * .35, 0]) + d * (r * .7, r * .55, r * .7), r * al.uniform(.8, 1.15), feuille, np.array([0, -.2, 0]), t, .4)


def mort(M, h=9.0):
    al = M.al
    m = _branche(M, (0, -.5, 0), (.3, h, 0), .024 * h, .03, .1, 7)
    for i in range(12):
        y = h * al.uniform(.3, .95)
        a = al.uniform(0, 6.3)
        l = h * .26 * (1.2 - y / h) + .5
        q = np.array([math.cos(a) * l, y + l * al.uniform(.2, .8), math.sin(a) * l])
        _branche(M, (.1, y, 0), q, .05, .012, .4, 4)
        d = np.array([-math.sin(a), 0, math.cos(a)]) * .7
        if i % 2:
            M.carte(q - d - (0, .6, 0), q + d - (0, .6, 0), q + d + (0, .8, 0), q - d + (0, .8, 0), "branche_morte", vent=.2)
