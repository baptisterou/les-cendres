"""Kit d'architecture : tout ce qui sert à bâtir une carte.

Une carte est faite de quatre couches :
  S  surfaces planes (murs, dalles, terrain), éclairées par une lightmap ;
  P  objets (poutres, tuyaux, meubles, gravats), éclairés par sommet ;
  D  découpes à trous (feuillage, grilles, rideaux), éclairées par sommet ;
  G  calques transparents (graffitis, taches, vitres), éclairés par sommet.
Unités : mètres, y vers le haut, x vers l'est, z vers le sud.
"""
import json
import math
from pathlib import Path
import mapbox_earcut as earcut
import numpy as np
import shapely
from shapely import affinity
from shapely.geometry import Point, Polygon, box
from shapely.ops import unary_union

OUTILS = Path(__file__).resolve().parent.parent
PLANCHE = json.load(open(OUTILS / "decoupes.json"))

NOMS = ("beton beton_sol platre peinture brique carrelage damier lino parquet planches rouille metal tole feuilles herbe "
        "mousse gravats asphalte roche ecorce parpaing terrazzo faux_plafond larmee").split()
MAT = {n: i for i, n in enumerate(NOMS)}
# taille d'une dalle de matière, en mètres
ECHELLE = dict(beton=4, beton_sol=4, platre=3.2, peinture=3, brique=2, carrelage=2.4, damier=3.2, lino=4, parquet=2.4,
               planches=2.6, rouille=2, metal=2.4, tole=2.2, feuilles=1.8, herbe=2.4, mousse=2, gravats=2.6, asphalte=4,
               roche=5, ecorce=1.6, parpaing=2.2, terrazzo=2.4, faux_plafond=2.4, larmee=1.2)
BLANC = (1.0, 1.0, 1.0)


class Mat:
    """Une matière A, une matière B qui la ronge, la part de B (0 à 1) et une teinte pour A."""
    __slots__ = ("a", "b", "m", "t", "e")

    def __init__(self, a, b=None, m=0.0, t=BLANC, e=1.0):
        self.a, self.b = MAT[a], MAT[b or a]
        self.m, self.t, self.e = m if b else 0.0, t, e / ECHELLE[a]


def mat(m):
    return m if isinstance(m, Mat) else Mat(m)


def norme(v):
    v = np.asarray(v, float)
    return v / (np.linalg.norm(v) + 1e-12)


def rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot(axe, a):
    x, y, z = norme(axe)
    c, s = math.cos(a), math.sin(a)
    C = 1 - c
    return np.array([[c + x * x * C, x * y * C - z * s, x * z * C + y * s],
                     [y * x * C + z * s, c + y * y * C, y * z * C - x * s],
                     [z * x * C - y * s, z * y * C + x * s, c + z * z * C]])


def trianguler(poly):
    anneaux = [np.asarray(poly.exterior.coords)[:-1]] + [np.asarray(i.coords)[:-1] for i in poly.interiors]
    pts = np.concatenate(anneaux)[:, :2]
    fins = np.cumsum([len(a) for a in anneaux]).astype(np.uint32)
    return pts, earcut.triangulate_float64(pts, fins).reshape(-1, 3).astype(np.int64)


def polygones(g):
    if g.is_empty:
        return []
    if g.geom_type == "Polygon":
        return [g]
    return [p for p in getattr(g, "geoms", []) for p in polygones(p)]


class Couche:
    """Morceaux de géométrie d'une couche : pos, normale, tangente, uv, données par sommet et triangles."""

    def __init__(self):
        self.v, self.i, self.n = [], [], 0

    def ajoute(self, v, tri):
        self.v.append(np.asarray(v, np.float32))
        self.i.append(np.asarray(tri, np.int64) + self.n)
        self.n += len(v)

    def tout(self, larg):
        if not self.v:
            return np.zeros((0, larg), np.float32), np.zeros((0, 3), np.int32)
        return np.concatenate(self.v), np.concatenate(self.i).astype(np.int32)


# Colonnes communes : 0-2 pos, 3-5 normale, 6-8 tangente, 9-10 uv
# S : 11 matA, 12 matB, 13 part de B, 14-16 teinte, 17 chart, 18-19 uv dans la chart (m), 20 collision
# P : 11 matA, 12 matB, 13 part de B, 14-16 teinte, 17 collision
# D : 11-13 teinte, 14 prise au vent, 15 lumineux, 16 collision
# G : 11-13 teinte, 14 opacité, 15 lumineux
LARG = dict(S=21, P=18, D=17, G=16)


class Monde:
    def __init__(self, graine=1):
        self.S, self.P, self.D, self.G = Couche(), Couche(), Couche(), Couche()
        self.charts = []  # origine, u, v, umin, vmin, umax, vmax, densité
        self.lampes = []  # pos, couleur, rayon, portée
        self.reperes = {}
        self.vitres = []
        self.eaux = []
        self.al = np.random.default_rng(graine)
        self.maille = 16.0
        self.densite = 5.0
        self.collision = True

    # ------------------------------------------------------------ surfaces
    def plaque(self, poly, o, u, v, m, uv0=(0, 0), dens=None, uvrot=0.0, collision=None):
        """Polygone plan (shapely, en mètres dans le repère o, u, v), face avant vers u x v."""
        m = mat(m)
        o, u, v = np.asarray(o, float), norme(u), norme(v)
        n = np.cross(u, v)
        if poly.is_empty or poly.area < 1e-4:
            return
        x0, y0, x1, y1 = poly.bounds
        ch = len(self.charts)
        self.charts.append(np.concatenate([o, u, v, [x0, y0, x1, y1, dens or self.densite]]))
        g = self.maille
        cases = [poly]
        # découpe sur la grille du monde, pour que chaque morceau reste petit
        for axe in range(3):
            du, dv = u[axe], v[axe]
            ct = np.array([[x0, y0], [x1, y0], [x0, y1], [x1, y1]]) @ np.array([du, dv]) + o[axe]
            a, b = math.floor(ct.min() / g + 1e-6), math.floor(ct.max() / g - 1e-6)
            if b <= a or (axe == 1 and max(abs(du), abs(dv)) < .2):
                continue
            R = 4 * (abs(x0) + abs(x1) + abs(y0) + abs(y1) + 10)
            d = np.array([du, dv]) / (du * du + dv * dv)
            t = np.array([-dv, du]) / math.hypot(du, dv)
            suite = []
            for k in range(a, b + 1):
                c0, c1 = k * g - o[axe], (k + 1) * g - o[axe]
                if k == a:
                    c0 -= R
                if k == b:
                    c1 += R
                bande = Polygon([d * c0 - t * R, d * c1 - t * R, d * c1 + t * R, d * c0 + t * R])
                for p in cases:
                    suite += polygones(shapely.intersection(p, bande))
            cases = suite
        c, s = math.cos(uvrot), math.sin(uvrot)
        col = self.collision if collision is None else collision
        for p in cases:
            if p.area < 1e-5:
                continue
            pts, tri = trianguler(p)
            if not len(tri):
                continue
            # sens des triangles
            a = pts[tri]
            aire = (a[:, 1, 0] - a[:, 0, 0]) * (a[:, 2, 1] - a[:, 0, 1]) - (a[:, 2, 0] - a[:, 0, 0]) * (a[:, 1, 1] - a[:, 0, 1])
            tri = np.where((aire < 0)[:, None], tri[:, ::-1], tri)
            k = len(pts)
            q = np.empty((k, 21), np.float32)
            q[:, 0:3] = o + pts[:, :1] * u + pts[:, 1:] * v
            q[:, 3:6] = n
            q[:, 6:9] = u * c + v * s
            q[:, 9] = (pts[:, 0] * c + pts[:, 1] * s + uv0[0]) * m.e
            q[:, 10] = -(-pts[:, 0] * s + pts[:, 1] * c + uv0[1]) * m.e
            q[:, 11:17] = (m.a, m.b, m.m, *m.t)
            q[:, 17] = ch
            q[:, 18] = pts[:, 0]
            q[:, 19] = pts[:, 1]
            q[:, 20] = col
            self.S.ajoute(q, tri)

    def tranche(self, poly, o, u, v, ep, m, pas=1.2):
        """Chant d'une plaque : bande d'épaisseur ep, du plan vers l'arrière."""
        u, v = norme(u), norme(v)
        n = np.cross(u, v)
        for p in polygones(poly):
            for ann, ext in [(p.exterior, True)] + [(i, False) for i in p.interiors]:
                c = np.asarray(ann.coords)[:, :2]
                ccw = ann.is_ccw
                if ccw != ext:
                    c = c[::-1]
                w = np.asarray(o) + c[:, :1] * u + c[:, 1:] * v
                for a, b in zip(w[:-1], w[1:]):
                    self.quad(a, b, b - n * ep, a - n * ep, m, pas, inverse=True)

    def dalle(self, poly, y, ep, dessus, dessous=None, chant="beton", dens=None, uvrot=0.0):
        """Dalle horizontale : dessus à y, épaisseur ep. poly en (x, z)."""
        for p in polygones(poly):
            # repère (x, z) : u = x, v = -z donne la normale +y
            h = affinity.scale(p, 1, -1, origin=(0, 0))
            if dessus is not None:
                self.plaque(h, (0, y, 0), (1, 0, 0), (0, 0, -1), dessus, dens=dens, uvrot=uvrot)
            if dessous is not None:
                self.plaque(p, (0, y - ep, 0), (1, 0, 0), (0, 0, 1), dessous, dens=dens)
            if chant is not None and ep > 0:
                self.tranche(h, (0, y, 0), (1, 0, 0), (0, 0, -1), ep, chant)

    def mur(self, a, b, y0, y1, ep=.25, trous=(), avant="platre", arriere=None, chant="platre", forme=None, bouts=True, plinthe=None):
        """Mur vertical de a à b (x, z). trous : polygones shapely en (distance, hauteur au-dessus de y0).
        La face avant est à gauche quand on va de a vers b (vue de dessus, z vers le bas)."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        L = np.linalg.norm(b - a)
        if L < .02:
            return
        d = (b - a) / L
        u = np.array([d[0], 0, d[1]])
        up = np.array([0, 1.0, 0])
        n = np.cross(u, up)  # avant
        p = forme if forme is not None else box(0, 0, L, y1 - y0)
        if len(trous):
            p = shapely.difference(p, unary_union(list(trous)))
        o = np.array([a[0], y0, a[1]])
        arriere = arriere or avant
        s = float(a @ d)  # la matière continue d'un mur à l'autre
        for q in polygones(p):
            of = o + n * ep / 2
            if plinthe:  # soubassement peint : hauteur, matière
                h, mp = plinthe
                bas, haut = shapely.intersection(q, box(-1, -1, L + 1, h)), shapely.intersection(q, box(-1, h, L + 1, 999))
                for z, mm in ((bas, mp), (haut, avant)):
                    for w in polygones(z):
                        self.plaque(w, of, u, up, mm, (s, y0))
            else:
                self.plaque(q, of, u, up, avant, (s, y0))
            ob = o - n * ep / 2 + u * L
            r = affinity.translate(affinity.scale(q, -1, 1, origin=(0, 0)), L, 0)
            self.plaque(r, ob, -u, up, arriere, (-s, y0))
            self.tranche(q, of, u, up, ep, chant)

    # ------------------------------------------------------------ objets
    def quad(self, a, b, c, d, m, pas=1.5, inverse=False, collision=None, uv=None):
        """Quadrilatère a b c d (sens direct vu de face), subdivisé pour l'éclairage par sommet."""
        m = mat(m)
        a, b, c, d = (np.asarray(x, float) for x in (a, b, c, d))
        if inverse:
            a, b, c, d = b, a, d, c
        n = np.cross(b - a, d - a)
        ln = np.linalg.norm(n)
        if ln < 1e-9:
            n = np.cross(c - b, a - b)
            ln = np.linalg.norm(n)
            if ln < 1e-9:
                return
        n = n / ln
        Lx, Ly = max(np.linalg.norm(b - a), np.linalg.norm(c - d)), max(np.linalg.norm(d - a), np.linalg.norm(c - b))
        nx, ny = max(1, int(math.ceil(Lx / pas))), max(1, int(math.ceil(Ly / pas)))
        s, t = np.meshgrid(np.linspace(0, 1, nx + 1), np.linspace(0, 1, ny + 1))
        s, t = s.ravel()[:, None], t.ravel()[:, None]
        pos = a * (1 - s) * (1 - t) + b * s * (1 - t) + c * s * t + d * (1 - s) * t
        tg = norme(b - a) if Lx > 1e-6 else norme(np.cross(d - a, n))
        bt = np.cross(n, tg)
        q = np.empty((len(pos), 18), np.float32)
        q[:, 0:3], q[:, 3:6], q[:, 6:9] = pos, n, tg
        if uv is None:
            q[:, 9], q[:, 10] = pos @ tg * m.e, -(pos @ bt) * m.e
        else:
            q[:, 9:11] = np.concatenate([s * uv[0], t * uv[1]], 1)
        q[:, 11:17] = (m.a, m.b, m.m, *m.t)
        q[:, 17] = self.collision if collision is None else collision
        i = (np.arange(ny)[:, None] * (nx + 1) + np.arange(nx)[None]).ravel()
        tri = np.concatenate([np.stack([i, i + 1, i + nx + 2], 1), np.stack([i, i + nx + 2, i + nx + 1], 1)])
        self.P.ajoute(q, tri)

    def boite(self, c, t, m, r=None, pas=1.5, faces="xXyYzZ", collision=None):
        """Boîte de centre c et de taille t ; r : rotation 3x3 ou angle autour de y."""
        c, h = np.asarray(c, float), np.asarray(t, float) / 2
        R = np.eye(3) if r is None else (rot_y(r) if np.isscalar(r) else np.asarray(r))
        def p(x, y, z):
            return c + R @ np.array([x * h[0], y * h[1], z * h[2]])
        F = dict(X=((1, -1, 1), (1, -1, -1), (1, 1, -1), (1, 1, 1)), x=((-1, -1, -1), (-1, -1, 1), (-1, 1, 1), (-1, 1, -1)),
                 Y=((-1, 1, 1), (1, 1, 1), (1, 1, -1), (-1, 1, -1)), y=((-1, -1, -1), (1, -1, -1), (1, -1, 1), (-1, -1, 1)),
                 Z=((-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)), z=((1, -1, -1), (-1, -1, -1), (-1, 1, -1), (1, 1, -1)))
        for f in faces:
            self.quad(*(p(*k) for k in F[f]), m, pas, collision=collision)

    def poutre(self, a, b, l, h, m, haut=(0, 1, 0), pas=2.0, ipn=False, collision=None):
        """Barre de section l x h entre deux points ; ipn : profil en I."""
        a, b = np.asarray(a, float), np.asarray(b, float)
        L = np.linalg.norm(b - a)
        if L < 1e-3:
            return
        z = (b - a) / L
        x = np.cross(np.asarray(haut, float), z)
        x = norme(x) if np.linalg.norm(x) > 1e-3 else np.array([1.0, 0, 0])
        y = np.cross(z, x)
        R = np.stack([x, y, z], 1)
        c = (a + b) / 2
        if ipn:
            e = max(.012, h * .08)
            self.boite(c + y * (h - e) / 2, (l, e, L), m, R, pas, "xXyY", collision)
            self.boite(c - y * (h - e) / 2, (l, e, L), m, R, pas, "xXyY", collision)
            self.boite(c, (max(.01, l * .1), h - 2 * e, L), m, R, pas, "xX", collision)
        else:
            self.boite(c, (l, h, L), m, R, pas, collision=collision)

    def tube(self, pts, r, m, cotes=8, bouts=False, pas=2.0, collision=None, dedans=False):
        """Tuyau le long d'une ligne brisée. r : rayon, ou un rayon par point."""
        m = mat(m)
        pts = [np.asarray(p, float) for p in pts]
        rs = list(r) if np.ndim(r) else [r] * len(pts)
        P, Rr = [pts[0]], [rs[0]]
        for i in range(1, len(pts)):
            k = max(1, int(np.linalg.norm(pts[i] - pts[i - 1]) / pas))
            for j in range(1, k + 1):
                P.append(pts[i - 1] + (pts[i] - pts[i - 1]) * j / k)
                Rr.append(rs[i - 1] + (rs[i] - rs[i - 1]) * j / k)
        P = np.array(P)
        T = np.gradient(P, axis=0)
        T /= np.linalg.norm(T, axis=1, keepdims=True) + 1e-9
        ref = np.array([0, 1.0, 0]) if abs(T[0][1]) < .9 else np.array([1.0, 0, 0])
        N = norme(np.cross(ref, T[0]))
        an = np.linspace(0, 2 * np.pi, cotes + 1)
        blocs, lon = [], 0.0
        rmoy = max(Rr)
        rep = max(1, round(2 * np.pi * rmoy * m.e)) if rmoy > .12 else 2 * np.pi * rmoy * m.e
        for i in range(len(P)):
            N = norme(N - T[i] * (N @ T[i]))
            B = np.cross(T[i], N)
            if i:
                lon += np.linalg.norm(P[i] - P[i - 1])
            dirs = np.cos(an)[:, None] * N + np.sin(an)[:, None] * B
            q = np.empty((cotes + 1, 18), np.float32)
            q[:, 0:3] = P[i] + dirs * Rr[i]
            q[:, 3:6] = -dirs if dedans else dirs
            q[:, 6:9] = -np.sin(an)[:, None] * N + np.cos(an)[:, None] * B
            q[:, 9] = an / (2 * np.pi) * rep
            q[:, 10] = lon * m.e
            q[:, 11:17] = (m.a, m.b, m.m, *m.t)
            q[:, 17] = self.collision if collision is None else collision
            blocs.append(q)
        i = (np.arange(len(P) - 1)[:, None] * (cotes + 1) + np.arange(cotes)[None]).ravel()
        k = cotes + 1
        tri = np.concatenate([np.stack([i, i + 1, i + k + 1], 1), np.stack([i, i + k + 1, i + k], 1)])
        if dedans:
            tri = tri[:, ::-1]
        self.P.ajoute(np.concatenate(blocs), tri)
        if bouts:
            for j, s in ((0, -1), (len(P) - 1, 1)):
                self.disque(P[j], T[j] * s, Rr[j], m, cotes, collision=collision)

    def disque(self, c, n, r, m, cotes=12, collision=None, r0=0.0):
        m = mat(m)
        n = norme(n)
        ref = np.array([0, 1.0, 0]) if abs(n[1]) < .9 else np.array([1.0, 0, 0])
        x = norme(np.cross(ref, n))
        y = np.cross(n, x)
        an = np.linspace(0, 2 * np.pi, cotes + 1)
        d = np.cos(an)[:, None] * x + np.sin(an)[:, None] * y
        pos = np.concatenate([np.asarray(c) + d * r, np.asarray(c) + d * r0])
        q = np.empty((len(pos), 18), np.float32)
        q[:, 0:3], q[:, 3:6], q[:, 6:9] = pos, n, x
        q[:, 9], q[:, 10] = pos @ x * m.e, -(pos @ y) * m.e
        q[:, 11:17] = (m.a, m.b, m.m, *m.t)
        q[:, 17] = self.collision if collision is None else collision
        i, k = np.arange(cotes), cotes + 1
        self.P.ajoute(q, np.concatenate([np.stack([i, i + 1, i + k + 1], 1), np.stack([i, i + k + 1, i + k], 1)]))

    def tour(self, c, profil, m, cotes=16, a0=0.0, a1=2 * math.pi, dedans=False, dens_h=None, collision=None):
        """Solide de révolution d'axe y : profil = [(rayon, hauteur), ...] de bas en haut."""
        m = mat(m)
        c = np.asarray(c, float)
        pr = np.asarray(profil, float)
        an = np.linspace(a0, a1, cotes + 1)
        long_ = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pr, axis=0), axis=1))])
        tr = np.gradient(pr, axis=0) if len(pr) > 2 else np.repeat(pr[1:] - pr[:1], 2, 0)
        tr /= np.linalg.norm(tr, axis=1, keepdims=True) + 1e-9
        rep = max(1, round(abs(a1 - a0) * pr[:, 0].max() * m.e))
        blocs = []
        s = -1 if dedans else 1
        for (r, h), (dr, dh), l in zip(pr, tr, long_):
            q = np.empty((cotes + 1, 18), np.float32)
            q[:, 0], q[:, 1], q[:, 2] = c[0] + np.cos(an) * r, c[1] + h, c[2] + np.sin(an) * r
            q[:, 3], q[:, 4], q[:, 5] = s * np.cos(an) * dh, -s * dr, s * np.sin(an) * dh
            q[:, 6], q[:, 7], q[:, 8] = -np.sin(an), 0, np.cos(an)
            q[:, 9], q[:, 10] = (an - a0) / (a1 - a0) * rep, -l * m.e
            q[:, 11:17] = (m.a, m.b, m.m, *m.t)
            q[:, 17] = self.collision if collision is None else collision
            blocs.append(q)
        i = (np.arange(len(pr) - 1)[:, None] * (cotes + 1) + np.arange(cotes)[None]).ravel()
        k = cotes + 1
        tri = np.concatenate([np.stack([i, i + k + 1, i + 1], 1), np.stack([i, i + k, i + k + 1], 1)])
        self.P.ajoute(np.concatenate(blocs), tri[:, ::-1] if dedans else tri)

    def caillou(self, c, t, m, plat=1.0, collision=False):
        """Éclat de béton : boîte cabossée."""
        m = mat(m)
        al = self.al
        s = np.array([[x, y, z] for x in (-1, 1) for y in (-1, 1) for z in (-1, 1)], float)
        s *= al.uniform(.55, 1.05, (8, 3)) * np.array([1, plat, al.uniform(.6, 1.2)]) * t / 2
        s = s @ rot(al.normal(0, 1, 3), al.uniform(0, 1.2)).T @ rot_y(al.uniform(0, 6.28)).T + np.asarray(c)
        for f in ((4, 5, 7, 6), (1, 0, 2, 3), (2, 6, 7, 3), (0, 1, 5, 4), (1, 3, 7, 5), (0, 4, 6, 2)):
            a, b, cc, d = (s[k] for k in f)
            self.quad(b, a, d, cc, m, 9, collision=collision)

    # ------------------------------------------------------------ découpes
    def carte(self, a, b, c, d, nom, couche="D", teinte=BLANC, vent=0.0, lum=0.0, rep=(1, 1), case=None, pas=9.0,
              opacite=1.0, normale=None, collision=0.0, vent_haut=True):
        """Rectangle texturé avec la planche des découpes. a b c d : bas gauche, bas droit, haut droit, haut gauche."""
        cx, cy, w, h = PLANCHE[nom]
        if case:  # sous-case : (x, y, l, h) en fractions
            cx, cy, w, h = cx + case[0] * w, cy + case[1] * h, case[2] * w, case[3] * h
        a, b, c, d = (np.asarray(x, float) for x in (a, b, c, d))
        n = np.cross(b - a, d - a)
        n = n / (np.linalg.norm(n) + 1e-9)
        nx = max(1, int(math.ceil(np.linalg.norm(b - a) / pas)), int(rep[0]))
        ny = max(1, int(math.ceil(np.linalg.norm(d - a) / pas)), int(rep[1]))
        tg = norme(b - a)
        e = .004
        cols = LARG[couche]
        def bloc(s0, s1, t0, t1, u0, u1, v0, v1):
            s, t = np.array([s0, s1, s1, s0])[:, None], np.array([t0, t0, t1, t1])[:, None]
            pos = a * (1 - s) * (1 - t) + b * s * (1 - t) + c * s * t + d * (1 - s) * t
            q = np.zeros((4, cols), np.float32)
            q[:, 0:3], q[:, 3:6], q[:, 6:9] = pos, n if normale is None else normale, tg
            uu, vv = np.array([u0, u1, u1, u0]), np.array([v0, v0, v1, v1])
            q[:, 9] = (cx + e + uu * (w - 2 * e)) / 8
            q[:, 10] = (cy + h - e - vv * (h - 2 * e)) / 8
            q[:, 11:14] = teinte
            q[:, 14] = (vent * (t[:, 0] if vent_haut else 1 - t[:, 0])) if couche == "D" else opacite
            q[:, 15] = lum
            if couche == "D":
                q[:, 16] = collision
            return q
        qs = []
        for j in range(ny):
            for i in range(nx):
                s0, s1, t0, t1 = i / nx, (i + 1) / nx, j / ny, (j + 1) / ny
                if rep != (1, 1):
                    u0, u1 = s0 * rep[0] % 1, s1 * rep[0] % 1 or 1.0
                    v0, v1 = t0 * rep[1] % 1, t1 * rep[1] % 1 or 1.0
                else:
                    u0, u1, v0, v1 = s0, s1, t0, t1
                qs.append(bloc(s0, s1, t0, t1, u0, u1, v0, v1))
        k = np.arange(len(qs))[:, None] * 4
        tri = np.concatenate([k + [0, 1, 2], k + [0, 2, 3]])
        getattr(self, couche).ajoute(np.concatenate(qs), tri)

    def calque(self, c, n, l, h, nom, haut=(0, 1, 0), r=0.0, dec=.012, **k):
        """Image collée sur une surface : centre c, normale n."""
        n = norme(n)
        x = norme(np.cross(np.asarray(haut, float), n))
        y = np.cross(n, x)
        x, y = x * math.cos(r) + y * math.sin(r), -x * math.sin(r) + y * math.cos(r)
        c = np.asarray(c, float) + n * dec
        k.setdefault("pas", .6)
        self.carte(c - x * l / 2 - y * h / 2, c + x * l / 2 - y * h / 2, c + x * l / 2 + y * h / 2, c - x * l / 2 + y * h / 2, nom, "G", **k)

    def touffe(self, p, t, nom, teinte=BLANC, vent=1.0, n=2, haut=None):
        a0 = self.al.uniform(0, 3.14)
        p = np.asarray(p, float)
        h = np.array([0, (haut or t), 0])
        for i in range(n):
            a = a0 + i * math.pi / n
            d = np.array([math.cos(a), 0, math.sin(a)]) * t / 2
            self.carte(p - d, p + d, p + d + h, p - d + h, nom, teinte=teinte, vent=vent, normale=(0, 1, 0))

    # ------------------------------------------------------------ modèles réutilisables
    def modele(self, f, *a, **k):
        """Construit un objet à l'origine, à poser ensuite autant de fois qu'on veut."""
        m = Monde(int(self.al.integers(1 << 30)))
        f(m, *a, **k)
        assert not m.S.n, "un modèle ne contient pas de surface à lightmap"
        return {c: getattr(m, c).tout(LARG[c]) for c in "PDG"}, list(m.lampes)

    def pose(self, mod, p, r=0.0, e=1.0, teinte=None, incl=None):
        R = rot_y(r) if np.isscalar(r) else np.asarray(r)
        if incl is not None:
            R = rot(incl[0], incl[1]) @ R
        p = np.asarray(p, float)
        E = np.broadcast_to(np.asarray(e, float), 3)
        for c, (v, i) in mod[0].items():
            if len(v):
                w = v.copy()
                w[:, 0:3] = (v[:, 0:3] * E) @ R.T + p
                w[:, 3:6] = v[:, 3:6] @ R.T
                w[:, 6:9] = v[:, 6:9] @ R.T
                if teinte is not None:
                    k = 14 if c == "P" else 11
                    w[:, k:k + 3] *= teinte
                getattr(self, c).ajoute(w, i)
        for (q, coul, ray, por) in mod[1]:
            self.lampes.append((R @ (np.asarray(q) * E) + p, coul, ray, por))

    def lampe(self, p, coul, ray=.1, portee=20.0):
        self.lampes.append((np.asarray(p, float), coul, ray, portee))

    def repere(self, nom, *p, **k):
        self.reperes.setdefault(nom, []).append(dict(p=[round(float(x), 3) for x in p], **k))

    # ------------------------------------------------------------ export vers le calcul de lumière
    def exporte(self, chemin):
        S, Si = self.S.tout(21)
        P, Pi = self.P.tout(18)
        D, Di = self.D.tout(17)
        G, Gi = self.G.tout(16)
        ch = np.array(self.charts, np.float32).reshape(-1, 14)
        la = np.array([[*p, *c, r, d] for p, c, r, d in self.lampes], np.float32).reshape(-1, 8)
        with open(chemin, "wb") as f:
            np.array([len(S), len(Si), len(P), len(Pi), len(D), len(Di), len(G), len(Gi), len(ch), len(la)], np.int32).tofile(f)
            for t in (S, Si, P, Pi, D, Di, G, Gi, ch, la):
                t.tofile(f)
        return dict(S=(S, Si), P=(P, Pi), D=(D, Di), G=(G, Gi), charts=ch)


# ---------------------------------------------------------------- formes utiles
def rect(x, y, l, h):
    return box(x, y, x + l, y + h)


def breche(x, y, rx, ry, al, n=18, k=.28):
    """Trou aux bords déchiquetés."""
    a = np.sort(np.linspace(0, 2 * np.pi, n, endpoint=False) + al.uniform(-.1, .1, n))
    r = 1 + al.uniform(-k, k, n)
    p = Polygon(np.stack([x + np.cos(a) * rx * r, y + np.sin(a) * ry * r], 1))
    return p if p.is_valid else p.buffer(0)


def arche(x, l, h, n=9):
    """Ouverture en plein cintre posée au sol."""
    a = np.linspace(0, np.pi, n)
    r = l / 2
    return Polygon([(x - r, -.01), (x + r, -.01)] + [(x + math.cos(t) * r, h - r + math.sin(t) * r) for t in a])


def creneaux(p, al, pas=.5, k=.22):
    """Rend irréguliers les bords d'un polygone (dalle arrachée)."""
    q = []
    c = np.asarray(p.exterior.coords)
    for a, b in zip(c[:-1], c[1:]):
        L = np.linalg.norm(b - a)
        n = max(1, int(L / pas))
        for i in range(n):
            q.append(a + (b - a) * i / n + (al.uniform(-k, k, 2) if i else 0))
    r = Polygon(q)
    return r if r.is_valid else r.buffer(0)
