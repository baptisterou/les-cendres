"""Assets de « Ma Vie en Ville » : ville moderne vue de dessus.

Tout est original et produit ici : textures raccordables (numpy/PIL) et objets détaillés (SVG rendu par cairosvg).
Usage : python3 tools/gen_modern.py assets/life
"""
import math
import random
import sys
from pathlib import Path

import cairosvg
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = Path(sys.argv[1] if len(sys.argv) > 1 else "assets/life")
OUT.mkdir(parents=True, exist_ok=True)
SCALE = 2


def png(name, body, w, h):
    svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{DEFS}{body}</svg>'
    cairosvg.svg2png(bytestring=svg.encode(), write_to=str(OUT / f"{name}.png"), output_width=w * SCALE, output_height=h * SCALE)


DEFS = """<defs>
<radialGradient id="shine" cx="30%" cy="25%" r="75%"><stop offset="0" stop-color="#fff" stop-opacity=".6"/><stop offset=".6" stop-color="#fff" stop-opacity="0"/></radialGradient>
<linearGradient id="glass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#d4f1fb"/><stop offset=".35" stop-color="#6fa3b8"/><stop offset="1" stop-color="#1f3442"/></linearGradient>
<linearGradient id="glassH" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#cdeefa"/><stop offset=".5" stop-color="#5e8fa3"/><stop offset="1" stop-color="#22394a"/></linearGradient>
<linearGradient id="chrome" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#f4f6f7"/><stop offset=".5" stop-color="#9aa3a8"/><stop offset="1" stop-color="#e2e6e8"/></linearGradient>
<linearGradient id="hl" x1="0" y1="0" x2="1" y2="0"><stop offset="0" stop-color="#fffbe6"/><stop offset="1" stop-color="#ffe9a3"/></linearGradient>
<filter id="soft" x="-30%" y="-30%" width="160%" height="160%"><feGaussianBlur stdDeviation="2"/></filter>
<filter id="soft1"><feGaussianBlur stdDeviation="0.8"/></filter>
</defs>"""


def shade(hexc, k):
    c = [int(hexc[i:i + 2], 16) for i in (1, 3, 5)]
    if k >= 1:
        c = [int(v + (255 - v) * (k - 1)) for v in c]
    else:
        c = [int(v * k) for v in c]
    return "#%02x%02x%02x" % tuple(max(0, min(255, v)) for v in c)


def body_grad(gid, col):
    # dégradé de carrosserie : bords sombres, milieu clair (volume)
    return (f'<linearGradient id="{gid}" x1="0" y1="0" x2="0" y2="1">'
            f'<stop offset="0" stop-color="{shade(col, .62)}"/><stop offset=".22" stop-color="{shade(col, 1.0)}"/>'
            f'<stop offset=".5" stop-color="{shade(col, 1.22)}"/><stop offset=".78" stop-color="{shade(col, 1.0)}"/>'
            f'<stop offset="1" stop-color="{shade(col, .58)}"/></linearGradient>')


# ------------------------------------------------------------------ textures

def tile_noise(size, scale, octaves=4, seed=0):
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = int(scale * (2 ** o))
        g = rng.random((n, n))
        g = np.tile(g, (2, 2))
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((size * 2, size * 2), Image.BICUBIC)
        out += np.asarray(img, dtype=float)[:size, :size] / 255.0 * amp
        tot += amp
        amp *= 0.5
    return out / tot


def save_rgb(name, arr):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(OUT / f"{name}.png")


def tex_asphalt():
    s = 512
    n = tile_noise(s, 8, 5, 1)
    g = np.random.default_rng(2).random((s, s))
    arr = np.array([74, 76, 84])[None, None] + (n[..., None] - .5) * 22 + (g[..., None] - .5) * 18
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    rng = random.Random(3)
    for _ in range(4):  # raccords de bitume
        x, y = rng.random() * s, rng.random() * s
        d.rectangle((x, y, x + rng.uniform(40, 120), y + rng.uniform(30, 90)), fill=(68, 70, 78))
    img.filter(ImageFilter.GaussianBlur(0.5)).save(OUT / "asphalt.png")


def tex_sidewalk():
    s = 256
    img = Image.new("RGB", (s, s), (170, 168, 162))
    d = ImageDraw.Draw(img)
    rng = random.Random(4)
    t = 64
    for j in range(s // t):
        for i in range(s // t):
            c = 196 + rng.randint(-8, 8)
            d.rectangle((i * t + 1, j * t + 1, i * t + t - 2, j * t + t - 2), fill=(c, c - 2, c - 8))
    arr = np.asarray(img, dtype=float) + (np.random.default_rng(5).random((s, s, 1)) - .5) * 10
    save_rgb("sidewalk", arr)


def tex_pavers():
    s = 256
    img = Image.new("RGB", (s, s), (120, 104, 92))
    d = ImageDraw.Draw(img)
    rng = random.Random(6)
    t = 21
    for j in range(-1, s // t + 2):
        off = (t // 2) if j % 2 else 0
        for i in range(-1, s // t + 2):
            x0, y0 = i * t + off, j * t
            c = rng.randint(-14, 14)
            col = (176 + c, 150 + c, 126 + c) if rng.random() < .8 else (150 + c, 140 + c, 132 + c)
            d.rounded_rectangle((x0 + 1, y0 + 1, x0 + t - 1, y0 + t - 1), 3, fill=col)
    img = img.crop((0, 0, s, s))
    img.save(OUT / "pavers.png")


def tex_grass():
    s = 512
    n = tile_noise(s, 6, 5, 7)
    g = np.random.default_rng(8).random((s, s))
    base = np.stack([70 + n * 40 + g * 18, 150 + n * 50 + g * 22, 66 + n * 22 + g * 12], -1)
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    d = ImageDraw.Draw(img)
    rng = random.Random(9)
    for _ in range(1400):
        x, y = rng.random() * s, rng.random() * s
        c = (rng.randint(80, 120), rng.randint(160, 210), rng.randint(70, 100))
        d.line((x, y, x + rng.uniform(-2, 2), y - rng.uniform(3, 7)), fill=c, width=1)
    for _ in range(40):
        x, y = rng.random() * (s - 8) + 4, rng.random() * (s - 8) + 4
        c = rng.choice([(255, 255, 245), (255, 220, 110), (255, 170, 200)])
        d.ellipse((x - 1.6, y - 1.6, x + 1.6, y + 1.6), fill=c)
    img.save(OUT / "grass.png")


def tex_lawn():
    # gazon tondu à rayures (jardins, stades, quartier chic)
    s = 256
    n = tile_noise(s, 5, 4, 10)
    stripe = ((np.arange(s) // 32) % 2)[None, :].repeat(s, 0)
    base = np.stack([78 + n * 20 + stripe * 10, 168 + n * 26 + stripe * 16, 74 + n * 14 + stripe * 6], -1)
    save_rgb("lawn", base)


def tex_sand():
    s = 512
    n = tile_noise(s, 5, 5, 11)
    g = np.random.default_rng(12).random((s, s))
    base = np.stack([236 + n * 14 + g * 10, 214 + n * 14 + g * 10, 166 + n * 12 + g * 8], -1)
    save_rgb("sand", base)


def tex_sea():
    s = 256
    n = tile_noise(s, 4, 4, 21)
    n2 = tile_noise(s, 9, 3, 22)
    caust = np.abs(np.sin(n * 16.0)) ** 8 + np.abs(np.sin(n2 * 12.0)) ** 10 * .7
    arr = np.stack([30 + n * 20 + caust * 80, 130 + n * 40 + caust * 90, 170 + n * 30 + caust * 70], -1)
    save_rgb("sea", arr)


def tex_pool():
    s = 128
    n = tile_noise(s, 4, 3, 23)
    caust = np.abs(np.sin(n * 20.0)) ** 6
    arr = np.stack([90 + caust * 120, 200 + caust * 50, 230 + caust * 25], -1)
    save_rgb("pool", arr)


def tex_field(name, c1, c2):
    s = 256
    y = np.arange(s)
    rows = (np.sin(y / s * 2 * math.pi * 16) * .5 + .5)[:, None].repeat(s, 1)
    n = tile_noise(s, 6, 3, hash(name) % 100)
    c1, c2 = np.array(c1), np.array(c2)
    arr = c1[None, None] * (1 - rows[..., None]) + c2[None, None] * rows[..., None]
    arr = arr * (0.9 + n[..., None] * 0.2)
    save_rgb(name, arr)


def tex_roof_tiles(name, c1, c2):
    s = 256
    img = Image.new("RGB", (s, s), c2)
    d = ImageDraw.Draw(img)
    rng = random.Random(sum(map(ord, name)))
    rh = 16
    for j in range(s // rh + 1):
        off = 10 if j % 2 else 0
        for i in range(-1, s // 20 + 1):
            x0, y0 = i * 20 + off, j * rh
            k = rng.uniform(-.1, .1)
            col = tuple(int(c * (1 + k)) for c in c1)
            d.rounded_rectangle((x0 + 1, y0, x0 + 19, y0 + rh + 4), 6, fill=col)
            d.line((x0 + 3, y0 + rh, x0 + 17, y0 + rh), fill=tuple(int(c * .72) for c in c1), width=2)
    img.save(OUT / f"{name}.png")


def tex_gravel(name, c):
    s = 256
    g = np.random.default_rng(13).random((s, s))
    n = tile_noise(s, 8, 3, 14)
    arr = np.array(c)[None, None] * (0.86 + g[..., None] * 0.18 + n[..., None] * 0.1)
    save_rgb(name, arr)


def tex_zinc(name, c):
    s = 256
    x = np.arange(s)
    seam = ((x % 32) < 3)[None, :].repeat(s, 0)
    n = tile_noise(s, 4, 3, 15)
    arr = np.array(c)[None, None] * (0.95 + n[..., None] * .1) * (1 - seam[..., None] * .25)
    save_rgb(name, arr)


def tex_deck():
    s = 256
    img = Image.new("RGB", (s, s), (150, 104, 70))
    d = ImageDraw.Draw(img)
    rng = random.Random(16)
    for j in range(s // 16):
        c = rng.randint(-12, 12)
        d.rectangle((0, j * 16 + 1, s, j * 16 + 14), fill=(176 + c, 124 + c, 84 + c))
    img.save(OUT / "deck.png")


def tex_glass_roof():
    s = 256
    n = tile_noise(s, 3, 3, 17)
    x = np.arange(s)
    grid = (((x % 64) < 3)[None, :] | ((x % 64) < 3)[:, None])
    arr = np.stack([110 + n * 60, 150 + n * 60, 175 + n * 50], -1) * (1 - grid[..., None] * .35)
    save_rgb("roof_glass", arr)


# ------------------------------------------------------------------ véhicules

CAR_DIMS = {
    "citadine": (100, 52), "berline": (124, 56), "suv": (128, 62), "sport": (124, 56), "pickup": (136, 62),
    "van": (140, 64), "taxi": (124, 56), "police": (128, 58), "ambulance": (148, 66), "depanneuse": (164, 66),
    "bus": (240, 74), "livraison": (150, 66),
}


def car(name, kind, col, seed=0):
    rng = random.Random(seed)
    w, h = CAR_DIMS[kind]
    W, H = w + 24, h + 24
    x0, y0 = 12, 12
    gid = "b" + name
    s = f"<defs>{body_grad(gid, col)}</defs>"
    s += f'<rect x="{x0 + 5}" y="{y0 + 7}" width="{w}" height="{h}" rx="16" fill="#000" opacity=".38" filter="url(#soft)"/>'
    # roues (dépassent légèrement)
    for wx in (x0 + w * .16, x0 + w * .72):
        for wy in (y0 - 3, y0 + h - 8):
            s += f'<rect x="{wx:.1f}" y="{wy}" width="{w * .14:.1f}" height="11" rx="4" fill="#121314"/>'
    big = kind in ("ambulance", "depanneuse", "bus", "livraison", "van")
    rx = 8 if big else (18 if kind == "sport" else 14)
    s += f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="{rx}" fill="url(#{gid})"/>'
    s += f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="{rx}" fill="none" stroke="{shade(col, .45)}" stroke-width="1.5"/>'
    # rétroviseurs
    for my in (y0 - 4, y0 + h - 2):
        s += f'<rect x="{x0 + w * .58:.1f}" y="{my}" width="7" height="6" rx="2" fill="{shade(col, .7)}"/>'
    if kind == "bus":
        s += f'<rect x="{x0 + w - 26}" y="{y0 + 6}" width="18" height="{h - 12}" rx="5" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + 8}" y="{y0 + 8}" width="{w - 40}" height="{h - 16}" rx="5" fill="{shade(col, 1.15)}"/>'
        for k in range(4):
            s += f'<rect x="{x0 + 24 + k * 48}" y="{y0 + h / 2 - 8}" width="30" height="16" rx="3" fill="#8f9aa0"/>'
        for k in range(10):
            s += f'<rect x="{x0 + 12 + k * 20}" y="{y0 + 1}" width="14" height="4" rx="1" fill="url(#glassH)"/><rect x="{x0 + 12 + k * 20}" y="{y0 + h - 5}" width="14" height="4" rx="1" fill="url(#glassH)"/>'
    elif kind in ("ambulance", "livraison"):
        s += f'<rect x="{x0 + w - 34}" y="{y0 + 6}" width="22" height="{h - 12}" rx="6" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + 6}" y="{y0 + 5}" width="{w - 46}" height="{h - 10}" rx="5" fill="{shade(col, 1.18)}"/>'
        s += f'<rect x="{x0 + 6}" y="{y0 + 5}" width="{w - 46}" height="{h - 10}" rx="5" fill="none" stroke="{shade(col, .8)}" stroke-width="1"/>'
        if kind == "ambulance":
            cx, cy = x0 + (w - 40) / 2, y0 + h / 2
            s += f'<rect x="{cx - 14}" y="{cy - 4}" width="28" height="8" fill="#e23b3b"/><rect x="{cx - 4}" y="{cy - 14}" width="8" height="28" fill="#e23b3b"/>'
            s += f'<rect x="{x0 + w - 42}" y="{y0 + 8}" width="6" height="{h - 16}" rx="2" fill="#3b8bff"/>'
            s += f'<rect x="{x0 + 6}" y="{y0 + h / 2 - 2}" width="{w - 46}" height="4" fill="#ffd23a" opacity=".9"/>'
        else:
            s += f'<rect x="{x0 + 20}" y="{y0 + h / 2 - 9}" width="{w - 80}" height="18" rx="4" fill="#ffffff" opacity=".85"/>'
            s += f'<circle cx="{x0 + 30}" cy="{y0 + h / 2}" r="6" fill="{shade(col, .7)}"/>'
    elif kind == "depanneuse":
        s += f'<rect x="{x0 + w - 40}" y="{y0 + 6}" width="32" height="{h - 12}" rx="6" fill="{shade(col, 1.1)}"/>'
        s += f'<rect x="{x0 + w - 34}" y="{y0 + 8}" width="16" height="{h - 16}" rx="5" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + w - 46}" y="{y0 + 10}" width="6" height="{h - 20}" fill="#ffa21a"/>'
        s += f'<rect x="{x0 + 4}" y="{y0 + 4}" width="{w - 54}" height="{h - 8}" rx="3" fill="#5b6066"/>'
        for k in range(6):
            s += f'<rect x="{x0 + 10 + k * 18}" y="{y0 + 6}" width="3" height="{h - 12}" fill="#4a4e53"/>'
        s += f'<rect x="{x0 + 14}" y="{y0 + h / 2 - 4}" width="{w - 70}" height="8" fill="url(#chrome)"/><circle cx="{x0 + 12}" cy="{y0 + h / 2}" r="6" fill="#2b2b2b"/>'
    elif kind == "pickup":
        s += f'<rect x="{x0 + 6}" y="{y0 + 7}" width="{w * .42}" height="{h - 14}" rx="4" fill="{shade(col, .72)}"/>'
        s += f'<rect x="{x0 + 10}" y="{y0 + 11}" width="{w * .42 - 8}" height="{h - 22}" rx="3" fill="{shade(col, .55)}"/>'
        s += f'<rect x="{x0 + w * .5}" y="{y0 + 6}" width="{w * .14}" height="{h - 12}" rx="7" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + w * .64}" y="{y0 + 7}" width="{w * .18}" height="{h - 14}" rx="6" fill="{shade(col, 1.1)}"/>'
        s += f'<rect x="{x0 + w * .82}" y="{y0 + 7}" width="{w * .08}" height="{h - 14}" rx="5" fill="url(#glass)"/>'
    elif kind == "van":
        s += f'<rect x="{x0 + w - 30}" y="{y0 + 6}" width="20" height="{h - 12}" rx="6" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + 6}" y="{y0 + 6}" width="{w - 40}" height="{h - 12}" rx="6" fill="{shade(col, 1.12)}"/>'
        for k in range(3):
            s += f'<rect x="{x0 + 16 + k * 30}" y="{y0 + 12}" width="20" height="{h - 24}" rx="3" fill="{shade(col, .95)}"/>'
    else:
        # voitures : capot, pare-brise, toit, lunette arrière
        front = x0 + w * (.66 if kind != "sport" else .62)
        s += f'<path d="M{front} {y0 + 6} Q{front + w * .12} {y0 + h / 2} {front} {y0 + h - 6}" stroke="{shade(col, .75)}" stroke-width="1.4" fill="none"/>'
        s += f'<rect x="{x0 + w * .46:.1f}" y="{y0 + 6}" width="{w * .2:.1f}" height="{h - 12}" rx="9" fill="url(#glass)"/>'
        roof = shade(col, 1.12) if kind not in ("police",) else "#ffffff"
        s += f'<rect x="{x0 + w * .22:.1f}" y="{y0 + 7}" width="{w * .26:.1f}" height="{h - 14}" rx="7" fill="{roof}"/>'
        s += f'<rect x="{x0 + w * .12:.1f}" y="{y0 + 8}" width="{w * .11:.1f}" height="{h - 16}" rx="7" fill="url(#glass)"/>'
        s += f'<path d="M{x0 + w * .23} {y0 + 3} L{x0 + w * .64} {y0 + 3} M{x0 + w * .23} {y0 + h - 3} L{x0 + w * .64} {y0 + h - 3}" stroke="url(#glassH)" stroke-width="3" stroke-linecap="round"/>'
        if kind == "sport":
            s += f'<rect x="{x0 + w * .7:.1f}" y="{y0 + h / 2 - 5}" width="{w * .25:.1f}" height="4" fill="#fff" opacity=".8"/><rect x="{x0 + w * .7:.1f}" y="{y0 + h / 2 + 1}" width="{w * .25:.1f}" height="4" fill="#fff" opacity=".8"/>'
            s += f'<rect x="{x0 + 2}" y="{y0 + 6}" width="7" height="{h - 12}" rx="2" fill="{shade(col, .5)}"/>'
        if kind == "taxi":
            s += f'<rect x="{x0 + w * .3:.1f}" y="{y0 + h / 2 - 7}" width="18" height="14" rx="3" fill="#202020"/><rect x="{x0 + w * .3 + 2:.1f}" y="{y0 + h / 2 - 5}" width="14" height="10" rx="2" fill="#fff2a8"/>'
            for k in range(8):
                s += f'<rect x="{x0 + 10 + k * 13}" y="{y0 + h / 2 - 1}" width="6" height="2" fill="#222" opacity=".0"/>'
            s += f'<rect x="{x0 + w * .08:.1f}" y="{y0 + 1}" width="{w * .84:.1f}" height="3" fill="#111" opacity=".6"/>'
        if kind == "police":
            s += f'<rect x="{x0 + w * .3:.1f}" y="{y0 + 8}" width="10" height="{(h - 16) / 2}" rx="2" fill="#2f6bff"/><rect x="{x0 + w * .3:.1f}" y="{y0 + h / 2}" width="10" height="{(h - 16) / 2}" rx="2" fill="#ff3434"/>'
            s += f'<rect x="{x0 + w * .68:.1f}" y="{y0 + 6}" width="{w * .3:.1f}" height="{h - 12}" rx="6" fill="#1d2a4a"/>'
    # phares, feux, calandre
    s += f'<rect x="{x0 + w - 6}" y="{y0 + 6}" width="5" height="{h * .2:.1f}" rx="2" fill="url(#hl)"/><rect x="{x0 + w - 6}" y="{y0 + h * .8 - 6:.1f}" width="5" height="{h * .2:.1f}" rx="2" fill="url(#hl)"/>'
    s += f'<rect x="{x0 + 1}" y="{y0 + 6}" width="4" height="{h * .18:.1f}" rx="2" fill="#e5332a"/><rect x="{x0 + 1}" y="{y0 + h * .82 - 6:.1f}" width="4" height="{h * .18:.1f}" rx="2" fill="#e5332a"/>'
    s += f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="{rx}" fill="url(#shine)"/>'
    png(name, s, W, H)


def scooter(name, col, box=None):
    w, h = 64, 26
    s = f'<ellipse cx="38" cy="22" rx="30" ry="9" fill="#000" opacity=".35" filter="url(#soft)"/>'
    s += '<rect x="4" y="12" width="14" height="8" rx="4" fill="#151515"/><rect x="50" y="12" width="14" height="8" rx="4" fill="#151515"/>'
    s += f'<path d="M8 10 Q8 4 18 5 L50 7 Q60 8 60 16 Q60 24 50 25 L18 27 Q8 28 8 22Z" fill="{col}"/>'
    s += f'<path d="M8 10 Q8 4 18 5 L50 7 Q60 8 60 16 Q60 24 50 25 L18 27 Q8 28 8 22Z" fill="url(#shine)"/>'
    s += '<rect x="52" y="2" width="4" height="28" rx="2" fill="#333"/><circle cx="54" cy="2.5" r="2.5" fill="#222"/><circle cx="54" cy="29.5" r="2.5" fill="#222"/>'
    s += '<rect x="60" y="13" width="4" height="6" rx="2" fill="url(#hl)"/>'
    s += '<ellipse cx="34" cy="16" rx="9" ry="6" fill="#2a2a2a"/>'
    if box:
        s += f'<rect x="4" y="7" width="20" height="18" rx="2" fill="{box}"/><rect x="4" y="7" width="20" height="18" rx="2" fill="url(#shine)"/><rect x="8" y="13" width="12" height="6" rx="1" fill="#fff" opacity=".85"/>'
    png(name, s, 70, 34)


# ------------------------------------------------------------------ personnages

def person(name, top, hair, skin, pants="#3b4a63", hat=None, extra=""):
    s = '<ellipse cx="22" cy="24" rx="13" ry="8" fill="#000" opacity=".3" filter="url(#soft)"/>'
    # épaules / torse vus de dessus
    s += f'<ellipse cx="20" cy="20" rx="8.5" ry="13" fill="{shade(top, .75)}"/>'
    s += f'<ellipse cx="20" cy="20" rx="7.5" ry="12" fill="{top}"/>'
    # bras
    s += f'<ellipse cx="22" cy="8" rx="5" ry="3.2" fill="{shade(top, .9)}"/><ellipse cx="22" cy="32" rx="5" ry="3.2" fill="{shade(top, .9)}"/>'
    s += f'<circle cx="26.5" cy="8" r="2.4" fill="{skin}"/><circle cx="26.5" cy="32" r="2.4" fill="{skin}"/>'
    # tête
    s += f'<circle cx="21" cy="20" r="6.6" fill="{skin}"/>'
    if hat:
        s += f'<circle cx="20.5" cy="20" r="7" fill="{hat}"/><path d="M24 14 Q30 20 24 26Z" fill="{shade(hat, .7)}"/>'
    else:
        s += f'<path d="M14.5 20 Q14.5 13 21 13.2 Q25.5 13.5 25 17 Q22 16 21 20 Q22 24 25 23 Q25.5 26.8 21 26.8 Q14.5 27 14.5 20Z" fill="{hair}"/>'
    s += extra
    s += '<ellipse cx="20" cy="20" rx="7.5" ry="12" fill="url(#shine)" opacity=".6"/>'
    png(name, s, 40, 40)


# ------------------------------------------------------------------ végétation

def tree(name, r, greens, blossom=None, seed=0):
    rng = random.Random(seed)
    S = int(r * 2 + 44)
    c = S / 2
    s = f'<ellipse cx="{c + 12}" cy="{c + 16}" rx="{r * 1.02}" ry="{r * .85}" fill="#0a1a10" opacity=".35" filter="url(#soft)"/>'
    gid = f"t{name}"
    s += f'<defs><radialGradient id="{gid}" cx="35%" cy="30%" r="80%"><stop offset="0" stop-color="{shade(greens[0], 1.25)}"/><stop offset=".7" stop-color="{greens[0]}"/><stop offset="1" stop-color="{shade(greens[0], .6)}"/></radialGradient></defs>'
    for layer, k in enumerate((1.0, .8, .58, .36)):
        g = greens[min(layer, len(greens) - 1)]
        for i in range(10):
            a = i * 2 * math.pi / 10 + rng.uniform(-.3, .3)
            d = r * k * rng.uniform(.35, .62)
            rr = r * k * rng.uniform(.36, .5)
            fill = f"url(#{gid})" if layer == 0 else g
            s += f'<circle cx="{c + math.cos(a) * d - layer * 3:.1f}" cy="{c + math.sin(a) * d - layer * 4:.1f}" r="{rr:.1f}" fill="{fill}"/>'
            s += f'<circle cx="{c + math.cos(a) * d - layer * 3 - rr * .3:.1f}" cy="{c + math.sin(a) * d - layer * 4 - rr * .3:.1f}" r="{rr * .45:.1f}" fill="#fff" opacity=".07"/>'
    if blossom:
        for i in range(int(r * 1.6)):
            a, d = rng.uniform(0, 2 * math.pi), rng.uniform(0, r * .9)
            s += f'<circle cx="{c + math.cos(a) * d:.1f}" cy="{c + math.sin(a) * d:.1f}" r="{rng.uniform(1.5, 3.2):.1f}" fill="{blossom}"/>'
    png(name, s, S, S)


def palm(name, seed=0):
    rng = random.Random(seed)
    S = 110
    c = S / 2
    s = f'<ellipse cx="{c + 14}" cy="{c + 18}" rx="40" ry="30" fill="#0a1a10" opacity=".3" filter="url(#soft)"/>'
    n = 9
    for i in range(n):
        a = i * 2 * math.pi / n + rng.uniform(-.2, .2)
        L = rng.uniform(38, 48)
        ex, ey = c + math.cos(a) * L, c + math.sin(a) * L
        nx, ny = -math.sin(a), math.cos(a)
        g = rng.choice(["#3f9a4a", "#4fae55", "#368a42"])
        s += f'<path d="M{c} {c} Q{c + math.cos(a) * L * .5 + nx * 9:.1f} {c + math.sin(a) * L * .5 + ny * 9:.1f} {ex:.1f} {ey:.1f} Q{c + math.cos(a) * L * .5 - nx * 9:.1f} {c + math.sin(a) * L * .5 - ny * 9:.1f} {c} {c}Z" fill="{g}"/>'
        s += f'<path d="M{c} {c} L{ex:.1f} {ey:.1f}" stroke="{shade(g, .7)}" stroke-width="1.2"/>'
    s += f'<circle cx="{c}" cy="{c}" r="6" fill="#8a6a3a"/><circle cx="{c - 3}" cy="{c - 2}" r="2.5" fill="#6b4a2a"/><circle cx="{c + 3}" cy="{c + 1}" r="2.5" fill="#6b4a2a"/>'
    png(name, s, S, S)


def conifer(name, seed=0):
    rng = random.Random(seed)
    S = 90
    c = S / 2
    s = f'<ellipse cx="{c + 10}" cy="{c + 12}" rx="32" ry="26" fill="#0a1a10" opacity=".35" filter="url(#soft)"/>'
    for k, (r, g) in enumerate([(34, "#2e6b45"), (26, "#357a4e"), (18, "#3f8c58"), (10, "#4fa066")]):
        pts = []
        for i in range(16):
            a = i * 2 * math.pi / 16
            rr = r * (1 if i % 2 == 0 else .78) * rng.uniform(.93, 1.05)
            pts.append(f"{c + math.cos(a) * rr - k * 1.5:.1f},{c + math.sin(a) * rr - k * 2:.1f}")
        s += f'<polygon points="{" ".join(pts)}" fill="{g}"/>'
    png(name, s, S, S)


def bush(name, col, flower, seed):
    rng = random.Random(seed)
    s = '<ellipse cx="34" cy="36" rx="24" ry="13" fill="#000" opacity=".28" filter="url(#soft)"/>'
    for i in range(9):
        cx, cy, r = 30 + rng.uniform(-14, 14), 28 + rng.uniform(-8, 8), rng.uniform(7, 12)
        s += f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{r:.1f}" fill="{shade(col, rng.uniform(.85, 1.15))}"/><circle cx="{cx - r * .3:.1f}" cy="{cy - r * .3:.1f}" r="{r * .4:.1f}" fill="#fff" opacity=".1"/>'
    if flower:
        for i in range(18):
            s += f'<circle cx="{30 + rng.uniform(-18, 18):.1f}" cy="{28 + rng.uniform(-11, 11):.1f}" r="2.4" fill="{flower}"/>'
    png(name, s, 64, 56)


# ------------------------------------------------------------------ mobilier urbain et objets

def props():
    sh = lambda x, y, w, h: f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="3" fill="#000" opacity=".3" filter="url(#soft)"/>'
    # lampadaire (vu de dessus : mât + tête)
    png("lamp", '<ellipse cx="13" cy="15" rx="7" ry="4" fill="#000" opacity=".3" filter="url(#soft)"/><circle cx="10" cy="10" r="4" fill="#3b4148"/><rect x="10" y="8" width="22" height="4" rx="2" fill="#4a5058"/><ellipse cx="33" cy="10" rx="7" ry="5" fill="#2d3238"/><ellipse cx="33" cy="10" rx="5" ry="3.4" fill="#fff4c8"/>', 44, 22)
    # feu tricolore
    png("traffic_light", sh(4, 4, 16, 36) + '<rect x="2" y="2" width="14" height="34" rx="4" fill="#25292e"/><circle cx="9" cy="9" r="4" fill="#ff4a3a"/><circle cx="9" cy="19" r="4" fill="#5a4a2a"/><circle cx="9" cy="29" r="4" fill="#2a5a3a"/>', 22, 42)
    png("hydrant", '<ellipse cx="12" cy="13" rx="8" ry="5" fill="#000" opacity=".3" filter="url(#soft)"/><circle cx="10" cy="10" r="7" fill="#d73a2c"/><circle cx="10" cy="10" r="4" fill="#ff6a4a"/><rect x="2" y="8" width="16" height="4" rx="2" fill="#b02a20"/><circle cx="10" cy="10" r="7" fill="url(#shine)"/>', 22, 22)
    png("bin", sh(4, 4, 20, 20) + '<rect x="2" y="2" width="20" height="20" rx="4" fill="#2f7a4f"/><rect x="5" y="5" width="14" height="14" rx="3" fill="#3f9a64"/><rect x="2" y="2" width="20" height="20" rx="4" fill="url(#shine)"/>', 28, 28)
    png("mailbox", sh(4, 4, 18, 14) + '<rect x="2" y="2" width="18" height="14" rx="6" fill="#e8c23a"/><rect x="4" y="7" width="14" height="3" fill="#2a2a2a"/><rect x="2" y="2" width="18" height="14" rx="6" fill="url(#shine)"/>', 26, 22)
    png("bench", '<ellipse cx="30" cy="20" rx="26" ry="8" fill="#000" opacity=".25" filter="url(#soft)"/><rect x="4" y="9" width="52" height="9" rx="2" fill="#9a6a3c"/><rect x="4" y="9" width="52" height="3" fill="#b98250"/><rect x="4" y="3" width="52" height="5" rx="2" fill="#7a5230"/><rect x="6" y="2" width="4" height="17" fill="#2d3238"/><rect x="50" y="2" width="4" height="17" fill="#2d3238"/>', 62, 26)
    png("cafe_table", '<ellipse cx="32" cy="34" rx="26" ry="16" fill="#000" opacity=".25" filter="url(#soft)"/><circle cx="30" cy="30" r="26" fill="#e84a5f"/><path d="M30 4 L30 56 M4 30 L56 30 M12 12 L48 48 M48 12 L12 48" stroke="#fff" stroke-width="3" opacity=".7"/><circle cx="30" cy="30" r="26" fill="url(#shine)"/><circle cx="30" cy="30" r="3" fill="#ddd"/>', 64, 64)
    png("umbrella_beach", '<ellipse cx="34" cy="36" rx="26" ry="16" fill="#000" opacity=".2" filter="url(#soft)"/>' + "".join(
        f'<path d="M30 30 L{30 + math.cos(a) * 26:.1f} {30 + math.sin(a) * 26:.1f} A26 26 0 0 1 {30 + math.cos(a + math.pi / 4) * 26:.1f} {30 + math.sin(a + math.pi / 4) * 26:.1f}Z" fill="{["#ffcf3a", "#ffffff", "#3ab0e8", "#ffffff"][i % 4]}"/>' for i, a in enumerate([k * math.pi / 4 for k in range(8)])) + '<circle cx="30" cy="30" r="26" fill="url(#shine)"/>', 64, 64)
    png("towel", '<rect x="2" y="2" width="22" height="40" rx="2" fill="#ff7a59"/><rect x="2" y="10" width="22" height="4" fill="#fff"/><rect x="2" y="30" width="22" height="4" fill="#fff"/>', 26, 44)
    png("boat", '<ellipse cx="58" cy="30" rx="52" ry="16" fill="#000" opacity=".25" filter="url(#soft)"/><path d="M4 24 Q40 4 100 14 Q112 24 100 34 Q40 44 4 24Z" fill="#f4f4f2"/><path d="M14 24 Q40 12 86 18 Q94 24 86 30 Q40 36 14 24Z" fill="#c69a6a"/><rect x="40" y="18" width="26" height="12" rx="3" fill="url(#glass)"/><path d="M4 24 Q40 4 100 14 Q112 24 100 34 Q40 44 4 24Z" fill="url(#shine)"/>', 116, 48)
    png("bus_stop", sh(4, 4, 70, 22) + '<rect x="2" y="2" width="70" height="20" rx="3" fill="#cfe8f0" opacity=".8"/><rect x="2" y="2" width="70" height="5" rx="2" fill="#2d6fae"/><rect x="6" y="12" width="40" height="6" rx="2" fill="#5a6066"/>', 78, 28)
    png("kiosk", sh(4, 4, 40, 34) + '<rect x="2" y="2" width="40" height="34" rx="4" fill="#2f8f6f"/><rect x="2" y="2" width="40" height="8" rx="3" fill="#ffd23a"/><rect x="6" y="14" width="32" height="16" fill="#f4f1e8"/><rect x="2" y="2" width="40" height="34" rx="4" fill="url(#shine)"/>', 48, 42)
    png("food_truck", sh(5, 6, 110, 52) + '<rect x="2" y="2" width="110" height="50" rx="8" fill="#ff8a3a"/><rect x="8" y="8" width="70" height="38" rx="4" fill="#ffc46a"/><rect x="84" y="8" width="20" height="38" rx="5" fill="url(#glass)"/><rect x="14" y="20" width="56" height="14" rx="3" fill="#fff" opacity=".9"/><rect x="2" y="2" width="110" height="50" rx="8" fill="url(#shine)"/>', 120, 60)
    png("container_blue", sh(6, 6, 120, 44) + '<rect x="0" y="0" width="120" height="44" rx="3" fill="#2f78b8"/>' + "".join(f'<rect x="{4 + k * 12}" y="3" width="6" height="38" fill="#2a68a0"/>' for k in range(10)) + '<rect x="0" y="0" width="120" height="44" rx="3" fill="url(#shine)"/>', 130, 54)
    png("container_red", sh(6, 6, 120, 44) + '<rect x="0" y="0" width="120" height="44" rx="3" fill="#c8463a"/>' + "".join(f'<rect x="{4 + k * 12}" y="3" width="6" height="38" fill="#a83a30"/>' for k in range(10)) + '<rect x="0" y="0" width="120" height="44" rx="3" fill="url(#shine)"/>', 130, 54)
    png("container_green", sh(6, 6, 120, 44) + '<rect x="0" y="0" width="120" height="44" rx="3" fill="#3f9a5a"/>' + "".join(f'<rect x="{4 + k * 12}" y="3" width="6" height="38" fill="#348a4c"/>' for k in range(10)) + '<rect x="0" y="0" width="120" height="44" rx="3" fill="url(#shine)"/>', 130, 54)
    png("fountain", '<ellipse cx="54" cy="58" rx="48" ry="18" fill="#000" opacity=".22" filter="url(#soft)"/><circle cx="50" cy="50" r="46" fill="#d9d2c4"/><circle cx="50" cy="50" r="40" fill="#4fb4d8"/>' + "".join(f'<circle cx="{50 + math.cos(i * .52) * 24:.1f}" cy="{50 + math.sin(i * .52) * 24:.1f}" r="3" fill="#bff0ff"/>' for i in range(12)) + '<circle cx="50" cy="50" r="12" fill="#e8e2d4"/><circle cx="50" cy="50" r="6" fill="#9ee6ff"/><circle cx="50" cy="50" r="40" fill="url(#shine)"/>', 104, 104)
    # toits : climatiseurs, réservoir, panneaux solaires, verrière, héliport
    png("roof_ac", '<rect x="5" y="6" width="34" height="26" rx="3" fill="#000" opacity=".3" filter="url(#soft)"/><rect x="2" y="2" width="34" height="26" rx="3" fill="#c9ced2"/><circle cx="19" cy="15" r="9" fill="#8e979e"/><circle cx="19" cy="15" r="6" fill="#5e676e"/><path d="M13 15 L25 15 M19 9 L19 21" stroke="#aab2b8" stroke-width="2"/>', 42, 34)
    png("roof_tank", '<circle cx="26" cy="27" r="20" fill="#000" opacity=".3" filter="url(#soft)"/><circle cx="22" cy="22" r="20" fill="#8a6a4a"/><circle cx="22" cy="22" r="16" fill="#a5805a"/><circle cx="22" cy="22" r="20" fill="url(#shine)"/>', 48, 48)
    png("roof_solar", '<rect x="5" y="6" width="60" height="34" rx="2" fill="#000" opacity=".3" filter="url(#soft)"/><rect x="2" y="2" width="60" height="34" rx="2" fill="#1f3a6a"/>' + "".join(f'<rect x="{4 + i * 14.5:.1f}" y="{4 + j * 10.5:.1f}" width="13" height="9.5" fill="#2f5aa0"/>' for i in range(4) for j in range(3)) + '<rect x="2" y="2" width="60" height="34" rx="2" fill="url(#shine)"/>', 68, 42)
    png("roof_skylight", '<rect x="2" y="2" width="40" height="40" rx="3" fill="#dfe3e6"/><rect x="6" y="6" width="32" height="32" rx="2" fill="url(#glass)"/><path d="M22 6 L22 38 M6 22 L38 22" stroke="#dfe3e6" stroke-width="2"/>', 44, 44)
    png("helipad", '<circle cx="60" cy="60" r="56" fill="#3a3e44"/><circle cx="60" cy="60" r="48" fill="none" stroke="#ffd23a" stroke-width="4"/><path d="M42 38 L42 82 M78 38 L78 82 M42 60 L78 60" stroke="#fff" stroke-width="8"/>', 120, 120)
    # objets de mission
    png("pizza_box", '<rect x="4" y="5" width="30" height="30" rx="2" fill="#000" opacity=".3" filter="url(#soft)"/><rect x="2" y="2" width="30" height="30" rx="2" fill="#f2e2c4"/><circle cx="17" cy="17" r="10" fill="#e8463a"/><circle cx="17" cy="17" r="10" fill="none" stroke="#c8963a" stroke-width="2"/>', 36, 36)
    png("newspaper", '<rect x="2" y="2" width="22" height="14" rx="1" fill="#f6f4ee"/><rect x="4" y="5" width="18" height="2" fill="#555"/><rect x="4" y="9" width="12" height="2" fill="#999"/>', 26, 18)
    png("cone", '<circle cx="12" cy="12" r="10" fill="#ff7a1a"/><circle cx="12" cy="12" r="6" fill="#fff"/><circle cx="12" cy="12" r="3" fill="#ff7a1a"/>', 24, 24)
    png("bike_rack", '<rect x="2" y="2" width="60" height="22" rx="3" fill="#9aa3a8" opacity=".6"/>' + "".join(f'<rect x="{6 + k * 14}" y="0" width="4" height="26" rx="2" fill="{["#e84a5f", "#3ab0e8", "#ffcf3a", "#3f9a5a"][k]}"/>' for k in range(4)), 64, 26)


def main():
    tex_asphalt(); tex_sidewalk(); tex_pavers(); tex_grass(); tex_lawn(); tex_sand(); tex_sea(); tex_pool(); tex_deck(); tex_glass_roof()
    tex_field("field_wheat", (226, 190, 96), (196, 160, 70))
    tex_field("field_green", (120, 170, 80), (96, 146, 62))
    tex_field("field_lavender", (150, 120, 200), (110, 150, 90))
    tex_roof_tiles("roof_red", (200, 98, 66), (130, 60, 40))
    tex_roof_tiles("roof_brown", (150, 100, 70), (90, 60, 42))
    tex_roof_tiles("roof_slate", (96, 106, 122), (56, 62, 72))
    tex_gravel("roof_gravel", (176, 172, 164))
    tex_gravel("roof_dark", (92, 96, 104))
    tex_zinc("roof_zinc", (150, 160, 170))
    tex_zinc("roof_shed", (120, 150, 170))
    palette = ["#e8463a", "#2f7fd8", "#f4f4f2", "#2a2d33", "#3fae6a", "#ffb23a", "#8a5ad8", "#c0c6cc", "#1f4a8a", "#d86a9a"]
    for kind in ["citadine", "berline", "suv", "sport", "pickup", "van"]:
        for i in range(6):
            car(f"car_{kind}_{i}", kind, palette[(i * 3 + len(kind)) % len(palette)], i)
    car("car_taxi", "taxi", "#ffcf2a")
    car("car_police", "police", "#1f2f5a")
    car("car_ambulance", "ambulance", "#f4f4f2")
    car("car_depanneuse", "depanneuse", "#ff8a1a")
    car("car_bus", "bus", "#e23b3b")
    car("car_livraison", "livraison", "#3f9a64")
    car("car_sport_gold", "sport", "#e8b830")
    scooter("scooter_pizza", "#e8463a", "#f2e2c4")
    scooter("scooter_0", "#3ab0e8")
    scooter("scooter_1", "#8ad84a")
    skins = ["#f1c9a5", "#e0ac84", "#c68a5e", "#8d5a3b", "#5e3a24"]
    hairs = ["#2a1c14", "#5a3a22", "#c89a4a", "#1a1a1a", "#a8452a", "#e8d8b0"]
    tops = ["#e8463a", "#2f7fd8", "#3fae6a", "#ffb23a", "#8a5ad8", "#f4f4f2", "#2a2d33", "#d86a9a", "#2ab0b0", "#7a5a3a"]
    for i in range(12):
        person(f"ped_{i}", tops[i % len(tops)], hairs[i % len(hairs)], skins[i % len(skins)])
    person("player", "#ff6a2a", "#2a1c14", "#e0ac84", extra='<rect x="9" y="12" width="5" height="16" rx="2" fill="#1f4a8a"/>')
    # tenues à acheter pour le joueur
    outfits = [("skin_sport", "#3ab0e8", "#2a1c14", None), ("skin_costume", "#23262d", "#2a1c14", None), ("skin_cuir", "#4a2f22", "#1a1a1a", None),
               ("skin_hawai", "#ff8ac0", "#c89a4a", None), ("skin_casquette", "#3fae6a", "#2a1c14", "#d83a3a"), ("skin_dore", "#e8b830", "#1a1a1a", "#fff2a8"),
               ("skin_hoodie", "#8a5ad8", "#2a1c14", "#6a3ab8"), ("skin_rasta", "#2f8a4a", "#1a1a1a", "#ffd23a")]
    for n, top, hair, hat in outfits:
        person(n, top, hair, "#e0ac84", hat=hat)
    person("cop", "#1f3a6a", "#1a1a1a", "#c68a5e", hat="#16264a")
    person("medic", "#f4f4f2", "#5a3a22", "#f1c9a5", extra='<rect x="17" y="14" width="6" height="12" fill="#e23b3b"/>')
    person("gangster", "#2a2d33", "#1a1a1a", "#e0ac84", hat="#1a1a1a")
    person("boss", "#5a2a4a", "#e8d8b0", "#f1c9a5")
    greens = [["#4caf50", "#5cc062", "#6fd074"], ["#3f9a4a", "#4fae55", "#62c064"], ["#6aa83a", "#7cbc44", "#90d052"], ["#2f8a5a", "#3f9e68", "#52b47a"]]
    for i, g in enumerate(greens):
        tree(f"tree_{i}", 34 + i * 3, g, None, i)
    tree("tree_blossom", 34, ["#f2a6c0", "#f7b8cf", "#fbd0e0"], "#ffffff", 9)
    tree("tree_autumn", 36, ["#e08a2a", "#f0a040", "#f8c060"], None, 10)
    palm("palm_0", 1)
    palm("palm_1", 2)
    conifer("conifer_0", 3)
    for i, (c, f) in enumerate([("#3f9a4a", None), ("#4fae55", "#ff7aa8"), ("#3a8a46", "#ffd23a"), ("#4a9e50", "#ffffff"), ("#56b05a", "#b48aff")]):
        bush(f"bush_{i}", c, f, i)
    props()
    names = sorted(f.stem for f in OUT.glob("*.png"))
    rows = ",\n\t".join(", ".join(f'"{n}"' for n in names[i:i + 8]) for i in range(0, len(names), 8))
    (Path(__file__).parent.parent / "scripts/life/assets.gd").write_text(f"## Liste des images de la ville (générée par tools/gen_modern.py).\nextends RefCounted\n\nconst NAMES := [\n\t{rows},\n]\n")
    print("ok", len(names))


if __name__ == "__main__":
    main()
