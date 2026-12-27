"""Les habitants : où l'on croise quelqu'un. Écrit assets/monde/habitants.bin (x, y, z, genre, cap, longueur de marche, seuil) en float32.
genre 0 : marche le long d'une route, 1 : debout, 2 : assis, 3 : au travail (penché sur la terre).
seuil : part de l'histoire qu'il faut avoir rétablie pour qu'il soit revenu (0 : là dès le début). y = -1000 : posé sur le relief.
À relancer après correze.py et biomes.py."""
import gzip
import json
import math
from pathlib import Path

import numpy as np

ICI = Path(__file__).resolve().parent
A = ICI.parent.parent / "assets/monde"
N, NZ, PAS, DEMI, NORD = 2048, 3520, 3.0, 3072.0, 4416.0
H = np.fromfile(A / "hauteur.bin", np.float32).reshape(NZ, N)
MK = None
al = np.random.default_rng(52)


def sol(x, z):
    return float(H[int(np.clip((z + DEMI + NORD) / PAS, 0, NZ - 1)), int(np.clip((x + DEMI) / PAS, 0, N - 1))])


def long_de(pts, pas, genre_marche=.7):
    """Des points tous les « pas » mètres le long d'une ligne, avec le cap de la ligne."""
    p = np.asarray(pts, float)
    if len(p) < 2:
        return
    d = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    if d[-1] < 40:
        return
    for s in np.arange(al.uniform(15, pas), d[-1] - 15, pas * al.uniform(.7, 1.3)):
        i = int(np.searchsorted(d, s)) - 1
        i = min(max(i, 0), len(p) - 2)
        t = (s - d[i]) / max(d[i + 1] - d[i], 1e-6)
        q = p[i] + (p[i + 1] - p[i]) * t
        u = (p[i + 1] - p[i]) / max(np.hypot(*(p[i + 1] - p[i])), 1e-6)
        cote = np.array([-u[1], u[0]]) * al.choice([-1, 1])
        marche = al.random() < genre_marche
        yield q, u, cote, marche, min(s, d[-1] - s)


def main():
    out = []
    # Corrèze : les vraies voies
    D = json.load(gzip.open(ICI / "correze/plan.json.gz", "rt"))
    for v in D["voies"]:
        if v["c"] == "rail":
            continue
        for q, u, cote, marche, marge in long_de(v["p"], 170):
            if not (-DEMI + 20 < q[0] < DEMI - 20 and -DEMI - NORD + 20 < q[1] < -DEMI - 30):
                continue
            if marche:
                q2 = q + cote * 1.2
                out.append([q2[0], -1000, q2[1], 0, math.atan2(u[0], u[1]), min(28.0, marge - 4), al.random()])
            else:
                q2 = q + cote * 3.4
                out.append([q2[0], -1000, q2[1], al.choice([1, 1, 2, 3]), math.atan2(-cote[0], -cote[1]), 0, al.random()])
    nc = len(out)
    # la baie : les routes entre les quartiers (sauf ce qui passe en viaduc)
    R = json.load(open(A / "routes.json"))
    for nom, pts in R.items():
        p = np.array(pts)
        for q, u, cote, marche, marge in long_de(p[:, [0, 2]], 190):
            i = int(np.argmin(np.hypot(p[:, 0] - q[0], p[:, 2] - q[1])))
            if abs(p[i, 1] - sol(q[0], q[1])) > .8 or not (abs(q[0]) < DEMI - 20 and abs(q[1]) < DEMI - 20):
                continue
            q2 = q + cote * (3.0 if marche else 5.0)
            if abs(sol(q2[0], q2[1]) - sol(q[0], q[1])) > 1.0:
                continue
            out.append([q2[0], -1000, q2[1], 0 if marche else al.choice([1, 2]), math.atan2(u[0], u[1]) if marche else math.atan2(-cote[0], -cote[1]), min(26.0, marge - 4) if marche else 0, al.random()])
    nr = len(out) - nc
    # les placettes de la ville : on s'y assoit, on y attend
    P = json.load(open(A / "plan.json"))
    for k, v in P["places"].items():
        for j in range(int(al.integers(1, 3))):
            a = al.uniform(0, math.tau)
            r = al.uniform(1.5, 4.0)
            out.append([v[0] + math.cos(a) * r, v[1] + .05, v[2] + math.sin(a) * r, al.choice([1, 2, 2]), a + math.pi + al.normal(0, .5), 0, al.random()])
    # la campagne : quelqu'un travaille dans chaque pays de cultures, de vergers, de vignes, de lavandes
    Z = json.load(open(A / "zones.json"))
    B = json.load(open(A / "biomes.json")) if (A / "biomes.json").exists() else {}
    for k, z in Z.items():
        if not k.startswith("pays"):
            continue
        for j in range(3):
            a = al.uniform(0, math.tau)
            r = al.uniform(20, min(180.0, z["r"] * .5))
            x, zz = z["c"][0] + math.cos(a) * r, z["c"][1] + math.sin(a) * r
            if sol(x, zz) < 1.5 or abs(sol(x + 3, zz) - sol(x - 3, zz)) > 2.2:
                continue
            out.append([x, -1000, zz, al.choice([3, 3, 1]), al.uniform(0, math.tau), 0, al.random()])
    for h in out:
        if al.random() < .35:
            h[6] = 0.0                                                            # un tiers des habitants ne sont jamais partis
    # les foyers de la reconstruction : campements, chantiers, potagers, marchés, chacun avec ses gens
    from PIL import Image
    Image.MAX_IMAGE_PIXELS = None
    libre = np.asarray(Image.open(A / "masques.png"))[..., 3] > 250           # ni bâti, ni route, ni eau

    def terrain_plat(x, z, r=40):
        """Le point libre et plat le plus proche de (x, z), ou None."""
        for k in range(60):
            a, d = al.uniform(0, math.tau), al.uniform(0, r) * (k / 60) ** .5 + 6
            qx, qz = x + math.cos(a) * d, z + math.sin(a) * d
            i, j = int((qx + DEMI) / PAS), int((qz + DEMI + NORD) / PAS)
            if not (3 < i < N - 3 and 3 < j < NZ - 3) or not libre[j - 2:j + 3, i - 2:i + 3].all():
                continue
            h = H[j - 2:j + 3, i - 2:i + 3]
            if h.min() > 1.5 and h.max() - h.min() < 1.1:
                return qx, qz
        return None

    foyers = []
    centres = [(v[0], v[2], int(al.choice([0, 3, 3, 1]))) for v in list(P["places"].values())[::2]]
    centres += [(l[1], l[2], int(al.choice([2, 1, 0]))) for l in json.load(open(A / "correze.json"))["lieux"]]
    centres += [(z["c"][0], z["c"][1], int(al.choice([2, 0, 2]))) for k, z in Z.items() if k.startswith("pays") or k.startswith("hameau")]
    for x, z, g in centres:
        q = terrain_plat(x, z, 30 if g == 3 else 70)
        if q is None:
            continue
        cap = al.uniform(0, math.tau)
        seuil = 0.0 if al.random() < .4 else al.random()
        foyers.append([q[0], q[1], g, cap, seuil, al.integers(1 << 20)])
        for j in range(int(al.integers(2, 5))):                                  # ses gens, tournés vers le centre
            a, d = al.uniform(0, math.tau), al.uniform(2.2, 5.5)
            out.append([q[0] + math.cos(a) * d, -1000, q[1] + math.sin(a) * d, [2, 3, 3, 1][g] if al.random() < .6 else al.choice([1, 2, 3]), math.atan2(-math.cos(a), -math.sin(a)), 0, seuil])
    np.array(foyers, np.float32).tofile(A / "foyers.bin")
    print("foyers", len(foyers), {n: sum(1 for f in foyers if f[2] == i) for i, n in enumerate(["campements", "chantiers", "potagers", "marchés"])})
    o = np.array(out, np.float32)
    o.tofile(A / "habitants.bin")
    print("habitants", len(o), ": Corrèze", nc, "routes de la baie", nr, "placettes et campagne", len(o) - nc - nr, "; marcheurs", int((o[:, 3] == 0).sum()))


main()
