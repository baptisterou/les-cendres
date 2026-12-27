"""Carte 2 : la centrale thermique du Val-Noir, au soleil couchant.

Salle des machines (160 m, quatre groupes), chaufferie à passerelles, chaudière éventrée, salle de commande,
cheminée de 118 m, deux tours de refroidissement, convoyeur à charbon, galerie de câbles inondée, poste électrique."""
import math
import numpy as np
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
import meubles as F
from kit import Mat, Monde, arche, breche, creneaux, rect, rot

HX, HZ, HH = 80, 18, 30        # salle des machines
PL = 8.0                       # plancher des machines
CZ0, CX, CH = -60, 62, 46      # chaufferie
TOURS = ((150, 14), (150, -84))
CHEM = (0, -100)
BETON = Mat("beton", "mousse", .12)
BRIQUE = Mat("brique", "mousse", .16)
ACIER = Mat("metal", "rouille", .5, (.42, .52, .50))
JAUNE = Mat("metal", "rouille", .42, (.86, .66, .20))
ROUGE = Mat("metal", "rouille", .45, (.68, .22, .16))
GRIS = Mat("metal", "rouille", .5, (.62, .64, .62))
TOLE = Mat("tole", "rouille", .35, (.72, .74, .74))
GRILLE = Mat("larmee", "rouille", .45)


def salle(M, x0, x1, z0, z1, y0, y1, ext, inte, ep=.4, N=(), S=(), E=(), O=(), sans=""):
    """Quatre murs ; trous en (x ou z du centre, bas, largeur, hauteur) ou polygones déjà placés."""
    def t(l, f):
        r = []
        for q in l:
            if isinstance(q, tuple):
                c, b, w, h = q
                r.append(rect(f(c) - w / 2, b - y0, w, h))
            else:
                r.append(q)
        return r
    if "N" not in sans:
        M.mur((x1, z0), (x0, z0), y0, y1, ep, t(N, lambda c: x1 - c), ext, inte)
    if "S" not in sans:
        M.mur((x0, z1), (x1, z1), y0, y1, ep, t(S, lambda c: c - x0), ext, inte)
    if "E" not in sans:
        M.mur((x1, z1), (x1, z0), y0, y1, ep, t(E, lambda c: z1 - c), ext, inte)
    if "O" not in sans:
        M.mur((x0, z0), (x0, z1), y0, y1, ep, t(O, lambda c: c - z0), ext, inte)


def chassis(M, c, l, h, axe, p=.4, nx=4, ny=7):
    """Grande verrière d'usine : petits bois en fer et carreaux restants. axe : 'x' ou 'z' (direction de la largeur)."""
    al = M.al
    fe = Mat("metal", "rouille", .6, (.5, .54, .52))
    def P(u, v):
        return (c[0] + u, c[1] + v, c[2]) if axe == "x" else (c[0], c[1] + v, c[2] + u)
    casse = breche(al.uniform(-l / 3, l / 3), h * al.uniform(.2, .8), l * .42, h * .2, al)   # là où l'on passe
    for i in range(nx + 1):
        u = -l / 2 + l * i / nx
        for j in range(ny):
            if not casse.contains(Point(u, h * (j + .5) / ny)):
                M.poutre(P(u, h * j / ny), P(u, h * (j + 1) / ny), .05, .07, fe, (1, 0, 0) if axe == "z" else (0, 0, 1), 9)
    for j in range(ny + 1):
        for i in range(nx):
            if not casse.contains(Point(-l / 2 + l * (i + .5) / nx, h * j / ny)):
                M.poutre(P(-l / 2 + l * i / nx, h * j / ny), P(-l / 2 + l * (i + 1) / nx, h * j / ny), .05, .05, fe, pas=9)
    for i in range(nx):
        for j in range(ny):
            u, v = -l / 2 + l * i / nx, h * j / ny
            if al.random() < p and not casse.contains(Point(u + l / nx / 2, v + h / ny / 2)):
                M.carte(P(u, v), P(u + l / nx, v), P(u + l / nx, v + h / ny), P(u, v + h / ny), ("vitre_sale", "vitre_cassee", "vitre_cassee2")[al.integers(3)], "G")


def batir():
    M = Monde(23)
    M.densite = 3.2
    mods = {n: M.modele(f) for n, f in dict(tonneau=F.tonneau, caisse=F.caisse, palette=F.palette, vanne=F.vanne, pompe=F.pompe, cuve=F.cuve, bureau=F.bureau,
            armoire=F.armoire, casiers=F.casiers, chaise=F.chaise, neon=F.neon_plafond, suspension=F.suspension, chariot=F.chariot, etagere=F.etagere, radiateur=F.radiateur).items()}
    mods["tas"] = [M.modele(F.tas, 1.6, .6, 34) for _ in range(3)]
    mods["grand_tas"] = [M.modele(F.tas, 4.0, 1.9, 120) for _ in range(2)]
    mods["loin"] = [M.modele(F.sapin_loin, h) for h in (11, 15, 19)]
    mods["bouleau"] = [M.modele(F.bouleau, h) for h in (6, 8, 10)]
    machines(M, mods)
    chaufferie(M, mods)
    commande(M, mods)
    galerie(M, mods)
    cheminee(M, mods)
    refroidissement(M, mods)
    convoyeur(M, mods)
    dehors(M, mods)
    pas = 2.0
    amb = dict(nom="centrale", clarte=1.15, titre="Val-Noir", soleil=[-.50, .36, .79], couleur_soleil=[5.6, 3.7, 2.1], zenith=[.34, .48, .86], horizon=[1.05, .74, .56],
               sol=[.15, .12, .09], lueur=[2.4, 1.0, .35], douceur=.016, vol_min=[-172, -9, -134], vol_max=[-172 + pas * 184, -9 + pas * 68, -134 + pas * 104], vol_pas=pas,
               vis_pas=12, vis_rayons=26000, bloc=[24, 8, 24], coeur=[[-172, -134], [196, 74]], brume=[.0052, 2.0], gain_ciel=3.4, gain_rebond=2.3, limite=[[-190, -9, -150], [215, 150, 95]],
               grain_poussiere=.013, contraste=1.05, saturation=1.10)
    return M, amb


GROUPES = (-58, -20, 20, 58)


def machines(M, mods):
    al = M.al
    # murs : grandes verrières au sud, passages vers la chaufferie au nord
    fen = [x for x in range(-72, 73, 12)]
    trous_s = [(x, 11, 7, 14.5) for x in fen] + [(x, 1.2, 5, 4) for x in (-66, -30, 6, 42)] + [(-12, -.1, 7, 6.2)]
    trous_n = [(x, PL + .02, 6, 5) for x in (-50, 0, 50)] + [(x, -.1, 5, 4.6) for x in (-30, 30)] + [(x, 18, 8, 6) for x in (-26, 26)]
    trous_e = [(0, -.1, 8, 7), (-9, 11, 6, 13), (0, 11, 6, 13), (9, 11, 6, 13)]
    trous_o = [(0, PL + 3.0, 13, 3.0), (-9, PL, 2.2, 3), (6, -.1, 3, 3.4), (0, 16.5, 8, 4)]
    inte = Mat("peinture", "platre", .42, (.72, .78, .70))
    salle(M, -HX, HX, -HZ, HZ, 0, HH, BRIQUE, inte, .5, trous_n, trous_s, trous_e, trous_o)
    for x in fen:
        chassis(M, (x, 11, HZ), 7, 14.5, "x", .42)
    for z in (-9, 0, 9):
        chassis(M, (HX, 11, z), 6, 13, "z", .3)
    # sol bas et plancher des machines
    puits = [box(-34, 9, -26, 17), breche(70, 13, 2.4, 2.4, al)]
    M.dalle(box(-HX, -HZ, HX, HZ).difference(unary_union(puits)), 0, .4, Mat("beton_sol", "gravats", .42), None, "beton")
    trou = [box(g - 14, -7.5, g + 14, 7.5) for g in GROUPES] + [box(-34, 9, -26, 17), box(-6, -17.6, 6, 9.5), creneaux(breche(41, 12, 4.5, 3.6, al, 20, .2), al, .6, .2), breche(-70, -13, 2.2, 2.2, al)]
    pl = box(-HX, -HZ, HX, HZ).difference(unary_union(trou))
    M.dalle(pl, PL, .5, Mat("terrazzo", "gravats", .40, (.86, .72, .60)), Mat("beton", "rouille", .15), "beton")
    for g in GROUPES:
        b = box(g - 14, -7.5, g + 14, 7.5)
        c = list(b.exterior.coords)
        for a, d in zip(c[:-1], c[1:]):
            F.garde_corps(M, (a[0], PL, a[1]), (d[0], PL, d[1]), 1.1, JAUNE, 2.4, manque=.22)
    # poteaux et chemin de roulement
    for x in range(-76, 77, 12):
        for s in (-1, 1):
            M.boite((x, 10.2, s * 17.2), (1.0, 20.4, 1.0), Mat("beton", "peinture", .3), pas=1.6, faces="xXzZ")
            M.poutre((x, 20.4, s * 17.3), (x, HH - .4, s * 17.3), .5, .7, ACIER, (0, 0, 1), 3, ipn=True)
    for s in (-1, 1):
        M.poutre((-HX + .4, 20.9, s * 16.6), (HX - .4, 20.9, s * 16.6), .5, 1.0, ACIER, pas=4, ipn=True)
    for x in range(-76, 77, 12):      # fermes du toit
        M.poutre((x, HH - .6, -HZ), (x, HH - .6, HZ), .3, .4, ACIER, pas=3, ipn=True)
        M.poutre((x, HH + 2.6, 0), (x, HH - .4, -HZ), .25, .3, ACIER, pas=4)
        M.poutre((x, HH + 2.6, 0), (x, HH - .4, HZ), .25, .3, ACIER, pas=4)
        for z in range(-15, 16, 5):
            h = HH - .4 + 3 * (1 - abs(z) / 18)
            M.poutre((x, HH - .6, z), (x, h, z), .1, .1, ACIER, (0, 0, 1), 4)
            if abs(z) < 15:
                s = 1 if z >= 0 else -1
                M.poutre((x, HH - .6, z), (x, HH - .4 + 3 * (1 - abs(z + s * 5) / 18), z + s * 5), .08, .08, ACIER, pas=5)
    # toit à deux pans, bandes de lumière et trous
    for s in (-1, 1):
        L = math.hypot(18.6, 3.1)
        u, v = (1, 0, 0) if s > 0 else (-1, 0, 0), np.array([0, 3.1, -s * 18.6]) / L
        p = box(-HX - .5, 0, HX + .5, L)
        jours = [rect(x - 3 if s > 0 else -x - 3, 5, 6, 8) for x in range(-64, 65, 16)]
        jours += [creneaux(breche(s * x, y, r, r * .8, al, 18, .3), al, .6, .2) for x, y, r in ((36, 11, 5.5), (-46, 4, 3.2), (6, 14, 3))]
        q = p.difference(unary_union(jours))
        M.plaque(q, (0, HH - .1, s * 18.6), u, v, Mat("tole", "mousse", .32, (.72, .66, .60)), dens=1.6)
        from shapely import affinity
        M.plaque(affinity.scale(q, -1, 1, origin=(0, 0)), (0, HH - .2, s * 18.6), (-u[0], 0, 0), v, Mat("tole", t=(.75, .73, .70)))
        for x in range(-64, 65, 16):
            for k in range(3):
                a = np.array([x - 3 + k * 2, HH - .15, s * 18.6]) + v * 5
                M.poutre(a, a + v * 8, .06, .08, ACIER, pas=9)
                if al.random() < .6:
                    M.carte(a, a + (2, 0, 0), a + (2, 0, 0) + v * 8, a + v * 8, ("vitre_sale", "vitre_cassee")[al.integers(2)], "G")
    for x in (-HX, HX):   # pignons
        f = Polygon([(0, 0), (36, 0), (18, 3.2)])
        for a, b in (((x, HZ), (x, -HZ)),):
            M.mur(a, b, HH, HH + 3.2, .4, (), BRIQUE if x > 0 else inte, inte if x > 0 else BRIQUE, forme=f)
    for i, g in enumerate(GROUPES):
        groupe(M, mods, g, i)
    # pont roulant, chariot et crochet
    x = -39
    for d in (-1.6, 1.6):
        M.poutre((x + d, 22.4, -16.6), (x + d, 22.4, 16.6), .7, 1.7, JAUNE, pas=2.5, ipn=False)
    for s in (-1, 1):
        M.boite((x, 21.8, s * 16.6), (6, .8, .7), JAUNE, pas=2)
    M.boite((x, 23.8, 3), (3.4, 1.2, 3), ROUGE, pas=1.5)
    for d in (-.25, .25):
        M.tube([(x + d, 23, 3), (x + d, 13.4, 3)], .03, Mat("metal", t=(.2, .2, .2)), 4, pas=9, collision=False)
    M.boite((x, 13, 3), (.7, .9, .4), JAUNE, pas=9)
    M.tube([(x, 12.6, 3), (x, 12.0, 3), (x + .3, 11.7, 3), (x + .6, 11.9, 3)], .09, GRIS, 7, pas=9)
    M.boite((x - 3.4, 20.6, 13), (1.6, 2.2, 1.8), JAUNE, pas=1.2, faces="xyYzZ")
    M.poutre((26, 22.4, -16.6), (28, 8.6, 9), .7, 1.7, JAUNE, pas=2.5)      # second pont, tombé
    M.poutre((30, 22.4, -16.6), (31, 8.6, 11), .7, 1.7, JAUNE, pas=2.5)
    M.pose(mods["grand_tas"][0], (31, PL, 13), 1.0, .8)
    # escaliers
    F.escalier(M, (-75, 0, 4), (0, 1), 2.0, PL, 40, .26, GRILLE, plein=False)
    F.escalier(M, (75, 0, -4), (0, -1), 2.0, PL, 40, .26, GRILLE, plein=False)
    # tuyauteries sous le plancher
    for z, r, m in ((-12, .55, ROUGE), (-14.5, .35, GRIS), (11.5, .4, Mat("metal", "rouille", .45, (.25, .45, .62)))):
        M.tube([(-78, 6.2, z), (78, 6.2, z)], r, m, 12, pas=3)
        for x in range(-72, 73, 12):
            M.boite((x, 7.0, z), (.1, 1.1, .1), ACIER, pas=9)
    for _ in range(46):
        x, z = al.uniform(-77, 77), al.choice((-1, 1)) * al.uniform(9, 16)
        if any(t.contains(Point(x, z)) for t in trou):
            continue
        k = al.random()
        if k < .3:
            M.pose(mods["tonneau"], (x, PL, z), 0)
        elif k < .5:
            M.pose(mods["caisse"], (x, PL, z), al.uniform(0, 6), al.uniform(.8, 1.5))
        elif k < .62:
            M.pose(mods["armoire"], (x, PL, z), al.uniform(0, 6))
        elif k < .74:
            M.pose(mods["palette"], (x, PL, z), al.uniform(0, 6))
        else:
            M.pose(mods["tas"][al.integers(3)], (x, PL, z), al.uniform(0, 6), al.uniform(.6, 1.2))
    for _ in range(30):
        x, z = al.uniform(-77, 77), al.choice((-1, 1)) * al.uniform(9, 16)
        if not any(t.contains(Point(x, z)) for t in puits):
            M.pose([mods["tonneau"], mods["pompe"], mods["caisse"], mods["tas"][0]][al.integers(4)], (x, 0, z), al.uniform(0, 6))
    M.calque((-HX + .27, 14.6, 0), (1, 0, 0), 9, 3.6, "tag_descends")
    M.calque((38, 13.5, -HZ + .27), (0, 0, 1), 7, 3.5, "tag_nox")
    M.calque((-14, 13, -HZ + .27), (0, 0, 1), 6, 3, "tag_iris")
    M.calque((64, 4, -HZ + .27), (0, 0, 1), 5, 2.6, "tag_silence")
    M.calque((-64, 3.4, HZ - .27), (0, 0, -1), 2.6, .65, "panneaux", case=(1 / 3, .25, 1 / 3, .25))
    for x in (-50, 0, 50):
        M.calque((x, PL + 5.7, -HZ + .27), (0, 0, 1), 3.2, .8, "panneaux", case=(1 / 3, .5, 1 / 3, .25))
    for i in range(8):
        M.calque((-70 + i * 19.7, 9.8, -HZ + .27), (0, 0, 1), 3, 5, "coulures" if "coulures" in __import__("kit").PLANCHE else "fuite")
    for x in (-66, -30, 6, 42, 70):
        M.lampe((x, 5.6, -8.5), (2.0, 1.1, .4), .1, 18)
        M.boite((x, 5.8, -8.5), (.3, .16, .3), GRIS, pas=9)
        M.repere("veilleuses", x, 5.6, -8.5)


def groupe(M, mods, g, i):
    """Turboalternateur sur sa table de béton ; le n° 3 est ouvert, on traverse son stator."""
    al = M.al
    t = Mat("beton", "peinture", .25, (.9, .88, .82))
    for x in (-11, -4.5, 2, 9.5):
        for z in (-3.6, 3.6):
            M.boite((g + x, 3.6, z), (1.5, 7.2, 1.5), t, pas=1.8, faces="xXzZ")
    M.boite((g, 7.6, -3.7), (25, .9, 1.7), t, pas=2)
    M.boite((g, 7.6, 3.7), (25, .9, 1.7), t, pas=2)
    for x in (-12, -7.5, -1, 5.5, 12):
        M.boite((g + x, 7.6, 0), (1.2, .9, 5.8), t, pas=2)
    M.boite((g - 4.3, 2.8, 0), (5.2, 4.8, 5.0), GRIS, pas=1.6)                # condenseur
    c1 = [Mat("metal", "rouille", .35, c) for c in ((.36, .50, .44), (.62, .56, .42), (.38, .46, .56), (.56, .36, .30))][i]
    y = PL + 1.7
    def corps(x0, x1, r, m, cotes=22):
        M.tube([(g + x0, y, 0), (g + x0 + .3, y, 0), (g + x1 - .3, y, 0), (g + x1, y, 0)], [r * .72, r, r, r * .72], m, cotes, bouts=True, pas=1.6)
        for x in np.arange(x0 + .8, x1 - .3, 1.6):
            M.tube([(g + x, y, 0), (g + x + .14, y, 0)], r + .1, m, cotes, bouts=True, pas=9)
    corps(-12, -8.8, 1.35, c1)
    if i == 2:   # tambour basse pression ouvert, virole creuse
        m2 = Mat("metal", "rouille", .55, (.6, .62, .6))
        M.tube([(g - 8, y + .5, 0), (g - .5, y + .5, 0)], 2.7, c1, 28, pas=1.5)
        M.tube([(g - 8, y + .5, 0), (g - .5, y + .5, 0)], 2.35, m2, 28, pas=1.5, dedans=True)
        M.disque((g - 8, y + .5, 0), (-1, 0, 0), 2.7, c1, 28, r0=2.35)
        M.disque((g - .5, y + .5, 0), (1, 0, 0), 2.7, c1, 28, r0=2.35)
        for x in (-7, -4.2, -1.5):
            M.tube([(g + x, y + .5, 0), (g + x + .3, y + .5, 0)], 2.36, JAUNE, 28, pas=9, dedans=True)
        # rotor à ailettes posé à côté
        M.tube([(g - 12, PL + 1.6, 11.6), (g + 3, PL + 1.6, 11.6)], .32, GRIS, 12, bouts=True)
        for k in range(9):
            r = .75 + .75 * abs(k - 4) / 4
            M.tube([(g - 9.5 + k * 1.2, PL + 1.6, 11.6), (g - 9.2 + k * 1.2, PL + 1.6, 11.6)], r, Mat("metal", "rouille", .4, (.7, .68, .6)), 26, bouts=True, pas=9)
    else:
        corps(-8, -.5, 2.4, c1, 26)
        M.boite((g - 4.2, y + 1.0, 0), (5.4, 3.6, 4.4), c1, pas=1.5, faces="xXYzZ")
        for s in (-1, 1):
            M.tube([(g - 10.4, y + .9, s * .6), (g - 10.4, y + 3.2, s * .6), (g - 6.2, y + 3.2, s * 1.2), (g - 6.2, y + 2.2, s * 1.2)], .42, GRIS, 12)
    corps(.8, 8.6, 1.95, Mat("metal", "rouille", .3, (.55, .60, .58)))
    corps(9.2, 11.4, .95, c1)
    M.tube([(g - 13, y, 0), (g + 13, y, 0)], .3, GRIS, 10, bouts=True, pas=6)
    M.boite((g + 12.3, PL + .9, 0), (1.6, 1.8, 1.5), GRIS, pas=9)
    M.calque((g + 4.6, y + .2, 1.97), (0, 0, 1), 1.6, 1.6, "chiffres", case=((i + 1) % 5 / 5, (i + 1) // 5 / 2, .2, .5))
    M.lampe((g, PL + 5.5, 9), (.0, .0, .0), .1, 1) if False else None


def chaufferie(M, mods):
    al = M.al
    ext, inte = BRIQUE, Mat("brique", "peinture", .3, (.86, .80, .74))
    n = [(x, y, 5, 7) for x in range(-50, 51, 20) for y in (12, 24, 35)] + [(0, -.1, 7, 9), (-40, -.1, 6, 5)]
    cote = [(z, y, 5, 7) for z in (-50, -28) for y in (13, 25)]
    salle(M, -CX, CX, CZ0, -HZ, 0, CH, ext, inte, .5, n, (), cote + [(-39, -.1, 7, 6)], [(-28, 13, 5, 7), (-28, 25, 5, 7), (-50, 13, 5, 7), (-39, 33.6, 5.2, 4.6), (-39, -.1, 6, 6)], sans="S")
    M.mur((-CX, -HZ), (CX, -HZ), HH, CH, .5, [rect(x + CX - 3, 5, 6, 7) for x in range(-50, 51, 20)], ext, inte)
    for x in range(-50, 51, 20):
        for y in (12, 24, 35):
            chassis(M, (x, y, CZ0), 5, 7, "x", .35, 3, 4)
        chassis(M, (x, HH + 5, -HZ), 6, 7, "x", .35, 3, 4)
    M.dalle(box(-CX, CZ0, CX, -HZ).difference(breche(30, -52, 2.2, 2.0, al)), 0, .4, Mat("beton_sol", "gravats", .5), None, "beton")
    # charpente : grands poteaux
    for x in (-60, -51, -29, -11, 11, 29, 51, 60):
        for z in (-58.6, -48.5, -27.5, -19.4):
            M.poutre((x, 0, z), (x, CH, z), .7, .8, ACIER, (0, 0, 1), 3, ipn=True)
    toit = box(-CX, CZ0, CX, -HZ).difference(unary_union([creneaux(breche(0, -38, 9.5, 8.5, al, 24, .18), al, .8, .2), breche(-45, -26, 3.5, 3, al), breche(47, -50, 4, 3, al)] + [box(x - 3, -34, x + 3, -24) for x in (-20, 20)]))
    M.dalle(toit, CH, .3, Mat("beton_sol", "mousse", .5), Mat("beton", "rouille", .3), "beton", dens=2)
    for x in range(-56, 57, 8):
        M.poutre((x, CH - .7, CZ0), (x, CH - .7, -HZ), .4, .8, ACIER, pas=4, ipn=True)
    corps = {x: box(x - 9, -46.5, x + 9, -29.5) for x in (-40, 0, 40)}
    # planchers de grille, percés de puits
    for k, y in enumerate((PL, 16, 24, 32)):
        t = [c.buffer(.5, join_style=2) for c in corps.values()]
        t += [box(-24, -52, -16, -44) if k % 2 else box(-24, -32, -16, -22), box(16, -32, 24, -22) if k % 2 else box(16, -54, 24, -44)]
        t += [breche(al.uniform(-56, 56), al.choice((-54, -23.5)), 2.2, 1.8, al) for _ in range(5)]
        if k == 0:
            t.append(box(-8, -28, 8, -18.2))
        p = box(-CX + .3, CZ0 + .3, CX - .3, -HZ - .3).difference(unary_union(t))
        M.dalle(p, y, .12, GRILLE, Mat("rouille", "larmee", .4), "rouille", dens=2.6)
        for x in (-51, -29, -11, 11, 29, 51):
            M.poutre((x, y - .4, CZ0 + .3), (x, y - .4, -48), .25, .5, ACIER, pas=5, ipn=True)
            M.poutre((x, y - .4, -28), (x, y - .4, -HZ - .3), .25, .5, ACIER, pas=5, ipn=True)
        for x, c in corps.items():
            q = list(c.buffer(.55, join_style=2).exterior.coords)
            for a, b in zip(q[:-1], q[1:]):
                F.garde_corps(M, (a[0], y, a[1]), (b[0], y, b[1]), 1.1, JAUNE, 2.6, manque=.25)
        if k < 3:
            F.escalier(M, (-58 + k * .2, y, -24 - 0), (0, -1), 1.2, 8, 36, .27, GRILLE, plein=False)
        for _ in range(8):
            M.pose([mods["tonneau"], mods["caisse"], mods["tas"][0], mods["armoire"], mods["vanne"]][al.integers(4)], (al.uniform(-58, 58), y, al.choice((-55, -52, -24.5, -21))), al.uniform(0, 6), al.uniform(.7, 1.1))
        for x in (-30, 30):
            M.lampe((x, y + 3.2, -51), (1.8, .95, .35), .12, 17)
            M.boite((x, y + 3.4, -51), (.3, .16, .3), GRIS, pas=9)
            M.repere("veilleuses", x, y + 3.2, -51)
    # chaudières : deux fermées, celle du milieu éventrée, qu'on remonte par l'intérieur
    for x, c in corps.items():
        mt = Mat("metal", "rouille", .5, (.60, .62, .60) if x else (.62, .5, .42))
        if x:
            M.boite((x, 24.5, -38), (18, 33, 17), mt, pas=1.8)
            for s in (-1, 1):
                M.poutre((x + s * 4, 8, -38), (x, 3.0, -38), 1.6, 9, mt, (0, 0, 1), 2)
            M.boite((x, 2.2, -38), (5, 1.8, 9), GRIS, pas=1.8)
        else:
            ep = Mat("brique", "rouille", .3, (.66, .5, .42))
            z0, z1, x0, x1 = -46.5, -29.5, -9, 9
            y0, y1 = 9.5, 41
            salle(M, x0, x1, z0, z1, y0, y1, mt, ep, .5, [(0, 20, 6, 5)], [(0, 12.5, 7, 6), creneaux(breche(12, 24, 3.2, 3, al, 18, .25), al, .5, .15)], [(-38, 28, 6, 5)], [(-38, 18, 5.5, 5)])
            M.dalle(box(x0, z0, x1, z1).difference(box(-5, -43, 5, -33)), y0, .4, ep, mt, "rouille")
            M.dalle(box(x0, z0, x1, z1).difference(creneaux(breche(0, -38, 6, 5.5, al, 20, .2), al, .6, .2)), y1, .4, mt, ep, "rouille")
            for k in range(26):       # tubes d'eau sur les parois
                X = x0 + .75 + k * .66
                for zz in (z0 + .42, z1 - .42):
                    if abs(X) < 4.0 or (zz > -38 and 1 < X < 7):
                        continue
                    M.tube([(X, y0 + .4, zz), (X, y1 - 1, zz)], .09, Mat("rouille", "metal", .3), 5, pas=3.4, collision=False)
            for y in (17, 25.5, 34):   # faisceaux arrachés à travers le foyer
                for k in range(5):
                    a = (-8.6, y + al.normal(0, .4), -44 + k * .7)
                    M.tube([a, (al.uniform(-3, 5), y + al.uniform(-1.5, .5), -44 + k * .8), (al.uniform(5, 8), y - al.uniform(0, 3), -42 + k)], .1, Mat("rouille", "metal", .3), 6, pas=3)
        M.tube([(x, 43, -38), (x, 44.4, -44), (x, 44.4, -61), (x * .5, 40, -72)], 1.5, GRIS, 16, pas=3) if x else None
        for s in (-1, 1):
            M.tube([(x + s * 6, 41 if x else 42, -34), (x + s * 6, 43.5, -34), (x + s * 6, 43.5, -26), (x + s * 6, 2, -26), (x + s * 6, 2, -19)], .42, ROUGE if s > 0 else GRIS, 10, pas=3)
    for x, y, z in ((-7.5, 15, -44), (7.5, 23, -32), (-7.5, 32, -32)):
        M.lampe((x, y, z), (2.6, 1.2, .4), .12, 20)
        M.boite((x, y + .2, z), (.3, .2, .3), GRIS, pas=9)
        M.repere("veilleuses", x, y, z)
    for x in (-50, -20, 20, 50):
        M.lampe((x, 5.8, -40), (1.9, 1.0, .4), .12, 20)
        M.boite((x, 6.0, -40), (.3, .2, .3), GRIS, pas=9)
        M.tube([(x, 6.1, -40), (x, 7.9, -40)], .02, ACIER, 4, pas=9, collision=False)
        M.repere("veilleuses", x, 5.8, -40)
    # trémies à charbon
    for x in (-20, 20):
        M.tour((x, 33.5, -25), [(.9, 0), (3.2, 4.5), (3.2, 9)], Mat("rouille", "metal", .4), 20)
        M.tour((x, 33.5, -25), [(.7, 0), (3.0, 4.5), (3.0, 9)], Mat("rouille"), 20, dedans=True)
    M.calque((-CX + .27, 20.5, -39), (1, 0, 0), 8, 3.8, "tag_haut")
    M.calque((CX - .27, 21, -39), (-1, 0, 0), 8, 4, "tag_echo")
    M.calque((0, 9.4, -29.2), (0, 0, 1), 3.4, .85, "panneaux", case=(1 / 3, .25, 1 / 3, .25))
    M.calque((20, 4, CZ0 + .27), (0, 0, 1), 6, 3.2, "oeil")
    for _ in range(26):
        x, z = al.uniform(-58, 58), al.uniform(-58, -20)
        if not any(c.buffer(2).contains(Point(x, z)) for c in corps.values()):
            M.pose([mods["pompe"], mods["cuve"], mods["tas"][1], mods["tonneau"], mods["grand_tas"][1]][al.integers(5)], (x, 0, z), al.uniform(0, 6), .8)


def commande(M, mods):
    """Bâtiment de commande, collé au pignon ouest."""
    al = M.al
    x0, x1, z0, z1 = -102, -HX - .25, -13, 13
    ys = (0, PL, 14.5, 20.5)
    inte = Mat("peinture", "platre", .3, (.80, .84, .70))
    f = [(z, y + 1.1, 2.6, 2.4) for z in (-9, -3, 3, 9) for y in (0, PL, 14.5)]
    fx = [(x, y + 1.1, 2.6, 2.4) for x in (-98, -92, -86) for y in (0, PL, 14.5)]
    salle(M, x0, x1, z0, z1, 0, ys[3], Mat("beton", "mousse", .2, (.95, .9, .84)), inte, .3, fx, fx[1:] + [(-98, -.1, 2.4, 3)], (), f, sans="E")
    trous = {1: [breche(-97, 8, 1.7, 1.7, al), box(-86, -12, -82, -7)], 2: [creneaux(breche(-88, 7, 3.0, 2.6, al, 18, .22), al, .5, .15), box(-86, -12, -82, -7)], 3: [breche(-93, -5, 2.6, 2.4, al)]}
    M.dalle(box(x0, z0, x1, z1), 0, .3, Mat("damier", "gravats", .4), None, None)
    for k in (1, 2, 3):
        M.dalle(box(x0, z0, x1, z1).difference(unary_union(trous[k])), ys[k], .35, [None, Mat("lino", "gravats", .32, (.62, .68, .60)), Mat("parquet", "gravats", .4), Mat("beton_sol", "mousse", .5)][k], Mat("faux_plafond", "platre", .3) if k != 1 else Mat("peinture", "platre", .3), "beton")
    # salle de commande : pupitres en arc face aux verres de la salle des machines
    pu = M.modele(F.pupitre, 2.4)
    for a in np.linspace(-1.0, 1.0, 7):
        M.pose(pu, (-91 + 6.2 * math.cos(a), PL, 7.6 * math.sin(a)), math.pi / 2 - a)
    for a in np.linspace(-.7, .7, 4):
        M.pose(mods["chaise"], (-91 + 4.4 * math.cos(a), PL, 5.6 * math.sin(a)), al.uniform(0, 6))
    for z in np.arange(-11, 11.1, 2.2):
        if abs(z - 8) > 1.2:
            M.boite((x0 + .9, PL + 1.5, z), (.8, 3, 2.1), Mat("metal", "rouille", .25, (.60, .68, .60)), pas=1.5)
            for _ in range(4):
                M.calque((x0 + 1.31, PL + al.uniform(1.2, 2.6), z + al.uniform(-.7, .7)), (1, 0, 0), .36, .36, "chiffres", case=(al.integers(5) / 5, 0, .2, .5))
    M.calque((-90, PL + 3.6, z0 + .17), (0, 0, 1), 2.8, .7, "panneaux", case=(2 / 3, .75, 1 / 3, .25))
    M.calque((-93, 17.4, z1 - .17), (0, 0, -1), 5, 2.6, "tag_lumiere")
    M.lampe((-90, PL + 4.4, -3), (.5, 1.5, .8), .15, 15)
    M.pose(mods["neon"], (-90, PL + 4.9, -3), 0)
    M.lampe((-94, 17.5, 3), (2.0, 1.2, .6), .1, 12)
    for x in (-95, -88):
        M.mur((x, 1.5), (x, z1), 0, PL - .4, .2, [rect(3, 0, 1.8, 2.8)], inte, inte)
        M.mur((x, 1.5), (x, z1), 14.5, 20.1, .2, [rect(3 if x < -90 else 7, 0, 2.0, 3)], inte, inte)
    for k, y in ((0, 0), (2, 14.5)):
        for _ in range(9):
            M.pose([mods["bureau"], mods["armoire"], mods["casiers"], mods["etagere"], mods["chaise"], mods["tas"][0]][al.integers(6)], (al.uniform(-100, -88), y, al.uniform(-11, 11)), al.uniform(0, 6))
    F.escalier(M, (-84, 0, -1), (0, -1), 1.6, PL, 42, .15, None, plein=False)


def galerie(M, mods):
    """Galerie de câbles : de la salle des machines au bassin de la première tour."""
    al = M.al
    x0, x1, z, y0 = -66, 150, 14, -7.0
    T = Mat("beton", "mousse", .42)
    L, h = 2.4, 3.6
    cheminees = [box(-34, 11.6, -26, 16.4), breche(70, 13.6, 1.9, 1.9, al), box(146, 11.6, 150, 16.4)]
    M.dalle(box(x0, z - L, x1, z + L), y0, .3, Mat("beton_sol", "gravats", .5), None, None)
    M.dalle(box(x0, z - L, x1, z + L).difference(unary_union(cheminees)), y0 + h + .3, .3, None, T, "beton")
    M.mur((x0, z - L), (x1, z - L), y0, y0 + h, .3, (), T, T)
    M.mur((x1, z + L), (x0, z + L), y0, y0 + h, .3, (), T, T)
    M.mur((x0, z + L), (x0, z - L), y0, y0 + h, .3, (), T, T)
    M.mur((x1, z - L), (x1, z + L), y0, y0 + h, .3, (), T, T)
    # puits de visite entre la galerie et le jour
    for a, b, c, d in ((-34, 11.6, -26, 16.4), (146, 11.6, 150, 16.4)):
        yh = -.4 if a < 0 else -1.4
        for p, q in (((a, b), (c, b)), ((c, b), (c, d)), ((c, d), (a, d)), ((a, d), (a, b))):
            M.mur(q, p, y0 + h, yh, .3, (), T, T) if False else M.mur(p, q, y0 + h, yh, .3, (), T, T)
    for p, q in (((68, 11.6), (72, 11.6)), ((72, 11.6), (72, 16.4)), ((72, 16.4), (68, 16.4)), ((68, 16.4), (68, 11.6))):
        M.mur(p, q, y0 + h, -.4, .3, (), T, T)
    for x in np.arange(x0 + 3, x1 - 2, 6):
        if not any(c.intersects(box(x - .5, z - 1, x + .5, z + 1)) for c in cheminees):
            M.boite((x, y0 + h - .12, z), (.3, .26, 2 * L), BETON, pas=2.4, faces="xXy")
        for s in (-1, 1):
            for k in range(3):
                M.boite((x, y0 + 1.5 + k * .6, z + s * 1.95), (.08, .06, .7), ACIER, pas=9, collision=False)
    noir = Mat("metal", t=(.09, .09, .1))
    for s in (-1, 1):
        for k in range(3):
            for d in (-.18, 0, .18):
                pts = [(x, y0 + 1.58 + k * .6 + al.normal(0, .015), z + s * (1.95 + d)) for x in np.arange(x0 + 1, x1, 6)]
                M.tube(pts, .045 + .015 * k, noir, 5, pas=6, collision=False)
    for i, x in enumerate(np.arange(x0 + 10, x1 - 6, 23)):
        M.lampe((x, y0 + h - .4, z), ((.2, 1.1, .7), (1.8, .5, .2))[i % 2], .1, 14)
        M.boite((x, y0 + h - .3, z), (.3, .12, .3), GRIS, pas=9)
        M.repere("veilleuses", x, y0 + h - .4, z)
    M.eaux.append(dict(y=y0 + .6, x0=x0 + .1, z0=z - L + .1, x1=x1 - .1, z1=z + L - .1, teinte=[.03, .06, .07]))
    M.calque((10, y0 + 2.4, z - L + .17), (0, 0, 1), 3.4, 1.6, "fleche")
    M.calque((96, y0 + 2.4, z + L - .17), (0, 0, -1), 4, 1.7, "tag_temps")


def cheminee(M, mods):
    al = M.al
    cx, cz = CHEM
    H = 118
    pr = [(7.0 - 3.6 * t ** .8, H * t) for t in np.linspace(0, 1, 40)]
    ins = [(r - .7, h) for r, h in pr]
    ext = [Mat("beton", "mousse", .08, (.95, .90, .84)), Mat("peinture", "beton", .3, (.80, .22, .16)), Mat("peinture", "beton", .3, (.95, .92, .88))]
    # ouverture au pied, face à la chaufferie (+z)
    a0, a1 = math.pi / 2 + .42, math.pi / 2 - .42 + 2 * math.pi
    i0 = 3
    M.tour((cx, 0, cz), pr[:i0 + 1], ext[0], 30, a0, a1)
    M.tour((cx, 0, cz), ins[:i0 + 1], Mat("brique", "beton", .2, (.40, .34, .32)), 30, a0, a1, dedans=True)
    M.tour((cx, 0, cz), pr[i0:30], ext[0], 36)
    for k in range(3):
        M.tour((cx, 0, cz), pr[29 + k * 3:33 + k * 3], ext[1 + k % 2], 36)
    M.tour((cx, 0, cz), pr[38:], ext[2], 36)
    M.tour((cx, 0, cz), ins[i0:], Mat("brique", "beton", .15, (.40, .34, .32)), 32, dedans=True)
    M.disque((cx, H, cz), (0, 1, 0), pr[-1][0], ext[0], 36, r0=ins[-1][0])
    r = pr[0][0]
    for a in (a0, a1):
        p = np.array([cx + math.cos(a) * r, 0, cz + math.sin(a) * r])
        q = np.array([cx + math.cos(a) * (r - .7), 0, cz + math.sin(a) * (r - .7)])
        M.poutre((p + q) / 2, (p + q) / 2 + (0, pr[i0][1], 0), .9, .5, Mat("beton"), (0, 0, 1), 2)
    for y in (34, 66, 100):
        rr = 7.0 - 3.6 * (y / H) ** .8
        for k in range(28):
            a, b = 2 * math.pi * k / 28, 2 * math.pi * (k + 1) / 28
            p = lambda t, R, h: (cx + math.cos(t) * R, y + h, cz + math.sin(t) * R)
            if al.random() < .85:
                M.quad(p(a, rr, 0), p(b, rr, 0), p(b, rr + 1.3, 0), p(a, rr + 1.3, 0), GRILLE, 9)
                M.quad(p(a, rr + 1.3, -.06), p(b, rr + 1.3, -.06), p(b, rr, -.06), p(a, rr, -.06), GRILLE, 9)
                M.tube([p(a, rr + 1.25, 1.05), p(b, rr + 1.25, 1.05)], .03, ACIER, 4, pas=9)
                M.tube([p(a, rr + 1.25, 0), p(a, rr + 1.25, 1.05)], .03, ACIER, 4, pas=9)
        M.lampe((cx + rr + 1.6, y + 1.4, cz), (3.2, .12, .06), .15, 14)
        M.boite((cx + rr + 1.5, y + 1.4, cz), (.25, .35, .25), ROUGE, pas=9)
        M.repere("feux", cx + rr + 1.7, y + 1.4, cz)
    for i in range(110):
        y = 3 + i
        rr = 7.0 - 3.6 * (y / H) ** .8
        M.tube([(cx + rr, y, cz - .25), (cx + rr + .25, y, cz - .25), (cx + rr + .25, y, cz + .25), (cx + rr, y, cz + .25)], .02, ACIER, 3, pas=9, collision=False)
    M.calque((cx - .2, 14, cz + 7.0 - 3.6 * (14 / H) ** .8), (0, .05, 1), 5, 5, "tag_coeur")
    for i, y in enumerate((9, 30, 52, 76)):     # lampes de chantier oubliées dans le conduit
        c = ((2.6, 1.3, .4), (.3, 1.6, 1.1))[i % 2]
        M.lampe((cx - 1.6, y, cz), c, .12, 26)
        M.boite((cx - 2.0, y, cz), (.3, .3, .3), GRIS, pas=9)
        M.tube([(cx - 2.0, y, cz), (cx - 4.6, y + 1.2, cz)], .03, ACIER, 4, pas=9, collision=False)
        M.repere("veilleuses", cx - 1.8, y, cz)
    # carneaux entre chaufferie et cheminée
    for s in (-1, 1):
        M.boite((s * 20, 40, -66), (5, 4.4, 11.5), GRIS, pas=2)
        M.poutre((s * 20, 40, -72), (s * 5, 24, -96), 4, 4, GRIS, pas=2.5)


def profil(t, H):
    """Rayon d'une tour hyperbolique."""
    return 18.5 * math.sqrt(1 + ((t * H - H * .74) / (H * .50)) ** 2)


def refroidissement(M, mods):
    al = M.al
    H, pied = 88, 7.5
    for n, (cx, cz) in enumerate(TOURS):
        ts = np.linspace(0, 1, 26)
        ext = Mat("beton", "mousse", .14, (.96, .92, .86))
        inn = Mat("beton", "mousse", .30, (.80, .78, .74))
        pr = [(profil(t, H), pied + (H - pied) * t) for t in ts]
        if n == 0:
            M.tour((cx, 0, cz), pr, ext, 60)
            M.tour((cx, 0, cz), [(r - .5, h) for r, h in pr], inn, 60, dedans=True)
        else:   # la seconde a une grande brèche
            a0, a1 = math.pi * .72, math.pi * .72 + 2 * math.pi - .52
            for lo, hi, A, B, c in ((0, 9, 0, 2 * math.pi, 60), (8, 17, a0, a1, 54), (16, 26, 0, 2 * math.pi, 60)):
                M.tour((cx, 0, cz), pr[lo:hi], ext, c, A, B)
                M.tour((cx, 0, cz), [(r - .5, h) for r, h in pr[lo:hi]], inn, c, A, B, dedans=True)
        M.disque((cx, H, cz), (0, 1, 0), pr[-1][0] + .5, ext, 60, r0=pr[-1][0] - .5)
        M.tube([(cx + math.cos(a) * pr[0][0], pied, cz + math.sin(a) * pr[0][0]) for a in np.linspace(0, 2 * math.pi, 49)], .5, ext, 8, pas=9)
        r0, rb = pr[0][0], pr[0][0] + 2.2
        for k in range(36):       # poteaux en V
            a, b = 2 * math.pi * k / 36, 2 * math.pi * (k + .5) / 36
            c = 2 * math.pi * (k + 1) / 36
            p = lambda t, r, y: (cx + math.cos(t) * r, y, cz + math.sin(t) * r)
            M.poutre(p(b, rb, -.2), p(a, r0, pied), .55, .55, ext, pas=3)
            M.poutre(p(b, rb, -.2), p(c, r0, pied), .55, .55, ext, pas=3)
        M.tube([(cx + math.cos(a) * (rb + 1.2), .1, cz + math.sin(a) * (rb + 1.2)) for a in np.linspace(0, 2 * math.pi, 49)], .55, BETON, 6, pas=9)
        # bassin et reste du ruissellement : une forêt de poteaux et de lattes au centre
        M.eaux.append(dict(y=-.75, x0=cx - rb, z0=cz - rb, x1=cx + rb, z1=cz + rb, rond=1, teinte=[.06, .08, .05]))
        fond = Point(cx, cz).buffer(rb + 1.2, 24)
        if n == 0:
            fond = fond.difference(box(146, 11.6, 150, 16.4))
        M.dalle(fond, -1.4, .2, Mat("beton_sol", "mousse", .5), None, None, dens=2)
        g = 5.2
        for i in range(-5, 6):
            for j in range(-5, 6):
                x, z = cx + i * g, cz + j * g
                d = math.hypot(i * g, j * g)
                if d > r0 - 4 or d < 9 or (n == 0 and abs(z - 14) < 4 and x < 152):
                    continue
                h = 7.5 + al.uniform(-3, 1)
                M.poutre((x, -1.4, z), (x, h, z), .3, .3, BETON, (0, 0, 1), 3)
                if al.random() < .6 and math.hypot((i + 1) * g, j * g) < r0 - 4 and math.hypot((i + 1) * g, j * g) > 9:
                    M.poutre((x, min(h, 6.8), z), (x + g, min(h, 6.8) - al.uniform(0, 1.0), z), .2, .3, BETON, pas=3)
                    for q in range(4):
                        M.carte((x + .3 + q * 1.2, 5.4, z), (x + 1.4 + q * 1.2, 5.4, z), (x + 1.4 + q * 1.2, 6.6, z), (x + .3 + q * 1.2, 6.6, z), "caillebotis", collision=0)
        for y in (24, 52):    # deux anneaux de câbles tendus : on slalome
            R = np.interp(y, [h for _, h in pr], [r for r, _ in pr]) - .5
            for k in range(3 if y < 40 else 2):
                a = al.uniform(0, 3.1)
                M.tube([(cx + math.cos(a) * R, y + k * 3, cz + math.sin(a) * R), (cx, y + k * 3 - 1.5, cz), (cx - math.cos(a) * R, y + k * 3, cz - math.sin(a) * R)], .12, ACIER, 6, pas=6)
        M.tour((cx, -1.4, cz), [(2.2, 0), (2.2, 9), (3.4, 11), (3.4, 12)], BETON, 20) if n else None
        for _ in range(60):
            a, d = al.uniform(0, 6.28), rb + 2 + abs(al.normal(0, 3))
            M.touffe((cx + math.cos(a) * d, -.1, cz + math.sin(a) * d), al.uniform(.6, 1.5), "herbe_seche")
        for _ in range(16):
            a = al.uniform(0, 6.28)
            M.calque((cx + math.cos(a) * (r0 + .3), pied + 4, cz + math.sin(a) * (r0 + .3)), (math.cos(a), .35, math.sin(a)), 3, 5, "fuite", dec=.45)
    M.calque((116.2, 13.5, 14), (-1, .28, 0), 12, 6, "baleine", dec=1.2)


def convoyeur(M, mods):
    """Pont incliné fermé, du parc à charbon au sommet de la chaufferie."""
    al = M.al
    a, b = np.array([-148.0, 6.0, -39]), np.array([-CX - .1, 33.6, -39])
    L = np.linalg.norm(b - a)
    u = (b - a) / L
    v = np.array([-u[1], u[0], 0])
    l, h = 2.5, 3.8
    t = Mat("tole", "rouille", .5, (.62, .66, .62))
    ti = Mat("tole", "rouille", .55, (.70, .68, .64))
    f = [rect(4 + i * 6.2, 1.3, 3.4, 1.7) for i in range(14)]
    g = [breche(30, 1.9, 2.8, 1.5, al), breche(66, 2.2, 2.4, 1.4, al)]
    from shapely import affinity
    P = box(0, 0, L, h).difference(unary_union(f + g))
    mir = lambda p: affinity.translate(affinity.scale(p, -1, 1, origin=(0, 0)), L, 0)
    for s in (-1, 1):
        o = a + (0, 0, s * l)
        q = mir(P)
        if s > 0:
            M.plaque(P, o + (0, 0, .05), u, v, t); M.plaque(q, b + (0, 0, s * l - .05), -u, v, ti)
        else:
            M.plaque(q, b + (0, 0, s * l - .05), -u, v, t); M.plaque(P, o + (0, 0, .05), u, v, ti)
    trou = unary_union([breche(48, 0, 2, 1.6, al), breche(20, .6, 1.6, 1.3, al)])
    sol = box(0, -l, L, l).difference(trou)
    M.plaque(affinity.scale(sol, 1, -1, origin=(0, 0)), a, u, (0, 0, -1), Mat("larmee", "gravats", .4))
    M.plaque(sol, a - v * .1, u, (0, 0, 1), t)
    toit = box(0, -l, L, l).difference(unary_union([breche(56, 0, 2.6, 1.6, al), breche(12, 0, 2, 1.5, al)]))
    M.plaque(affinity.scale(toit, 1, -1, origin=(0, 0)), a + v * h, u, (0, 0, -1), t)
    M.plaque(toit, a + v * (h - .08), u, (0, 0, 1), ti)
    for i in range(int(L / 6.2) + 1):     # cadres et rouleaux
        p = a + u * min(L - .1, i * 6.2 + 2.6)
        for s in (-1, 1):
            M.poutre(p + (0, 0, s * (l - .12)), p + v * h + (0, 0, s * (l - .12)), .16, .16, ACIER, (0, 0, 1), 4)
        M.poutre(p + v * (h - .1) - (0, 0, l), p + v * (h - .1) + (0, 0, l), .16, .16, ACIER, pas=5)
    for i in range(int(L / 2.6)):
        p = a + u * (i * 2.6 + 1) + v * .75
        M.tube([p - (0, 0, 1.9), p - (0, 0, .5)], .09, GRIS, 6, pas=9)
        for s in (-1.9, -.5):
            M.poutre(p - v * .75 + (0, 0, s), p + (0, 0, s), .07, .07, ACIER, (0, 0, 1), 9)
    M.poutre(a + u * 1 + v * .88 - (0, 0, 1.2), a + u * 52 + v * .88 - (0, 0, 1.2), 1.3, .03, Mat("lino", "gravats", .3, (.16, .16, .16)), pas=2.5)
    for d in (22, 50, 74):       # piles
        p = a + u * d
        for s in (-1, 1):
            M.poutre((p[0], -.2, p[2] + s * 3.6), (p[0], p[1] - .2, p[2] + s * 1.8), .5, .6, ACIER, (1, 0, 0), 3, ipn=True)
        for k in range(1, int(p[1] / 5) + 1):
            y = k * 5
            if y < p[1] - 1:
                e = 3.6 - 1.8 * y / p[1]
                M.poutre((p[0], y, p[2] - e), (p[0], y, p[2] + e), .25, .25, ACIER, pas=4)
    # tour de chargement
    x0, x1, z0, z1 = -160, -148, -46, -32
    salle(M, x0, x1, z0, z1, 0, 16, t, ti, .15, [(-154, 5.6, 5, 4)], [(-154, -.1, 6, 5), (-154, 9, 5, 4)], [(-39, 6, 5, 3.8)], [(-39, 7, 6, 5)])
    M.dalle(box(x0, z0, x1, z1).difference(box(-157, -43, -151, -37)), 5.9, .2, GRILLE, Mat("rouille"), "rouille")
    M.dalle(box(x0, z0, x1, z1).difference(breche(-155, -40, 3, 3, al)), 16, .2, t, ti, "rouille")
    M.calque((-154, 13.6, z1 + .1), (0, 0, 1), 8, 2.2, "tag_crew")
    M.lampe((-154, 13, -39), (1.8, .9, .3), .1, 16)
    # tas de charbon
    for x, z, r, h in ((-138, -8, 17, 8.5), (-150, 24, 14, 7), (-112, 44, 13, 6)):
        M.tour((x, -.2, z), [(r * (1 - t) ** .9 + .2, h * t + .2 * math.sin(t * 9)) for t in np.linspace(0, 1, 9)], Mat("gravats", "roche", .3, (.13, .13, .15)), 26)


def pylone(M, x, z, h=34, r=0.0):
    a = Mat("metal", "rouille", .35, (.62, .66, .66))
    c, s = math.cos(r), math.sin(r)
    def P(u, y, w):
        return (x + u * c - w * s, y, z + u * s + w * c)
    ys = np.linspace(0, h, 9)
    e = [3.2 * (1 - y / h) ** 1.1 + .45 for y in ys]
    for i in range(8):
        for u, w in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
            M.poutre(P(u * e[i], ys[i], w * e[i]), P(u * e[i + 1], ys[i + 1], w * e[i + 1]), .16, .16, a, (1, 0, 0), 9)
        for u, w, uu, ww in ((-1, -1, 1, -1), (1, -1, 1, 1), (1, 1, -1, 1), (-1, 1, -1, -1)):
            M.poutre(P(u * e[i], ys[i], w * e[i]), P(uu * e[i + 1], ys[i + 1], ww * e[i + 1]), .08, .08, a, (1, 0, 0), 9)
    for y, l in ((h * .72, 7.5), (h * .86, 6), (h, 4.5)):
        for s_ in (-1, 1):
            M.poutre(P(0, y + .7, 0), P(s_ * l, y, 0), .14, .14, a, pas=9)
            M.poutre(P(0, y - .5, 0), P(s_ * l, y, 0), .14, .14, a, pas=9)
            M.tube([P(s_ * l, y, 0), P(s_ * l, y - 1.6, 0)], .12, Mat("metal", t=(.35, .2, .15)), 6, pas=9)


def dehors(M, mods):
    al = M.al
    bat = [box(-HX, -HZ, HX, HZ), box(-CX, CZ0, CX, -HZ), box(-102, -13, -HX, 13), box(-160, -46, -148, -32)] + [Point(x, z).buffer(profil(0, 88) + 3.2, 24) for x, z in TOURS]
    trou = unary_union(bat + [box(-34, 11.6, -26, 16.4)])
    plat = box(-168, -130, 192, 70).difference(trou)
    voie = unary_union([box(-104, 24, 108, 34), box(84, -110, 100, 60), LineString([(0, -60), (0, -93)]).buffer(5), box(-168, -30, -104, -22), box(-112, -30, -104, 60)]).difference(trou)
    pierre = Point(CHEM).buffer(7.5)
    M.dalle(plat.difference(voie), -.1, 0, Mat("gravats", "herbe", .52, e=.7), None, None, dens=1.6)
    M.dalle(plat.intersection(voie).difference(pierre), -.08, 0, Mat("asphalte", "herbe", .30), None, None, dens=2.0)
    M.dalle(pierre, 0, 0, Mat("beton_sol", "gravats", .5), None, None, dens=3)
    def haut(x, z):
        c = math.hypot(max(abs(x - 12) - 180, 0), max(abs(z + 30) - 100, 0))
        return -.1 + .0035 * c ** 1.6 + (math.sin(x * .04) + math.cos(z * .05)) * min(1, c / 30) * 2
    g = 18
    xs, zs = np.arange(-168 - g * 8, 192 + g * 8 + 1, g), np.arange(-130 - g * 8, 70 + g * 9, g)
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            a, b, c, d = xs[i], xs[i + 1], zs[j], zs[j + 1]
            if a >= -168.1 and b <= 192.1 and c >= -130.1 and d <= 70.1:
                continue
            p = lambda x, z: (x, haut(x, z), z)
            M.quad(p(a, d), p(b, d), p(b, c), p(a, c), Mat("herbe", "feuilles", .5, (.9, .82, .7)), 9)
    # champ de tours lointaines d'arbres
    for _ in range(330):
        x, z = al.uniform(-300, 330), al.uniform(-265, 215)
        c = math.hypot(max(abs(x - 12) - 184, 0), max(abs(z + 30) - 104, 0))
        if c > 6:
            M.pose(mods["loin"][al.integers(3)] if c > 24 or al.random() < .6 else mods["bouleau"][al.integers(3)], (x, haut(x, z) - .3, z), al.uniform(0, 6), al.uniform(.8, 1.2))
    zone = trou.buffer(2).union(voie.buffer(.5))
    for _ in range(26):
        x, z = al.uniform(-160, 110), al.uniform(-126, 66)
        if not zone.contains(Point(x, z)) and math.hypot(x + 138, z + 8) > 20:
            M.pose(mods["bouleau"][al.integers(3)], (x, -.1, z), al.uniform(0, 6), al.uniform(.6, 1.0))
    n = 0
    while n < 4600:
        x, z = al.uniform(-166, 190), al.uniform(-128, 68)
        if zone.contains(Point(x, z)) and (trou.contains(Point(x, z)) or al.random() < .9):
            continue
        s = al.uniform(.8, 1.1)
        M.touffe((x, -.12, z), al.uniform(.6, 1.5), ("herbe_seche", "herbe_seche", "herbe", "fougere")[al.integers(4)], teinte=(s, s * .95, s * .85))
        n += 1
    # poste électrique au sud-ouest
    for i, x in enumerate((-86, -66, -46)):
        tr = Mat("metal", "rouille", .4, (.5, .56, .54))
        z = 48
        M.boite((x, 2.4, z), (6.5, 4, 3.4), tr, pas=1.6)
        for s in (-1, 1):
            for k in range(9):
                M.boite((x - 2.8 + k * .7, 2.4, z + s * 2.2), (.16, 3.4, .9), tr, pas=9)
        M.tube([(x - 2.4, 5.2, z), (x + 2.4, 5.2, z)], .55, tr, 12, bouts=True)
        for k in (-2, 0, 2):
            M.tube([(x + k, 4.4, z - .9), (x + k, 6.6, z - 1.3)], .16, Mat("metal", t=(.4, .22, .16)), 8, pas=.6)
            M.tube([(x + k, 6.6, z - 1.3), (x + k, 10.5, z + 6)], .03, Mat("metal", t=(.15, .15, .15)), 4, pas=9, collision=False)
        for s in (-1, 1):
            M.poutre((x + s * 7, 0, z + 6), (x + s * 7, 11, z + 6), .4, .4, GRIS, (0, 0, 1), 4)
        M.poutre((x - 7, 10.6, z + 6), (x + 7, 10.6, z + 6), .4, .5, GRIS, pas=4)
        M.calque((x, 2.6, z - 1.72 - .02), (0, 0, -1), 2, .5, "panneaux", case=(1 / 3, .25, 1 / 3, .25))
    for x, z in ((-20, 56), (48, 58), (112, 62), (-134, 60)):
        pylone(M, x, z, 34, math.pi / 2)
    for a, b in ((-134, -20), (-20, 48), (48, 112)):
        for y, l in ((34 * .72, 7.5), (34 * .86, 6)):
            for s in (-1, 1):
                za, zb = 58 + s * l, 58 + s * l
                pts = [(a + (b - a) * t, y - 1.6 - 14 * t * (1 - t) * abs(b - a) / 114, za) for t in np.linspace(0, 1, 13)]
                M.tube(pts, .035, Mat("metal", t=(.12, .12, .12)), 4, pas=30, collision=False)
    # wagons, voie ferrée, épaves
    for z in (28, 30.0):
        M.poutre((-104, .02, z - .7), (108, .02, z - .7), .08, .14, Mat("rouille", "metal", .4), pas=12)
    for i, x in enumerate((-60, -45, 34, 60)):
        w = Mat("metal", "rouille", .6, ((.42, .30, .24), (.36, .42, .44))[i % 2])
        z = 29
        for s in (-1, 1):
            M.boite((x, 2.0, z + s * 1.4), (11, 2.2, .1), w, pas=1.8)
        M.boite((x, 1.0, z), (11, .16, 2.9), w, pas=1.8)
        if i != 2:
            for s in (-1, 1):
                M.boite((x + s * 5.5, 2.0, z), (.1, 2.2, 2.8), w, pas=1.8)
        for d in (-4, -2.6, 2.6, 4):
            for s in (-1, 1):
                M.tube([(x + d, .48, z + s * .75), (x + d, .48, z + s * .88)], .46, Mat("rouille"), 14, bouts=True, pas=9)
    for _ in range(14):
        x, z = al.uniform(-100, 100), al.choice((22, 38, 42))
        M.pose([mods["tonneau"], mods["caisse"], mods["palette"], mods["tas"][1]][al.integers(4)], (x, -.1, z), al.uniform(0, 6))
    F.pan_lierre(M, (-40, 10.6, HZ + .3), (1, 0, 0), 16, 8, (0, 0, 1))
    F.pan_lierre(M, (52, 10.6, HZ + .3), (1, 0, 0), 12, 7, (0, 0, 1))
    F.pan_lierre(M, (-102.2, 20, 0), (0, 0, 1), 14, 9, (-1, 0, 0))
    M.calque((24, 5.5, HZ + .27), (0, 0, 1), 9, 4.4, "tag_nox")
