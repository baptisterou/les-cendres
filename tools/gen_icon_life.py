"""Icône de Ma Vie en Ville : un scooter pizza vu de dessus sur une rue ensoleillée."""
from PIL import Image, ImageDraw, ImageFilter
import sys

def make(size, path, bg=True, fg=True, pad=0.0):
    S = size * 2
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if bg:
        # Ciel orangé vers rose + rue.
        for y in range(S):
            t = y / S
            c = (int(255 - 40 * t), int(176 - 90 * t), int(70 + 60 * t), 255)
            d.line([(0, y), (S, y)], fill=c)
        d.rectangle([0, S * 0.36, S, S * 0.64], fill=(58, 62, 78, 255))
        for x in range(0, S, S // 6):
            d.rectangle([x + S * 0.02, S * 0.495, x + S * 0.1, S * 0.505], fill=(255, 255, 255, 230))
        d.rectangle([0, S * 0.33, S, S * 0.36], fill=(214, 204, 186, 255))
        d.rectangle([0, S * 0.64, S, S * 0.67], fill=(214, 204, 186, 255))
        for i, col in enumerate([(232, 70, 58), (64, 150, 220), (250, 210, 80), (90, 190, 120)]):
            x0 = S * (0.04 + i * 0.25)
            d.rounded_rectangle([x0, S * 0.04, x0 + S * 0.2, S * 0.3], radius=S * 0.03, fill=col + (255,))
            d.rounded_rectangle([x0, S * 0.7, x0 + S * 0.2, S * 0.96], radius=S * 0.03, fill=tuple(max(0, c - 30) for c in col) + (255,))
    if fg:
        sc = Image.open("assets/life/scooter_pizza.png").convert("RGBA")
        w = int(S * (0.62 - pad))
        h = int(sc.height * w / sc.width)
        sc = sc.resize((w, h), Image.LANCZOS)
        sh = Image.new("RGBA", sc.size, (0, 0, 0, 0))
        sh.putalpha(sc.split()[3].point(lambda a: int(a * 0.45)))
        sh = sh.filter(ImageFilter.GaussianBlur(S * 0.012))
        im.alpha_composite(sh, ((S - w) // 2 + int(S * 0.015), (S - h) // 2 + int(S * 0.025)))
        im.alpha_composite(sc, ((S - w) // 2, (S - h) // 2))
    im.resize((size, size), Image.LANCZOS).save(path)

make(192, "assets/icon.png")
make(432, "assets/icon_background.png", fg=False)
make(432, "assets/icon_foreground.png", bg=False, pad=0.2)
