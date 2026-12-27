"""Carte 1 : le sanatorium des Hauts-Sapins, au soleil du matin.

Grand corps de six étages (140 m), hall sous verrière, aile effondrée à l'est, sous-sol inondé,
aile ouest avec théâtre, bains à l'est, chapelle, serre et chaufferie avec sa cheminée au nord."""
import math
import numpy as np
from shapely.geometry import LineString, Point, Polygon, box
from shapely.ops import unary_union
import meubles as F
from kit import Mat, Monde, arche, breche, creneaux, norme, rect, rot

E = 4.2          # hauteur d'étage
EP = .3          # épaisseur des dalles
NIV = 6
HALL = 10.0      # demi-largeur du hall
TEINTES = [((.80, .66, .42), (.93, .88, .76)), ((.46, .66, .56), (.90, .91, .84)), ((.46, .62, .74), (.90, .91, .90)),
           ((.80, .56, .52), (.93, .89, .83)), ((.82, .74, .44), (.94, .92, .82)), ((.58, .62, .62), (.88, .89, .87))]
FACADE = Mat("peinture", "platre", .40, (.93, .86, .72))
BETON = Mat("beton", "mousse", .18)
PLAF = Mat("peinture", "platre", .34, (.95, .94, .9))


def batir():
    M = Monde(11)
    al = M.al
    M.bloc_y = E
    mods = modeles(M)
    # ce qu'on retire des dalles et des cloisons
    trous_dalle = {k: [box(-HALL, -9, HALL, 9)] for k in range(NIV + 1)}
    asc = box(10.6, -8.6, 13.4, -5.8)
    for k in range(NIV + 1):
        trous_dalle[k].append(asc)
    # raccourcis verticaux
    passages = [(-52, 5.4, 1, 1.5), (-52, 5.4, 2, 1.5), (-33, -5.2, 2, 1.3), (-33, -5.2, 3, 1.4), (-33, -5.2, 4, 1.3), (-62, -5.3, 4, 1.4), (-62, -5.3, 5, 1.5),
                (27, 5.2, 1, 1.4), (27, 5.2, 2, 1.4), (33, -5.3, 3, 1.4), (33, -5.3, 4, 1.5), (-22, 5.3, 5, 1.6), (-22, 5.3, 6, 1.9), (21, -5.3, 0, 1.5), (-43, .0, 0, 1.3), (-43, 0, 1, 1.1)]
    for x, z, k, r in passages:
        b = breche(x, z, r, r * al.uniform(.85, 1.1), al)
        trous_dalle[k].append(b)
        c = np.asarray(b.exterior.coords)
        for a, d in zip(c[:-1:2], c[1::2]):
            F.ferrailles(M, (a[0], k * E - .15, a[1]), (d[0], k * E - .15, d[1]), 1)
        if k > 0:
            M.pose(mods["tas"][k % 3], (x + al.uniform(-.6, .6), (k - 1) * E, z), al.uniform(0, 6), .8)
    # l'effondrement : un gouffre qui descend du toit jusqu'au premier, de plus en plus étroit
    for k in range(1, NIV + 1):
        r = 2.6 + k * 1.05
        trous_dalle[k].append(creneaux(breche(52 + k * .4, 1.5, r * 1.15, r * .95, al, 22, .2), al, .7, .16))
    gouffre = {k: trous_dalle[k][-1] for k in range(1, NIV + 1)}

    corps = box(-70, -9, 70, 9)
    for k in range(NIV + 1):
        p = corps.difference(unary_union(trous_dalle[k]))
        y = k * E
        if k == NIV:
            M.dalle(p, y, EP, Mat("beton_sol", "mousse", .62), PLAF, "beton")
        else:
            couloir = p.intersection(box(-70, -1.7, 70, 1.7))
            sud, nord = p.intersection(box(-70, 1.7, 70, 9)), p.intersection(box(-70, -9, 70, -1.7))
            sols = [Mat("damier", "gravats", .45), Mat("lino", "gravats", .42, (.62, .72, .62)), Mat("lino", "gravats", .5, (.72, .66, .56)),
                    Mat("damier", "gravats", .5), Mat("lino", "feuilles", .42, (.66, .70, .74)), Mat("beton_sol", "mousse", .5)]
            sal = Mat("parquet", "gravats", .42) if k in (1, 2, 3) else Mat("lino", "gravats", .5, (.76, .62, .5))
            M.dalle(couloir, y, EP, sols[k], None, "beton")
            M.dalle(sud, y, EP, sal, None, "beton")
            M.dalle(nord, y, EP, Mat("carrelage", "gravats", .5, (.86, .92, .88)) if k in (0, 2) else sal, None, "beton")
            M.dalle(p, y, EP, None, PLAF if k else Mat("beton", "mousse", .3), None)
        if k in gouffre:
            c = np.asarray(gouffre[k].exterior.coords)
            for a, d in zip(c[:-1:2], c[1::2]):
                F.ferrailles(M, (a[0], y - .15, a[1]), (d[0], y - .15, d[1]), 2, 1.1)
    niveau_courant(M, mods, gouffre)
    hall(M, mods)
    facades(M, mods, gouffre)
    sous_sol(M, mods, trous_dalle[0])
    toit(M, mods)
    aile_ouest(M, mods)
    bains(M, mods)
    chapelle(M, mods)
    chaufferie(M, mods)
    serre(M, mods)
    parc(M, mods)
    jeu(M)
    amb = dict(nom="sanatorium", clarte=1.12, titre="Les Hauts-Sapins", soleil=[.52, .50, .69], couleur_soleil=[5.0, 4.0, 2.8], zenith=[.30, .47, .74], horizon=[.98, .86, .68],
               sol=[.16, .15, .10], lueur=[1.4, .95, .55], douceur=.014, vol_min=[-128, -8.4, -96], vol_max=[128, 50.4, 96], vol_pas=1.05, vis_pas=8.4, vis_rayons=26000,
               bloc=[16, 4.2, 16], coeur=[[-110, -80], [110, 80]], brume=[.014, 3.0], limite=[[-150, -8, -125], [150, 85, 125]])
    amb["vol_max"] = [-128 + 1.05 * 244, -8.4 + 1.05 * 56, -96 + 1.05 * 184]
    return M, amb


def modeles(M):
    d = {n: M.modele(f) for n, f in dict(chaise=F.chaise, bureau=F.bureau, armoire=F.armoire, casiers=F.casiers, baignoire=F.baignoire,
         lavabo=F.lavabo, radiateur=F.radiateur, fauteuil=F.fauteuil_roulant, table_op=F.table_op, scialytique=F.scialytique, suspension=F.suspension,
         neon=F.neon_plafond, lustre=F.lustre, piano=F.piano, banc=F.banc_eglise, tonneau=F.tonneau, caisse=F.caisse, palette=F.palette, chariot=F.chariot,
         vanne=F.vanne, chaudiere=F.chaudiere, cuve=F.cuve, pompe=F.pompe).items()}
    d["lit"] = [M.modele(F.lit, c) for c in ((.86, .88, .84), (.62, .74, .68), (.8, .76, .66))]
    d["etagere"] = [M.modele(F.etagere) for _ in range(3)]
    d["rideau"] = [M.modele(F.rideau, 3.0, 2.7) for _ in range(4)]
    d["tas"] = [M.modele(F.tas, 1.4, .55, 34) for _ in range(3)]
    d["grand_tas"] = [M.modele(F.tas, 3.6, 1.7, 110) for _ in range(2)]
    d["f_sud"] = [M.modele(F.fenetre, 3.2, 2.7, 2, 3, None, p) for p in (.75, .6, .5, .35, .2)]
    d["f_nord"] = [M.modele(F.fenetre, 2.2, 2.1, 2, 2, None, p) for p in (.85, .7, .5, .3)]
    d["sapin"] = [M.modele(F.sapin, h) for h in (11, 14, 17, 20)]
    d["loin"] = [M.modele(F.sapin_loin, h) for h in (13, 17, 21)]
    d["bouleau"] = [M.modele(F.bouleau, h) for h in (6, 8, 10)]
    d["mort"] = [M.modele(F.arbre_mort, h) for h in (5, 7)]
    return d


def porte(x, l=1.45, h=2.5):
    return rect(x - l / 2, -.01, l, h + .01)


def niveau_courant(M, mods, gouffre):
    al = M.al
    BLEU = Mat("carrelage", "platre", .35, (.72, .86, .84))
    for k in range(NIV):
        y, y1 = k * E, (k + 1) * E - EP
        bas, haut = TEINTES[k]
        us = .20 + .055 * k
        mb, mh = Mat("peinture", "platre", us, bas), Mat("peinture", "platre", us, haut)
        trou = gouffre.get(k + 1)
        def garde(x, z, marge=.6):
            return trou is None or not trou.buffer(marge).contains(Point(x, z))
        for cote in (1, -1):
            # murs du couloir, par tronçons de part et d'autre du hall
            for xa, xb in ((-70, -HALL), (HALL, 70)):
                tr = []
                for i in range(12):
                    xm = 2.5 + i * 5
                    r = al.random()
                    if r < .80:
                        tr.append(porte(xm + al.uniform(-1, 1)))
                    elif r < .92:
                        tr.append(breche(xm, 1.5, 1.35, 1.25, al))
                    if al.random() < .22:
                        tr.append(rect(xm + 1.75 - .5, 2.75, 1.0, .75))
                if trou is not None and xa > 0:
                    cx = 52 - 10 + k * .4
                    tr.append(breche(cx, 1.8, 2.6 + k * .9, 2.8, al, 26, .22))
                z = cote * 1.7
                a, b = ((xa, z), (xb, z)) if cote < 0 else ((xb, z), (xa, z))
                if cote > 0:
                    L = xb - xa
                    from shapely import affinity
                    tr = [affinity.translate(affinity.scale(t, -1, 1, origin=(0, 0)), L, 0) for t in tr]
                M.mur(a, b, y, y1, .2, tr, mh, mh, "platre", plinthe=(1.35, mb))
            # cloisons
            for i in range(29):
                x = -70 + i * 5
                if abs(x) < HALL + .1 or i in (0, 28):
                    if abs(abs(x) - HALL) > .1:
                        continue
                r = al.random()
                if r < .28 and abs(x) > HALL + .1:
                    continue  # grande chambre double
                L = 7.2 - .12
                tr = []
                if r > .72:
                    tr.append(breche(L / 2 + al.uniform(-1.2, 1.2), 1.55, al.uniform(.95, 1.4), al.uniform(.9, 1.35), al))
                elif r > .55:
                    tr.append(porte(L / 2 + al.uniform(-1, 1), 1.3))
                if trou is not None and 42 < x < 62:
                    d = 5.5 + k * .8 - abs(x - 52)
                    if d > 0:
                        tr.append(breche(L / 2 - 1.5, 2, d * .62, 2.6, al, 24, .22))
                if abs(abs(x) - HALL) < .1:
                    tr = [rect(L / 2 - 1.5, -.01, 3.0, 2.9)]
                za, zb = (1.8, 8.85) if cote > 0 else (-8.85, -1.8)
                salle = BLEU if (cote < 0 and k in (0, 2)) else Mat("peinture", "platre", us, tuple(al.uniform(.72, .95, 3) * np.array(haut)))
                M.mur((x, zb), (x, za), y, y1, .16, tr, salle, salle, "platre")
            # salles
            for i in range(28):
                x = -67.5 + i * 5
                if abs(x) < HALL or (cote < 0 and 10 < x < 14):
                    continue
                z = cote * 5.4
                if cote > 0:
                    salle_sud(M, mods, x, y, z, k, garde)
                else:
                    salle_nord(M, mods, x, y, z, k, garde)
        # couloir : gaines, lampes, objets oubliés
        for x in np.arange(-67, 68, 5.0):
            if abs(x) < HALL + 1:
                continue
            if garde(x, 0) and al.random() < .7:
                M.pose(mods["neon"] if k in (0, 2, 5) else mods["suspension"], (x, y1, al.uniform(-.2, .2)), 0 if al.random() < .8 else .4)
            r = al.random()
            if not garde(x, 0, 1.5) or Point(x, 0).distance(Point(-43, 0)) < 3 and k < 2:
                continue
            if r < .16:
                M.pose(mods["fauteuil"], (x, y, al.uniform(-.9, .9)), al.uniform(0, 6))
            elif r < .3:
                M.pose(mods["chariot"], (x, y, al.choice((-1.1, 1.1))), al.uniform(-.3, .3) + 0)
            elif r < .44:
                M.pose(mods["tas"][al.integers(3)], (x, y, al.uniform(-.7, .7)), al.uniform(0, 6), al.uniform(.5, .9))
            elif r < .56:
                M.pose(mods["chaise"], (x, y, al.choice((-1.2, 1.2))), al.uniform(0, 6))
            elif r < .72:
                M.calque((x, y, 0), (0, 1, 0), 2.4, 2.4, "papiers" if al.random() < .5 else "feuilles", haut=(1, 0, 0), r=al.uniform(0, 6))
        for s in (-1, 1):
            for xa, xb in ((-70, -HALL - .2), (HALL + .2, 40 if k else 70)):
                M.tube([(xa, y1 - .22, s * 1.42), (xb, y1 - .22, s * 1.42)], .055 if s > 0 else .08, Mat("metal", "rouille", .55, (.8, .8, .74)), 7, pas=3.0, collision=False)
        # inscriptions du couloir
        for x, nom, l, h in ((-15, "chiffres", 0, 0), (15, "chiffres", 0, 0)):
            M.calque((x, y + 2.0, 1.59), (0, 0, -1), 1.1, 1.3, "chiffres", case=((k + 1) % 5 / 5, (k + 1) // 5 * .5, .2, .5), opacite=.85)


def salle_sud(M, mods, x, y, z, k, garde):
    al = M.al
    if garde(x, 7.2) and al.random() < .8:
        M.pose(mods["radiateur"], (x + 2.0, y, 8.72), math.pi)
    if al.random() < .55:
        M.pose(mods["rideau"][al.integers(4)], (x, y + .75, 8.55), 0)
    r = al.random()
    if r < .5:
        for s in (-1, 1):
            if garde(x + s * 1.5, 4.5, 1.4) and al.random() < .85:
                M.pose(mods["lit"][k % 3], (x + s * 1.75 + al.normal(0, .12), y, 4.4 + al.normal(0, .5)), al.normal(0, .15) if al.random() < .8 else al.uniform(0, 6))
        if garde(x, 7, 1):
            M.pose(mods["chaise"], (x + al.uniform(-1, 1), y, 6.8), al.uniform(0, 6))
    elif r < .68:
        if garde(x, 5, 1.5):
            M.pose(mods["bureau"], (x, y, 5.2), al.normal(0, .3))
            M.pose(mods["chaise"], (x + .3, y, 6.2), al.uniform(2, 4))
        if garde(x + 1.6, 2.3, 1):
            M.pose(mods["etagere"][al.integers(3)], (x + 1.5, y, 2.15), 0)
        M.calque((x, y, 5), (0, 1, 0), 3, 3, "papiers", haut=(1, 0, 0), r=al.uniform(0, 6))
    elif r < .84:
        if garde(x, 5, 2):
            M.pose(mods["tas"][al.integers(3)], (x + al.uniform(-1, 1), y, 5 + al.uniform(-1.5, 1.5)), al.uniform(0, 6), al.uniform(.8, 1.3))
    if al.random() < .55 and garde(x - 1.7, 2.3, 1):
        M.pose(mods["armoire"], (x - 1.75, y, 2.12), 0)
    if k == 5 and garde(x, 7):
        for _ in range(3):
            M.touffe((x + al.uniform(-2, 2), y, al.uniform(5, 8.4)), al.uniform(.5, .9), "fougere", vent=.5)
    if al.random() < .35:
        M.calque((x + al.uniform(-1.5, 1.5), y, z + al.uniform(-1, 2)), (0, 1, 0), 2.6, 2.6, "feuilles", haut=(1, 0, 0), r=al.uniform(0, 6))


def salle_nord(M, mods, x, y, z, k, garde):
    al = M.al
    r = al.random()
    if k in (0, 2):
        if x == -27.5 and k == 2:
            M.pose(mods["table_op"], (x, y, -5.4), .3)
            M.pose(mods["scialytique"], (x, y + E - EP, -5.2))
            M.pose(mods["chariot"], (x + 1.6, y, -4.2), .7)
            M.calque((x, y + 2.9, -1.58 + 0), (0, 0, 1), 1.6, .4, "panneaux", case=(0, .25, 1 / 3, .25))
            return
        if r < .45:
            for i in range(3):
                if garde(x - 1.6 + i * 1.6, -5, .8):
                    M.pose(mods["baignoire"], (x - 1.6 + i * 1.6, y, -4.9 + al.normal(0, .1)), al.normal(0, .06))
        elif r < .8:
            for i in range(4):
                M.pose(mods["lavabo"], (x - 1.8 + i * 1.2, y, -8.8), 0)
            if garde(x, -4):
                M.pose(mods["casiers"], (x, y, -2.15), math.pi)
        else:
            M.pose(mods["etagere"][al.integers(3)], (x, y, -2.2), math.pi)
    else:
        if r < .4 and garde(x, -5, 2):
            M.pose(mods["lit"][(k + 1) % 3], (x - 1.6, y, -6.2), al.normal(0, .2))
            M.pose(mods["armoire"], (x + 1.7, y, -2.15), math.pi)
        elif r < .65 and garde(x, -5, 2):
            M.pose(mods["casiers"], (x - .5, y, -8.55), 0)
            M.pose(mods["fauteuil"], (x + 1, y, -5), al.uniform(0, 6))
        elif r < .8 and garde(x, -5, 2):
            M.pose(mods["etagere"][al.integers(3)], (x - 1, y, -8.5), 0)
            M.pose(mods["bureau"], (x + .8, y, -5), al.uniform(0, 6))
    if al.random() < .4:
        M.pose(mods["radiateur"], (x + 1.8, y, -8.72), 0)


def hall(M, mods):
    """Hall de 20 x 18 m, ouvert du sous-sol à la verrière, galeries et grand escalier."""
    al = M.al
    H = NIV * E
    mur = Mat("peinture", "platre", .45, (.90, .84, .70))
    bas = Mat("peinture", "platre", .4, (.50, .62, .56))
    for k in range(NIV):
        y, y1 = k * E, (k + 1) * E - EP
        # galerie de 2,4 m sur les quatre côtés
        if k > 0:
            tour = box(-HALL, -9, HALL, 9).difference(box(-HALL + 2.4, -6.6, HALL - 2.4, 6.6))
            if k in (3, 5):
                tour = tour.difference(breche(HALL - 1, 5.5, 2.4, 2.6, al))
            if k == 4:
                tour = tour.difference(breche(-HALL + 1, -4.5, 2.2, 2.8, al))
            M.dalle(tour, y, .28, Mat("terrazzo", "gravats", .4), PLAF, "platre")
            c = [(-7.6, -6.6), (7.6, -6.6), (7.6, 6.6), (-7.6, 6.6)]
            for i in range(4):
                a, b = c[i], c[(i + 1) % 4]
                if (k, i) in ((3, 1), (5, 1), (4, 3)):
                    continue
                F.garde_corps(M, (a[0], y, a[1]), (b[0], y, b[1]), 1.0, F.acier((.22, .28, .27), .45), 1.6, 2, barreaux=True)
        for sx in (-7.6, 7.6):
            for sz in (-6.6, 0, 6.6):
                M.boite((sx, y + (E - .28) / 2, sz), (.5, E - .28, .5), Mat("platre", "beton", .35), pas=1.4, faces="xXzZ")
                M.boite((sx, y + E - .28 - .2, sz), (.8, .4, .8), Mat("platre"), pas=2, faces="xXyzZ")
    # sol du rez-de-chaussée, percé sur le sous-sol
    sol = box(-HALL, -9, HALL, 9).difference(breche(0, .3, 3.1, 2.7, al, 26, .2))
    M.dalle(sol, 0, EP, Mat("damier", "gravats", .42), Mat("beton", "mousse", .4), "beton")
    for a in range(0, 24, 2):
        c, s = math.cos(a * .26), math.sin(a * .26)
        F.ferrailles(M, (c * 3, -.15, .3 + s * 2.6), (c * 3.1, -.15, .5 + s * 2.6), 1, .9)
    # murs nord et sud du hall : grande entrée et vitrail
    for z, cote in ((9, 1), (-9, -1)):
        a, b = ((-HALL, z), (HALL, z)) if cote > 0 else ((HALL, z), (-HALL, z))
        tr = []
        if cote > 0:
            tr += [arche(10, 4.4, 5.2, 15), arche(5, 2.6, 3.7), arche(15, 2.6, 3.7)]
            for k in range(2, NIV):
                tr += [rect(3 + i * 4.8, k * E + .9, 3.4, 2.5) for i in range(3)]
        else:
            tr += [Polygon([(6.4, 6), (13.6, 6), (13.6, 18), (10, 22.5), (6.4, 18)])]
            tr += [arche(10, 3.0, 3.4)]
        M.mur(a, b, 0, H + 1.1, .45, tr, FACADE, mur, "platre")
    # vitrail nord : résille
    for i in range(5):
        x = -3.6 + i * 1.8
        M.poutre((x, 6, -9), (x, 18 + (3.6 - abs(x)) * 1.25, -9), .08, .12, F.acier((.2, .22, .22), .5), (0, 0, 1), 3)
    for i in range(7):
        yv = 6 + i * 2
        M.poutre((-3.6, yv, -9), (3.6, yv, -9), .06, .1, F.acier((.2, .22, .22), .5), pas=3)
    CV = [(1, .55, .3), (.45, .8, 1), (.55, .95, .65), (1, .85, .4), (.9, .5, .7)]
    for i in range(4):
        for j in range(6):
            if al.random() < .55:
                x0 = -3.6 + i * 1.8
                M.carte((x0, 6 + j * 2, -9), (x0 + 1.8, 6 + j * 2, -9), (x0 + 1.8, 8 + j * 2, -9), (x0, 8 + j * 2, -9), ["vitre_sale", "vitre_cassee", "vitre_cassee2"][al.integers(3)], "G", teinte=CV[al.integers(5)], opacite=1.0)
    # murs est et ouest : arcades vers les couloirs déjà posées, linteaux pleins au-dessus
    # escalier d'honneur : deux volées puis de grandes rampes d'étage en étage le long du mur nord
    n = 14
    for k in range(NIV - 1):
        y = k * E
        s = 1 if k % 2 == 0 else -1
        m1 = F.escalier(M, (s * -5.6, y, -7.7), (s, 0), 1.7, E, 26, .30, Mat("terrazzo", "gravats", .35), rampe=True) if k in (0, 1, 2, 4) else None
        if k == 3:  # volée arrachée
            F.escalier(M, (s * -5.6, y, -7.7), (s, 0), 1.7, E * 9 / 26, 9, .30, Mat("terrazzo", "gravats", .5))
    # verrière
    fer = F.acier((.30, .36, .34), .6)
    yv = H + 1.1
    for i in range(11):
        x = -10 + i * 2
        pts = [(x, yv + 3.6 * math.cos(t), 9 * math.sin(t)) for t in np.linspace(-math.pi / 2, math.pi / 2, 13)]
        if i not in (6,):
            M.tube(pts, .07, fer, 5, pas=9)
    for t in np.linspace(-math.pi / 2, math.pi / 2, 9):
        p = (yv + 3.6 * math.cos(t), 9 * math.sin(t))
        M.tube([(-10, *p), (1.5, *p)], .045, fer, 5, pas=4)
        M.tube([(4, *p), (10, *p)], .045, fer, 5, pas=4)
    ts = np.linspace(-math.pi / 2, math.pi / 2, 9)
    for i in range(10):
        for j in range(8):
            if al.random() < .5 and i not in (5, 6):
                x0, p, q = -10 + i * 2, ts[j], ts[j + 1]
                a, b = (yv + 3.6 * math.cos(p), 9 * math.sin(p)), (yv + 3.6 * math.cos(q), 9 * math.sin(q))
                M.carte((x0, *b), (x0 + 2, *b), (x0 + 2, *a), (x0, *a), ["vitre_sale", "vitre_cassee", "vitre_cassee2"][al.integers(3)], "G", opacite=1)
    M.pose(mods["lustre"], (0, H - 2.5, 0), 0, 1.35)
    M.tube([(0, H + 4.6, 0), (0, H - 2.5, 0)], .02, Mat("metal", t=(.2, .2, .2)), 4, pas=9, collision=False)
    M.pose(mods["piano"], (-5.2, 0, 5.2), 2.4)
    for i in range(5):
        M.pose(mods["chaise"], (al.uniform(-7, 7), 0, al.uniform(3.6, 7.5)), al.uniform(0, 6))
    M.pose(mods["grand_tas"][0], (1.0, -E + .0, .6), .5, 1.0)
    M.pose(mods["tas"][1], (6.2, 0, -2.5), 1, 1.4)
    for _ in range(26):
        a = al.uniform(0, 6.28)
        r = al.uniform(3.4, 6)
        M.touffe((math.cos(a) * r, 0, math.sin(a) * r * .85), al.uniform(.4, .9), ["fougere", "herbe"][al.integers(2)], vent=.4)
    b = M.modele(F.bouleau, 7.5)
    M.pose(b, (-3.9, -.1, 1.9))
    # lierre qui descend de la verrière
    for _ in range(30):
        x, z = al.uniform(-9.5, 9.5), al.choice((-1, 1)) * 8.7
        F.pan_lierre(M, (x, H + 1 - al.uniform(0, 1), z), (1, 0, 0), 2.6, al.uniform(2, 6), (0, 0, -np.sign(z)), "lierre" if al.random() < .6 else "lierre_tombe")
    for k in (1, 2, 3, 4, 5):
        for _ in range(7):
            x = al.uniform(-7, 7)
            s = al.choice((-1, 1))
            F.pan_lierre(M, (x, k * E, s * 6.55), (1, 0, 0), 1.6, al.uniform(1, 2.6), (0, 0, -s), "lierre_tombe")
    # la baleine d'Iris, sur le grand mur est
    M.calque((9.86, 13.6, 0), (-1, 0, 0), 7.0, 7.0, "baleine", dec=.03)
    M.mur((HALL - .02, -4.2), (HALL - .02, 4.2), 9.2, 17.6, .1, (), mur, mur, "platre")
    M.calque((-9.86, 6.3, 3.4), (1, 0, 0), 4.5, 2.25, "tag_haut")


def facades(M, mods, gouffre):
    al = M.al
    H = NIV * E
    from shapely import affinity
    for cote in (1, -1):
        z = cote * 9
        for xa, xb in ((-70, -HALL), (HALL, 70)):
            L = xb - xa
            tr = []
            for k in range(NIV):
                for i in range(12):
                    x = 2.5 + i * 5
                    X = xa + x
                    if cote < 0 and 10 < X < 14:
                        continue
                    l, h, s = (3.2, 2.7, .75) if cote > 0 else (2.2, 2.1, 1.1)
                    tr.append(rect(x - l / 2, k * E + s, l, h))
                    zone = cote > 0 and k >= 1 and 44 < X < 62
                    if not zone:
                        fm = mods["f_sud"] if cote > 0 else mods["f_nord"]
                        if al.random() < .82:
                            j = al.integers(len(fm))
                            M.pose(fm[j], (X, k * E + s, z), 0 if cote > 0 else math.pi)
                        if al.random() < .10:
                            M.vitres.append([X, k * E + s + h / 2, z + cote * .06, l - .1, h - .1, 0.0])
                        M.boite((X, k * E + s - .04, z + cote * .28), (l + .3, .08, .28), Mat("platre", "mousse", .5), pas=3, faces="xXyYZz")
            if cote > 0 and xa > 0:  # façade ouverte au droit de l'effondrement
                tr.append(creneaux(breche(43, 14.5, 7.2, 8.2, al, 30, .16), al, .8, .2))
            if cote < 0 and xa < 0:
                tr.append(creneaux(breche(17, 19.3, 3.0, 2.6, al, 22, .2), al, .6, .15))
            a, b = ((xa, z), (xb, z)) if cote > 0 else ((xb, z), (xa, z))
            if cote < 0:
                tr = [affinity.translate(affinity.scale(t, -1, 1, origin=(0, 0)), L, 0) for t in tr]
            interieur = Mat("peinture", "platre", .5, (.9, .88, .8))
            M.mur(a, b, -E, H + 1.0, .35, [affinity.translate(t, 0, E) for t in tr], FACADE, interieur, "platre")
    # pignons
    for x, s in ((-70, -1), (70, 1)):
        tr = [rect(9 - .9, k * E + .2 + E, 1.8, 2.6) for k in range(3 if s < 0 else 2, NIV)] + [rect(9 - 1.2, E - .01, 2.4, 2.9)]
        a, b = ((x, 9), (x, -9)) if s > 0 else ((x, -9), (x, 9))
        M.mur(a, b, -E, H + 1.0, .35, tr, FACADE, Mat("peinture", "platre", .45, (.9, .88, .8)), "platre")
    # bandeaux
    for k in range(1, NIV + 1):
        for xa, xb in ((-70, -HALL), (HALL, 70)):
            M.boite(((xa + xb) / 2, k * E - .1, -9.24), (xb - xa, .22, .16), Mat("platre", "mousse", .4), pas=3, faces="yYz")
    # galeries de cure au sud : dalles, poteaux, garde-corps
    for k in range(1, NIV):
        y = k * E - .02
        for xa, xb in ((-70, -HALL - 1), (HALL + 1, 70)):
            p = box(xa, 9.17, xb, 11.8)
            if xa > 0:
                p = p.difference(creneaux(breche(53, 11.0, 6.5 + k * .3, 3.4, al, 22, .15), al, .7, .2))
            if k in (3, 4) and xa < 0:
                p = p.difference(creneaux(breche(-30 - k * 4, 11.6, 3, 1.9, al), al, .6, .15))
            M.dalle(p, y, .2, Mat("beton_sol", "mousse", .5), Mat("peinture", "platre", .6, (.92, .88, .8)), "platre")
            for x in np.arange(xa, xb + .1, 5.0):
                if p.buffer(.2).contains(Point(min(max(x, xa + .15), xb - .15), 11.55)):
                    xx = min(max(x, xa + .15), xb - .15)
                    if k == 1:
                        M.boite((xx, y - .2 - (E - .2) / 2, 11.55), (.24, E - .2, .24), FACADE, pas=1.6, faces="xXzZ")
                    if k < NIV - 1:
                        M.boite((xx, y + (E - .2) / 2, 11.55), (.24, E - .2, .24), FACADE, pas=1.6, faces="xXzZ")
                    if x + 5 <= xb + .1 and p.buffer(.2).contains(Point(x + 2.5, 11.7)) and p.buffer(.2).contains(Point(x + 4.8, 11.7)) and al.random() < .88:
                        F.garde_corps(M, (xx, y, 11.7), (min(x + 5, xb - .1), y, 11.7), .95, F.acier((.5, .62, .56), .55), 1.6, 2, barreaux=k % 2 == 1, manque=.15)
            for _ in range(5):
                x = al.uniform(xa + 2, xb - 2)
                if p.contains(Point(x, 11)):
                    F.pan_lierre(M, (x, y, 11.86), (1, 0, 0), 3.2, al.uniform(1.4, 3.6), (0, 0, 1))
    # lierre des façades
    for _ in range(90):
        x = al.uniform(-69, 69)
        if abs(x) < 7:
            continue
        s = al.choice((-1, 1))
        h = al.uniform(3, 9)
        F.pan_lierre(M, (x, al.uniform(h * .7, H + .6), s * 9.2), (1, 0, 0), h * al.uniform(.7, 1.1), h, (0, 0, s))
    for x, y, l, h, n in ((-38, 1.9, 5.4, 2.7, "tag_nox"), (24, 2.0, 5, 2.5, "tag_crew"), (-60, 2.0, 4, 2, "tag_silence")):
        M.calque((x, y, -9.18), (0, 0, -1), l, h, n)


def sous_sol(M, mods, trous):
    al = M.al
    y0, y1 = -E, -EP
    d = Mat("beton_sol", "gravats", .35)
    M.dalle(box(-70, -9, 70, 9), y0, .3, d, None, None)
    m1, m2 = Mat("beton", "mousse", .30), Mat("brique", "platre", .45)
    for cote in (1, -1):
        for xa, xb in ((-70, -HALL), (HALL, 70)):
            tr = [arche(2.5 + i * 5, 2.2, 2.6) for i in range(12) if al.random() < .8]
            a, b = ((xa, cote * 2.6), (xb, cote * 2.6))
            if cote > 0:
                a, b = b, a
            M.mur(a, b, y0, y1, .4, tr, m2, m2, "brique")
        for i in range(1, 28):
            x = -70 + i * 5
            if abs(x) < HALL - .1 or al.random() < .35:
                continue
            za, zb = (2.8, 8.8) if cote > 0 else (-8.8, -2.8)
            tr = [arche(3 + al.uniform(-1, 1), 1.9, 2.5)] if al.random() < .7 else []
            M.mur((x, zb), (x, za), y0, y1, .35, tr, m2, m2, "brique")
    # grosses conduites
    for z, y, r, t in ((-1.9, -.85, .28, (.7, .72, .68)), (-1.2, -.75, .16, (.75, .3, .22)), (1.9, -.8, .22, (.5, .56, .5)), (1.4, -.62, .09, (.8, .78, .6))):
        a = Mat("metal", "rouille", .6, t)
        for xa, xb in ((-69, -HALL - .5), (HALL + .5, 69)):
            M.tube([(xa, y, z), (xb, y, z)], r, a, 12, pas=2.5)
            for x in np.arange(xa + 3, xb, 7.5):
                M.tube([(x - .06, y, z), (x + .06, y, z)], r + .06, Mat("rouille"), 12, pas=9, bouts=True)
                if r > .15 and al.random() < .4:
                    M.pose(mods["vanne"], (x + 1, y - .02, z + (.25 if z < 0 else -.25)), 0 if z < 0 else math.pi, .9)
                if al.random() < .5:
                    M.tube([(x + 2, y, z), (x + 2, y - .05, z * 1.35), (x + 2, y0, z * 1.35)], r * .4, a, 8)
    for x in (-58, -40, -21, 24, 42, 60):
        for s in (-1, 1):
            if al.random() < .6:
                M.pose(mods["cuve"] if al.random() < .5 else mods["pompe"], (x + al.uniform(-1, 1), y0, s * 6), al.uniform(0, 6), .8)
            else:
                for _ in range(4):
                    M.pose(mods["tonneau"], (x + al.uniform(-1.5, 1.5), y0, s * 6 + al.uniform(-1.5, 1.5)), 0)
    M.eaux.append(dict(y=y0 + .55, x0=-69.8, z0=-8.8, x1=69.8, z1=8.8, teinte=[.05, .09, .08]))
    for x in (-55, -30, 18, 38, 62):  # dernières veilleuses
        M.boite((x, -.55, 0), (.3, .12, .2), F.acier(), pas=9)
        M.lampe((x, -.75, 0), (1.5, .55, .16) if x != 18 else (.25, 1.0, .8), .1, 13)
        M.repere("veilleuses", x, -.72, 0)
    # tunnel vers la chaufferie : x = 30, z de -9 à -46
    T = Mat("beton", "mousse", .4)
    M.dalle(box(28.2, -46, 31.8, -9), y0, .3, d, None, None)
    M.dalle(box(28.2, -46, 31.8, -9).difference(breche(30, -27, 1.4, 1.5, al)), y0 + 3.4, .3, None, T, None)
    M.mur((28.2, -9), (28.2, -46), y0, y0 + 3.1, .3, (), T, T)
    M.mur((31.8, -46), (31.8, -9), y0, y0 + 3.1, .3, (), T, T)
    for z in np.arange(-44, -9, 3.0):
        M.boite((30, y0 + 3.0, z), (3.6, .2, .25), Mat("beton"), pas=2, faces="yzZ")
    M.tube([(28.6, -1.8, -9), (28.6, -1.8, -46)], .18, Mat("metal", "rouille", .6), 10)
    M.tube([(31.5, -1.6, -9), (31.5, -1.6, -46)], .1, Mat("metal", "rouille", .6), 8)
    M.lampe((30, -1.5, -20), (.25, 1.0, .8), .1, 12)
    M.lampe((30, -1.5, -38), (1.5, .55, .16), .1, 12)
    M.eaux.append(dict(y=y0 + .55, x0=28.3, z0=-46, x1=31.7, z1=-9, teinte=[.05, .09, .08]))


def toit(M, mods):
    al = M.al
    H = NIV * E
    # cheminées, local d'ascenseur, antennes, château d'eau
    for x in (-60, -41, -18, 20, 36, 64):
        z = al.choice((-6, 5.5))
        M.boite((x, H + 1.1, z), (1.6, 2.2, .9), Mat("brique", "mousse", .3), pas=1.2, faces="xXYzZ")
        for s in (-.4, .4):
            M.tube([(x + s, H + 2.2, z), (x + s, H + 2.8, z)], .16, Mat("brique"), 8, bouts=True)
    for (a, b) in (((10.4, -9), (10.4, -5.6)), ((10.4, -5.6), (13.6, -5.6)), ((13.6, -5.6), (13.6, -9)), ((13.6, -9), (10.4, -9))):
        tr = [rect(.7, .2, 1.8, 2.4)] if a[1] == -5.6 and a[0] < 11 else []
        M.mur(b, a, H, H + 3.4, .2, tr, FACADE, Mat("beton"), "platre")
    M.dalle(box(10.2, -9.2, 13.8, -5.4), H + 3.7, .3, Mat("beton_sol", "mousse", .5), Mat("beton"), "platre")
    cage = Mat("beton", "rouille", .2)
    for k in range(-1, NIV):  # cage d'ascenseur
        y, y1 = k * E, (k + 1) * E
        M.mur((13.5, -8.7), (13.5, -5.7), y, y1, .2, (), cage, cage)
        M.mur((10.5, -5.7), (10.5, -8.7), y, y1, .2, (), cage, cage)
        M.mur((10.5, -8.7), (13.5, -8.7), y, y1, .2, (), cage, cage)
        M.mur((13.5, -5.7), (10.5, -5.7), y, y1, .2, [rect(.75, -.01, 1.5, 2.5)], cage, Mat("metal", "rouille", .5, (.5, .58, .54)))
        for x in (10.9, 13.1):
            M.poutre((x, y, -8.3), (x, y1, -8.3), .08, .08, F.acier((.4, .4, .4), .7), (0, 0, 1), 2.5)
    M.tube([(12, H + 3, -7.2), (12, 7, -7.2)], .015, Mat("metal", t=(.2, .2, .2)), 4, collision=False)
    M.boite((12, 5.6, -7.6), (1.9, 2.4, 1.5), F.acier((.5, .55, .5), .6), rot((0, 0, 1), .12), 1.2)
    M.pose(M.modele(F.cuve, 2.4, 3.6, (.62, .55, .46)), (-50, H + 1.6, -4.5))
    for sx in (-1, 1):
        for sz in (-1, 1):
            M.poutre((-50 + sx * 1.6, H, -4.5 + sz * 1.6), (-50 + sx * 1.6, H + 2.2, -4.5 + sz * 1.6), .16, .16, F.acier((.5, .45, .4), .7), (0, 0, 1), 2)
    M.poutre((34, H, 0), (34, H + 11, 0), .14, .14, F.acier((.8, .3, .25), .5), (0, 0, 1), 2)
    for y in range(2, 11, 2):
        M.poutre((33.2, H + y, 0), (34.8, H + y, 0), .05, .05, F.acier(), pas=9)
    for i in range(9):  # chemin technique et gaines
        M.boite((-64 + i * 6, H + .45, 2.2), (5.6, .7, .8), Mat("tole", t=(.9, .9, .88)), pas=2, faces="xXYzZ")
    for _ in range(170):
        x, z = al.uniform(-69, 69), al.uniform(-8.6, 8.6)
        if abs(x) > 11 and not (43 < x < 63):
            M.touffe((x, H - .02, z), al.uniform(.4, 1.0), ["herbe_seche", "herbe", "fougere"][al.integers(3)], vent=1)
    for x, z in ((-28, 4), (24, -5), (-66, 6)):
        M.pose(mods["bouleau"][0], (x, H - .1, z), al.uniform(0, 6), .7)


def aile_ouest(M, mods):
    """Aile de trois niveaux : théâtre au rez-de-chaussée et premier, dortoir au-dessus."""
    al = M.al
    x0, x1, z0, z1 = -88, -70, -9, 46
    H = 3 * E
    T = Mat("peinture", "platre", .45, (.62, .30, .28))
    # murs : fenêtres hautes à l'ouest et à l'est, portique au sud
    def fen(L, dec=0):
        t = []
        for i in range(int((L - 2) // 6)):
            x = 4 + i * 6
            t.append(Polygon([(x - 1.1, 1.4), (x + 1.1, 1.4), (x + 1.1, 5.4), (x + .8, 6.1), (x, 6.5), (x - .8, 6.1), (x - 1.1, 5.4)]))
            t.append(rect(x - 1.3, 2 * E + .9, 2.6, 2.3))
        return t
    M.mur((x0, z0), (x0, z1), 0, H + .8, .35, fen(55), FACADE, T)
    M.mur((x1, z1), (x1, 9.2), 0, H + .8, .35, fen(z1 - 9.2), FACADE, T)
    M.mur((x1, 9.2), (x1, z0), E * 1.0 - E, H + .8, .1, [rect(6, -.01, 6, 3), rect(6, 2 * E + .1, 6, 3), rect(7.0, E + .2, 4, 2.7)], T, T)
    M.mur((x0, z1), (x1, z1), 0, H + .8, .35, [arche(9, 3.6, 4.6), rect(3, 2 * E + .9, 2.6, 2.3), rect(12.4, 2 * E + .9, 2.6, 2.3), rect(7.2, 2 * E + .6, 3.6, 2.8)], FACADE, T)
    M.mur((x1, z0), (x0, z0), 0, H + .8, .35, [rect(7, .9, 4, 3)], FACADE, T)
    M.dalle(box(x0, z0, x1, z1), 0, .3, Mat("parquet", "gravats", .42), None, None)
    pl = box(x0, z0, x1, z1).difference(unary_union([creneaux(breche(-79, 18, 3.6, 4.4, al, 22, .2), al, .6, .15), breche(-75, -4, 1.5, 1.6, al)]))
    M.dalle(pl, 2 * E, .35, Mat("parquet", "gravats", .5), Mat("platre", "planches", .3), "beton")
    to = box(x0, z0, x1, z1).difference(unary_union([creneaux(breche(-80, 26, 4.4, 5.6, al, 24, .2), al, .7, .2), creneaux(breche(-78, 2, 2.6, 3, al), al, .5, .15)]))
    M.dalle(to, H, .3, Mat("beton_sol", "mousse", .7), PLAF, "beton")
    # scène au nord
    M.boite((-79, .55, -3.5), (17.4, 1.1, 10.5), Mat("planches", t=(.8, .66, .5)), pas=1.5, faces="YZ")
    M.mur((x0 + .2, 1.7), (x1 - .1, 1.7), 1.1, 2 * E - .35, .4, [Polygon([(3, -.01), (14.7, -.01), (14.7, 4.4), (12, 5.6), (8.85, 6.1), (5.7, 5.6), (3, 4.4)])], Mat("platre", "peinture", .4, (.82, .70, .48)), T)
    for s in (-1, 1):
        for i in range(4):
            x = -79 + s * (5.6 - i * 1.0)
            h = 5.6 - i * .4
            M.carte((x - .8, 1.15, 1.35 - i * .08), (x + .8, 1.15, 1.35 - i * .08), (x + .8, 1.1 + h, 1.3), (x - .8, 1.1 + h, 1.3), "rideau", teinte=(.62, .16, .15), vent=.6, vent_haut=False, pas=1.4, normale=(0, 0, 1))
    M.pose(mods["piano"], (-82.5, 1.1, -1), .5)
    M.pose(mods["chaise"], (-81.8, 1.1, .2), 2.8)
    ba = M.modele(F.banc_eglise, 5.6)
    for i in range(11):
        for s in (-1, 1):
            if al.random() < .82 and not (abs(i - 5) < 2 and s > 0 and False):
                M.pose(ba, (-79 + s * 4.3, 0, 9 + i * 1.7), math.pi + al.normal(0, .05 if al.random() < .8 else .35))
    M.pose(mods["grand_tas"][1], (-79, 0, 18), 1, 1.05)
    M.pose(mods["lustre"], (-79, 2 * E - .4, 28), 0, 1.1)
    for z in np.arange(4, 44, 5.5):  # poteaux de balcon
        for x in (x0 + 2.6, x1 - 2.6):
            M.tour((x, 0, z), [(.26, 0), (.2, .25), (.17, 3.4), (.3, 3.75)], Mat("platre", "peinture", .4), 10)
    for x in (x0 + 1.45, x1 - 1.45):
        M.dalle(box(x - 1.25, 3.2, x + 1.25, 45.8), 4.0, .22, Mat("parquet", "gravats", .5), Mat("platre"), "platre")
        s = 1 if x < -79 else -1
        F.garde_corps(M, (x + s * 1.2, 4.0, 3.3), (x + s * 1.2, 4.0, 45.6), .95, Mat("platre", "peinture", .4, (.8, .68, .46)), 2.6, 2, barreaux=True)
    # dortoir
    for i in range(14):
        for x, r in ((-86.2, math.pi / 2), (-71.9, -math.pi / 2)):
            z = 5 + i * 2.8
            if pl.buffer(-1.3).contains(Point(x, z)) and al.random() < .85:
                M.pose(mods["lit"][i % 3], (x, 2 * E, z), r + al.normal(0, .1))
    for z in np.arange(-6, 45, 6):
        M.pose(mods["suspension"], (-79 + al.uniform(-3, 3), H - .3, z))
    M.calque((-87.8, 2 * E + 2.1, 12), (1, 0, 0), 3.4, 1.7, "tag_lumiere")


def bains(M, mods):
    """Hydrothérapie : bassin sous une voûte de béton et de verre."""
    al = M.al
    x0, x1, z0, z1 = 70, 104, -9, 37
    Hm = 7.0
    c1 = Mat("carrelage", "platre", .32, (.66, .86, .88))
    # bassin
    b = box(77, 2, 97, 29)
    M.dalle(box(x0, z0, x1, z1).difference(b), 0, .3, Mat("carrelage", "mousse", .35, (.88, .92, .90)), None, None)
    M.dalle(b, -2.6, .3, Mat("carrelage", "feuilles", .5, (.62, .84, .90)), None, None)
    bl = Mat("carrelage", "mousse", .3, (.56, .80, .90))
    M.mur((77, 29), (77, 2), -2.6, 0, .01, (), Mat("beton"), bl)
    M.mur((97, 2), (97, 29), -2.6, 0, .01, (), Mat("beton"), bl)
    M.mur((77, 2), (97, 2), -2.6, 0, .01, (), bl, Mat("beton"))
    M.mur((97, 29), (77, 29), -2.6, 0, .01, (), bl, Mat("beton"))
    M.eaux.append(dict(y=-1.35, x0=77, z0=2, x1=97, z1=29, teinte=[.05, .13, .12]))
    M.boite((87, -.05, 2.05), (20, .12, .3), Mat("carrelage", t=(.4, .6, .8)), pas=2, faces="YzZ")
    # murs
    gl = [rect(2.2 + i * 4.6, 1.0, 3.6, 5.0) for i in range(9)]
    M.mur((x1, z1), (x1, z0), 0, Hm, .35, gl, FACADE, c1)
    M.mur((x0, z1), (x1, z1), 0, Hm + 6.6, .35, [arche(17, 5.2, 5.6, 15), rect(4, 1, 4, 4.6), rect(26, 1, 4, 4.6), Polygon([(8, 7.2), (26, 7.2), (22, 10.6), (17, 11.8), (12, 10.6)])], FACADE, c1,
          forme=Polygon([(0, 0), (34, 0), (34, 7)] + [(17 + 17 * math.cos(t), 7 + 6.4 * math.sin(t)) for t in np.linspace(.12, math.pi - .12, 15)] + [(0, 7)]))
    M.mur((x1, z0), (x0, z0), 0, Hm + 6.6, .35, [rect(4, 1, 4, 4), rect(24, 1, 6, 4), rect(14, 2, 5, 3.4)], FACADE, c1,
          forme=Polygon([(0, 0), (34, 0), (34, 7)] + [(17 + 17 * math.cos(t), 7 + 6.4 * math.sin(t)) for t in np.linspace(.12, math.pi - .12, 15)] + [(0, 7)]))
    M.mur((x0 + .2, 9), (x0 + .2, z1), 0, Hm, .35, [rect(2.5 + i * 5, 1, 3.4, 5) for i in range(5)], c1, FACADE)
    # voûte : arcs de béton et hourdis troué
    zs = np.arange(z0, z1 + .1, 4.6)
    an = np.linspace(0, math.pi, 17)
    pt = [(87 + 17 * math.cos(t), Hm + 6.4 * math.sin(t)) for t in an]
    for z in zs:
        for (a, b1) in zip(pt[:-1], pt[1:]):
            M.poutre((*a, z), (*b1, z), .35, .55, Mat("beton", "mousse", .25), (0, 0, 1) if False else (0, 1, 0), 3)
    for i, z in enumerate(zs[:-1]):
        for j in range(16):
            r = al.random()
            a, b1 = pt[j], pt[j + 1]
            if 4 <= j <= 11:
                if r < .42:
                    M.carte((*a, z + 4.6), (*a, z), (*b1, z), (*b1, z + 4.6), ["vitre_sale", "vitre_cassee", "vitre_cassee2"][al.integers(3)], "G", opacite=1.0)
                M.poutre((*a, z), (*a, z + 4.6), .07, .1, F.acier((.5, .6, .6), .5), pas=5)
            elif not (r < .1):
                M.quad((*a, z), (*b1, z), (*b1, z + 4.6), (*a, z + 4.6), Mat("peinture", "platre", .5, (.80, .9, .88)), 1.2)
                M.quad((*a, z + 4.6), (*b1, z + 4.6), (*b1, z), (*a, z), Mat("beton", "mousse", .5), 1.6)
    # plongeoir, cabines, échelles
    be = Mat("beton", "peinture", .3)
    M.boite((87, 1.6, 33), (1.2, 3.2, 1.4), be, pas=1.2)
    M.boite((87, 3.3, 30.4), (1.1, .2, 7), be, pas=1.2)
    F.garde_corps(M, (86.5, 3.4, 33.6), (86.5, 3.4, 29.5), .9)
    F.garde_corps(M, (87.5, 3.4, 33.6), (87.5, 3.4, 29.5), .9)
    F.escalier(M, (87, 0, 38.0 - 2.0), (0, -1), .9, 3.3, 11, .2, be, rampe=False)
    for i in range(9):
        z = 11 + i * 2.7
        M.boite((71.8, 1.1, z), (2.2, 2.0, .06), Mat("metal", "rouille", .3, (.42, .66, .70)), pas=1.2)
        if al.random() < .7:
            M.boite((72.9 + .3, 1.1, z + .75), (.04, 1.9, 1.2), Mat("metal", "rouille", .35, (.42, .66, .70)), al.uniform(-1.2, .4), 1.2)
    for x in (78.5, 95.5):
        for s in (-.25, .25):
            M.tube([(x + s, -1.6, 2.2), (x + s, .9, 2.2), (x + s, .9, 1.4), (x + s, 0, 1.4)], .025, F.acier(), 6, pas=9)
    M.pose(mods["grand_tas"][0], (90, -2.6, 20), 2, 1.0)
    for i in range(6):
        M.pose(mods["baignoire"], (99.5, 0, 5 + i * 2.6), math.pi / 2 + al.normal(0, .1))
    M.calque((x0 + .42, 4.0, 21.9), (1, 0, 0), 1.5, 1.5, "oeil")
    M.calque((87, -1.2, 28.98), (0, 0, -1), 8, 2.4, "tag_echo") if False else None
    for _ in range(60):
        x, z = al.uniform(71, 103), al.uniform(-8, 36)
        if not (76.5 < x < 97.5 and 1.5 < z < 29.5):
            M.touffe((x, 0, z), al.uniform(.4, 1.0), ["fougere", "herbe"][al.integers(2)], vent=.5)
    for _ in range(22):
        z = al.uniform(-8, 36)
        t = al.uniform(.9, 2.2)
        F.pan_lierre(M, (87 + 17 * math.cos(t), Hm + 6.4 * math.sin(t) - .3, z), (0, 0, 1), 2, al.uniform(1.5, 4.5), (1, 0, 0), "lierre_tombe")
    M.calque((69.75, 3.6, 0), (-1, 0, 0), 1.8, .45, "panneaux", case=(1 / 3, 0, 1 / 3, .25))


def chapelle(M, mods):
    al = M.al
    x0, x1, z0, z1 = -52, -36, -66, -34
    pi = Mat("roche", "platre", .3, (1.25, 1.18, 1.05), 1.6)
    inn = Mat("platre", "peinture", .3, (.80, .78, .66))
    H = 9.5
    def ogive(x, y, l, h):
        return Polygon([(x - l / 2, y), (x + l / 2, y), (x + l / 2, y + h * .62), (x + l * .32, y + h * .82), (x, y + h), (x - l * .32, y + h * .82), (x - l / 2, y + h * .62)])
    lat = [ogive(3.5 + i * 5, 2.2, 1.9, 5.8) for i in range(6)]
    M.mur((x0, z0), (x0, z1), 0, H, .6, lat, pi, inn, "roche")
    M.mur((x1, z1), (x1, z0), 0, H, .6, lat[:4] + [creneaux(breche(26, 5, 3.4, 4.4, al, 22, .2), al, .6, .2)], pi, inn, "roche")
    pig = Polygon([(0, 0), (16, 0), (16, H), (8, H + 8.5), (0, H)])
    M.mur((x0, z1), (x1, z1), 0, 20, .6, [ogive(8, -.01, 3.4, 5.4), Point(8, 9.8).buffer(2.3, 10)], pi, inn, "roche", forme=pig)
    M.mur((x1, z0), (x0, z0), 0, 20, .6, [ogive(8, 3, 3, 8), ogive(3.4, 3, 1.5, 6), ogive(12.6, 3, 1.5, 6)], pi, inn, "roche", forme=pig)
    # rosace
    fer = Mat("roche", t=(1.2, 1.15, 1.0))
    t = np.linspace(0, 2 * np.pi, 17)
    for r in (2.2, 1.1):
        M.tube([(-44 + math.cos(k) * r, 9.8 + math.sin(k) * r, z1) for k in t], .1, fer, 5, pas=9)
    for k in range(8):
        a = k * math.pi / 4
        if k not in (1, 2):
            M.poutre((-44 + math.cos(a) * .3, 9.8 + math.sin(a) * .3, z1), (-44 + math.cos(a) * 2.2, 9.8 + math.sin(a) * 2.2, z1), .1, .1, fer, (0, 0, 1), 9)
    CV = [(1, .5, .3), (.4, .7, 1), (1, .8, .4), (.6, .4, .9)]
    for x, n in ((x0, 1), (x1, -1)):
        for i in range(6):
            if x == x1 and i > 3:
                continue
            zc = (z0 + 3.5 + i * 5) if x == x0 else (z1 - 3.5 - i * 5)
            for j in range(3):
                if al.random() < .6:
                    M.carte((x, 2.2 + j * 1.6, zc - .95), (x, 2.2 + j * 1.6, zc + .95), (x, 3.8 + j * 1.6, zc + .95), (x, 3.8 + j * 1.6, zc - .95), ["vitre_sale", "vitre_cassee", "vitre_cassee2"][al.integers(3)], "G", teinte=CV[al.integers(4)])
            M.poutre((x, 2.2, zc), (x, 7.6, zc), .1, .12, fer, (0, 0, 1), 3)
    M.dalle(box(x0, z0, x1, z1), 0, .3, Mat("damier", "mousse", .5), None, None)
    # charpente et reste de toit
    for i in range(9):
        z = z0 + 2 + i * 3.5
        b = Mat("planches", "mousse", .2, (.6, .48, .38))
        cas = i in (5,)
        M.poutre((x0, H - .2, z), (x1, H - .2, z), .22, .28, b, pas=2.5) if i % 2 == 0 else None
        M.poutre((x0 - .3, H - .1, z), (-44, H + 8.3, z), .2, .26, b, pas=3)
        if not cas:
            M.poutre((x1 + .3, H - .1, z), (-44, H + 8.3, z), .2, .26, b, pas=3)
        M.poutre((-48, H + 4.2, z), (-40, H + 4.2, z), .16, .2, b, pas=3)
    ar = Mat("tole", "mousse", .5, (.42, .40, .40))
    for s in (-1, 1):
        for i in range(8):
            for j in range(4):
                if al.random() < (.72 if i < 4 else .28):
                    def q(u, v):
                        return np.array([-44 + s * (8.5 - 8.5 * v), H - .05 + 8.55 * v, z0 + 2 + (i + u) * 3.5])
                    a, b_, c, d = q(0, j / 4), q(1, j / 4), q(1, (j + 1) / 4), q(0, (j + 1) / 4)
                    if s > 0:
                        M.quad(b_, a, d, c, ar, 1.8); M.quad(a, b_, c, d, Mat("planches"), 1.8)
                    else:
                        M.quad(a, b_, c, d, ar, 1.8); M.quad(b_, a, d, c, Mat("planches"), 1.8)
    # clocher : tour creuse à l'angle sud-ouest
    tx0, tx1, tz0, tz1 = -59, -52.3, -41, -34
    HT = 27
    ouv = [ogive(3.4, 20.5, 2.4, 4.6)]
    for a, b, ex in (((tx0, tz1), (tx1, tz1), [ogive(3.35, -.01, 2.2, 3.6), rect(2.7, 11, 1.3, 2)]), ((tx1, tz1), (tx1, tz0), [ogive(3.5, -.01, 2.2, 3.4)]), ((tx1, tz0), (tx0, tz0), [rect(2.7, 7, 1.3, 2)]), ((tx0, tz0), (tx0, tz1), [rect(2.7, 14.5, 1.3, 2)])):
        M.mur(a, b, 0, HT, .6, ouv + ex, pi, pi, "roche")
    for y in (6, 12.5, 19):
        M.dalle(box(tx0 + .3, tz0 + .3, tx1 - .3, tz1 - .3).difference(breche(-55.6, -37.5, 1.7, 1.7, al)), y, .15, Mat("planches", "mousse", .3), Mat("planches"), "planches")
    M.tour((-55.65, 21.6, -37.5), [(1.15, 0), (1.05, .2), (.8, .9), (.55, 1.4), (.1, 1.6)], Mat("metal", "rouille", .35, (.55, .5, .32)), 16)
    M.tour((-55.65, 21.6, -37.5), [(1.12, 0), (1.0, .2), (.75, .9), (.5, 1.4)], Mat("metal", "rouille", .35, (.4, .36, .25)), 16, dedans=True)
    M.poutre((-58.7, 23.4, -37.5), (-52.6, 23.4, -37.5), .25, .3, Mat("planches"), pas=3)
    c = np.array([(tx0 - .2, tz0 - .2), (tx1 + .2, tz0 - .2), (tx1 + .2, tz1 + .2), (tx0 - .2, tz1 + .2)])
    so = np.array([-55.65, HT + 9, -37.5])
    for i in range(4):
        a, b = c[i], c[(i + 1) % 4]
        if i != 2:
            M.quad((a[0], HT, a[1]), (b[0], HT, b[1]), so, so, ar, 2, inverse=True)
            M.quad((b[0], HT, b[1]), (a[0], HT, a[1]), so, so, Mat("planches"), 2, inverse=True)
    for i in range(7):
        for s in (-1, 1):
            if al.random() < .85:
                M.pose(mods["banc"], (-44 + s * 3.6, 0, -40 - i * 2.4), al.normal(0, .06) + math.pi if al.random() < .85 else al.uniform(0, 6))
    M.boite((-44, .15, -62), (12, .3, 6), Mat("damier", "mousse", .4), pas=1.5, faces="xXYZ")
    M.boite((-44, .85, -62.5), (2.6, 1.1, 1.0), fer, pas=1)
    M.poutre((-44, 1.4, -63.4), (-44, 4.6, -63.4), .16, .16, Mat("planches"), (0, 0, 1), 2)
    M.poutre((-44.9, 3.6, -63.4), (-43.1, 3.6, -63.4), .16, .16, Mat("planches"), pas=2)
    M.pose(mods["grand_tas"][1], (-39.5, 0, -59), 0, .9)
    for _ in range(26):
        M.touffe((al.uniform(-51, -37), 0, al.uniform(-65, -35)), al.uniform(.4, .8), ["fougere", "herbe"][al.integers(2)], vent=.4)
    for _ in range(16):
        s = al.choice((-1, 1))
        F.pan_lierre(M, (-44 + s * 8.32, al.uniform(4, 9.4), al.uniform(-64, -36)), (0, 0, 1), 4, al.uniform(3, 6), (s, 0, 0))
    F.pan_lierre(M, (-55.6, 20, -33.68), (1, 0, 0), 6, 9, (0, 0, 1))
    M.pose(mods["bouleau"][0], (-41, 0, -50), 0, .8)


def chaufferie(M, mods):
    al = M.al
    x0, x1, z0, z1 = 18, 50, -72, -46
    H = 13
    br = Mat("brique", "mousse", .15)
    bi = Mat("brique", "platre", .25)
    f = [rect(2.4 + i * 5.2, 4.2, 3.2, 6.4) for i in range(6)]
    f2 = [rect(2.6 + i * 5.2, 4.2, 3.2, 6.4) for i in range(5)]
    M.mur((x1, z0), (x0, z0), -E, H, .4, [t for t in shift(f, E)], br, bi)
    M.mur((x0, z1), (x1, z1), -E, H, .4, shift(f[:1] + f[2:], E) + [rect(5.6, E, 4.6, 4.6), rect(10.6, 0, 2.8, 2.8)], br, bi)
    M.mur((x1, z1), (x1, z0), -E, H, .4, shift(f2, E), br, bi)
    M.mur((x0, z0), (x0, z1), -E, H, .4, shift(f2[:3], E) + [creneaux(breche(21, 4.0 + E, 2.6, 3.4, al, 20, .2), al, .5, .15)], br, bi)
    fosse = box(23, -68, 45, -50)
    M.dalle(box(x0, z0, x1, z1), -E, .3, Mat("beton_sol", "gravats", .5), None, None)
    M.dalle(box(x0, z0, x1, z1).difference(fosse), 0, .3, Mat("larmee", "gravats", .3), Mat("beton"), "beton")
    for a, b in (((23, -50), (45, -50)), ((45, -50), (45, -68)), ((45, -68), (23, -68)), ((23, -68), (23, -50))):
        F.garde_corps(M, (a[0], 0, a[1]), (b[0], 0, b[1]), 1.05, manque=.2)
    for i in range(4):
        M.pose(mods["chaudiere"], (26.5 + i * 5, -E, -60), 0, 1.45)
        M.tube([(26.5 + i * 5, 1.4, -60), (26.5 + i * 5, 6.5, -60), (26.5 + i * 5, 6.5, -69)], .32, Mat("metal", "rouille", .6), 12)
    M.tube([(24, 6.5, -69), (54, 6.5, -69), (58, 6.5, -62)], .75, Mat("metal", "rouille", .5, (.6, .62, .6)), 14)
    # passerelle haute
    for z in (-49, -70):
        M.dalle(box(18.3, z - .8, 49.7, z + .8), 6.8, .08, Mat("larmee", "rouille", .5), Mat("rouille"), "rouille")
        F.garde_corps(M, (18.4, 6.8, z + (-.78 if z > -60 else .78)), (49.6, 6.8, z + (-.78 if z > -60 else .78)), 1.05, manque=.1)
    F.escalier(M, (20, 0, -50.5), (0, -1), 1.0, 6.8, 30, .26, Mat("larmee"), plein=False)
    # toit : sheds en poutrelles
    fe = F.acier((.36, .40, .38), .65)
    for i in range(7):
        x = x0 + 1 + i * 5
        M.poutre((x, H, z0), (x, H, z1), .2, .4, fe, pas=3, ipn=True)
        for j in range(5):
            z = z0 + 2.6 + j * 5.2
            M.poutre((x, H, z), (x, H + 1.6, z), .08, .08, fe, (0, 0, 1), 3)
        M.poutre((x, H + 1.7, z0), (x, H + 1.7, z1), .16, .2, fe, pas=3)
    to = box(x0, z0, x1, z1).difference(unary_union([box(24, -66, 32, -52), creneaux(breche(41, -58, 4, 5, al, 22, .2), al, .6, .2)]))
    M.dalle(to, H + 1.9, .1, Mat("tole", "mousse", .3, (.7, .66, .62)), Mat("tole", t=(.75, .72, .68)), "rouille")
    for i in range(3):
        M.lampe((22 + i * 13, 2.5, -48), (1.7, .62, .18), .12, 15) if i == 1 else None
    # cheminée visitable : base ouverte, conduit libre
    cx, cz = 62, -58
    pr = [(3.4 - 1.5 * t, 46 * t) for t in np.linspace(0, 1, 16)]
    M.tour((cx, 0, cz), [(r, h) for r, h in pr if h >= 4.0 or True][0:1] + pr[1:], br, 24, a0=math.pi * 1.10, a1=math.pi * 2.9)
    M.tour((cx, 0, cz), [(r - .45, h) for r, h in pr], Mat("brique", "beton", .1, (.42, .36, .34)), 24, a0=math.pi * 1.10, a1=math.pi * 2.9, dedans=True)
    M.tour((cx, 0, cz), pr[1:], br, 5, a0=math.pi * .9, a1=math.pi * 1.10)
    M.tour((cx, 0, cz), [(r - .45, h) for r, h in pr][1:], Mat("brique", t=(.42, .36, .34)), 5, a0=math.pi * .9, a1=math.pi * 1.10, dedans=True)
    M.disque((cx, 46, cz), (0, 1, 0), 1.95, br, 24, r0=1.45)
    for y in (16, 30, 44):
        t = np.linspace(0, 2 * np.pi, 25)
        r = 3.4 - 1.5 * y / 46 + .06
        M.tube([(cx + math.cos(k) * r, y, cz + math.sin(k) * r) for k in t], .07, Mat("rouille"), 4, pas=9)
    for i in range(80):
        y = 2.5 + i * .5
        r = 3.4 - 1.5 * y / 46
        M.tube([(cx + r, y, cz - .2), (cx + r + .22, y, cz - .2), (cx + r + .22, y, cz + .2), (cx + r, y, cz + .2)], .014, Mat("rouille"), 3, pas=9, collision=False)
    M.calque((x0 - .22, 2.2, -65), (-1, 0, 0), 5, 2.5, "tag_descends")
    M.calque((40, 2.4, z1 + .22), (0, 0, 1), 1.9, .48, "panneaux", case=(0, .5, 1 / 3, .25))
    for _ in range(5):
        M.pose(mods["tonneau"], (al.uniform(46, 49), 0, al.uniform(-66, -52)), 0)


def shift(l, dy):
    from shapely import affinity
    return [affinity.translate(t, 0, dy) for t in l]


def serre(M, mods):
    """Serre tropicale : charpente de fer et jungle."""
    al = M.al
    x0, x1, z0, z1 = -12, 12, -54, -24
    fe = Mat("metal", "rouille", .45, (.82, .88, .82))
    M.dalle(box(x0, z0, x1, z1), .05, .2, Mat("feuilles", "mousse", .55), None, None)
    for (a, b) in (((x0, z0), (x0, z1)), ((x1, z1), (x1, z0)), ((x1, z0), (x0, z0))):
        M.mur(a, b, 0, .9, .3, (), Mat("brique", "mousse", .4), Mat("brique", "mousse", .5))
    M.mur((x0, z1), (x1, z1), 0, .9, .3, [rect(9.5, -.1, 5, 1.5)], Mat("brique", "mousse", .4), Mat("brique", "mousse", .5))
    def prof(t):
        return x0 + (x1 - x0) * t, 4.5 + 5.5 * math.sin(math.pi * t) ** .75
    ts = np.linspace(0, 1, 13)
    for i in range(11):
        z = z0 + i * 3
        M.tube([(x0, .9, z), (x0, 4.5, z)] + [(*prof(t), z) for t in ts[1:-1]] + [(x1, 4.5, z), (x1, .9, z)], .06, fe, 5, pas=9)
    for t in ts:
        M.tube([(*prof(t), z0), (*prof(t), z1)], .035, fe, 4, pas=5)
    V = ["vitre_sale", "vitre_cassee", "vitre_cassee2"]
    for i in range(10):
        z = z0 + i * 3
        for j in range(12):
            if al.random() < .55:
                a, b = prof(ts[j]), prof(ts[j + 1])
                M.carte((*a, z + 3), (*a, z), (*b, z), (*b, z + 3), V[al.integers(3)], "G", opacite=1)
        for x in (x0, x1):
            if al.random() < .6:
                M.carte((x, .9, z), (x, .9, z + 3), (x, 4.5, z + 3), (x, 4.5, z), V[al.integers(3)], "G", opacite=1)
    for x in np.arange(x0, x1 + .1, 3):
        for z in (z0, z1):
            if not (z == z1 and abs(x) < 2):
                M.poutre((x, .9, z), (x, prof((x - x0) / (x1 - x0))[1], z), .06, .08, fe, (0, 0, 1), 4)
    for _ in range(150):
        x, z = al.uniform(x0 + 1, x1 - 1), al.uniform(z0 + 1, z1 - 1)
        if abs(x) < 1.6 and al.random() < .85:
            continue
        M.touffe((x, .05, z), al.uniform(.9, 2.3), "fougere", vent=.5, teinte=(.85, 1.0, .8), n=3)
    for x, z in ((-7, -46), (6, -40), (-6, -32), (7, -50), (8, -30)):
        M.pose(mods["bouleau"][al.integers(1, 3)], (x, 0, z), al.uniform(0, 6), al.uniform(.8, 1.0))
    for i in range(3):
        M.boite((0, .35, -30 - i * 8), (2.4, .7, 4), Mat("brique", "mousse", .5), pas=1.2)
    for _ in range(40):
        t = al.uniform(.08, .92)
        p = prof(t)
        F.pan_lierre(M, (p[0], p[1] - .1, al.uniform(z0 + 1, z1 - 1)), (0, 0, 1), 2, al.uniform(1.5, 4), (1, 0, 0), "lierre_tombe")


def hauteur(x, z):
    d = max(abs(x) - 108, 0, abs(z) - 78)
    c = np.hypot(max(abs(x) - 108, 0), max(abs(z) - 78, 0))
    y = -.16 + .0045 * c ** 1.62
    y += (math.sin(x * .047 + 1) * math.cos(z * .041) + .5 * math.sin(x * .11 + z * .09)) * min(1.0, c / 25) * 2.6
    return y


BATI = None


def parc(M, mods):
    al = M.al
    # terrain en grille, plus fin près des bâtiments ; les emprises bâties sont retirées
    emprises = [box(-70, -9, 70, 9), box(-88, -9, -70, 46), box(70, -9, 104, 37), box(18, -72, 50, -46), box(-52, -66, -36, -34), box(-59, -41, -52.3, -34), box(-12, -54, 12, -24)]
    trou = unary_union(emprises + [breche(30, -27, 1.5, 1.6, al)])
    plat = box(-108, -78, 108, 78).difference(trou)
    allee = unary_union([LineString([(0, 78), (0, 9)]).buffer(3.2), LineString([(0, 22), (-60, 24)]).buffer(2), LineString([(0, 22), (62, 26)]).buffer(2),
                         LineString([(0, -9), (0, -24)]).buffer(1.6), LineString([(0, -16), (-44, -22), (-44, -34)]).buffer(1.5), LineString([(0, -16), (34, -30), (34, -46)]).buffer(1.8)])
    M.dalle(plat.difference(allee), -.16, 0, Mat("herbe", "feuilles", .5), None, None, dens=2.5)
    M.dalle(plat.intersection(allee), -.14, 0, Mat("gravats", "herbe", .48, e=.8), None, None, dens=2.5)
    g = 12
    xs, zs = np.arange(-228, 229, g), np.arange(-198, 199, g)
    for i in range(len(xs) - 1):
        for j in range(len(zs) - 1):
            a, b, c, d = xs[i], xs[i + 1], zs[j], zs[j + 1]
            if a >= -108 and b <= 108 and c >= -78.1 and d <= 78.1:
                continue
            p = lambda x, z: (x, hauteur(np.clip(x, -400, 400), z), z)
            M.quad(p(a, d), p(b, d), p(b, c), p(a, c), Mat("feuilles", "herbe", .45), 6)
    zone = trou.buffer(3).union(allee.buffer(1.0))
    # forêt
    n = 0
    while n < 520:
        x, z = al.uniform(-222, 222), al.uniform(-192, 192)
        c = math.hypot(max(abs(x) - 104, 0), max(abs(z) - 74, 0))
        if zone.buffer(3).contains(Point(x, z)) or (abs(x) < 112 and abs(z) < 80 and (z > 0 or al.random() < .82)):
            continue
        if c > 62:
            M.pose(mods["loin"][al.integers(3)], (x, hauteur(x, z) - .3, z), al.uniform(0, 6), al.uniform(.85, 1.3))
        elif al.random() < .84:
            M.pose(mods["sapin"][al.integers(4)], (x, hauteur(x, z) - .2, z), al.uniform(0, 6), al.uniform(.8, 1.15))
        else:
            M.pose(mods["bouleau"][al.integers(3)], (x, hauteur(x, z) - .1, z), al.uniform(0, 6), al.uniform(.9, 1.3))
        n += 1
    for _ in range(34):
        x, z = al.uniform(-100, 100), al.uniform(14, 74)
        if not zone.buffer(1).contains(Point(x, z)):
            M.pose((mods["bouleau"] + mods["mort"])[al.integers(5)], (x, -.1, z), al.uniform(0, 6), al.uniform(.8, 1.2))
    n = 0
    while n < 9500:
        x, z = al.normal(0, 62), al.normal(12, 44)
        if abs(x) > 125 or abs(z) > 92 or trou.buffer(.3).contains(Point(x, z)) or (allee.contains(Point(x, z)) and al.random() < .8):
            continue
        k = al.random()
        s = al.uniform(.8, 1.15)
        M.touffe((x, hauteur(x, z) - .02, z), al.uniform(.5, 1.25), "herbe" if k < .5 else ("herbe_seche" if k < .82 else "fougere"), vent=1, teinte=(s, s, s * .95))
        n += 1
    # perron, bassin rond, statues, mur d'enceinte, portail, voiture oubliée remplacée par un car
    for i in range(4):
        M.boite((0, -.1 - 0 + i * .0, 9 + 2.4 - i * .5), (9 - i * .6, .16 + i * .16, 4.6 - i * 1.0), Mat("terrazzo", "mousse", .4), pas=1.5, faces="xXYZz")
    M.tour((0, -.2, 44), [(5.4, 0), (5.4, .75), (5.0, .8), (4.9, .2), (.0, .15)], Mat("beton", "mousse", .5), 28)
    M.tour((0, -.2, 44), [(.9, 0), (.5, .5), (.4, 1.6), (1.5, 2.0), (1.5, 2.15), (.3, 2.2), (.25, 3.0), (.8, 3.3), (.05, 3.5)], Mat("beton", "mousse", .4), 16)
    M.eaux.append(dict(y=.25, x0=-4.9, z0=39.1, x1=4.9, z1=48.9, rond=1, teinte=[.05, .08, .06]))
    for x in np.arange(-105, 106, 7):
        if abs(x) > 5:
            M.boite((x, .9, 77.5), (.6, 2.2, .6), Mat("brique", "mousse", .3), pas=2)
            if x + 7 < 106 and not (-9 < x < 5):
                M.boite((x + 3.5, .55, 77.5), (6.4, 1.4, .35), Mat("roche", "mousse", .35), pas=2.5)
    for s in (-1, 1):
        M.boite((s * 4.5, 1.8, 77.5), (1.1, 4.2, 1.1), Mat("brique", "mousse", .3), pas=1.5)
        a = F.acier((.22, .25, .24), .5)
        for i in range(9):
            M.poutre((s * (.4 + i * .42), 0, 77.5 + i * .12 * (s > 0)), (s * (.4 + i * .42), 2.6 + i * .14, 77.5 + i * .12 * (s > 0)), .035, .035, a, (0, 0, 1), 9)
    car(M, (17, -.14, 33), .5)
    for x, z, r in ((-24, 30, .3), (28, 52, 1.2), (-40, 40, 2.0)):
        M.pose(mods["banc"], (x, -.16, z), r, .8)
    for x, z in ((-20, 16), (22, 15), (-48, 16)):
        M.pose(mods["fauteuil"], (x, -.16, z), al.uniform(0, 6))


def car(M, p, r):
    """Vieil autocar, traversable de bout en bout."""
    def f(m):
        a = Mat("metal", "rouille", .55, (.80, .74, .52))
        b = Mat("metal", "rouille", .5, (.32, .52, .50))
        for s in (-1, 1):
            m.boite((s * 1.2, .95, 0), (.06, .9, 9.4), b, pas=1.6)
            m.boite((s * 1.2, 2.45, 0), (.06, .35, 9.4), a, pas=1.6)
            for z in np.linspace(-4.6, 4.6, 8):
                m.boite((s * 1.2, 1.85, z), (.06, .9, .12), a, pas=2)
            for z in (-3, 2.8):
                m.tube([(s * .85, .45, z), (s * 1.25, .45, z)], .46, Mat("asphalte", t=(.5, .5, .5)), 14, bouts=True, pas=9)
        m.boite((0, 2.65, 0), (2.46, .08, 9.4), a, pas=1.6)
        m.boite((0, .52, 0), (2.4, .06, 9.4), Mat("larmee"), pas=1.6)
        for z, k in ((4.7, 1), (-4.7, 1)):
            m.boite((0, .85, z), (2.4, .7, .06), b, pas=1.3)
        for i in range(6):
            for s in (-1, 1):
                if m.al.random() < .8:
                    m.boite((s * .75, .85, -3.6 + i * 1.25), (.8, .12, .45), Mat("lino", t=(.5, .28, .24)), pas=9)
                    m.boite((s * .75, 1.25, -3.85 + i * 1.25), (.8, .75, .1), Mat("lino", t=(.5, .28, .24)), rot((1, 0, 0), -.12), pas=9)
    M.pose(M.modele(f), p, r)


def jeu(M):
    """Points utiles au jeu, en mètres."""
    r = M.repere
    r("depart", 0, 3.2, 62, cap=0)
    # relais de batterie (gardés en vue d'Iris), balises, pellicules, portes de course : voir donnees.gd
