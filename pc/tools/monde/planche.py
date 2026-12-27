#!/usr/bin/env python3
"""Ajoute huit rangées à la planche des découpes : enseignes, panneaux, feuillages, fresques et graffitis de la baie.
Usage : python3 pc/tools/monde/planche.py (après drone/tools/gen_decoupes.py). Écrit assets/matieres/decoupes.png et planche.json."""
import json
import math
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter
Image.MAX_IMAGE_PIXELS = None

MOI = ICI = Path(__file__).resolve().parent
RACINE = ICI.parent.parent
OUTILS = RACINE.parent / "drone/tools"
src = (OUTILS / "gen_decoupes.py").read_text().split("\nsapin(); fougere()")[0].replace("Path(__file__).resolve().parent", f"Path({str(OUTILS)!r})")
exec(src)
al = np.random.default_rng(77)
B7, B6 = "../../assets/fonts/barlow-condensed-700.ttf", "../../assets/fonts/barlow-condensed-600.ttf"
SERIF, SERIFI = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf", "/usr/share/fonts/truetype/crosextra/Caladea-BoldItalic.ttf"
P1, P2, P3 = "permanent-marker-400.ttf", "sedgwick-ave-display-400.ttf", "rubik-wet-paint-400.ttf"


def ajuste(t, pol, taille, larg):
    f = police(pol, taille)
    while max(f.getlength(l) for l in t.split("\n")) > larg:
        taille -= 3
        f = police(pol, taille)
    return f


def enseigne(nom, col, lig, demi, t, pol, fond, enc, cadre=None):
    """Bandeau de 1024 x 256 : deux par case de deux colonnes."""
    if nom not in toiles:
        toile(nom, col, lig, 2, 1, fond)
    im = toiles[nom]
    b = Image.new("RGBA", (1024, 256), (0, 0, 0, 0))
    d = ImageDraw.Draw(b)
    d.rectangle([6, 10, 1017, 245], fill=fond + (255,))
    if cadre:
        d.rectangle([20, 24, 1003, 231], outline=cadre + (255,), width=6)
    f = ajuste(t, pol, 170, 900)
    d.text((515, 133), t, font=f, fill=nuance(fond, .45) + (255,), anchor="mm")
    d.text((511, 128), t, font=f, fill=enc + (255,), anchor="mm")
    b = vieillir(b, 900 + col * 7 + lig * 31 + demi, 2.1, .22)
    im.paste(b, (0, 256 * demi))


L = [("boulangerie", "BOULANGERIE", SERIF, (120, 52, 34), (238, 210, 150), (238, 210, 150)), ("cafe", "CAFÉ DU PORT", B7, (30, 62, 78), (240, 232, 208), None),
     ("librairie", "Librairie des Marées", SERIFI, (34, 66, 52), (232, 214, 168), (214, 180, 110)), ("cinema_etoile", "CINÉMA L'ÉTOILE", B7, (30, 26, 50), (248, 200, 90), (248, 200, 90)),
     ("pharmacie", "PHARMACIE", B7, (226, 230, 222), (32, 130, 82), (32, 130, 82)), ("hotel", "HÔTEL BELLEVUE", SERIF, (232, 220, 190), (140, 44, 40), (140, 44, 40)),
     ("coiffeur", "Chez Mireille", SERIFI, (206, 128, 132), (255, 246, 236), None), ("disques", "DISQUES 45", B7, (232, 130, 44), (36, 28, 36), None),
     ("epicerie", "ÉPICERIE", B7, (52, 104, 62), (244, 236, 200), None), ("garage", "GARAGE MODERNE", B7, (216, 176, 52), (32, 34, 44), (32, 34, 44)),
     ("tabac", "TABAC · PRESSE", B7, (168, 40, 34), (250, 240, 224), None), ("poisson", "POISSONNERIE", B7, (44, 108, 146), (246, 246, 236), (246, 246, 236)),
     ("fleurs", "Fleurs", SERIFI, (240, 226, 214), (132, 62, 92), None), ("photo", "PHOTO MINUTE", B7, (244, 200, 40), (190, 36, 40), None),
     ("musique", "Lutherie Orsini", SERIFI, (58, 38, 28), (226, 190, 128), (226, 190, 128)), ("ecole", "ÉCOLE COMMUNALE", SERIF, (222, 210, 184), (60, 62, 76), None),
     ("gare", "SAINTE-AUBE", B7, (28, 58, 104), (244, 244, 236), (244, 244, 236)), ("capitainerie", "CAPITAINERIE", B7, (236, 236, 226), (26, 52, 86), (26, 52, 86)),
     ("station", "OCÉANE CARBURANTS", B7, (236, 238, 232), (22, 110, 132), None), ("camping", "CAMPING DES DUNES", B7, (74, 122, 88), (250, 238, 196), None)]
CASES2 = {}
for i, (nom, t, pol, f, e, c) in enumerate(L):
    k = f"ens{i // 2}"
    enseigne(k, (i // 2 % 4) * 2, 8 + i // 8, i % 2, t, pol, f, e, c)
    CASES2[nom] = [k, [0, .5 * (i % 2), 1, .5]]
# rangée 10, colonnes 4 à 7 : panneaux de route
def panneau(nom, col, lig, lignes, fond=(20, 74, 138)):
    im, d = toile(nom, col, lig, 2, 1, fond)
    d.rounded_rectangle([8, 40, 1015, 470], 26, fill=fond + (255,)); d.rounded_rectangle([20, 52, 1003, 458], 20, outline=(240, 242, 240, 255), width=8)
    for i, (t, km) in enumerate(lignes):
        y = 52 + 406 * (i + .5) / len(lignes)
        d.text((64, y), t, font=ajuste(t, B7, 118, 640), fill=(242, 244, 242, 255), anchor="lm")
        d.text((960, y), km, font=police(B7, 118), fill=(242, 244, 242, 255), anchor="rm")
    toiles[nom] = vieillir(im, 1200 + col, 2.3, .15)
panneau("route1", 4, 10, [("SAINTE-AUBE", "4"), ("Port · Plages", "6"), ("Val-Noir", "3")])
panneau("route2", 6, 10, [("Hauts-Sapins", "2"), ("Aérodrome", "5")], (28, 96, 66))
# rangée 11 : Argos, danger, constellations d'échos, affiche disparue
def argos():
    im, d = toile("argos", 0, 11, 2, 1, (24, 26, 28))
    d.rectangle([6, 6, 1017, 505], fill=(228, 226, 216, 255)); d.rectangle([6, 6, 1017, 130], fill=(214, 60, 34, 255))
    d.text((512, 68), "ZONE SOUS SURVEILLANCE", font=ajuste("ZONE SOUS SURVEILLANCE", B7, 110, 960), fill=(250, 246, 236, 255), anchor="mm")
    for r, c in ((92, (24, 26, 28)), (62, (228, 226, 216)), (34, (214, 60, 34))):
        d.ellipse([170 - r * 1.25, 310 - r, 170 + r * 1.25, 310 + r], fill=c + (255,))
    d.text((330, 262), "ARGOS", font=police(B7, 190), fill=(24, 26, 28, 255), anchor="lm")
    d.text((332, 390), "Nous veillons sur votre absence.", font=ajuste("Nous veillons sur votre absence.", B6, 80, 640), fill=(60, 60, 60, 255), anchor="lm")
    toiles["argos"] = vieillir(im, 1300, 2.6, .12)
argos()
def evac():
    im, d = toile("evacuation", 2, 11, 1, 1, (236, 224, 170))
    d.rectangle([30, 6, 482, 505], fill=(236, 222, 160, 255)); d.rectangle([44, 20, 468, 491], outline=(150, 34, 28, 255), width=8)
    d.multiline_text((256, 90), "AVIS\nD'ÉVACUATION", font=police(B7, 78), fill=(150, 34, 28, 255), anchor="mm", align="center", spacing=0)
    d.multiline_text((256, 310), "Emportez l'essentiel.\nFermez le gaz.\nNe fermez pas à clé :\nvous reviendrez demain.", font=police(B6, 50), fill=(44, 40, 36, 255), anchor="mm", align="center", spacing=14)
    d.text((256, 455), "3 septembre", font=police("caveat-700.ttf" if (OUTILS / "polices/caveat-700.ttf").exists() else "../../assets/fonts/caveat-600.ttf", 54), fill=(40, 50, 110, 255), anchor="mm")
    toiles["evacuation"] = vieillir(im, 1310, 1.7, .4)
evac()
def fete():
    im, d = toile("affiche_fete", 3, 11, 1, 1, (30, 40, 76))
    d.rectangle([30, 6, 482, 505], fill=(28, 38, 74, 255))
    for i in range(16):
        a = i * math.pi / 8
        d.polygon([(256, 250), (256 + 400 * math.cos(a), 250 + 400 * math.sin(a)), (256 + 400 * math.cos(a + .2), 250 + 400 * math.sin(a + .2))], fill=(222, 92, 70, 255) if i % 2 else (236, 178, 80, 255))
    d.ellipse([116, 110, 396, 390], outline=(250, 240, 214, 255), width=10)
    for i in range(10):
        a = i * math.pi / 5; x, y = 256 + 140 * math.cos(a), 250 + 140 * math.sin(a)
        d.line([(256, 250), (x, y)], fill=(250, 240, 214, 255), width=5); d.ellipse([x - 20, y - 14, x + 20, y + 26], fill=(80, 170, 170, 255))
    d.rectangle([30, 402, 482, 505], fill=(28, 38, 74, 255)); d.rectangle([0, 0, 29, 511], fill=(0, 0, 0, 0)); d.rectangle([483, 0, 511, 511], fill=(0, 0, 0, 0)); d.rectangle([0, 0, 511, 5], fill=(0, 0, 0, 0))
    d.text((256, 435), "LUNAPARK", font=police(B7, 84), fill=(250, 226, 160, 255), anchor="mm"); d.text((256, 482), "tous les soirs, toute la vie", font=police(B6, 36), fill=(250, 240, 214, 255), anchor="mm")
    toiles["affiche_fete"] = vieillir(im, 1320, 1.9, .3)
fete()
def contes():
    """Grande fresque : une baleine de nuit qui porte une ville."""
    W, H = 1024, 1024
    im = Image.new("RGBA", (W, H), (20, 30, 54, 0)); d = ImageDraw.Draw(im)
    d.ellipse([20, 20, 1004, 1004], fill=(22, 34, 66, 255))
    for _ in range(160):
        a, r = al.uniform(0, 6.28), 480 * al.random() ** .5; x, y = 512 + math.cos(a) * r, 512 + math.sin(a) * r; s = al.uniform(1, 4)
        d.ellipse([x - s, y - s, x + s, y + s], fill=(250, 232, 176, 255))
    d.ellipse([690, 130, 850, 290], fill=(250, 226, 160, 255))
    t = np.linspace(0, 1, 60)
    haut = [(120 + 760 * u, 600 - 150 * math.sin(math.pi * u ** .75) + 30 * u) for u in t]; bas = [(880 - 760 * u, 640 + 120 * math.sin(math.pi * (1 - u) ** .8)) for u in t]
    d.polygon(haut + bas, fill=(70, 134, 160, 255)); d.polygon([(860, 610), (960, 500), (985, 600), (960, 700), (870, 650)], fill=(70, 134, 160, 255))
    d.polygon([bas[k] for k in range(60)] + [(150 + 700 * u, 660 + 40 * math.sin(math.pi * u)) for u in t], fill=(206, 224, 214, 255))
    d.ellipse([200, 590, 226, 616], fill=(16, 22, 40, 255))
    for i in range(17):
        x = 240 + i * 32; u = (x - 120) / 760; y = 604 - 150 * math.sin(math.pi * u ** .75) + 30 * u; h = al.uniform(50, 170) * math.sin(math.pi * (i + 1) / 18) + 24
        c = [(222, 108, 84), (238, 186, 108), (232, 222, 196), (92, 160, 150)][i % 4]
        d.rectangle([x, y - h, x + 28, y + 14], fill=c + (255,)); d.polygon([(x - 3, y - h), (x + 31, y - h), (x + 14, y - h - 24)], fill=(60, 44, 60, 255))
        for k in range(int(h // 26)):
            if al.random() < .7: d.rectangle([x + 8, y - h + 10 + k * 26, x + 20, y - h + 24 + k * 26], fill=(255, 240, 170, 255))
    toiles["fresque_ville"] = vieillir(im, 1330, 1.8, .08, .95); PLAN["fresque_ville"] = [4, 11, 2, 2]
contes()
# rangées 11-12, colonnes 6-7 : fresque des oiseaux
def oiseaux():
    im, d = toile("fresque_oiseaux", 6, 11, 2, 2, (240, 220, 190))
    for i in range(46):
        t = i / 46; x, y = 90 + 850 * t + al.normal(0, 40), 900 - 760 * t ** .8 + al.normal(0, 70); s = 26 + 70 * (1 - t) * al.uniform(.6, 1.2); a = -.6 + al.normal(0, .3)
        c = [(232, 96, 70), (242, 176, 74), (74, 158, 164), (38, 52, 82)][i % 4]
        def q(u, v): return (x + (u * math.cos(a) - v * math.sin(a)) * s, y + (u * math.sin(a) + v * math.cos(a)) * s)
        d.polygon([q(1.1, 0), q(.3, .16), q(-.2, 1.1), q(-.15, .18), q(-.9, .24), q(-.7, 0), q(-.9, -.2), q(-.15, -.14), q(-.3, -1.0), q(.3, -.14)], fill=c + (255,))
    toiles["fresque_oiseaux"] = vieillir(im, 1340, 1.7, .05, .95)
oiseaux()
# rangée 12, colonnes 0-3 : feuillages
def masse(nom, col, lig, tons, n, L_, larg, fleurs=None):
    """Bouquet dense de feuilles, pour les houppiers et les buissons."""
    im, d = toile(nom, col, lig, 1, 1, tons[0])
    for i in range(14):
        a = al.uniform(0, 6.28); r = al.uniform(120, 215); d.line([(256, 256), (256 + r * math.cos(a), 256 + r * math.sin(a))], fill=(70, 58, 46, 255), width=5)
    for i in range(n):
        a, r = al.uniform(0, 6.28), 226 * al.random() ** .55
        r *= .82 + .18 * math.sin(a * 5 + 1) * math.sin(a * 3)
        x, y = 256 + r * math.cos(a), 256 + r * math.sin(a)
        c = nuance(tons[al.integers(len(tons))], (.45 + .75 * i / n) * al.uniform(.85, 1.15) * (1.08 - .22 * y / 512))
        feuille(d, x, y, a + al.normal(0, .9), al.uniform(*L_), larg, c, L_[1] > 30)
    if fleurs:
        for _ in range(110):
            a, r = al.uniform(0, 6.28), 215 * al.random() ** .5; x, y = 256 + r * math.cos(a), 256 + r * math.sin(a); s = al.uniform(4, 8)
            for k in range(5): d.ellipse([x + s * math.cos(k * 1.257) - s * .6, y + s * math.sin(k * 1.257) - s * .6, x + s * math.cos(k * 1.257) + s * .6, y + s * math.sin(k * 1.257) + s * .6], fill=fleurs + (255,))
masse("chene", 0, 12, [(74, 92, 40), (92, 108, 46), (60, 78, 36), (128, 116, 48)], 620, (30, 52), .3)
masse("pin", 1, 12, [(48, 72, 44), (62, 86, 50), (40, 60, 40)], 1500, (34, 58), .045)
masse("buisson", 2, 12, [(70, 96, 48), (88, 112, 54), (54, 76, 40)], 900, (18, 34), .32)
masse("laurier", 3, 12, [(58, 86, 46), (72, 100, 52)], 640, (26, 48), .2, (222, 110, 140))
# rangée 13 : fleurs des champs, roseaux, coquelicots, palme
herbe("roseaux", 0, 13, 60, [(136, 134, 78), (112, 118, 62), (164, 148, 96)], (4, 9), True, (.7, .99))
def fleurs(nom, col, lig, tons):
    herbe(nom, col, lig, 60, [(96, 116, 56), (118, 128, 64)], (2, 5), False, (.4, .8)); d = ImageDraw.Draw(toiles[nom])
    for _ in range(26):
        x, y = al.normal(256, 110), al.uniform(60, 330); c = tons[al.integers(len(tons))]; s = al.uniform(8, 15)
        d.line([(x, y), (256 + (x - 256) * .5, 511)], fill=(92, 108, 58, 255), width=2)
        for k in range(5): d.ellipse([x + s * math.cos(k * 1.257) - s * .7, y + s * .7 * math.sin(k * 1.257) - s * .7, x + s * math.cos(k * 1.257) + s * .7, y + s * .7 * math.sin(k * 1.257) + s * .7], fill=nuance(c, al.uniform(.85, 1.1)) + (255,))
        d.ellipse([x - s * .4, y - s * .4, x + s * .4, y + s * .4], fill=(60, 44, 30, 255))
fleurs("coquelicots", 1, 13, [(204, 54, 36), (222, 76, 44)]); fleurs("fleurs_bleues", 2, 13, [(120, 110, 190), (150, 130, 206), (232, 226, 214)])
def palme():
    im, d = toile("palme", 3, 13, 1, 1, (92, 112, 58))
    p = [(20 + 470 * t, 300 - 170 * math.sin(math.pi * t * .8)) for t in np.linspace(0, 1, 60)]
    for i, (x, y) in enumerate(p):
        t = i / 60; L_ = 150 * math.sin(math.pi * (t * .9 + .08)) ** .6
        for s in (-1, 1):
            a = .25 + s * (1.25 - .5 * t) + al.normal(0, .06); feuille(d, x, y, a, L_, .05, nuance((104, 126, 62) if al.random() < .8 else (150, 134, 80), al.uniform(.7, 1.15)), False)
    d.line(p, fill=(140, 128, 80, 255), width=6)
palme()
# rangée 13, colonnes 4-7 et rangées 14-15 : graffitis poétiques, peintures d'Iris
bombe("tag_mer", 4, 13, 2, 1, "la mer\nnous attend", P2, 180, (64, 150, 172), 1400)
bombe("tag_demain", 6, 13, 2, 1, "À DEMAIN", P3, 260, (240, 170, 70), 1410, (40, 26, 40))
bombe("tag_41000", 0, 14, 2, 1, "41 000", P1, 330, (196, 48, 38), 1420)
bombe("tag_qui", 2, 14, 2, 1, "qui parle\nquand on se tait ?", P1, 150, (230, 226, 214), 1430)
bombe("tag_52", 4, 14, 1, 1, "52", P3, 330, (104, 214, 200), 1440, (18, 28, 40))
bombe("tag_reviens", 5, 14, 2, 1, "reviens", P2, 300, (236, 110, 84), 1450)
bombe("tag_coeur2", 7, 14, 1, 1, "Nino\n+\nLou", P1, 130, (70, 60, 120), 1460)
bombe("tag_danser", 0, 15, 2, 1, "ici on\ndansait", P2, 220, (240, 200, 90), 1470)
bombe("tag_bruit", 2, 15, 2, 1, "FAITES DU BRUIT", P3, 190, (226, 80, 110), 1480, (26, 22, 40))
def fleche2():
    im, d = toile("chiffres_blancs", 4, 15, 2, 1, (230, 230, 224))
    for i in range(10): d.text((102.4 * (i % 5) * 2 + 102, 128 + 256 * (i // 5)), str(i), font=police(B7, 250), fill=(232, 230, 222, 255), anchor="mm")
    toiles["chiffres_blancs"] = vieillir(im, 1490, 1.8, .05)
fleche2()
def horloge():
    im, d = toile("horloge", 6, 15, 1, 1, (236, 230, 212)); d.ellipse([8, 8, 503, 503], fill=(40, 40, 46, 255)); d.ellipse([28, 28, 483, 483], fill=(236, 230, 212, 255))
    for i in range(12):
        a = i * math.pi / 6; d.line([(256 + 185 * math.sin(a), 256 - 185 * math.cos(a)), (256 + 215 * math.sin(a), 256 - 215 * math.cos(a))], fill=(40, 40, 46, 255), width=14)
    a = (3 + 7 / 60) * math.pi / 6; d.line([(256, 256), (256 + 120 * math.sin(a), 256 - 120 * math.cos(a))], fill=(30, 30, 36, 255), width=18)
    a = 7 * math.pi / 30; d.line([(256, 256), (256 + 185 * math.sin(a), 256 - 185 * math.cos(a))], fill=(30, 30, 36, 255), width=11)
    toiles["horloge"] = vieillir(im, 1495, 2.6, .3)
horloge()
def ancre():
    im, d = toile("studio", 7, 15, 1, 1, (232, 230, 222)); f = police(B7, 170)
    d.rounded_rectangle([30, 70, 482, 442], 40, outline=(232, 230, 222, 255), width=16); d.text((256, 200), "SHOTZ", font=f, fill=(232, 230, 222, 255), anchor="mm"); d.text((256, 350), "GAMES", font=police(B6, 120), fill=(232, 230, 222, 255), anchor="mm")
    toiles["studio"] = vieillir(im, 1499, 2.2, .1)
ancre()

pl = Image.new("RGBA", (8 * C, 16 * C), (90, 88, 80, 0))
pl.paste(Image.open(OUTILS.parent / "assets/matieres/decoupes.png"), (0, 0))
for nom, (c, l, w, h) in PLAN.items():
    a = np.asarray(toiles[nom]).copy()
    op = a[..., 3] > 40
    poids = gaussian_filter(op.astype(np.float32), 6)
    coul = np.stack([gaussian_filter(a[..., k] * op.astype(np.float32), 6) / np.maximum(poids, 1e-3) for k in range(3)], -1)
    coul = np.where(poids[..., None] > 1e-3, coul, a[op][:, :3].mean(0))
    a[..., :3] = np.where(op[..., None], a[..., :3], coul)
    pl.paste(Image.fromarray(a, "RGBA"), (c * C, l * C))
pl.save(RACINE / "assets/matieres/decoupes.png", compress_level=1)
json.dump(dict(plan=dict(json.load(open(OUTILS / "decoupes.json")), **PLAN), enseignes=CASES2), open(MOI / "planche.json", "w"), indent=0)
if len(sys.argv) > 1:
    q = pl.crop((0, 8 * C, 8 * C, 16 * C)); f = Image.new("RGBA", q.size, (128, 120, 110, 255)); f.alpha_composite(q); f.convert("RGB").resize((1400, 1400)).save(sys.argv[1])
