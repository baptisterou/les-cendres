"""Synthèse de tous les sons et musiques. python3 tools/gen_sons.py (numpy, ffmpeg)."""
import os, subprocess, wave
import numpy as np
R = 44100
rng = np.random.default_rng(7)
ICI = os.path.join(os.path.dirname(__file__), "..", "assets")

def t(d): return np.arange(int(R * d)) / R
def ecrire(nom, x, pic=0.85):
    x = np.asarray(x); x = x / (np.abs(x).max() + 1e-9) * pic
    if x.ndim == 1: x = x[:, None]
    with wave.open(nom, "wb") as w:
        w.setnchannels(x.shape[1]); w.setsampwidth(2); w.setframerate(R)
        w.writeframes((x * 32767).astype("<i2").tobytes())
def filtre(x, bas, haut):
    X = np.fft.rfft(x, axis=0); f = np.fft.rfftfreq(len(x), 1 / R)
    g = 1 / (1 + (bas / np.maximum(f, 1)) ** 4) / (1 + (f / haut) ** 4)
    return np.fft.irfft((X.T * g).T, len(x), axis=0)
def modes(d, fs, dec, amp):
    x = t(d); return sum(a * np.sin(2 * np.pi * f * x + i) * np.exp(-x * k) for i, (f, k, a) in enumerate(zip(fs, dec, amp)))
def bruit(d, bas, haut, dec): return filtre(rng.standard_normal(int(R * d)), bas, haut) * np.exp(-t(d) * dec)
def n(x): return x / (np.abs(x).max() + 1e-9)

S = os.path.join(ICI, "sfx"); os.makedirs(S, exist_ok=True); s = lambda f: os.path.join(S, f + ".wav")
ecrire(s("pierre"), n(bruit(.25, 500, 5000, 45)) + .6 * modes(.25, [310, 740, 1630], [40, 55, 70], [1, .6, .4]))
ecrire(s("bois"), .4 * n(bruit(.25, 200, 2500, 60)) + modes(.25, [196, 430, 812], [28, 40, 60], [1, .6, .3]))
ecrire(s("metal"), .2 * n(bruit(.8, 1500, 9000, 60)) + modes(.8, [523, 1318, 2093, 3322, 4710], [7, 9, 12, 16, 20], [.6, 1, .6, .4, .25]))
ecrire(s("glace"), .3 * n(bruit(.5, 3000, 12000, 50)) + modes(.5, [1760, 2637, 4186, 5920], [12, 15, 20, 28], [1, .7, .5, .3]))
ecrire(s("neige"), n(bruit(.22, 700, 4500, 24)) * (1 + .5 * np.sin(2 * np.pi * 55 * t(.22))))
x = t(.45); ecrire(s("gomme"), np.sin(2 * np.pi * (120 * x + 70 * (1 - np.exp(-x * 14)) / 14 * 6 + 6 * np.sin(2 * np.pi * 9 * x) / 9)) * np.exp(-x * 9))
ecrire(s("corps"), modes(.7, [262, 611, 987, 1480], [9, 12, 15, 20], [1, .7, .5, .25]) + .4 * n(bruit(.7, 80, 900, 40)))
x = t(2.6); ecrire(s("zone"), sum(np.where(x > d, np.sin(2 * np.pi * f * (x - d)) * np.exp(-(x - d).clip(0) * 2.2), 0) * a for d, f, a in [(0, 392, 1), (.12, 494, .8), (.24, 587, .8), (.4, 784, .9), (.4, 1568, .2)]))
x = t(.06); ecrire(s("clic"), np.sin(2 * np.pi * 900 * x) * np.exp(-x * 90), .5)
def boucle(x, f=.5):
    k = int(R * f); r = np.sqrt(np.linspace(0, 1, k)); y = x[:-k].copy(); y[:k] = x[:k] * r + x[-k:] * r[::-1]; return y
x = t(6.5); v = filtre(rng.standard_normal(len(x)), 150, 900) * (1 + .5 * np.sin(2 * np.pi * x / 3)); ecrire(s("vent"), boucle(v))
x = t(1.6); ecrire(s("racle"), boucle(filtre(rng.standard_normal(len(x)), 900, 5000) * (1 + .6 * filtre(rng.standard_normal(len(x)), 5, 40) * 20), .3))
x = t(8); ecrire(s("vague"), filtre(rng.standard_normal(len(x)), 90, 2200) * (np.sin(np.pi * np.clip(x / 8, 0, 1)) ** 1.5))

# ---------- musiques ----------
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def kalimba(m, d=2.2):
    x = t(d); f = hz(m)
    return (np.sin(2 * np.pi * f * x) * np.exp(-x * 3) + .25 * np.sin(2 * np.pi * 2.0 * f * x) * np.exp(-x * 6) + .18 * np.sin(2 * np.pi * 5.4 * f * x) * np.exp(-x * 22)) * (1 - np.exp(-x * 600))
def boite(m, d=3):
    x = t(d); f = hz(m)
    return (np.sin(2 * np.pi * f * x) + .4 * np.sin(2 * np.pi * 3 * f * x) * np.exp(-x * 4) + .15 * np.sin(2 * np.pi * 6.3 * f * x) * np.exp(-x * 12)) * np.exp(-x * 2) * (1 - np.exp(-x * 900))
def nappe(ms, d, br=900):
    x = t(d); y = np.zeros((len(x), 2)); env = np.minimum(x / 1.6, 1) * np.clip((d - x) / 1.8, 0, 1)
    for m in ms:
        for de in (-.06, .05, .0):
            f = hz(m + de); w = sum(np.sin(2 * np.pi * f * k * x + rng.uniform(0, 6)) / k ** 1.7 for k in range(1, 7)); p = rng.uniform(.25, .75)
            y[:, 0] += w * (1 - p); y[:, 1] += w * p
    return filtre(y, 60, br) * env[:, None]
def basse(m, d):
    x = t(d); f = hz(m); return (np.sin(2 * np.pi * f * x) + .3 * np.sin(4 * np.pi * f * x)) * np.minimum(x / .02, 1) * np.exp(-x * 1.4)
def echo(y, d, g, k=4):
    r = y.copy(); c = int(d * R)
    for i in range(1, k + 1): r += np.roll(y[:, ::-1] if i % 2 else y, c * i, axis=0) * g ** i
    return r
def reverb(y, d=2.4, m=.28):
    L = len(y); ir = rng.standard_normal((int(R * d), 2)) * np.exp(-t(d) * 2.8)[:, None]; ir = filtre(ir, 200, 5000); ir /= np.sqrt((ir ** 2).sum(0))
    w = np.fft.irfft(np.fft.rfft(y, L, axis=0) * np.fft.rfft(ir, L, axis=0), L, axis=0); return y + w * m   # circulaire : la boucle est parfaite
def composer(nom, tempo, accords, gamme, instr, dens, oct_, br, pulse):
    b = 60 / tempo; mes = 4 * b; D = mes * len(accords); L = int(D * R); y = np.zeros((L, 2))
    def poser(x, a, g=1, p=.5):
        i = np.arange(len(x)) + int(a * R)
        x2 = x if x.ndim == 2 else np.stack([x * (1 - p), x * p], 1) * 1.4
        np.add.at(y, i % L, x2 * g)
    motif = [rng.choice([0, 0, 1, 1, 2]) for _ in range(8)]; pos = 4
    for i, ac in enumerate(accords):
        poser(nappe(ac[1:], mes + 1.8, br), i * mes, .05)
        poser(basse(ac[0], mes), i * mes, .30)
        if pulse:
            poser(basse(ac[0] + 7, 2 * b), i * mes + 2.5 * b, .16)
        for k in range(8):
            if rng.random() < dens * (1.25 if k % 2 == 0 else .7):
                cand = [m for m in gamme if abs(gamme.index(m) - pos) <= 2 and (k % 4 or any((m - q) % 12 == 0 for q in ac))] or [gamme[pos]]
                m = int(rng.choice(cand)); pos = gamme.index(m)
                poser(instr(m + oct_), i * mes + k * b / 2 + rng.uniform(0, .012), rng.uniform(.13, .22), rng.uniform(.3, .7))
        if pulse:
            for k in (0, 3, 6):
                poser(kalimba(ac[1 + k % 3], 1.2), i * mes + k * b / 2, .09, .35)
    y = reverb(echo(y, b * .75, .33)); ecrire("/tmp/m.wav", y, .8)
    os.makedirs(os.path.join(ICI, "music"), exist_ok=True)
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", "/tmp/m.wav", "-c:a", "libvorbis", "-q:a", "4", os.path.join(ICI, "music", nom + ".ogg")], check=True)
penta = [60, 62, 64, 67, 69, 72, 74, 76, 79]
C, Am, F, Gs, Em, Dm = [36, 60, 64, 67], [45, 57, 60, 64], [41, 57, 60, 65], [43, 55, 60, 62], [40, 55, 59, 64], [38, 57, 62, 65]
composer("plage", 92, [C, Am, F, Gs, C, Em, F, Gs, Am, F, C, Gs, F, Em, Dm, Gs], penta, kalimba, .55, 0, 900, True)
mi = [57, 60, 62, 64, 67, 69, 72, 74, 76]
composer("hauteurs", 76, [Am, F, C, Em, Am, Dm, F, Em, F, C, Dm, Am], mi, boite, .42, 12, 700, False)
ly = [60, 62, 64, 66, 67, 71, 74, 76, 78]
composer("ciel", 60, [[36, 60, 64, 71], [38, 62, 66, 69], [40, 59, 64, 67], [36, 60, 67, 74], [43, 59, 62, 66], [38, 57, 62, 66], [36, 60, 64, 71], [38, 62, 66, 69]], ly, boite, .34, 12, 1100, False)
# un air par monde
def cloche(m, d=3.2):
    x = t(d); f = hz(m)
    return (np.sin(2 * np.pi * f * x) + .5 * np.sin(2 * np.pi * 2.76 * f * x) * np.exp(-x * 5) + .25 * np.sin(2 * np.pi * 5.4 * f * x) * np.exp(-x * 11)) * np.exp(-x * 2.4) * (1 - np.exp(-x * 1200))
def flute(m, d=1.5):
    x = t(d); f = hz(m) * (1 + .006 * np.sin(2 * np.pi * 5.2 * x) * np.minimum(x / .4, 1))
    p = 2 * np.pi * np.cumsum(f) / R
    return (np.sin(p) + .22 * np.sin(2 * p) + .06 * n(filtre(rng.standard_normal(len(x)), 1500, 5000))) * np.minimum(x / .06, 1) * np.clip((d - x) / .5, 0, 1) * .8
def corde(m, d=1.6):
    x = t(d); f = hz(m)
    return sum(np.sin(2 * np.pi * f * k * x) / k * np.exp(-x * (2.2 + k * 1.6)) for k in range(1, 8)) * (1 - np.exp(-x * 1500))
sol = [55, 58, 60, 62, 65, 67, 70, 72, 74]
composer("recif", 70, [[34, 58, 62, 65], [39, 55, 58, 62], [31, 55, 58, 62], [41, 57, 60, 65], [34, 58, 62, 69], [39, 58, 62, 67], [36, 55, 58, 63], [41, 57, 60, 65]], sol, boite, .5, 12, 800, True)
composer("foret", 104, [[38, 57, 62, 66], [43, 55, 59, 62], [35, 54, 59, 62], [45, 57, 61, 64], [38, 57, 62, 66], [40, 55, 59, 64], [43, 55, 59, 62], [45, 57, 61, 64]] * 2, [62, 64, 66, 69, 71, 74, 76, 78, 81], flute, .42, 0, 900, True)
composer("ville", 120, [[40, 55, 59, 64], [45, 57, 60, 64], [47, 54, 59, 63], [40, 55, 59, 64], [36, 55, 60, 64], [38, 54, 57, 62], [43, 55, 59, 62], [47, 54, 57, 63]] * 2, [64, 66, 67, 69, 71, 74, 76, 78, 79], cloche, .6, 0, 700, True)
composer("volcan", 98, [[33, 57, 60, 64], [33, 55, 58, 62], [29, 53, 57, 60], [31, 55, 58, 62], [33, 57, 60, 64], [38, 57, 62, 65], [34, 53, 58, 62], [40, 56, 59, 64]] * 2, [57, 58, 60, 62, 64, 65, 67, 69, 72], corde, .7, 0, 600, True)
# fanfare douce de fin
x = np.zeros((int(R * 9), 2))
for i, m in enumerate([60, 64, 67, 72, 76, 79, 84, 79, 84, 88]):
    z = boite(m, 4); a = int(i * .28 * R); x[a:a + len(z)] += z[:, None] * .3
z = nappe([48, 60, 64, 67, 72], 8, 1500); x[:len(z)] += z * .2
ecrire(s("fin"), reverb(x))
# grain peint, texture répétable
from PIL import Image
N = 256; acc = np.zeros((N, N))
for o, a in [(4, .5), (9, .3), (22, .25), (60, .2)]:
    f = np.fft.fftfreq(N) * N; k = np.sqrt(f[:, None] ** 2 + (f[None, :] * .7) ** 2)
    w = np.fft.ifft2(np.fft.fft2(rng.standard_normal((N, N))) * np.exp(-((k - o) / (o * .5)) ** 2)).real; acc += a * w / w.std()
acc = (acc - acc.min()) / (acc.max() - acc.min()); Image.fromarray((acc * 255).astype("uint8")).save(os.path.join(ICI, "grain.png"))
