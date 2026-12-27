#!/usr/bin/env python3
"""Synthétise tous les sons et les musiques (trois couches par carte, calées à 172 bpm). python3 tools/gen_sons.py [sons|musique]"""
import subprocess
import sys
from multiprocessing import Pool
from pathlib import Path
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, lfilter, sosfilt

A = Path(__file__).resolve().parent.parent / "assets"
SR = 44100


def ecris(nom, x, pic=.85):
    x = np.asarray(x, float)
    x = x / (np.abs(x).max() + 1e-9) * pic
    wavfile.write(A / "sfx" / f"{nom}.wav", SR, (x * 32767).astype(np.int16))


def t_(d):
    return np.arange(int(SR * d)) / SR


def bruit(n, g=0):
    return np.random.default_rng(g).standard_normal(n)


def filtre(x, bas=None, haut=None, circ=False):
    """Passe-bande doux par FFT (circulaire : les boucles restent raccordées)."""
    n = len(x) if circ else len(x) + SR // 4
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.ones_like(f)
    if haut:
        g /= np.sqrt(1 + (f / haut) ** 6)
    if bas:
        g *= 1 / np.sqrt(1 + (bas / np.maximum(f, 1e-3)) ** 6)
    return np.fft.irfft(np.fft.rfft(x, n) * g, n)[:len(x)]


def env(t, a, d):
    return np.minimum(1, t / a) * np.exp(-np.maximum(0, t - a) / d)


def reverb(x, d=1.2, g=9, mix=.35, clair=5000):
    t = t_(d * 2)
    ir = filtre(bruit(len(t), g) * np.exp(-t / d * 3.2), 150, clair)
    n = len(x) + len(ir)
    y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(ir, n), n)
    y = y / (np.abs(y).max() + 1e-9) * np.abs(x).max()
    x = np.pad(x, (0, len(ir)))
    return x * (1 - mix) + y * mix


def sons():
    # moteurs : quatre hélices désaccordées, en boucle parfaite de 2 s
    t = t_(2.0)
    m = np.zeros_like(t)
    for f, p in ((210, 0), (213.5, 1), (207, 2), (216, 3)):
        w = 2 * np.pi * f * t + .02 * np.sin(2 * np.pi * 3 * t + p)
        for k, a in ((1, 1), (2, .7), (3, .55), (4, .22), (5, .3), (7, .14), (9, .09)):
            m += a * np.sin(w * k + p * k)
    m = m * (1 + .10 * np.sin(2 * np.pi * 7 * t)) + filtre(bruit(len(t), 1), 700, 5000, True) * 2.2
    ecris("moteur", m, .7)
    s = sum(np.sin(2 * np.pi * f * t + np.sin(2 * np.pi * 2 * t) * .3) * a for f, a in ((1890, 1), (1932, .8), (2841, .35), (3780, .3)))
    ecris("sifflement", s + filtre(bruit(len(t), 2), 2500, 9000, True) * .5, .5)
    t = t_(4.0)
    ecris("vent", filtre(bruit(len(t), 3), 150, 1300, True) * (1 + .35 * np.sin(2 * np.pi * .5 * t)), .8)
    ecris("frole", filtre(bruit(len(t), 4), 900, 6000, True) * (1 + .3 * np.sin(2 * np.pi * 11 * t)), .7)
    ecris("parasite", filtre(bruit(SR, 5), 800, 9000, True) * (np.repeat(np.random.default_rng(1).random(100), SR // 100) > .35), .5)
    t = t_(1.1)
    ecris("turbo", filtre(bruit(len(t), 6), 200, 4200) * env(t, .05, .30) + np.sin(2 * np.pi * (90 * t + 190 * t ** 2)) * env(t, .04, .35) * .8)
    # chocs
    for i in range(3):
        t = t_(.5)
        x = filtre(bruit(len(t), 10 + i), 100, 3500) * env(t, .001, .035) * 1.5
        for f in (412, 933, 1571, 2688):
            x += np.sin(2 * np.pi * f * (1 + i * .07) * t) * env(t, .001, .07 / (f / 900)) * .35
        ecris(f"choc{i}", x)
    t = t_(1.3)
    x = filtre(bruit(len(t), 20), 60, 2600) * env(t, .001, .12) * 2 + np.sin(2 * np.pi * 62 * t * np.exp(-t)) * env(t, .002, .2)
    for k in range(9):
        o = int(SR * (.06 + k * .075)); y = t_(.12)
        x[o:o + len(y)] += np.sin(2 * np.pi * (700 + 370 * (k * 7 % 5)) * y) * env(y, .001, .025) * .5
    ecris("crash", reverb(x, .6))
    for i in range(2):
        r = np.random.default_rng(30 + i); t = t_(1.5)
        x = filtre(bruit(len(t), 31 + i), 2500, 12000) * env(t, .001, .07) * 1.4
        for _ in range(70):
            o = int(SR * abs(r.normal(0, .3)) % (len(t) - SR // 5)); y = t_(.18)
            x[o:o + len(y)] += np.sin(2 * np.pi * r.uniform(2200, 9500) * y) * env(y, .0008, r.uniform(.01, .05)) * r.uniform(.05, .4)
        ecris(f"verre{i}", reverb(x, .5, mix=.2))
    # récompenses
    def cloche(f, d=.35, t=None, h=((1, 1), (2.01, .5), (3.02, .22), (5.4, .1))):
        t = t_(d * 3) if t is None else t
        return sum(np.sin(2 * np.pi * f * k * t) * a * np.exp(-t / d * (1 + k * .5)) for k, a in h) * np.minimum(1, t / .002)
    ecris("figure", cloche(880, .12) + .4 * filtre(bruit(int(SR * .36), 40), 3000, 9000) * np.exp(-t_(.36) / .012))
    x = np.zeros(int(SR * .9)); c = cloche(1318, .22)
    for k, f in enumerate((784, 1174.7, 1568)):
        y = cloche(f, .2); o = int(k * .05 * SR); x[o:o + len(y)] += y[:len(x) - o]
    ecris("porte", reverb(x, .5, mix=.25))
    x = np.zeros(int(SR * 1.3))
    for k, f in enumerate((523.3, 659.3, 784, 1046.5, 1318.5)):
        y = cloche(f, .25); o = int(k * .045 * SR); x[o:o + len(y)] += y[:len(x) - o]
    ecris("banque", reverb(x, .7, mix=.3))
    t = t_(.7)
    ecris("perdu", np.sign(np.sin(2 * np.pi * (240 * t - 150 * t ** 2))) * env(t, .005, .16) * .5 + filtre(bruit(len(t), 41), 100, 900) * env(t, .002, .1))
    t = t_(.5)
    ecris("cellule", np.sin(2 * np.pi * (520 * t + 900 * t ** 2)) * env(t, .005, .12) + cloche(1760, .1, t) * .5)
    t = t_(1.6)
    x = sum(np.sin(2 * np.pi * f * t * (1 + .004 * k)) for k, f in enumerate((220, 330, 440, 660, 880))) * env(t, .25, .5) * .4 + filtre(bruit(len(t), 42), 400, 8000) * np.minimum(1, t / .5) ** 2 * (t < .5) * .7
    x += np.sin(2 * np.pi * 52 * t) * env(np.maximum(0, t - .5), .002, .35) * (t > .5) * 1.4
    ecris("flow", reverb(x, .9, mix=.3))
    t = t_(.8)
    ecris("flow_fin", np.sin(2 * np.pi * (520 * t - 260 * t ** 2)) * env(t, .02, .25))
    t = t_(.07); ecris("clic", np.sin(2 * np.pi * 1500 * t) * env(t, .001, .012), .5)
    t = t_(.16); ecris("alarme", np.sign(np.sin(2 * np.pi * 1240 * t)) * env(t, .002, .09), .35)
    t = t_(.22); ecris("compte", np.sin(2 * np.pi * 660 * t) * env(t, .002, .07) + .4 * np.sin(2 * np.pi * 1320 * t) * env(t, .002, .05), .6)
    t = t_(.8); ecris("depart", (np.sin(2 * np.pi * 1320 * t) + .5 * np.sin(2 * np.pi * 1980 * t)) * env(t, .002, .22), .7)
    t = t_(1.0); ecris("balise", reverb(np.sin(2 * np.pi * 1046 * t) * env(t, .003, .06) + np.sin(2 * np.pi * 1568 * t) * env(np.maximum(0, t - .12), .003, .07) * (t > .12), .8, mix=.4), .6)
    t = t_(1.8); x = np.zeros_like(t)
    for k in range(9):
        o = int(SR * k * .13); y = t_(.1); x[o:o + len(y)] += np.sin(2 * np.pi * (900 + 330 * (k * 5 % 7)) * y) * env(y, .002, .04)
    ecris("echo", reverb(filtre(x + filtre(bruit(len(t), 43), 500, 3000) * .06, 300, 3500), .8, mix=.3), .7)
    # le traqueur : grondement menaçant en boucle
    t = t_(2.0)
    x = sum(np.sign(np.sin(2 * np.pi * f * t)) * a for f, a in ((92, 1), (93.5, 1), (139, .5), (186, .4)))
    ecris("traqueur", filtre(x, 40, 1400, True) * (1 + .5 * np.sin(2 * np.pi * 12 * t)), .7)
    t = t_(.9); ecris("tir", np.sin(2 * np.pi * (1400 * t * np.exp(-t * 3))) * env(t, .002, .12) + filtre(bruit(len(t), 45), 500, 7000) * env(t, .001, .05), .7)
    t = t_(2.2); ecris("grondement", filtre(bruit(len(t), 46), 25, 240) * env(t, .15, .7) + filtre(bruit(len(t), 47), 300, 1800) * env(t, .3, .4) * .25)
    r = np.random.default_rng(50); t = t_(1.4); x = np.zeros_like(t)
    for _ in range(34):
        o = int(SR * r.uniform(0, 1.15)); y = t_(.07); x[o:o + len(y)] += filtre(bruit(len(y), r.integers(999)), 400, 3200) * env(y, .008, .018) * (1 - o / len(t))
    ecris("envol", reverb(x, .6, mix=.3), .6)
    for i in range(2):
        t = t_(.25); ecris(f"goutte{i}", reverb(np.sin(2 * np.pi * (900 + 500 * i) * t * (1 + t * 3)) * env(t, .001, .02), 1.6, mix=.55), .5)
    r = np.random.default_rng(60); t = t_(2.0); f = 170 + 90 * filtre(bruit(len(t), 61), 1, 7) / .02 * .02
    x = np.sin(2 * np.pi * np.cumsum(f) / SR * 3 + 4 * np.sin(2 * np.pi * np.cumsum(f) / SR)) * env(t, .3, .6)
    ecris("grince", reverb(filtre(x, 200, 3000), 1.4, mix=.5), .4)
    # ambiances de 12 s
    t = t_(12.0); r = np.random.default_rng(70)
    x = filtre(bruit(len(t), 71), 120, 700, True) * (1 + .5 * np.sin(2 * np.pi * t / 6)) * .5 + filtre(bruit(len(t), 72), 2500, 7000, True) * .06
    for _ in range(26):
        o = r.integers(len(t)); f0 = r.uniform(2300, 4600); y = t_(r.uniform(.05, .12))
        for k in range(r.integers(2, 6)):
            s = np.sin(2 * np.pi * (f0 * y + r.uniform(-9000, 9000) * y ** 2)) * np.sin(np.pi * y / y[-1]) ** 2 * r.uniform(.03, .14)
            i = (o + int(k * SR * .13) + np.arange(len(y))) % len(t); x[i] += s
    amb(x, "amb_foret")
    x = filtre(bruit(len(t), 73), 40, 260, True) * 1.2 + sum(np.sin(2 * np.pi * f * t) * a for f, a in ((50, .35), (100, .25), (150, .1), (300, .04))) * (1 + .2 * np.sin(2 * np.pi * t / 4))
    for _ in range(7):
        o = r.integers(len(t)); y = t_(2.0); f0 = r.uniform(180, 420)
        s = sum(np.sin(2 * np.pi * f0 * k * y) * a for k, a in ((1, 1), (2.76, .5), (5.4, .3))) * np.exp(-y / .5) * .12
        i = (o + np.arange(len(y))) % len(t); x[i] += s
    amb(x, "amb_usine")
    x = filtre(bruit(len(t), 74), 900, 7000, True) * .30 + filtre(bruit(len(t), 75), 60, 300, True) * .7 + np.sin(2 * np.pi * 60 * t) * .12 + np.sin(2 * np.pi * 120 * t) * .08 * (1 + np.sign(np.sin(2 * np.pi * t * 1.5)) * .5)
    for _ in range(50):
        o = r.integers(len(t)); y = t_(.12); s = np.sin(2 * np.pi * r.uniform(900, 2200) * y * (1 + y * 3)) * np.exp(-y / .015) * r.uniform(.05, .3)
        i = (o + np.arange(len(y))) % len(t); x[i] += s
    amb(x, "amb_pluie")


def amb(x, nom):
    x = np.asarray(x)
    st = np.stack([x, np.roll(x, 900) * .8 + np.roll(x, SR * 5) * .3], 1)
    ogg(st / np.abs(st).max() * .6, nom, "sfx", 3)


def ogg(st, nom, dos="music", q=4):
    f = f"/tmp/{nom}.wav"
    wavfile.write(f, SR, (np.clip(st, -1, 1) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f, "-c:a", "libvorbis", "-q:a", str(q), str(A / dos / f"{nom}.ogg")], check=True)


# ---------------------------------------------------------------- musique
BPM = 172
MESURES = 16
PAS = 60 / BPM / 4
N = int(round(MESURES * 16 * PAS * SR))


def pose(b, i, x, g=1.0, pan=0.0):
    k = (int(round(i * PAS * SR)) + np.arange(len(x))) % N
    np.add.at(b[:, 0], k, x * g * np.sqrt(.5 * (1 - pan)) * 1.414)
    np.add.at(b[:, 1], k, x * g * np.sqrt(.5 * (1 + pan)) * 1.414)


def hz(m):
    return 440 * 2 ** ((m - 69) / 12)


def scie(f, d, voix=5, det=.008, g=0):
    t = t_(d); r = np.random.default_rng(g); x = np.zeros_like(t)
    for k in range(voix):
        ff = f * (1 + det * (k - (voix - 1) / 2) / max(1, voix - 1) * 2)
        x += 2 * ((ff * t + r.random()) % 1) - 1
    return x / voix


def circ_reverb(b, d=2.2, mix=.4, g=3, haut=4500):
    t = t_(min(d * 2, 5)); y = np.zeros_like(b)
    for c in (0, 1):
        ir = np.zeros(N); ir[:len(t)] = filtre(bruit(len(t), g + c), 200, haut) * np.exp(-t / d * 3)
        y[:, c] = np.fft.irfft(np.fft.rfft(b[:, c]) * np.fft.rfft(ir), N)
    y *= np.abs(b).max() / (np.abs(y).max() + 1e-9)
    return b * (1 - mix) + y * mix


def f2(b, bas=None, haut=None):
    return np.stack([filtre(b[:, c], bas, haut, True) for c in (0, 1)], 1)


def morceau(a):
    nom, ton, acc, arp, g = a
    r = np.random.default_rng(g)
    # accords : quatre, quatre mesures chacun
    nappe = np.zeros((N, 2)); calme = np.zeros((N, 2)); batt = np.zeros((N, 2)); basse = np.zeros((N, 2)); haut = np.zeros((N, 2))
    dur = 64 * PAS
    for k, ac in enumerate(acc):
        for j, n in enumerate(ac):
            x = scie(hz(ton + n), dur * 1.08, 7, .011, k * 9 + j)
            t = t_(dur * 1.08)
            x *= np.minimum(1, t / .7) * np.minimum(1, (t[-1] - t) / .5)
            pose(nappe, k * 64, x, .22, (-1) ** j * .5)
    lfo = .5 + .5 * np.sin(2 * np.pi * np.arange(N) / N * 4)
    nappe = f2(nappe, 160, 700) * (1 - lfo[:, None] * .5) + f2(nappe, 200, 2200) * lfo[:, None] * .45
    # notes de piano lointain sur la couche calme
    for i in range(0, 256, 8):
        ac = acc[i // 64]
        if r.random() < .62:
            n = ac[r.integers(len(ac))] + 12 * r.integers(1, 3)
            t = t_(1.6); f = hz(ton + n)
            x = sum(np.sin(2 * np.pi * f * h * t) * w * np.exp(-t * (1.6 + h * 1.4)) for h, w in ((1, 1), (2, .4), (3, .2), (4.02, .1)))
            pose(calme, i + (3 if r.random() < .3 else 0), x * np.minimum(1, t / .003), .30, r.uniform(-.6, .6))
    calme = circ_reverb(calme, 3.0, .5, g)
    pouls = np.zeros((N, 2))  # battement sourd, déjà pressé
    t = t_(.22); kd = np.sin(2 * np.pi * (48 * t + 9 * (1 - np.exp(-t * 40)))) * np.exp(-t / .07)
    for m in range(MESURES * 2):
        pose(pouls, m * 8, kd, .5)
        for h in range(4):
            y = t_(.03); pose(pouls, m * 8 + h * 2 + 1, filtre(bruit(len(y), h), 6000, 14000) * np.exp(-y / .008), .10, .4 * (-1) ** h)
    base = nappe + calme + pouls
    # couche 2 : batterie drum and bass et basse
    t = t_(.32); kick = np.tanh(2.2 * np.sin(2 * np.pi * (52 * t + 7.5 * (1 - np.exp(-t * 34)))) * np.exp(-t / .10)) + filtre(bruit(len(t), 1), 2000, 9000) * np.exp(-t / .003) * .4
    t = t_(.30); sn = np.sin(2 * np.pi * (188 * t + 3 * (1 - np.exp(-t * 50)))) * np.exp(-t / .055) * .8 + filtre(bruit(len(t), 2), 900, 9500) * np.exp(-t / .075) * 1.0
    sn = np.tanh(sn * 1.8)
    t = t_(.05); hh = filtre(bruit(len(t), 3), 7000, 16000) * np.exp(-t / .012)
    t = t_(.28); ho = filtre(bruit(len(t), 4), 6500, 15000) * np.exp(-t / .09)
    t = t_(1.8); cy = filtre(bruit(len(t), 5), 4000, 15000) * np.exp(-t / .5)
    for m in range(MESURES):
        o = m * 16
        fin = m % 8 == 7
        for s in ([0, 10] if m % 2 == 0 else [0, 7, 10]):
            pose(batt, o + s, kick, .82)
        for s in (4, 12):
            pose(batt, o + s, sn, .62)
        for s, v in ((7, .12), (9, .16), (15, .14)):
            if r.random() < .7:
                pose(batt, o + s, sn, v)
        for s in range(16):
            v = .34 if s % 4 == 2 else (.2 if s % 2 == 0 else .11)
            pose(batt, o + s + (.12 if s % 2 else 0), hh, v * r.uniform(.8, 1.1), .25)
        pose(batt, o + 14, ho, .16, -.3)
        if fin:
            for s in range(8, 16):
                pose(batt, o + s, sn, .14 + .05 * (s - 8))
        if m % 8 == 0:
            pose(batt, o, cy, .34, .2)
    rythme = [(0, 3, 0), (3, 3, 0), (6, 2, 12), (8, 2, 0), (10, 4, 0), (14, 2, 7)]
    for m in range(MESURES):
        rac = ton + acc[m // 4][0] - 12
        while rac > 45:
            rac -= 12
        for s, l, dn in rythme:
            d = l * PAS * .96
            x = scie(hz(rac + dn), d, 4, .013, m * 7 + s) + .5 * scie(hz(rac + dn) * 1.005, d, 1)
            tt = t_(d)
            coup = 220 + 1500 * np.exp(-tt / .07) + 500 * (.5 + .5 * np.sin(2 * np.pi * tt * (6 if m % 2 else 4)))
            # passe-bas variable : mélange de trois versions filtrées
            a_, b_, c_ = filtre(x, None, 260), filtre(x, None, 800), filtre(x, None, 2400)
            w = np.clip((coup - 260) / 2140, 0, 1)
            x = a_ * (1 - np.minimum(1, w * 3)) + b_ * np.minimum(1, w * 3) * (1 - w) + c_ * w
            x = np.tanh(x * 2.4) * np.minimum(1, tt / .004) * np.minimum(1, (tt[-1] - tt) / .012)
            sub = np.sin(2 * np.pi * hz(rac + dn - (12 if hz(rac) > 60 else 0)) * tt) * np.minimum(1, tt / .005) * np.minimum(1, (tt[-1] - tt) / .012)
            pose(basse, m * 16 + s, x * .32 + sub * .42, .9)
    duck = np.ones(N)
    for m in range(MESURES):
        for s in ([0, 10] if m % 2 == 0 else [0, 7, 10]):
            i = (int((m * 16 + s) * PAS * SR) + np.arange(int(.14 * SR))) % N
            duck[i] = np.minimum(duck[i], np.linspace(.25, 1, len(i)))
    energie = batt + basse * duck[:, None]
    # couche 3 : arpège et accords hachés, quand le flow est plein
    for i in range(256):
        ac = acc[i // 64]
        k = arp[i % len(arp)]
        if k is None:
            continue
        n = ac[k % len(ac)] + 12 * (1 + k // len(ac)) + 12
        t = t_(.26); x = scie(hz(ton + n), .26, 3, .006, i) * np.exp(-t / .075)
        x = filtre(x, 300, 3800)
        pose(haut, i, x, .34, .35 * (-1) ** i)
        pose(haut, i + 3, x, .13, -.6 * (-1) ** i)
        pose(haut, i + 6, x, .06, .6 * (-1) ** i)
    for m in range(MESURES):
        for s in (0, 3, 6, 11):
            for j, n in enumerate(acc[m // 4]):
                t = t_(.2); x = filtre(scie(hz(ton + n + 12), .2, 5, .012, j), 250, 3200) * np.exp(-t / .07)
                pose(haut, m * 16 + s, x, .13, (-1) ** j * .4)
    haut = circ_reverb(haut, 1.6, .28, g + 5, 6000)
    lim = lambda b, p: np.tanh(b / (np.percentile(np.abs(b), 99.8) + 1e-9) * p)
    ogg(lim(base, .55) * .75, f"{nom}_1"); ogg(lim(energie, .95) * .8, f"{nom}_2"); ogg(lim(haut, .8) * .55, f"{nom}_3")


MORCEAUX = [
    ("sanatorium", 50, [[0, 7, 10, 14, 15], [-4, 3, 8, 12, 15], [3, 7, 10, 14, 17], [-2, 5, 10, 12, 17]], [0, 2, 4, 2, 5, 4, 2, 1], 11),
    ("centrale", 45, [[0, 7, 12, 15, 19], [1, 8, 13, 17, 20], [-4, 8, 12, 15, 20], [-2, 5, 10, 14, 17]], [0, None, 3, 0, 4, None, 5, 3, 0, 6, None, 3], 23),
    ("mirage", 53, [[0, 7, 10, 15, 19], [-5, 2, 7, 10, 14], [-4, 3, 7, 12, 15], [-7, 5, 8, 12, 15]], [4, 2, 5, 1, 6, 2, 4, 0, 5, 2, 7, 1, 4, 2, 5, None], 37),
]

if __name__ == "__main__":
    q = sys.argv[1] if len(sys.argv) > 1 else "tout"
    for d in ("sfx", "music"):
        (A / d).mkdir(exist_ok=True)
    if q != "musique":
        sons()
    if q != "sons":
        with Pool(3) as p:
            p.map(morceau, MORCEAUX)
