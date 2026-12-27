"""Véhicules, mobilier de rue, port, rail, énergie."""
import math
import numpy as np
from shapely.geometry import Point, Polygon, box
from shapely.ops import unary_union
from outils import Mat, breche, creneaux, norme, rot, rot_y
import meubles as F

FER = Mat("metal", "rouille", .5, (.30, .32, .33))
ROUILLE = Mat("rouille", "metal", .35)
PNEU = Mat("asphalte", t=(.35, .35, .36))


def roue(M, x, y, z, r=.33, l=.22):
    M.tube([(x - l / 2, y, z), (x + l / 2, y, z)], r, PNEU, 12, bouts=True, pas=9)
    M.tube([(x - l / 2 - .01, y, z), (x + l / 2 + .01, y, z)], r * .55, Mat("metal", "rouille", .5), 10, bouts=True, pas=9, collision=False)


def carrosserie(M, prof, larg, mt, vitres):
    """Profil latéral (z, y) extrudé en x ; vitres : arêtes à laisser ouvertes."""
    n = len(prof)
    for s in (-1, 1):
        M.P  # flancs en éventail
        c = np.mean(prof, 0)
        for i in range(n):
            a, b = prof[i], prof[(i + 1) % n]
            p = [(s * larg / 2, q[1], q[0]) for q in (a, b, c, c)]
            if s > 0:
                p = [p[1], p[0], p[2], p[3]]
            M.quad(*p, mt, 1.2)
    for i in range(n):
        a, b = prof[i], prof[(i + 1) % n]
        if i in vitres:
            continue
        M.quad((-larg / 2, a[1], a[0]), (larg / 2, a[1], a[0]), (larg / 2, b[1], b[0]), (-larg / 2, b[1], b[0]), mt, 1.0)


def voiture(M, c=(.6, .2, .16), genre=0, epave=.55):
    """Petite voiture des années soixante-dix, vitres cassées, herbe dans les roues."""
    al = M.al
    M.densite = 6
    mt = Mat("metal", "rouille", epave, c)
    L = (3.9, 4.4, 4.5)[genre]
    h0, h1, h2 = .32, .92, (1.42, 1.38, 1.75)[genre]
    z = lambda t: -L / 2 + L * t
    for s in (-1, 1):       # flancs pleins sous la ceinture, montants au-dessus
        M.boite((s * .78, (h0 + h1) / 2, 0), (.06, h1 - h0, L - .1), mt, pas=.8)
        for t in ((.30, .36), (.52, .53), (.80, .92) if genre < 2 else (.96, .97)):
            M.poutre((s * .78, h1, z(t[0])), (s * .68, h2, z(t[1]) if t[0] > .5 else z(t[1]) + .1), .06, .07, mt, (0, 0, 1), 9)
    toit0, toit1 = z(.38), z(.80 if genre < 2 else .96)
    M.boite((0, h2, (toit0 + toit1) / 2), (1.42, .05, toit1 - toit0), mt, pas=.7)
    capot = rot((1, 0, 0), al.uniform(-.05, 0) if al.random() < .7 else -.9)
    M.boite((0, h1 + .0, z(.17)), (1.52, .05, L * .30), mt, None, .7)
    if genre < 2:
        M.boite((0, h1 + .0, z(.92)), (1.52, .05, L * .15), mt, pas=.7)
    M.boite((0, (h0 + h1) / 2, -L / 2), (1.56, h1 - h0, .06), mt, pas=.7)
    M.boite((0, (h0 + h1) / 2, L / 2), (1.56, h1 - h0, .06), mt, pas=.7)
    M.boite((0, h0, 0), (1.5, .05, L - .1), ROUILLE, pas=1.2)
    chrome = Mat("metal", "rouille", .3, (1.1, 1.1, 1.1))
    for s in (-1, 1):
        M.boite((0, h0 + .1, s * (L / 2 + .06)), (1.66, .1, .08), chrome, pas=9)
        for x in (-.58, .58):
            M.tube([(x, .68, s * (L / 2 + .02)), (x, .68, s * (L / 2 + .06))], .1, Mat("carrelage" if s < 0 else "metal", t=(1.1, 1.1, 1) if s < 0 else (1, .15, .1)), 10, bouts=True, pas=9, collision=False)
        for zz in (z(.18), z(.82)):
            if al.random() < .8:
                roue(M, s * .76, .30, zz, .30, .18)
    tissu = Mat("lino", "mousse", .3, (.45, .34, .28))
    for zz in (z(.48), z(.70)):
        for x in (-.36, .36):
            M.boite((x, .62, zz), (.5, .16, .5), tissu, pas=9, collision=False)
            M.boite((x, .95, zz + .26), (.5, .6, .12), tissu, pas=9, collision=False)
    if al.random() < .6:
        M.carte((-.68, h1 + .03, z(.33)), (.68, h1 + .03, z(.33)), (.6, h2, z(.39)), (-.6, h2, z(.39)), "vitre_cassee", "G")
    for _ in range(5):
        a = al.uniform(0, 6.28)
        M.touffe((math.cos(a) * .95, 0, math.sin(a) * L * .52), al.uniform(.4, .8), ("herbe", "herbe_seche", "fougere")[al.integers(3)])


def camion(M, bache=True):
    al = M.al
    M.densite = 5
    c = Mat("metal", "rouille", .5, (.36, .48, .54))
    for s in (-1, 1):
        M.boite((s * 1.12, 1.35, -3.2), (.08, 1.3, 1.9), c, pas=.9)
        M.poutre((s * 1.12, 2.0, -4.1), (s * 1.08, 2.75, -3.9), .1, .1, c, pas=9)
        M.poutre((s * 1.12, 2.0, -2.3), (s * 1.12, 2.75, -2.3), .1, .1, c, pas=9)
        for z in (-3.3, 1.4, 2.6):
            roue(M, s * 1.05, .48, z, .48, .3)
        M.boite((s * .5, .85, 0), (.16, .24, 8.0), FER, pas=3)
    M.boite((0, 1.35, -4.16), (2.3, 1.3, .08), c, pas=.9)
    M.boite((0, 2.78, -3.1), (2.3, .08, 1.7), c, pas=.9)
    M.boite((0, 1.35, -2.28), (2.3, 1.3, .08), c, pas=.9)
    M.boite((0, 1.12, 1.0), (2.4, .14, 6.0), Mat("planches", "mousse", .3), pas=1.5)
    if bache:
        t = Mat("lino", "mousse", .3, (.42, .46, .36))
        for z in np.linspace(-1.9, 3.9, 5):
            for s in (-1, 1):
                M.poutre((s * 1.15, 1.2, z), (s * 1.15, 3.0, z), .05, .05, FER, pas=9)
            M.poutre((-1.15, 3.0, z), (1.15, 3.0, z), .05, .05, FER, pas=9)
        p = box(-1.2, -2.0, 1.2, 4.0).difference(breche(.3, 1.4, .8, 1.3, al))
        M.dalle(p, 3.05, .02, t, t, None)
        M.mur((-1.2, -2.0), (-1.2, 4.0), 1.2, 3.05, .02, [breche(3, .8, 1.2, .6, al)], avant=t, chant=t)
        M.mur((1.2, 4.0), (1.2, -2.0), 1.2, 3.05, .02, [breche(2, .7, 1, .5, al)], avant=t, chant=t)


def autobus(M):
    import sanatorium
    sanatorium.car(M, (0, 0, 0), 0)


def conteneur(M, c=(.62, .24, .16), ouvert=True):
    M.densite = 4
    m = Mat("tole", "rouille", .35, c)
    L, l, h = 12.0, 2.44, 2.6
    M.mur((-L / 2, l / 2), (L / 2, l / 2), 0, h, .06, (), avant=m, arriere=Mat("tole", "rouille", .5, (.5, .5, .5)), chant=m)
    M.mur((L / 2, -l / 2), (-L / 2, -l / 2), 0, h, .06, [breche(6, 1.2, 1.2, .9, M.al)] if M.al.random() < .5 else (), avant=m, arriere=Mat("tole", "rouille", .5, (.5, .5, .5)), chant=m)
    M.dalle(box(-L / 2, -l / 2, L / 2, l / 2), .14, .1, Mat("planches", "gravats", .3), ROUILLE, None)
    M.dalle(box(-L / 2, -l / 2, L / 2, l / 2), h, .05, m, Mat("tole", "rouille", .5, (.5, .5, .5)), None)
    for x in (-1, 1):
        for z in (-1, 1):
            M.boite((x * (L / 2 - .06), h / 2, z * (l / 2 - .06)), (.16, h, .16), m, pas=3)
        if ouvert:
            for z in (-1, 1):
                a = M.al.uniform(1.3, 2.4)
                M.boite((x * (L / 2 + math.sin(a) * .6), h / 2, z * (l / 2 - .6 + (1 - math.cos(a)) * .6)), (1.2, h - .2, .05), m, rot_y(x * z * (a)), 2)
        else:
            M.boite((x * L / 2, h / 2, 0), (.05, h - .1, l), m, pas=2)


def portique(M):
    """Portique de quai : jambes, poutre au-dessus de l'eau, cabine, chariot. La mer est vers -x."""
    al = M.al
    M.densite = 4
    m = Mat("metal", "rouille", .45, (.86, .44, .18))
    H = 34
    for z in (-9, 9):
        for x in (-7, 9):
            M.poutre((x, 0, z), (x, H, z * .8), 1.3, 1.3, m, (0, 0, 1), 5)
            M.boite((x, .9, z), (3.2, 1.3, 2.2), FER, pas=2)
        M.poutre((-7, 12, z * .93), (9, 12, z * .93), .9, 1.1, m, pas=4)
        M.poutre((-7, 13, z * .92), (9, H - 3, z * .82), .5, .5, m, pas=4)
        M.poutre((-34, H, z * .32), (30, H, z * .32), .9, 1.9, m, pas=5, ipn=True)
        M.poutre((-7, H, z * .8), (-3, H + 13, 0), .7, .7, m, pas=4)
        M.poutre((-3, H + 13, 0), (-32, H + 1, z * .32), .25, .25, m, pas=6)
        M.poutre((-3, H + 13, 0), (28, H + 1, z * .32), .25, .25, m, pas=6)
    for x in (-7, 9):
        M.poutre((x, H - .5, -7.2), (x, H - .5, 7.2), 1.0, 1.4, m, pas=4)
        M.poutre((x, 12, -8.4), (x, 12, 8.4), .7, .9, m, pas=4)
    for x in np.arange(-33, 31, 4):
        M.poutre((x, H + .8, -2.9), (x, H + .8, 2.9), .3, .3, m, pas=6)
    M.boite((22, H + 3, 0), (9, 4.2, 5.2), Mat("tole", "rouille", .4, (.8, .78, .7)), pas=2, faces="xXYzZ")
    M.boite((-14, H - 3, 1.8), (2.6, 2.6, 2.4), Mat("metal", "rouille", .4, (.7, .74, .74)), pas=1.3, faces="xXYyz")
    for z in (-1, 1):
        for x in (-1.5, 1.5):
            M.tube([(-19 + x, H - .6, z * 1.8), (-19 + x, 14.5, z * 1.0)], .035, FER, 5, pas=9, collision=False)
    M.boite((-19, 14, 0), (5, .7, 2.4), Mat("metal", "rouille", .5, (.86, .7, .2)), pas=2)
    F.garde_corps(M, (-33, H + 1.1, 3.6), (29, H + 1.1, 3.6), 1.05, FER, 4.0, 2)
    for k in range(5):
        y0 = 1 + k * 6.4
        s = 1 if k % 2 else -1
        M.poutre((9.9, y0, -s * 5), (9.9, y0 + 6.4, s * 5), .8, .08, Mat("larmee"), pas=2)
        F.garde_corps(M, (10.35, y0, -s * 5), (10.35, y0 + 6.4, s * 5), 1.0, FER, 2.5, 2)


def entrepot(M, L=48.0, P=22.0, H=8.5):
    """Halle portuaire : sheds, portes béantes, mezzanine, palan."""
    al = M.al
    M.densite = 3
    X, Z = L / 2, P / 2
    m = Mat("brique", "mousse", .22)
    nb = int(L / 8)
    for s in (1, -1):
        a, b = ((-X, s * Z), (X, s * Z)) if s > 0 else ((X, s * Z), (-X, s * Z))
        t = []
        for i in range(nb):
            c = L * (i + .5) / nb
            t.append(box(c - 2.1, -.1, c + 2.1, 4.4) if (i + (s > 0)) % 2 else box(c - 2.4, 2.2, c + 2.4, 5.4))
        t += [breche(al.uniform(5, L - 5), al.uniform(2, 6), 2, 1.7, al)]
        M.mur(a, b, 0, H, .4, t, avant=m, arriere=Mat("brique", "platre", .4), chant=m)
        for i in range(nb + 1):
            M.boite((-X + L * i / nb, H / 2, s * (Z + .15)), (.9, H, .5), m, pas=3)
        M.boite((0, H + .1, s * Z), (L + .6, .3, .8), Mat("pierre", "mousse", .4), pas=4)
    n = 4
    for s in (1, -1):
        f = Polygon([(0, 0), (P, 0)] + [q for i in range(n) for q in ((P - P * i / n, H + 3.4), (P - P * (i + 1) / n, H))][:-1] + [(0, H)])
        M.mur((s * X, s * Z), (s * X, -s * Z), 0, H, .4, [box(P / 2 - 3, -.1, P / 2 + 3, 5.2), breche(3.5, 3, 1.4, 1.6, al)], avant=m, arriere=Mat("brique", "platre", .4), chant=m, forme=f if f.is_valid else f.buffer(0))
    for i in range(n):                                    # sheds, dans la longueur
        z0 = -Z + P * i / n
        dz = P / n
        pan = box(-X, 0, X, math.hypot(dz, 3.4))
        tr = unary_union([breche(al.uniform(-X + 3, X - 3), al.uniform(1.5, 4.5), 1.8, 1.5, al) for _ in range(3)])
        v = norme([0, 3.4, -dz]) if False else norme([0, 3.4, dz])
        o = np.array([0, H, z0])
        M.plaque(pan.difference(tr), o + (0, 0, 0), (-1, 0, 0), v, Mat("tole", "mousse", .3))
        from shapely import affinity
        M.plaque(affinity.scale(pan.difference(tr), -1, 1, origin=(0, 0)), o - np.array([0, .08, 0]), (1, 0, 0), v, Mat("tole", "rouille", .5))
        for x in np.arange(-X + 1, X, 2.0):               # verrière verticale
            M.poutre((x, H, z0 + dz), (x, H + 3.4, z0 + dz), .07, .1, FER, pas=5, collision=False)
            if al.random() < .55:
                M.carte((x, H, z0 + dz), (x + 2, H, z0 + dz), (x + 2, H + 3.3, z0 + dz), (x, H + 3.3, z0 + dz), ("vitre_sale", "vitre_cassee", "vitre_cassee2")[al.integers(3)], "G")
    M.dalle(box(-X, -Z, X, Z), .06, 0, Mat("beton_sol", "gravats", .45), None, None)
    for i in range(1, nb):
        x = -X + L * i / nb
        for z in (-Z / 2, 0, Z / 2):
            if al.random() < .9 or z:
                M.poutre((x, 0, z), (x, H, z), .34, .34, ROUILLE, (0, 0, 1), 3, ipn=True)
        M.poutre((x, H - .3, -Z), (x, H - .3, Z), .3, .55, ROUILLE, pas=3, ipn=True)
        for z in np.arange(-Z + 1.4, Z - 1.4, 2.8):
            M.poutre((x, H - .3, z), (x, H - 1.5, z + 1.4), .1, .1, ROUILLE, pas=4, collision=False)
            M.poutre((x, H - 1.5, z + 1.4), (x, H - .3, z + 2.8), .1, .1, ROUILLE, pas=4, collision=False)
    M.dalle(creneaux(box(-X + .4, -Z + .4, X * .3, -Z / 2 + .2), al, 1.5, .25), 4.2, .2, Mat("planches", "mousse", .3), Mat("planches"), "planches")
    F.garde_corps(M, (-X + .5, 4.2, -Z / 2 + .1), (X * .28, 4.2, -Z / 2 + .1), 1.0, FER, 2.0)
    with M.dedans():
        md = [M.modele(f) for f in (F.caisse, F.palette, F.tonneau, F.chariot)] + [M.modele(F.tas, 2.0, .8, 40)]
        for _ in range(60):
            x, z = al.uniform(-X + 1.5, X - 1.5), al.uniform(-Z + 1.5, Z - 1.5)
            k = al.integers(5)
            M.pose(md[k], (x, .06, z), al.uniform(0, 6.28), al.uniform(.9, 1.4))
            if k == 0 and al.random() < .6:
                M.pose(md[0], (x + .1, .06 + .72 * 1.1, z), al.uniform(0, 6.28))
        for _ in range(10):
            M.pose(md[0], (al.uniform(-X + 1.5, X * .2), 4.2, -Z + 1.6), al.uniform(0, 6))
        M.tube([(4, H - .8, 0), (4, 3.4, 0)], .03, FER, 5, pas=9, collision=False)
        M.boite((4, 3.0, 0), (.5, .8, .3), Mat("metal", "rouille", .5, (.9, .7, .2)), pas=9)
    M.calque((X * .4, 4.0, Z + .42), (0, 0, 1), 9, 4.5, ("tag_nox", "tag_demain", "tag_bruit")[al.integers(3)])
    for _ in range(9):
        F.pan_lierre(M, (al.uniform(-X, X), H, al.choice((-1, 1)) * (Z + .3)), (1, 0, 0), 4, 5, (0, 0, 1))


def bateau_peche(M, c=(.24, .42, .56), couche=.0):
    """Chalutier : coque ouverte, timonerie, mâts."""
    al = M.al
    M.densite = 5
    co = Mat("bois_peint", "rouille", .3, c)
    L = 14.0
    st = []
    for t in np.linspace(0, 1, 9):
        z = -L / 2 + L * t
        l = 2.3 * math.sin(math.pi * (.22 + .70 * (1 - t) ** .8)) ** .7 if t < 1 else .05
        h = 1.7 + 1.0 * (2 * t - .9) ** 2
        st.append([np.array(p) for p in ((0, -.7 + .5 * t ** 3, z), (l * .72, -.1, z), (l, h, z))])
    for i in range(8):
        for s in (-1, 1):
            for k in range(2):
                q = [st[i][k], st[i + 1][k], st[i + 1][k + 1], st[i][k + 1]]
                q = [p * (s, 1, 1) for p in q]
                m = co if k else Mat("bois_peint", "rouille", .4, (.56, .20, .16))
                if s > 0:
                    M.quad(q[1], q[0], q[3], q[2], m, 1.0)
                    M.quad(*[p - (.07 * s, 0, 0) for p in q], Mat("planches", "mousse", .3), 1.0)
                else:
                    M.quad(*q, m, 1.0)
                    M.quad(*[p - (.07 * s, 0, 0) for p in (q[1], q[0], q[3], q[2])], Mat("planches", "mousse", .3), 1.0)
            M.poutre(st[i][2] * (s, 1, 1), st[i + 1][2] * (s, 1, 1), .14, .1, Mat("bois_peint", t=(1, .96, .9)), pas=9)
    a = st[0]
    M.quad(a[2] * (-1, 1, 1), a[2], a[1], a[1] * (-1, 1, 1), co, 1)
    M.quad(a[1], a[2], a[2] * (-1, 1, 1), a[1] * (-1, 1, 1), co, 1)
    for i in range(8):
        w = [st[i][2][0] * .93, st[i + 1][2][0] * .93]
        M.quad((-w[0], .75, st[i][0][2]), (-w[1], .75, st[i + 1][0][2]), (w[1], .75, st[i + 1][0][2]), (w[0], .75, st[i][0][2]), Mat("planches", "mousse", .35), 1.2)
    b = Mat("bois_peint", "rouille", .25)
    for s in (-1, 1):
        for z in (-3.4, -1.0):
            M.boite((s * 1.1, 2.0, z), (.1, 2.5, .1), b, pas=9)
        M.boite((s * 1.1, 1.25, -2.2), (.06, 1.0, 2.4), b, pas=1.2)
    M.boite((0, 1.25, -1.0), (2.2, 1.0, .06), b, pas=1.2)
    M.boite((0, 3.28, -2.2), (2.7, .1, 3.0), b, pas=1.2)
    M.tube([(0, .7, 1.6), (0, 7.6, 1.4)], [.12, .06], Mat("planches"), 7, pas=2)
    M.tube([(0, 2.6, 1.5), (0, 5.6, 5.4)], .06, Mat("planches"), 6, pas=2)
    M.tube([(0, 7.4, 1.4), (0, 3.4, 6.6)], .015, FER, 4, pas=9, collision=False)
    M.tube([(0, 7.4, 1.4), (0, 3.4, -3.4)], .015, FER, 4, pas=9, collision=False)
    M.carte((-1.4, 1.0, 3.4), (1.4, 1.0, 3.4), (.4, 4.6, 4.4), (-.4, 4.6, 4.4), "grillage", teinte=(.5, .7, .5), rep=(3, 4))


def cargo(M):
    """Le Cinquantenaire : cargo de 118 m échoué, éventré, cales et coursives à parcourir. Proue vers -z."""
    al = M.al
    M.densite = 2.2
    L, B, H = 118.0, 18.0, 13.0
    ro = Mat("metal", "rouille", .62, (.32, .40, .46))
    bas = Mat("rouille", "metal", .3, (1.0, .62, .52))
    ite = Mat("rouille", "metal", .4, (.8, .75, .7))
    N = 15
    def larg(t):
        return B / 2 * (min(1, (t / .20)) ** .55 if t < .2 else (1 if t < .86 else 1 - .28 * ((t - .86) / .14) ** 2))
    pr = []
    for t in np.linspace(0, 1, N + 1):
        z = -L / 2 + L * t
        w = max(.15, larg(t))
        h = H + 3.4 * max(0, (.2 - t) / .2) ** 1.6
        pr.append([np.array((w * .62, 0, z)), np.array((w * .96, 3.2, z)), np.array((w, h, z - 5.0 * max(0, (.16 - t) / .16)))])
    trou = {(7, 1, 1), (8, 1, 1), (4, 1, -1), (11, 1, 1)}
    for i in range(N):
        for s in (-1, 1):
            for k in range(2):
                if (i, k, s) in trou:
                    continue
                q = [p * (s, 1, 1) for p in (pr[i][k], pr[i + 1][k], pr[i + 1][k + 1], pr[i][k + 1])]
                q2 = [q[1], q[0], q[3], q[2]]
                e, d = (q2, q) if s > 0 else (q, q2)
                M.quad(*e, ro if k else bas, 2.2)
                M.quad(*[p - (.18 * s, 0, 0) for p in d], ite, 3)
            for y in (2, 5.5, 9):
                pass
        M.quad((-pr[i][0][0], 0, pr[i][0][2]), (pr[i][0][0], 0, pr[i][0][2]), (pr[i + 1][0][0], 0, pr[i + 1][0][2]), (-pr[i + 1][0][0], 0, pr[i + 1][0][2]), bas, 4)
        M.quad((-pr[i + 1][0][0], .3, pr[i + 1][0][2]), (pr[i + 1][0][0], .3, pr[i + 1][0][2]), (pr[i][0][0], .3, pr[i][0][2]), (-pr[i][0][0], .3, pr[i][0][2]), ite, 4)
        for s in (-1, 1):                                    # membrures
            a, b, c = (pr[i][j] * (s * .93, 1, 1) + np.array([-.25 * s, .35 if j == 0 else 0, 0]) for j in range(3))
            M.poutre(a, b, .2, .35, ite, (0, 0, 1), 3); M.poutre(b, c, .2, .35, ite, (0, 0, 1), 3)
    # tôles arrachées autour des brèches
    for (i, k, s) in trou:
        for _ in range(7):
            p = pr[i][1] * (s, 1, 1) + np.array([0, al.uniform(0, 8), al.uniform(0, 7.8)])
            M.boite(p, (.06, al.uniform(1, 2.6), al.uniform(.8, 2)), ro, rot(al.normal(0, 1, 3), .6), 2)
    # pont, écoutilles, cloisons
    coque = Polygon([(p[2][0] * .985, p[2][2]) for p in pr] + [(-p[2][0] * .985, p[2][2]) for p in pr[::-1]]).buffer(0)
    ec = [box(-5.5, z, 5.5, z + 15) for z in (-37, -17, 3)]
    pont = coque.difference(unary_union(ec + [box(-2, 37, 2, 41), breche(6, -20, 1.6, 2.2, al)]))
    M.dalle(pont, H, .25, Mat("metal", "rouille", .7, (.55, .32, .26)), ite, ite)
    inter = Polygon([(p[1][0] * .97, p[1][2]) for p in pr] + [(-p[1][0] * .97, p[1][2]) for p in pr[::-1]]).buffer(0)
    M.dalle(inter.difference(unary_union([box(-5, z + 1, 5, z + 13) for z in (-37, -17, 3)] + [box(-6, 34, -3, 40)])), 6.4, .2, Mat("larmee", "rouille", .5), ite, ite)
    for z in (-39, -19, 1, 21, 33):
        t = min(1, max(0, (z + L / 2) / L)); w = larg(t) - .2
        M.mur((-w, z), (w, z), .3, H - .25, .2, [box(w - 1.6, .3, w + 1.6, 4.2), breche(w * .5, 8, 1.6, 1.8, al), box(w * 1.6 - .6, 6.2, w * 1.6 + .6, 8.6)], avant=ite, arriere=ite, chant=ite)
    for z in (-37, -17, 3):
        for s in (-1, 1):
            M.boite((s * 5.6, H + .6, z + 7.5), (.25, 1.3, 15.4), ro, pas=3)
        for zz in (z, z + 15):
            M.boite((0, H + .6, zz), (11.4, 1.3, .25), ro, pas=3)
        M.boite((al.uniform(-2, 2), H + 1.6, z + al.uniform(10, 13)), (11.5, .3, 6), Mat("tole", "rouille", .6), rot((0, 0, 1), al.uniform(-.2, .2)), 3)
    for z in (-19.2, .8):                                    # mâts de charge
        M.tube([(0, H, z), (0, H + 19, z)], [.6, .35], Mat("metal", "rouille", .55, (.9, .82, .6)), 10, pas=3)
        for s in (-1, 1):
            for dz in (-1, 1):
                M.tube([(s * .6, H + 2, z + dz * .6), (s * 5, H + 13, z + dz * 11)], .22, Mat("metal", "rouille", .55, (.9, .82, .6)), 7, pas=4)
                M.tube([(0, H + 18.6, z), (s * 5, H + 13, z + dz * 11)], .03, FER, 4, pas=20, collision=False)
    # château arrière, quatre ponts
    bl = Mat("metal", "rouille", .42, (1.12, 1.1, 1.04))
    y = H
    for k, (l, z0, z1) in enumerate(((7.6, 34, 53), (7.0, 35, 51), (6.4, 35.5, 48), (7.4, 35.5, 43))):
        h = 2.9
        esc = box(-l + .6, z0 + 6, -l + 2.6, z0 + 10)
        for (a, b, n) in (((-l, z1), (l, z1), l * 2), ((l, z0), (-l, z0), l * 2), ((l, z1), (l, z0), z1 - z0), ((-l, z0), (-l, z1), z1 - z0)):
            t = [box(x - .55, 1.0, x + .55, 1.9) if k < 3 else box(x - .95, .9, x + .95, 2.2) for x in np.arange(1.3, n - 1, 2.2)] + [box(n / 2 - .55, -.1, n / 2 + .55, 2.2)]
            M.mur(a, b, y, y + h, .14, t, avant=bl, arriere=Mat("peinture", "rouille", .4, (.7, .86, .8)), chant=bl)
        M.dalle(box(-l - .9, z0 - .9, l + .9, z1 + .9).difference(unary_union([esc, breche(l * .4, z1 - 4, 1.2, 1.1, al)])), y + h, .16, Mat("metal", "rouille", .6, (.5, .36, .3)), Mat("peinture", "rouille", .35), ro)
        F.garde_corps(M, (-l - .8, y + h, z0 - .8), (l + .8, y + h, z0 - .8), 1.05, bl, 1.6)
        F.garde_corps(M, (-l - .8, y + h, z1 + .8), (l + .8, y + h, z1 + .8), 1.05, bl, 1.6)
        with M.dedans():
            F.escalier(M, (-l + 1.6, y + .02, z0 + 5.9), (0, 0, 1), .9, h, 14, .27, Mat("larmee"), False, False)
        if k < 3:
            for x in (-l * .3, l * .35):
                M.mur((x, z0 + .2), (x, z1 - .2), y, y + h - .16, .08, [box(3, -.1, 4, 2.1), box(z1 - z0 - 5, -.1, z1 - z0 - 4, 2.1)], avant=Mat("peinture", "rouille", .35, (.86, .9, .8)), arriere=Mat("peinture", "rouille", .35))
            with M.dedans():
                for f, x, z in ((F.lit, l * .7, z0 + 2.5), (F.armoire, l * .7, z0 + 6), (F.bureau, -l * .65, z1 - 2), (F.chaise, .4, z1 - 3), (F.lit, l * .7, z1 - 2)):
                    M.pose(M.modele(f), (x, y + .02, z), al.uniform(0, 6))
        else:
            with M.dedans():
                M.pose(M.modele(F.pupitre, 5.0), (0, y + .02, z0 + 1.6), math.pi)
                M.tour((0, y + .02, z0 + 3.2), [(.16, 0), (.12, 1.0), (.2, 1.1)], bl, 10)
                M.tube([(.45 * math.cos(a), y + 1.3 + .45 * math.sin(a), z0 + 3.2) for a in np.linspace(0, 6.283, 17)], .03, Mat("planches"), 6, pas=9)
        y += h
    M.tour((0, y, 45), [(2.0, -3), (1.7, 5.5), (1.7, 5.6), (1.5, 5.6), (1.6, -3)], Mat("metal", "rouille", .5, (.78, .24, .18)), 18)
    M.tube([(0, y, 37), (0, y + 8, 37)], .12, bl, 7, pas=3)
    for s in (-1, 1):
        M.calque((s * (larg(.09) + .7), H - 1.2, -L / 2 + 9), (s, .15, -.35), 7, 3.5, "chiffres_blancs", case=(0, .5, .6, .5) if False else (.4, 0, .4, .5), pas=2)
        F.garde_corps(M, (s * 8.7, H, -30), (s * 8.7, H, 33), 1.0, bl, 2.5, manque=.25)
    M.calque((B / 2 + .06, 7.2, 24), (1, 0, 0), 9, 9, "baleine", pas=2)
    M.calque((-B / 2 - .06, 7.4, -8), (-1, 0, 0), 15, 7.5, "tag_mer", pas=2)


def wagon(M, genre="voyageurs", c=(.24, .42, .40)):
    al = M.al
    M.densite = 5
    L = 20.0 if genre == "voyageurs" else 13.0
    m = Mat("metal", "rouille", .45, c)
    for z in (-L / 2 + 2.6, L / 2 - 2.6):
        for dz in (-1.1, 1.1):
            for s in (-1, 1):
                M.tube([(s * .72, .46, z + dz), (s * .84, .46, z + dz)], .45, ROUILLE, 14, bouts=True, pas=9)
            M.tube([(-.75, .46, z + dz), (.75, .46, z + dz)], .07, ROUILLE, 6, pas=9, collision=False)
        M.boite((0, .62, z), (1.9, .3, 3.2), ROUILLE, pas=2)
    M.dalle(box(-1.4, -L / 2, 1.4, L / 2), 1.15, .16, Mat("lino", "gravats", .4, (.5, .45, .4)) if genre == "voyageurs" else Mat("planches", "gravats", .4), ROUILLE, ROUILLE)
    if genre == "voyageurs":
        for s in (-1, 1):
            a, b = ((-1.42, -L / 2), (-1.42, L / 2)) if s < 0 else ((1.42, L / 2), (1.42, -L / 2))
            t = [box(x - .72, 1.0, x + .72, 1.95) for x in np.arange(3.4, L - 3, 1.9)] + [box(1.2, .0, 2.2, 2.2), box(L - 2.2, .0, L - 1.2, 2.2)]
            M.mur(a, b, 1.15, 3.6, .08, t, avant=m, arriere=Mat("bois_peint", "rouille", .2, (.86, .74, .52)), chant=m)
        for z in (-1, 1):
            a, b = ((-1.42, L / 2), (1.42, L / 2)) if z > 0 else ((1.42, -L / 2), (-1.42, -L / 2))
            M.mur(a, b, 1.15, 3.6, .08, [box(.95, 0, 1.89, 2.1)], avant=m, chant=m)
        tr = breche(0, al.uniform(-6, 6), .8, 1.6, al)
        for s in (-1, 1):
            pass
        M.dalle(box(-1.5, -L / 2 - .1, 1.5, L / 2 + .1).difference(tr), 3.72, .1, Mat("zinc", "rouille", .4), Mat("peinture", "rouille", .3), m)
        cu = Mat("lino", "mousse", .25, (.55, .24, .20))
        with M.dedans():
            for z in np.arange(-L / 2 + 3.4, L / 2 - 3, 1.9):
                for s in (-1, 1):
                    if al.random() < .85:
                        M.boite((s * .88, 1.58, z), (.95, .14, .95), cu, pas=9)
                        M.boite((s * .88, 2.05, z), (.95, .95, .12), cu, pas=9)
                M.poutre((-1.3, 2.95, z), (1.3, 2.95, z), .03, .03, FER, pas=9, collision=False)
        M.calque((1.47, 2.3, 0), (1, 0, 0), 4, 2, "tag_echo")
    else:
        for s in (-1, 1):
            a, b = ((-1.42, -L / 2), (-1.42, L / 2)) if s < 0 else ((1.42, L / 2), (1.42, -L / 2))
            M.mur(a, b, 1.15, 3.5, .08, [box(L / 2 - 1.4, .02, L / 2 + 1.4, 2.2)], avant=Mat("bois_peint", "rouille", .3, c), arriere="planches", chant="planches")
            M.boite((s * 1.5, 2.3, 2.6), (.06, 2.2, 2.6), Mat("bois_peint", "rouille", .35, c), pas=2)
        for z in (-1, 1):
            a, b = ((-1.42, L / 2), (1.42, L / 2)) if z > 0 else ((1.42, -L / 2), (-1.42, -L / 2))
            M.mur(a, b, 1.15, 3.5, .08, (), avant=Mat("bois_peint", "rouille", .3, c), arriere="planches")
        M.dalle(box(-1.55, -L / 2, 1.55, L / 2), 3.62, .1, Mat("tole", "rouille", .5), "planches", m)
    for z in (-L / 2, L / 2):
        for s in (-1, 1):
            M.tube([(s * .85, 1.05, z), (s * .85, 1.05, z + math.copysign(.5, z))], .09, ROUILLE, 8, bouts=True, pas=9)
            M.tour((s * .85, 1.05, z), [(.01, 0)], ROUILLE, 3) if False else None


def lampadaire(M, h=8.0, double=False):
    a = Mat("metal", "rouille", .4, (.30, .36, .36))
    M.tour((0, 0, 0), [(.22, 0), (.16, .5), (.09, .7)], a, 10)
    M.tube([(0, .6, 0), (0, h - .8, 0), (0, h, .5), (0, h + .1, 1.7)], [.08, .06, .055, .05], a, 7, pas=6)
    M.boite((0, h + .06, 2.0), (.30, .12, .8), a, pas=9)
    M.feu((0, h - .1, 2.0), (1.0, .74, .42), 22, 1.0, "rue")


def reverbere(M):
    a = Mat("metal", "rouille", .35, (.20, .28, .27))
    M.tour((0, 0, 0), [(.24, 0), (.24, .12), (.12, .3), (.14, .9), (.07, 1.1), (.05, 3.2), (.10, 3.3)], a, 10)
    for i in range(4):
        q = rot_y(i * math.pi / 2)
        M.poutre(q @ (.13, 3.35, .13), q @ (.19, 3.9, .19), .025, .025, a, pas=9, collision=False)
    M.tour((0, 3.9, 0), [(.30, 0), (.16, .18), (.03, .32)], a, 8)
    M.feu((0, 3.6, 0), (1.0, .72, .40), 14, .7, "rue")


def poteau(M):
    b = Mat("planches", "mousse", .3, (.6, .5, .42))
    M.tube([(0, -1, 0), (.08, 8.4, 0)], [.15, .11], b, 7, pas=4)
    M.boite((.08, 7.8, 0), (1.9, .12, .12), b, pas=9)
    for x in (-.85, -.4, .5, .95):
        M.tube([(x, 7.86, 0), (x, 8.06, 0)], .04, Mat("carrelage", t=(.9, 1, .95)), 6, pas=9, collision=False)


def pylone(M, h=38):
    m = Mat("metal", "rouille", .35, (.62, .66, .66))
    b = 3.4
    f = lambda y: b * (1 - y / h) ** 1.25 + .5
    ys = [0, 6, 12, 17, 22, 26, 30, 34, h]
    for i in range(len(ys) - 1):
        r0, r1 = f(ys[i]), f(ys[i + 1])
        for k in range(4):
            q0, q1 = rot_y(k * math.pi / 2), rot_y((k + 1) * math.pi / 2)
            M.poutre(q0 @ (r0, ys[i], r0), q0 @ (r1, ys[i + 1], r1), .16, .16, m, pas=9)
            M.poutre(q0 @ (r0, ys[i], r0), q1 @ (r1, ys[i + 1], r1), .08, .08, m, pas=9, collision=False)
            M.poutre(q1 @ (r0, ys[i], r0), q0 @ (r1, ys[i + 1], r1), .08, .08, m, pas=9, collision=False)
            M.poutre(q0 @ (r1, ys[i + 1], r1), q1 @ (r1, ys[i + 1], r1), .08, .08, m, pas=9, collision=False)
    for y, l in ((26, 8), (31, 6.5), (36, 5)):
        for s in (-1, 1):
            M.poutre((s * .5, y, 0), (s * l, y + .4, 0), .14, .14, m, pas=9)
            M.poutre((s * .5, y + 1.7, 0), (s * l, y + .4, 0), .1, .1, m, pas=9)
            M.tube([(s * l, y + .4, 0), (s * l, y - 1.6, 0)], .09, Mat("carrelage", t=(.5, .7, .66)), 7, pas=9, collision=False)


def eolienne(M, tourne=True):
    m = Mat("peinture", "rouille", .18)
    M.densite = 3
    M.tube([(0, -1, 0), (0, 52, 0)], [2.0, 1.1], m, 20, pas=6)
    M.boite((0, 53, 1.2), (2.6, 2.6, 7), m, pas=2)
    M.repere("rotor", 0, 53, -3.2)


def pale(M):
    """Rotor d'éolienne, dans le plan xy, centré à l'origine."""
    m = Mat("peinture", "rouille", .2)
    M.tour((0, 0, 0), [(.01, 0)], m, 3) if False else M.boite((0, 0, 0), (1.6, 1.6, 1.4), m, pas=1)
    for i in range(3):
        R = rot((0, 0, 1), i * 2 * math.pi / 3)
        for k in range(6):
            y0, y1 = .6 + k * 3.7, .6 + (k + 1) * 3.7
            w0, w1 = (1.0, 1.9, 1.7, 1.4, 1.1, .8, .35)[k], (1.0, 1.9, 1.7, 1.4, 1.1, .8, .35)[k + 1]
            for s in (1, -1):
                q = [(-w0 / 2, y0, s * .09), (w0 / 2, y0, s * .09), (w1 / 2, y1, s * .07), (-w1 / 2, y1, s * .07)]
                q = [R @ np.array(p) for p in (q if s > 0 else [q[1], q[0], q[3], q[2]])]
                M.quad(*q, m, 4)
        M.boite(R @ (0, 11.5, 0), (1.3, 22, .2), m, R, 30, "")


def chateau_eau(M):
    M.densite = 4
    m = Mat("beton", "mousse", .3, (1.1, 1.08, 1.0))
    for i in range(8):
        a = i * math.pi / 4
        c, s = math.cos(a), math.sin(a)
        M.poutre((c * 4.6, 0, s * 4.6), (c * 3.4, 22, s * 3.4), .7, .7, m, (0, 0, 1), 4)
    for y in (7, 14):
        M.tube([(math.cos(a) * (4.6 - y * .055), y, math.sin(a) * (4.6 - y * .055)) for a in np.linspace(0, 6.2832, 17)], .28, m, 6, pas=4)
    M.tour((0, 22, 0), [(3.0, 0), (6.4, 3.4), (6.8, 8.5), (6.8, 8.8), (0.05, 10.4)], m, 24)
    M.tour((0, 22, 0), [(2.6, .35), (6.0, 3.6), (6.5, 8.4), (0.05, 10.0)], Mat("beton", "mousse", .5), 24, dedans=True, a0=.5, a1=6.0)
    M.tube([(0, 0, 0), (0, 22.4, 0)], .7, m, 12, pas=4)
    M.calque((0, 27.8, 6.86), (0, 0, 1), 6, 6, "tag_52", pas=1)
    F.garde_corps(M, (-4, 32, -2), (4, 32, -2), 1.0, FER)


def station_essence(M):
    al = M.al
    M.densite = 5
    b = Mat("metal", "rouille", .3, (1.1, 1.1, 1.05))
    for x in (-7, 7):
        M.boite((x, 2.4, 0), (.5, 4.8, .5), b, pas=2)
    M.dalle(creneaux(box(-10.5, -4.5, 10.5, 4.5), al, 1.2, .12), 5.6, .8, Mat("zinc", "mousse", .35), Mat("faux_plafond", "rouille", .3), Mat("metal", "rouille", .3, (.16, .52, .60)))
    M.enseigne("station", (0, 5.22, 4.72), (0, 0, 1), 3.2)
    for x in (-7, 0, 7):
        M.boite((x, .1, 0), (3.0, .2, 1.4), Mat("beton", "mousse", .3), pas=2)
        for d in (-.7, .7):
            M.boite((x + d, .95, 0), (.62, 1.6, .5), Mat("metal", "rouille", .4, (.9, .42, .2) if x else (.2, .55, .6)), pas=1)
            M.boite((x + d, 1.45, .26), (.44, .34, .02), Mat("carrelage", t=(.8, .9, .8)), pas=9, collision=False)
            M.tube([(x + d + .33, 1.3, 0), (x + d + .5, .5, .1), (x + d + .4, .3, .2), (x + d + .33, 1.0, .2)], .02, PNEU, 5, pas=1, collision=False)
    c = Mat("crepi", "brique", .25)
    for (a, bb, t) in (((-6, -7), (6, -7), [box(1, .6, 5, 2.7), box(5.4, -.1, 6.6, 2.5), box(7, .6, 11, 2.7)]), ((6, -12), (-6, -12), [box(4, 1, 5.4, 2.4)]), ((6, -7), (6, -12), []), ((-6, -12), (-6, -7), [breche(2.5, 1.5, 1.2, 1.2, al)])):
        M.mur(a, bb, 0, 3.3, .22, t, avant=c, arriere=Mat("peinture", "platre", .4), chant=c)
    M.dalle(box(-6.2, -12.2, 6.2, -6.8).difference(breche(2, -9.5, 1.3, 1, al)), 3.5, .22, Mat("beton_sol", "mousse", .5), Mat("faux_plafond", "platre", .3), "beton")
    M.dalle(box(-6, -12, 6, -7), .06, 0, Mat("carrelage", "gravats", .4), None, None)
    with M.dedans():
        for x in (-4, -1.6, 3.8):
            M.pose(M.modele(F.etagere), (x, .06, -10.8), 0)
        M.boite((2.6, .6, -8.6), (2.6, 1.1, .6), Mat("bois_peint", "rouille", .3, (.8, .5, .3)), pas=1)


def kiosque(M):
    """Kiosque à musique de la place."""
    M.densite = 6
    n = 8
    b = Mat("metal", "rouille", .3, (.42, .56, .54))
    p = Polygon([(4.6 * math.cos(i * 2 * math.pi / n), 4.6 * math.sin(i * 2 * math.pi / n)) for i in range(n)])
    M.dalle(p, 1.1, 1.1, Mat("planches", "mousse", .3), None, Mat("pierre", "mousse", .3))
    for i in range(n):
        a, a2 = i * 2 * math.pi / n, (i + 1) * 2 * math.pi / n
        q = np.array([math.cos(a) * 4.3, 1.1, math.sin(a) * 4.3])
        r = np.array([math.cos(a2) * 4.3, 1.1, math.sin(a2) * 4.3])
        M.tour(q, [(.12, 0), (.06, .3), (.06, 3.1), (.14, 3.3)], b, 8)
        if i != 2:
            F.garde_corps(M, q, r, .95, b, 1.2, barreaux=True)
        M.poutre(q + (0, 3.3, 0), r + (0, 3.3, 0), .12, .3, b, pas=2)
        M.quad(q * (1.16, 1, 1.16) + (0, 3.3, 0), (0, 6.6, 0), (0, 6.6, 0), r * (1.16, 1, 1.16) + (0, 3.3, 0), Mat("zinc", "mousse", .3), 1.4)
        M.quad((0, 6.55, 0), q * (1.16, 1, 1.16) + (0, 3.25, 0), r * (1.16, 1, 1.16) + (0, 3.25, 0), (0, 6.55, 0), Mat("bois_peint", "planches", .3, (.7, .85, .85)), 1.4)
    M.tour((0, 6.5, 0), [(.3, 0), (.1, .4), (.25, .8), (.02, 1.5)], b, 8)
    M.boite((0, .5, 5.2), (2.2, .5, 1.0), Mat("pierre", "mousse", .3), pas=9)


def fontaine(M):
    p = Mat("pierre", "mousse", .35)
    M.tour((0, 0, 0), [(5.2, 0), (5.2, .7), (4.7, .75), (4.6, .15), (0.02, .12)], p, 28)
    M.tour((0, 0, 0), [(1.3, 0), (.8, .5), (.5, 1.8), (2.3, 2.3), (2.4, 2.5), (.5, 2.35), (.35, 3.6), (1.2, 3.9), (1.25, 4.05), (.2, 3.95), (.15, 4.6)], p, 20)
    m = Mat("metal", "mousse", .35, (.30, .46, .42))           # la baleine de bronze
    M.tube([(-1.1, 4.7, 0), (-.7, 5.1, 0), (0, 5.3, 0), (.7, 5.15, 0), (1.2, 5.5, 0), (1.45, 6.0, 0)], [.05, .34, .46, .30, .12, .05], m, 12, pas=.3)
    for s in (-1, 1):
        M.poutre((1.4, 5.95, 0), (1.75, 6.25, s * .5), .3, .06, m, pas=9)
        M.poutre((-.3, 5.0, s * .35), (-.1, 4.7, s * .95), .3, .06, m, pas=9)
    M.eaux.append(dict(y=.55, x0=-4.7, z0=-4.7, x1=4.7, z1=4.7, rond=1))


def banc(M):
    b = Mat("planches", "mousse", .3, (.7, .85, .75))
    for s in (-1, 1):
        M.poutre((s * .75, 0, -.2), (s * .75, .85, -.32), .05, .07, FER, (1, 0, 0), 9)
        M.poutre((s * .75, 0, .22), (s * .75, .42, .2), .05, .07, FER, (1, 0, 0), 9)
    for i in range(4):
        M.boite((0, .44, -.16 + i * .12), (1.8, .04, .1), b, pas=9)
    for i in range(3):
        M.boite((0, .58 + i * .13, -.29 - i * .015), (1.8, .1, .035), b, pas=9)


def abribus(M):
    M.densite = 6
    for x in (-1.9, 1.9):
        M.boite((x, 1.2, -.7), (.08, 2.4, .08), FER, pas=9)
        M.boite((x, 1.2, .5), (.08, 2.4, .08), FER, pas=9)
        M.carte((x, .2, -.7), (x, .2, .5), (x, 2.2, .5), (x, 2.2, -.7), "vitre_cassee", "G")
    M.boite((0, 2.45, -.1), (4.2, .1, 1.6), Mat("metal", "rouille", .4, (.4, .5, .5)), pas=1.5)
    M.carte((-1.9, .2, -.7), (1.9, .2, -.7), (1.9, 2.2, -.7), (-1.9, 2.2, -.7), "vitre_sale", "G")
    M.boite((0, .45, -.45), (3.2, .06, .4), Mat("planches", "mousse", .3), pas=2)
    M.calque((1.2, 1.3, -.66), (0, 0, 1), 1.0, 1.4, "affiche_fete")


def jeux(M):
    """Aire de jeux : balançoires, toboggan, cage à écureuil."""
    c1, c2, c3 = (Mat("metal", "rouille", .45, c) for c in ((.9, .3, .2), (.95, .75, .2), (.2, .5, .75)))
    for s in (-1, 1):
        M.poutre((-5 + s * 2.2, 0, -1), (-5 + s * 2.2, 2.8, 0), .08, .08, c1, pas=9)
        M.poutre((-5 + s * 2.2, 0, 1), (-5 + s * 2.2, 2.8, 0), .08, .08, c1, pas=9)
        for d in (-.22, .22):
            M.tube([(-5 + s * .9 + d, 2.8, 0), (-5 + s * .9 + d, .55, .15 * s)], .012, FER, 4, pas=9, collision=False)
        M.boite((-5 + s * .9, .54, .15 * s), (.5, .04, .22), "planches", pas=9)
    M.poutre((-7.2, 2.8, 0), (-2.8, 2.8, 0), .09, .09, c1, pas=9)
    M.boite((1, 1.9, -1), (1.0, .06, 1.0), c2, pas=9)
    for x in (.55, 1.45):
        for z in (-1.45, -.55):
            M.boite((x, 1.4, z), (.07, 2.8, .07), c3, pas=9)
    M.poutre((1, 1.9, -.5), (1, .35, 2.4), .55, .04, Mat("metal", "rouille", .2), pas=1)
    for y in np.arange(.3, 1.9, .3):
        M.boite((1, y, -1.6 - (1.9 - y) * .3), (.5, .05, .05), c3, pas=9)
    for i in range(12):
        a = i * math.pi / 6
        M.tube([(5 + math.cos(a) * 1.7 * math.cos(b), 1.7 * math.sin(b), math.sin(a) * 1.7 * math.cos(b)) for b in np.linspace(0, 1.5, 6)], .025, (c1, c2, c3)[i % 3], 5, pas=9, collision=False)
    for b in (.4, .8, 1.2):
        M.tube([(5 + math.cos(a) * 1.7 * math.cos(b), 1.7 * math.sin(b), math.sin(a) * 1.7 * math.cos(b)) for a in np.linspace(0, 6.2832, 13)], .025, c2, 5, pas=9, collision=False)
    for _ in range(14):
        M.touffe((M.al.uniform(-7, 7), 0, M.al.uniform(-3, 3)), .8, ("herbe", "coquelicots", "fleurs_bleues")[M.al.integers(3)])


def caravane(M, c=(1.0, .96, .84), allume=False):
    M.densite = 7
    m = Mat("metal", "rouille", .2 if allume else .4, c)
    b = Mat("metal", "rouille", .3, (.36, .62, .62))
    L, l = 5.0, 2.1
    f = Polygon([(0, .3), (0, 1.6), (.35, 2.1), (L - .35, 2.1), (L, 1.6), (L, .3), (L - .3, 0), (.3, 0)])
    M.mur((-L / 2, l / 2), (L / 2, l / 2), .45, 2.55, .06, [box(.7, .9, 1.9, 1.6), box(3.4, .9, 4.4, 1.6), box(2.2, .02, 2.95, 1.85)], avant=m, arriere=Mat("bois_peint", "planches", .2, (.9, .8, .6)), forme=f)
    M.mur((L / 2, -l / 2), (-L / 2, -l / 2), .45, 2.55, .06, [box(.9, .9, 2.0, 1.6), box(3.0, .9, 4.1, 1.6)], avant=m, arriere=Mat("bois_peint", "planches", .2, (.9, .8, .6)), forme=f)
    q = [np.array(p) for p in f.exterior.coords[:-1]]
    for a, d in zip(q, q[1:] + q[:1]):
        if a[1] >= 1.6 or d[1] >= 1.6 or a[0] == d[0]:
            p = lambda v, z: (v[0] - L / 2, v[1] + .45, z)
            if a[0] == d[0]:
                continue
            M.quad(p(a, l / 2), p(d, l / 2), p(d, -l / 2), p(a, -l / 2), m, 1)
            M.quad(p(d, l / 2 - .02), p(a, l / 2 - .02), p(a, -l / 2 + .02), p(d, -l / 2 + .02), "planches", 1)
    M.boite((-L / 2, 1.35, 0), (.05, 1.2, l), m, pas=1); M.boite((L / 2, .95, 0), (.05, .5, l), m, pas=1)
    M.dalle(box(-L / 2, -l / 2, L / 2, l / 2), .5, .08, Mat("lino", "gravats", .2, (.8, .5, .4)), FER, FER)
    M.boite((0, 1.12, l / 2 + .035), (L - .5, .16, .02), b, pas=2, collision=False)
    for s in (-1, 1):
        roue(M, .2, .34, s * (l / 2 - .1), .34, .16) if False else M.tube([(.2, .34, s * (l / 2 - .22)), (.2, .34, s * (l / 2))], .34, PNEU, 12, bouts=True, pas=9)
    M.poutre((L / 2, .5, 0), (L / 2 + 1.2, .45, 0), .1, .08, FER, pas=9)
    with M.dedans():
        M.boite((-1.9, .8, 0), (1.0, .5, 1.9), Mat("lino", t=(.8, .45, .35)), pas=9)
        M.boite((1.7, 1.0, -.6), (1.2, .06, .7), "planches", pas=9)
        if allume:
            M.boite((1.6, 1.16, -.65), (.5, .26, .3), Mat("bois_peint", t=(.6, .3, .2)), pas=9)
            M.tube([(1.8, 1.28, -.7), (2.1, 2.2, -.8)], .01, FER, 4, pas=9, collision=False)
    if allume:
        M.feu((0, 1.9, 0), (1.0, .66, .34), 9, 1.4)
        for i in range(12):                                # guirlande
            t = i / 11
            x, y, z = -2.4 + 6.4 * t, 2.7 - .9 * math.sin(math.pi * t) + .8 * t, 1.2 + 2.4 * t
            M.repere("ampoules", x, y, z, c=[(1, .6, .3), (1, .85, .5), (.9, .4, .35)][i % 3])
        M.tube([(-2.4 + 6.4 * t, 2.76 - .9 * math.sin(math.pi * t) + .8 * t, 1.2 + 2.4 * t) for t in np.linspace(0, 1, 13)], .01, FER, 4, pas=9, collision=False)
        M.tube([(4, 0, 3.6), (4, 3.6, 3.6)], .04, "planches", 6, pas=9)
        for x in (.6, 1.8):
            M.pose(M.modele(F.chaise), (x, 0, 2.4), M.al.uniform(0, 6))


def relais_argos(M):
    """Relais d'Argos : mât blanc et rouge, œil au sommet, caisson technique."""
    M.densite = 5
    b, r = Mat("metal", "rouille", .08, (1.15, 1.15, 1.1)), Mat("metal", "rouille", .08, (.9, .22, .12))
    n = Mat("metal", t=(.14, .15, .16))
    M.boite((0, .4, 0), (4.4, .8, 4.4), Mat("beton", "mousse", .15), pas=2)
    for k in range(5):
        for i in range(3):
            a, a2 = i * 2.0944, (i + 1) * 2.0944
            y0, y1 = .8 + k * 4.4, .8 + (k + 1) * 4.4
            r0, r1 = 1.1 - k * .15, 1.1 - (k + 1) * .15
            m = r if k % 2 else b
            P = lambda q, y, rr: (math.cos(q) * rr, y, math.sin(q) * rr)
            M.tube([P(a, y0, r0), P(a, y1, r1)], .08, m, 7, pas=9)
            M.tube([P(a, y0, r0), P(a2, y1, r1)], .04, m, 5, pas=9, collision=False)
            M.tube([P(a, y1, r1), P(a2, y1, r1)], .04, m, 5, pas=9, collision=False)
    M.boite((1.6, 1.8, -1.2), (.9, 2.0, 1.5), b, pas=1)
    M.calque((1.6, 1.9, -1.97), (0, 0, -1), 1.3, .65, "argos")
    M.tour((0, 22.8, 0), [(.6, 0), (1.5, .4), (1.6, .9), (.6, 1.3)], n, 18)
    M.repere("oeil", 0, 24.8, 0)
    M.tour((0, 24.1, 0), [(.3, 0), (.3, .25)], b, 10)


def ponton(M, L=24.0):
    al = M.al
    b = Mat("planches", "mousse", .3)
    for z in np.arange(-L / 2, L / 2, .28):
        if al.random() < .93:
            M.boite((al.normal(0, .02), 1.2, z + .13), (2.6, .06, .24), b, pas=9)
    for z in np.arange(-L / 2 + .5, L / 2, 3.8):
        for s in (-1, 1):
            M.tube([(s * 1.15, -5, z), (s * 1.15, 2.0, z)], .14, Mat("planches", "mousse", .5, (.6, .5, .4)), 8, pas=3)
    for s in (-1, 1):
        M.poutre((s * 1.0, 1.08, -L / 2), (s * 1.0, 1.08, L / 2), .12, .2, b, pas=4)


def guerite(M):
    """La barrière : guérite, herse, barbelés et panneaux d'Argos. La route passe en x = 0, vers -x la baie."""
    M.densite = 6
    al = M.al
    b = Mat("metal", "rouille", .15, (1.1, 1.1, 1.06))
    for (a, d, t) in (((-1.6, 8.6), (1.6, 8.6), [box(.5, 1, 2.7, 2.1)]), ((1.6, 6.0), (-1.6, 6.0), [box(.5, 1, 2.7, 2.1)]), ((1.6, 8.6), (1.6, 6.0), [box(.8, -.1, 1.8, 2.2)]), ((-1.6, 6.0), (-1.6, 8.6), [box(.4, 1, 2.2, 2.1)])):
        M.mur(a, d, 0, 2.7, .12, t, avant=b, arriere="faux_plafond")
    M.dalle(box(-2.1, 5.5, 2.1, 9.1), 2.85, .15, Mat("zinc"), "faux_plafond", b)
    M.boite((0, 1.0, 4.9), (.35, 2.0, .35), Mat("metal", t=(.95, .75, .2)), pas=9)
    for i in range(10):
        M.boite((0, 1.15, 4.2 - i * 1.0), (.10, .14, 1.0), Mat("metal", "rouille", .1, (.95, .2, .12) if i % 2 else (1.15, 1.15, 1.1)), pas=9)
    gr = dict(teinte=(1.1, 1.1, 1.1), collision=1)
    for z0, z1 in ((9.5, 46), (-12, -46)):
        for x0 in (0,):
            n = int(abs(z1 - z0) / 4)
            for i in range(n):
                a, c = z0 + (z1 - z0) * i / n, z0 + (z1 - z0) * (i + 1) / n
                M.carte((0, 0, a), (0, 0, c), (0, 3.0, c), (0, 3.0, a), "grillage", rep=(2, 2), **gr)
                M.tube([(0, 0, a), (0, 3.0, a), (.5, 3.5, a)], .05, FER, 6, pas=9)
            for y, x in ((3.15, .15), (3.3, .3), (3.45, .45)):
                M.tube([(x, y, z0), (x, y, z1)], .012, FER, 4, pas=20, collision=False)
    M.calque((1.75, 1.9, 7.2), (1, 0, 0), 1.0, .5, "argos") if False else None
    M.boite((.12, 2.0, -16), (.06, 1.7, 3.4), b, pas=2)
    M.calque((.16, 2.0, -16), (1, 0, 0), 3.2, 1.6, "argos")
    M.calque((-.0, 1.6, 13.5), (1, 0, 0), 1.2, 1.2, "evacuation", dec=.03)
    for i in range(6):
        for k in range(2):
            M.boite((3 + i * .1, .45, -4 + i * 1.3 + k * .1), (.7, .9, 1.2), Mat("beton", "mousse", .2), rot_y(al.normal(0, .15)), 9)
    M.feu((0, 2.5, 7.3), (.8, .92, 1.0), 10, 1.4)
    M.feu((0, 5.5, 5.0), (1, .3, .2), 16, .8)


def camionnette(M):
    """Le fourgon du joueur : portes ouvertes, écrans allumés, tapis de décollage."""
    M.densite = 7
    c = Mat("metal", "rouille", .14, (.40, .56, .52))
    cr = Mat("metal", "rouille", .1, (1.1, 1.06, .94))
    L, l = 5.0, 1.9
    for s in (-1, 1):
        a, b = ((-l / 2, -L / 2), (-l / 2, L / 2)) if s < 0 else ((l / 2, L / 2), (l / 2, -L / 2))
        t = [box(.5, 1.0, 1.35, 1.65), box(1.7, .1, 3.0, 1.75)] if s < 0 else [box(L - 1.35, 1.0, L - .5, 1.65)]
        M.mur(a, b, .45, 2.35, .06, t, avant=c, arriere=Mat("planches"), chant=c)
        M.boite((s * (l / 2 + .02), 1.95, 0), (.04, .5, L - .1), cr, pas=2, collision=False)
        for z in (-1.6, 1.5):
            M.tube([(s * (l / 2 - .2), .36, z), (s * (l / 2 + .02), .36, z)], .36, PNEU, 14, bouts=True, pas=9)
            M.tube([(s * (l / 2 - .2), .36, z), (s * (l / 2 + .04), .36, z)], .2, cr, 12, bouts=True, pas=9, collision=False)
    M.mur((l / 2, -L / 2), (-l / 2, -L / 2), .45, 2.35, .06, [box(.2, 1.0, l - .2, 1.7)], avant=c, chant=c)
    M.dalle(box(-l / 2, -L / 2, l / 2, L / 2), .5, .08, Mat("planches"), FER, FER)
    M.dalle(box(-l / 2 - .02, -L / 2, l / 2 + .02, L / 2), 2.4, .08, cr, "planches", cr)
    for s in (-1, 1):
        M.boite((s * .5, .75, -L / 2 - .05), (.26, .26, .08), Mat("carrelage"), pas=9)
        M.boite((s * (l / 2 + .45), 1.4, L / 2 + .1), (.9, 1.85, .05), c, rot_y(s * -.5), 1)
    M.boite((0, .55, -L / 2 - .08), (1.9, .14, .1), cr, pas=9)
    with M.dedans():
        M.boite((.45, 1.1, .6), (.7, .06, 2.2), "planches", pas=9)
        for z in (0, .7, 1.4):
            M.boite((.72, 1.45, z), (.06, .42, .6), Mat("metal", t=(.1, .1, .11)), pas=9)
            M.repere("ecrans", .68, 1.45, z)
        M.pose(M.modele(F.chaise), (-.2, .5, .9), math.pi / 2)
    M.feu((0, 1.9, .8), (.5, .8, 1.0), 6, 1.6)
    M.tube([(.7, 2.4, -.5), (.7, 5.2, -.5)], .03, FER, 6, pas=9)
    for i in range(4):
        M.poutre((.2, 5.1 - i * .22, -.5), (1.2, 5.1 - i * .22, -.5), .02, .02, FER, pas=9, collision=False)
    M.boite((-3.6, .06, 1.0), (1.6, .06, 1.6), Mat("lino", t=(.95, .5, .2)), pas=9)
