"""Génère les assets de Grisaille : textures raccordables et objets vus de dessus.

Tout est original et produit par ce script (SVG rendu en PNG + textures numpy).
Usage : python3 tools/gen_assets.py assets/city
"""
import math
import random
import sys
from pathlib import Path

import cairosvg
import numpy as np
from PIL import Image, ImageFilter

OUT = Path(sys.argv[1])
OUT.mkdir(parents=True, exist_ok=True)


def png(name, svg, w, h, scale=2):
    doc = f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">{svg}</svg>'
    cairosvg.svg2png(bytestring=doc.encode(), write_to=str(OUT / f"{name}.png"), output_width=w * scale, output_height=h * scale)


# ------------------------------------------------------------------ textures raccordables

def tile_noise(size, scale, octaves=4, seed=0):
    """Bruit de valeur raccordable (périodique)."""
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size))
    amp, tot = 1.0, 0.0
    for o in range(octaves):
        n = int(scale * (2 ** o))
        g = rng.random((n, n))
        g = np.tile(g, (2, 2))
        img = Image.fromarray((g * 255).astype(np.uint8)).resize((size * 2, size * 2), Image.BICUBIC)
        a = np.asarray(img, dtype=float)[:size, :size] / 255.0
        out += a * amp
        tot += amp
        amp *= 0.5
    return out / tot


def save_rgb(name, arr):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8)).save(OUT / f"{name}.png")


def tex_asphalt():
    s = 512
    n = tile_noise(s, 8, 5, 1)
    grain = np.random.default_rng(2).random((s, s))
    base = np.array([104, 101, 108]) + (n[..., None] - 0.5) * 26 + (grain[..., None] - 0.5) * 16
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    from PIL import ImageDraw
    d = ImageDraw.Draw(img)
    rng = random.Random(3)
    for _ in range(5):  # fissures
        x, y = rng.random() * s, rng.random() * s
        for _ in range(rng.randint(6, 14)):
            nx, ny = x + rng.uniform(-30, 30), y + rng.uniform(-30, 30)
            for ox in (-s, 0, s):
                for oy in (-s, 0, s):
                    d.line((x + ox, y + oy, nx + ox, ny + oy), fill=(78, 75, 80), width=2)
            x, y = nx, ny
    for _ in range(3):  # taches d'huile
        x, y, r = rng.random() * s, rng.random() * s, rng.uniform(15, 30)
        d.ellipse((x - r, y - r * 0.7, x + r, y + r * 0.7), fill=(92, 89, 96))
    for _ in range(40):  # herbes dans les fissures
        x, y = rng.random() * s, rng.random() * s
        for k in range(5):
            d.line((x, y, x + rng.uniform(-6, 6), y - rng.uniform(4, 10)), fill=rng.choice([(110, 170, 80), (130, 190, 90), (90, 150, 70)]), width=2)
    img.filter(ImageFilter.GaussianBlur(0.6)).save(OUT / "asphalt.png")


def tex_pavers():
    s = 256
    img = Image.new("RGB", (s, s), (120, 112, 100))
    from PIL import ImageDraw
    d = ImageDraw.Draw(img)
    rng = random.Random(5)
    t = 32
    for j in range(s // t):
        off = (t // 2) if j % 2 else 0
        for i in range(-1, s // t + 1):
            x0, y0 = i * t + off, j * t
            c = 150 + rng.randint(-18, 18)
            col = (c, c - 8 + rng.randint(-4, 4), c - 20)
            d.rectangle((x0 + 2, y0 + 2, x0 + t - 2, y0 + t - 2), fill=col)
            if rng.random() < 0.25:  # mousse dans les joints
                d.rectangle((x0, y0 + t - 3, x0 + t, y0 + t), fill=(90, 140, 80))
    img.save(OUT / "pavers.png")


def tex_grass():
    s = 512
    n = tile_noise(s, 6, 5, 7)
    g = np.random.default_rng(8).random((s, s))
    base = np.stack([60 + n * 40 + g * 25, 130 + n * 60 + g * 30, 60 + n * 25 + g * 15], -1)
    img = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))
    from PIL import ImageDraw
    d = ImageDraw.Draw(img)
    rng = random.Random(9)
    flowers = [(255, 214, 102), (255, 140, 170), (190, 150, 255), (255, 255, 240), (255, 160, 90)]
    for _ in range(900):  # brins
        x, y = rng.random() * s, rng.random() * s
        c = (rng.randint(70, 110), rng.randint(150, 200), rng.randint(70, 100))
        d.line((x, y, x + rng.uniform(-3, 3), y - rng.uniform(4, 9)), fill=c, width=1)
    for _ in range(140):  # fleurs
        x, y = rng.random() * (s - 8) + 4, rng.random() * (s - 8) + 4
        c = rng.choice(flowers)
        for a in range(5):
            ang = a * 2 * math.pi / 5
            d.ellipse((x + math.cos(ang) * 2.5 - 2, y + math.sin(ang) * 2.5 - 2, x + math.cos(ang) * 2.5 + 2, y + math.sin(ang) * 2.5 + 2), fill=c)
        d.ellipse((x - 1.2, y - 1.2, x + 1.2, y + 1.2), fill=(255, 230, 120))
    img.save(OUT / "grass.png")


def tex_roof_tiles(name, c1, c2):
    s = 256
    img = Image.new("RGB", (s, s), c2)
    from PIL import ImageDraw
    d = ImageDraw.Draw(img)
    rng = random.Random(hash(name) % 1000)
    rh = 16
    for j in range(s // rh + 1):
        off = 10 if j % 2 else 0
        for i in range(-1, s // 20 + 1):
            x0, y0 = i * 20 + off, j * rh
            k = rng.uniform(-0.12, 0.12)
            col = tuple(int(c * (1 + k)) for c in c1)
            d.rounded_rectangle((x0 + 1, y0, x0 + 19, y0 + rh + 4), 6, fill=col)
            d.line((x0 + 3, y0 + rh, x0 + 17, y0 + rh), fill=tuple(int(c * 0.7) for c in c1), width=2)
            if rng.random() < 0.04:
                d.rounded_rectangle((x0 + 1, y0, x0 + 19, y0 + rh + 4), 6, fill=(96, 150, 84))
    img.save(OUT / f"{name}.png")


def tex_metal(name, c):
    s = 256
    x = np.arange(s)
    wave = (np.sin(x / s * 2 * math.pi * 16) * 0.5 + 0.5)[None, :].repeat(s, 0)
    n = tile_noise(s, 4, 4, 11)
    rust = (tile_noise(s, 6, 4, 12) > 0.62).astype(float)
    base = np.array(c)[None, None, :] * (0.75 + wave[..., None] * 0.35) * (0.9 + n[..., None] * 0.2)
    rustc = np.array([150, 78, 40])[None, None, :] * (0.8 + n[..., None] * 0.4)
    arr = base * (1 - rust[..., None] * 0.8) + rustc * rust[..., None] * 0.8
    save_rgb(name, arr)


def tex_gravel(name, c):
    s = 256
    g = np.random.default_rng(13).random((s, s))
    n = tile_noise(s, 8, 3, 14)
    arr = np.array(c)[None, None, :] * (0.8 + g[..., None] * 0.3 + n[..., None] * 0.15)
    save_rgb(name, arr)


def tex_water():
    s = 256
    n = tile_noise(s, 5, 4, 21)
    n2 = tile_noise(s, 10, 3, 22)
    caust = np.abs(np.sin(n * 18.0)) ** 6 + np.abs(np.sin(n2 * 14.0)) ** 8 * 0.6
    arr = np.stack([40 + n * 20 + caust * 90, 120 + n * 40 + caust * 110, 130 + n * 40 + caust * 100], -1)
    save_rgb("water", arr)


def tex_ash():
    s = 512
    n = tile_noise(s, 4, 5, 31)
    g = np.random.default_rng(32).random((s, s))
    arr = np.stack([170 + n * 40 + g * 12, 164 + n * 38 + g * 12, 156 + n * 36 + g * 12], -1)
    save_rgb("ash", arr)


def tex_dirt():
    s = 512
    n = tile_noise(s, 6, 5, 41)
    g = np.random.default_rng(42).random((s, s))
    arr = np.stack([118 + n * 40 + g * 18, 96 + n * 32 + g * 14, 70 + n * 24 + g * 10], -1)
    save_rgb("dirt", arr)


# ------------------------------------------------------------------ objets (SVG)

DEFS = """<defs>
<radialGradient id="shine" cx="35%" cy="30%" r="70%"><stop offset="0" stop-color="#fff" stop-opacity=".55"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient>
<linearGradient id="glass" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#bfe6f0"/><stop offset=".5" stop-color="#4f7d8c"/><stop offset="1" stop-color="#22343d"/></linearGradient>
<filter id="soft"><feGaussianBlur stdDeviation="1.2"/></filter>
</defs>"""


def shade(hexc, k):
    c = [int(hexc[i:i + 2], 16) for i in (1, 3, 5)]
    c = [max(0, min(255, int(v * k))) for v in c]
    return "#%02x%02x%02x" % tuple(c)


def car(name, kind, col, rust=0.0, seed=0):
    rng = random.Random(seed)
    dims = {"berline": (120, 58), "buggy": (100, 60), "pickup": (132, 62), "van": (136, 66), "pompiers": (190, 74), "moto": (70, 26)}
    w, h = dims[kind]
    W, H = w + 16, h + 16
    x0, y0 = 8, 8
    s = DEFS
    s += f'<rect x="{x0 + 4}" y="{y0 + 6}" width="{w}" height="{h}" rx="16" fill="#000" opacity=".35" filter="url(#soft)"/>'
    if kind == "moto":
        s += f'<rect x="{x0 + 6}" y="{y0 + 9}" width="{w - 12}" height="8" rx="4" fill="#222"/>'
        s += f'<ellipse cx="{x0 + 10}" cy="{y0 + 13}" rx="9" ry="6" fill="#1a1a1a"/><ellipse cx="{x0 + w - 10}" cy="{y0 + 13}" rx="9" ry="6" fill="#1a1a1a"/>'
        s += f'<rect x="{x0 + 18}" y="{y0 + 5}" width="{w - 36}" height="16" rx="8" fill="{col}"/><rect x="{x0 + 18}" y="{y0 + 5}" width="{w - 36}" height="16" rx="8" fill="url(#shine)"/>'
        s += f'<rect x="{x0 + w - 20}" y="{y0}" width="4" height="{h}" rx="2" fill="#555"/>'
        png(name, s, W, H)
        return
    # Roues
    for wx in (x0 + 18, x0 + w - 34):
        for wy in (y0 - 3, y0 + h - 7):
            s += f'<rect x="{wx}" y="{wy}" width="18" height="10" rx="3" fill="#161616"/>'
    # Carrosserie
    s += f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="14" fill="{shade(col, .8)}"/>'
    s += f'<rect x="{x0 + 3}" y="{y0 + 3}" width="{w - 6}" height="{h - 6}" rx="12" fill="{col}"/>'
    if kind == "pompiers":
        s += f'<rect x="{x0 + 50}" y="{y0 + 8}" width="{w - 64}" height="{h - 16}" rx="6" fill="{shade(col, .85)}"/>'
        for k in range(6):
            s += f'<rect x="{x0 + 56 + k * 18}" y="{y0 + h / 2 - 6}" width="12" height="12" fill="#c9c3b5"/>'
        s += f'<rect x="{x0 + 54}" y="{y0 + h / 2 - 2}" width="{w - 72}" height="4" fill="#9a9488"/>'
        s += f'<rect x="{x0 + 10}" y="{y0 + 8}" width="34" height="{h - 16}" rx="5" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + 44}" y="{y0 + 10}" width="6" height="{h - 20}" fill="#4fd1ff"/>'
    elif kind == "pickup":
        s += f'<rect x="{x0 + w * .52}" y="{y0 + 7}" width="{w * .42}" height="{h - 14}" rx="4" fill="{shade(col, .65)}"/>'
        s += f'<rect x="{x0 + w * .56}" y="{y0 + 14}" width="18" height="14" fill="#8a5a33"/><rect x="{x0 + w * .72}" y="{y0 + 24}" width="20" height="16" fill="#6b4a2b"/>'
        s += f'<rect x="{x0 + w * .2}" y="{y0 + 7}" width="{w * .3}" height="{h - 14}" rx="8" fill="url(#glass)"/>'
    elif kind == "van":
        s += f'<rect x="{x0 + 12}" y="{y0 + 7}" width="22" height="{h - 14}" rx="6" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + 40}" y="{y0 + 6}" width="{w - 50}" height="{h - 12}" rx="6" fill="{shade(col, 1.08)}"/>'
        s += f'<rect x="{x0 + 60}" y="{y0 + 16}" width="40" height="{h - 32}" rx="4" fill="#3b3f44"/><circle cx="{x0 + 70}" cy="{y0 + h / 2}" r="5" fill="#6c757c"/>'
    elif kind == "buggy":
        s += f'<rect x="{x0 + 26}" y="{y0 + 10}" width="{w - 52}" height="{h - 20}" rx="6" fill="#2a2a2a"/>'
        s += f'<path d="M{x0 + 30} {y0 + 10} L{x0 + w - 30} {y0 + 10} M{x0 + 30} {y0 + h - 10} L{x0 + w - 30} {y0 + h - 10}" stroke="#d8d2c4" stroke-width="4"/>'
        s += f'<circle cx="{x0 + 50}" cy="{y0 + h / 2}" r="9" fill="#5a3a2a"/><circle cx="{x0 + 70}" cy="{y0 + h / 2}" r="8" fill="#3d2a22"/>'
    else:
        s += f'<rect x="{x0 + 26}" y="{y0 + 7}" width="{w * .22}" height="{h - 14}" rx="9" fill="url(#glass)"/>'
        s += f'<rect x="{x0 + 26 + w * .22}" y="{y0 + 8}" width="{w * .3}" height="{h - 16}" rx="6" fill="{shade(col, 1.06)}"/>'
        s += f'<rect x="{x0 + 26 + w * .52}" y="{y0 + 9}" width="{w * .14}" height="{h - 18}" rx="7" fill="url(#glass)"/>'
    # Phares et feux
    s += f'<rect x="{x0 + w - 7}" y="{y0 + 6}" width="5" height="11" rx="2" fill="#fff3c4"/><rect x="{x0 + w - 7}" y="{y0 + h - 17}" width="5" height="11" rx="2" fill="#fff3c4"/>'
    s += f'<rect x="{x0 + 2}" y="{y0 + 6}" width="4" height="10" rx="2" fill="#d6453a"/><rect x="{x0 + 2}" y="{y0 + h - 16}" width="4" height="10" rx="2" fill="#d6453a"/>'
    # Rouille et cendre, la vie après la fin du monde
    for _ in range(int(rust * 8)):
        rx, ry, rr = x0 + rng.uniform(8, w - 8), y0 + rng.uniform(6, h - 6), rng.uniform(3, 8)
        s += f'<circle cx="{rx:.1f}" cy="{ry:.1f}" r="{rr:.1f}" fill="#8a4b2a" opacity=".7"/>'
    if rng.random() < .5:  # lierre qui a poussé sur la voiture
        vx = x0 + rng.uniform(10, w - 30)
        for k in range(6):
            s += f'<circle cx="{vx + k * 4:.1f}" cy="{y0 + 4 + (k % 2) * 3}" r="4" fill="#5fae5a"/>'
    s += f'<rect x="{x0 + 3}" y="{y0 + 3}" width="{w - 6}" height="{h - 6}" rx="12" fill="url(#shine)"/>'
    png(name, s, W, H)


def tree(name, r, greens, blossom=None, seed=0):
    rng = random.Random(seed)
    S = int(r * 2 + 40)
    c = S / 2
    s = DEFS + f'<ellipse cx="{c + 10}" cy="{c + 14}" rx="{r}" ry="{r * .8}" fill="#000" opacity=".3" filter="url(#soft)"/>'
    for layer, k in enumerate((1.0, 0.78, 0.55)):
        g = greens[min(layer, len(greens) - 1)]
        for i in range(9):
            a = i * 2 * math.pi / 9 + rng.uniform(-.3, .3)
            d = r * k * rng.uniform(.35, .6)
            rr = r * k * rng.uniform(.38, .5)
            s += f'<circle cx="{c + math.cos(a) * d - layer * 3:.1f}" cy="{c + math.sin(a) * d - layer * 4:.1f}" r="{rr:.1f}" fill="{g}"/>'
    if blossom:
        for i in range(int(r * 1.2)):
            a, d = rng.uniform(0, 2 * math.pi), rng.uniform(0, r * .85)
            s += f'<circle cx="{c + math.cos(a) * d:.1f}" cy="{c + math.sin(a) * d:.1f}" r="{rng.uniform(1.5, 3.5):.1f}" fill="{blossom}"/>'
    s += f'<circle cx="{c - r * .3}" cy="{c - r * .35}" r="{r * .45}" fill="#fff" opacity=".12"/>'
    png(name, s, S, S)


def bush(name, col, flower, seed):
    rng = random.Random(seed)
    s = DEFS + '<ellipse cx="34" cy="38" rx="24" ry="14" fill="#000" opacity=".25" filter="url(#soft)"/>'
    for i in range(7):
        s += f'<circle cx="{30 + rng.uniform(-14, 14):.1f}" cy="{30 + rng.uniform(-9, 9):.1f}" r="{rng.uniform(8, 13):.1f}" fill="{shade(col, rng.uniform(.85, 1.15))}"/>'
    if flower:
        for i in range(14):
            s += f'<circle cx="{30 + rng.uniform(-18, 18):.1f}" cy="{30 + rng.uniform(-12, 12):.1f}" r="2.6" fill="{flower}"/>'
    png(name, s, 64, 60)


def person(name, coat, hood, skin="#e0b48c", pack=None):
    s = DEFS + '<ellipse cx="34" cy="38" rx="15" ry="10" fill="#000" opacity=".3" filter="url(#soft)"/>'
    s += f'<ellipse cx="30" cy="30" rx="16" ry="12" fill="{shade(coat, .8)}"/>'
    s += f'<ellipse cx="30" cy="30" rx="14" ry="10.5" fill="{coat}"/>'
    if pack:
        s += f'<rect x="14" y="22" width="11" height="16" rx="3" fill="{pack}"/><rect x="15" y="24" width="9" height="3" fill="{shade(pack, .7)}"/>'
    s += f'<circle cx="33" cy="30" r="8.5" fill="{hood}"/><circle cx="35" cy="30" r="5" fill="{skin}"/>'
    s += '<ellipse cx="30" cy="30" rx="14" ry="10.5" fill="url(#shine)"/>'
    png(name, s, 64, 60)


def calcine(name, big=1.0):
    r = 16 * big
    S = int(r * 2 + 30)
    c = S / 2
    s = DEFS + f'<ellipse cx="{c + 4}" cy="{c + 6}" rx="{r}" ry="{r * .7}" fill="#000" opacity=".35" filter="url(#soft)"/>'
    s += f'<path d="M{c - r} {c} Q{c - r} {c - r} {c} {c - r} Q{c + r} {c - r} {c + r} {c} Q{c + r} {c + r} {c} {c + r} Q{c - r} {c + r} {c - r} {c}Z" fill="#1c1716"/>'
    s += f'<path d="M{c - r * .5} {c - r * .3} L{c} {c + r * .1} L{c - r * .2} {c + r * .7} M{c} {c + r * .1} L{c + r * .55} {c + r * .3}" stroke="#ff7a3c" stroke-width="{2 * big}" fill="none"/>'
    s += f'<circle cx="{c + r * .45}" cy="{c - r * .25}" r="{2.4 * big}" fill="#ffd27a"/><circle cx="{c + r * .45}" cy="{c + r * .25}" r="{2.4 * big}" fill="#ffd27a"/>'
    png(name, s, S, S)


def fox():
    s = DEFS + '<ellipse cx="34" cy="30" rx="22" ry="9" fill="#000" opacity=".3" filter="url(#soft)"/>'
    s += '<path d="M8 24 Q-2 14 6 10 Q14 14 18 22Z" fill="#ff9a3c"/><path d="M4 12 Q2 10 6 9 Q8 11 6 13Z" fill="#fff4e0"/>'
    s += '<ellipse cx="30" cy="24" rx="15" ry="8" fill="#ff8a2c"/><ellipse cx="30" cy="26" rx="11" ry="5" fill="#ffd9a8" opacity=".6"/>'
    s += '<circle cx="46" cy="24" r="7.5" fill="#ff8a2c"/><path d="M42 18 L44 10 L48 17Z M47 17 L52 11 L52 19Z" fill="#ff7a1c"/><path d="M52 22 L60 24 L52 27Z" fill="#fff0dc"/>'
    s += '<circle cx="49" cy="22" r="1.4" fill="#222"/><ellipse cx="30" cy="24" rx="15" ry="8" fill="url(#shine)"/>'
    png("fox", s, 64, 46)


def props():
    s = DEFS + '<ellipse cx="22" cy="26" rx="14" ry="8" fill="#000" opacity=".3" filter="url(#soft)"/><circle cx="20" cy="20" r="14" fill="#2f6f8f"/><circle cx="20" cy="20" r="11" fill="#3e8db3"/><circle cx="20" cy="20" r="11" fill="url(#shine)"/><rect x="9" y="18" width="22" height="3" fill="#24566e"/>'
    png("barrel_blue", s, 44, 40)
    s = s.replace("#2f6f8f", "#b3502f").replace("#3e8db3", "#d9693b").replace("#24566e", "#8a3a22")
    png("barrel_red", s, 44, 40)
    s = DEFS + '<rect x="6" y="8" width="34" height="30" rx="2" fill="#000" opacity=".3" filter="url(#soft)"/><rect x="2" y="2" width="34" height="32" rx="2" fill="#a8763f"/><path d="M2 2 L36 34 M36 2 L2 34" stroke="#7a522a" stroke-width="3"/><rect x="2" y="2" width="34" height="32" rx="2" fill="none" stroke="#7a522a" stroke-width="3"/>'
    png("crate", s, 44, 42)
    s = DEFS + '<ellipse cx="44" cy="46" rx="40" ry="14" fill="#000" opacity=".25" filter="url(#soft)"/>'
    s += '<circle cx="40" cy="40" r="36" fill="#7d8a8f"/><circle cx="40" cy="40" r="30" fill="#4fa6c4"/><circle cx="40" cy="40" r="30" fill="url(#shine)"/><circle cx="40" cy="40" r="8" fill="#9aa5a8"/>'
    for i in range(12):
        a = i * math.pi / 6
        s += f'<circle cx="{40 + math.cos(a) * 20:.1f}" cy="{40 + math.sin(a) * 20:.1f}" r="3" fill="#7ee0c8"/>'
    png("fountain", s, 86, 86)
    s = DEFS + '<ellipse cx="26" cy="30" rx="20" ry="10" fill="#000" opacity=".3" filter="url(#soft)"/>'
    for i in range(8):
        a = i * math.pi / 4
        s += f'<circle cx="{24 + math.cos(a) * 16:.1f}" cy="{24 + math.sin(a) * 16:.1f}" r="5" fill="#77706a"/>'
    s += '<path d="M14 30 Q24 -2 34 30Z" fill="#e8452c"/><path d="M18 30 Q24 6 30 30Z" fill="#ff9a3c"/><path d="M21 30 Q24 14 27 30Z" fill="#ffd27a"/>'
    png("campfire", s, 50, 48)
    s = DEFS + '<path d="M8 50 L40 6 L72 50Z" fill="#000" opacity=".25" filter="url(#soft)"/><path d="M4 44 L36 4 L68 44Z" fill="#d8a24a"/><path d="M36 4 L68 44 L36 44Z" fill="#b8822e"/><path d="M30 44 L36 26 L42 44Z" fill="#4a3320"/>'
    png("tent_yellow", s, 76, 56)
    png("tent_teal", s.replace("#d8a24a", "#4fb3a5").replace("#b8822e", "#348a7e"), 76, 56)
    s = DEFS + '<rect x="6" y="6" width="120" height="44" rx="3" fill="#000" opacity=".3" filter="url(#soft)"/><rect x="0" y="0" width="120" height="44" rx="3" fill="#3f7fa8"/>'
    for k in range(10):
        s += f'<rect x="{4 + k * 12}" y="3" width="6" height="38" fill="#356d91"/>'
    s += '<rect x="0" y="0" width="120" height="44" rx="3" fill="url(#shine)"/>'
    png("container_blue", s, 130, 54)
    png("container_orange", s.replace("#3f7fa8", "#d9733b").replace("#356d91", "#b85e2e"), 130, 54)
    png("container_green", s.replace("#3f7fa8", "#5b9a5b").replace("#356d91", "#4a804a"), 130, 54)
    s = DEFS + '<circle cx="10" cy="10" r="7" fill="#3a3f44"/><circle cx="10" cy="10" r="4" fill="#ffe7a8"/>'
    png("lamp", s, 20, 20)
    s = DEFS + '<ellipse cx="30" cy="22" rx="26" ry="10" fill="#000" opacity=".25" filter="url(#soft)"/><rect x="4" y="10" width="52" height="10" rx="2" fill="#8a5a33"/><rect x="4" y="4" width="52" height="5" rx="2" fill="#6b4a2b"/>'
    png("bench", s, 62, 32)
    # Relais radio : là où l'on reçoit les missions
    s = DEFS + '<ellipse cx="40" cy="44" rx="30" ry="10" fill="#000" opacity=".3" filter="url(#soft)"/><rect x="26" y="26" width="28" height="20" rx="3" fill="#4c5458"/><rect x="30" y="30" width="20" height="8" fill="#9fe3ff"/>'
    s += '<path d="M40 26 L40 2" stroke="#9aa5a8" stroke-width="3"/><circle cx="40" cy="4" r="4" fill="#ff5a4a"/>'
    png("radio_relay", s, 80, 56)
    # Flaques d'eau
    for i in range(3):
        rng = random.Random(100 + i)
        pts = " ".join(f"{40 + math.cos(a) * rng.uniform(22, 36):.1f},{30 + math.sin(a) * rng.uniform(14, 24):.1f}" for a in [k * math.pi / 8 for k in range(16)])
        png(f"puddle{i}", DEFS + f'<polygon points="{pts}" fill="#5aa8b8" opacity=".75"/><polygon points="{pts}" fill="url(#shine)"/>', 80, 60)


if __name__ == "__main__":
    tex_asphalt(); tex_pavers(); tex_grass(); tex_water(); tex_ash(); tex_dirt()
    tex_roof_tiles("roof_terracotta", (196, 104, 70), (120, 60, 40))
    tex_roof_tiles("roof_slate", (92, 104, 120), (50, 58, 68))
    tex_roof_tiles("roof_moss", (120, 150, 90), (70, 90, 50))
    tex_metal("roof_metal_teal", (80, 150, 150))
    tex_metal("roof_metal_grey", (140, 140, 135))
    tex_gravel("roof_gravel", (150, 146, 136))
    tex_gravel("roof_gravel_warm", (176, 150, 120))
    paints = ["#3fa7a0", "#e8b04a", "#e07a5f", "#f2e8cf", "#6a8ec8", "#9bc46b", "#c45a7a", "#7a5cc4"]
    n = 0
    for kind in ["berline", "buggy", "pickup", "van"]:
        for i, p in enumerate(paints[:5]):
            car(f"car_{kind}_{i}", kind, p, rust=random.Random(n).random(), seed=n)
            n += 1
    car("car_pompiers_0", "pompiers", "#c9442f", rust=.4, seed=99)
    car("car_moto_0", "moto", "#e8b04a", seed=98)
    car("car_moto_1", "moto", "#3fa7a0", seed=97)
    trees = [(["#2f7d4f", "#3f9a5c", "#5fbf6e"], None), (["#3a8a3a", "#56a84a", "#7cc45a"], None), (["#2f6f5f", "#3f8f7a", "#5fb59a"], None),
             (["#7a9a3a", "#9ab84a", "#bcd65a"], None), (["#c4708a", "#e08aa0", "#f4b4c4"], "#ffe0ea"), (["#3f8a4a", "#57a85a", "#7ac46e"], "#ffd27a")]
    for i, (g, b) in enumerate(trees):
        for v in range(2):
            tree(f"tree_{i}_{v}", 46 + v * 18, g, b, seed=i * 10 + v)
    for i, (c, f) in enumerate([("#4f9a4a", "#ff8cb0"), ("#5aa84a", "#ffd166"), ("#3f8a5a", "#c49aff"), ("#6aac52", None), ("#4a8a3f", "#ffffff")]):
        bush(f"bush_{i}", c, f, i)
    person("player", "#3f6f8f", "#2f5a75", pack="#b8822e")
    for i, (c, h) in enumerate([("#c45a3a", "#a04a30"), ("#5a9a5a", "#4a8a4a"), ("#d8a24a", "#b8822e"), ("#7a5cc4", "#6a4cb4"), ("#e8e0d0", "#c8c0b0"), ("#3fa7a0", "#2f8780")]):
        person(f"survivor_{i}", c, h, skin=["#e0b48c", "#a8744c", "#f0c8a0", "#7a4a2c"][i % 4])
    person("milice", "#3a3f44", "#22262a", pack="#5a2a22")
    calcine("calcine", 1.0)
    calcine("calcine_big", 1.8)
    fox()
    props()
    print("assets ok:", len(list(OUT.glob("*.png"))))
