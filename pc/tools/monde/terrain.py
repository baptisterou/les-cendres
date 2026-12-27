#!/usr/bin/env python3
"""Façonne le relief de la baie : côtes, montagnes érodées, gorge, lac, plateformes et routes.
Usage : python3 pc/tools/monde/terrain.py [apercu.png]   (prérequis : /tmp/erosion)
Écrit assets/monde/hauteur.bin (R32F), masques.png (forêt, route, ville, trou) et /tmp/pc/routes.json."""
import json
import math
import subprocess
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
import plan as P

RACINE = Path(__file__).resolve().parent.parent.parent
N, PAS = P.N, P.PAS
X, Z = P.tableau()


def bruit(graine, bas, haut, beta=1.0):
    r = np.random.default_rng(graine)
    f = np.fft.rfft2(r.standard_normal((N, N)).astype(np.float32))
    d = np.hypot(np.fft.fftfreq(N, 1 / N)[:, None], np.fft.rfftfreq(N, 1 / N)[None])
    g = np.where((d >= bas) & (d <= haut), 1 / np.maximum(d, 1) ** beta, 0)
    v = np.fft.irfft2(f * g, s=(N, N)).astype(np.float32)
    return v / v.std()


def seuil(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def px(p):
    return [((x + P.DEMI) / PAS, (z + P.DEMI) / PAS) for x, z in p]


def masque(dessine):
    im = Image.new("L", (N, N))
    dessine(ImageDraw.Draw(im))
    return np.asarray(im) > 0


def distance(m):
    """Distance signée en mètres : positive dans le masque."""
    return ((distance_transform_edt(m) - distance_transform_edt(~m)) * PAS).astype(np.float32)


def ligne(pts, largeurs):
    def f(d):
        for (a, b), w in zip(zip(px(pts[:-1]), px(pts[1:])), largeurs):
            r = w / PAS
            d.line([a, b], fill=255, width=max(1, int(round(2 * r))))
            d.ellipse([b[0] - r, b[1] - r, b[0] + r, b[1] + r], fill=255)
    return masque(f)


def lit(h, x, z):
    return map_coordinates(h, [(np.asarray(z) + P.DEMI) / PAS, (np.asarray(x) + P.DEMI) / PAS], order=1, mode="nearest")


def main():
    # ------------------------------------------------ terre et mer
    b1, b2, b3 = bruit(1, 2, 60, 1.6), bruit(2, 3, 400, 1.9), bruit(3, 10, 700, 1.7)
    t = -.6 * X + .8 * Z
    cote = 1120 + b1 * 95 - 260 * np.exp(-((X + 2500) ** 2 + (Z + 200) ** 2) / 700 ** 2) + 240 * np.exp(-((X - 2300) ** 2 + (Z - 2400) ** 2) / 900 ** 2)
    terre = t < cote
    rb = np.hypot(X - P.BAIE[0], Z - P.BAIE[1])
    terre &= rb > P.BAIE[2] + b1 * 9
    terre |= np.hypot((X + 1720) / 1.25, Z - 1230) < 70 + b1 * 12          # l'île du phare
    terre |= (np.abs(X - 60) < 180) & (np.abs(Z - 1240) < 255)             # le port, remblayé
    terre |= (np.abs(X - 560) < 115) & (np.abs(Z - 1800) < 95)
    r = P.lisse(P.RIVIERE, 12)
    riv = ligne(r[:, :2], r[:, 2])
    dmer, driv = distance(terre), distance(riv)
    # ------------------------------------------------ grand relief
    m = (X - Z) / math.sqrt(2)
    monts = seuil(m, 700, 3300) * seuil(-Z, -900, 900)
    ouest = seuil(-Z, 700, 2400) * (1 - seuil(X, -500, 600))
    sud = seuil(X, 1500, 2600) * seuil(Z, 300, 1500)
    crete = 1 - np.abs(bruit(5, 2, 14, 1.35)) * .75
    crete = np.clip(crete, -.6, 1) * .7 + (1 - np.abs(bruit(6, 8, 60, 1.5)) * .7).clip(-.6, 1) * .3
    h = 6 + 26 * seuil(dmer, 40, 900)
    h += monts * (150 + 235 * crete + 26 * b3)
    h += ouest * (60 + 85 * crete + 14 * b3) + sud * (22 + 26 * b2)
    h += b2 * 7 * seuil(dmer, 100, 900) + b3 * 1.6 * seuil(dmer, 20, 200)
    for x, z, a, s in ((820, -2540, 210, 420), (-620, -1720, 46, 420), (2400, -2500, 60, 700), (-2500, -2300, 120, 800), (1500, -2300, 70, 420)):
        h += a * np.exp(-((X - x) ** 2 + (Z - z) ** 2) / (2 * s * s))
    # ------------------------------------------------ érosion
    f = Path("/tmp/pc"); f.mkdir(exist_ok=True)
    np.concatenate([h.astype(np.float32).ravel(), seuil(h, 14, 70).astype(np.float32).ravel()]).tofile(f / "h.bin")
    subprocess.run(["/tmp/erosion", str(f / "h.bin"), str(N), "900000", "7"], check=True)
    h = np.fromfile(f / "h.bin", np.float32).reshape(N, N)
    h = gaussian_filter(h, .7)
    h = np.where(dmer > 30, np.maximum(h, 3.5 + b2 * .8), h)
    # ------------------------------------------------ rivages : falaises au large, plage dans la baie
    plage = np.exp(-(np.maximum(0, np.hypot(X + 1100, Z - 40) - 520) / 260) ** 2)
    l = 60 * (1 - plage) + 190 * plage
    bas = 1.2 + 3.2 * seuil(dmer, 0, l * .8)
    w = seuil(dmer, 8 + plage * 60, 50 + plage * 180 + 40 * np.abs(b1))
    h = np.where(dmer > 0, bas * seuil(dmer, -2, 26 + 60 * plage) * (1 - w) + h * w, h)
    fond = -1.6 - np.minimum(38, (-dmer) * (.055 + .05 * (1 - plage))) - np.abs(b2) * 1.5 * seuil(-dmer, 20, 200)
    h = np.where(dmer <= 0, fond * seuil(-dmer, -6, 14), h)
    # ------------------------------------------------ ville en éventail
    ang = np.degrees(np.arctan2(Z - P.BAIE[1], X - P.BAIE[0]))
    r0, r1, a0, a1 = P.VILLE
    dv = np.minimum(np.minimum(rb - r0, r1 - rb), np.minimum(ang - a0, a1 - ang) * rb * math.pi / 180)
    wv = seuil(dv, -190, 0)
    hv = 3.6 + np.maximum(0, rb - 860) * .021 + b1 * .8 * seuil(rb, 900, 1200)
    h = np.where(dmer > 0, h * (1 - wv) + hv * wv, h)
    quai = (np.abs(dv) < 1e9) & (ang > a0 - 4) & (ang < 60) & (dmer <= 0) & (dmer > -60) & (rb < 860)
    h = np.where(quai, np.minimum(h, -4.5), h)
    # ------------------------------------------------ rivière, gorge, lac
    dl = distance(masque(lambda d: d.polygon(px(P.LAC_POLY), fill=255)))
    berge = seuil(dl, -230, -10)
    h = np.maximum(h, (P.LAC + 14 + b2 * 6) * berge * (berge > .5) + h * (berge <= .5))
    fl = seuil(driv, -210 + 60 * seuil(h, 60, 200), 0) ** 1.6
    lit_r = np.where(driv > 0, -1.5 - np.minimum(5.5, driv * .16), 2.2)
    lit_r = np.where(dmer < 0, np.minimum(h, lit_r), lit_r)
    fl = np.where(dmer < 0, 0, fl)
    h = np.where(driv > 0, lit_r, h * (1 - fl) + np.minimum(h, 2.2 + np.maximum(0, -driv) * .02) * fl)
    h = np.where(dl > -4, np.minimum(h, P.LAC - 1 - np.minimum(62, np.maximum(0, dl) * .62)), h)
    # adoucit les parois de la gorge et du lac, sans les effacer
    ab = np.exp(-(np.minimum(np.abs(driv), np.abs(dl)) / 45) ** 2) * seuil(h, 3, 25)
    h = h * (1 - ab) + gaussian_filter(h, 2.6) * ab
    # le verrou rocheux où s'accroche le barrage : deux épaules, une entaille
    bx, bz = P.BARRAGE
    ux, uz = -.62, .78                                      # l'aval
    al_, tr_ = (X - bx) * ux + (Z - bz) * uz, (X - bx) * uz - (Z - bz) * ux
    ep_ = seuil(np.abs(tr_), 34, 105) * np.exp(-(al_ / 95) ** 2) * (np.abs(tr_) < 330)
    h = np.where(np.abs(tr_) < 330, h * (1 - ep_) + np.maximum(h, P.LAC + 22 + b2 * 5) * ep_, h)
    h = np.where((np.abs(al_) < 26) & (np.abs(tr_) < 40), np.minimum(h, 3), h)
    # ------------------------------------------------ plateformes
    for nom, (x, z, a, b, y, adou) in P.PADS.items():
        d = np.hypot(np.maximum(np.abs(X - x) - a, 0), np.maximum(np.abs(Z - z) - b, 0))
        w = 1 - seuil(d, 6, adou)
        if nom in ("port", "chantier_naval"):
            w = np.where(dmer > 0, w, 0)
        h = h * (1 - w) + y * w
    # gradins de la carrière
    x, z, a, b, y, _ = P.PADS["carriere"]
    d = np.maximum(np.abs(X - x) - a, np.abs(Z - z) - b)
    g = y + np.floor(np.maximum(0, d + b1 * 5) / 17) * 11
    h = np.where((d > 0) & (d < 120), np.minimum(h, g), h)
    # ------------------------------------------------ routes : le terrain s'aplanit sous elles
    routes = []
    route_m = np.zeros((N, N), np.float32)
    tout = [("autoroute", 21.0, P.AUTOROUTE), ("rail", 6.5, P.RAIL)] + P.ROUTES
    noeuds = {}
    for nom, larg, pts in tout:
        q = P.lisse(pts, 4)
        y = lit(h, q[:, 0], q[:, 1])
        sig = 18 if nom in ("autoroute", "rail") else 9
        if nom in ("autoroute", "rail", "pont"):          # elles enjambent l'eau et les creux
            eau = np.maximum(lit(driv, q[:, 0], q[:, 1]), -lit(dmer, q[:, 0], q[:, 1])) > -8
            y = np.where(eau, 14.0, y)
        y = np.pad(y, 80, mode="edge")
        y = gaussian_filter(y, sig)[80:-80]
        if nom == "autoroute":                              # viaduc urbain
            rr = np.hypot(q[:, 0] - P.BAIE[0], q[:, 1] - P.BAIE[1])
            aa = np.degrees(np.arctan2(q[:, 1] - P.BAIE[1], q[:, 0] - P.BAIE[0]))
            leve = seuil(q[:, 0], -1250, -950) * (1 - seuil(q[:, 0], 1560, 1720))
            y = gaussian_filter(np.pad(y, 80, mode="edge"), 30)[80:-80] + leve * 10.5
        if nom == "pont":
            a, b = P.PONT
            s = ((q[:, 0] - a[0]) * (b[0] - a[0]) + (q[:, 1] - a[1]) * (b[1] - a[1])) / ((b[0] - a[0]) ** 2 + (b[1] - a[1]) ** 2)
            c = np.exp(-((np.clip(np.abs(s - .5) - .42, 0, 9)) / .20) ** 2)
            y = y * (1 - c) + (21 + 5 * (1 - (2 * np.clip(s, 0, 1) - 1) ** 2)) * c
        else:
            for bout in (0, -1):                            # raccord aux routes déjà posées
                for (ex, ez), ey in noeuds.items():
                    if math.hypot(q[bout, 0] - ex, q[bout, 1] - ez) < 6:
                        n = np.arange(len(q)) if bout == 0 else np.arange(len(q))[::-1]
                        y += (ey - y[bout]) * np.exp(-(n * 4 / 60.) ** 2)
        for i in range(0, len(q)):
            noeuds[(q[i, 0], q[i, 1])] = y[i]
        sol = lit(h, q[:, 0], q[:, 1])
        haut = y - sol > 3.2                                 # tablier au-dessus du sol : pas de remblai
        if nom not in ("autoroute", "rail", "pont"):
            haut[:] = False
        # peint l'altitude de la route dans une grille, puis mélange selon la distance
        im = np.full((N, N), np.nan, np.float32)
        ix = np.round((q[:, 0] + P.DEMI) / PAS).astype(int).clip(0, N - 1); iz = np.round((q[:, 1] + P.DEMI) / PAS).astype(int).clip(0, N - 1)
        ok = ~haut
        if ok.any():
            im[iz[ok], ix[ok]] = y[ok]
            dd, (jz, jx) = distance_transform_edt(np.isnan(im), return_indices=True)
            dd = dd * PAS
            talus = larg / 2 + 3 + 26 * seuil(np.abs(h - im[jz, jx]), 0, 14)
            w = 1 - seuil(dd, larg / 2 + 2.5, talus + 7)
            h = h * (1 - w) + (im[jz, jx] - .12) * w
            route_m = np.maximum(route_m, 1 - seuil(dd, larg / 2, larg / 2 + 4))
        routes.append(dict(nom=nom, larg=larg, pts=[[round(float(v), 2) for v in (a, c, b)] for a, b, c in zip(q[:, 0], q[:, 1], y)], haut=haut.astype(int).tolist()))
    # ------------------------------------------------ masques
    trou = np.zeros((N, N), bool)
    for nom, g in P.GRANDS.items():
        (x, _, z), (x0, z0, x1, z1) = g["p"], g["rect"]
        trou |= (X >= x + x0 + 1) & (X < x + x1 - 4) & (Z >= z + z0 + 1) & (Z < z + z1 - 4)
    gy, gx = np.gradient(h, PAS)
    pente = np.hypot(gx, gy)
    foret = seuil(bruit(9, 3, 40, 1.2) + monts * 1.0 + ouest * 1.3 + sud * .1, -.15, .9) * (1 - seuil(pente, .75, 1.15)) * seuil(h, 5, 12) * (1 - seuil(h, 330, 420)) * (1 - wv)
    foret *= 1 - gaussian_filter(route_m, 1.5).clip(0, .5) * 2
    for nom, (x, z, a, b, y, adou) in P.PADS.items():
        d = np.hypot(np.maximum(np.abs(X - x) - a, 0), np.maximum(np.abs(Z - z) - b, 0))
        foret *= seuil(d, 8, 40)
    foret *= seuil(-driv, 4, 14) * seuil(-dl, 3, 14)
    champs = seuil(np.exp(-((X - 2250) ** 2 + (Z - 1950) ** 2) / 620 ** 2) + np.exp(-((X + 1900) ** 2 + (Z + 1500) ** 2) / 420 ** 2) + .8 * np.exp(-((X + 2300) ** 2 + (Z + 700) ** 2) / 600 ** 2), .35, .6)
    foret *= 1 - .88 * champs
    out = RACINE / "assets/monde"
    out.mkdir(parents=True, exist_ok=True)
    h.astype(np.float32).tofile(out / "hauteur.bin")
    u = lambda v: (np.clip(v, 0, 1) * 255).astype(np.uint8)
    Image.fromarray(np.stack([u(foret), u(route_m), u(np.maximum(wv * (dmer > 0), 0)), np.where(trou, 0, 255).astype(np.uint8)], -1), "RGBA").save(out / "masques.png", compress_level=3)
    u(champs).tofile(f / "champs.bin")
    json.dump(routes, open(f / "routes.json", "w"))
    print(f"relief {h.min():.0f} à {h.max():.0f} m, forêt {foret.mean() * 100:.0f} %")
    if len(sys.argv) > 1:
        om = np.clip(.55 - gx * .5 + gy * .5, .1, 1.3)
        c = np.stack([.42 + h / 900, .47 + h / 1100 - foret * .16, .33 + h / 900 - foret * .1], -1) * om[..., None]
        c[h < 0] = np.stack([.05 + 0 * h, .22 + h / 300, .34 + h / 260], -1)[h < 0]
        c[(dl > 0)] = (.1, .3, .4)
        c = c * (1 - .7 * route_m[..., None]) + .7 * route_m[..., None] * .15
        im = Image.fromarray(u(c)); d = ImageDraw.Draw(im)
        for r_ in routes:
            d.line(px([(p[0], p[2]) for p in r_["pts"]]), fill=(230, 180, 60) if r_["nom"] != "rail" else (200, 80, 80), width=2)
        for r_ in P.RAYONS:
            d.line(px([P.polaire(r_, a) for a in np.linspace(P.ANGLES[0], P.ANGLES[-1], 40)]), fill=(240, 240, 240))
        for a in P.ANGLES:
            d.line(px([P.polaire(P.RAYONS[0], a), P.polaire(P.RAYONS[-1], a)]), fill=(240, 240, 240))
        for nom, (x, z, a, b, *_) in P.PADS.items():
            q = px([(x - a, z - b), (x + a, z + b)]); d.rectangle([q[0], q[1]], outline=(255, 60, 60)); d.text(q[0], nom, fill=(255, 255, 0))
        im.resize((1400, 1400)).save(sys.argv[1])


if __name__ == "__main__":
    main()
