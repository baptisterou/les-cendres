#!/usr/bin/env python3
"""Bâtit une carte puis calcule sa lumière.
Usage : python3 tools/batir/construire.py sanatorium [qualité 0.1 à 1] [--sec : géométrie seule]
Prérequis : /tmp/lumiere (voir lumiere.cpp), assets/matieres/*.png. Résultat : /tmp/cartes/<nom>/, repris par tools/assembler.gd."""
import importlib
import json
import subprocess
import sys
import time
from pathlib import Path
import numpy as np
from PIL import Image

ICI = Path(__file__).resolve().parent
RACINE = ICI.parent.parent
sys.path.insert(0, str(ICI))
Image.MAX_IMAGE_PIXELS = None


def blocs(M, C, taille, amb, coeur=None):
    """Range chaque triangle dans un bloc de la grille ; rend les numéros et la table des blocs."""
    cles = {}
    for c in "SPDG":
        v, i = C[c]
        g = v[i][:, :, :3].mean(1) if len(i) else np.zeros((0, 3))
        q = np.floor((g - amb[0]) / taille + 1e-4).astype(np.int64)
        if coeur is not None:  # hors du coeur : de grands blocs, sur toute la hauteur
            loin = ((g[:, [0, 2]] < coeur[0]) | (g[:, [0, 2]] > coeur[1])).any(1)
            gros = np.floor((g + 1000) / 48).astype(np.int64)
            gros[:, 1] = 100
            q = np.where(loin[:, None], gros + 1000, q)
        cles[c] = q[:, 0] + q[:, 1] * 4096 + q[:, 2] * 4096 * 4096
    tous = np.unique(np.concatenate(list(cles.values())))
    return {c: np.searchsorted(tous, k).astype(np.int32) for c, k in cles.items()}, len(tous)


def paquets(d, C, cles, nb):
    """Un paquet par bloc et par genre : 0 opaque (S + P), 1 découpes, 2 calques, 3 collisions."""
    u8 = lambda a: (np.clip(a, 0, 1) * 255 + .5).astype(np.uint8)
    S, P, D, G = (C[c][0] for c in "SPDG")
    un = np.ones
    eP, eD, eG = (np.fromfile(d / f"e{c}.bin", np.uint8).reshape(-1, 8) for c in "PDG")
    uv2 = np.fromfile(d / "uv2.bin", np.float32).reshape(-1, 2)
    nS, nP = len(S), len(P)
    O = np.concatenate([S[:, :17], P[:, :17]])
    ids = np.zeros((nS + nP, 4), np.uint8)
    ids[:, 0], ids[:, 1] = O[:, 11], O[:, 12]
    ids[:nS, 2] = 1
    lum = np.concatenate([np.full((nS, 4), 255, np.uint8), eP[:, :4]])
    dire = np.concatenate([np.full((nS, 4), 128, np.uint8), eP[:, 4:]])
    genres = [
        (0, O, np.concatenate([C["S"][1], C["P"][1] + nS]), np.concatenate([cles["S"], cles["P"]]),
         np.concatenate([u8(O[:, 14:17] / 1.3), u8(O[:, 13:14])], 1), ids, lum, np.concatenate([uv2, np.zeros((nP, 2), np.float32)]), dire),
        (1, D, C["D"][1], cles["D"], np.concatenate([u8(D[:, 11:14] / 1.3), u8(D[:, 14:15])], 1), np.concatenate([u8(D[:, 15:16]), np.zeros((len(D), 3), np.uint8)], 1), eD[:, :4], None, None),
        (2, G, C["G"][1], cles["G"], np.concatenate([u8(G[:, 11:14] / 1.3), u8(G[:, 14:15])], 1), np.concatenate([u8(G[:, 15:16]), np.zeros((len(G), 3), np.uint8)], 1), eG[:, :4], None, None)]
    with open(d / "paquets.bin", "wb") as f:
        for g, v, tri, cle, c0, c1, l, u2, di in genres:
            if not len(tri):
                continue
            o = np.argsort(cle, kind="stable")
            bornes = np.searchsorted(cle[o], np.arange(nb + 1))
            for b in range(nb):
                t = tri[o[bornes[b]:bornes[b + 1]]]
                if not len(t):
                    continue
                s, inv = np.unique(t, return_inverse=True)
                w = v[s]
                np.array([b, g, len(s), t.size], np.int32).tofile(f)
                w[:, 0:3].tofile(f)
                w[:, 3:6].tofile(f)
                np.concatenate([w[:, 6:9], un((len(s), 1), np.float32)], 1).tofile(f)
                w[:, 9:11].tofile(f)
                (l[s].astype(np.float32) / 255).tofile(f)
                c0[s].tofile(f)
                c1[s].tofile(f)
                if g == 0:
                    u2[s].astype(np.float32).tofile(f)
                    di[s].tofile(f)
                inv.reshape(-1, 3)[:, ::-1].astype(np.int32).tofile(f)  # Godot : face avant dans le sens horaire
        # collisions
        tr, cl = [], []
        for c, col in (("S", 20), ("P", 17), ("D", 16)):
            v, i = C[c]
            if len(i):
                k = v[i[:, 0], col] > .5
                tr.append(v[i[k]][:, :, :3]); cl.append(cles[c][k])
        tr, cl = np.concatenate(tr), np.concatenate(cl)
        o = np.argsort(cl, kind="stable")
        bornes = np.searchsorted(cl[o], np.arange(nb + 1))
        for b in range(nb):
            t = tr[o[bornes[b]:bornes[b + 1]]]
            if len(t):
                np.array([b, 3, len(t) * 3, 0], np.int32).tofile(f)
                t.reshape(-1, 3).astype(np.float32).tofile(f)


def main():
    nom, qual = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 and sys.argv[2][0] != "-" else .3
    t = time.time()
    mod = importlib.import_module(nom)
    M, amb = mod.batir()
    d = Path("/tmp/cartes") / nom
    d.mkdir(parents=True, exist_ok=True)
    C = M.exporte(d / "monde.bin")
    print(f"{time.time() - t:6.1f} s  bâti : " + ", ".join(f"{c} {len(C[c][1])}" for c in "SPDG"), "triangles")
    vmin, vmax, vp = np.array(amb["vol_min"], float), np.array(amb["vol_max"], float), amb.get("vol_pas", 1)
    taille = np.array(amb.get("bloc", (16, 4.2, 16)), float)
    cles, nb = blocs(M, C, taille, (vmin,), np.array(amb['coeur'], float) if 'coeur' in amb else None)
    for c in "SPD":
        cles[c].tofile(d / f"c{c}.bin")
    cles["G"].tofile(d / "cG.bin")
    pl = Image.open(RACINE / "assets/matieres/couleur.png")
    alb = []
    for i in range(24):
        a = np.asarray(pl.crop(((i % 4) * 1024, (i // 4) * 1024, (i % 4 + 1) * 1024, (i // 4 + 1) * 1024)).resize((32, 32), Image.BOX)).astype(float) / 255
        alb += list((a ** 2.2).mean((0, 1)))
    a = Image.open(RACINE / "assets/matieres/decoupes.png").getchannel("A").resize((1024, 1024), Image.BOX)
    np.asarray(a).tofile(d / "alpha.bin")
    conf = {k: v for k, v in amb.items() if k in ("soleil", "couleur_soleil", "zenith", "horizon", "sol", "lueur", "douceur", "vol_min", "vol_max", "vol_pas", "vis_pas", "vis_rayons", "gain_ciel", "gain_rebond")}
    conf.update(albedo=alb, qualite=qual, blocs=nb)
    with open(d / "conf.txt", "w") as f:
        for k, v in conf.items():
            f.write(k + " " + " ".join(f"{float(x):.6g}" for x in np.atleast_1d(v)) + "\n")
    infos = dict(amb, reperes=M.reperes, vitres=M.vitres, eaux=M.eaux, blocs=nb, bloc=list(taille), n={c: [len(C[c][0]), len(C[c][1])] for c in "SPDG"})
    json.dump(infos, open(d / "infos.json", "w"), default=lambda o: o.tolist() if hasattr(o, "tolist") else float(o))
    print(f"{time.time() - t:6.1f} s  exporté, {nb} blocs")
    if "--sec" in sys.argv:
        return
    subprocess.run(["/tmp/lumiere", str(d)], check=True)
    paquets(d, C, cles, nb)
    W, H, vx, vy, vz, *_ = map(int, (d / "tailles.txt").read_text().split())
    s = RACINE / "assets/cartes" / nom
    s.mkdir(parents=True, exist_ok=True)
    lm = np.fromfile(d / "lm.rgb", np.uint8).reshape(H, W, 3)
    Image.fromarray(lm).save(s / "lumiere.webp", quality=93, method=4)
    Image.fromarray(np.fromfile(d / "dir.rgb", np.uint8).reshape(H // 2, W // 2, 3)).save(s / "direction.webp", quality=88, method=4)
    print(f"{time.time() - t:6.1f} s  fini")


if __name__ == "__main__":
    main()
