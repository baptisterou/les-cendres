"""Génère tous les sons de Grisaille par synthèse (aucun fichier extérieur).
Usage : python3 tools/gen_sounds.py  -> assets/sfx/*.wav"""
import numpy as np, wave, os

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sfx")
rng = np.random.default_rng(7)


def t_(d):
    return np.arange(int(SR * d)) / SR


def env(n, a=0.005, r=0.1, total=None):
    e = np.ones(n)
    na = max(1, int(a * SR))
    e[:na] = np.linspace(0, 1, na)
    nr = max(1, int(r * SR))
    e[-nr:] *= np.linspace(1, 0, nr) ** 2
    return e


def lowpass(x, cut):
    # filtre passe-bas d'ordre 1, appliqué deux fois
    a = np.exp(-2 * np.pi * cut / SR)
    for _ in range(2):
        y = np.zeros_like(x)
        acc = 0.0
        for i in range(len(x)):
            acc = (1 - a) * x[i] + a * acc
            y[i] = acc
        x = y
    return x


def lp_fast(x, cut):
    # passe-bas rapide par FFT
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    X *= 1 / (1 + (f / cut) ** 4)
    return np.fft.irfft(X, len(x))


def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=np.float64)
    m = np.max(np.abs(x)) or 1
    x = x / m * gain
    data = (x * 32767).astype(np.int16)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(data.tobytes())


def noise(d):
    return rng.uniform(-1, 1, int(SR * d))


def tone(f, d, shape="sine"):
    t = t_(d)
    ph = 2 * np.pi * np.cumsum(np.broadcast_to(f, t.shape)) / SR
    if shape == "sine":
        return np.sin(ph)
    if shape == "tri":
        return 2 / np.pi * np.arcsin(np.sin(ph))
    if shape == "saw":
        return 2 * ((ph / (2 * np.pi)) % 1) - 1
    if shape == "square":
        return np.sign(np.sin(ph))


def pluck(f, d, bright=0.5):
    t = t_(d)
    x = np.zeros_like(t)
    for h in range(1, 7):
        x += np.sin(2 * np.pi * f * h * t) * (bright ** (h - 1)) * np.exp(-t * (2.5 + h * 1.5))
    return x * env(len(t), 0.003, 0.05)


def note(n):
    return 440 * 2 ** ((n - 69) / 12)


# ---- tir de Braiseuse : souffle + crépitement
d = 0.22
x = lp_fast(noise(d), 2500) * np.exp(-t_(d) * 18)
x += tone(np.linspace(900, 300, int(SR * d)), d, "tri") * np.exp(-t_(d) * 30) * 0.5
save("shot", x * env(len(x), 0.002, 0.05), 0.55)

# ---- impact
d = 0.15
x = lp_fast(noise(d), 900) * np.exp(-t_(d) * 30) + tone(np.linspace(180, 60, int(SR * d)), d) * np.exp(-t_(d) * 25)
save("hit", x, 0.6)

# ---- mort d'un Calciné : braises qui éclatent
d = 0.7
x = lp_fast(noise(d), 1800) * np.exp(-t_(d) * 5)
cr = np.zeros(int(SR * d))
for i in range(40):
    p = rng.integers(0, len(cr) - 300)
    cr[p:p + 200] += rng.uniform(-1, 1, 200) * np.exp(-np.arange(200) / 30) * (1 - p / len(cr))
x = x * 0.6 + cr + tone(np.linspace(120, 40, int(SR * d)), d) * np.exp(-t_(d) * 6) * 0.8
save("foe_die", x * env(len(x), 0.003, 0.2), 0.7)

# ---- grondement de Calciné
d = 1.0
f0 = 70 + 15 * np.sin(2 * np.pi * 3 * t_(d))
x = tone(f0, d, "saw") * 0.5 + lp_fast(noise(d), 400)
x = lp_fast(x, 600) * env(int(SR * d), 0.15, 0.4)
save("growl", x, 0.6)

# ---- moteur (boucle de 1 s, la hauteur varie avec la vitesse)
d = 1.0
t = t_(d)
f = 55
x = np.zeros_like(t)
for h, a in [(1, 1), (2, 0.6), (3, 0.35), (4, 0.2), (6, 0.1)]:
    x += a * np.sin(2 * np.pi * f * h * t + rng.uniform(0, 6))
x *= 0.75 + 0.25 * np.sin(2 * np.pi * 27.5 * t)
x += lp_fast(noise(d), 300) * 0.4
save("engine", lp_fast(x, 900), 0.6)

# ---- choc de voiture
d = 0.6
x = lp_fast(noise(d), 1500) * np.exp(-t_(d) * 9) + tone(np.linspace(110, 40, int(SR * d)), d) * np.exp(-t_(d) * 8)
met = sum(np.sin(2 * np.pi * fr * t_(d)) for fr in (610, 1130, 1740)) * np.exp(-t_(d) * 12) * 0.25
save("crash", x + met, 0.8)

# ---- ramassage : deux notes
x = np.concatenate([pluck(note(81), 0.12, 0.4), pluck(note(88), 0.35, 0.4)])
save("pickup", x, 0.5)

# ---- clic d'interface
save("click", pluck(note(86), 0.08, 0.2), 0.35)

# ---- mission proposée : trois notes qui montent
x = np.zeros(int(SR * 1.0))
for i, n in enumerate([74, 78, 81]):
    p = pluck(note(n), 0.6, 0.5)
    s = int(i * 0.12 * SR)
    x[s:s + len(p)] += p[: len(x) - s]
save("quest_start", x, 0.6)

# ---- mission réussie : arpège majeur + scintillement
x = np.zeros(int(SR * 2.0))
for i, n in enumerate([74, 78, 81, 86, 90]):
    p = pluck(note(n), 1.2, 0.55)
    s = int(i * 0.09 * SR)
    x[s:s + len(p)] += p[: len(x) - s]
tt = t_(2.0)
x += (np.sin(2 * np.pi * note(98) * tt) * 0.15 + np.sin(2 * np.pi * note(93) * tt) * 0.15) * np.exp(-tt * 2.5) * (tt > 0.4)
save("quest_done", x, 0.7)

# ---- échec : deux notes qui descendent
x = np.concatenate([pluck(note(69), 0.3, 0.5), pluck(note(63), 0.8, 0.5)])
save("quest_fail", x, 0.55)

# ---- blessure
d = 0.25
x = lp_fast(noise(d), 700) * np.exp(-t_(d) * 14) + tone(np.linspace(220, 110, int(SR * d)), d, "tri") * np.exp(-t_(d) * 12)
save("hurt", x, 0.6)

# ---- jappement de Braise
d = 0.28
f = np.concatenate([np.linspace(700, 1300, int(SR * 0.06)), np.linspace(1300, 600, int(SR * 0.22))])
x = tone(f, len(f) / SR, "tri") + 0.3 * tone(f * 2, len(f) / SR)
save("yip", lp_fast(x, 3000) * env(len(x), 0.01, 0.12), 0.45)

# ---- nid détruit : grosse flambée
d = 1.6
x = lp_fast(noise(d), 1200) * np.exp(-t_(d) * 2.5) + tone(np.linspace(90, 30, int(SR * d)), d) * np.exp(-t_(d) * 3)
save("nest_die", x * env(len(x), 0.01, 0.4), 0.85)


def loopify(x, fade=0.5):
    n = int(fade * SR)
    x = x.copy()
    x[:n] = x[:n] * np.linspace(0, 1, n) + x[-n:] * np.linspace(1, 0, n)
    return x[:-n]


# ---- ambiance de jour : vent doux + oiseaux
d = 16.5
x = lp_fast(noise(d), 350) * 0.25
for i in range(26):
    s = rng.uniform(0, d - 1)
    base = rng.uniform(2500, 4200)
    for k in range(rng.integers(2, 6)):
        ln = rng.uniform(0.05, 0.12)
        tt = t_(ln)
        f = base * (1 + 0.25 * np.sin(2 * np.pi * rng.uniform(8, 20) * tt)) * np.linspace(1, rng.uniform(0.8, 1.3), len(tt))
        ch = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * tt / ln)
        p = int((s + k * 0.13) * SR)
        if p + len(ch) < len(x):
            x[p:p + len(ch)] += ch * rng.uniform(0.15, 0.35)
save("amb_day", loopify(x), 0.5)

# ---- ambiance de nuit : grillons + vent
d = 12.5
tt = t_(d)
x = lp_fast(noise(d), 250) * 0.35
for k in range(3):
    fc = rng.uniform(4200, 5200)
    gate = (np.sin(2 * np.pi * rng.uniform(1.5, 2.5) * tt + k) > 0.3) * (np.sin(2 * np.pi * 30 * tt) > 0)
    x += np.sin(2 * np.pi * fc * tt) * gate * 0.12 * (0.6 + 0.4 * np.sin(2 * np.pi * 0.1 * tt + k))
save("amb_night", loopify(x), 0.45)

# ---- musique : nappe douce + mélodie pincée, ré majeur pentatonique, 32 s
bpm = 84
beat = 60 / bpm
bars = 12
d = bars * 4 * beat + 1.0
x = np.zeros(int(SR * d))
chords = [[50, 57, 62, 66], [47, 54, 59, 62], [43, 50, 55, 59], [45, 52, 57, 61]]  # D Bm G A
for b in range(bars):
    ch = chords[b % 4]
    s = int(b * 4 * beat * SR)
    ln = 4 * beat + 0.8
    tt = t_(ln)
    pad = sum(np.sin(2 * np.pi * note(n) * tt) + 0.3 * np.sin(2 * np.pi * note(n) * 2.003 * tt) for n in ch)
    pad *= np.minimum(1, tt / 0.8) * np.minimum(1, (ln - tt) / 0.8) * 0.08
    x[s:s + len(pad)] += pad[: len(x) - s]
scale = [62, 64, 66, 69, 71, 74, 76, 78, 81]
pos = 4
for b in range(bars):
    for k in range(8):
        if rng.random() < (0.55 if k % 2 == 0 else 0.3):
            pos = int(np.clip(pos + rng.integers(-2, 3), 0, len(scale) - 1))
            p = pluck(note(scale[pos]), 1.4, 0.45) * 0.35
            s = int((b * 4 + k * 0.5) * beat * SR)
            x[s:s + len(p)] += p[: len(x) - s]
save("music", loopify(lp_fast(x, 5000), 1.0), 0.5)
print("ok")

# ================================================================ Ma Vie en Ville
# ---- klaxon
d = 0.35
x = (tone(415, d, "square") * 0.5 + tone(520, d, "square") * 0.5)
save("horn", lp_fast(x, 2200) * env(len(x), 0.01, 0.05), 0.5)

# ---- coup de sirène
d = 0.9
f = 650 + 350 * np.sin(2 * np.pi * 1.4 * t_(d))
save("siren_hit", lp_fast(tone(f, d, "tri"), 3000) * env(int(SR * d), 0.02, 0.2), 0.5)

# ---- caisse enregistreuse
x = np.zeros(int(SR * 0.7))
for i, n in enumerate([88, 93]):
    p = pluck(note(n), 0.5, 0.6)
    s = int(i * 0.07 * SR)
    x[s:s + len(p)] += p[: len(x) - s]
x[:int(SR * 0.05)] += lp_fast(noise(0.05), 4000) * 0.4
save("cash", x, 0.55)

# ---- notification du téléphone
x = np.concatenate([pluck(note(84), 0.09, 0.2), pluck(note(91), 0.3, 0.2)])
save("phone", x, 0.4)

# ---- lancer de journal
d = 0.25
save("throw", lp_fast(noise(d), 1500) * np.exp(-t_(d) * 14) + tone(np.linspace(300, 120, int(SR * d)), d) * np.exp(-t_(d) * 20) * 0.5, 0.5)

# ---- portière
d = 0.2
save("door", lp_fast(noise(d), 600) * np.exp(-t_(d) * 25) + tone(90, d) * np.exp(-t_(d) * 30), 0.6)

# ---- ambiance de ville : rumeur de circulation + oiseaux
d = 16.5
x = lp_fast(noise(d), 220) * 0.6
tt = t_(d)
for i in range(6):
    c = rng.uniform(1, d - 2)
    x += lp_fast(noise(d), 500) * np.exp(-((tt - c) ** 2) / 0.8) * 0.5
for i in range(14):
    s0 = rng.uniform(0, d - 1)
    base = rng.uniform(2800, 4200)
    for k in range(rng.integers(2, 5)):
        ln = rng.uniform(0.05, 0.1)
        t2 = t_(ln)
        fq = base * (1 + 0.2 * np.sin(2 * np.pi * rng.uniform(8, 20) * t2))
        ch = np.sin(2 * np.pi * np.cumsum(fq) / SR) * np.sin(np.pi * t2 / ln)
        p = int((s0 + k * 0.12) * SR)
        if p + len(ch) < len(x):
            x[p:p + len(ch)] += ch * 0.12
save("amb_city", loopify(x), 0.5)

# ---- musique de ville : groove léger (basse, accords, charleston, mélodie)
bpm = 100
beat = 60 / bpm
bars = 16
d = bars * 4 * beat + 1.0
x = np.zeros(int(SR * d))
prog = [[60, 64, 67, 71], [57, 60, 64, 67], [62, 65, 69, 72], [55, 59, 62, 65]]  # Cmaj7 Am7 Dm7 G7
for b in range(bars):
    ch = prog[b % 4]
    for k in range(8):  # accords en contretemps
        if k % 2 == 1:
            s = int((b * 4 + k * 0.5) * beat * SR)
            ln = 0.28
            tt = t_(ln)
            st = sum(np.sin(2 * np.pi * note(n) * tt) for n in ch) * np.exp(-tt * 9) * 0.05
            x[s:s + len(st)] += st[: len(x) - s]
    for k in range(4):  # basse
        n = ch[0] - 24 + (7 if k == 2 else 0)
        s = int((b * 4 + k) * beat * SR)
        bl = pluck(note(n), 0.45, 0.3) * 0.5
        x[s:s + len(bl)] += bl[: len(x) - s]
    for k in range(8):  # charleston
        s = int((b * 4 + k * 0.5) * beat * SR)
        h = lp_fast(noise(0.05), 9000) * np.exp(-t_(0.05) * 80) * (0.05 if k % 2 else 0.03)
        x[s:s + len(h)] += h[: len(x) - s]
    for k in (0, 2):  # grosse caisse
        s = int((b * 4 + k) * beat * SR)
        kk = np.sin(2 * np.pi * np.cumsum(np.linspace(110, 45, int(SR * 0.18))) / SR) * np.exp(-t_(0.18) * 18) * 0.35
        x[s:s + len(kk)] += kk[: len(x) - s]
    s = int((b * 4 + 1) * beat * SR)  # caisse claire
    sn = lp_fast(noise(0.12), 5000) * np.exp(-t_(0.12) * 25) * 0.12
    x[s:s + len(sn)] += sn[: len(x) - s]
    s = int((b * 4 + 3) * beat * SR)
    x[s:s + len(sn)] += sn[: len(x) - s]
scale = [72, 74, 76, 79, 81, 84, 86]
pos = 3
for b in range(4, bars):
    for k in range(8):
        if rng.random() < (0.5 if k % 2 == 0 else 0.25):
            pos = int(np.clip(pos + rng.integers(-2, 3), 0, len(scale) - 1))
            p = pluck(note(scale[pos]), 0.6, 0.5) * 0.22
            s = int((b * 4 + k * 0.5) * beat * SR)
            x[s:s + len(p)] += p[: len(x) - s]
save("music_city", loopify(lp_fast(x, 7000), 1.0), 0.55)
print("ville ok")
