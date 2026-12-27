#!/usr/bin/env python3
"""Sons et musiques propres à La Baie. La base (moteurs, chocs, trois morceaux rapides) vient de gen_sons_base.py.
python3 tools/gen_sons.py [voix|armes|ambiances|musique|base]"""
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
import gen_sons_base as B
from gen_sons_base import SR, amb, bruit, ecris, env, filtre, hz, ogg, reverb, scie, t_

B.A = Path(__file__).resolve().parent.parent / "assets"
VOY = {"a": (800, 1250, 2700), "e": (420, 1950, 2600), "i": (290, 2250, 3000), "o": (460, 850, 2500), "u": (320, 1700, 2300), "ou": (320, 780, 2300)}


def syllabe(f, voy, d, souffle, g, chute=.94):
    """Une syllabe sans mot : impulsions de cordes vocales dans trois formants."""
    t = t_(d); r = np.random.default_rng(g)
    ph = np.cumsum(f * (1 + (chute - 1) * t / d) * (1 + .008 * np.sin(2 * np.pi * 5.5 * t))) / SR
    x = sum(np.sin(2 * np.pi * ph * k) / k ** 1.05 for k in range(1, 26) if f * k < 7500)
    x += souffle * r.standard_normal(len(t))
    y = np.zeros_like(x); fr = np.fft.rfftfreq(len(x) * 2, 1 / SR); X = np.fft.rfft(x, len(x) * 2)
    g_ = sum(a / (1 + ((fr - c) / bw) ** 2) for c, a, bw in zip(VOY[voy], (1, .62, .28), (90, 130, 200)))
    y = np.fft.irfft(X * g_, len(x) * 2)[:len(x)]
    att = filtre(r.standard_normal(len(t)), 1800, 7000) * np.exp(-t / .008) * .02
    return (y / np.abs(y).max() + att) * np.minimum(1, t / .012) * np.minimum(1, (d - t) / .035)


def radio(x, bas=320, haut=3300, sat=1.6):
    x = np.tanh(filtre(x, bas, haut) / (np.abs(x).max() + 1e-9) * sat)
    return x + filtre(bruit(len(x), 5), 1500, 4000) * .006


def voix():
    cas = {"iris": (238, .10, .085, ("a", "e", "i", "o", "ou", "u")), "odette": (196, .22, .115, ("a", "e", "o", "i", "ou")),
           "basile": (92, .16, .13, ("o", "a", "ou", "e")), "milo": (128, .05, .08, ("e", "i", "a", "u")), "habitant": (165, .15, .10, ("a", "o", "e", "i"))}
    for nom, (f, so, d, vo) in cas.items():
        for i in range(8):
            r = np.random.default_rng(i * 7 + len(nom))
            x = syllabe(f * 2 ** (r.uniform(-2.5, 3.0) / 12), vo[i % len(vo)], d * r.uniform(.9, 1.3), so, i, r.uniform(.88, 1.04))
            ecris(f"voix_{nom}{i}", radio(x, 420 if nom == "milo" else 260, 3000 if nom != "iris" else 4200), .55)
    # le chant à 52 hertz : une note grave qui glisse, ses harmoniques, et l'océan autour
    for i, (a, b, d) in enumerate(((52, 49, 6.0), (47, 52, 7.0), (52, 58, 5.0))):
        t = t_(d); f = np.interp(t, (0, d * .3, d * .7, d), (a, a * 1.02, b, b * .97))
        ph = 2 * np.pi * np.cumsum(f) / SR
        x = sum(np.sin(ph * k + .3 * np.sin(2 * np.pi * 4.1 * t) * k * .3) * w for k, w in ((1, 1), (2, .8), (3, .45), (4, .30), (6, .14), (8, .07)))
        x *= np.sin(np.pi * np.minimum(1, t / d)) ** .7 * (1 + .25 * np.sin(2 * np.pi * (3 + i) * t))
        ecris(f"baleine{i}", reverb(x, 4.5, mix=.55, clair=1200), .9)
    # corne de brume, cloche d'église, borne, relais, courant
    t = t_(3.6); x = scie(98, 3.6, 5, .006, 1) + scie(65.4, 3.6, 5, .006, 2)
    ecris("corne", reverb(filtre(x, 60, 700) * np.minimum(1, t / .3) * np.minimum(1, (3.6 - t) / .5), 3.0, mix=.45), .8)
    t = t_(6.0); x = sum(np.sin(2 * np.pi * 196 * k * t + k) * a * np.exp(-t / d) for k, a, d in ((.5, .7, 3.5), (1, 1, 2.6), (1.19, .7, 2.0), (1.5, .4, 1.4), (2, .6, 1.2), (2.52, .3, .7), (3.0, .25, .5), (4.1, .15, .3)))
    ecris("cloche", reverb(x * np.minimum(1, t / .002), 2.5, mix=.3), .8)
    t = t_(1.5); f = 180 * 2 ** (t / .75); f = np.minimum(f, 760)
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * env(t, .05, .9) + .5 * np.sin(4 * np.pi * np.cumsum(f) / SR) * env(t, .1, .6)
    for k, m in enumerate((76, 83, 88)):
        o = int((.55 + k * .10) * SR); y = t[:len(t) - o]; x[o:] += np.sin(2 * np.pi * hz(m) * y) * env(y, .003, .35) * .6
    ecris("recharge", reverb(x, 1.0, mix=.25), .7)
    t = t_(3.0); f = np.interp(t, (0, 2.2, 3), (240, 34, 30))
    ecris("extinction", reverb(filtre(np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR)) * np.exp(-t / 1.6), 30, 1500) + filtre(bruit(len(t), 3), 200, 2500) * env(t, .001, .1), 1.5, mix=.35), .8)
    t = t_(2.6); x = np.zeros_like(t)
    for o, f in ((.0, 50), (.45, 100), (.75, 150), (.95, 200)):
        y = np.maximum(0, t - o); x += (t > o) * (np.sin(2 * np.pi * f * t) + .3 * np.sin(2 * np.pi * f * 3 * t)) * np.exp(-y / .9) + (t > o) * filtre(bruit(len(t), int(f)), 1500, 9000) * np.exp(-y / .02) * .7
    ecris("courant", reverb(x, 1.2, mix=.3), .8)
    t = t_(.9); x = sum((t > o) * np.sin(2 * np.pi * f * t) * np.exp(-np.maximum(0, t - o) / .16) for o, f in ((0, 987.8), (.09, 1318.5), (.18, 1975.5)))
    ecris("trouve", reverb(x, .9, mix=.35), .65)
    t = t_(.18); ecris("page", filtre(bruit(len(t), 9), 1200, 7000) * np.sin(np.pi * t / .18) ** 2, .3)
    t = t_(1.4); ecris("plouf", reverb(filtre(bruit(len(t), 12), 200, 5000) * env(t, .006, .16) + np.sin(2 * np.pi * (260 * t - 90 * t * t)) * env(t, .01, .09), .5, mix=.2), .7)
    # signature du studio : trois déclics d'obturateur puis un accord qui s'ouvre
    n = int(SR * 3.6); x = np.zeros(n)
    for o in (.15, .33, .51):
        y = t_(.07); i = int(o * SR); x[i:i + len(y)] += (filtre(bruit(len(y), int(o * 100)), 1500, 9000) * (np.exp(-y / .004) + .7 * np.exp(-np.abs(y - .035) / .004))) * .5
    i = int(.72 * SR); y = np.arange(n - i) / SR
    for k, m in enumerate((38, 50, 57, 62, 66, 69, 74, 81)):
        x[i:] += (np.sin(2 * np.pi * hz(m) * y) + .3 * np.sin(4 * np.pi * hz(m) * y)) * env(np.maximum(0, y - k * .035), .02, 1.0) * (.9 if k < 2 else .4)
    ecris("shotz", reverb(x, 2.0, mix=.35), .8)


def armes():
    t = t_(.30); ecris("arme_impulsion", np.sin(2 * np.pi * (1100 * t * np.exp(-t * 6))) * env(t, .001, .06) + filtre(bruit(len(t), 1), 1500, 8000) * env(t, .001, .012), .5)
    t = t_(.14); ecris("arme_rafale", np.tanh(3 * np.sin(2 * np.pi * (420 * t - 900 * t * t)) * env(t, .001, .025)) + filtre(bruit(len(t), 2), 800, 9000) * env(t, .001, .018), .55)
    t = t_(1.3); ecris("arme_harpon", reverb(np.sin(2 * np.pi * (70 * t + 14 * (1 - np.exp(-t * 26)))) * env(t, .001, .22) * 1.5 + filtre(bruit(len(t), 3), 300, 10000) * env(t, .001, .07) + scie(1480, 1.3, 3, .02) * env(t, .001, .10) * .5, .9, mix=.3), .85)
    t = t_(.9); ecris("arme_essaim", filtre(bruit(len(t), 4), 400, 5000) * np.minimum(1, t / .08) * np.exp(-t / .25) + np.sin(2 * np.pi * (300 * t + 500 * t * t)) * env(t, .05, .2) * .4, .6)
    t = t_(2.2); x = filtre(bruit(len(t), 5), 30, 1800) * env(t, .002, .30) * 1.6 + np.sin(2 * np.pi * (46 * t + 5 * (1 - np.exp(-t * 14)))) * env(t, .002, .35) * 1.4 + filtre(bruit(len(t), 6), 2000, 9000) * env(t, .001, .05)
    ecris("explosion", reverb(np.tanh(x * 1.3), 1.4, mix=.3), .9)
    t = t_(.10); ecris("touche", np.sin(2 * np.pi * 1900 * t) * env(t, .001, .02) + np.sin(2 * np.pi * 2850 * t) * env(t, .001, .012), .5)
    t = t_(.5); ecris("impact", filtre(bruit(len(t), 8), 500, 6000) * env(t, .001, .03) + np.sin(2 * np.pi * 700 * t) * env(t, .001, .05), .6)
    t = t_(1.2); ecris("iem", reverb(np.sin(2 * np.pi * (1800 * np.exp(-t * 5)) * t) * env(t, .002, .3) + filtre(bruit(len(t), 9), 100, 900) * env(t, .002, .25), 1.2, mix=.3), .8)
    t = t_(1.6); ecris("reperage", np.sin(2 * np.pi * np.cumsum(np.interp(t, (0, .25, .5, .75, 1.6), (440, 660, 440, 660, 400))) / SR) * env(t, .01, .8) * (1 + .4 * np.sign(np.sin(2 * np.pi * 31 * t))), .5)


def ambiances():
    r = np.random.default_rng(5); t = t_(16.0)
    houle = .5 + .5 * np.sin(2 * np.pi * t / 8) ** 3; h2 = .5 + .5 * np.sin(2 * np.pi * t / 5.333 + 1.3) ** 3
    x = filtre(bruit(len(t), 1), 80, 900, True) * (.25 + houle) + filtre(bruit(len(t), 2), 900, 6000, True) * (.05 + .35 * houle ** 2 + .22 * h2 ** 2)
    for _ in range(7):                                       # goélands
        o = r.integers(len(t)); g = r.uniform(.03, .10); f0 = r.uniform(900, 1300)
        for k in range(r.integers(2, 6)):
            y = t_(.34); f = f0 * (1 + .55 * np.sin(np.pi * np.minimum(1, y / .30)) ** 1.5)
            s = sum(np.sin(2 * np.pi * np.cumsum(f) / SR * h) / h for h in (1, 2, 3)) * np.sin(np.pi * y / .34) * g
            i = (o + int(k * .42 * SR) + np.arange(len(y))) % len(t); x[i] += s
    amb(x, "amb_mer")
    x = filtre(bruit(len(t), 3), 60, 500, True) * (.7 + .4 * np.sin(2 * np.pi * t / 8)) + filtre(bruit(len(t), 4), 1200, 3500, True) * .07 * (1 + np.sin(2 * np.pi * t / 5.333))
    for _ in range(9):
        o = r.integers(len(t)); y = t_(1.3); f0 = r.uniform(240, 700)
        s = sum(np.sin(2 * np.pi * f0 * k * y + 2 * np.sin(2 * np.pi * 3 * y)) * a for k, a in ((1, 1), (2.4, .5), (3.9, .3))) * np.sin(np.pi * y / 1.3) ** 2 * r.uniform(.02, .07)
        i = (o + np.arange(len(y))) % len(t); x[i] += s
    for _ in range(12):
        o = r.integers(len(t)); f0 = r.uniform(2300, 4200)
        for k in range(r.integers(2, 5)):
            y = t_(.09); i = (o + int(k * .14 * SR) + np.arange(len(y))) % len(t); x[i] += np.sin(2 * np.pi * (f0 * y + r.uniform(-7000, 7000) * y * y)) * np.sin(np.pi * y / .09) ** 2 * r.uniform(.02, .06)
    amb(x, "amb_ville")
    x = filtre(bruit(len(t), 6), 60, 400, True) * .55
    for f, v, d, a in ((4100, 28, 1.0, .06), (4520, 33, 1.333, .05), (3780, 24, 2.0, .04)):        # grillons
        x += np.sin(2 * np.pi * f * t) * (.5 + .5 * np.sign(np.sin(2 * np.pi * v * t))) * (np.sin(2 * np.pi * t / d) > .1) * a
    for k in range(3):                                      # une chouette
        o = int((2.5 + k * 5.2) * SR)
        for dd, l in ((0, .5), (.8, .25), (1.1, .9)):
            y = t_(l); i = (o + int(dd * SR) + np.arange(len(y))) % len(t); x[i] += np.sin(2 * np.pi * (390 + 14 * np.sin(2 * np.pi * 5 * y)) * y) * np.sin(np.pi * y / l) * .16
    amb(x, "amb_nuit")


def piano(f, d, dur=1.0):
    t = t_(d); x = np.zeros_like(t)
    for h in range(1, 9):
        fh = f * h * np.sqrt(1 + .00035 * h * h)
        if fh < 9000:
            x += np.sin(2 * np.pi * fh * t + h) * np.exp(-t * (.55 + .32 * h) * (f / 260) ** .5 / dur) / h ** 1.55
    return (x + filtre(bruit(len(t), 3), 300, 1500) * np.exp(-t / .012) * .05) * np.minimum(1, t / .004) * np.minimum(1, (d - t) / .05)


def corde(f, d, g):
    t = t_(d); vib = 1 + .0035 * np.sin(2 * np.pi * 5.1 * t + g) * np.minimum(1, t / .8)
    r = np.random.default_rng(g); x = 0
    for k in range(4):
        x = x + 2 * ((np.cumsum(f * vib * (1 + .0035 * (k - 1.5))) / SR + r.random()) % 1) - 1
    return filtre(x, 120, 2600) * np.minimum(1, t / min(.9, d * .4)) * np.minimum(1, (d - t) / min(1.0, d * .4))


def choeur(f, d, g, voy="ou"):
    t = t_(d); x = np.zeros_like(t); r = np.random.default_rng(g)
    for v in range(4):
        ff = f * (1 + r.uniform(-.004, .004)) * (1 + .004 * np.sin(2 * np.pi * r.uniform(4.5, 5.8) * t + v)); ph = np.cumsum(ff) / SR
        x += sum(np.sin(2 * np.pi * ph * k + v) / k ** 1.1 for k in range(1, 18) if f * k < 6000)
    fr = np.fft.rfftfreq(len(x), 1 / SR); G = sum(a / (1 + ((fr - c) / bw) ** 2) for c, a, bw in zip(VOY[voy], (1, .4, .15), (110, 150, 220)))
    x = np.fft.irfft(np.fft.rfft(x) * G, len(x))
    return x / np.abs(x).max() * np.minimum(1, t / 1.1) * np.minimum(1, (d - t) / 1.1)


def lent(a):
    """Musique lente en trois couches : piano et nappe ; cordes et basse ; chœur et arpège."""
    nom, bpm, ton, acc, mel, g, temps = a
    r = np.random.default_rng(g); pas = 60 / bpm; tot = len(acc) * temps; n = int(tot * pas * SR)
    c = [np.zeros((n, 2)) for _ in range(3)]

    def pose(b, i, x, v, pan=0.):
        k = (int(i * pas * SR) + np.arange(len(x))) % n
        np.add.at(b[:, 0], k, x * v * np.sqrt(1 - pan)); np.add.at(b[:, 1], k, x * v * np.sqrt(1 + pan))
    for m, ac in enumerate(acc):
        o = m * temps; d = temps * pas
        for j, k in enumerate(ac):
            x = scie(hz(ton + k), d * 1.5, 5, .006, m * 9 + j); t = t_(d * 1.5)
            pose(c[0], o, filtre(x, 100, 620) * np.sin(np.pi * t / t[-1]) ** .8, .13, (-1) ** j * .5)
            pose(c[1], o, corde(hz(ton + k + (12 if j else 0)), d * 1.12, m * 5 + j), .055, (-1) ** j * .6)
            if j:
                pose(c[2], o, choeur(hz(ton + k + 12), d * 1.15, m * 7 + j, "ou" if m % 2 else "o"), .075, (-1) ** j * .5)
        pose(c[0], o, piano(hz(ton + ac[0] - 12), 4.5, 1.6), .34, -.2)
        pose(c[1], o, np.sin(2 * np.pi * hz(ton + ac[0] - 12) * t_(d)) * np.minimum(1, t_(d) / .08) * np.minimum(1, (d - t_(d)) / .4), .22)
        for i in range(temps * 2):                            # arpège souple
            if i and r.random() < .80:
                k = ac[(i * 2 + m) % len(ac)] + (12 if i % 3 == 0 else 0)
                pose(c[0], o + i / 2 + r.uniform(0, .02), piano(hz(ton + k), 2.6), .13 * r.uniform(.7, 1.1), r.uniform(-.4, .4))
            k = ac[(i * 3 + 1) % len(ac)] + 24
            y = t_(.9); pose(c[2], o + i / 2, np.sin(2 * np.pi * hz(ton + k) * y + 1.5 * np.sin(4 * np.pi * hz(ton + k) * y) * np.exp(-y / .1)) * np.exp(-y / .28), .045, .7 * (-1) ** i)
        for i in range(temps):
            y = t_(.25); pose(c[1], o + i, np.sin(2 * np.pi * (46 * y + 3 * (1 - np.exp(-y * 40)))) * np.exp(-y / .08), .20 if i == 0 else .09)
    for o, k, d in mel:
        pose(c[0], o, piano(hz(ton + k + 12), max(2.2, d * pas * 1.6), 1.3), .34, .1)
        pose(c[2], o, corde(hz(ton + k + 12), max(.5, d * pas), o), .10, -.1)
    for i, (q, ha) in enumerate(((.42, 4200), (.38, 5000), (.5, 6000))):
        t = t_(5.0); y = np.zeros_like(c[i])
        for z in (0, 1):
            ir = np.zeros(n); ir[:len(t)] = filtre(bruit(len(t), g + z), 180, ha) * np.exp(-t / 1.15); y[:, z] = np.fft.irfft(np.fft.rfft(c[i][:, z]) * np.fft.rfft(ir), n)
        c[i] = c[i] * (1 - q) + y * np.abs(c[i]).max() / np.abs(y).max() * q
        p = np.percentile(np.abs(c[i]), 99.9); c[i] = np.tanh(c[i] / p * .8) * (.62, .55, .50)[i]
        ogg(c[i], f"{nom}_{i + 1}")


# le motif de la baleine : quatre notes descendantes (mi, ré, si, la) que l'on retrouve partout
MOTIF = [(0, 16, 2), (2, 14, 1), (3, 11, 1), (4, 9, 4)]


def suite(*blocs):
    return [(o + a, k + tr, d) for o, tr in blocs for a, k, d in MOTIF]


LENTS = [
    ("baie", 66, 48, [[0, 7, 12, 16], [-3, 4, 9, 12], [-7, 0, 5, 9], [-5, 2, 7, 11], [0, 7, 11, 16], [-3, 4, 7, 12], [-10, 2, 5, 9], [-5, 2, 5, 11]], suite((0, 0), (8, 0), (16, -2), (24, 0)), 3, 4),
    ("nuit", 54, 45, [[0, 7, 10, 15], [-4, 3, 8, 12], [-9, 3, 7, 10], [-2, 5, 10, 14], [0, 7, 14, 15], [-4, 3, 7, 12], [-7, 0, 5, 8], [-5, 2, 7, 12]], [(0, 19, 3), (6, 15, 2), (12, 14, 4), (20, 12, 2), (24, 19, 3)], 8, 4),
    ("ocean", 60, 40, [[0, 7, 12, 16, 19], [2, 9, 14, 17, 21], [-3, 4, 9, 16, 19], [-7, 5, 9, 12, 16], [0, 7, 12, 16, 23], [-5, 7, 11, 14, 19], [-7, 5, 9, 14, 16], [-5, 2, 7, 12, 17]], suite((0, 0), (8, 3), (16, 5), (24, 7)), 21, 4),
]


def radio_odette(_=0):
    """Une valse de vieux poste : accordéon, contrebasse, balais, et le vinyle qui craque."""
    bpm = 104; pas = 60 / bpm; acc = [[0, 4, 7], [9, 12, 16], [2, 5, 9], [7, 11, 14], [0, 4, 7], [4, 7, 11], [5, 9, 12], [7, 11, 14], [5, 9, 12], [5, 8, 12], [4, 7, 12], [9, 13, 16], [2, 5, 9], [7, 11, 17], [0, 4, 7], [0, 4, 7]] * 2
    mel = [19, 21, 19, 16, 14, 12, 14, 17, 21, 19, 17, 14, 16, None, 14, 12, 19, None, 21, 24, 23, 21, 19, None, 21, 20, 21, 19, 16, 12, 13, 16, 21, 17, 14, 17, 14, 17, 23, 19, 12, None, None, 12, None, None]
    n = int(len(acc) * 3 * pas * SR); b = np.zeros(n)

    def pose(i, x, v):
        np.add.at(b, (int(i * pas * SR) + np.arange(len(x))) % n, x * v)

    def acco(f, d):
        t = t_(d); x = sum(np.sign(np.sin(2 * np.pi * f * k * t)) * a for k, a in ((1, 1), (1.006, .9), (.5, .4)))
        return filtre(x, 200, 2600) * np.minimum(1, t / .05) * np.minimum(1, (d - t) / .06) * (1 + .12 * np.sin(2 * np.pi * 6 * t))
    for m, ac in enumerate(acc):
        pose(m * 3, piano(hz(36 + ac[0] % 12), 1.2, .5), .9)
        for q in (1, 2):
            for k in ac:
                pose(m * 3 + q, piano(hz(60 + k % 12), .6, .3), .16)
            y = t_(.12); pose(m * 3 + q, filtre(bruit(len(y), 2), 3000, 9000) * np.exp(-y / .03), .10)
    for i, k in enumerate(mel * 2):
        if k is not None:
            pose(i, acco(hz(60 + k), pas * (1.9 if mel[(i + 1) % len(mel)] is None else .95)), .20)
    r = np.random.default_rng(3); cr = np.zeros(n); cr[r.integers(0, n, 260)] = r.uniform(-1, 1, 260)
    b = np.tanh(filtre(b, 260, 3400, True) / np.abs(b).max() * 2.2) + filtre(cr, 800, 6000, True) * .5 + filtre(bruit(n, 9), 1500, 5000, True) * .010
    ogg(np.stack([b, b], 1) / np.abs(b).max() * .6, "radio_valse")


def fait(a):
    a[0](*a[1:])


if __name__ == "__main__":
    q = sys.argv[1] if len(sys.argv) > 1 else "tout"
    l = []
    if q in ("tout", "base"):
        l += [(B.sons,)] + [(B.morceau, m) for m in B.MORCEAUX]
    if q in ("tout", "voix"): l.append((voix,))
    if q in ("tout", "armes"): l.append((armes,))
    if q in ("tout", "ambiances"): l.append((ambiances,))
    if q in ("tout", "musique"): l += [(lent, x) for x in LENTS] + [(radio_odette,)]
    with Pool(4) as p:
        p.map(fait, l, 1)
