#!/usr/bin/env python3
"""Les bâtiments de Corrèze : chacun sur sa vraie emprise, creux, percé et meublé, pour y entrer en drone.
Usage : python3 correze_bati.py [--vite] [i_j ...]   (après correze.py ; modules cz_<i>_<j>, un par carré de 128 m)"""
import gzip
import json
import math
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
import shapely
from shapely import affinity
from shapely.geometry import Polygon, Point, LineString, box
from shapely.ops import unary_union
from shapely.strtree import STRtree
import outils
from outils import Mat, rot, norme, breche, arche
import kit
import meubles as F

ICI = Path(__file__).resolve().parent
CASE = 128.0
D = json.load(gzip.open(ICI / "correze/plan.json.gz", "rt"))
SOLS = json.load(open("/tmp/pc/cz_sols.json"))
FOND = json.load(open("/tmp/pc/cz_fond.json"))
MAIRIE = (110.0, -6330.0)                       # entre la mairie et Saint-Martial
PIERRES = [(1.0, .97, .90), (.92, .90, .86), (1.06, 1.0, .88), (.86, .84, .82), (1.02, .94, .84)]
ENDUITS = [(.93, .88, .76), (.88, .84, .78), (.95, .92, .86), (.84, .78, .66), (.90, .80, .70), (.78, .80, .78)]
PEINTS = [(.8, .9, .86), (.96, .86, .7), (.9, .78, .74), (.8, .88, .9), (.95, .84, .68), (.86, .76, .8), (.92, .92, .86)]
VOLETS = [(.42, .58, .62), (.56, .30, .26), (.34, .46, .36), (.50, .52, .58), (.62, .56, .44)]


def triangles(M, pts, tri, m, col=True):
    """Triangles bruts à facettes, dans la couche éclairée par sommet."""
    m = kit.mat(m)
    p = np.asarray(pts, float)[np.asarray(tri)]
    n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0])
    l = np.linalg.norm(n, axis=1)
    p, n = p[l > 1e-7], n[l > 1e-7] / l[l > 1e-7, None]
    if not len(p):
        return
    tg = np.cross(n, (0, 1.0, 0))
    plat = np.linalg.norm(tg, axis=1) < 1e-3
    tg[plat] = (1, 0, 0)
    tg /= np.linalg.norm(tg, axis=1, keepdims=True)
    bt = np.cross(n, tg)
    q = np.empty((len(p) * 3, 18), np.float32)
    pos = p.reshape(-1, 3)
    q[:, 0:3] = pos
    q[:, 3:6] = np.repeat(n, 3, 0)
    T, B = np.repeat(tg, 3, 0), np.repeat(bt, 3, 0)
    q[:, 6:9] = T
    q[:, 9] = (pos * T).sum(1) * m.e
    q[:, 10] = -(pos * B).sum(1) * m.e
    q[:, 11:17] = (m.a, m.b, m.m, *m.t)
    q[:, 17] = col
    M.P.ajoute(q, np.arange(len(q)).reshape(-1, 3))


def toit(M, emprise, y, pente, dessus, dessous, al, haut=99.0, trous=0, pas=1.3):
    """Toit à croupes sur n'importe quelle emprise : la hauteur suit la distance au bord. Renvoie le faîte."""
    bord = emprise.exterior
    pts, tri = [], []
    anneau = emprise
    for _ in range(40):
        suite = anneau.buffer(-pas, join_style=2)
        suite = max(suite.geoms, key=lambda g: g.area) if suite.geom_type == "MultiPolygon" else suite
        bande = anneau if suite.is_empty or suite.area < .5 else anneau.difference(suite.buffer(1e-6))
        for t in getattr(shapely.constrained_delaunay_triangles(bande), "geoms", []):
            c = np.array(t.exterior.coords)[:3]
            k = len(pts)
            pts += [(x, 0, z) for x, z in c]
            tri.append((k, k + 1, k + 2))
        if suite.is_empty or suite.area < .5:
            break
        anneau = suite
    if not tri:
        return y
    pts = np.array(pts)
    d = shapely.distance(shapely.points(pts[:, 0], pts[:, 2]), bord)
    pts[:, 1] = y + np.minimum(d * pente, haut)
    tri = np.array(tri)
    a = pts[tri]
    n = np.cross(a[:, 1] - a[:, 0], a[:, 2] - a[:, 0])
    tri = np.where((n[:, 1] < 0)[:, None], tri[:, ::-1], tri)          # face vers le ciel
    garde = np.ones(len(tri), bool)
    c = pts[tri].mean(1)
    for _ in range(trous):                                             # ardoises parties : par là aussi on entre
        o = c[al.integers(len(c))]
        garde &= np.hypot(c[:, 0] - o[0], c[:, 2] - o[2]) > al.uniform(1.0, 2.1)
    tri = tri[garde]
    triangles(M, pts, tri, dessus)
    triangles(M, pts - (0, .07, 0), tri[:, ::-1], dessous, col=False)
    return float(pts[:, 1].max())


def anneau_net(p, mini=.5):
    """Sommets du contour, sans les arêtes minuscules."""
    c = np.array(p.exterior.coords)[:-1]
    out = [c[0]]
    for q in c[1:]:
        if np.linalg.norm(q - out[-1]) >= mini:
            out.append(q)
    if len(out) > 3 and np.linalg.norm(out[0] - out[-1]) < mini:
        out.pop()
    return np.array(out)


def genre_de(b, aire):
    n = (b.get("nom") or "").lower()
    c = b.get("c") or ""
    if "glise" in n or "chapelle" in n or c in ("church", "chapel", "religious"):
        return "eglise"
    if "mairie" in n:
        return "mairie"
    if aire < 30 or c in ("shed", "garage", "garages", "shelter"):
        return "remise"
    if aire > 430 or c in ("industrial", "warehouse", "agricultural", "barn", "service"):
        return "hangar"
    return "maison"


def meuble(M, mods, al, genre, k):
    if genre == "eglise":
        return al.choice(["banc", "banc", "banc", "banc", "chaise", "piano", "tas", "lustre"], p=[.3, .2, .15, .1, .08, .05, .07, .05])
    if genre == "hangar":
        return al.choice(["caisse", "palette", "tonneau", "etagere", "chariot", "casiers", "tas", "cuve", "bureau"], p=[.2, .18, .14, .12, .1, .06, .1, .04, .06])
    if genre == "remise":
        return al.choice(["caisse", "tonneau", "etagere", "palette", "tas", "chaise"])
    if genre == "mairie":
        return al.choice(["bureau", "chaise", "casiers", "armoire", "etagere", "radiateur", "tas", "piano"], p=[.24, .22, .14, .12, .1, .08, .07, .03])
    if k == 0:
        return al.choice(["bureau", "chaise", "armoire", "etagere", "radiateur", "caisse", "fauteuil", "piano", "tas", "lavabo", "tonneau"], p=[.16, .2, .12, .1, .08, .06, .08, .03, .08, .05, .04])
    return al.choice(["lit", "armoire", "chaise", "bureau", "baignoire", "radiateur", "caisse", "tas", "lavabo", "etagere"], p=[.26, .16, .12, .08, .07, .08, .06, .07, .04, .06])


def mobilier(M):
    d = {n: M.modele(f) for n, f in dict(lit=F.lit, chaise=F.chaise, bureau=F.bureau, armoire=F.armoire, etagere=F.etagere, baignoire=F.baignoire, lavabo=F.lavabo,
         radiateur=F.radiateur, caisse=F.caisse, piano=F.piano, casiers=F.casiers, chariot=F.chariot, banc=F.banc_eglise, tonneau=F.tonneau,
         palette=F.palette, fauteuil=F.fauteuil_roulant, lustre=F.lustre, cuve=F.cuve).items()}
    d["tas"] = [M.modele(F.tas, r, h, 14) for r, h in ((.9, .3), (1.3, .45))]
    d["fen"] = [M.modele(F.fenetre, 1.2, 1.4, 2, 3, Mat("bois_peint", t=(.9, .9, .86)), p) for p in (.25, .6)]
    return d


def batiment(M, b, o, mods, routes, al):
    p = Polygon([(x - o[0], z - o[1]) for x, z in b["p"]])
    if not p.is_valid:
        p = p.buffer(0)
        p = max(p.geoms, key=lambda g: g.area) if p.geom_type == "MultiPolygon" else p
    p = shapely.geometry.polygon.orient(p.simplify(.2), 1.0)
    aire = p.area
    if aire < 6:
        return
    y0 = b["y"] + .15
    genre = genre_de(b, aire)
    c = np.array(p.centroid.coords[0])
    bourg = math.hypot(c[0] + o[0] - MAIRIE[0], c[1] + o[1] - MAIRIE[1])
    if genre == "maison":
        niv = int(np.clip(round((b["h"] - 1.2) / 2.9), 1, 4)) if b.get("h") else (3 if bourg < 230 and aire < 150 else 2 if aire > 48 else 1)
        if b.get("n"):
            niv = int(np.clip(b["n"], 1, 4))
        E, ep = 2.9, .32
    elif genre == "mairie":
        niv, E, ep = 3, 3.2, .36
    elif genre == "remise":
        niv, E, ep = 1, 2.5, .2
    elif genre == "hangar":
        niv, E, ep = 1, float(np.clip(b.get("h") or 6.0, 4.5, 9.0)), .22
    else:
        niv, E, ep = 1, float(np.clip((b.get("h") or 9.5), 7.0, 13.0)), .6
    axe = p.buffer(-ep / 2, join_style=2)
    axe = max(axe.geoms, key=lambda g: g.area) if axe.geom_type == "MultiPolygon" else axe
    dedans = p.buffer(-ep, join_style=2)
    dedans = max(dedans.geoms, key=lambda g: g.area) if dedans.geom_type == "MultiPolygon" else dedans
    if axe.is_empty or dedans.is_empty or dedans.area < 3:
        return
    # matières
    pierre = al.random() < (.75 if bourg < 400 or genre in ("eglise", "remise") else .35)
    if genre == "hangar":
        fa = Mat("tole", "rouille", al.uniform(.15, .5), [(.74, .78, .76), (.62, .70, .64), (.80, .76, .66)][al.integers(3)]) if al.random() < .7 else Mat("beton", "mousse", .3)
        couv, ch = Mat("tole", "mousse", .3, (.7, .72, .72)), Mat("metal", "rouille", .5)
    else:
        fa = Mat("pierre", "mousse", al.uniform(.05, .3), PIERRES[al.integers(len(PIERRES))]) if pierre else Mat("crepi", "pierre", al.uniform(.08, .3), ENDUITS[al.integers(len(ENDUITS))])
        couv = Mat("ardoise", "mousse", al.uniform(.1, .4)) if al.random() < .9 or genre == "eglise" else Mat("tuiles", "mousse", .3)
        ch = Mat("planches", "bois_peint", .2)
    inte = Mat("peinture", "platre", .5, PEINTS[al.integers(len(PEINTS))]) if genre not in ("hangar", "remise", "eglise") else (Mat("platre", "pierre", .5) if genre == "eglise" else fa)
    # grand axe
    r = p.minimum_rotated_rectangle
    rc = np.array(r.exterior.coords)
    e0, e1 = rc[1] - rc[0], rc[2] - rc[1]
    u = e0 if np.linalg.norm(e0) >= np.linalg.norm(e1) else e1
    long, larg = max(np.linalg.norm(e0), np.linalg.norm(e1)), min(np.linalg.norm(e0), np.linalg.norm(e1))
    u = u / (np.linalg.norm(u) + 1e-9)
    cap = math.atan2(-u[1], u[0])
    ci = np.array(dedans.representative_point().coords[0]) if not dedans.contains(Point(c)) else c
    # trémie et escalier
    tremie = None
    if niv > 1:
        for dec in (1.2, -1.2, 2.6, -2.6, 0):
            v = np.array([-u[1], u[0]])
            q = ci + v * dec
            t = Polygon([q - u * 1.9 - v * .6, q + u * 1.9 - v * .6, q + u * 1.9 + v * .6, q - u * 1.9 + v * .6])
            if dedans.buffer(-.25).contains(t):
                tremie = (t, q)
                break
    # soubassement, murs
    ring = anneau_net(axe)[::-1]
    lon = [np.linalg.norm(ring[(i + 1) % len(ring)] - ring[i]) for i in range(len(ring))]
    mil = [(ring[i] + ring[(i + 1) % len(ring)]) / 2 for i in range(len(ring))]
    dr = [routes.distance(Point(m[0] + o[0], m[1] + o[1])) if lon[i] > 2.2 else 1e9 for i, m in enumerate(mil)]
    portes = {int(np.argmin(dr)), int(np.argmax(lon))}
    lpor = 1.3 if genre in ("maison", "mairie", "remise") else 2.4 if genre == "eglise" else min(4.2, max(lon) - 1.0)
    hpor = 2.3 if genre in ("maison", "mairie") else 2.1 if genre == "remise" else 3.8 if genre == "eglise" else min(4.4, E - .6)
    volet = Mat("bois_peint", t=VOLETS[al.integers(len(VOLETS))])
    for i in range(len(ring)):
        a, bb, L = ring[i], ring[(i + 1) % len(ring)], lon[i]
        if L < .05:
            continue
        d = (bb - a) / L
        nrm = np.array([-d[1], 0, d[0]])                        # vers le dehors
        uu = np.array([d[0], 0, d[1]])
        M.mur(a, bb, y0 - b.get("fond", 1.6), y0, ep, (), avant=fa if pierre or genre == "hangar" else Mat("pierre", "mousse", .3), arriere=Mat("beton"), chant=fa)
        for k in range(niv):
            y = y0 + E * k
            t = []
            if L >= 2.3:
                nf = max(1, int(L / (3.1 if genre != "hangar" else 5.5)))
                for j in range(nf):
                    x = L * (j + .5) / nf
                    pw = np.array([a[0], y, a[1]]) + uu * x
                    if k == 0 and i in portes and j == nf // 2 and L > lpor + .6:
                        t.append(arche(x, lpor, hpor) if genre == "eglise" else box(x - lpor / 2, -.05, x + lpor / 2, hpor))
                        continue
                    if genre == "eglise":
                        if al.random() < .85:
                            t.append(affinity.translate(arche(x, 1.3, min(4.6, E - 3.6)), 0, 2.4))
                    elif genre == "hangar":
                        if al.random() < .7:
                            t.append(box(x - 1.5, E - 2.1, x + 1.5, E - .7))
                    elif genre == "remise":
                        if al.random() < .5:
                            t.append(box(x - .5, 1.0, x + .5, 1.9))
                    elif al.random() < .88:
                        gd = al.random() < .12                     # porte-fenêtre ou baie béante
                        t.append(box(x - .62, .12 if gd else .85, x + .62, 2.3))
                        if not gd:
                            M.boite(pw + (0, .8, 0) + nrm * (ep / 2 + .04), np.abs(uu) * 1.44 + np.abs(nrm) * .16 + (0, .09, 0), "pierre", pas=9, collision=False)
                            if al.random() < .3:
                                M.pose(mods["fen"][al.integers(2)], pw + (0, .87, 0), math.atan2(nrm[0], nrm[2]))
                            for s in (-1, 1):
                                if al.random() < .55:
                                    M.boite(pw + uu * s * (.62 + .31) + (0, 1.57, 0) + nrm * (ep / 2 + .04), np.abs(uu) * .6 + np.abs(nrm) * .05 + (0, 1.45, 0), volet, al.normal(0, .04) if False else None, 9, collision=False)
                if al.random() < (.10 if genre != "eglise" else .03) and L > 5:
                    t.append(breche(al.uniform(2, L - 2), al.uniform(1.0, E - 1.0), al.uniform(.8, 1.3), al.uniform(.8, 1.4), al))
            M.mur(a, bb, y, y + E, ep, t, avant=fa, arriere=inte, chant=fa)
    # planchers
    M.dalle(dedans.buffer(ep * .6, join_style=2), y0 + .02, .25, Mat("carrelage", "gravats", .4, (.9, .84, .74)) if genre in ("maison", "mairie") else Mat("beton_sol", "gravats", .4) if genre != "eglise" else Mat("paves", "gravats", .2), None, None)
    for k in range(1, niv):
        t = [tremie[0]] if tremie else [Point(ci).buffer(1.3, 6)]
        if al.random() < .45:
            q = dedans.buffer(-1.2)
            if not q.is_empty:
                rp = q.representative_point().coords[0]
                t.append(breche(rp[0] + al.normal(0, 1.5), rp[1] + al.normal(0, 1.5), 1.1, 1.0, al))
        M.dalle(dedans.buffer(.05).difference(unary_union(t)), y0 + E * k, .2, Mat("parquet", "gravats", .3), Mat("platre", "planches", .35), "planches")
    # cloison en travers, percée
    if genre in ("maison", "mairie") and long > 9:
        v = np.array([-u[1], u[0]])
        q = c + u * (al.uniform(-.12, .12) * long + (2.6 if tremie else 0) * (1 if al.random() < .5 else -1))
        seg = LineString([q - v * larg, q + v * larg]).intersection(dedans)
        seg = max(seg.geoms, key=lambda g: g.length) if seg.geom_type.startswith("Multi") else seg
        if seg.geom_type == "LineString" and seg.length > 2.4 and (not tremie or seg.distance(tremie[0]) > .3):
            s0, s1 = np.array(seg.coords[0]), np.array(seg.coords[-1])
            for k in range(niv):
                x = seg.length * al.uniform(.3, .7)
                M.mur(s0, s1, y0 + E * k + .02, y0 + E * (k + 1) - .2, .1, [box(x - .6, -.1, x + .6, 2.25)], avant=inte, arriere=inte)
    with M.dedans():
        if tremie:
            for k in range(niv - 1):
                F.escalier(M, (tremie[1][0] - u[0] * 1.75, y0 + E * k + .04, tremie[1][1] - u[1] * 1.75), (u[0], 0, u[1]), 1.0, E, 15, .22, Mat("planches"), False, False)
        zone = dedans.buffer(-.75)
        if not zone.is_empty:
            x0, z0, x1, z1 = zone.bounds
            for k in range(niv):
                nb = int(np.clip(dedans.area / (10 if genre != "hangar" else 18), 2, 9 if genre != "eglise" else 20))
                pris = []
                for _ in range(nb * 6):
                    if len(pris) >= nb:
                        break
                    q = np.array([al.uniform(x0, x1), al.uniform(z0, z1)])
                    if not zone.contains(Point(q)) or any(np.linalg.norm(q - w) < 1.5 for w in pris) or (tremie and tremie[0].buffer(.9).contains(Point(q))):
                        continue
                    pris.append(q)
                    n = meuble(M, mods, al, genre, k)
                    mo = mods["tas"][al.integers(2)] if n == "tas" else mods[n]
                    y = y0 + E * k + .04 + (E - 1.6 if n == "lustre" else 0)
                    rr = cap + (al.choice((0, math.pi / 2, math.pi, -math.pi / 2)) if genre != "eglise" else math.pi / 2) + al.normal(0, .15)
                    if al.random() < .12 and n in ("chaise", "armoire", "casiers", "etagere", "tonneau", "bureau"):   # renversé
                        M.pose(mo, (q[0], y + .35, q[1]), rr, .95, incl=((1, 0, 0), math.pi / 2 * (1 if al.random() < .5 else -1)))
                    else:
                        M.pose(mo, (q[0], y, q[1]), rr, .95)
    # toit
    haut = y0 + E * niv
    emp = p.buffer(.4, join_style=2)
    pente = dict(maison=.78, mairie=.7, remise=.5, hangar=.22, eglise=1.15)[genre] * al.uniform(.9, 1.1)
    faite = toit(M, emp, haut, pente, couv, ch, al, haut=99 if genre != "hangar" else 3.0, trous=int(al.random() < .45) + int(al.random() < .2) + (2 if genre == "hangar" else 0))
    if genre in ("maison", "mairie") and aire > 40:
        q = ci + u * al.uniform(-.3, .3) * long * .5
        M.boite((q[0], (haut + faite) / 2 + .9, q[1]), (.75, faite - haut + 1.8, .55), Mat("brique", "mousse", .3) if al.random() < .5 else fa, cap, 3)
    if genre == "eglise" and aire > 120:                               # clocher-porche au bout de la nef
        q = c - u * (long / 2 - 2.6)
        t = Polygon([q + u * a_ * 2.7 + np.array([-u[1], u[0]]) * b_ * 2.7 for a_, b_ in ((-1, -1), (1, -1), (1, 1), (-1, 1))])
        ht = haut + 9
        tr = anneau_net(shapely.geometry.polygon.orient(t, 1.0))[::-1]
        for i in range(4):
            a, bb = tr[i], tr[(i + 1) % 4]
            M.mur(a, bb, haut - 1, ht, .5, [affinity.translate(arche(2.7, 1.2, 2.6), 0, ht - haut - 3.6)], avant=fa, arriere=fa, chant=fa)
        toit(M, t.buffer(.3, join_style=2), ht, 2.4, couv, ch, al, pas=.9)
    # verdure au pied des murs
    for _ in range(int(p.length / 5)):
        q = p.exterior.interpolate(al.uniform(0, p.length))
        M.touffe((q.x + al.normal(0, .3), y0 - .25, q.y + al.normal(0, .3)), al.uniform(.6, 1.1), ("herbe", "coquelicots", "fleurs_bleues", "fougere", "herbe")[al.integers(5)])
    if al.random() < .5:
        i = int(al.integers(len(ring)))
        if lon[i] > 4:
            a, bb = ring[i], ring[(i + 1) % len(ring)]
            d = (bb - a) / lon[i]
            q = a + d * al.uniform(.3, .7) * lon[i]
            F.pan_lierre(M, (q[0] - d[1] * (ep / 2 + .03), y0 + al.uniform(2.6, max(2.8, E * niv - .3)), q[1] + d[0] * (ep / 2 + .03)), (d[0], 0, d[1]), 2.6, 3.4, (-d[1], 0, d[0]))
    return dict(g=genre, niv=niv, h=round(faite, 1))


def cellule(a):
    cle, ids, vite = a
    i, j = cle
    o = ((i + .5) * CASE, (j + .5) * CASE)
    al = np.random.default_rng(abs(1000003 + i * 131 + j * 7919))
    M = outils.Module(int(al.integers(1 << 30)))
    M.densite = 3.0 if vite else 5.0
    mods = mobilier(M)
    routes = unary_union([LineString(v["p"]) for v in D["voies"] if v["c"] not in ("rail",) and len(v["p"]) > 1 and LineString(v["p"]).distance(Point(o)) < 400]) if D["voies"] else Point(0, 0)
    out = []
    for k in ids:
        b = dict(D["bati"][k], y=SOLS[str(k)], fond=FOND.get(str(k), 1.6))
        try:
            r = batiment(M, b, o, mods, routes, al)
        except Exception as e:
            print("raté", k, repr(e)[:120], flush=True)
            r = None
        if r:
            c = Polygon(b["p"]).minimum_rotated_rectangle
            out.append(dict(r, id=k, y=b["y"], rect=[[round(x, 1), round(z, 1)] for x, z in list(c.exterior.coords)[:4]]))
    nom = f"cz_{i}_{j}".replace("-", "m")
    if "--compte" in sys.argv:
        print(nom, len(ids), {c: getattr(M, c).n for c in "SPDG"}, flush=True)
        return nom, o, out
    if not out:
        return None
    outils.cuis(M, nom, .08 if vite else .3)
    return nom, o, out


if __name__ == "__main__":
    par = {}
    for k, b in enumerate(D["bati"]):
        if str(k) not in SOLS:
            continue
        c = np.mean(b["p"], 0)
        par.setdefault((int(math.floor(c[0] / CASE)), int(math.floor(c[1] / CASE))), []).append(k)
    q = [a for a in sys.argv[1:] if a[0] != "-"]
    if q:
        par = {k: v for k, v in par.items() if f"{k[0]}_{k[1]}" in q}
    outils.albedos()
    vite = "--vite" in sys.argv
    print(len(par), "carrés,", sum(map(len, par.values())), "bâtiments", flush=True)
    res = []
    with Pool(4) as p:
        for r in p.imap_unordered(cellule, [(k, v, vite) for k, v in sorted(par.items(), key=lambda t: -len(t[1]))], chunksize=1):
            if r:
                res.append(r)
    f = Path("/tmp/pc/cz_modules.json")
    anc = {m[0]: m for m in json.load(open(f))} if f.exists() and q else {}
    anc.update({n: [n, o[0], o[1], l] for n, o, l in res})
    json.dump(list(anc.values()), open(f, "w"))
