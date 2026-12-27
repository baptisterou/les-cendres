#!/usr/bin/env python3
"""Corrèze (19800), l'arrière-pays de la baie : le vrai bourg à taille réelle, du Neupont à la côte du Bech.
Se lance après monde.py : python3 correze.py [--vite]
Lit tools/monde/correze/ (voir correze_donnees.py), prolonge le terrain de la baie vers le nord
(hauteur.bin, normale.bin, masques.png, arbres.bin, carte.png passent de 2048 à 3520 lignes),
ajoute « correze » à plan.json et bâtit les modules cz_* : maisons creuses et meublées, rues, rivière."""
import gzip
import json
import math
import shutil
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, distance_transform_edt, map_coordinates, binary_dilation, uniform_filter
import plan as P

ICI = Path(__file__).resolve().parent
A = ICI.parent.parent / "assets/monde"
TMP = Path("/tmp/pc")
N, PAS, DEMI = P.N, P.PAS, P.DEMI
NORD = 4416.0                                  # ce que Corrèze ajoute au nord de la baie
NZ = int(NORD / PAS)                           # 1472 lignes
Z0 = -DEMI - NORD
BAS = 200.0                                    # l'altitude réelle, moins ceci
ESPECES = ["sapin0", "sapin1", "chene0", "chene1", "pin", "bouleau", "platane", "palmier", "mort", "buisson0", "buisson1", "buisson2"]
LARGEUR = dict(motorway=10.0, primary=7.0, secondary=6.6, tertiary=6.0, residential=5.0, unclassified=4.6, living_street=4.6, service=3.4, unknown=3.4,
               track=2.8, path=1.5, footway=1.6, steps=1.6, rail=3.2)
TERRE = ("track", "path", "footway", "steps")
al = np.random.default_rng(19800)
D = json.load(gzip.open(ICI / "correze/plan.json.gz", "rt"))


def baie(nom, lignes):
    """La version de monde.py, gardée de côté pour pouvoir relancer ce script seul."""
    f, g = A / nom, TMP / ("baie_" + nom)
    frais = Image.open(f).size[1] == N if nom.endswith("png") else not json.load(open(f)).get("correze") if nom.endswith("json") else f.stat().st_size == N * lignes if lignes else False
    if nom == "arbres.bin":                               # frais tant que ce n'est pas le fichier que nous avons écrit nous-mêmes
        m = TMP / "cz_arbres.taille"
        frais = not m.exists() or f.stat().st_size != int(m.read_text())
    if frais or not g.exists():
        shutil.copy2(f, g)
    return g


def px(q):
    return [((x + DEMI) / PAS, (z - Z0) / PAS) for x, z in q]


def trame(polys, val=255, l=None, w=1):
    im = Image.new("L", (N, NZ))
    d = ImageDraw.Draw(im)
    for p in polys:
        if l:
            d.line(px(p), fill=val, width=w)
        elif len(p) > 2:
            d.polygon(px(p), fill=val)
    return np.asarray(im)


def sols(H, q):
    q = np.asarray(q, float)
    return map_coordinates(H, [(q[:, 1] - Z0) / PAS, (q[:, 0] + DEMI) / PAS], order=1, mode="nearest")


def terrain():
    Hb = np.fromfile(baie("hauteur.bin", N * 4), np.float32).reshape(N, N)
    R = np.load(ICI / "correze/relief.npz")["h"].astype(np.float32) / 10 - BAS
    H = gaussian_filter(R, .9)
    # rivière et étangs : un plan d'eau lisse, le lit creusé dessous
    eau = trame([e["p"] for e in D["eaux"]]) > 0
    for c in D["cours"]:
        if c["c"] == "river":
            eau |= trame([c["p"]], l=True, w=3) > 0
    k = gaussian_filter(eau.astype(np.float32), 7) + 1e-6
    niveau = gaussian_filter(np.where(eau, H, 0), 7) / k
    dedans = distance_transform_edt(eau) * PAS
    dehors, (iz, ix) = distance_transform_edt(~eau, return_indices=True)
    niveau = niveau[iz, ix]                                  # le niveau de l'eau la plus proche
    H = np.where(eau, niveau - np.minimum(2.2, .35 + dedans * .28), np.maximum(H, niveau + np.clip(dehors * PAS * .22, 0, .9) - 1e3 * (dehors * PAS > 9)))
    ru = trame([c["p"] for c in D["cours"] if c["c"] != "river"], l=True, w=2) > 0
    H -= gaussian_filter(ru.astype(np.float32), 1.0) * 1.4 * ~eau
    # voies : la chaussée ne penche pas en travers
    route = np.zeros((NZ, N), np.float32)
    terre = np.zeros((NZ, N), np.float32)
    for v in D["voies"]:
        w = LARGEUR.get(v["c"], 4.0)
        t = trame([v["p"]], l=True, w=max(1, int(round((w + 1.5) / PAS))))
        if v["c"] in TERRE:
            terre = np.maximum(terre, t / 255.)
        elif v["c"] != "rail":
            route = np.maximum(route, t / 255.)
    lisse = gaussian_filter(H, 2.2)
    w = gaussian_filter(np.maximum(route, terre * .6), .8) * ~eau
    H = H * (1 - w) + lisse * w
    # bâtiments : chacun sur son palier
    num = np.zeros((NZ, N), np.int32)
    im = Image.new("I", (N, NZ)); d = ImageDraw.Draw(im)
    for i, b in enumerate(D["bati"]):
        c = np.array(b["p"])
        b["hors"] = not (-DEMI + 6 < c[:, 0].min() and c[:, 0].max() < DEMI - 6 and Z0 + 6 < c[:, 1].min() and c[:, 1].max() < -DEMI - 420)
        if not b["hors"]:
            d.polygon(px(b["p"]), fill=i + 1); d.line(px(b["p"]), fill=i + 1, width=2)
    num = np.asarray(im)
    sol = np.zeros(len(D["bati"]) + 1, np.float32)
    for i, b in enumerate(D["bati"]):
        c = np.array(b["p"])
        if b["hors"]:
            continue
        v = sols(H, np.concatenate([c, c.mean(0, keepdims=True)]))
        sol[i + 1] = float(np.percentile(v, 60))
        b["y"] = round(float(sol[i + 1]), 2)
    dist, (iz, ix) = distance_transform_edt(num == 0, return_indices=True)
    pz, px_ = iz, ix
    w = np.clip(1 - (dist * PAS - 2.0) / 7, 0, 1); w = w * w * (3 - 2 * w)
    H = H * (1 - w) + (sol[num[iz, ix]] - .12) * w
    bati = num > 0
    # raccord avec les collines de la baie
    t = np.clip((np.arange(NZ) * PAS - (NORD - 560)) / 560, 0, 1)[:, None]; t = t * t * (3 - 2 * t)
    k = int(560 / PAS) + 1                                   # la baie vue dans un miroir : le raccord est continu
    mir = np.zeros_like(H); mir[-k:] = Hb[:k][::-1]
    H = H * (1 - t) + mir * t
    # dans le raccord, les collines de la baie reviennent : chaque route s'y taille un lit au profil doux
    r0 = NZ - k - 40
    B = H[r0:].copy()
    loin = distance_transform_edt(~bati[r0:]) * PAS
    for v in D["voies"]:
        if v["c"] == "rail" or len(v["p"]) < 2:
            continue
        for q in morceaux(v["p"], Z0 + r0 * PAS + 4):
            if len(q) < 3:
                continue
            larg = LARGEUR.get(v["c"], 4.0)
            y = sols(H, q)
            y = gaussian_filter(np.pad(y, 60, mode="edge"), 7 if v["c"] not in TERRE else 3)[60:-60]
            im = np.full(B.shape, np.nan, np.float32)
            ix = np.round((q[:, 0] + DEMI) / PAS).astype(int).clip(0, N - 1); iz = (np.round((q[:, 1] - Z0) / PAS).astype(int) - r0).clip(0, len(B) - 1)
            im[iz, ix] = y
            j0, j1 = max(0, ix.min() - 20), min(N, ix.max() + 21)
            dd, (jz, jx) = distance_transform_edt(np.isnan(im[:, j0:j1]), return_indices=True)
            dd *= PAS
            cible = im[:, j0:j1][jz, jx]
            w = 1 - np.clip((dd - larg / 2 - 2) / (5 + 12 * np.clip(np.abs(B[:, j0:j1] - cible) / 8, 0, 1)), 0, 1)
            w = w * w * (3 - 2 * w) * np.clip((np.arange(len(B)) - 20) / 60, 0, 1)[:, None] * np.clip((loin[:, j0:j1] - 3) / 5, 0, 1) * ~eau[r0:, j0:j1]
            B[:, j0:j1] = B[:, j0:j1] * (1 - w) + (cible - .1) * w
    H[r0:] = B
    # le raccord a déplacé le sol sous les maisons du sud : chacune retrouve son palier sur le relief définitif
    for i, b in enumerate(D["bati"]):
        if b["hors"]:
            continue
        c = np.array(b["p"])
        v = sols(H, np.concatenate([c, c.mean(0, keepdims=True)]))
        if abs(float(np.percentile(v, 60)) + .12 - sol[i + 1]) > .3:      # seules celles dont le sol a vraiment bougé
            sol[i + 1] = float(np.percentile(v, 60))
            b["y"] = round(float(sol[i + 1]), 2)
    w = np.clip(1 - (dist * PAS - 2.0) / 7, 0, 1); w = w * w * (3 - 2 * w)
    H = H * (1 - w) + (sol[num[pz, px_]] - .12) * w
    return H.astype(np.float32), Hb, eau, niveau, route, terre, bati


def morceaux(p, zmin=-1e9, pas=4.0):
    """La voie rééchantillonnée tous les 4 m, coupée net aux bords du monde : ses tronçons entre zmin et le raccord avec la baie."""
    p = np.array(p, float)
    d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
    if d[-1] < 2:
        return []
    t = np.linspace(0, d[-1], max(2, int(d[-1] / pas) + 1))
    q = np.stack([np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])], 1)
    zmax = -DEMI
    ok = (np.abs(q[:, 0]) < DEMI - 4) & (q[:, 1] > max(Z0 + 4, zmin)) & (q[:, 1] <= zmax)
    out, i = [], 0
    while i < len(q):
        if not ok[i]:
            i += 1; continue
        j = i
        while j + 1 < len(q) and ok[j + 1]:
            j += 1
        m = [q[k_] for k_ in range(i, j + 1)]
        for bout, vois in ((0, i - 1), (-1, j + 1)):         # le point exact sur le raccord
            if 0 <= vois < len(q) and q[vois, 1] > zmax:
                a, b = m[bout], q[vois]
                c = a + (b - a) * (zmax - a[1]) / (b[1] - a[1])
                m.insert(0, c) if bout == 0 else m.append(c)
        if len(m) > 1:
            out.append(np.array(m))
        i = j + 1
    return out


def masques(H, eau, route, terre, bati):
    gy, gx = np.gradient(H, PAS); pente = np.hypot(gx, gy)
    g = gaussian_filter(al.standard_normal((NZ, N)).astype(np.float32), 10); g /= g.std()
    bois = trame([b["p"] for b in D["bois"]]) > 0
    pres = trame([b["p"] for b in D["pres"]]) > 0
    pres &= ~bois
    cours = distance_transform_edt(~(trame([c["p"] for c in D["cours"]], l=True, w=1) > 0)) * PAS
    # là où la carte ne dit rien : bois sur les pentes et le long des ruisseaux, prés ailleurs
    # les vrais bois, éclaircis par grandes clairières ; ailleurs des arbres seulement sur les pentes raides et au bord des ruisseaux
    gg = gaussian_filter(al.standard_normal((NZ, N)).astype(np.float32), 34); gg /= gg.std()
    F = np.where(bois & (gg > .45), .86 + g * .06, np.where(pres, .0, np.clip((pente - .62) * 5 + (cours < 10) * .6, 0, .82)))
    proche = distance_transform_edt(~(bati | (route > .3))) * PAS
    F = np.where(proche < 9, 0, F * np.clip((proche - 9) / 14, 0, 1) if True else F)
    F[eau] = 0
    MK = np.zeros((NZ, N, 4), np.uint8)
    MK[..., 0] = np.clip(gaussian_filter(F, 1.2) * 255, 0, 255)
    MK[..., 1] = np.clip(gaussian_filter(np.maximum(terre * 215, (distance_transform_edt(~eau) * PAS < 4) * 150), .7), 0, 255)
    cour = gaussian_filter((distance_transform_edt(~bati) * PAS < 5).astype(np.float32), 1.5)
    MK[..., 2] = np.clip(np.maximum(cour * 120, gaussian_filter(route, .6) * 60), 0, 255)
    MK[..., 3] = np.where(bati | (route > .3) | (terre > .3) | eau, 170, 255)
    return MK, F, pres


def arbres(H, F, MK, eau, route, terre, bati, pres):
    pas = 5.0
    X, Z = np.meshgrid(np.arange(-DEMI + 4, DEMI - 4, pas), np.arange(Z0 + 4, -DEMI - 2, pas))
    X = X + al.uniform(-2.2, 2.2, X.shape); Z = Z + al.uniform(-2.2, 2.2, Z.shape)
    ix = ((X + DEMI) / PAS).astype(int).clip(0, N - 1); iz = ((Z - Z0) / PAS).astype(int).clip(0, NZ - 1)
    libre = ~(binary_dilation(bati, iterations=1) | (route > .2) | (terre > .4) | binary_dilation(eau, iterations=1))
    g = gaussian_filter(al.standard_normal((NZ, N)).astype(np.float32), 26); g /= g.std()
    g2 = gaussian_filter(al.standard_normal((NZ, N)).astype(np.float32), 9); g2 /= g2.std()
    # bocage : des haies le long des limites de parcelles, tirées d'un pavage tremblé
    u = (np.arange(N) * PAS)[None, :] + g2 * 26; v = (np.arange(NZ) * PAS)[:, None] + np.roll(g2, 300, 1) * 26
    haie = (np.minimum(np.abs((u / 150) % 1 - .5), np.abs((v / 115) % 1 - .5)) < .03) & (F < .3)
    jardin = (distance_transform_edt(~bati) * PAS < 22) & ~bati
    dens = np.clip(F * .9, 0, .86)
    # les haies sont plantées par biomes.py
    dens = np.maximum(dens, np.where(jardin, .10, np.where(F < .3, .012, 0)))
    r = al.random(X.shape)
    ok = (r < dens[iz, ix]) & libre[iz, ix]
    q, f, h = g[iz, ix], F[iz, ix], H[iz, ix]
    r = al.random(X.shape)
    # châtaigniers et chênes partout, plantations de résineux par grandes taches, bouleaux et buissons en lisière
    esp = np.where(q > .75, np.where(r < .7, 0, np.where(r < .9, 1, 5)),
                   np.where(q < -.9, np.where(r < .55, 4, np.where(r < .8, 1, 2)),
                            np.where(r < .40, 2, np.where(r < .72, 3, np.where(r < .84, 5, np.where(r < .93, 9, np.where(r < .97, 10, 8)))))))
    esp = np.where(haie[iz, ix], np.choose((r * 6).astype(int).clip(0, 5), [3, 9, 10, 2, 11, 5]), esp)
    esp = np.where(jardin[iz, ix], np.choose((r * 8).astype(int).clip(0, 7), [3, 6, 5, 9, 10, 11, 2, 6]), esp)
    e = al.uniform(.75, 1.3, X.shape)
    x, z, k, s = X[ok], Z[ok], esp[ok], e[ok]
    y = sols(H, np.stack([x, z], 1)) - .08
    t = np.stack([x, y, z, k, al.uniform(0, 6.283, len(x)), s], 1).astype(np.float32)
    c = (np.floor((t[:, 2] - Z0) / 256) * 24 + np.floor((t[:, 0] + DEMI) / 256)) * 16 + t[:, 3]
    return t[np.argsort(c, kind="stable")]


def voies(H, eau, niveau):
    """Chaussées posées sur le terrain, marquage, bas-côtés, chemins de terre, ponts de pierre là où la rue passe l'eau."""
    import outils
    from outils import Mat, Module
    M = Module(19)
    M.densite = 1
    asph = Mat("beton_sol", "gravats", .25, (.72, .72, .76))
    vieux = Mat("beton_sol", "gravats", .30, (.84, .83, .81))
    pav = Mat("beton_sol", "paves", .42, (1.16, 1.13, 1.06))
    pierre = Mat("pierre", "mousse", .25, (.95, .93, .88))
    blanc = Mat("peinture", "asphalte", .40, (1.08, 1.06, 1.0))
    bas_cote = Mat("gravats", "herbe", .40, (1.30, 1.22, 1.08))
    chemin = Mat("gravats", "herbe", .30, (1.42, 1.26, 1.02))
    RANG = dict(motorway=.115, primary=.105, secondary=.105, tertiary=.095, residential=.085, unclassified=.085, living_street=.08, service=.075, unknown=.075)
    large = binary_dilation(eau, iterations=2)
    ponts, long = 0, {}
    for v in D["voies"]:
        if v["c"] == "rail" or len(v["p"]) < 2:
            continue
        terre = v["c"] in TERRE
        w = LARGEUR.get(v["c"], 4.0) / 2
        gros = v["c"] in ("motorway", "primary", "secondary", "tertiary")
        for q in morceaux(v["p"]):
            long[v["c"]] = long.get(v["c"], 0) + 4 * (len(q) - 1)
            g = np.gradient(q, axis=0); g /= np.linalg.norm(g, axis=1, keepdims=True) + 1e-9
            n = np.stack([-g[:, 1], g[:, 0]], 1)
            y = np.maximum.reduce([sols(H, q + n * k * w) for k in (-1, -.5, 0, .5, 1)]) + (.05 if terre else RANG.get(v["c"], .08))
            sur = large[((q[:, 1] - Z0) / PAS).astype(int).clip(0, NZ - 1), ((q[:, 0] + DEMI) / PAS).astype(int).clip(0, N - 1)]
            pont = np.zeros(len(q), bool)
            i = 0
            while i < len(q):                                    # tablier tendu d'une rive à l'autre
                if sur[i]:
                    j = i
                    while j < len(q) and sur[j]:
                        j += 1
                    a, b = max(0, i - 2), min(len(q) - 1, j + 1)
                    haut = max(y[a], y[b], float(sols(niveau, q[i:j]).max()) + 2.4)
                    k = np.arange(a, b + 1)
                    bosse = np.sin(np.linspace(0, math.pi, len(k))) * .5
                    y[k] = np.maximum(y[k], np.linspace(max(y[a], haut - .4), max(y[b], haut - .4), len(k)) + bosse)
                    pont[a:b + 1] = True
                    ponts += 1
                    i = j
                else:
                    i += 1
            centre = math.hypot(q[0, 0] - 200, q[0, 1] + 6400) < 170
            mt = chemin if terre else pav if v["c"] in ("living_street",) or (v["c"] in ("residential", "service") and centre) else asph if gros else vieux
            P3 = lambda i, k, dy=0.0: np.array([q[i, 0] + n[i, 0] * k, y[i] + dy, q[i, 1] + n[i, 1] * k])
            trait = lambda i, u, l, f=1.0: M.quad(P3(i, u + l, .014), P3(i, u - l, .014), P3(i, u - l, .014) * (1 - f) + P3(i + 1, u - l, .014) * f, P3(i, u + l, .014) * (1 - f) + P3(i + 1, u + l, .014) * f, blanc, 9, inverse=True)
            for i in range(len(q) - 1):
                p_ = bool(pont[i] and pont[i + 1])
                M.quad(P3(i, w), P3(i, -w), P3(i + 1, -w), P3(i + 1, w), mt, 9, collision=p_, inverse=True)
                if not terre and not p_ and mt is not pav and v["c"] not in ("service", "unknown"):   # bas-côtés de grave
                    for s_ in (-1, 1):
                        a_, b_ = sorted((s_ * w, s_ * (w + .9)))
                        M.quad(P3(i, b_, -.03), P3(i, a_, -.03), P3(i + 1, a_, -.03), P3(i + 1, b_, -.03), bas_cote, 9, inverse=True)
                if gros and v["c"] != "motorway" and i % 3 != 2:                 # axe discontinu
                    trait(i, 0, .06)
                if v["c"] in ("motorway", "secondary", "primary"):               # rives continues
                    trait(i, w - .25, .06); trait(i, -w + .25, .06)
                if v["c"] == "motorway" and i % 3 == 0:                          # deux files
                    trait(i, 0, .07)
                if p_:
                    for s in (-1, 1):                                # parapets, flancs et dessous du tablier
                        a0, a1 = P3(i, s * (w + .15)), P3(i + 1, s * (w + .15))
                        M.boite((a0 + a1) / 2 + (0, .45, 0), (.34, .9, np.linalg.norm(a1 - a0) + .05), pierre, np.stack([np.array([n[i, 0], 0, n[i, 1]]), [0, 1, 0], norme3(a1 - a0)], 1), 9)
                        M.quad(P3(i, s * (w + .3), -1.1), P3(i + 1, s * (w + .3), -1.1), P3(i + 1, s * (w + .3)), P3(i, s * (w + .3)), pierre, 9, inverse=s < 0)
                    M.quad(P3(i, -w - .3, -1.1), P3(i, w + .3, -1.1), P3(i + 1, w + .3, -1.1), P3(i + 1, -w - .3, -1.1), pierre, 9, inverse=True)
                    if sur[i] and i % 3 == 0:                        # piles
                        c = P3(i, 0)
                        bas = float(sols(H, [q[i]])[0]) - .5
                        M.boite((c[0], (c[1] - 1.1 + bas) / 2, c[2]), (2 * w + .4, c[1] - 1.1 - bas, 1.5), pierre, math.atan2(n[i, 0], n[i, 1]) + math.pi / 2, 4)
    outils.cuis(M, "cz_voies", .1, (384.0, 4000.0, 384.0), fins=False)
    print("voies de Corrèze, km :", {k: round(x / 1000, 1) for k, x in long.items()})
    return ponts


def murets(H, eau, route, terre):
    """Chaque maison a son clos : un muret de pierre sèche autour du jardin, ouvert d'un portail, éboulé par endroits."""
    import outils
    from outils import Mat, Module
    from shapely.geometry import Polygon
    from shapely.strtree import STRtree
    g = np.random.default_rng(1980)
    M = Module(23)
    M.densite = 1
    pierre, mousse = Mat("pierre", "mousse", .30, (.90, .87, .80)), Mat("pierre", "mousse", .55, (.80, .80, .72))
    libre = ~(binary_dilation(route > .3, iterations=1) | (terre > .3) | binary_dilation(eau, iterations=2))
    polys = []
    for b in D["bati"]:
        if b.get("hors", True):
            continue
        p = Polygon(b["p"])
        polys.append(p if p.is_valid else p.buffer(0))
    arbre = STRtree(polys)
    clos, n, long = [], 0, 0.0
    for b, p in zip([b for b in D["bati"] if not b.get("hors", True)], polys):
        if not 35 < p.area < 420 or g.random() < .12:
            continue
        j = p.minimum_rotated_rectangle.buffer(g.uniform(5, 10), join_style=2)
        for k in STRtree(clos).query(j) if clos else []:   # les clos ne se chevauchent pas
            j = j.difference(clos[k].buffer(.2))
        if j.geom_type != "Polygon" or j.area < p.area * 1.5:
            continue
        clos.append(j)
        c = np.array(j.exterior.coords)
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(c, axis=0).T))]
        t = np.linspace(0, d[-1], max(4, int(d[-1] / 2.4) + 1))
        q = np.stack([np.interp(t, d, c[:, 0]), np.interp(t, d, c[:, 1])], 1)
        ok = libre[((q[:, 1] - Z0) / PAS).astype(int).clip(0, NZ - 1), ((q[:, 0] + DEMI) / PAS).astype(int).clip(0, N - 1)]
        y = sols(H, q)
        porte = g.integers(len(q))
        haut = g.uniform(.8, 1.25)
        for i in range(len(q) - 1):
            if not (ok[i] and ok[i + 1]) or abs(i - porte) < 1 or g.random() < .07:
                continue
            m = (q[i] + q[i + 1]) / 2
            if any(polys[k].distance(__import__("shapely").geometry.Point(m)) < 1.2 for k in arbre.query(__import__("shapely").geometry.Point(m).buffer(1.5))):
                continue
            dv = q[i + 1] - q[i]; L = float(np.hypot(*dv)); dv /= L
            h = haut * (g.uniform(.35, .7) if g.random() < .14 else g.uniform(.92, 1.06))
            y0, y1 = min(y[i], y[i + 1]) - .5, max(y[i], y[i + 1]) + h
            M.boite((m[0], (y0 + y1) / 2, m[1]), (.5, y1 - y0, L + .06), mousse if g.random() < .3 else pierre, np.stack([np.array([-dv[1], 0, dv[0]]), [0, 1, 0], np.array([dv[0], 0, dv[1]])], 1), 4, faces="xXYzZ")
            n += 1; long += L
    outils.cuis(M, "cz_murets", .1, (384.0, 4000.0, 384.0), fins=False)
    print("murets :", len(clos), "clos, %.1f km de mur" % (long / 1000), n, "tronçons")
    return clos


def norme3(v):
    return v / (np.linalg.norm(v) + 1e-9)


def riviere(H, eau, niveau):
    """Le plan d'eau de la Corrèze et des étangs, en triangles pour le jeu."""
    m = binary_dilation(eau, iterations=1)
    iz, ix = np.nonzero(m[:-1, :-1])
    x, z = ix * PAS - DEMI, iz * PAS + Z0
    f = lambda a, b: np.stack([x + a * PAS, niveau[iz + b, ix + a] - .14, z + b * PAS], 1)
    t = np.stack([f(0, 0), f(0, 1), f(1, 1), f(0, 0), f(1, 1), f(1, 0)], 1).astype(np.float32)
    t.tofile(A / "riviere.bin")
    return len(t) * 2


def recharges(H, eau, bati):
    """Une borne à chaque hameau, puis le long des routes : jamais plus de 550 m sans recharge."""
    pts, noms = [], []
    for v in D["voies"]:
        if v["c"] in TERRE or v["c"] in ("rail", "motorway") or len(v["p"]) < 2:
            continue
        p = np.array(v["p"], float)
        d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]
        t = np.arange(0, d[-1], 12.0)
        w = LARGEUR.get(v["c"], 4.0) / 2 + 2.2
        q = np.stack([np.interp(t, d, p[:, 0]), np.interp(t, d, p[:, 1])], 1)
        g = np.gradient(q, axis=0) if len(q) > 1 else np.array([[1., 0]]); g = g / (np.linalg.norm(g, axis=1, keepdims=True) + 1e-9)
        pts += list(q + np.stack([-g[:, 1], g[:, 0]], 1) * w)                 # sur le bas-côté
        noms += [v["nom"]] * len(q)
    pts = np.array(pts)
    libre = ~binary_dilation(eau | bati, iterations=3)
    ok = (np.abs(pts[:, 0]) < DEMI - 40) & (pts[:, 1] > Z0 + 40) & (pts[:, 1] < -DEMI - 30)
    ok &= libre[((pts[:, 1] - Z0) / PAS).astype(int).clip(0, NZ - 1), ((pts[:, 0] + DEMI) / PAS).astype(int).clip(0, N - 1)]
    pts, noms = pts[ok], [n for n, k in zip(noms, ok) if k]
    out = []
    lieux = sorted(D["lieux"], key=lambda l: math.hypot(l["p"][0] - 200, l["p"][1] + 6400))
    for l in lieux:
        d = np.hypot(pts[:, 0] - l["p"][0], pts[:, 1] - l["p"][1])
        if d.min() < 260 and all(math.hypot(o[1] - pts[d.argmin(), 0], o[2] - pts[d.argmin(), 1]) > 240 for o in out):
            out.append([l["nom"], float(pts[d.argmin(), 0]), float(pts[d.argmin(), 1])])
    loin = np.min([np.hypot(pts[:, 0] - o[1], pts[:, 1] - o[2]) for o in out], 0)
    while loin.max() > 550:
        i = int(np.argmax(np.where(loin > 550, -np.abs(loin - 700), -1e9)))
        pres = min(lieux, key=lambda l: math.hypot(l["p"][0] - pts[i, 0], l["p"][1] - pts[i, 1]))
        out.append([noms[i] or "Vers " + pres["nom"], float(pts[i, 0]), float(pts[i, 1])])
        loin = np.minimum(loin, np.hypot(pts[:, 0] - pts[i, 0], pts[:, 1] - pts[i, 1]))
    vus = {}
    for o in out:                                              # deux bornes ne portent pas le même nom
        vus[o[0]] = vus.get(o[0], 0) + 1
        if vus[o[0]] > 1:
            o[0] += " " + "I II III IV V VI VII VIII IX X XI XII".split()[min(vus[o[0]], 12) - 1]
    return [[n, round(x, 1), round(z, 1)] for n, x, z in out]


def carte(H, MK, eau):
    h = gaussian_filter(H, 1.2)
    gy, gx = np.gradient(h, PAS)
    om = np.clip(.5 - gx * .55 - gy * .55, 0, 1)
    c = np.stack([.105 + om * .10, .150 + om * .11, .175 + om * .10], -1)
    f = (MK[..., 0] / 255.)[..., None]
    c = c * (1 - .35 * f) + np.array([.08, .20, .15]) * .35 * f
    niv = np.abs((h / 25) % 1 - .5) > .5 - np.clip(np.hypot(gx, gy) * PAS / 25 * .6, .012, .4)
    c += niv[..., None] * .035
    c[eau] = (.10, .26, .36)
    im = Image.fromarray((np.clip(c, 0, 1) ** .8 * 255).astype(np.uint8)); d = ImageDraw.Draw(im)
    for v in D["voies"]:
        gros = v["c"] in ("primary", "secondary", "tertiary", "motorway")
        d.line(px(v["p"]), fill=(232, 176, 84) if v["c"] == "motorway" else (170, 120, 110) if v["c"] == "rail" else (150, 168, 168) if gros else (92, 112, 118) if v["c"] not in TERRE else (70, 86, 88),
               width=3 if gros else 2 if v["c"] not in TERRE else 1)
    for b in D["bati"]:
        d.polygon(px(b["p"]), fill=(150, 160, 158))
    bas = Image.open(baie("carte.png", 0)).convert("RGB")
    tout = Image.new("RGB", (N, NZ + N))
    tout.paste(im, (0, 0)); tout.paste(bas, (0, NZ))
    tout.save(A / "carte.png")


if __name__ == "__main__":
    H, Hb, eau, niveau, route, terre, bati = terrain()
    MK, F, pres = masques(H, eau, route, terre, bati)
    T = arbres(H, F, MK, eau, route, terre, bati, pres)
    ch = Image.new("L", (N * 3, NZ * 3)); dc = ImageDraw.Draw(ch)          # aucun arbre sur une chaussée ni sur un chemin
    for v in D["voies"]:
        if v["c"] != "rail" and len(v["p"]) > 1:
            dc.line([(x + DEMI, z - Z0) for x, z in v["p"]], fill=255, width=int(LARGEUR.get(v["c"], 4.0) + 2.5))
    ch = np.asarray(ch)
    gd = ch[(T[:, 2] - Z0).astype(int).clip(0, NZ * 3 - 1), (T[:, 0] + DEMI).astype(int).clip(0, N * 3 - 1)] == 0
    print("arbres ôtés des chaussées de Corrèze :", int((~gd).sum()))
    T = T[gd]
    bornes = recharges(H, eau, bati)                      # ni arbre ni haie sur une borne
    for b in bornes:
        T = T[np.hypot(T[:, 0] - b[1], T[:, 2] - b[2]) > 8.0]
    camp = ~(binary_dilation(bati, iterations=1) | (route > .2) | (terre > .4) | binary_dilation(eau, iterations=1)) & (distance_transform_edt(~bati) * PAS >= 22)
    camp &= ch.reshape(NZ, 3, N, 3).max((1, 3)) == 0
    xs = -DEMI + np.arange(N) * PAS; zs = Z0 + np.arange(NZ) * PAS
    for b in bornes:
        camp &= np.hypot(xs[None, :] - b[1], zs[:, None] - b[2]) > 9
    np.save(TMP / "cz_eau.npy", eau)
    np.save(TMP / "cz_campagne.npy", camp)                # la campagne libre, pour biomes.py
    Tb = np.fromfile(baie("arbres.bin", 0), np.float32).reshape(-1, 6)
    Tb = Tb[Tb[:, 2] > -DEMI]
    np.concatenate([T, Tb]).tofile(A / "arbres.bin")
    shutil.copy2(A / "arbres.bin", TMP / "arbres_avant_biomes.bin")
    (TMP / "cz_arbres.taille").write_text(str((A / "arbres.bin").stat().st_size))
    MKb = np.asarray(Image.open(baie("masques.png", 0)))
    Image.fromarray(np.concatenate([MK, MKb]), "RGBA").save(A / "masques.png", compress_level=3)
    HH = np.concatenate([H, Hb])
    HH.tofile(A / "hauteur.bin")
    n = np.stack(np.gradient(HH, PAS)[::-1], -1)
    n = -n / np.sqrt(1 + (n ** 2).sum(-1, keepdims=True))
    n.astype(np.float16).tofile(A / "normale.bin")
    carte(H, MK, eau)
    nt = riviere(H, eau, niveau)
    np_ = voies(H, eau, niveau) if "--sans-voies" not in sys.argv else 0
    if "--sans-voies" not in sys.argv:
        murets(H, eau, route, terre)
    json.dump(dict(lieux=[[l["nom"], l["p"][0], l["p"][1]] for l in D["lieux"]], bornes=bornes), open(A / "correze.json", "w"), ensure_ascii=False)
    print("recharges", len(bornes))
    print("rivière", nt, "triangles, ponts", np_)
    json.dump({str(i): b["y"] for i, b in enumerate(D["bati"]) if "y" in b}, open(TMP / "cz_sols.json", "w"))
    # profondeur des fondations : jusqu'au sol le plus bas autour de l'emprise, pour qu'aucun mur ne reste au-dessus du vide
    from scipy.ndimage import minimum_filter
    bas = minimum_filter(H, 3)
    fond = {}
    for i, b in enumerate(D["bati"]):
        if "y" in b:
            c = np.array(b["p"]); c = np.concatenate([c, (c + np.roll(c, 1, 0)) / 2])
            fond[str(i)] = round(float(np.clip(b["y"] - sols(bas, c).min() + 1.2, 1.6, 12.0)), 1)
    json.dump(fond, open(TMP / "cz_fond.json", "w"))
    np.save(TMP / "cz_H.npy", H); np.save(TMP / "cz_eau.npy", eau); np.save(TMP / "cz_niveau.npy", niveau.astype(np.float32))
    pl = json.load(open(baie("plan.json", 0)))
    mods = json.load(open(TMP / "cz_modules.json")) if (TMP / "cz_modules.json").exists() else []
    pl["correze"] = dict(modules=[m[:3] for m in mods], bati=[[b["id"], b["g"], b["niv"], b["y"], b["h"], b["rect"]] for m in mods for b in m[3]], lieux=[[l["nom"], l["p"][0], round(float(sols(H, [l["p"]])[0]), 1), l["p"][1]] for l in D["lieux"]])
    json.dump(pl, open(A / "plan.json", "w"))
    print("corrèze : relief", round(float(H.min())), "à", round(float(H.max())), "m, arbres", len(T), "bâtiments", sum(1 for b in D["bati"] if "y" in b), "eau", int(eau.sum() * 9), "m²")
