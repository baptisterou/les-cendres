"""Bruitages du mode Élan. python3 tools/gen_sons_elan.py (numpy)."""
import os, wave
import numpy as np
R = 44100
rng = np.random.default_rng(3)
t = lambda d: np.arange(int(R * d)) / R
def ecrire(nom, x, pic=.8):
    x = x / np.abs(x).max() * pic
    x[-200:] *= np.linspace(1, 0, 200)
    with wave.open(os.path.join(os.path.dirname(__file__), "..", "assets", "sfx", nom + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(R); w.writeframes((x * 32767).astype("<i2").tobytes())
def souffle(d, bas, haut):
    X = np.fft.rfft(rng.standard_normal(int(R * d))); f = np.fft.rfftfreq(int(R * d), 1 / R)
    return np.fft.irfft(X / (1 + (bas / np.maximum(f, 1)) ** 4) / (1 + (f / haut) ** 4), int(R * d))
glisse = lambda f: np.sin(2 * np.pi * np.cumsum(f) / R)
x = t(.35); ecrire("perle", (np.sin(2 * np.pi * 1046 * x) + .35 * np.sin(2 * np.pi * 2093 * x) + .15 * np.sin(2 * np.pi * 3140 * x)) * np.exp(-x * 13) * (1 - np.exp(-x * 900)), .6)
x = t(.32); b = souffle(.32, 400, 2600); ecrire("bond", (b / np.abs(b).max() * .6 + .5 * glisse(230 + 900 * x)) * np.sin(np.pi * np.minimum(x / .32, 1) ** .5) ** 1.5, .7)
x = t(.28); ecrire("bulle", glisse(300 + 900 * np.exp(-((x - .1) / .06) ** 2) + 600 * x) * np.exp(-x * 12) * (1 - np.exp(-x * 500)), .7)
x = t(.4); ecrire("pique", (glisse(720 - 1200 * x) + .5 * np.sign(glisse(360 - 600 * x))) * np.exp(-x * 10), .55)
x = t(1.1); ecrire("lanterne", sum(np.where(x > d, np.sin(2 * np.pi * f * (x - d)) * np.exp(-(x - d).clip(0) * 5), 0) for d, f in [(0, 523), (.1, 659), (.2, 784)]), .6)
