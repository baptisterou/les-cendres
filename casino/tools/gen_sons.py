"""Bruitages et musiques lounge jazz de Minuit Palace, entièrement synthétisés. python3 tools/gen_sons.py"""
import numpy as np, subprocess, wave, os
from scipy.signal import butter, sosfilt, fftconvolve
R = 44100
ICI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets")
rng = np.random.default_rng(7)
t = lambda d: np.arange(int(R * d)) / R
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
norm = lambda x: x / (np.abs(x).max() + 1e-9)

def filtre(x, bas, haut):
    s = butter(2, [max(bas, 10) / (R / 2), min(haut, 20000) / (R / 2)], "band", output="sos")
    return sosfilt(s, x)
def bruit(d, bas, haut, dec): return filtre(rng.standard_normal(int(R * d)), bas, haut) * np.exp(-t(d) * dec)
def modes(d, fs, dec, amp): return sum(a * np.sin(2 * np.pi * f * t(d)) * np.exp(-t(d) * k) for f, k, a in zip(fs, dec, amp))
def pose(y, x, o, g=1.0):
    i = max(0, int(o * R)); j = min(len(y), i + len(x))
    if i < len(y): y[i:j] += x[:j - i] * g
def piste(d): return np.zeros(int(R * d))
def ecrire(nom, x, pic=0.8):
    x = norm(x) * pic; k = min(200, len(x) // 4); x[-k:] *= np.linspace(1, 0, k)
    with wave.open(f"{ICI}/sfx/{nom}.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype(np.int16).tobytes())
def cloche(m, d=1.2, k=5): f = hz(m); return modes(d, [f, 2.01 * f, 3.9 * f], [k, k * 1.8, k * 4], [1, .35, .15])
def jeton(f=3200): return modes(.12, [f, f * 1.47, f * 2.1], [60, 80, 110], [1, .6, .4]) + bruit(.12, 2500, 9000, 120) * .5
def suite(notes, pas, d=1.2, k=5):
    y = piste(pas * len(notes) + d)
    for i, m in enumerate(notes): pose(y, cloche(m, d, k), i * pas)
    return y

def bruitages():
    ecrire("clic", modes(.07, [900, 1700], [70, 110], [1, .4]), .4)
    y = piste(.5)
    for i, o in enumerate([0, .06, .11, .19, .24]): pose(y, jeton(2900 + 260 * (i % 3)), o, 1 - i * .1)
    ecrire("jetons", y, .55)
    y = piste(.8)
    for i in range(5): pose(y, cloche(76 + [0, 4, 7, 12, 16][i], .3, 14), i * .07, .7)
    ecrire("slot", y, .4)
    y = piste(1.6)
    for i in range(16): pose(y, modes(.05, [2400], [120], [1]), .035 * i + .0022 * i * i, 1 - i * .04)
    ecrire("roulette", y, .35)
    ecrire("carte", bruit(.13, 1500, 8000, 40) * np.minimum(1, t(.13) * 60), .4)
    ecrire("poser", modes(.35, [110, 180, 420], [18, 24, 40], [1, .6, .3]) + bruit(.35, 100, 1200, 35) * .5, .8)
    y = piste(.7); pose(y, bruit(.1, 2000, 9000, 40), 0, .4); pose(y, cloche(88, .6, 9), .06); pose(y, cloche(93, .6, 8), .13)
    ecrire("vendre", y, .55)
    ecrire("succes", suite([72, 76, 79, 84], .09, 1.2, 4.5), .6)
    ecrire("etoile", suite([67, 72, 76, 79, 84, 88, 91], .1, 2.2, 2.6), .7)
    a = sum(np.sin(2 * np.pi * f * t(.7)) for f in (587, 622)) * (np.sin(2 * np.pi * 7 * t(.7)) > 0) * np.exp(-t(.7) * 2)
    ecrire("alerte", filtre(a, 300, 3000), .4)
    ecrire("erreur", suite([55, 51], .13, .35, 11), .55)
    y = piste(3.6)
    for i in range(34): pose(y, cloche([72, 76, 79, 84, 88, 91][rng.integers(6)], .5, 8), i * .075, .8)
    for i in range(50): pose(y, jeton(rng.uniform(2600, 4200)), rng.uniform(.3, 3.2), .35)
    ecrire("jackpot", y, .75)
    y = piste(2.2)
    for o, m in [(0, 60), (.16, 67), (.32, 72), (.5, 76), (.5, 79)]: pose(y, cloche(m, 1.6, 2.6), o)
    ecrire("ouverture", y, .65)
    y = filtre(np.sign(np.sin(2 * np.pi * np.cumsum(420 * np.exp(-t(.5) * 4)) / R)), 100, 2500) * np.exp(-t(.5) * 5) + bruit(.5, 1000, 7000, 12) * .4
    ecrire("panne", y, .4)
    y = piste(.5)
    for o in (0, .09, .18): pose(y, modes(.08, [1200, 1900], [50, 70], [1, .5]), o)
    pose(y, cloche(84, .3, 12), .26)
    ecrire("repare", y, .45)
    # rumeur de salle : voix floues, verres et machines au loin
    d = 12; x = piste(d + 1)
    for _ in range(170):
        f = rng.uniform(140, 420); k = rng.uniform(.12, .4); s = t(k)
        pose(x, filtre(np.sign(np.sin(2 * np.pi * f * s + 2 * np.sin(2 * np.pi * 5 * s))), 250, rng.uniform(700, 1500)) * np.sin(np.pi * s / k) ** 2, rng.uniform(0, d), rng.uniform(.1, .5))
    x += filtre(rng.standard_normal(len(x)), 200, 1100) * .06
    for _ in range(22): pose(x, jeton(rng.uniform(2500, 4500)), rng.uniform(0, d), .08)
    for _ in range(12): pose(x, cloche(rng.choice([76, 79, 84, 88]), .4, 10), rng.uniform(0, d), .07)
    n = R; x[:n] = x[:n] * np.linspace(0, 1, n) + x[d * R:d * R + n] * np.linspace(1, 0, n)
    y = norm(x[:d * R]) * .6
    with wave.open(f"{ICI}/sfx/rumeur.wav", "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R // 2); w.writeframes((filtre(y, 60, 9000)[::2] * 32767).astype(np.int16).tobytes())

# ---- jazz ----
def rhodes(m, d, v):
    f = hz(m); s = t(d + .4); e = np.exp(-s * (1.4 + f / 900)); e[int(d * R):] *= np.exp(-np.arange(len(s) - int(d * R)) / R * 14)
    return v * e * np.sin(2 * np.pi * f * s + (1.5 * v * np.exp(-s * 5)) * np.sin(2 * np.pi * f * s) + .25 * np.exp(-s * 14) * np.sin(2 * np.pi * 14 * f * s))
def contrebasse(m, d, v=1):
    f = hz(m); s = t(d + .15); e = np.exp(-s * 2.6) * np.minimum(1, s * 180); e[int(d * R):] *= np.linspace(1, 0, len(s) - int(d * R))
    return v * (e * (np.sin(2 * np.pi * f * s) + .45 * np.sin(4 * np.pi * f * s) * np.exp(-s * 4) + .18 * np.sin(6 * np.pi * f * s) * np.exp(-s * 7)) + np.pad(bruit(.04, 300, 1800, 90) * .18, (0, len(s) - int(R * .04))))
def vibra(m, d, v):
    f = hz(m); s = t(d + 1.0)
    return v * np.exp(-s * 2.0) * (1 + .22 * np.sin(2 * np.pi * 5.2 * s)) * (np.sin(2 * np.pi * f * s) + .22 * np.sin(8 * np.pi * f * s) * np.exp(-s * 6))
def ride(v): return 2.6 * v * (bruit(.5, 5000, 15000, 9) * .5 + modes(.5, [5400, 7300, 8900], [10, 12, 14], [.1, .08, .06]))
def balai(v): return 1.6 * v * bruit(.22, 1200, 7000, 16) * np.minimum(1, t(.22) * 40)
def charley(v): return 2 * v * bruit(.07, 6000, 16000, 60)

Q = {"m7": [3, 7, 10, 14], "7": [4, 10, 14, 21], "M7": [4, 7, 11, 14], "m7b5": [3, 6, 10, 15], "7b9": [4, 10, 13, 19], "6": [4, 7, 9, 14]}
def composer(nom, bpm, grille, graine, swing=.64, melodie=True):
    g = np.random.default_rng(graine); b = 60 / bpm; tours = 2
    n = len(grille) * tours; d = n * 4 * b
    G = piste(d + 5); D = piste(d + 5); C = piste(d + 5); M = piste(d + 5)
    quand = lambda mes, tps: (mes * 4 + int(tps) + (swing if tps % 1 > .3 else 0)) * b
    motif = None
    for i in range(n):
        r, q = grille[i % len(grille)]; r2, _ = grille[(i + 1) % len(grille)]
        acc = Q[q]; bas = 36 + (r - 0) % 12 + (0 if r % 12 >= 4 else 0)
        if bas < 38: bas += 12
        # basse qui marche
        cible = 36 + r2 % 12
        if cible < 38: cible += 12
        l = [bas, bas + acc[0] if acc[0] < 6 else bas + 4, bas + (acc[1] if acc[1] < 9 else 7), cible + (1 if g.random() < .5 else -1)]
        if g.random() < .3: l[1], l[2] = l[2], l[1]
        for k, m in enumerate(l): pose(C, contrebasse(m, b * .95, .9 + .15 * (k == 0)), quand(i, k) + g.normal(0, .004))
        # accords plaqués à contretemps
        voix = sorted(52 + (r + a - 52) % 12 + (12 if a > 12 and g.random() < .35 else 0) for a in acc)
        for tp, du in [[(0, 1.6), (2.5, .8)], [(1.5, .5), (3, .9)], [(.5, 2.4)], [(0, .5), (1.5, 1.8)]][g.integers(4)]:
            for k, m in enumerate(voix):
                x = rhodes(m, b * du, .5 + g.uniform(-.08, .08)); o = quand(i, tp) + g.uniform(0, .012)
                pose(G, x, o, .62 - k * .08); pose(D, x, o, .38 + k * .08)
        # batterie aux balais
        for tp in (0, 1, 1.5, 2, 3, 3.5): pose(D, ride(.16 if tp % 1 else .22), quand(i, tp), .7); pose(G, ride(.1), quand(i, tp), .5)
        for tp in (1, 3): pose(C, charley(.35), quand(i, tp)); pose(C, balai(.35), quand(i, tp))
        for tp in (0, 2): pose(C, balai(.16), quand(i, tp))
        # vibraphone : phrases questions / réponses, puis silence
        if melodie and i % 4 != 3 and not (i < 2):
            tons = [x for a in acc for x in (r + a,)]
            gam = sorted({60 + (x - 60) % 12 + 12 * o for x in tons + [r, r + 2, r + 7] for o in (0, 1)})
            if motif is None or i % 4 == 0:
                motif = [(tp, g.integers(0, 5)) for tp in sorted(g.choice([0, .5, 1, 1.5, 2, 2.5, 3, 3.5], g.integers(2, 5), replace=False))]; base = g.integers(4, len(gam) - 5)
            for tp, s in motif:
                m = gam[min(len(gam) - 1, base + s)]; x = vibra(m, b, g.uniform(.6, .9)); o = quand(i, tp)
                pose(M, x, o)
    k = int(R * 1.6); ir = lambda s: np.random.default_rng(s).standard_normal(k) * np.exp(-np.arange(k) / R * 4.2)
    out = []
    for c, s in ((G * .8 + C * .5 + M * .34, 1), (D * .8 + C * .5 + M * .40, 2)):
        c = filtre(c, 35, 15000); w = fftconvolve(filtre(c, 250, 6000), ir(s))[:len(c)]; w *= np.abs(c).max() / (np.abs(w).max() + 1e-9)
        out.append(c + w * .22)
    x = np.stack(out, 1); L = int(d * R); q = x[L:]; x = x[:L].copy(); x[:len(q)] += q
    x = np.tanh(x / np.abs(x).max() * 1.5); x = x / np.abs(x).max() * .8
    f = f"/tmp/{nom}.wav"
    with wave.open(f, "wb") as w:
        w.setnchannels(2); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype(np.int16).tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-c:a", "libvorbis", "-q:a", "3", f"{ICI}/music/{nom}.ogg"], check=True)
    print(nom, round(d, 1), "s")

if __name__ == "__main__":
    bruitages()
    composer("minuit", 112, [(9, "m7"), (2, "7"), (7, "M7"), (0, "M7"), (6, "m7b5"), (11, "7b9"), (4, "m7"), (4, "m7"), (9, "m7"), (2, "7"), (7, "M7"), (4, "7b9")], 11)
    composer("velours", 76, [(5, "M7"), (2, "7b9"), (7, "m7"), (0, "7"), (9, "m7"), (2, "7"), (7, "m7"), (0, "7b9")], 5, .66)
    composer("flambeurs", 138, [(0, "m7"), (0, "m7"), (5, "m7"), (0, "m7"), (8, "7"), (7, "7b9"), (0, "m7"), (7, "7b9")], 23, .62)
