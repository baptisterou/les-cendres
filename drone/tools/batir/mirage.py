"""Carte 3 : Le Mirage, centre commercial fermé dont les néons ne s'éteignent plus, une nuit de pluie.

Trois étages autour d'un atrium de 88 m, cinéma, arcade, deux niveaux de parking, un puits de 23 m vers la station
de métro inondée, 260 m de tunnel, un puits d'aération et une tour en chantier avec sa grue."""
import math
import numpy as np
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
import meubles as F
from kit import Mat, Monde, breche, creneaux, rect, rot
from centrale import salle

X, Z, E, TOIT = 60, 28, 6.0, 18.0
AX, AZ = 44, 8                    # atrium
P1, P2 = -4.5, -9.0               # parkings
SOL, QUAI, PLAF = -23.0, -22.0, -15.0
R = 5.5                           # grand puits
ROSE, CYAN, AMBRE, VIOLET, VERT, ROUGE = (4.2, .5, 2.4), (.3, 2.8, 3.6), (4.0, 1.9, .5), (1.8, .6, 4.2), (.6, 3.6, 1.5), (4.0, .4, .3)
ACIER = Mat("metal", "rouille", .35, (.55, .58, .62))
BLANC = Mat("peinture", "platre", .28, (.90, .90, .94))
SOLM = Mat("terrazzo", "gravats", .28, (.92, .90, .94))
BET = Mat("beton", "mousse", .10)


def neon(M, a, b, coul, r=.035, portee=11, force=1.0):
    """Tube de néon allumé entre deux points, avec sa lumière."""
    a, b = np.asarray(a, float), np.asarray(b, float)
    M.repere("neons", *a, b=[round(float(x), 3) for x in b], c=list(coul), r=r)
    L = np.linalg.norm(b - a)
    for i in range(max(1, int(L / 4))):
        n = max(1, int(L / 4))
        M.lampe(a + (b - a) * (i + .5) / n, tuple(c * 2.0 * force for c in coul), .12, portee)


def enseigne(M, c, n, l, h, case, coul, nom="neons", force=1.0):
    n = np.asarray(n, float)
    x = np.cross((0, 1, 0), n)
    c = np.asarray(c, float)
    M.boite(c - n * .12, (np.abs(x) * (l + .3) + np.abs(n) * .16 + (0, h + .3, 0)), Mat("metal", "rouille", .3, (.10, .10, .13)), pas=2)
    M.calque(c - n * .03, n, l, h, nom, case=case, lum=1.0, pas=9)
    M.lampe(c + n * .9, tuple(k * 2 * force for k in coul), .3, 22)


def batir():
    M = Monde(37)
    M.densite = 3.6
    mods = {n: M.modele(f) for n, f in dict(tonneau=F.tonneau, caisse=F.caisse, palette=F.palette, chaise=F.chaise, bureau=F.bureau, etagere=F.etagere, chariot=F.chariot,
            casiers=F.casiers, neon=F.neon_plafond, pompe=F.pompe, cuve=F.cuve, banc=F.banc_eglise, armoire=F.armoire).items()}
    mods["tas"] = [M.modele(F.tas, 1.5, .5, 30) for _ in range(3)]
    mods["voiture"] = [M.modele(voiture, c) for c in ((.55, .16, .14), (.20, .32, .46), (.72, .72, .70), (.18, .20, .20), (.55, .48, .25))]
    mods["mannequin"] = [M.modele(mannequin, k) for k in range(3)]
    mods["borne"] = [M.modele(borne, c) for c in ((.55, .15, .45), (.15, .4, .6), (.6, .4, .1))]
    mods["arbre"] = [M.modele(F.bouleau, h) for h in (5, 7)]
    galeries(M, mods)
    boutiques(M, mods)
    cinema(M, mods)
    parkings(M, mods)
    station(M, mods)
    tunnels(M, mods)
    tour(M, mods)
    rue(M, mods)
    pas = 2.0
    amb = dict(nom="mirage", titre="Le Mirage", soleil=[-.42, .60, .52], couleur_soleil=[.20, .28, .50], disque_soleil=[2.0, 2.2, 2.6], zenith=[.016, .026, .060], horizon=[.105, .065, .125],
               sol=[.02, .02, .03], lueur=[.12, .08, .20], douceur=.03, vol_min=[-142, -26, -60], vol_max=[-142 + pas * 142, -26 + pas * 46, -60 + pas * 70], vol_pas=pas,
               vis_pas=10, vis_rayons=24000, bloc=[20, 6, 20], coeur=[[-142, -60], [142, 80]], brume=[.011, 2.2], gain_ciel=2.6, gain_rebond=2.4,
               limite=[[-150, -25, -75], [152, 90, 95]], etoiles=.35, clarte=1.45, mouille=1.0, pluie=1.0, nuages=[.62, .9, .35, 0.0], contraste=1.04, saturation=1.16)
    return M, amb


def voiture(m, c):
    a = Mat("metal", "rouille", .4, c)
    n = Mat("asphalte", t=(.3, .3, .3))
    v = Mat("metal", t=(.10, .13, .16))
    m.boite((0, .62, 0), (1.72, .55, 4.2), a, pas=1.4)
    m.quad((-.82, .9, 1.25), (.82, .9, 1.25), (.68, 1.42, .55), (-.68, 1.42, .55), v, 9)
    m.quad((.82, .9, -1.85), (-.82, .9, -1.85), (-.68, 1.42, -1.25), (.68, 1.42, -1.25), v, 9)
    m.quad((-.68, 1.42, .55), (.68, 1.42, .55), (.68, 1.42, -1.25), (-.68, 1.42, -1.25), a, 9)
    for s in (-1, 1):
        q = [(s * .82, .9, 1.25), (s * .82, .9, -1.85), (s * .68, 1.42, -1.25), (s * .68, 1.42, .55)]
        m.quad(*(q if s > 0 else (q[1], q[0], q[3], q[2])), v, 9)
        for z in (-1.35, 1.35):
            m.tube([(s * .68, .32, z), (s * .9, .32, z)], .32, n, 12, bouts=True, pas=9)


def mannequin(m, k):
    p = Mat("peinture", t=(.95, .90, .86))
    m.tour((0, 0, 0), [(.22, 0), (.22, .03), (.02, .05), (.02, .8)], ACIER, 10)
    m.tour((0, .8, 0), [(.11, 0), (.17, .1), (.12, .32), (.19, .6), (.07, .68), (.055, .75), (.10, .83), (.10, .95), (.02, 1.03)], p, 12)
    if k:
        m.tube([(.2, 1.36, 0), (.32, 1.1, .05 * k), (.24, .86, .2 * k)], .04, p, 6, pas=9, collision=False)


def borne(m, c):
    a = Mat("metal", "rouille", .2, c)
    m.boite((0, .95, 0), (.74, 1.9, .5), a, pas=1)
    m.boite((0, .9, .38), (.74, .12, .4), a, pas=9)
    m.calque((0, 1.3, .26), (0, .15, 1), .56, .44, "affiches", case=(0, 0, .5, 1), lum=.9, pas=9)
    m.lampe((0, 1.35, .75), (.35, .55, .8), .1, 5)


def garde(M, a, b, y):
    """Garde-corps de verre et d'inox."""
    a, b = np.array([a[0], y, a[1]], float), np.array([b[0], y, b[1]], float)
    L = np.linalg.norm(b - a)
    n = max(1, int(L / 2.2))
    M.tube([a + (0, 1.1, 0), b + (0, 1.1, 0)], .035, ACIER, 6, pas=6)
    for i in range(n + 1):
        p = a + (b - a) * i / n
        M.poutre(p, p + (0, 1.1, 0), .05, .05, ACIER, (1, 0, 0), 9)
        if i < n and M.al.random() < .7:
            q = a + (b - a) * (i + 1) / n
            M.carte(p + (0, .1, 0), q + (0, .1, 0), q + (0, 1.0, 0), p + (0, 1.0, 0), ("vitre_sale", "vitre_cassee", "vitre_cassee2")[M.al.integers(3)], "G")


def galeries(M, mods):
    al = M.al
    puits = Point(0, 0).buffer(R, 10)
    vide = box(-AX, -AZ, AX, AZ)
    ponts = {1: [box(-22, -AZ, -18, AZ), box(18, -AZ, 22, AZ)], 2: [box(-32, -AZ, -28, AZ), box(6, -AZ, 10, AZ), box(28, -AZ, 32, AZ)]}
    etage = box(-X, -Z, X, Z)
    rampe = box(-59, 8, -49, 20)
    M.dalle(etage.difference(unary_union([puits, rampe])), 0, .4, SOLM, None, "beton")
    c = list(puits.exterior.coords)
    for a, b in zip(c[:-1], c[1:]):
        if al.random() < .85:
            garde(M, a, b, 0)
    for k in (1, 2):
        t = vide.difference(unary_union(ponts[k]))
        br = [creneaux(breche(x, z, 2.0, 1.7, al, 18, .22), al, .5, .12) for x, z in (((-36, 11.4), (50, -12)) if k == 1 else ((36, -11.6), (-52, 11), (12, 20)))]
        M.dalle(etage.difference(unary_union([t] + br)), k * E, .5, SOLM, Mat("faux_plafond", "platre", .22, (.95, .95, 1)), "beton")
        for g in (t.geoms if hasattr(t, "geoms") else [t]):
            c = list(g.exterior.coords)
            for a, b in zip(c[:-1], c[1:]):
                garde(M, a, b, k * E)
        for z in (-AZ, AZ):      # bandeau lumineux le long du vide
            for x in range(-40, 41, 16):
                if al.random() < .8:
                    neon(M, (x - 6, k * E - .28, z * 1.0 - math.copysign(.06, z)), (x + 6, k * E - .28, z - math.copysign(.06, z)), (ROSE, CYAN)[k - 1], force=.8)
    # toit et verrière
    M.dalle(etage.difference(vide), TOIT, .5, Mat("beton_sol", "gravats", .5), Mat("faux_plafond", "platre", .3), "beton", dens=2)
    fe = Mat("metal", "rouille", .3, (.78, .80, .84))
    arc = lambda t: (AZ * -math.cos(math.pi * t), TOIT + 4.2 * math.sin(math.pi * t))
    ts = np.linspace(0, 1, 9)
    for x in range(-44, 45, 4):
        if not -8 < x < 8 or x in (-4,):
            M.tube([(x, arc(t)[1], arc(t)[0]) for t in ts], .07, fe, 6, pas=9)
    for t in ts:
        z, y = arc(t)
        M.tube([(-44, y, z), (-7, y, z)], .05, fe, 5, pas=9)
        M.tube([(8, y, z), (44, y, z)], .05, fe, 5, pas=9)
    for x in range(-44, 44, 4):
        for a, b in zip(ts[:-1], ts[1:]):
            if al.random() < .62 and not -9 < x < 8:
                (z0, y0), (z1, y1) = arc(a), arc(b)
                M.carte((x, y0, z0), (x + 4, y0, z0), (x + 4, y1, z1), (x, y1, z1), ("vitre_sale", "vitre_cassee", "vitre_cassee2")[al.integers(3)], "G")
    # piliers
    for x in range(-52, 53, 13):
        for z in (-12.6, 12.6):
            if x == 0:
                continue
            M.tube([(x, 0, z), (x, TOIT - .5, z)], .42, Mat("beton", "peinture", .4, (.9, .9, .95)), 16, pas=2)
    # façades
    ext = Mat("beton", "mousse", .14, (.72, .70, .78))
    s = [(0, -.1, 14, 7.4), (-34, 1.0, 14, 3.4), (34, 1.0, 14, 3.4)] + [(x, y, 8, 3) for x in (-40, -24, 24, 40) for y in (7.4, 13.4)]
    n = [(0, -.1, 8, 5), (-40, 7.4, 6, 3), (40, 13.4, 6, 3)]
    salle(M, -X, X, -Z, Z, 0, TOIT + 1.2, ext, BLANC, .4, n, s, [(-20, -.1, 7, 4.5), (0, 7, 8, 3.6), (0, 13, 8, 3.6)], [(0, -.1, 9, 4.6), (0, E, 7, 4.2), (0, 13.2, 6, 3)])
    # escaliers mécaniques
    def escalator(p, q):
        p, q = np.asarray(p, float), np.asarray(q, float)
        M.poutre(p, q, 1.3, .5, ACIER, pas=1.5)
        for s in (-1, 1):
            M.poutre(p + (0, .75, s * .75), q + (0, .75, s * .75), .1, .95, Mat("metal", t=(.16, .17, .2)), pas=2)
        N = int(np.linalg.norm(q - p) / .42)
        for i in range(N):
            M.boite(p + (q - p) * (i + .5) / N + (0, .3, 0), (.36, .2, 1.1), Mat("larmee"), pas=9, collision=False)
        neon(M, p + (0, 1.3, .75), q + (0, 1.3, .75), VIOLET, force=.7)
    for z in (-3.5, 3.5):
        escalator((-28, .1, z), (-40, 5.7, z))
        escalator((28, .1, z), (40, 5.7, z))
    escalator((-16, 6.1, -5.5), (-27.6, 11.7, -5.5))
    escalator((16, 6.1, 5.5), (27.6, 11.7, 5.5))
    # grand signe suspendu, palmiers morts, bancs, kiosques
    enseigne(M, (-8.6, 9.5, 0), (1, 0, 0), 9, 4.5, (0, 0, .5, .5), ROSE)
    enseigne(M, (8.6, 9.5, 0), (-1, 0, 0), 9, 4.5, (0, 0, .5, .5), CYAN)
    for x in (-8.7, 8.7):
        for z in (-3, 3):
            M.tube([(x, 12, z), (x, 21, z)], .025, ACIER, 4, pas=9, collision=False)
    for x in (-13, 13):
        for z in (-5, 5):
            M.tour((x, 0, z), [(1.4, 0), (1.5, .7), (1.2, .7), (1.1, .5), (0, .5)], Mat("terrazzo", "mousse", .3), 18)
            M.pose(mods["arbre"][al.integers(2)], (x, .4, z), al.uniform(0, 6), .8)
            neon(M, (x - .9, .12, z + 1.3), (x + .9, .12, z + 1.3), CYAN, force=.4)
    for _ in range(34):
        x, z, k = al.uniform(-56, 56), al.choice((-1, 1)) * al.uniform(8.8, 11.6), al.integers(3)
        if rampe.buffer(1).contains(Point(x, z)) or (k and any(b.buffer(2).contains(Point(x, z)) for b in ())):
            continue
        M.pose([mods["chariot"], mods["caisse"], mods["banc"], mods["tas"][0], mods["chaise"], mods["tas"][1]][al.integers(6)], (x, k * E, z), al.uniform(0, 6), .85)
    M.calque((0, 14.4, -Z + .22), (0, 0, 1), 9, 4, "tag_iris")
    M.calque((X - .22, 15.6, -14), (-1, 0, 0), 9, 4.4, "tag_echo")
    enseigne(M, (0, 10.2, Z + .5), (0, 0, 1), 16, 4.4, (0, 0, .5, .5), ROSE, force=2.2)
    for x in (-1, 1):
        neon(M, (x * 7.2, 0, Z + .3), (x * 7.2, 7.3, Z + .3), CYAN)
    neon(M, (-7.2, 7.4, Z + .3), (7.2, 7.4, Z + .3), CYAN)


def boutiques(M, mods):
    al = M.al
    cols = [ROSE, CYAN, AMBRE, VIOLET, VERT, ROUGE]
    murs = [(.92, .62, .74), (.60, .82, .86), (.94, .80, .55), (.72, .66, .90), (.68, .86, .72), (.92, .92, .92)]
    for k in range(3):
        y = k * E
        h = E - .5 if k < 2 else TOIT - .5 - y
        for s in (-1, 1):
            bords = list(range(-60, 61, 12))
            for i, x0 in enumerate(bords[:-1]):
                x1 = x0 + 12
                xm = (x0 + x1) / 2
                if s > 0 and k == 0 and (abs(xm) < 8 or x0 == -60):
                    continue
                if s < 0 and k == 0 and abs(xm) < 8:
                    continue
                c = al.integers(6)
                t = Mat("peinture", "platre", .3, murs[al.integers(6)])
                # cloison à droite de la boutique, souvent crevée
                trous = [creneaux(breche(al.uniform(4, 9), 2.4, 1.7, 1.5, al, 16, .2), al, .5, .1)] if al.random() < .55 else []
                if x1 < 60:
                    a, b = (x1, s * 13.8), (x1, s * 27.8)
                    M.mur(a, b, y, y + h, .2, trous, t, t)
                # devanture : porte ouverte et grandes vitres, dont certaines encore entières
                zf = s * 13.8
                ouv = [rect(.5, .5, 4.3, 3.0), rect(5.1, 0, 2.0, 3.2), rect(7.4, .5, 4.1, 3.0)]
                a, b = ((x0, zf), (x1, zf)) if s < 0 else ((x1, zf), (x0, zf))
                M.mur(a, b, y, y + h, .2, ouv, Mat("metal", "rouille", .15, (.20, .20, .25)), t)
                for d, l in ((.5, 4.3), (7.4, 4.1)):
                    xx = x0 + d + l / 2 if s < 0 else x1 - d - l / 2
                    r = al.random()
                    if r < .45:
                        M.vitres.append([xx, y + 2.0, zf, l - .06, 2.94, 0.0])
                    elif r < .75:
                        M.carte((xx - l / 2, y + .5, zf), (xx + l / 2, y + .5, zf), (xx + l / 2, y + 3.5, zf), (xx - l / 2, y + 3.5, zf), "vitre_cassee", "G")
                # néon de l'enseigne
                if al.random() < .72:
                    neon(M, (xm - 4, y + 4.3, zf - s * .16), (xm + 4, y + 4.3, zf - s * .16), cols[c], .045, 13, 1.1)
                    neon(M, (xm - 3.2, y + 4.05, zf - s * .16), (xm + 3.2, y + 4.05, zf - s * .16), cols[(c + 1) % 6], .02, 6, .3)
                if al.random() < .35:
                    neon(M, (xm - 2.5, y + h - .15, s * 20), (xm + 2.5, y + h - .15, s * 20), (2.2, 2.4, 2.8), .03, 14)
                else:
                    M.pose(mods["neon"], (xm, y + h, s * 20), 0)
                for _ in range(al.integers(4, 8)):
                    x, z = al.uniform(x0 + 1.2, x1 - 1.2), s * al.uniform(16, 27)
                    M.pose([mods["etagere"], mods["mannequin"][0], mods["mannequin"][1], mods["mannequin"][2], mods["caisse"], mods["tas"][1], mods["bureau"]][al.integers(7)], (x, y, z), al.uniform(0, 6))
                if al.random() < .5:
                    M.calque((xm + al.uniform(-2, 2), y + 2.6, s * 27.78), (0, 0, -s), 4.4, 2.4, ["tag_temps", "tag_nox", "tag_crew", "tag_coeur", "affiches", "tag_lumiere", "tag_silence", "oeil"][al.integers(8)])


def cinema(M, mods):
    al = M.al
    x0, x1, z0, z1 = -100, -X - .2, -18, 18
    noir = Mat("peinture", "platre", .2, (.30, .14, .18))
    ext = Mat("beton", "mousse", .2, (.7, .68, .74))
    salle(M, x0, x1, z0, z1, 0, 21, ext, noir, .4, [(-80, 11, 5, 4)], [(-80, -.1, 6, 4)], (), [(0, 13.5, 6, 4)], sans="E")
    M.dalle(box(x0, z0, x1, z1), 0, .3, Mat("lino", "gravats", .3, (.30, .22, .40)), None, None)
    M.dalle(box(x0, z0, x1, z1).difference(creneaux(breche(-72, -11, 2.6, 2.2, al, 18, .2), al, .5, .12)), E - .1, .3, Mat("lino", "gravats", .3, (.46, .16, .20)), Mat("faux_plafond", t=(.35, .3, .45)), "beton")
    M.dalle(box(x0, z0, x1, z1).difference(creneaux(breche(-84, 8, 3.2, 2.8, al, 20, .2), al, .6, .15)), 21, .4, Mat("beton_sol", "gravats", .4), Mat("peinture", "platre", .4, (.25, .2, .26)), "beton", dens=2)
    for i in range(14):           # gradins
        x = -69 - i * 2.1
        y = E - .1 + (i + 1) * .42
        if i < 13:
            M.boite((x - 1.05, (E + y) / 2 - .05, 0), (2.1, y - E + .1, 30), Mat("lino", "gravats", .25, (.40, .14, .18)), pas=2.6, faces="XYzZ")
            for z in np.arange(-13.6, 13.7, .72):
                if abs(z) < 1.2 or al.random() < .16:
                    continue
                r = Mat("lino", t=(.62, .10, .14))
                M.boite((x - 1.0, y + .42, z), (.5, .1, .6), r, pas=9, faces="xXYzZ", collision=False)
                M.boite((x - 1.3, y + .72, z), (.1, .72, .6), r, pas=9, faces="xXYzZ", collision=False)
    # écran, déchiré, encore éclairé
    M.quad((-60.9, 11.2, -12.5), (-60.9, 11.2, 12.5), (-60.9, 19.8, 12.5), (-60.9, 19.8, -12.5), Mat("peinture", t=(1, 1, 1)), 2, inverse=False)
    M.calque((-60.95, 15.5, 0), (-1, 0, 0), 22, 8.2, "baleine", lum=.55, teinte=(.75, .9, 1.0), pas=4)
    for z in (-7, 0, 7):
        M.lampe((-63.5, 15.5, z), (3.0, 4.4, 6.0), .8, 36)
    for s in (-1, 1):
        for i in range(5):
            M.carte((-61.0, 10.5, s * (12.7 + i * .9)), (-61.0, 10.5, s * (13.6 + i * .9)), (-61.0, 20.5, s * (13.6 + i * .9)), (-61.0, 20.5, s * (12.7 + i * .9)), "rideau", teinte=(.7, .12, .16), vent=.05, vent_haut=False, pas=3)
        for x in range(-96, -66, 6):
            neon(M, (x, 9 + (-66 - x) * .16, s * 17.7), (x, 11 + (-66 - x) * .16, s * 17.7), AMBRE, .03, 9, .6)
    enseigne(M, (-X + .5, 11.0, 0), (1, 0, 0), 7, 1.8, (.5, 0, .5, .5), AMBRE, force=1.4)
    # arcade au rez-de-chaussée
    enseigne(M, (-X + .5, 5.0, 0), (1, 0, 0), 5, 1.0, (0, .5, .5, .5), VIOLET, force=1.2)
    for r in range(4):
        for i in range(10):
            if al.random() < .85:
                M.pose(mods["borne"][al.integers(3)], (-95 + i * 3.2, 0, -12 + r * 7.4), math.pi if r % 2 else 0)
    for x in range(-96, -64, 8):
        neon(M, (x, 5.4, -16), (x, 5.4, 16), (VIOLET, CYAN, ROSE)[(x // 8) % 3], .04, 12, .8)
    for z in (-9, 9):
        for x in (-92, -80, -68):
            M.tube([(x, 0, z), (x, 5.6, z)], .3, Mat("beton", "peinture", .4), 12)
    M.calque((-99.75, 3, 8), (1, 0, 0), 7, 3.2, "tag_haut")


def parkings(M, mods):
    al = M.al
    puits = Point(0, 0).buffer(R, 10)
    T = Mat("beton", "peinture", .25, (.95, .95, .95))
    emp = box(-X, -Z, X, Z)
    montee, desc = box(-59, 8, -49, 20), box(49, -16, 59, 2)
    M.dalle(emp.difference(unary_union([puits, montee])), -.4, .1, None, T, None)
    M.dalle(emp.difference(unary_union([puits, desc, creneaux(breche(-30, -20, 2.6, 2.2, al, 18, .2), al, .5, .12)])), P1, .4, Mat("asphalte", "beton_sol", .3), T, "beton")
    M.dalle(emp.difference(puits), P2, .4, Mat("asphalte", "beton_sol", .35), None, "beton")
    salle(M, -X, X, -Z, Z, P2, -.4, T, Mat("parpaing", "peinture", .3), .3)
    for x in range(-54, 55, 12):
        for z in (-23.5, -12.5, 12.5, 23.5):
            M.boite((x, (P2 - .4) / 2, z), (.7, -P2 - .4, .7), T, pas=1.5, faces="xXzZ")
            for y in (P1, P2):
                M.boite((x, y + .5, z), (.74, .9, .74), Mat("peinture", "beton", .3, ((.95, .72, .12) if y == P1 else (.2, .7, .8))), pas=9, faces="xXzZ", collision=False)
    M.poutre((-54, P1 - .2, 20.3), (-54, -.2, 8), 7, .3, Mat("asphalte"), pas=2) if False else None
    M.quad((-58.5, P1, 20), (-49.5, P1, 20), (-49.5, .0, 8.2), (-58.5, .0, 8.2), Mat("asphalte", "beton_sol", .3), 2) if False else None
    for y in (P1, P2):
        for x in range(-50, 51, 20):
            for z in (-18, 18):
                k = al.random()
                if k < .5:
                    neon(M, (x - 1.3, y + 3.85, z), (x + 1.3, y + 3.85, z), (2.0, 2.5, 3.0) if y == P1 else (2.8, .5, .4), .03, 16)
                M.boite((x, y + 3.95, z), (2.8, .1, .25), ACIER, pas=9, collision=False)
        for _ in range(17):
            x, z = al.integers(-17, 18) * 3.0, al.choice((-25.4, -10, 10, 25.4))
            if (abs(x) < 9 and abs(z) < 12) or montee.buffer(2.5).contains(Point(x, z)) or desc.buffer(2.5).contains(Point(x, z)):
                continue
            M.pose(mods["voiture"][al.integers(5)], (x + 1.5, y, z), 0 if al.random() < .5 else math.pi)
        M.tube([(-59, y + 3.5, -15), (59, y + 3.5, -15)], .13, Mat("metal", "rouille", .2, (.75, .2, .15)), 8, pas=6)
        M.tube([(-59, y + 3.6, 8.5), (-9, y + 3.6, 8.5)], .3, ACIER, 10, pas=5)
    # puits entre le parking et la station
    M.tour((0, PLAF, 0), [(R + .02, 0), (R + .02, P2 - .4 - PLAF)], Mat("carrelage", "beton", .35, (.70, .86, .90)), 40, dedans=True)
    for y in (P1, P2):
        c = list(puits.exterior.coords)
        for i, (a, b) in enumerate(zip(c[:-1], c[1:])):
            if al.random() < .75:
                F.garde_corps(M, (a[0], y, a[1]), (b[0], y, b[1]), 1.0, F.acier((.8, .65, .2), .3), 9)
    for i in range(6):            # anneaux lumineux du puits
        y = -10.2 + -i * .9
        an = np.linspace(0, 2 * math.pi, 17)
        if i % 2 == 0:
            for a, b in zip(an[:-1], an[1:]):
                M.repere("neons", math.cos(a) * 5.4, y, math.sin(a) * 5.4, b=[math.cos(b) * 5.4, y, math.sin(b) * 5.4], c=list((CYAN, ROSE, VIOLET)[i // 2]), r=.05)
            for a in an[:-1:4]:
                M.lampe((math.cos(a) * 5.1, y, math.sin(a) * 5.1), tuple(1.1 * q for q in (CYAN, ROSE, VIOLET)[i // 2]), .1, 14)
    M.calque((X - .2, P2 + 2.4, 14), (-1, 0, 0), 8, 3.4, "tag_nox")
    M.calque((-20, P2 + 2.4, -Z + .2), (0, 0, 1), 7, 3.4, "tag_descends")
    M.calque((-X + .2, P1 + 2.6, 0), (1, 0, 0), 4, 1, "panneaux", case=(0, .5, 1 / 3, .25))


def station(M, mods):
    al = M.al
    x0, x1, z0, z1 = -50, 50, -8, 8
    fa = Mat("carrelage", "beton", .28, (.92, .95, .92))
    puits = Point(0, 0).buffer(R, 10)
    M.dalle(box(x0, z0, x1, z1), SOL, .3, Mat("gravats", "asphalte", .4), None, None)
    M.dalle(box(x0, -3, x1, 3), QUAI, 1.0, Mat("terrazzo", "gravats", .3, (.9, .9, .94)), None, Mat("carrelage", "beton", .4))
    M.dalle(box(x0, z0, x1, z1).difference(puits), PLAF + .4, .4, None, Mat("carrelage", "platre", .4, (.90, .92, .94)), None)
    M.mur((x1, z0), (x0, z0), SOL, PLAF, .4, (), BET, fa)
    M.mur((x0, z1), (x1, z1), SOL, PLAF, .4, (), BET, fa)
    bouche = Polygon([(8 + 4.95 * math.cos(a), 2.5 + 4.95 * math.sin(a)) for a in np.linspace(0, 2 * math.pi, 40)]).intersection(box(0, 0, 16, 9))
    M.mur((x1, z1), (x1, z0), SOL, PLAF, .4, [bouche], BET, fa)
    M.mur((x0, z0), (x0, z1), SOL, PLAF, .4, [bouche], BET, fa)
    for x in range(-44, 45, 8):
        for s in (-1, 1):
            if abs(x) > 7:
                M.tube([(x, QUAI, s * 2.2), (x, PLAF, s * 2.2)], .28, Mat("metal", "rouille", .3, (.15, .42, .40)), 14, pas=1.8)
        if abs(x) > 7 and al.random() < .8:
            neon(M, (x + 1, PLAF - .25, 0), (x + 5, PLAF - .25, 0), (2.4, 3.8, 3.4), .035, 17)
    for x in (-30, 26):
        for s in (-1, 1):
            M.calque((x, -18.4, s * 7.78), (0, 0, -s), 5, 1.25, "panneaux", case=(2 / 3, .25, 1 / 3, .25), lum=.6)
    for x in range(-42, 43, 12):
        M.calque((x, -18.6, -7.78), (0, 0, 1), 4, 2.2, "affiches", lum=.15)
    M.calque((8, -18.4, -7.78), (0, 0, 1), 8, 3.6, "tag_silence")
    for s in (-1, 1):
        for z in (4.6 - .72, 4.6 + .72):
            M.poutre((x0, SOL + .1, s * z), (x1, SOL + .1, s * z), .08, .16, Mat("rouille", "metal", .5), pas=6)
    M.eaux.append(dict(y=QUAI + .10, x0=x0 - 82, z0=-7.8, x1=x1 + 82, z1=7.8, teinte=[.03, .07, .09]))
    rame(M, mods, -16, 24, 4.6)
    for x in (-34, 34):
        M.pose(mods["banc"], (x, QUAI, 0), math.pi / 2, .9)
    for _ in range(8):
        M.pose([mods["tas"][0], mods["caisse"], mods["chariot"], mods["tonneau"]][al.integers(4)], (al.choice((-1, 1)) * al.uniform(12, 46), QUAI, al.uniform(-1.5, 1.5)), al.uniform(0, 6), .8)


def rame(M, mods, x0, x1, z):
    """Rame de deux voitures, portes ouvertes : on la traverse de bout en bout."""
    al = M.al
    a, b = Mat("metal", "rouille", .30, (.20, .46, .60)), Mat("metal", "rouille", .2, (.86, .88, .86))
    n = 2
    L = (x1 - x0) / n
    y = QUAI + .05
    for k in range(n):
        c0, c1 = x0 + k * L + .3, x0 + (k + 1) * L - .3
        M.boite(((c0 + c1) / 2, y - .1, z), (c1 - c0, .2, 2.9), Mat("larmee", "gravats", .3), pas=2)
        M.boite(((c0 + c1) / 2, y + 3.0, z), (c1 - c0, .16, 2.9), b, pas=2)
        m = 7
        for s in (-1, 1):
            for i in range(m):
                xa, xb = c0 + (c1 - c0) * i / m, c0 + (c1 - c0) * (i + 1) / m
                xm = (xa + xb) / 2
                if i % 2 and not (s > 0 and al.random() < .5):      # portes
                    continue
                M.boite((xm, y + .55, z + s * 1.42), (xb - xa, 1.1, .08), a, pas=1.5)
                M.boite((xm, y + 2.6, z + s * 1.42), (xb - xa, .7, .08), b, pas=1.5)
                for x in (xa + .06, xb - .06):
                    M.boite((x, y + 1.7, z + s * 1.42), (.12, 1.3, .08), a, pas=9)
                if i % 2 == 0:
                    M.boite((xm, y + .5, z + s * 1.05), (xb - xa - .5, .12, .6), Mat("lino", t=(.75, .32, .14)), pas=9)
        for xb in (c0, c1):
            for s in (-1, 1):
                M.boite((xb, y + 1.5, z + s * 1.1), (.1, 3, .7), a, pas=1.5)
            M.boite((xb, y + 2.7, z), (.1, .6, 1.6), a, pas=9)
        for x in np.arange(c0 + 2, c1 - 1, 3):
            M.tube([(x, y, z - .55), (x, y + 2.9, z - .55)], .022, b, 5, pas=9, collision=False)
        neon(M, (c0 + 1, y + 2.86, z), (c1 - 1, y + 2.86, z), (2.4, 2.6, 2.2) if k else ROSE, .03, 9, .8)
        M.calque(((c0 + c1) / 2 - 3, y + 1.0, z - 1.47), (0, 0, -1), 6, 1.7, ("tag_crew", "tag_temps")[k])


def tunnels(M, mods):
    al = M.al
    T = Mat("beton", "mousse", .3)
    yc, r = -20.5, 5.0
    for s in (-1, 1):
        a, b = s * 50, s * 134
        pas = np.linspace(a, b, 30)
        trou = 130 if s > 0 else None
        # voûte en deux arcs, ouverte au-dessus pour l'aération
        an = np.linspace(-.42, math.pi + .42, 19)
        for i in range(len(pas) - 1):
            xa, xb = pas[i], pas[i + 1]
            for p, q in zip(an[:-1], an[1:]):
                m = (p + q) / 2
                if trou and abs((xa + xb) / 2 - trou) < 3.0 and abs(math.cos(m) * r) < 3.0 and math.sin(m) > 0:
                    continue
                P = lambda x, t: (x, yc + math.sin(t) * r, math.cos(t) * r)
                c = [P(xa, p), P(xb, p), P(xb, q), P(xa, q)]
                M.quad(*((c[1], c[0], c[3], c[2]) if s > 0 else c), T, 3)
        M.dalle(box(min(a, b), -4.9, max(a, b), 4.9), SOL, .2, Mat("gravats", "asphalte", .4), None, None, dens=2.5)
        M.mur((b, s * 5.2), (b, -s * 5.2), SOL - .5, PLAF, .3, (), BET, T)
        for x in np.arange(min(a, b) + 6, max(a, b) - 1, 6):
            if trou and abs(x - trou) < 3.4:
                continue
            M.tube([(x, yc + math.sin(t) * 4.92, math.cos(t) * 4.92) for t in np.linspace(-.3, math.pi + .3, 13)], .14, Mat("metal", "rouille", .6), 6, pas=9)
        for z in (-3.1, -1.7, 1.7, 3.1):
            M.poutre((a, SOL + .1, z), (b, SOL + .1, z), .08, .16, Mat("rouille", "metal", .5), pas=8)
        for q in (-1, 1):
            for k in range(3):
                M.tube([(x, -19.6 + k * .35 + al.normal(0, .03), q * (4.72 + .03 * k)) for x in np.arange(min(a, b), max(a, b), 6)], .05, Mat("metal", t=(.1, .1, .11)), 5, pas=9, collision=False)
        for i, x in enumerate(np.arange(min(a, b) + 8, max(a, b), 14)):
            c = (AMBRE, CYAN, ROUGE)[i % 3] if s > 0 else (CYAN, VIOLET, ROSE)[i % 3]
            q = 1 if i % 2 else -1
            neon(M, (x - 1.2, -18.0, q * 4.35), (x + 1.2, -18.0, q * 4.35), c, .045, 18, 1.5)
        M.pose(mods["tas"][0], (s * 90, SOL, 2.5), 1, 2.0)
        M.pose(mods["tas"][1], (s * 74, SOL, -2.8), 2, 2.2)
    M.calque((-133.8, -19.6, 0), (1, 0, 0), 7, 3.6, "tag_lumiere")
    M.calque((133.8, -19.6, 0), (-1, 0, 0), 5, 2.6, "fleche", r=math.pi / 2)
    # puits d'aération
    x, w = 130, 3.1
    for (a, b) in (((x - w, w), (x - w, -w)), ((x + w, -w), (x + w, w)), ((x - w, -w), (x + w, -w)), ((x + w, w), (x - w, w))):
        M.mur(a, b, -17.2, 2.2, .3, (), T, BET)
    for y in (-13, -8.5, -4):
        for k in range(2):
            M.poutre((x - w, y, k * 1.9 - .95 - 1.6), (x + w, y, k * 1.9 - .95 - 1.6), .18, .22, ACIER, pas=3)
        neon(M, (x + w - .2, y - 1, -1), (x + w - .2, y - 1, 1), (AMBRE, CYAN, ROSE)[int(-y / 4.5) % 3], .04, 14)


def tour(M, mods):
    """Tour en chantier : quatorze plateaux ouverts, une cage d'ascenseur vide, une grue."""
    al = M.al
    x0, x1, z0, z1, h = 75, 101, -39, -13, 4.0
    cage = box(84.8, -29.2, 91.2, -22.8)
    D = Mat("beton_sol", "gravats", .3)
    for k in range(14):
        y = k * h
        p = box(x0, z0, x1, z1).difference(cage if k else Point(-999, 0).buffer(.1))
        if k in (3, 7, 11):
            p = p.difference(creneaux(breche(95 if k != 7 else 80, -18 if k != 11 else -34, 3, 2.6, al, 18, .22), al, .5, .12))
        if k == 13:
            p = p.difference(box(96, -40, 102, -26))
        M.dalle(p, y, .3, D, Mat("beton"), "beton", dens=2)
        if k == 13:
            break
        for x in (75.6, 83.6, 92.4, 100.4):
            for z in (-38.4, -30.4, -21.6, -13.6):
                M.boite((x, y + h / 2 - .1, z), (.6, h - .2, .6), Mat("beton"), pas=2, faces="xXzZ")
        for s in range(4):
            if al.random() < .35:
                a, b = [((x0, z1), (x1, z1)), ((x1, z1), (x1, z0)), ((x1, z0), (x0, z0)), ((x0, z0), (x0, z1))][s]
                L = 26
                M.mur(a, b, y, y + h - .3, .2, [rect(3 + i * 8, .9, 4.4, 2.2) for i in range(3)], Mat("parpaing"), None)
        for x in (84.6, 91.4):
            if al.random() < .6 and k:
                M.mur((x, -29.2), (x, -22.8), y, y + h - .3, .2, [rect(1.6, 0, 3.2, 2.6)], Mat("parpaing", "beton", .2), None)
        for _ in range(3):
            q = (al.choice((al.uniform(77, 83), al.uniform(93, 99))), y, al.uniform(-37, -15))
            M.pose([mods["palette"], mods["caisse"], mods["tonneau"], mods["tas"][0], mods["tas"][2]][al.integers(5)], q, al.uniform(0, 6))
        if k % 2 == 0:
            neon(M, (85.2, y + 2.4, -29.0), (85.2, y + 2.4, -27.4), (AMBRE, ROSE, CYAN)[k // 2 % 3], .04, 18, 1.4)
            M.lampe((al.uniform(78, 98), y + 3.2, -16), (2.6, 1.7, .8), .15, 18)
    for x in (75.6, 83.6, 92.4, 100.4):   # fers en attente au sommet
        for z in (-38.4, -30.4, -21.6, -13.6):
            if x < 96 or z > -26:
                F.ferrailles(M, (x - .2, 52, z), (x + .2, 52, z), 5, 1.6)
    # grue
    j = Mat("metal", "rouille", .2, (.95, .70, .12))
    def treillis(p, q, e, n, axe):
        p, q = np.asarray(p, float), np.asarray(q, float)
        d = (q - p) / n
        u, v = axe
        u, v = np.asarray(u, float) * e, np.asarray(v, float) * e
        co = [u + v, u - v, -u - v, -u + v]
        for c in co:
            M.poutre(p + c, q + c, .14, .14, j, (0, 1, 0) if abs(d[1]) < .1 else (1, 0, 0), 6)
        for i in range(n):
            for a, b in zip(co, co[1:] + co[:1]):
                M.poutre(p + d * i + a, p + d * (i + 1) + b, .07, .07, j, (0, 1, 0) if abs(d[1]) < .1 else (1, 0, 0), 9)
                M.poutre(p + d * i + a, p + d * i + b, .07, .07, j, (.3, 1, .2), 9)
    treillis((70, 0, -26), (70, 54, -26), 1.0, 27, ((1, 0, 0), (0, 0, 1)))
    treillis((68, 56, -26), (32, 56, -26), 1.35, 15, ((0, 1, 0), (0, 0, 1)))
    treillis((72, 56, -26), (84, 56, -26), 1.0, 5, ((0, 1, 0), (0, 0, 1)))
    M.boite((82, 54, -26), (3, 2.6, 1.8), Mat("beton"), pas=2)
    M.boite((70, 55, -23.8), (1.6, 2, 1.6), j, pas=9)
    M.poutre((70, 57.4, -26), (70, 63, -26), .5, .5, j, (1, 0, 0), 4)
    for x in (44, 60, 80):
        M.tube([(70, 63, -26), (x, 57.4, -26)], .04, ACIER, 4, pas=20, collision=False)
    for p in ((70, 63.4, -26), (32, 57.8, -26), (84, 57.4, -26)):
        M.lampe(p, (5, .2, .1), .15, 20)
        M.boite(p, (.25, .25, .25), Mat("metal", t=(.8, .1, .08)), pas=9)
        M.repere("feux", *p)
    M.tube([(44, 54.6, -26), (44, 34, -26)], .04, ACIER, 4, pas=9, collision=False)
    M.boite((44, 33.4, -26), (2.4, 1.0, 1.2), Mat("beton"), pas=2)


def rue(M, mods):
    al = M.al
    trou = unary_union([box(-X, -Z, X, Z), box(-100, -18, -X, 18), box(75, -39, 101, -13), box(126.7, -3.3, 133.3, 3.3)])
    plat = box(-142, -60, 142, 80).difference(trou)
    ch = unary_union([box(-142, 44, 142, 58), box(108, -60, 120, 80), box(-120, -60, -108, 80)])
    tr = Mat("beton_sol", "asphalte", .3, (.8, .8, .85))
    M.dalle(plat.difference(ch), .0, .14, tr, None, "beton", dens=1.8)
    M.dalle(plat.intersection(ch), -.14, 0, Mat("asphalte", "gravats", .14), None, None, dens=1.8)
    for x in range(-136, 137, 8):
        M.boite((x, -.13, 51), (3, .02, .16), Mat("peinture", "asphalte", .4), pas=9, faces="Y", collision=False)
    # lampadaires
    for i, x in enumerate(range(-130, 131, 26)):
        for z, s in ((42.6, 1), (59.4, -1)):
            if (i + (s > 0)) % 2:
                continue
            M.tube([(x, 0, z), (x, 7.4, z), (x, 8, z + s * .6), (x, 8.1, z + s * 2.2)], .07, ACIER, 6, pas=5)
            M.boite((x, 8.05, z + s * 2.4), (.3, .12, .8), ACIER, pas=9)
            if al.random() < .85:
                M.lampe((x, 7.8, z + s * 2.4), (60, 34, 13), .15, 34)
                M.repere("veilleuses", x, 7.9, z + s * 2.4)
    for _ in range(18):
        x, z = al.uniform(-130, 130), al.choice((46.2, 55.8))
        if abs(x) > 8:
            M.pose(mods["voiture"][al.integers(5)], (x, -.14, z), math.pi / 2 + al.normal(0, .06))
    for x in range(-90, 91, 18):
        if abs(x) > 10:
            M.pose(mods["arbre"][al.integers(2)], (x, 0, 36), al.uniform(0, 6))
    # ville autour : immeubles sombres et fenêtres allumées
    q = []
    for z, s in ((82, 1), (-64, -1)):
        x = -150
        while x < 150:
            l = al.uniform(14, 26)
            q.append((x + l / 2, z + s * 9, l - 1, 16, al.uniform(12, 44), (0, 0, -s)))
            x += l
    for x, s in ((-146, -1), (146, 1)):
        z = -60
        while z < 78:
            l = al.uniform(14, 24)
            q.append((x + s * 9, z + l / 2, 16, l - 1, al.uniform(12, 40), (-s, 0, 0)))
            z += l
    for i in range(46):           # second rang, au loin
        a = 2 * math.pi * i / 46
        q.append((math.cos(a) * al.uniform(215, 260), 8 + math.sin(a) * al.uniform(150, 200), al.uniform(16, 30), al.uniform(16, 30), al.uniform(24, 92), None))
    for cx, cz, lx, lz, h, n in q:
        M.boite((cx, h / 2 - .2, cz), (lx, h, lz), Mat("beton", "brique", al.uniform(0, .5), (.5, .5, .56)), pas=8, faces="xXYzZ")
        ns = [n] if n else [(-math.copysign(1, cx), 0, 0), (0, 0, -math.copysign(1, cz))]
        for nn in ns:
            nn = np.array(nn, float)
            lg = lz if abs(nn[0]) else lx
            u = np.abs(np.cross((0, 1, 0), nn))
            nb = int(lg / 2.6)
            for y in np.arange(2.2, h - 2, 3.2):
                for k in range(nb):
                    if al.random() < (.20 if n else .28):
                        c = np.array([cx, y, cz]) + nn * (np.abs(nn[0]) * lx + np.abs(nn[2]) * lz) / 2 + u * (k - (nb - 1) / 2) * 2.6
                        t = [(1.0, .72, .38), (1.0, .82, .55), (.62, .80, 1.0), (.95, .5, .75)][al.choice(4, p=[.5, .28, .16, .06])]
                        fo = al.uniform(.5, 1.6)
                        M.repere("fenetres", *(c + nn * .07), n=list(nn), c=[round(float(w) * fo, 2) for w in t], l=1.3, h=1.5)
    for x, c, cs in ((-58, ROSE, (.5, .5, .5, .5)), (46, CYAN, (0, .5, .5, .5)), (96, AMBRE, (.5, 0, .5, .5))):
        enseigne(M, (x, 7.5, 81.5), (0, 0, -1), 8, 3, cs, c, force=2.0)
    M.dalle(box(-420, -380, 420, 400).difference(box(-142, -60, 142, 80)), -.3, 0, Mat("asphalte", "beton_sol", .3), None, None, dens=.2)
    M.calque((20, 3.4, -Z - .22), (0, 0, -1), 10, 4.6, "tag_iris")
    for _ in range(26):
        x, z = al.uniform(-104, 104), al.choice((al.uniform(30, 41), al.uniform(-56, -30)))
        if not trou.buffer(1.5).contains(Point(x, z)):
            M.pose([mods["caisse"], mods["tonneau"], mods["palette"], mods["tas"][2], mods["chariot"]][al.integers(5)], (x, 0, z), al.uniform(0, 6))
