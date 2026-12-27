#!/usr/bin/env python3
"""Textures propres à la version PC : normales du relief, bruit 3D des nuages, vagues, lune.
Usage : python3 pc/tools/monde/textures.py"""
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

R = Path(__file__).resolve().parent.parent.parent / "assets"


def normales():
    N = 2048
    h = np.fromfile(R / "monde/hauteur.bin", np.float32).reshape(N, N)
    gz, gx = np.gradient(h, 3.0)
    l = 1 / np.sqrt(1 + gx * gx + gz * gz)
    np.stack([-gx * l, -gz * l], -1).astype(np.float16).tofile(R / "monde/normale.bin")


def spectre(n, g, beta, bas, haut):
    r = np.random.default_rng(g)
    f = np.fft.rfftn(r.standard_normal((n, n, n)).astype(np.float32))
    a = np.fft.fftfreq(n, 1 / n)
    d = np.sqrt(a[:, None, None] ** 2 + a[None, :, None] ** 2 + np.fft.rfftfreq(n, 1 / n)[None, None] ** 2)
    v = np.fft.irfftn(f * np.where((d >= bas) & (d <= haut), 1 / np.maximum(d, 1) ** beta, 0), s=(n, n, n))
    return np.clip(v / v.std() * .2 + .5, 0, 1)


def worley(n, k, g):
    p = np.random.default_rng(g).random((k, 3))
    a = (np.arange(n) + .5) / n
    q = np.stack(np.meshgrid(a, a, a, indexing="ij"), -1).reshape(-1, 3)
    d = cKDTree(p, boxsize=1).query(q)[0].reshape(n, n, n)
    return np.clip(1 - d * k ** (1 / 3) / 1.05, 0, 1)


def nuages():
    n = 96
    w = worley(n, 60, 1) * .6 + worley(n, 420, 2) * .27 + worley(n, 2600, 3) * .13
    s = spectre(n, 4, 1.7, 1, 40)
    forme = np.clip((s * .62 + w * .55 - .12), 0, 1)
    detail = worley(n, 900, 5) * .6 + worley(n, 6000, 6) * .4
    v = np.stack([forme, detail], -1)
    v = (np.clip((v - v.min((0, 1, 2))) / (np.ptp(v, axis=(0, 1, 2))), 0, 1) * 255).astype(np.uint8)
    v.tofile(R / "monde/nuages.bin")


def vagues():
    """Normales et écume d'une mer raccordable (deux spectres directionnels)."""
    n = 512
    r = np.random.default_rng(8)
    kx = np.fft.fftfreq(n, 1 / n)[None]; ky = np.fft.fftfreq(n, 1 / n)[:, None]
    k = np.hypot(kx, ky) + 1e-6
    dirv = np.abs((kx * .8 + ky * .6) / k) ** 1.5 + .22
    a = np.where((k > 2) & (k < 170), dirv / k ** 1.75, 0)
    h = np.real(np.fft.ifft2(np.fft.fft2(r.standard_normal((n, n))) * a))
    h /= h.std()
    gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)); gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0))
    s = 1 / max(gx.std(), gy.std()) * .22
    im = np.stack([gx * s * .5 + .5, gy * s * .5 + .5, np.clip(h * .16 + .5, 0, 1)], -1)
    Image.fromarray((np.clip(im, 0, 1) * 255).astype(np.uint8)).save(R / "matieres/vagues.png")


def ecume():
    n = 512
    a = (np.arange(n) + .5) / n
    q = np.stack(np.meshgrid(a, a, indexing="ij"), -1).reshape(-1, 2)
    v = np.zeros((n, n))
    for k, w, g in ((90, .6, 1), (420, .4, 2)):
        d, _ = cKDTree(np.random.default_rng(g).random((k, 2)), boxsize=1).query(q, k=2)
        v += w * np.clip(1 - (d[:, 1] - d[:, 0]) * k ** .5 * 3.2, 0, 1).reshape(n, n)
    v = gaussian_filter(v, .7, mode="wrap")
    Image.fromarray((np.clip(v, 0, 1) * 255).astype(np.uint8)).save(R / "matieres/ecume.png")


if __name__ == "__main__":
    normales(); nuages(); vagues(); ecume()
