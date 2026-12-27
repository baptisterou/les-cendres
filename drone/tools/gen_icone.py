"""Icône de l'application à partir du rendu du drone (tools/rendu_icone.gd)."""
import sys
import numpy as np
from PIL import Image, ImageChops, ImageFilter
N = 1024
y, x = np.mgrid[0:N, 0:N] / N
d = np.hypot(x - .5, y - .40)
fond = np.array([10, 13, 20]) + np.clip(1 - d * 1.55, 0, 1)[..., None] ** 1.5 * np.array([255, 120, 52])
# rais de lumière et fenêtre d'usine
a = np.arctan2(y - .40, x - .5)
fond *= (1 + .22 * np.cos(a * 14) * np.clip(1.2 - d * 1.6, 0, 1))[..., None]
fond = Image.fromarray(np.clip(fond, 0, 255).astype(np.uint8)).convert("RGBA")
m = np.zeros((N, N), np.uint8)
for k in (.27, .5, .73):
    m[(abs(x - k) < .010) & (y < .82)] = 235
for k in (.16, .40, .64):
    m[(abs(y - k) < .010)] = 235
m[y > .82] = 255
barres = Image.new("RGBA", (N, N), (8, 10, 15, 255))
fond.paste(barres, (0, 0), Image.fromarray(m).filter(ImageFilter.GaussianBlur(1.5)))
dr = Image.open(sys.argv[1]).convert("RGBA")
dr = dr.crop(dr.getbbox())
def pose(cadre, l):
    im = dr.resize((l, int(dr.height * l / dr.width)), Image.LANCZOS)
    c = Image.new("RGBA", (N, N))
    c.paste(im, ((N - im.width) // 2, (N - im.height) // 2 + 10))
    h = c.getchannel("A").filter(ImageFilter.GaussianBlur(22))
    o = Image.composite(Image.new("RGBA", (N, N), (70, 255, 205, 255)), Image.new("RGBA", (N, N), (70, 255, 205, 0)), h.point(lambda v: int(v * .55)))
    o.putalpha(h.point(lambda v: int(v * .50)))
    return Image.alpha_composite(o, c)
Image.alpha_composite(fond, pose(N, 860)).convert("RGB").resize((512, 512), Image.LANCZOS).save("assets/icon.png")
pose(N, 640).resize((432, 432), Image.LANCZOS).save("assets/icon_foreground.png")
fond.convert("RGB").resize((432, 432), Image.LANCZOS).save("assets/icon_background.png")
