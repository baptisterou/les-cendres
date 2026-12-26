#!/usr/bin/env python3
"""Peint la planche des découpes (feuillage, grilles, graffitis, affiches, taches) : assets/matieres/decoupes.png.
Le plan de la planche est dans tools/decoupes.json (case de 512 px : colonne, ligne, largeur, hauteur)."""
import json
import math
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

ICI = Path(__file__).resolve().parent
C = 512
PLAN, toiles = {}, {}
al = np.random.default_rng(5)


def toile(nom, col, lig, w=1, h=1, fond=(90, 90, 90)):
    PLAN[nom] = [col, lig, w, h]
    im = Image.new("RGBA", (w * C, h * C), fond + (0,))
    toiles[nom] = im
    return im, ImageDraw.Draw(im)


def nuance(c, k):
    return tuple(int(max(0, min(255, v * k))) for v in c)


def bruit2(w, h, beta, graine, bas=1):
    r = np.random.default_rng(graine)
    f = np.fft.rfft2(r.standard_normal((h, w)))
    d = np.hypot(np.fft.fftfreq(h, 1 / h)[:, None], np.fft.rfftfreq(w, 1 / w)[None])
    v = np.fft.irfft2(f * np.where(d >= bas, 1 / np.maximum(d, 1) ** beta, 0), s=(h, w))
    return (v - v.mean()) / v.std()


def seuil(v, a, b):
    t = np.clip((v - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def feuille(d, x, y, a, L, larg, c, nerv=True):
    ca, sa = math.cos(a), math.sin(a)
    def pt(u, v):
        return (x + (u * ca - v * sa) * L, y + (u * sa + v * ca) * L)
    us = np.linspace(0, 1, 9)
    prof = larg * np.sin(np.pi * us ** .8)
    d.polygon([pt(u, p) for u, p in zip(us, prof)] + [pt(u, 0) for u in us[::-1]], fill=c + (255,))
    d.polygon([pt(u, -p) for u, p in zip(us, prof)] + [pt(u, 0) for u in us[::-1]], fill=nuance(c, .82) + (255,))
    if nerv:
        d.line([pt(0, 0), pt(.95, 0)], fill=nuance(c, 1.25) + (255,), width=1)


# ---- feuillage
def sapin():
    im, d = toile("sapin", 0, 0, 2, 1, (38, 54, 38))
    def rameau(x, y, a, L, prof):
        n = int(L / 3.2)
        for i in range(n):
            t = i / n
            px, py = x + math.cos(a) * L * t, y + math.sin(a) * L * t
            for s in (-1, 1):
                aa = a + s * al.uniform(.7, 1.05)
                l = al.uniform(11, 21) * (1 - .35 * t)
                c = nuance((52, 78, 50), al.uniform(.55, 1.35))
                d.line([(px, py), (px + math.cos(aa) * l, py + math.sin(aa) * l)], fill=c + (255,), width=3)
        d.line([(x, y), (x + math.cos(a) * L, y + math.sin(a) * L)], fill=(70, 56, 42, 255), width=3)
    ax = []
    for i in range(34):
        t = i / 34
        for s in (-1, 1):
            L = (1 - t) ** .8 * 235 * al.uniform(.75, 1.05) + 20
            ax.append((t, s, L))
    for t, s, L in ax:
        rameau(10 + t * 960, 256 + s * 2, s * al.uniform(.65, .95), L, 1)
    rameau(4, 256, 0, 1010, 0)
    d.line([(0, 256), (900, 256)], fill=(66, 52, 40, 255), width=7)


def fougere():
    im, d = toile("fougere", 2, 0, 1, 1, (60, 82, 40))
    for k in range(7):
        a = -math.pi / 2 + (k - 3) * .33 + al.normal(0, .05)
        L = al.uniform(380, 480) * (1 - abs(k - 3) * .07)
        x, y = 256.0, 505.0
        c = nuance((84, 116, 50), al.uniform(.75, 1.15))
        n = 34
        for i in range(n):
            t = i / n
            a += (.025 if k > 3 else -.025 if k < 3 else .004)
            nx, ny = x + math.cos(a) * L / n, y + math.sin(a) * L / n
            d.line([(x, y), (nx, ny)], fill=nuance(c, .6) + (255,), width=3)
            l = math.sin(math.pi * min(1, .12 + t * .95)) * 62
            for s in (-1, 1):
                feuille(d, nx, ny, a + s * 1.15, max(5, l), .13, nuance(c, al.uniform(.85, 1.15)), False)
            x, y = nx, ny


def herbe(nom, col, lig, n, tons, larg=(3, 7), epis=False, haut=(.45, .97)):
    im, d = toile(nom, col, lig, 1, 1, tons[0])
    for i in range(n):
        x = al.normal(256, 100)
        h = al.uniform(*haut) * 500 * (1 - abs(x - 256) / 700)
        pli = al.normal(0, .32) + (x - 256) / 700
        w = al.uniform(*larg)
        c = nuance(tons[al.integers(len(tons))], al.uniform(.6, 1.2) * (.7 + .3 * i / n))
        g, dr = [], []
        for t in np.linspace(0, 1, 10):
            px = x + pli * h * t * t
            py = 511 - h * t * (1 - .18 * abs(pli) * t)
            e = w * (1 - t) ** .7 * .5 + .7
            g.append((px - e, py)); dr.append((px + e, py))
        d.polygon(g + dr[::-1], fill=c + (255,))
        if epis and al.random() < .3:
            px, py = g[-1]
            for q in range(12):
                ex = px + al.normal(0, 2)
                d.ellipse([ex - 4, py - 4 + q * 6, ex + 4, py + 5 + q * 6], fill=nuance((168, 146, 98), al.uniform(.7, 1.1)) + (255,))


def lierre_feuille(d, x, y, a, L, c):
    pts = []
    for k, r in ((-2.5, .35), (-1.9, .75), (-1.35, .45), (-.85, .85), (-.4, .5), (0, 1.05), (.4, .5), (.85, .85), (1.35, .45), (1.9, .75), (2.5, .35)):
        pts.append((x + math.cos(a + k) * r * L, y + math.sin(a + k) * r * L))
    d.polygon(pts, fill=c + (255,))
    for k in (-.85, 0, .85):
        d.line([(x, y), (x + math.cos(a + k) * L * .75, y + math.sin(a + k) * L * .75)], fill=nuance(c, 1.35) + (255,), width=1)


def lierre(nom, col, lig, w, h, n, tombe):
    im, d = toile(nom, col, lig, w, h, (44, 58, 32))
    W, H = w * C, h * C
    brins = []
    for i in range(n):
        x, y = al.uniform(.06, .94) * W, -5.0
        a, Lm = math.pi / 2, al.uniform(.35, 1.0) * H * (1 if tombe else 1.05)
        p = [(x, y)]
        while y < Lm and len(p) < 400:
            a += al.normal(0, .16 if tombe else .3)
            a += (math.pi / 2 - a) * (.2 if tombe else .08)
            x += math.cos(a) * 9; y += math.sin(a) * 9
            p.append((x, y))
        d.line(p, fill=(74, 60, 44, 255), width=3)
        brins += p
    al.shuffle(brins)
    for k, (x, y) in enumerate(brins):
        for _ in range(1 if tombe else 2):
            t = k / len(brins)
            c = nuance([(62, 86, 40), (74, 98, 46), (52, 74, 38), (104, 92, 46)][al.choice(4, p=[.4, .3, .25, .05])], (.5 + .65 * t) * al.uniform(.85, 1.15))
            px, py = x + al.normal(0, 14), y + al.normal(0, 12)
            if 16 < px < W - 16 and py < H - 16:
                lierre_feuille(d, px, py, math.pi / 2 + al.normal(0, .6), al.uniform(11, 21), c)


def branche(nom, col, lig, feuilles, tons):
    im, d = toile(nom, col, lig, 1, 1, tons[0] if feuilles else (70, 60, 50))
    bouts = []
    def pousse(x, y, a, L, e, p):
        n = 6
        for i in range(n):
            nx, ny = x + math.cos(a) * L / n, y + math.sin(a) * L / n
            d.line([(x, y), (nx, ny)], fill=nuance((92, 80, 68), al.uniform(.7, 1.1)) + (255,), width=max(1, int(e * (1 - .5 * i / n))))
            x, y = nx, ny
            a += al.normal(0, .12)
            if p and al.random() < .75:
                pousse(x, y, a + al.choice((-1, 1)) * al.uniform(.4, .9), L * al.uniform(.45, .7), e * .55, p - 1)
            bouts.append((x, y, a))
    pousse(256, 510, -math.pi / 2, 330, 9, 3)
    if feuilles:
        al.shuffle(bouts)
        for i, (x, y, a) in enumerate(bouts):
            for _ in range(feuilles):
                c = nuance(tons[al.integers(len(tons))], al.uniform(.6, 1.2))
                feuille(d, x + al.normal(0, 9), y + al.normal(0, 9), a + al.normal(0, 1.1), al.uniform(17, 34), .3, c)


# ---- métal et verre
def caillebotis():
    im, d = toile("caillebotis", 6, 0, 1, 1, (96, 78, 64))
    for i in range(16):
        x = i * 32
        d.rectangle([x, 0, x + 6, 511], fill=nuance((122, 96, 76), al.uniform(.8, 1.15)) + (255,))
    for j in range(5):
        y = j * 102.4 + 40
        d.rectangle([0, y, 511, y + 7], fill=nuance((104, 84, 70), al.uniform(.8, 1.1)) + (255,))


def grillage():
    im, d = toile("grillage", 7, 0, 1, 1, (120, 118, 112))
    for i in range(-8, 9):
        for s in (1, -1):
            p = [(i * 64 + (t if s > 0 else 512 - t), t) for t in (0, 512)]
            d.line(p, fill=(128, 122, 114, 255), width=6)
            d.line([(a - 1, b) for a, b in p], fill=(176, 170, 160, 255), width=2)


def vitre(nom, col, lig, graine, casse):
    r = np.random.default_rng(graine)
    n1, n2 = bruit2(C, C, 1.5, graine, 1), bruit2(C, C, .8, graine + 1, 8)
    yy, xx = np.mgrid[0:C, 0:C] / C
    bord = np.minimum(np.minimum(xx, 1 - xx), np.minimum(yy, 1 - yy))
    a = .10 + seuil(n1, -.5, 2.2) * .35 + (1 - seuil(bord, 0, .16)) * .45 + np.clip(n2, 0, 3) * .04
    c = np.stack([np.full((C, C), v) for v in (150., 152., 138.)], -1) * (1 + n1 * .08)[..., None]
    if casse:
        cx, cy = r.uniform(.3, .7, 2)
        ang = np.arctan2(yy - cy, xx - cx)
        k = np.sort(r.uniform(-np.pi, np.pi, 13))
        i = np.searchsorted(k, ang) % 13
        ray = r.uniform(.12, .55, 13)
        t = (ang - k[i - 1]) % (2 * np.pi) / ((k[i] - k[i - 1]) % (2 * np.pi) + 1e-6)
        rr = ray[i - 1] * (1 - t) + ray[i] * t
        dist = np.hypot(xx - cx, yy - cy)
        a = np.where(dist > rr, a, 0)
        lis = np.exp(-((dist - rr) / .006) ** 2) * (dist > rr - .002)
        rad = np.exp(-((np.minimum(t, 1 - t) * dist) / .0035) ** 2) * (dist > rr) * (r.random(13) > .45)[i]
        f = np.clip(lis + rad * .8, 0, 1)
        a = np.maximum(a, f * .85)
        c = c + (215 - c) * f[..., None]
    PLAN[nom] = [col, lig, 1, 1]
    toiles[nom] = Image.fromarray(np.dstack([np.clip(c, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8), "RGBA")


# ---- tissus, papiers
def rideau():
    W, H = C, 2 * C
    x = np.arange(W) / W
    yy = np.arange(H)[:, None] / H
    n = bruit2(W, H, 1.6, 40, 1)
    pli = np.sin(x[None] * 2 * np.pi * 9 + n * .5 + yy * 1.2)
    c = np.stack([np.full((H, W), v) for v in (176., 166., 146.)], -1) * (.8 + .22 * pli + .06 * n)[..., None]
    c *= (1 - .45 * seuil(yy + n * .06, .6, 1.05))[..., None]
    bas = .84 + .08 * np.sin(x * 13) + .05 * np.sin(x * 47) + .03 * bruit2(W, H, 1.2, 41, 6)[5][None]
    a = (yy < bas) & (bruit2(W, H, 1.7, 42, 3) + yy * 1.1 < 2.35)
    PLAN["rideau"] = [0, 1, 1, 2]
    toiles["rideau"] = Image.fromarray(np.dstack([np.clip(c, 0, 255), a * 255.]).astype(np.uint8), "RGBA")


def police(nom, t):
    return ImageFont.truetype(str(ICI / "polices" / nom), t)


def vieillir(im, graine, trous=2.0, jaune=.35, alpha=1.0):
    a = np.asarray(im).astype(np.float32)
    h, w = a.shape[:2]
    n, n2 = bruit2(w, h, 1.5, graine, 2), bruit2(w, h, 1.2, graine + 1, 5)
    gris = a[..., :3].mean(-1, keepdims=True)
    c = a[..., :3] * .75 + gris * .25
    c = c * (1 - jaune) + c * np.array([.93, .82, .62]) * jaune
    c *= (1 + n2 * .05 - seuil(n, .6, 2.4) * .25)[..., None]
    al_ = a[..., 3] * (1 - seuil(n * .7 + n2 * .7, trous, trous + .12)) * alpha
    return Image.fromarray(np.dstack([np.clip(c, 0, 255), al_]).astype(np.uint8), "RGBA")


def affiches():
    im, d = toile("affiches", 1, 1, 2, 1, (160, 150, 130))
    def cadre(x, y, w, h, fond):
        d.rectangle([x, y, x + w, y + h], fill=fond + (255,))
    cadre(12, 12, 320, 484, (196, 182, 148))
    d.ellipse([72, 90, 272, 290], fill=(206, 120, 62, 255))
    for k in range(5):
        d.polygon([(12, 330 + k * 22), (120, 250 + k * 30), (210, 300 + k * 24), (332, 230 + k * 34), (332, 496), (12, 496)], fill=nuance((70, 104, 96), 1 - k * .14) + (255,))
    d.text((172, 50), "L'AIR DES CIMES", font=police("../../assets/fonts/barlow-condensed-700.ttf", 48), fill=(60, 48, 40, 255), anchor="mm")
    d.text((172, 460), "SANATORIUM DES HAUTS-SAPINS", font=police("../../assets/fonts/barlow-condensed-600.ttf", 25), fill=(226, 214, 184, 255), anchor="mm")
    cadre(352, 12, 320, 484, (172, 60, 46))
    d.polygon([(512, 90), (600, 250), (424, 250)], fill=(232, 206, 96, 255))
    d.polygon([(520, 120), (490, 190), (514, 190), (500, 238), (540, 172), (514, 172)], fill=(40, 34, 32, 255))
    d.multiline_text((512, 370), "LE COURANT\nNE PARDONNE\nPAS", font=police("../../assets/fonts/barlow-condensed-700.ttf", 58), fill=(238, 224, 196, 255), anchor="mm", align="center", spacing=4)
    cadre(692, 12, 320, 484, (40, 44, 82))
    for k in range(9):
        r_ = 150 - k * 15
        d.ellipse([852 - r_, 190 - r_, 852 + r_, 190 + r_], outline=[(236, 110, 140), (90, 200, 210), (246, 206, 110)][k % 3] + (255,), width=7)
    d.multiline_text((852, 410), "LE MIRAGE\nOUVERT LA NUIT", font=police("../../assets/fonts/barlow-condensed-700.ttf", 46), fill=(246, 226, 200, 255), anchor="mm", align="center")
    toiles["affiches"] = vieillir(im, 60, 1.75)


def papiers():
    im, d = toile("papiers", 3, 1, 1, 1, (170, 162, 146))
    for i in range(46):
        x, y, a = al.uniform(40, 470), al.uniform(40, 470), al.uniform(0, 6.28)
        w, h = al.uniform(24, 44), al.uniform(34, 62)
        c = nuance((206, 198, 178), al.uniform(.6, 1.08))
        def r_(u, v):
            return (x + u * math.cos(a) - v * math.sin(a), y + u * math.sin(a) + v * math.cos(a))
        d.polygon([r_(-w / 2, -h / 2), r_(w / 2, -h / 2), r_(w / 2, h / 2), r_(-w / 2, h / 2)], fill=c + (255,))
        for k in range(6):
            v = -h / 2 + 6 + k * (h - 10) / 6
            d.line([r_(-w / 2 + 4, v), r_(w / 2 * al.uniform(.2, .8), v)], fill=nuance(c, .62) + (255,), width=1)


# ---- peinture à la bombe
def bombe(nom, col, lig, w, h, texte, pol, taille, couleur, graine, contour=None, biais=-.08, flou_=1.3, inter=.86):
    r = np.random.default_rng(graine)
    W, H = w * C, h * C
    m = Image.new("L", (W, H), 0)
    lignes = texte.split("\n")
    while max(police(pol, taille).getlength(l) for l in lignes) > W * .86:
        taille -= 4
    f = police(pol, taille)
    H0 = len(lignes) * taille * inter
    for i, l in enumerate(lignes):
        larg = f.getlength(l)
        x = W / 2 - larg / 2
        for ch in l:
            t = Image.new("L", (taille * 2, taille * 2), 0)
            ImageDraw.Draw(t).text((taille * .4, taille * .3), ch, font=f, fill=255)
            t = t.rotate(float(r.normal(0, 3)), Image.BICUBIC)
            m.paste(255, (int(x - taille * .4), int(H / 2 - H0 / 2 + i * taille * inter - taille * .3 + r.normal(0, taille * .02))), t)
            x += f.getlength(ch)
    m = m.transform((W, H), Image.AFFINE, (1, -biais * 1.0, biais * H / 2, biais * .4, 1, -biais * .4 * W / 2), Image.BICUBIC)
    a = np.asarray(m).astype(np.float32) / 255
    PLAN[nom] = [col, lig, w, h]
    toiles[nom] = peindre(a, couleur, graine, contour, flou_)


def peindre(a, couleur, graine, contour=None, flou_=1.3):
    r = np.random.default_rng(graine + 7)
    H, W = a.shape
    net = gaussian_filter(a, flou_)
    halo = gaussian_filter(a, 9)
    brume = (r.random((H, W)) < halo * .35) * gaussian_filter(r.random((H, W)), .5)
    cov = np.clip(net * 1.25 + brume * .9, 0, 1)
    # coulures sous les lettres
    ys, xs = np.where(a > .8)
    if len(ys):
        for _ in range(max(6, W // 40)):
            k = r.integers(len(ys))
            x, y = xs[k], ys[k]
            while y + 1 < H and a[y + 1, x] > .5:
                y += 1
            L = int(r.uniform(15, 110))
            for t in range(L):
                if y + t < H - 2:
                    e = 1 + int(1.8 * (1 - t / L))
                    cov[y + t, max(0, x - e):x + e] = np.maximum(cov[y + t, max(0, x - e):x + e], .92)
    use = 1 - seuil(bruit2(W, H, 1.3, graine + 3, 4), 1.2, 2.1) * .85
    c = np.broadcast_to(np.array(couleur, np.float32), (H, W, 3)) * (1 + .06 * bruit2(W, H, 1.2, graine + 4, 3))[..., None]
    if contour:
        gros = np.clip(gaussian_filter(np.pad(a, 0), 7) * 5, 0, 1)
        c = c * net[..., None] + np.array(contour, np.float32) * (1 - net)[..., None]
        cov = np.maximum(cov, seuil(gros, .3, .6))
    return Image.fromarray(np.dstack([np.clip(c, 0, 255), np.clip(cov * use, 0, 1) * 235]).astype(np.uint8), "RGBA")


def fresque_baleine():
    """Une baleine et sa constellation, signature d'Iris."""
    W, H = 2 * C, 2 * C
    im = Image.new("RGBA", (W, H), (30, 52, 74, 0))
    d = ImageDraw.Draw(im)
    haut = [(70, 560), (150, 430), (300, 340), (480, 310), (640, 350), (760, 440), (850, 520), (900, 520), (960, 420), (985, 400), (975, 480), (1000, 560), (930, 560), (880, 590)]
    bas = [(780, 640), (640, 720), (460, 760), (280, 740), (140, 670), (70, 600)]
    def lisse(p, n=14):
        p = np.array(p + p[:3], float); q = []
        for i in range(1, len(p) - 2):
            for t in np.linspace(0, 1, n, endpoint=False):
                a, b, c_, e = p[i - 1:i + 3]
                q.append(tuple(.5 * (2 * b + (c_ - a) * t + (2 * a - 5 * b + 4 * c_ - e) * t * t + (3 * b - a - 3 * c_ + e) * t ** 3)))
        return q
    corps = lisse(haut + bas)
    m = Image.new("L", (W, H), 0); ImageDraw.Draw(m).polygon(corps, fill=255)
    ma = np.asarray(m) / 255.
    yy, xx = np.mgrid[0:H, 0:W]
    n = bruit2(W, H, 1.6, 80, 2)
    t = np.clip((yy - 320) / 430 + n * .05, 0, 1)[..., None]
    col = np.array([38, 92, 122.]) * (1 - t) + np.array([184, 214, 206.]) * t
    ventre = (np.sin((yy - xx * .12) * .16) > .72) & (yy > 620 - np.abs(xx - 380) * .15) & (xx < 640)
    col = np.where(ventre[..., None], np.array([92, 142, 150.]), col)
    img = Image.fromarray(np.dstack([col, ma * 255]).astype(np.uint8), "RGBA")
    d = ImageDraw.Draw(img)
    d.line(corps + corps[:1], fill=(16, 26, 38, 255), width=11, joint="curve")
    d.polygon(lisse([(430, 680), (520, 700), (600, 860), (560, 900), (470, 800)]), fill=(34, 80, 108, 255), outline=(16, 26, 38, 255))
    d.ellipse([196, 548, 232, 584], fill=(16, 26, 38, 255)); d.ellipse([204, 553, 216, 565], fill=(246, 240, 214, 255))
    d.arc([60, 520, 330, 720], 20, 110, fill=(16, 26, 38, 255), width=6)
    ét = [(330, 430), (430, 390), (540, 420), (600, 500), (510, 560), (400, 520), (700, 520), (800, 560), (690, 170), (560, 120), (300, 190), (180, 260), (860, 250)]
    for a_, b_ in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 0), (3, 6), (6, 7), (2, 8), (8, 9), (9, 10), (10, 11), (8, 12)):
        d.line([ét[a_], ét[b_]], fill=(250, 214, 128, 235), width=4)
    for x, y in ét:
        s = al.uniform(9, 17)
        d.polygon([(x, y - s * 1.6), (x + s * .4, y - s * .4), (x + s * 1.6, y), (x + s * .4, y + s * .4), (x, y + s * 1.6), (x - s * .4, y + s * .4), (x - s * 1.6, y), (x - s * .4, y - s * .4)], fill=(255, 232, 160, 255))
    d.text((800, 930), "iris", font=police("sedgwick-ave-display-400.ttf", 110), fill=(236, 110, 84, 255), anchor="mm")
    PLAN["baleine"] = [4, 1, 2, 2]
    a = np.asarray(img).astype(np.float32)
    use = 1 - seuil(bruit2(W, H, 1.3, 83, 4), 1.0, 2.0) * .9
    a[..., 3] = gaussian_filter(a[..., 3], 1) * use * .93
    toiles["baleine"] = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")


def oeil():
    im = Image.new("L", (C, C), 0); d = ImageDraw.Draw(im)
    d.arc([40, 110, 472, 520], 205, 335, fill=255, width=22); d.arc([40, -10, 472, 400], 25, 155, fill=255, width=22)
    d.ellipse([196, 196, 316, 316], outline=255, width=20); d.ellipse([238, 238, 274, 274], fill=255)
    for k in range(5):
        a = -math.pi / 2 + (k - 2) * .38
        d.line([(256 + math.cos(a) * 185, 265 + math.sin(a) * 150), (256 + math.cos(a) * 250, 265 + math.sin(a) * 215)], fill=255, width=18)
    PLAN["oeil"] = [6, 1, 1, 1]
    toiles["oeil"] = peindre(np.asarray(im) / 255., (56, 190, 170), 90)


def fleche():
    im = Image.new("L", (C, C), 0); d = ImageDraw.Draw(im)
    d.line([(50, 270), (420, 250)], fill=255, width=34); d.line([(300, 130), (440, 250), (310, 380)], fill=255, width=34, joint="curve")
    PLAN["fleche"] = [7, 1, 1, 1]
    toiles["fleche"] = peindre(np.asarray(im) / 255., (226, 92, 62), 91)


# ---- panneaux et numéros
def chiffres():
    im, d = toile("chiffres", 6, 2, 2, 1, (120, 52, 44))
    f = police("../../assets/fonts/barlow-condensed-700.ttf", 250)
    for i in range(10):
        d.text((102.4 * (i % 5) * 2 + 102, 128 + 256 * (i // 5)), str(i), font=f, fill=(136, 54, 44, 255), anchor="mm")
    toiles["chiffres"] = vieillir(im, 100, 1.2, .1, .9)


def panneaux():
    noms = [("SORTIE", (44, 104, 72), (232, 232, 214)), ("BAINS", (52, 86, 110), (232, 228, 210)), ("CHAPELLE", (90, 62, 46), (230, 214, 180)),
            ("BLOC OPÉRATOIRE", (232, 226, 206), (140, 44, 38)), ("DANGER HAUTE TENSION", (218, 176, 56), (30, 28, 26)), ("SALLE DES MACHINES", (62, 70, 72), (228, 224, 210)),
            ("CHAUDIÈRE 3", (62, 70, 72), (228, 224, 210)), ("MÉTRO", (32, 52, 104), (240, 236, 222)), ("ACCÈS QUAIS", (32, 52, 104), (240, 236, 222)),
            ("CINÉMA", (112, 34, 48), (244, 214, 150)), ("NIVEAU -4", (218, 176, 56), (30, 28, 26)), ("CONTRÔLE", (62, 70, 72), (228, 224, 210))]
    im, d = toile("panneaux", 0, 3, 3, 1, (100, 100, 100))
    for i, (t, fo, tx) in enumerate(noms):
        x, y = (i % 3) * 512, (i // 3) * 128
        d.rounded_rectangle([x + 6, y + 6, x + 505, y + 121], 8, fill=fo + (255,))
        d.rounded_rectangle([x + 13, y + 13, x + 498, y + 114], 6, outline=tx + (255,), width=3)
        s = 78
        f = police("../../assets/fonts/barlow-condensed-700.ttf", s)
        while f.getlength(t) > 455:
            s -= 3
            f = police("../../assets/fonts/barlow-condensed-700.ttf", s)
        d.text((x + 256, y + 63), t, font=f, fill=tx + (255,), anchor="mm")
    toiles["panneaux"] = vieillir(im, 110, 2.6, .25)


# ---- salissures
def tache(nom, col, lig, w, h, fn, c1, c2):
    W, H = w * C, h * C
    yy, xx = np.mgrid[0:H, 0:W]
    a = fn(xx / W, yy / H, W, H)
    n = bruit2(W, H, 1.2, 130 + col + lig * 8, 3)[..., None] * .12 + .5
    c = np.array(c1, float) * (1 - n) + np.array(c2, float) * n
    PLAN[nom] = [col, lig, w, h]
    toiles[nom] = Image.fromarray(np.dstack([np.clip(c, 0, 255), np.clip(a, 0, 1) * 255]).astype(np.uint8), "RGBA")


def f_fuite(x, y, W, H):
    n, m = bruit2(W, H, 1.4, 140, 2), bruit2(W, H, .9, 141, 4)
    col = gaussian_filter(np.random.default_rng(3).random(W), 5)
    col = (col - col.min()) / np.ptp(col)
    return np.exp(-((x - .5) / (.30 - .12 * y)) ** 2) * (1 - y) ** .6 * (.25 + .9 * col[None] ** 1.5) * seuil(y, 0, .02) * (1 + .15 * n + .1 * m)


def f_rond(g, k=1.0, dur=.3):
    def f(x, y, W, H):
        r_ = np.hypot(x - .5, y - .5) * 2
        return k * (1 - seuil(r_ + bruit2(W, H, 1.4, g, 2) * .13, 1 - dur - .25, .92))
    return f


def f_toile(x, y, W, H):
    r_, a = np.hypot(x, y) + 1e-6, np.arctan2(y, x)
    k = a / (np.pi / 2) * 9
    sect = np.abs(k - np.round(k)) * r_
    fil = np.exp(-(sect / .012) ** 2)
    sp = (r_ * (1 + .05 * np.cos((k % 1 - .5) * np.pi)) * 13)
    fil = np.maximum(fil, np.exp(-((sp - np.round(sp)) / .07) ** 2) * .8)
    return fil * .6 * (1 - seuil(r_, .75, .98)) * (.5 + .5 * seuil(bruit2(W, H, 1.4, 150, 2), -1, 1))


def eclats():
    """Trou d'enduit : la brique apparaît."""
    pl = Image.open(ICI.parent / "assets/matieres/couleur.png")
    b = np.asarray(pl.crop((0, 1024, 1024, 2048)).resize((C, C), Image.LANCZOS)).astype(np.float32)
    yy, xx = np.mgrid[0:C, 0:C] / C
    r_ = np.hypot(xx - .5, yy - .5) * 2 + bruit2(C, C, 1.3, 160, 2) * .16
    a = 1 - seuil(r_, .72, .74)
    om = seuil(r_, .5, .72)
    liseré = np.exp(-((r_ - .75) / .035) ** 2)
    c = b * (.95 - .45 * om)[..., None]
    c = c * (1 - liseré)[..., None] + np.array([176, 164, 142.]) * liseré[..., None]
    a = np.maximum(a, liseré * .95)
    PLAN["eclat"] = [6, 3, 1, 1]
    toiles["eclat"] = Image.fromarray(np.dstack([c, np.clip(a, 0, 1) * 255]).clip(0, 255).astype(np.uint8), "RGBA")


def tapis_feuilles():
    im, d = toile("feuilles", 7, 3, 1, 1, (96, 64, 38))
    pal = [(146, 92, 44), (120, 70, 36), (166, 120, 60), (92, 60, 36), (150, 78, 40)]
    for _ in range(330):
        r_, a = abs(al.normal(0, .24)) * C, al.uniform(0, 6.28)
        feuille(d, 256 + math.cos(a) * r_, 256 + math.sin(a) * r_, al.uniform(0, 6.28), al.uniform(15, 30), .3, nuance(pal[al.integers(5)], al.uniform(.6, 1.15)))


def neons():
    """Enseignes : lettres pleines, elles éclairent (matière lumineuse)."""
    noms = [("LE MIRAGE", (255, 96, 132)), ("CINÉMA", (255, 186, 92)), ("ARCADE", (96, 226, 236)), ("BAR", (250, 120, 220))]
    im, d = toile("neons", 0, 4, 2, 1, (0, 0, 0))
    for i, (t, c) in enumerate(noms):
        x, y = (i % 2) * 512 + 256, (i // 2) * 256 + 128
        s = 170
        f = police("../../assets/fonts/barlow-condensed-600.ttf", s)
        while f.getlength(t) > 470:
            s -= 5
            f = police("../../assets/fonts/barlow-condensed-600.ttf", s)
        d.text((x, y), t, font=f, fill=c + (255,), anchor="mm", stroke_width=0)


def cables():
    im, d = toile("cables", 2, 4, 1, 1, (34, 32, 30))
    for i in range(9):
        x0, L, a = al.uniform(60, 450), al.uniform(200, 500), al.normal(0, .3)
        p = [(x0 + a * 90 * (t ** 2) + math.sin(t * 5 + i) * 9 * t, t * L) for t in np.linspace(0, 1, 24)]
        c = [(38, 36, 34), (92, 48, 40), (44, 52, 60), (90, 82, 60)][al.integers(4)]
        d.line(p, fill=c + (255,), width=int(al.integers(4, 9)), joint="curve")


sapin(); fougere()
herbe("herbe", 3, 0, 90, [(98, 112, 52), (78, 98, 44), (124, 122, 62)])
herbe("herbe_seche", 4, 0, 70, [(158, 138, 88), (134, 116, 72), (112, 108, 58)], (2, 5), True, (.55, .98))
branche("bouleau", 5, 0, 2, [(118, 126, 52), (146, 134, 54), (96, 112, 46)])
caillebotis(); grillage(); rideau(); affiches(); papiers()
lierre("lierre", 1, 2, 2, 1, 22, False)
lierre("lierre_tombe", 3, 2, 1, 1, 11, True)
fresque_baleine(); oeil(); fleche(); chiffres(); panneaux()
tache("fuite", 3, 3, 1, 1, f_fuite, (58, 44, 30), (112, 82, 50))
tache("suie", 4, 3, 1, 1, f_rond(151, .85, .5), (14, 12, 11), (30, 27, 25))
tache("mousse", 5, 3, 1, 1, f_rond(152, .95, .1), (50, 60, 34), (92, 102, 56))
eclats(); tapis_feuilles(); neons(); cables()
vitre("vitre_sale", 3, 4, 170, False); vitre("vitre_cassee", 4, 4, 172, True); vitre("vitre_cassee2", 5, 4, 175, True)
tache("toile", 6, 4, 1, 1, f_toile, (190, 188, 180), (214, 212, 204))
branche("branche_morte", 7, 4, 0, [(70, 60, 50)])
P1, P2, P3 = "permanent-marker-400.ttf", "sedgwick-ave-display-400.ttf", "rubik-wet-paint-400.ttf"
bombe("tag_temps", 0, 5, 2, 1, "ICI LE TEMPS\nS'EST ASSIS", P1, 150, (40, 42, 46), 200)
bombe("tag_descends", 2, 5, 2, 1, "NE DESCENDS\nPAS SEUL", P2, 200, (170, 42, 36), 210)
bombe("tag_nox", 4, 5, 2, 1, "NOX", P3, 400, (86, 206, 190), 220, (24, 30, 38))
bombe("tag_haut", 6, 5, 2, 1, "PLUS HAUT !", P2, 210, (232, 176, 62), 230)
bombe("tag_silence", 0, 6, 2, 1, "le silence\na bonne mémoire", P2, 170, (222, 218, 206), 240)
bombe("tag_crew", 2, 6, 2, 1, "VERTIGO", P3, 270, (236, 98, 66), 250, (30, 22, 40))
bombe("tag_lumiere", 4, 6, 2, 1, "on a laissé\nla lumière", P1, 160, (72, 142, 186), 260)
bombe("tag_echo", 6, 6, 2, 1, "ÉCHO", P3, 370, (236, 120, 160), 270, (28, 24, 44))
bombe("tag_iris", 0, 7, 1, 1, "iris\nétait là", P2, 170, (226, 92, 62), 280)
bombe("tag_coeur", 1, 7, 1, 1, "J + M\n1987", P1, 150, (60, 52, 48), 290)

pl = Image.new("RGBA", (8 * C, 8 * C), (90, 88, 80, 0))
for nom, (c, l, w, h) in PLAN.items():
    a = np.asarray(toiles[nom]).copy()
    # la couleur déborde sous l'alpha nul : pas de liseré sombre dans les mipmaps
    op = a[..., 3] > 40
    if op.any() and nom != "neons":
        poids = gaussian_filter(op.astype(np.float32), 6)
        coul = np.stack([gaussian_filter(a[..., k] * op.astype(np.float32), 6) / np.maximum(poids, 1e-3) for k in range(3)], -1)
        moy = a[op][:, :3].mean(0)
        coul = np.where(poids[..., None] > 1e-3, coul, moy)
        a[..., :3] = np.where(op[..., None], a[..., :3], coul)
    pl.paste(Image.fromarray(a, "RGBA"), (c * C, l * C))
pl.save(ICI.parent / "assets/matieres/decoupes.png", compress_level=3)
json.dump(PLAN, open(ICI / "decoupes.json", "w"), indent=0)
if len(sys.argv) > 1:
    f = Image.new("RGBA", pl.size, (128, 120, 110, 255)); f.alpha_composite(pl)
    f.convert("RGB").resize((1600, 1600)).save(sys.argv[1])
