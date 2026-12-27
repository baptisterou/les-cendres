"""Mobilier, machines, végétation, gravats : tout se construit à l'origine, posé sur y = 0, face à +z."""
import math
import numpy as np
from kit import Mat, breche, norme, rot, rot_y

R_ = 9.0  # pas de subdivision des petits objets


def bloc(m, c, t, mt, r=None, faces="xXyYzZ"):
    m.boite(c, t, mt, r, R_, faces)


def acier(t=(.8, .82, .8), usure=.45):
    return Mat("metal", "rouille", usure, t)


BOIS = Mat("planches", t=(.8, .66, .52), e=1.4)
TISSU = Mat("lino", "gravats", .25, (.82, .78, .66))
ROUILLE = Mat("rouille")


def lit(m, couleur=(.86, .88, .84)):
    a = acier(couleur, .5)
    for x in (-.45, .45):
        m.poutre((x, .42, -.98), (x, .42, .98), .035, .06, a, pas=R_)
        for z in (-.98, .98):
            h = 1.05 if z < 0 else .8
            m.tube([(x, 0, z), (x, h, z)], .02, a, 5, pas=R_)
    for z, h in ((-.98, 1.05), (.98, .8)):
        m.tube([(-.45, h, z), (.45, h, z)], .02, a, 5, pas=R_)
        for x in (-.27, -.09, .09, .27):
            m.tube([(x, .42, z), (x, h, z)], .011, a, 4, pas=R_)
    if m.al.random() < .65:
        bloc(m, (m.al.normal(0, .05), .53, m.al.normal(0, .05)), (.84, .15, 1.88), TISSU, m.al.normal(0, .06), "xXYzZ")


def chaise(m):
    a = acier((.5, .5, .5), .6)
    for x in (-.2, .2):
        m.tube([(x, 0, .2), (x, .45, .2)], .014, a, 4, pas=R_)
        m.tube([(x, 0, -.24), (x, .45, -.2), (x, .88, -.26)], .014, a, 4, pas=R_)
    bloc(m, (0, .46, 0), (.42, .03, .42), BOIS)
    bloc(m, (0, .78, -.24), (.42, .18, .02), BOIS)


def bureau(m):
    bloc(m, (0, .74, 0), (1.5, .05, .75), BOIS)
    for x in (-.55, .55):
        bloc(m, (x, .36, 0), (.36, .72, .68), BOIS, faces="xXzZ")
    bloc(m, (0, .5, -.3), (.8, .4, .03), BOIS)


def armoire(m, t=(.62, .7, .66)):
    a = acier(t, .4)
    bloc(m, (0, .95, 0), (.95, 1.9, .5), a, faces="xXYz")
    bloc(m, (0, .95, .2), (.9, 1.84, .02), Mat("metal", "rouille", .7, (.25, .27, .27)))
    m.boite((.47 - .22, .95, .47), (.46, 1.84, .02), a, rot_y(-1.1), R_)
    bloc(m, (-.24, .95, .25), (.46, 1.84, .02), a)


def casiers(m, n=4):
    a = acier((.42, .56, .6), .45)
    bloc(m, (0, .95, 0), (.4 * n, 1.9, .48), a, faces="xXYz")
    for i in range(n):
        o = m.al.random() < .3
        x = (i - n / 2 + .5) * .4
        if o:
            m.boite((x + .19 + .1, .95, .24 + .16), (.38, 1.84, .015), a, rot_y(-1.0), R_)
            bloc(m, (x, .95, .05), (.36, 1.8, .02), Mat("rouille", t=(.35, .35, .35)))
        else:
            bloc(m, (x, .95, .245), (.38, 1.84, .015), a, faces="xXYZ")


def etagere(m):
    a = acier((.55, .55, .52), .6)
    for x in (-.6, .6):
        for z in (-.2, .2):
            m.poutre((x, 0, z), (x, 2.1, z), .04, .04, a, (0, 0, 1), R_)
    for i in range(5):
        bloc(m, (0, .1 + i * .48, 0), (1.22, .025, .42), a)
        for k in range(m.al.integers(0, 6)):
            h = m.al.uniform(.12, .3)
            bloc(m, (m.al.uniform(-.5, .5), .11 + i * .48 + h / 2, m.al.uniform(-.1, .1)), (m.al.uniform(.05, .22), h, m.al.uniform(.12, .25)),
                 Mat(["lino", "metal", "planches"][m.al.integers(3)], t=tuple(m.al.uniform(.35, .85, 3))), m.al.uniform(-.4, .4), "xXYzZ")


def baignoire(m):
    e = Mat("metal", "rouille", .35, (.95, .95, .92))
    pr = [(.0, .12), (.26, .13), (.36, .3), (.4, .6), (.44, .62)]
    n0 = m.P.n
    m.tour((0, 0, 0), pr, e, 14)
    m.tour((0, 0, 0), [(0, .16), (.24, .17), (.33, .32), (.37, .6)], Mat("metal", "rouille", .55, (.9, .9, .86)), 14, dedans=True)
    for b in m.P.v[-2:]:
        b[:, 2] *= 2.1
    for x in (-.25, .25):
        for z in (-.55, .55):
            bloc(m, (x, .07, z), (.06, .14, .06), ROUILLE)


def lavabo(m):
    c = Mat("metal", t=(.95, .95, .93))
    bloc(m, (0, .8, .22), (.58, .2, .42), c)
    bloc(m, (0, .901, .22), (.44, .002, .28), Mat("rouille", t=(.6, .6, .6)))
    m.tube([(0, .92, .05), (0, 1.08, .05), (0, 1.08, .2)], .015, acier(), 5, pas=R_)
    m.tube([(0, 0, .15), (0, .7, .15)], .03, acier(), 6, pas=R_)


def radiateur(m, n=9):
    a = acier((.88, .86, .78), .45)
    for i in range(n):
        x = (i - (n - 1) / 2) * .085
        bloc(m, (x, .42, 0), (.045, .62, .14), a)
    m.tube([(-n * .045, .16, 0), (n * .045, .16, 0)], .02, a, 5, pas=R_)


def fauteuil_roulant(m):
    a = acier((.7, .7, .7), .6)
    for x in (-.3, .3):
        an = np.linspace(0, 2 * np.pi, 15)
        m.tube([(x, .3 + math.sin(t) * .3, math.cos(t) * .3) for t in an], .014, a, 4, pas=R_)
        for k in range(4):
            t = k * math.pi / 4
            m.tube([(x, .3 + math.sin(t) * .3, math.cos(t) * .3), (x, .3 - math.sin(t) * .3, -math.cos(t) * .3)], .005, a, 3, pas=R_)
        m.tube([(x * .85, .1, .42), (x * .85, .5, .3), (x * .85, .5, -.22), (x * .85, .98, -.3), (x * .85, .98, -.42)], .014, a, 5, pas=R_)
        m.tube([(x * .85, .72, .22), (x * .85, .72, -.26)], .025, Mat("planches"), 5, pas=R_)
    cu = Mat("lino", "rouille", .3, (.32, .2, .16))
    bloc(m, (0, .5, .02), (.5, .05, .46), cu)
    bloc(m, (0, .76, -.27), (.5, .46, .03), cu, rot((1, 0, 0), -.15))


def table_op(m):
    a = acier((.75, .8, .8), .45)
    m.tour((0, 0, 0), [(.34, 0), (.34, .08), (.12, .14), (.12, .8)], a, 12)
    for z, y, l in ((-.75, .93, .45), (0, .9, .95), (.8, .82, .55)):
        bloc(m, (0, y, z), (.58, .1, l), Mat("lino", t=(.25, .27, .25)), rot((1, 0, 0), (y - .9) * 3))


def scialytique(m, h=1.3):
    a = acier((.85, .88, .86), .3)
    m.tube([(0, 0, 0), (0, -h, 0)], .03, a, 6, pas=R_)
    m.tour((0, -h - .22, 0), [(.62, 0), (.6, .1), (.3, .2), (.05, .24)], a, 18)
    m.disque((0, -h - .21, 0), (0, -1, 0), .6, Mat("metal", t=(.35, .37, .36)), 18)
    for k in range(7):
        t = k * math.pi / 3
        r = .38 if k < 6 else 0
        m.disque((math.cos(t) * r, -h - .225, math.sin(t) * r), (0, -1, 0), .14, Mat("metal", t=(.95, .95, .9)), 10)


def suspension(m, h=.9):
    m.tube([(0, 0, 0), (0, -h, 0)], .008, Mat("metal", t=(.15, .15, .15)), 3, pas=R_, collision=False)
    m.tour((0, -h - .16, 0), [(.24, 0), (.2, .08), (.05, .16)], acier((.35, .5, .42), .5), 12, collision=False)


def neon_plafond(m, allume=False):
    bloc(m, (0, -.05, 0), (1.3, .06, .2), acier((.85, .85, .82), .3), faces="xXyzZ")
    for x in (-.05, .05):
        m.tube([(-.6, -.1, x), (.6, -.1, x)], .016, Mat("metal", t=(.9, .92, .9)), 5, pas=R_, collision=False)


def lustre(m):
    a = Mat("metal", "rouille", .5, (.75, .6, .35))
    m.tube([(0, 0, 0), (0, -3.2, 0)], .025, a, 5, pas=R_)
    for r, y, n in ((1.5, -3.2, 12), (.95, -2.7, 8), (.5, -2.3, 6)):
        t = np.linspace(0, 2 * np.pi, 25)
        m.tube([(math.cos(k) * r, y, math.sin(k) * r) for k in t], .035, a, 5, pas=R_)
        for k in range(n):
            x = k * 2 * np.pi / n
            c, s = math.cos(x) * r, math.sin(x) * r
            m.tube([(c, y, s), (0, y + .55, 0)], .012, a, 3, pas=R_)
            m.tour((c, y, s), [(.03, 0), (.09, .06), (.06, .16)], Mat("metal", t=(.9, .85, .7)), 6)


def piano(m):
    b = Mat("planches", "gravats", .2, (.28, .2, .16))
    bloc(m, (0, .62, -.15), (1.5, 1.24, .38), b)
    bloc(m, (0, .66, .2), (1.46, .16, .36), b)
    for i in range(28):
        if m.al.random() > .12:
            bloc(m, (-.65 + i * .048, .75 + m.al.uniform(-.012, .006), .24), (.042, .03, .2), Mat("metal", t=(.95, .92, .8)), faces="xXYZ")
    for x in (-.68, .68):
        bloc(m, (x, .3, .32), (.07, .6, .07), b)


def banc_eglise(m, l=3.2):
    b = Mat("planches", "gravats", .15, (.62, .46, .34))
    bloc(m, (0, .45, 0), (l, .045, .4), b)
    bloc(m, (0, .78, -.22), (l, .5, .035), b, rot((1, 0, 0), -.12))
    for x in (-l / 2, l / 2):
        bloc(m, (x, .5, -.02), (.05, 1.0, .5), b)


def tonneau(m, t=(.35, .45, .5)):
    a = acier(t, .55)
    m.tour((0, 0, 0), [(.29, 0), (.29, .3), (.305, .31), (.29, .33), (.29, .58), (.305, .6), (.29, .62), (.29, .88)], a, 14)
    m.disque((0, .87, 0), (0, 1, 0), .29, a, 14)


def caisse(m, t=.7):
    b = Mat("planches", t=(.86, .72, .55))
    bloc(m, (0, t / 2, 0), (t * .96, t * .96, t * .96), b)
    for x in (-1, 1):
        for z in (-1, 1):
            bloc(m, (x * t * .47, t / 2, z * t * .47), (.07, t, .07), b, faces="xXYzZ")
    for x in (-1, 1):
        for y in (.04, t - .04):
            bloc(m, (x * t * .47, y, 0), (.07, .07, t), b)
            bloc(m, (0, y, x * t * .47), (t, .07, .07), b)


def palette(m):
    b = Mat("planches", t=(.8, .68, .52))
    for i in range(6):
        bloc(m, (0, .13, -.5 + i * .2), (1.15, .02, .12), b)
    for x in (-.52, 0, .52):
        bloc(m, (x, .06, 0), (.1, .11, 1.1), b)


def chariot(m):
    a = acier((.7, .74, .72), .5)
    for y in (.25, .85):
        bloc(m, (0, y, 0), (.9, .03, .5), a)
    for x in (-.43, .43):
        for z in (-.23, .23):
            m.tube([(x, 0, z), (x, .95, z)], .014, a, 4, pas=R_)


def rideau(m, l=1.6, h=2.6):
    m.tube([(-l / 2 - .1, h, 0), (l / 2 + .1, h, 0)], .015, acier(), 4, pas=R_)
    for s in (-1, 1):
        w = l * m.al.uniform(.28, .5)
        x = s * (l / 2 - w / 2)
        m.carte((x - w / 2, .05, .04), (x + w / 2, .05, .04), (x + w / 2, h, .02), (x - w / 2, h, .02), "rideau", vent=.8, vent_haut=False, pas=1.0, normale=(0, 0, 1))


def garde_corps(m, a, b, h=1.05, mt=None, pas=1.6, lisses=3, barreaux=False, manque=.0):
    a, b = np.asarray(a, float), np.asarray(b, float)
    mt = mt or acier((.35, .42, .4), .6)
    L = np.linalg.norm(b - a)
    n = max(1, round(L / pas))
    up = np.array([0, 1.0, 0])
    for i in range(n + 1):
        p = a + (b - a) * i / n
        m.poutre(p, p + up * h, .04, .04, mt, (0, 0, 1), R_, collision=False)
    for i in range(n):
        p, q = a + (b - a) * i / n, a + (b - a) * (i + 1) / n
        for k in range(1, lisses + 1):
            if m.al.random() < manque and k < lisses:
                continue
            t = up * h * k / lisses
            m.poutre(p + t, q + t, .045 if k == lisses else .025, .03, mt, pas=R_, collision=False)
        if barreaux:
            for j in range(1, 8):
                r = p + (q - p) * j / 8
                m.poutre(r, r + up * h, .014, .014, mt, (0, 0, 1), R_, collision=False)
        # collision simple : un panneau plein invisible n'est pas voulu, seule la main courante arrête
    m.poutre(a + up * h, b + up * h, .05, .05, mt, pas=2.5, collision=True)


def escalier(m, bas, direction, larg, montee, n, giron=.29, mt=None, plein=True, rampe=True):
    """Volée droite : part de bas (centre, au sol) vers direction (x, z)."""
    mt = mt or Mat("beton_sol", "gravats", .3)
    d = norme(np.array([direction[0], 0, direction[1]]))
    c = np.array([-d[2], 0, d[0]])
    bas = np.asarray(bas, float)
    h = montee / n
    ang = math.atan2(d[0], d[2])
    for i in range(n):
        p = bas + d * (i + .5) * giron + np.array([0, (i + 1) * h - h * .5, 0])
        m.boite(p, (larg, h, giron + .02), mt, ang, 1.2, "xXYz")
    a, b = bas + d * 0, bas + d * n * giron + np.array([0, montee, 0])
    if plein:
        ep = np.array([0, -.16, 0])
        q = [a - c * larg / 2 + ep, a + c * larg / 2 + ep, b + c * larg / 2 + ep, b - c * larg / 2 + ep]
        m.quad(q[0], q[1], q[2], q[3], Mat("platre", "beton", .4), 1.2)
        for s in (-1, 1):
            e = c * s * larg / 2
            r = [a + e + ep, b + e + ep, b + e, a + e + np.array([0, .02, 0])]
            m.quad(*r, mt, 1.5, inverse=s < 0)
    if rampe:
        for s in (-1, 1):
            e = c * s * (larg / 2 - .05)
            garde_corps(m, a + e + np.array([0, .1, 0]), b + e, 1.0, pas=1.2, lisses=2)
    return b


def fenetre(m, l, h, vx=2, vy=3, mt=None, p_vitre=.6):
    """Châssis dans le plan xy, centré en x, posé en y = 0."""
    mt = mt or Mat("metal", "rouille", .5, (.86, .86, .8))
    e = .055
    f4 = "xXyYzZ"
    for y in (e / 2, h - e / 2):
        m.boite((0, y, 0), (l, e, .07), mt, None, R_, "yYzZ", collision=False)
    for x in (-l / 2 + e / 2, l / 2 - e / 2):
        m.boite((x, h / 2, 0), (e, h, .07), mt, None, R_, "xXzZ", collision=False)
    for i in range(1, vx):
        m.boite((-l / 2 + l * i / vx, h / 2, 0), (.045, h, .05), mt, None, R_, "xXzZ", collision=False)
    for j in range(1, vy):
        m.boite((0, h * j / vy, 0), (l, .035, .045), mt, None, R_, "yYzZ", collision=False)
    for i in range(vx):
        for j in range(vy):
            t = m.al.random()
            if t > p_vitre:
                continue
            nom = "vitre_sale" if t < p_vitre * .5 else ("vitre_cassee" if t < p_vitre * .75 else "vitre_cassee2")
            x0, x1, y0, y1 = -l / 2 + l * i / vx, -l / 2 + l * (i + 1) / vx, h * j / vy, h * (j + 1) / vy
            m.carte((x0, y0, 0), (x1, y0, 0), (x1, y1, 0), (x0, y1, 0), nom, "G", opacite=.9)


def tas(m, r=1.5, h=.7, n=40, mts=None):
    """Tas de gravats : un monticule et des éclats."""
    mts = mts or [Mat("beton"), Mat("platre"), Mat("brique"), Mat("beton_sol")]
    g = Mat("gravats", e=1.0)
    k = 14
    an = np.linspace(0, 2 * np.pi, k, endpoint=False)
    ray = r * (1 + m.al.uniform(-.22, .22, k))
    couronnes = [(1.0, 0.0), (.72, .42), (.38, .82), (0.0, 1.0)]
    P = [[np.array([math.cos(a) * q * f, h * z * (1 + m.al.uniform(-.12, .12) * (f < 1)), math.sin(a) * q * f]) for a, q in zip(an, ray)] for f, z in couronnes]
    for i in range(3):
        for j in range(k):
            m.quad(P[i][j], P[i][(j + 1) % k], P[i + 1][(j + 1) % k], P[i + 1][j], g, 3, inverse=True)
    for _ in range(n):
        a, q = m.al.uniform(0, 6.28), r * 1.25 * m.al.random() ** .6
        t = m.al.uniform(.08, .42) * (1.2 - q / r * .5)
        y = max(0, h * (1 - q / r)) * .9
        m.caillou((math.cos(a) * q, y + t * .2, math.sin(a) * q), t, mts[m.al.integers(len(mts))], m.al.uniform(.3, .9))
    for _ in range(max(1, n // 14)):
        a, q = m.al.uniform(0, 6.28), r * .5 * m.al.random()
        d = norme(m.al.normal(0, 1, 3) * (1, .8, 1))
        d[1] = abs(d[1])
        p = np.array([math.cos(a) * q, h * .4, math.sin(a) * q])
        m.poutre(p, p + d * m.al.uniform(.7, 1.6) * r * .7, .09, .09, Mat("planches"), pas=R_, collision=False)


def ferrailles(m, a, b, n, long=.5):
    """Fers à béton qui dépassent d'une dalle rompue, du point a au point b."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    for _ in range(n):
        p = a + (b - a) * m.al.random()
        d = norme(np.cross(b - a, (0, 1, 0))) * m.al.choice((-1, 1))
        q = p + d * m.al.uniform(.15, long) + m.al.normal(0, .08, 3)
        m.tube([p, (p + q) / 2 + m.al.normal(0, .04, 3), q + (0, -m.al.uniform(0, .3), 0)], .009, ROUILLE, 3, pas=R_, collision=False)


# ---------------------------------------------------------------- machines
def vanne(m, r=.28):
    a = acier((.75, .22, .16), .5)
    t = np.linspace(0, 2 * np.pi, 13)
    m.tube([(math.cos(k) * r, math.sin(k) * r, .22) for k in t], .02, a, 5, pas=R_)
    for k in range(3):
        c, s = math.cos(k * 2.1) * r, math.sin(k * 2.1) * r
        m.tube([(0, 0, .2), (c, s, .22)], .013, a, 4, pas=R_)
    m.tube([(0, 0, -.05), (0, 0, .24)], .03, acier(), 6, pas=R_)


def chaudiere(m, l=5.0, r=1.35):
    a = acier((.36, .4, .4), .6)
    y = r + .35
    m.tube([(0, y, -l / 2), (0, y, l / 2)], r, a, 20, bouts=True)
    for z in np.linspace(-l / 2 + .3, l / 2 - .3, 5):
        t = np.linspace(0, 2 * np.pi, 21)
        m.tube([(math.cos(k) * (r + .02), y + math.sin(k) * (r + .02), z) for k in t], .045, ROUILLE, 4, pas=R_)
    for x in (-.5, .5):
        m.disque((x, y - .35, l / 2 + .03), (0, 0, 1), .38, Mat("rouille", t=(.6, .6, .6)), 12)
        m.tube([(x, y - .35, l / 2), (x, y - .35, l / 2 + .12)], .4, a, 12, pas=R_)
    for z in (-l / 3, l / 3):
        bloc(m, (0, .3, z), (2 * r * .8, .6, .4), Mat("brique"))
    m.disque((.55, y + .55, l / 2 + .02), (0, 0, 1), .15, Mat("metal", t=(.95, .95, .9)), 12)
    m.tube([(0, y + r, 0), (0, y + r + .9, 0)], .22, a, 10)


def cuve(m, r=1.2, h=3.0, t=(.6, .62, .58)):
    a = acier(t, .5)
    m.tour((0, .4, 0), [(.1, -.2), (r * .7, -.12), (r, .15), (r, h), (r * .75, h + .35), (.1, h + .48)], a, 18)
    for k in range(4):
        c, s = math.cos(k * 1.57 + .78) * r * .9, math.sin(k * 1.57 + .78) * r * .9
        m.poutre((c, 0, s), (c, .9, s), .1, .1, a, (0, 0, 1), R_)


def pompe(m):
    a = acier((.25, .42, .5), .5)
    bloc(m, (0, .12, 0), (.7, .24, 1.6), Mat("beton_sol"))
    m.tube([(0, .55, -.65), (0, .55, .1)], .27, a, 12, bouts=True, pas=R_)
    m.tube([(0, .55, .1), (0, .55, .45)], .08, ROUILLE, 8, pas=R_)
    m.tour((0, .25, .6), [(.1, 0), (.36, .1), (.38, .4), (.2, .6), (.12, 1.0)], a, 12)


def pupitre(m, l=2.4):
    a = acier((.52, .6, .54), .3)
    bloc(m, (0, .4, 0), (l, .8, .6), a, faces="xXzZ")
    m.quad((-l / 2, .8, .3), (l / 2, .8, .3), (l / 2, 1.15, -.25), (-l / 2, 1.15, -.25), a, R_)
    bloc(m, (0, 1.5, -.33), (l, .72, .14), a)
    for i in range(int(l / .26)):
        x = -l / 2 + .16 + i * .26
        m.disque((x, 1.6, -.255), (0, 0, 1), .085, Mat("metal", t=(.92, .9, .8)), 10, collision=False)
        for k in range(2):
            c = [(.8, .2, .15), (.2, .6, .3), (.85, .7, .2), (.2, .2, .2)][m.al.integers(4)]
            p = np.array([x, .87 + k * .15, .2 - k * .235])
            bloc(m, p, (.05, .05, .05), Mat("metal", t=c), rot((1, 0, 0), -.57), "xXYzZ")


# ---------------------------------------------------------------- végétation
def sapin(m, h=14.0, dense=1.0):
    al = m.al
    e = Mat("ecorce", "mousse", .25)
    m.tube([(0, -.4, 0), (al.normal(0, .08), h * .5, al.normal(0, .08)), (0, h, 0)], [h * .02 + .05, h * .012 + .03, .02], e, 7, pas=h)
    n = int(h * 1.15 * dense)
    y0 = h * .16
    for i in range(n):
        t = i / n
        y = y0 + (h - y0) * t ** .92
        L = (h * .23) * (1 - t) ** .8 + .45
        k = 5 if t < .7 else 4
        for j in range(k):
            a = al.uniform(0, .5) + j * 2 * math.pi / k + i * 1.1
            d = np.array([math.cos(a), 0, math.sin(a)])
            c = np.array([-d[2], 0, d[0]])
            pente = -.28 - .25 * (1 - t) + al.normal(0, .05)
            l = L * al.uniform(.8, 1.12)
            p0 = np.array([0, y, 0])
            p1 = p0 + d * l + np.array([0, pente * l, 0])
            w = l * .30
            s = al.uniform(.75, 1.1) * (.8 + .3 * t)
            g = (s * .95, s, s * .95)
            nn = norme(d * .5 + np.array([0, 1.0, 0]))
            m.carte(p0 - c * w - (0, w * .25, 0), p1 - c * w - (0, w * .3, 0), p1 + c * w - (0, w * .3, 0), p0 + c * w - (0, w * .25, 0), "sapin", teinte=g, vent=.25, normale=nn, vent_haut=True)


def sapin_loin(m, h=14.0):
    """Silhouette pour les arbres lointains."""
    for k in range(3):
        a = k * math.pi / 3
        d = np.array([math.cos(a), 0, math.sin(a)]) * h * .24
        for i in range(4):
            y0, y1 = h * (.1 + .21 * i), h * (.1 + .21 * i + .36)
            f0, f1 = 1 - .23 * i, .35 - .1 * i
            m.carte((0, y1, 0) - d * f1 * 0, (0, y1, 0) - d * f1 * 0 + (0, .01, 0), (0, y0, 0) + d * f0, (0, y0, 0) - d * f0, "sapin", teinte=(.8, .85, .8), normale=(0, 1, 0))


def bouleau(m, h=9.0):
    al = m.al
    e = Mat("platre", "ecorce", .4, (1.05, 1.05, 1.0))
    p = [np.array([0, -.3, 0.0])]
    for i in range(5):
        p.append(p[-1] + np.array([al.normal(0, .22), h / 5, al.normal(0, .22)]))
    m.tube(p, [.13, .11, .09, .07, .045, .02], e, 7, pas=h)
    for i in range(int(h * 4)):
        t = al.uniform(.3, 1)
        k = min(4, int(t * 5))
        c = p[k] + (p[k + 1] - p[k]) * (t * 5 - k)
        a, L = al.uniform(0, 6.28), al.uniform(1.0, 2.2) * (1.25 - t * .6)
        d = np.array([math.cos(a), al.uniform(.0, .7), math.sin(a)])
        q = norme(np.cross(d, (0, 1, 0))) * L * .5
        up = norme(np.cross(q, d)) * 0 + norme(d) * L
        s = al.uniform(.75, 1.15)
        m.carte(c - q, c + q, c + q + up, c - q + up, "bouleau", teinte=(s, s, s * .9), vent=.5, normale=norme(d + (0, .8, 0)))


def arbre_mort(m, h=7.0):
    al = m.al
    e = Mat("ecorce")
    p = [np.array([0, -.3, 0.0])]
    for i in range(4):
        p.append(p[-1] + np.array([al.normal(0, .3), h / 4, al.normal(0, .3)]))
    m.tube(p, [.18, .13, .09, .06, .02], e, 6, pas=h)
    for i in range(14):
        k = al.integers(1, 5)
        c = p[k]
        a, L = al.uniform(0, 6.28), al.uniform(1.2, 2.6)
        d = np.array([math.cos(a), .9, math.sin(a)])
        q = norme(np.cross(d, (0, 1, 0))) * L * .5
        m.carte(c - q, c + q, c + q + d * L, c - q + d * L, "branche_morte", vent=.3, normale=(0, 1, 0))


def pan_lierre(m, p, u, l, h, n, nom="lierre", teinte=(1, 1, 1)):
    """Lierre qui tombe devant un mur : p = haut centre, u = direction, n = normale du mur."""
    p, u, n = np.asarray(p, float), norme(u), norme(n)
    dec = n * m.al.uniform(.04, .12)
    up = np.array([0, 1.0, 0])
    m.carte(p - u * l / 2 - up * h + dec, p + u * l / 2 - up * h + dec, p + u * l / 2 + dec, p - u * l / 2 + dec, nom,
            teinte=teinte, vent=.25, vent_haut=False, pas=1.6, normale=norme(n + up * .35))
