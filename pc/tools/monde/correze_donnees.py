#!/usr/bin/env python3
"""Va chercher le vrai Corrèze (19800) : relief, bâtiments, rues, rivière, bois.
Sources libres : Overture Maps (bâtiments, voies et eaux issus d'OpenStreetMap, licence ODbL) et les tuiles
d'altitude « Terrain Tiles » (Mapzen, hébergées par AWS). Le résultat, en mètres dans le repère du jeu,
est rangé dans tools/monde/correze/ et versionné : ce script ne sert qu'à le refaire.
Usage : python3 correze_donnees.py   (pip install pyarrow requests shapely)"""
import gzip
import io
import json
import math
import re
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import numpy as np
import requests
from PIL import Image
from scipy.ndimage import map_coordinates
from shapely import wkb

ICI = Path(__file__).resolve().parent / "correze"
B = "https://overturemaps-us-west-2.s3.amazonaws.com/"
VERSION = "release/2026-12-16.0/"
LAT0, LON0 = 45.3728, 1.8758                 # la place de la mairie
KX, KY = 111320 * math.cos(math.radians(LAT0)), 111130.0
CX, CZ = 200.0, -6400.0                      # où la mairie tombe dans le jeu
X0, X1, Z0, Z1 = -3072.0, 3072.0, -7488.0, -3072.0
PAS = 3.0
S = requests.Session()


def monde(lon, lat):
    return (lon - LON0) * KX + CX, -(lat - LAT0) * KY + CZ


def geo(x, z):
    return (x - CX) / KX + LON0, -(z - CZ) / KY + LAT0


LO0, LA1 = geo(X0 - 60, Z0 - 60)
LO1, LA0 = geo(X1 + 60, Z1 + 60)


def cles(p):
    out, tok = [], None
    while True:
        t = S.get(B + "?list-type=2&prefix=" + p + ("&continuation-token=" + requests.utils.quote(tok, safe="") if tok else ""), timeout=40).text
        out += [(k, int(s)) for k, s in re.findall(r"<Key>([^<]*)</Key>.*?<Size>(\d+)</Size>", t)]
        m = re.search(r"<NextContinuationToken>([^<]*)<", t)
        if not m:
            return out
        tok = m.group(1)


class Distant(io.RawIOBase):
    """Un fichier lu par morceaux à travers HTTP : le pied du parquet, puis les seuls groupes utiles."""
    def __init__(s, k, n):
        s.u, s.n, s.p, s.c = B + k, n, 0, {}

    def readable(s): return True
    def seekable(s): return True
    def tell(s): return s.p

    def seek(s, o, w=0):
        s.p = o if w == 0 else s.p + o if w == 1 else s.n + o
        return s.p

    def read(s, k=-1):
        if k < 0:
            k = s.n - s.p
        a, b = s.p, min(s.n, s.p + k)
        if b <= a:
            return b""
        for (ca, cb), d in s.c.items():
            if ca <= a and b <= cb:
                s.p = b
                return d[a - ca:b - ca]
        ca = a if k > 1 << 16 else max(0, min(a, b - (1 << 20))) if b == s.n else a
        cb = b if k > 1 << 16 else min(s.n, max(b, ca + (1 << 18)))
        for _ in range(4):
            try:
                d = S.get(s.u, headers={"Range": f"bytes={ca}-{cb - 1}"}, timeout=90).content
                break
            except Exception:
                time.sleep(2)
        s.c[(ca, cb)] = d
        s.p = b
        return d[a - ca:b - ca]

    def readinto(s, buf):
        d = s.read(len(buf))
        buf[:len(d)] = d
        return len(d)


def lis(theme, genre, cols):
    import pyarrow.compute as pc
    import pyarrow.parquet as pq
    def un(a):
        f = pq.ParquetFile(Distant(*a))
        md = f.metadata
        noms = [md.schema.column(i).path for i in range(md.num_columns)]
        ix = {x: noms.index("bbox." + x) for x in ("xmin", "xmax", "ymin", "ymax")}
        g = []
        for r in range(md.num_row_groups):
            st = {x: md.row_group(r).column(i).statistics for x, i in ix.items()}
            if st["xmin"].min < LO1 and st["xmax"].max > LO0 and st["ymin"].min < LA1 and st["ymax"].max > LA0:
                g.append(r)
        if not g:
            return []
        t = f.read_row_groups(g, columns=cols + ["bbox", "geometry"])
        bb = t["bbox"].combine_chunks()
        m = pc.and_(pc.and_(pc.less(bb.field("xmin"), LO1), pc.greater(bb.field("xmax"), LO0)), pc.and_(pc.less(bb.field("ymin"), LA1), pc.greater(bb.field("ymax"), LA0)))
        return t.filter(m).drop(["bbox"]).to_pylist()
    ks = [k for k in cles(VERSION + f"theme={theme}/type={genre}/") if k[0].endswith("parquet")]
    with ThreadPoolExecutor(24) as ex:
        out = [r for l in ex.map(un, ks) for r in l]
    print(genre, len(out), flush=True)
    return out


def pts(c):
    return [[round(v, 2) for v in monde(x, y)] for x, y, *_ in c]


def polys(g):
    return [g] if g.geom_type == "Polygon" else [q for q in getattr(g, "geoms", []) if q.geom_type == "Polygon"]


def lignes(g):
    return [g] if g.geom_type == "LineString" else [q for q in getattr(g, "geoms", []) if q.geom_type == "LineString"]


def nom(r):
    n = r.get("names")
    return (n or {}).get("primary") or "" if isinstance(n, dict) else ""


def relief():
    z = 15
    n = 2 ** z
    tu = lambda lo, la: ((lo + 180) / 360 * n, (1 - math.asinh(math.tan(math.radians(la))) / math.pi) / 2 * n)
    (ax, ay), (bx, by) = tu(LO0, LA1), tu(LO1, LA0)
    tx0, tx1, ty0, ty1 = int(ax), int(bx), int(ay), int(by)
    M = np.zeros(((ty1 - ty0 + 1) * 256, (tx1 - tx0 + 1) * 256), np.float32)
    def t(a):
        tx, ty = a
        im = np.asarray(Image.open(io.BytesIO(S.get(f"https://elevation-tiles-prod.s3.amazonaws.com/terrarium/{z}/{tx}/{ty}.png", timeout=40).content)).convert("RGB")).astype(np.float32)
        M[(ty - ty0) * 256:(ty - ty0 + 1) * 256, (tx - tx0) * 256:(tx - tx0 + 1) * 256] = im[..., 0] * 256 + im[..., 1] + im[..., 2] / 256 - 32768
    with ThreadPoolExecutor(12) as ex:
        list(ex.map(t, [(a, b) for a in range(tx0, tx1 + 1) for b in range(ty0, ty1 + 1)]))
    X, Z = np.meshgrid(np.arange(X0, X1, PAS), np.arange(Z0, Z1, PAS))
    lo, la = (X - CX) / KX + LON0, -(Z - CZ) / KY + LAT0
    px = (lo + 180) / 360 * n * 256 - tx0 * 256
    py = (1 - np.arcsinh(np.tan(np.radians(la))) / math.pi) / 2 * n * 256 - ty0 * 256
    R = map_coordinates(M, [py - .5, px - .5], order=1, mode="nearest")
    np.savez_compressed(ICI / "relief.npz", h=np.round(R * 10).astype(np.int16))
    print("relief", R.shape, float(R.min()), float(R.max()))


if __name__ == "__main__":
    ICI.mkdir(exist_ok=True)
    relief()
    d = {"bati": [], "voies": [], "eaux": [], "cours": [], "bois": [], "pres": [], "lieux": [], "ponts": [], "usages": []}
    for r in lis("buildings", "building", ["subtype", "class", "height", "num_floors", "names"]):
        for p in polys(wkb.loads(r["geometry"])):
            d["bati"].append(dict(p=pts(p.exterior.coords), h=r["height"], n=r["num_floors"], c=r["class"] or r["subtype"] or "", nom=nom(r)))
    for r in lis("transportation", "segment", ["subtype", "class", "names"]):
        for l in lignes(wkb.loads(r["geometry"])):
            d["voies"].append(dict(p=pts(l.coords), c=r["class"] if r["subtype"] == "road" else r["subtype"], nom=nom(r)))
    for r in lis("base", "water", ["subtype", "class", "names"]):
        g = wkb.loads(r["geometry"])
        for p in polys(g):
            d["eaux"].append(dict(p=pts(p.exterior.coords), c=r["class"] or r["subtype"], nom=nom(r)))
        for l in lignes(g):
            d["cours"].append(dict(p=pts(l.coords), c=r["class"] or r["subtype"], nom=nom(r)))
    for r in lis("base", "land_use", ["subtype", "class", "names"]) + lis("base", "land", ["subtype", "class", "names"]):
        for p in polys(wkb.loads(r["geometry"])):
            k = "bois" if r["class"] in ("forest", "wood") else "pres" if r["class"] in ("meadow", "farmland", "grass") else "usages"
            d[k].append(dict(p=pts(p.exterior.coords), c=r["class"], nom=nom(r)))
    for r in lis("base", "infrastructure", ["subtype", "class", "names"]):
        g = wkb.loads(r["geometry"])
        if r["class"] == "bridge":
            d["ponts"] += [dict(p=pts(p.exterior.coords), nom=nom(r)) for p in polys(g)]
    for r in lis("divisions", "division", ["subtype", "names"]):
        x, z = monde(*wkb.loads(r["geometry"]).coords[0])
        if X0 < x < X1 and Z0 < z < Z1 and r["subtype"] in ("locality", "neighborhood"):
            d["lieux"].append(dict(p=[round(x, 1), round(z, 1)], nom=nom(r)))
    with gzip.open(ICI / "plan.json.gz", "wt", compresslevel=9) as f:
        json.dump(d, f, ensure_ascii=False, separators=(",", ":"))
    print({k: len(v) for k, v in d.items()})
