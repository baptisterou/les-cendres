"""Socle des modules : le kit du jeu mobile, étendu à 32 matières et à la grande planche, puis la cuisson de chaque module.

Un module est un objet posé autant de fois qu'on veut dans la baie. Il a un dedans (mobilier, affiché de près) et un dehors.
La cuisson calcule la part de ciel que reçoit chaque point (avec les rebonds) ; l'heure et le soleil s'ajoutent en jeu."""
import contextlib
import json
import math
import subprocess
import sys
import time
from pathlib import Path
import numpy as np
from PIL import Image

ICI = Path(__file__).resolve().parent
RACINE = ICI.parent.parent
sys.path.insert(0, str(RACINE.parent / "drone/tools/batir"))
import kit
from kit import Mat, Monde, MAT, ECHELLE, rect, breche, arche, creneaux, rot, rot_y, norme  # noqa: F401
Image.MAX_IMAGE_PIXELS = None

for i, (n, e) in enumerate(dict(tuiles=2.4, zinc=3.0, paves=2.2, pierre=3.0, crepi=5.0, sable=3.0, bois_peint=1.6, ardoise=2.6).items()):
    kit.NOMS.append(n)
    MAT[n] = 24 + i
    ECHELLE[n] = e
_pl = json.load(open(ICI / "planche.json"))
kit.PLANCHE.update(_pl["plan"])
ENSEIGNES = _pl["enseignes"]
SORTIE = Path("/tmp/pc/mod")
CREPI = 28                                             # teinté instance par instance


class Module(Monde):
    def __init__(self, graine=1):
        super().__init__(graine)
        self.maille = 400.0                            # pas de découpe : les modules sont petits
        self._dedans = []
        self.lumieres = []

    @contextlib.contextmanager
    def dedans(self):
        a = {c: getattr(self, c).n for c in "PDG"}
        yield
        self._dedans.append((a, {c: getattr(self, c).n for c in "PDG"}))

    def feu(self, p, coul, portee=14.0, force=1.0, genre="fixe"):
        """Lumière allumée en jeu (jamais cuite)."""
        self.lumieres.append(dict(p=[round(float(x), 2) for x in p], c=list(coul), r=portee, f=force, g=genre))

    def enseigne(self, nom, c, n, l, lum=0.0):
        k, case = ENSEIGNES[nom]
        self.calque(c, n, l, l / 4, k, case=case, lum=lum, pas=9)

    def exporte(self, chemin):
        self.lampes = []
        for c in "DG":
            for v in getattr(self, c).v:
                v[:, 10] *= .5
        return super().exporte(chemin)


_alb = None


def albedos():
    global _alb
    if _alb is None:
        pl = Image.open(RACINE / "assets/matieres/couleur.png")
        _alb = []
        for i in range(32):
            a = np.asarray(pl.crop(((i % 4) * 1024, (i // 4) * 1024, (i % 4 + 1) * 1024, (i // 4 + 1) * 1024)).resize((32, 32), Image.BOX)).astype(float) / 255
            _alb += list((a ** 2.2).mean((0, 1)))
        a = Image.open(RACINE / "assets/matieres/decoupes.png").getchannel("A").resize((1024, 1024), Image.BOX)
        SORTIE.mkdir(parents=True, exist_ok=True)
        np.asarray(a).tofile(SORTIE / "alpha.bin")
    return _alb


def u8(a):
    return (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)


def ecris(f, bloc, genre, v, tri, lum, c0, c1, u2=None):
    if not len(tri):
        return
    s, inv = np.unique(tri, return_inverse=True)
    w = v[s]
    np.array([bloc, genre, len(s), tri.size], np.int32).tofile(f)
    w[:, 0:3].astype(np.float32).tofile(f)
    w[:, 3:6].astype(np.float32).tofile(f)
    np.concatenate([w[:, 6:9], np.ones((len(s), 1), np.float32)], 1).astype(np.float32).tofile(f)
    w[:, 9:11].astype(np.float32).tofile(f)
    (lum[s].astype(np.float32) / 255).tofile(f)
    c0[s].tofile(f)
    c1[s].tofile(f)
    if genre == 0:
        u2[s].astype(np.float32).tofile(f)
    inv.reshape(-1, 3)[:, ::-1].astype(np.int32).tofile(f)


def cuis(M, nom, qualite=.5, taille=None, garde=None, dos=SORTIE, fins=True):
    """Calcule la lumière et range les triangles. taille : découpe en blocs. garde(xyz) : triangles à garder."""
    t = time.time()
    d = dos / nom
    d.mkdir(parents=True, exist_ok=True)
    alb = albedos()
    C = M.exporte(d / "monde.bin")
    tous = np.concatenate([C[c][0][:, :3] for c in "SPD" if len(C[c][0])])
    a, b = tous.min(0) - .5, tous.max(0) + .5
    cles, nb = {}, 1
    for c in "SPDG":
        v, i = C[c]
        cles[c] = np.zeros(len(i), np.int32)
    if taille is not None:
        g = {c: np.floor((C[c][0][C[c][1]][:, :, :3].mean(1) - a) / np.array(taille, float)).astype(np.int64) for c in "SPDG" if len(C[c][1])}
        k = {c: q[:, 0] + q[:, 1] * 512 + q[:, 2] * 512 * 512 for c, q in g.items()}
        u = np.unique(np.concatenate(list(k.values())))
        nb = len(u)
        for c, q in k.items():
            cles[c] = np.searchsorted(u, q).astype(np.int32)
    for c in "SPD":
        cles[c].tofile(d / f"c{c}.bin")
    (d / "alpha.bin").unlink(missing_ok=True)
    (d / "alpha.bin").symlink_to(SORTIE / "alpha.bin")
    pas = float(max(b - a)) + 1
    conf = dict(soleil=(.3, .9, .3), couleur_soleil=(0, 0, 0), zenith=(1, 1, 1), horizon=(1, 1, 1), sol=(.30, .29, .26), lueur=(0, 0, 0), gain_ciel=1, gain_rebond=1.7,
                vol_min=a, vol_max=a + pas, vol_pas=pas, vis_pas=pas, vis_rayons=20, albedo=alb, qualite=qualite, blocs=nb)
    with open(d / "conf.txt", "w") as f:
        for k, v in conf.items():
            f.write(k + " " + " ".join(f"{float(x):.6g}" for x in np.atleast_1d(v)) + "\n")
    subprocess.run(["/tmp/lumiere", str(d)], check=True, stdout=subprocess.DEVNULL)
    S, P, D, G = (C[c][0] for c in "SPDG")
    eP, eD, eG = (np.fromfile(d / f"e{c}.bin", np.uint8).reshape(-1, 8)[:, :4] for c in "PDG")
    uv2 = np.fromfile(d / "uv2.bin", np.float32).reshape(-1, 2)
    def dans(c, tri):
        q = np.zeros(len(tri), bool)
        for x, y in M._dedans:
            q |= (tri[:, 0] >= x[c]) & (tri[:, 0] < y[c])
        return q
    n = {}
    with open(d / "paquets.bin", "wb") as f:
        for bl in range(nb):
            for c, v, lum in (("S", S, None), ("P", P, eP), ("D", D, eD), ("G", G, eG)):
                tri = C[c][1]
                k = cles[c] == bl
                if not k.any():
                    continue
                tri = tri[k]
                if garde is not None:
                    tri = tri[garde(v[tri][:, :, :3].mean(1))]
                if not len(tri):
                    continue
                n[c] = n.get(c, 0) + len(tri)
                if c in "SP":
                    ids = np.zeros((len(v), 4), np.uint8)
                    ids[:, 0], ids[:, 1], ids[:, 2] = v[:, 11], v[:, 12], c == "S"
                    c0 = np.concatenate([u8(v[:, 14:17] / 1.3), u8(v[:, 13:14])], 1)
                    if c == "S":
                        ecris(f, bl, 0, v, tri, np.full((len(v), 4), 255, np.uint8), c0, ids, uv2)
                    else:
                        q = dans("P", tri)
                        fin = np.zeros(len(tri), bool)       # petits détails des grands objets : cachés de loin
                        if np.linalg.norm(b - a) > 14 and fins:
                            w = v[tri][:, :, :3]
                            fin = ~q & (np.linalg.norm(np.cross(w[:, 1] - w[:, 0], w[:, 2] - w[:, 0]), axis=1) < .4)
                        ecris(f, bl, 1, v, tri[~q & ~fin], lum, c0, ids)
                        ecris(f, bl, 8, v, tri[fin], lum, c0, ids)
                        ecris(f, bl, 2, v, tri[q], lum, c0, ids)
                else:
                    c0 = np.concatenate([u8(v[:, 11:14] / 1.3), u8(v[:, 14:15])], 1)
                    ids = np.concatenate([u8(v[:, 15:16]), np.zeros((len(v), 3), np.uint8)], 1)
                    q = dans(c, tri)
                    g = 3 if c == "D" else 5
                    ecris(f, bl, g, v, tri[~q], lum, c0, ids)
                    ecris(f, bl, g + 1, v, tri[q], lum, c0, ids)
            tr = []
            for c, v, col in (("S", S, 20), ("P", P, 17), ("D", D, 16)):
                tri = C[c][1][cles[c] == bl]
                if len(tri):
                    tri = tri[v[tri[:, 0], col] > .5]
                    if garde is not None and len(tri):
                        tri = tri[garde(v[tri][:, :, :3].mean(1))]
                    tr.append(v[tri][:, :, :3])
            tr = np.concatenate(tr) if tr else np.zeros((0, 3, 3))
            if len(tr):
                np.array([bl, 7, len(tr) * 3, 0], np.int32).tofile(f)
                tr[:, ::-1].reshape(-1, 3).astype(np.float32).tofile(f)
    W, H = map(int, (d / "tailles.txt").read_text().split()[:2])
    lm = np.fromfile(d / "lm.rgb", np.uint8).reshape(H, W, 3)
    pw = lambda x: max(4, (x + 3) & ~3)
    # la planche de lumière est rognée à sa partie utile
    use = max(4, int(np.ceil(uv2[:, 0].max() * W)) + 2) if len(uv2) else 4
    larg = min(W, pw(use))
    lm = lm[:, :larg]
    if not lm.size:
        lm, H = np.full((4, 4, 3), 150, np.uint8), 4
    Image.fromarray(lm).save(d / "lm.png", compress_level=1)
    infos = dict(nom=nom, blocs=nb, min=a.tolist(), max=b.tolist(), lm=[larg / W, 1.0], lumieres=M.lumieres, reperes=M.reperes, eaux=M.eaux, n=n)
    json.dump(infos, open(d / "infos.json", "w"), default=lambda o: o.tolist() if hasattr(o, "tolist") else float(o))
    for x in ("monde.bin", "lm.rgb", "dir.rgb", "vol.bin", "vis.bin", "eP.bin", "eD.bin", "eG.bin"):
        (d / x).unlink(missing_ok=True)
    print(f"{time.time() - t:5.1f} s  {nom:22s} " + " ".join(f"{c}{k}" for c, k in n.items()) + f"  lumière {larg}x{H}", flush=True)
