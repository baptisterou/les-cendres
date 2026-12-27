"""Les immeubles et maisons de Sainte-Aube : tous creux, traversables, avec un escalier et des planchers percés."""
import math
import numpy as np
from shapely.geometry import Polygon, box
from shapely.ops import unary_union
from outils import Mat, ENSEIGNES, arche, breche, creneaux, norme, rot
import meubles as F

BLANC = (1, 1, 1)


def mobilier(M):
    d = {n: M.modele(f) for n, f in dict(lit=F.lit, chaise=F.chaise, bureau=F.bureau, armoire=F.armoire, etagere=F.etagere, baignoire=F.baignoire, lavabo=F.lavabo,
         radiateur=F.radiateur, caisse=F.caisse, suspension=F.suspension, piano=F.piano, casiers=F.casiers, chariot=F.chariot).items()}
    d["tas"] = [M.modele(F.tas, r, h, 16) for r, h in ((1.0, .35), (1.4, .5))]
    return d


def garde_corps_fer(M, a, b, y, h=1.0, pas=.22):
    a, b = np.array([a[0], y, a[1]]), np.array([b[0], y, b[1]])
    L = np.linalg.norm(b - a)
    fer = Mat("metal", "rouille", .5, (.20, .21, .22))
    M.poutre(a + (0, h, 0), b + (0, h, 0), .05, .04, fer, pas=9)
    M.poutre(a + (0, .10, 0), b + (0, .10, 0), .03, .03, fer, pas=9, collision=False)
    n = max(1, int(L / pas))
    for i in range(n + 1):
        p = a + (b - a) * i / n
        M.boite(p + (0, h / 2, 0), (.02, h, .02), fer, pas=9, faces="xXzZ", collision=False)
    # une plaque de collision simple pour tout le garde-corps
    d = norme(b - a)
    M.boite((a + b) / 2 + np.array([0, h * .5, 0]), (abs(d[0]) * L + .03, .3, abs(d[2]) * L + .03), fer, pas=9, faces="", collision=True)


def volet(M, x, y, z, s, l, h, mt, ouvert):
    """Volet battant, plaqué ou entrouvert. s : côté."""
    a = s * ouvert
    c = np.array([x + s * (l / 2) * math.cos(ouvert), y + h / 2, z + (l / 2) * math.sin(ouvert)])
    M.boite(c, (l, h, .045), mt, rot((0, 1, 0), -a), 9, "xXzZyY", collision=False)


def toit_pentes(M, L, P, y, mt, h, bord=.45, trou=None, pignon="crepi", tc=None):
    """Toit à deux pentes avec combles ouverts ; faîte selon x."""
    p = math.atan2(h, P / 2)
    l = math.hypot(h, P / 2) + bord / math.cos(p)
    for s in (1, -1):
        o = np.array([-(L / 2 + .2) * s, y + h, 0.0])
        u = np.array([s, 0.0, 0.0])
        v = np.array([0, math.sin(p), -s * math.cos(p)])
        pan = box(0, -l, L + .4, 0)
        if trou is not None:
            pan = pan.difference(unary_union(trou(s, L + .4, l)))
        n = np.cross(u, v)
        M.plaque(pan, o + n * .1, u, v, mt)
        M.plaque(_miroir(pan, L + .4), o - n * .06 + u * (L + .4), -u, v, Mat("planches", t=(.7, .62, .52)))
        M.tranche(pan, o + n * .1, u, v, .16, "planches")
        for x in np.arange(.6, L, 1.6):       # chevrons
            a = o + u * x - n * .12
            M.poutre(a, a - v * l, .09, .14, Mat("planches", t=(.55, .46, .38)), n, pas=6, collision=False)
    M.tube([(-L / 2 - .2, y + h + .1, 0), (L / 2 + .2, y + h + .1, 0)], .14, mt, 7, pas=6)
    for s in (-1, 1):
        tri = Polygon([(-P / 2, 0), (P / 2, 0), (0, h - .1)])
        oeil = box(-.55, h * .28, .55, h * .28 + 1.1)
        M.mur((s * (L / 2 - .12), s * P / 2 * 1), (s * (L / 2 - .12), -s * P / 2), y, y + h, .24, avant=tc or pignon, arriere="brique", forme=_deplace(tri, P / 2).difference(_deplace(oeil, P / 2)))


def _miroir(p, L):
    from shapely import affinity
    return affinity.translate(affinity.scale(p, -1, 1, origin=(0, 0)), L, 0)


def _deplace(p, dx):
    from shapely import affinity
    return affinity.translate(p, dx, 0)


def cheminee(M, x, y, z, h=1.8, n=3):
    M.boite((x, y + h / 2, z), (.62, h, .5 + n * .32), Mat("brique", "mousse", .3), pas=2)
    for i in range(n):
        M.tour((x, y + h, z + (i - (n - 1) / 2) * .36), [(.12, 0), (.10, .42), (.13, .46)], Mat("tuiles", t=(1, .9, .8)), 8)


def antenne(M, x, y, z):
    a = Mat("rouille", "metal", .5)
    M.tube([(x, y, z), (x, y + 2.6, z)], .025, a, 5, pas=9, collision=False)
    for i, l in enumerate((1.1, .9, .7, .6, .5)):
        M.poutre((x - l / 2, y + 2.5, z + i * .16 - .3), (x + l / 2, y + 2.5, z + i * .16 - .3), .015, .015, a, pas=9, collision=False)
    M.poutre((x, y + 2.5, z - .4), (x, y + 2.5, z + .5), .02, .02, a, pas=9, collision=False)


def immeuble(M, L=16.0, niv=5, style="haussmann", boutique=None, toit="mansarde", fresque=None, P=12.0):
    """Immeuble mitoyen, façade sur rue vers +z, origine au sol au milieu de l'emprise."""
    al = M.al
    M.densite = 7.0
    mods = mobilier(M)
    E0, E, ep = 4.0, 3.15, .28
    X, Z = L / 2, P / 2
    fa = dict(haussmann=Mat("pierre", "crepi", .10, (1.02, 1, .96)), crepi=Mat("crepi", "brique", .16), brique=Mat("brique", "mousse", .16, (1.05, .95, .9)),
              moderne=Mat("crepi", "beton", .22), colombage=Mat("crepi", "platre", .2))[style]
    arr = Mat("crepi", "brique", .24, (.94, .92, .88))
    nb = max(3, int(round(L / 2.75)))
    xs = [-X + L * (i + .5) / nb for i in range(nb)]
    lf, hf = (1.15, 2.05) if style in ("haussmann", "crepi", "brique") else ((2.0, 1.5) if style == "moderne" else (1.05, 1.5))
    all_ = .55 if hf > 1.8 else .95
    ys = [0] + [E0 + E * k for k in range(niv)]            # planchers
    H = ys[-1]
    mv = Mat("bois_peint", t=[(.42, .58, .62), (.56, .30, .26), (.34, .46, .36), (.78, .74, .62)][al.integers(4)])
    # -------- façades
    esc = -X + L * (nb // 2 + .5) / nb
    porte_x = xs[nb // 2]
    for s in (1, -1):
        mt = fa if s > 0 else arr
        a, b = ((-X, s * (Z - ep / 2)), (X, s * (Z - ep / 2)))
        if s < 0:
            a, b = b, a
        loc = lambda x: (x + X) if s > 0 else (X - x)
        # rez-de-chaussée
        t = []
        if s > 0 and boutique:
            for i, x in enumerate(xs):
                if i == nb // 2:
                    t.append(box(loc(x) - .8, -.1, loc(x) + .8, 2.7))
                else:
                    t.append(box(loc(x) - 1.12, .5 if i % 2 else -.1, loc(x) + 1.12, 2.9))
        else:
            for i, x in enumerate(xs):
                t.append(box(loc(x) - .8, -.1, loc(x) + .8, 2.7) if i == nb // 2 else box(loc(x) - lf / 2, 1.0, loc(x) + lf / 2, 2.9))
        if s < 0 and al.random() < .5:
            t.append(breche(al.uniform(3, L - 3), 1.6, 1.4, 1.7, al))
        M.mur(a, b, 0, E0, ep, t, avant=Mat("pierre", "mousse", .25) if not boutique else Mat("bois_peint", "beton", .2, mv.t), arriere=Mat("platre", "brique", .3), chant=mt)
        for k in range(1, niv):
            t = [box(loc(x) - lf / 2, all_, loc(x) + lf / 2, all_ + hf) for x in xs]
            if al.random() < .16:
                t.append(breche(al.uniform(2.5, L - 2.5), 1.5, al.uniform(1.2, 2.2), 1.5, al))
            M.mur(a, b, ys[k], ys[k + 1], ep, t, avant=mt, arriere=Mat("peinture", "platre", .5, [(.74, .84, .84), (.92, .84, .66), (.86, .72, .68), (.78, .82, .70)][al.integers(4)]), chant=mt)
            for i, x in enumerate(xs):
                zf = s * (Z + .02)
                enc = Mat("pierre", "mousse", .1, (1.05, 1.03, 1.0))
                if style in ("haussmann", "crepi", "brique"):
                    M.boite((x, ys[k] + all_ + hf + .12, zf), (lf + .4, .2, .16), enc, pas=9, faces="xXyYzZ", collision=False)
                    M.boite((x, ys[k] + all_ - .07, zf), (lf + .36, .12, .22), enc, pas=9, collision=False)
                if al.random() < .62:
                    m2 = M.modele(F.fenetre, lf, hf, 2, 3 if hf > 1.8 else 2, None, .55)
                    M.pose(m2, (x, ys[k] + all_, s * (Z - .16)), 0 if s > 0 else math.pi)
                if style in ("crepi", "colombage", "brique"):
                    for c in (-1, 1):
                        if al.random() < .72:
                            volet(M, x + c * lf / 2, ys[k] + all_, zf + s * .03 if s > 0 else zf, c, lf / 2, hf, mv, al.choice((0.02, .1, .9)) * s)
        # corniche et bandeaux
        for y in ([ys[1]] if style != "moderne" else []) + [H]:
            M.boite((0, y - .06, s * (Z + .1)), (L, .28, .34), Mat("pierre", "mousse", .25), pas=3)
            M.boite((0, y + .12, s * (Z + .16)), (L, .1, .46), Mat("zinc", "mousse", .2), pas=3)
    # balcons
    for k in range(1, niv):
        if style == "haussmann" and k in (1, niv - 1):
            M.boite((0, ys[k] + .02, Z + .42), (L - .3, .16, .85), Mat("pierre", "mousse", .3), pas=2)
            garde_corps_fer(M, (-X + .2, Z + .8), (X - .2, Z + .8), ys[k] + .1)
        elif style in ("haussmann", "crepi", "brique", "moderne"):
            for x in xs:
                if al.random() < (.45 if style != "moderne" else .7):
                    w = lf / 2 + .25
                    pr = .55 if style != "moderne" else 1.15
                    if style == "moderne":
                        M.boite((x, ys[k] + .0, Z + pr / 2), (w * 2, .16, pr), Mat("beton", "mousse", .3), pas=2)
                        M.boite((x, ys[k] + .55, Z + pr), (w * 2, .95, .06), Mat("metal", "rouille", .4, [(.85, .5, .3), (.4, .6, .65), (.85, .8, .5)][k % 3]), pas=2)
                    else:
                        garde_corps_fer(M, (x - w, Z + .12), (x + w, Z + .12), ys[k] + all_ - .1, .9)
    # colombages
    if style == "colombage":
        bo = Mat("planches", t=(.42, .30, .24))
        for k in range(1, niv):
            for y in (ys[k] + .08, ys[k] + all_ - .08, ys[k] + all_ + hf + .1):
                M.boite((0, y, Z + .03), (L, .16, .1), bo, pas=4, collision=False)
            for i in range(nb + 1):
                M.boite((-X + L * i / nb, ys[k] + E / 2, Z + .03), (.17, E, .1), bo, pas=4, collision=False)
                if i < nb and al.random() < .5:
                    x = -X + L * i / nb
                    M.poutre((x, ys[k] + .1, Z + .03), (x + .7, ys[k] + E - .1, Z + .03), .14, .1, bo, (0, 0, 1), 4, collision=False)
    # -------- murs mitoyens, percés parfois
    for s in (1, -1):
        for k in range(niv):
            h = ys[k + 1] - ys[k] if k + 1 < len(ys) else E
            t = []
            if k and al.random() < .22:
                t.append(breche(P / 2 + al.uniform(-3, 3), 1.5, 1.2, 1.3, al))
            M.mur((s * (X - .12), s * Z), (s * (X - .12), -s * Z), ys[k], ys[k] + h, .24, t, avant=Mat("crepi", "brique", .38, (.96, .94, .9)), arriere=Mat("platre", "brique", .3), chant="brique")
    # -------- planchers, cage d'escalier
    ex0, ex1, ez0, ez1 = porte_x - 1.5, porte_x + 1.5, -Z + .4, -Z + 5.2
    for k in range(1, niv + 1):
        p = box(-X + .1, -Z + .1, X - .1, Z - .1)
        tr = [box(ex0, ez0, ex1, ez1)] if k < niv or toit != "plat" else [box(ex0 + .6, ez0 + 1, ex1 - .6, ez0 + 2.8)]
        if al.random() < .55:
            tr.append(breche(al.uniform(-X + 2, X - 2), al.uniform(0, Z - 2), al.uniform(.9, 1.9), al.uniform(.9, 1.6), al))
        p = p.difference(unary_union(tr))
        sol = [Mat("parquet", "gravats", .35), Mat("lino", "gravats", .4, (.7, .72, .62)), Mat("parquet", "planches", .5)][al.integers(3)]
        if k == niv and toit == "plat":
            sol = Mat("beton_sol", "mousse", .55)
        M.dalle(p, ys[k], .22, sol, Mat("platre", "faux_plafond", .2), "beton")
    M.dalle(box(-X + .1, -Z + .1, X - .1, Z - .1), .04, 0, Mat("damier", "gravats", .4) if boutique else Mat("carrelage", "gravats", .4, (.9, .86, .78)), None, None)
    with M.dedans():
        for k in range(niv - (toit == "plat")):
            h = ys[k + 1] - ys[k] if k + 1 < len(ys) else E
            n = int(h / 2 / .18)
            y0 = ys[k] + .04
            F.escalier(M, (ex0 + .72, y0, ez0 + .5), (0, 0, 1), 1.25, h / 2, n, .27, Mat("planches", t=(.8, .66, .5)), False, False)
            M.boite(((ex0 + ex1) / 2, y0 + h / 2 - .06, ez0 + .5 + n * .27 + .5), (2.9, .12, 1.0), Mat("planches", t=(.8, .66, .5)), pas=2)
            F.escalier(M, (ex1 - .72, y0 + h / 2, ez0 + .5 + n * .27), (0, 0, -1), 1.25, h / 2, n, .27, Mat("planches", t=(.8, .66, .5)), False, False)
    # -------- cloisons
    zc = .55
    for k in range(niv):
        h = (ys[k + 1] if k + 1 < len(ys) else ys[k] + E) - ys[k] - .22
        if k == 0 and boutique:
            continue
        pap = Mat("peinture", "platre", .55, [(.80, .88, .86), (.95, .86, .70), (.90, .78, .74), (.82, .86, .74), (.76, .80, .90)][al.integers(5)])
        t = [box(x + X - .55, -.1, x + X + .55, 2.3) for x in xs if al.random() < .6 or abs(x - porte_x) < 1]
        if al.random() < .4:
            t.append(breche(al.uniform(2, L - 2), 1.4, 1.3, 1.2, al))
        M.mur((-X + .24, zc), (X - .24, zc), ys[k] + .0, ys[k] + h, .12, [_deplace(q, -.24) for q in t], avant=pap, arriere=Mat("platre", "peinture", .4))
        for i in range(1, nb):
            x = -X + L * i / nb
            if al.random() < .5:
                t = [box(1.2, -.1, 2.3, 2.3)] + ([breche(3.4, 1.4, 1.0, 1.1, al)] if al.random() < .35 else [])
                M.mur((x, zc), (x, Z - ep), ys[k], ys[k] + h, .1, t, avant=pap, arriere=pap)
            if al.random() < .4 and not (ex0 - .2 < x < ex1 + .2):
                M.mur((x, -Z + ep), (x, zc), ys[k], ys[k] + h, .1, [box(2.6, -.1, 3.7, 2.3)], avant=pap, arriere=Mat("carrelage", "platre", .35, (.8, .92, .9)))
    # -------- mobilier
    with M.dedans():
        noms = ["lit", "chaise", "bureau", "armoire", "etagere", "radiateur", "caisse", "suspension", "piano", "tas", "tas", "baignoire", "lavabo", "chaise"]
        for k in range(niv):
            for i, x in enumerate(xs):
                for z, r in ((3.6, 0), (-2.6, math.pi)):
                    if al.random() < .30 or (z < 0 and abs(x - porte_x) < 2.6):
                        continue
                    n = noms[al.integers(len(noms))]
                    if n == "piano" and al.random() < .7:
                        n = "armoire"
                    y = ys[k] + .04 if n != "suspension" else (ys[k + 1] if k + 1 < len(ys) else ys[k] + E) - .24
                    q = mods[n] if n != "tas" else mods["tas"][al.integers(2)]
                    M.pose(q, (x + al.uniform(-.4, .4), y, z + al.uniform(-.6, .8)), r + al.choice((0, math.pi / 2, math.pi)) + al.normal(0, .15), .98)
        if boutique:
            M.boite((X * .45, .55, 1.0), (3.2, 1.0, .7), Mat("bois_peint", "planches", .3, mv.t), pas=2)
            for s in (-1, 1):
                for z in (-3.5, -1.2, 1.4):
                    M.pose(mods["etagere"], (s * (X - .55), .04, z), math.pi / 2 * s)
    # -------- boutique
    if boutique:
        M.boite((0, 3.42, Z + .12), (L - .4, .78, .2), Mat("bois_peint", "beton", .25, mv.t), pas=2)
        l = min(L * .55, 6.5)
        M.enseigne(boutique, (0, 3.42, Z + .225), (0, 0, 1), min(l, 3.1))
        for i, x in enumerate(xs):
            if i != nb // 2 and al.random() < .6:
                M.carte((x - 1.1, .5, Z - .1), (x + 1.1, .5, Z - .1), (x + 1.1, 2.9, Z - .1), (x - 1.1, 2.9, Z - .1), ("vitre_sale", "vitre_cassee", "vitre_cassee2")[al.integers(3)], "G", opacite=.9)
        # store qui pend
        if al.random() < .7:
            c = [(.86, .32, .26), (.32, .52, .56), (.90, .70, .34)][al.integers(3)]
            for j in range(int(L / 1.0)):
                x = -X + .5 + j * 1.0
                M.quad((x, 2.35, Z + 1.5), (x + 1.0, 2.35, Z + 1.5), (x + 1.0, 3.1, Z + .2), (x, 3.1, Z + .2), Mat("lino", "rouille", .15, c if j % 2 else (1.2, 1.15, 1.05)), 9, collision=False)
                M.quad((x + 1.0, 2.34, Z + 1.5), (x, 2.34, Z + 1.5), (x, 3.09, Z + .2), (x + 1.0, 3.09, Z + .2), Mat("lino", t=(.5, .45, .4)), 9, collision=False)
    # -------- toit
    if toit == "mansarde":
        h1 = 2.9
        trous = [box(x + X - .55, .55, x + X + .55, 2.1) for x in xs]
        for s in (1, -1):
            u = np.array([s, 0, 0.0]); v = norme(np.array([0, h1, -s * 1.1]))
            lp = math.hypot(h1, 1.1)
            pan = box(0, 0, L, lp).difference(unary_union(trous if s > 0 else [t for t in trous[::2]]))
            o = np.array([-X * s, H + .1, s * (Z - .05)])
            M.plaque(pan, o, u, v, Mat("ardoise", "mousse", .15))
            n = np.cross(u, v)
            M.plaque(_miroir(pan, L), o - n * .2 + u * L, -u, v, Mat("platre", "brique", .3))
            M.tranche(pan, o, u, v, .2, "zinc")
            for x in xs[:: 1 if s > 0 else 2]:             # lucarnes
                M.boite((x, H + 2.35, s * (Z - .35)), (1.6, .14, 1.4), Mat("zinc", "mousse", .2), pas=2)
                for c in (-1, 1):
                    M.boite((x + c * .66, H + 1.45, s * (Z - .5)), (.16, 1.8, .95), Mat("zinc"), pas=2)
                if al.random() < .6:
                    M.pose(M.modele(F.fenetre, 1.1, 1.5, 2, 2, None, .6), (x, H + .7, s * (Z - .25)), 0 if s > 0 else math.pi)
        for s in (1, -1):
            f = Polygon([(0, 0), (P, 0), (P - 1.1, h1), (1.1, h1)])
            M.mur((s * (X - .12), s * Z), (s * (X - .12), -s * Z), H + .1, H + .1 + h1, .24, [breche(P / 2, 1.5, 1.1, .9, al)] if al.random() < .3 else (), avant=Mat("crepi", "brique", .4), arriere="platre", forme=f)
        z1 = Z - 1.1
        tr = [breche(al.uniform(-X + 2, X - 2), al.uniform(-3, 3), 1.3, 1.1, al)] if al.random() < .6 else []
        M.dalle(box(-X, -z1, X, z1).difference(unary_union(tr)) if tr else box(-X, -z1, X, z1), H + h1 + .16, .2, Mat("zinc", "mousse", .3), Mat("platre", "brique", .2), "zinc")
        yt = H + h1 + .15
        for i in range(max(2, nb // 2)):
            cheminee(M, -X + .5 + (L - 1) * i / max(1, nb // 2 - 1), yt, al.uniform(-2, 2), al.uniform(1.2, 2.0), int(al.integers(2, 6)))
        for _ in range(3):
            antenne(M, al.uniform(-X + 1, X - 1), yt, al.uniform(-3, 3))
    elif toit == "tuiles":
        def tr(s, l_, h_):
            return [creneaux(breche(al.uniform(2, l_ - 2), -h_ * al.uniform(.35, .65), 1.3, 1.1, al), al)] if al.random() < .75 else [box(-9, -9, -8, -8)]
        toit_pentes(M, L, P, H + .1, Mat("tuiles", "mousse", .2), 3.0, trou=tr, tc=Mat("crepi", "brique", .3))
        for s in (-1, 1):
            cheminee(M, s * (X - .6), H + 1.6, 1.4, 2.4, 2)
        antenne(M, 0, H + 3, .3)
    else:
        for s in (1, -1):
            M.boite((0, H + .45, s * (Z - .12)), (L, .9, .24), arr, pas=2)
            M.boite((s * (X - .12), H + .45, 0), (.24, .9, P - .5), arr, pas=2)
        M.boite((porte_x, H + 1.3, -Z + 3.8), (3.0, 2.6, .2), arr, pas=2)
        M.boite((porte_x, H + 2.65, -Z + 2.0), (3.4, .16, 3.8), Mat("beton", "mousse", .5), pas=2)
        for s in (-1, 1):
            M.boite((porte_x + s * 1.5, H + 1.3, -Z + 2.0), (.2, 2.6, 3.6), arr, pas=2)
        for i in range(3):
            antenne(M, al.uniform(-X + 1, X - 1), H, al.uniform(0, Z - 1))
        M.pose(M.modele(F.cuve, 1.1, 2.2), (X * .5, H, .5))
        for _ in range(26):
            M.touffe((al.uniform(-X + .5, X - .5), H, al.uniform(-Z + .5, Z - .5)), al.uniform(.5, 1.1), ("herbe_seche", "herbe", "coquelicots", "fleurs_bleues")[al.integers(4)])
    # -------- vert et peint
    for _ in range(int(L / 3)):
        s = 1 if al.random() < .55 else -1
        x = al.uniform(-X + 1, X - 1)
        F.pan_lierre(M, (x, al.uniform(H * .5, H), s * (Z + .05)), (1, 0, 0), al.uniform(2, 4), al.uniform(3, 7), (0, 0, s), ("lierre", "lierre_tombe")[al.integers(2)])
    if fresque:
        for s in (1, -1):
            l = min(P - 1, H - 3)
            M.calque((s * (X + .01), H * .52, 0), (s, 0, 0), l, l, fresque, pas=2)
    for x in (-X + .15, X - .15):
        M.tube([(x, .1, Z + .1), (x, H, Z + .1)], .055, Mat("zinc", "rouille", .3), 6, pas=4, collision=False)
    tags = ("tag_mer", "tag_reviens", "tag_echo", "tag_qui", "tag_danser", "tag_silence", "tag_lumiere", "tag_temps")
    if al.random() < .7:
        M.calque((al.uniform(-X + 2.5, X - 2.5), 1.7, -Z - .01), (0, 0, -1), 4.2, 2.1, tags[al.integers(len(tags))])
    if not boutique and al.random() < .5:
        M.calque((xs[0] + 1.35, 1.7, Z + .02), (0, 0, 1), .8, .8, "evacuation")


def maison(M, L=9.0, P=8.0, niv=2, toit="tuiles", mt=None, veranda=True):
    """Maison isolée : quatre façades, jardin abandonné."""
    al = M.al
    M.densite = 8.0
    mods = mobilier(M)
    E, ep = 2.9, .26
    X, Z = L / 2, P / 2
    fa = mt or Mat("crepi", "brique", .2)
    mv = Mat("bois_peint", t=[(.42, .58, .62), (.56, .30, .26), (.34, .46, .36)][al.integers(3)])
    H = E * niv + .3
    ext = [((-X, Z), (X, Z), (0, 0, 1), L), ((X, -Z), (-X, -Z), (0, 0, -1), L), ((X, Z), (X, -Z), (1, 0, 0), P), ((-X, -Z), (-X, Z), (-1, 0, 0), P)]
    M.dalle(box(-X - .1, -Z - .1, X + .1, Z + .1), .3, .5, Mat("carrelage", "gravats", .4, (.9, .84, .74)), None, "pierre")
    for a, b, n, l in ext:
        n = np.array(n, float)
        a_, b_ = np.array(a) - n[[0, 2]] * ep / 2, np.array(b) - n[[0, 2]] * ep / 2
        u = np.array([b[0] - a[0], 0, b[1] - a[1]]) / l
        for k in range(niv):
            y = .3 + E * k
            nf = max(2, int(l / 3))
            t = []
            for i in range(nf):
                x = l * (i + .5) / nf
                porte = k == 0 and i == nf // 2 and abs(n[2]) > 0
                if porte:
                    t.append(box(x - .6, -.1, x + .6, 2.3))
                elif al.random() < .85:
                    t.append(box(x - .55, .85, x + .55, 2.25))
                    p = np.array([a[0], y, a[1]]) + u * x
                    r = math.atan2(n[0], n[2])
                    if al.random() < .6:
                        M.pose(M.modele(F.fenetre, 1.1, 1.4, 2, 2, Mat("bois_peint"), .6), p + (0, .85, 0) - n * .15, r)
                    M.boite(p + (0, .8, 0) + n * .05, np.abs(u) * 1.4 + np.abs(n) * .2 + (0, .1, 0), "pierre", pas=9, collision=False)
                    for c in (-1, 1):
                        if al.random() < .75:
                            q = p + u * c * (.55 + .29) + (0, 1.55, 0) + n * .05
                            M.boite(q, np.abs(u) * .55 + np.abs(n) * .05 + (0, 1.4, 0), mv, pas=9, collision=False)
            if al.random() < .25:
                t.append(breche(al.uniform(2, l - 2), 1.4, 1.1, 1.2, al))
            M.mur(a_, b_, y, y + E, ep, t, avant=fa, arriere=Mat("peinture", "platre", .5, [(.8, .9, .86), (.96, .86, .7), (.9, .78, .74)][al.integers(3)]), chant=fa)
    for k in range(1, niv + 1):
        t = [box(-X + .5, -Z + .5, -X + 1.7, -Z + 3.9)]
        if al.random() < .6:
            t.append(breche(al.uniform(-1, X - 2), al.uniform(-1, Z - 2), 1.1, 1.0, al))
        M.dalle(box(-X + .1, -Z + .1, X - .1, Z - .1).difference(unary_union(t)), .3 + E * k, .2, Mat("parquet", "gravats", .35), Mat("platre", "planches", .3), "planches")
    with M.dedans():
        for k in range(niv):
            F.escalier(M, (-X + 1.1, .34 + E * k, -Z + .5), (0, 0, 1), 1.0, E, 15, .22, Mat("planches"), False, False)
    for k in range(niv):
        pap = Mat("peinture", "platre", .5, [(.8, .88, .9), (.95, .84, .68), (.86, .76, .8)][al.integers(3)])
        M.mur((-X + ep, .4), (X - ep, .4), .3 + E * k, .3 + E * k + E - .2, .1, [box(2.0, -.1, 3.1, 2.2), box(L - 2.6, -.1, L - 1.6, 2.2)], avant=pap, arriere=pap)
        if k:
            M.mur((.6, .4), (.6, Z - ep), .3 + E * k, .3 + E * k + E - .2, .1, [box(1.0, -.1, 2.0, 2.2)], avant=pap, arriere=pap)
    with M.dedans():
        for k in range(niv):
            for x, z in ((X - 1.3, Z - 1.2), (-X + 1.6, Z - 1.3), (X - 1.4, -Z + 1.4), (.6, -Z + 1.2), (.2, Z - 1.4)):
                n = ("lit", "armoire", "bureau", "chaise", "baignoire", "radiateur", "caisse", "chaise", "tas")[al.integers(9)]
                q = mods[n] if n != "tas" else mods["tas"][0]
                M.pose(q, (x, .34 + E * k, z), al.choice((0, math.pi / 2, math.pi)) + al.normal(0, .2), .95)
    def tr(s, l_, h_):
        return [creneaux(breche(al.uniform(2, l_ - 2), -h_ * .5, 1.2, 1.1, al), al)] if al.random() < .7 else [box(-9, -9, -8, -8)]
    toit_pentes(M, L, P, H, Mat(toit, "mousse", .25), P * .36, trou=tr, tc=fa)
    cheminee(M, X - .8, H + .9, .9, 2.6, 2)
    if veranda:
        b = Mat("bois_peint", t=(.95, .95, .92))
        for x in np.linspace(-X + .2, X - .2, 4):
            M.boite((x, 1.5, Z + 2.0), (.12, 2.4, .12), b, pas=9)
        M.boite((0, 2.8, Z + 1.05), (L, .1, 2.3), Mat("tole", "mousse", .3), rot((1, 0, 0), .12), 2)
        M.boite((0, .2, Z + 1.05), (L, .2, 2.1), Mat("planches", "mousse", .3), pas=2)
        with M.dedans():
            M.pose(mods["chaise"], (X * .4, .3, Z + 1.2), .4)
    for _ in range(4):
        s = al.integers(4)
        a, b, n, l = ext[s]
        q = np.array(a) + (np.array(b) - np.array(a)) * al.uniform(.15, .85)
        F.pan_lierre(M, (q[0], al.uniform(2.5, H), q[1]), (n[2], 0, -n[0]), 2.6, 3.4, n)
    for _ in range(18):
        a = al.uniform(0, 6.28)
        M.touffe((math.cos(a) * (X + 1), 0, math.sin(a) * (Z + 1)), al.uniform(.6, 1.1), ("herbe", "coquelicots", "fleurs_bleues", "fougere")[al.integers(4)])


def barre(M, L=52.0, niv=10, P=11.0):
    """Barre d'habitation des Hautes-Voiles : coursives, cages éventrées, balcons de couleur."""
    al = M.al
    M.densite = 5.0
    mods = mobilier(M)
    E, X, Z = 2.85, L / 2, P / 2
    H = E * niv
    nb = int(L / 3.25)
    xs = [-X + L * (i + .5) / nb for i in range(nb)]
    coul = [(.86, .42, .30), (.94, .74, .36), (.34, .56, .60), (.90, .88, .80)]
    bet = Mat("beton", "crepi", .35, (1.1, 1.08, 1.02))
    cages = [xs[i] for i in range(2, nb, 6)]
    for s in (1, -1):
        for k in range(niv):
            y = E * k
            a, b = ((-X, s * (Z - .1)), (X, s * (Z - .1)))
            if s < 0:
                a, b = b, a
            t = []
            for x in xs:
                c = x + X if s > 0 else X - x
                if s > 0:
                    t.append(box(c - 1.2, .05 if k or al.random() < .4 else .9, c + 1.2, 2.35))
                elif min(abs(x - q) for q in cages) < .5:
                    t.append(box(c - .9, -.1 if k == 0 else .6, c + .9, 2.4))
                else:
                    t.append(box(c - .75, .9, c + .75, 2.2))
            if al.random() < .3:
                t.append(breche(al.uniform(4, L - 4), 1.4, 2.6, 1.6, al))
            M.mur(a, b, y, y + E, .2, t, avant=bet, arriere=Mat("peinture", "platre", .4, (.88, .88, .8)), chant="beton")
            if s > 0 and k:
                for i, x in enumerate(xs):
                    if al.random() < .9:
                        M.boite((x, y - .05, Z + .7), (3.1, .14, 1.4), Mat("beton", "mousse", .3), pas=3)
                        c = coul[(i // 2 + k) % 4]
                        if al.random() < .85:
                            M.boite((x, y + .55, Z + 1.38), (3.0, .95, .05), Mat("metal", "rouille", .35, c), pas=3)
                        M.boite((x - 1.55, y + 1.1, Z + .7), (.08, 2.3, 1.4), bet, pas=3)
            for x in xs:
                if al.random() < .4:
                    M.pose(M.modele(F.fenetre, 2.4 if s > 0 else 1.5, 2.2 if s > 0 else 1.3, 2, 1, None, .7), (x, y + (.1 if s > 0 else .9), s * (Z - .12)), 0 if s > 0 else math.pi)
    for s in (1, -1):
        for k in range(niv):
            M.mur((s * (X - .1), s * Z), (s * (X - .1), -s * Z), E * k, E * k + E, .2, [breche(P / 2, 1.4, 1.5, 1.2, al)] if al.random() < .3 else (), avant=bet, arriere="platre")
    for k in range(1, niv + 1):
        t = [box(c - 1.3, -Z + .3, c + 1.3, -Z + 4.4) for c in cages] if k < niv else [box(cages[0] - .8, -Z + 1, cages[0] + .8, -Z + 2.6)]
        for _ in range(3):
            if al.random() < .7:
                t.append(breche(al.uniform(-X + 3, X - 3), al.uniform(-1, Z - 2), al.uniform(1, 2.2), 1.3, al))
        M.dalle(box(-X + .1, -Z + .1, X - .1, Z - .1).difference(unary_union(t)), E * k, .2, Mat("lino", "gravats", .45, (.8, .76, .66)) if k < niv else Mat("beton_sol", "mousse", .5), Mat("platre", "beton", .3), "beton")
    M.dalle(box(-X, -Z, X, Z), .03, 0, Mat("beton_sol", "gravats", .5), None, None)
    for k in range(niv):
        pap = Mat("peinture", "platre", .5, [(.80, .90, .92), (.96, .88, .70), (.92, .80, .76), (.84, .90, .76)][k % 4])
        for i in range(1, nb):
            x = -X + L * i / nb
            if al.random() < .5:
                t = [box(1.0, -.1, 2.0, 2.2)] + ([breche(4, 1.3, 1.2, 1.1, al)] if al.random() < .4 else [])
                M.mur((x, -.6), (x, Z - .2), E * k, E * k + E - .2, .1, t, avant=pap, arriere=pap)
        M.mur((-X + .2, -.6), (X - .2, -.6), E * k, E * k + E - .2, .1, [box(x + X - .75, -.1, x + X + .35, 2.2) for x in xs if al.random() < .75], avant=pap, arriere=Mat("platre", "peinture", .4))
    with M.dedans():
        for c in cages:
            for k in range(niv - 1):
                F.escalier(M, (c - .65, E * k + .03, -Z + .5), (0, 0, 1), 1.1, E / 2, 8, .27, Mat("beton"), True, False)
                M.boite((c, E * k + E / 2 - .06, -Z + 3.2), (2.6, .14, 1.0), "beton", pas=2)
                F.escalier(M, (c + .65, E * k + E / 2, -Z + 2.7), (0, 0, -1), 1.1, E / 2, 8, .27, Mat("beton"), True, False)
        for k in range(niv):
            for x in xs:
                if al.random() < .42:
                    n = ("lit", "armoire", "bureau", "chaise", "baignoire", "lavabo", "etagere", "tas")[al.integers(8)]
                    M.pose(mods[n] if n != "tas" else mods["tas"][al.integers(2)], (x + al.uniform(-.4, .4), E * k + .03, al.uniform(1.4, 3.8)), al.choice((0, math.pi / 2, math.pi)))
    for s in (1, -1):
        M.boite((0, H + .4, s * (Z - .1)), (L, .8, .2), bet, pas=3)
        M.boite((s * (X - .1), H + .4, 0), (.2, .8, P), bet, pas=3)
    for c in cages:
        M.boite((c, H + 1.2, -Z + 2.4), (3.4, 2.4, 3.6), bet, pas=2, faces="xXYzZ")
    for _ in range(6):
        antenne(M, al.uniform(-X + 1, X - 1), H, al.uniform(-1, 3))
    M.calque((X + .01, H * .55, 0), (1, 0, 0), 10, 10, "fresque_oiseaux", pas=2)
    M.calque((-X - .01, H * .6, 0), (-1, 0, 0), 10, 10, "fresque_ville", pas=2)
    for i in range(9):
        F.pan_lierre(M, (al.uniform(-X, X), al.uniform(5, H * .7), -Z - .06), (1, 0, 0), 4, 7, (0, 0, -1))
    for _ in range(40):
        M.touffe((al.uniform(-X + 1, X - 1), H, al.uniform(-Z + 1, Z - 1)), al.uniform(.5, 1.1), ("herbe_seche", "herbe")[al.integers(2)])
