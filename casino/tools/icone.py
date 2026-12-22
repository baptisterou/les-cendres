"""Assemble l'icône à partir du rendu de tools/icone.gd."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
S = 864
y, x = np.mgrid[0:S, 0:S] / S
d = np.clip(np.hypot(x - .5, y - .46) / .62, 0, 1)[..., None]
f = np.array([150, 52, 128]) * (1 - d) + np.array([28, 16, 58]) * d
f = Image.fromarray(f.astype(np.uint8)).convert("RGBA")
r = Image.new("RGBA", (S, S)); g = ImageDraw.Draw(r)
for i in range(24):
    a = i * 15
    if i % 2 == 0: g.pieslice([-300, -340, S + 300, S + 260], a, a + 15, fill=(255, 200, 110, 34))
f = Image.alpha_composite(f, r)
halo = Image.new("RGBA", (S, S)); ImageDraw.Draw(halo).ellipse([190, 150, S - 190, S - 190], fill=(255, 190, 110, 120))
f = Image.alpha_composite(f, halo.filter(ImageFilter.GaussianBlur(80)))
a = Image.open("/tmp/icone_avant.png")
b = a.getbbox(); a = a.crop(b); k = 545 / max(a.size); a = a.resize((int(a.width * k), int(a.height * k)), Image.LANCZOS)
av = Image.new("RGBA", (S, S)); av.alpha_composite(a, ((S - a.width) // 2, (S - a.height) // 2))
om = Image.new("RGBA", (S, S), (20, 6, 34, 0)); om.putalpha(av.getchannel("A").filter(ImageFilter.GaussianBlur(16)).point(lambda v: int(v * .6)))
av = Image.alpha_composite(om, av)
f.resize((432, 432), Image.LANCZOS).convert("RGB").save("assets/icon_background.png")
av.resize((432, 432), Image.LANCZOS).save("assets/icon_foreground.png")
t = Image.alpha_composite(f, av).crop((130, 130, S - 130, S - 130)).resize((384, 384), Image.LANCZOS)
m = Image.new("L", (768, 768)); ImageDraw.Draw(m).rounded_rectangle([0, 0, 767, 767], 170, fill=255)
t.putalpha(m.resize((384, 384), Image.LANCZOS)); t.resize((192, 192), Image.LANCZOS).save("assets/icon.png"); t.save("/tmp/ic.png")
