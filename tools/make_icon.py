"""Génère l'icône du jeu (flamme de braise sur fond de cendre)."""
import math, random, sys
from PIL import Image, ImageDraw, ImageFilter

def flame(d, cx, base, s, col):
    pts = []
    for j in range(9):
        x = -1 + j / 4
        h = (1 - abs(x)) ** 0.8 * (1.0 + 0.15 * math.sin(j * 2.3))
        pts.append((cx + x * 0.55 * s, base - h * s * 1.25))
    pts.append((cx, base + 0.12 * s))
    d.polygon(pts, fill=col)

def make(size, bg=True, scale=1.0):
    img = Image.new("RGBA", (size, size), (18, 15, 14, 255) if bg else (0, 0, 0, 0))
    glow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    g = ImageDraw.Draw(glow)
    c = size / 2
    r = size * 0.36 * scale
    g.ellipse((c - r, c - r * 0.8, c + r, c + r * 1.2), fill=(255, 154, 60, 150))
    glow = glow.filter(ImageFilter.GaussianBlur(size * 0.08))
    img = Image.alpha_composite(img, glow)
    d = ImageDraw.Draw(img)
    s = size * 0.42 * scale
    base = size * 0.68
    # pierres du foyer
    for i in range(7):
        a = math.pi + i * math.pi / 6
        x, y = c + math.cos(a) * s * 0.75, base + 0.08 * s - math.sin(a) * s * 0.12 * -1
        rr = s * 0.13
        d.ellipse((x - rr, y - rr * 0.8, x + rr, y + rr * 0.8), fill=(74, 68, 64, 255))
    flame(d, c, base, s, (232, 69, 44, 255))
    flame(d, c, base, s * 0.72, (255, 154, 60, 255))
    flame(d, c, base, s * 0.42, (255, 210, 122, 255))
    random.seed(4)
    for _ in range(int(size / 9)):
        x, y = random.random() * size, random.random() * size * 0.6
        rr = random.uniform(0.004, 0.012) * size
        d.ellipse((x - rr, y - rr, x + rr, y + rr), fill=(217, 210, 197, random.randint(70, 180)))
    return img

out = sys.argv[1]
make(512).save(f"{out}/icon.png")
make(432, bg=False, scale=0.72).save(f"{out}/icon_foreground.png")
Image.new("RGBA", (432, 432), (18, 15, 14, 255)).save(f"{out}/icon_background.png")
