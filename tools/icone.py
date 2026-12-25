"""Compose les icônes à partir de /tmp/bernard.png (voir tools/icone.gd)."""
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
N = 864
y = np.linspace(0, 1, N)[:, None, None]
a, b, c = [np.array(x, float) for x in [(38, 62, 128), (232, 122, 118), (255, 206, 138)]]
g = np.where(y < .55, a + (b - a) * (y / .55), b + (c - b) * ((y - .55) / .45))
fond = Image.fromarray(np.broadcast_to(g, (N, N, 3)).astype("uint8")).convert("RGBA")
l = Image.new("L", (N * 2, N * 2)); d = ImageDraw.Draw(l)
d.ellipse([370, 330, 1370, 1330], fill=255); d.ellipse([560, 200, 1520, 1160], fill=0)
l = l.resize((N, N), Image.LANCZOS)
fond.paste(Image.new("RGBA", (N, N), (255, 244, 214, 90)), (0, 0), l.filter(ImageFilter.GaussianBlur(30)))
fond.paste((255, 246, 220, 255), (0, 0), l)
fond.resize((432, 432), Image.LANCZOS).convert("RGB").save("assets/icon_background.png")
p = Image.open("/tmp/bernard.png").convert("RGBA"); p = p.crop(p.getbbox())
def pose(t):
    k = t / max(p.size); q = p.resize((int(p.width * k), int(p.height * k)), Image.LANCZOS)
    o = Image.new("RGBA", (N, N)); o.alpha_composite(q, ((N - q.width) // 2, (N - q.height) // 2 + 20)); return o
pose(520).resize((432, 432), Image.LANCZOS).save("assets/icon_foreground.png")
i = fond.crop((130, 130, 734, 734)).resize((N, N), Image.LANCZOS); i.alpha_composite(pose(720))
m = Image.new("L", (N, N)); ImageDraw.Draw(m).rounded_rectangle([0, 0, N, N], 190, fill=255); i.putalpha(m)
i.resize((192, 192), Image.LANCZOS).save("assets/icon.png")
