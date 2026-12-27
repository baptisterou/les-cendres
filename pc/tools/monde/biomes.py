"""Les biomes : la campagne du monde entier (baie et Corrèze) découpée en pays bien distincts.

À lancer après correze.py. Lit le relief, les masques et les arbres déjà plantés ; écrit
  assets/monde/biomes.png   teinte du sol (RVB) et sa force (A), 3 m par point : parcelles, rangs, landes
  assets/monde/biomes.json  les pays, pour le jeu (nom, centre, biome)
  assets/monde/arbres.bin   les mêmes arbres, plus les haies, vergers, vignes, landes...
  assets/monde/carte.png    la carte, légèrement teintée par pays
"""
import json
import shutil
from pathlib import Path
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, uniform_filter
from scipy.spatial import cKDTree
import plan as P

A = Path(__file__).resolve().parent.parent.parent / "assets/monde"
TMP = Path("/tmp/pc")
N, PAS, DEMI = P.N, P.PAS, P.DEMI
NORD = 4416.0
NZ = int(NORD / PAS)
NT = NZ + N
Z0 = -DEMI - NORD
al = np.random.default_rng(1980)

PRAIRIE, CULTURES, LAVANDE, VERGERS, VIGNES, LANDE, PINEDE, MARAIS, GARRIGUE, ALPAGE, PREBOIS, SAPINIERE = range(12)
NOMS = ["Le bocage", "Les grandes cultures", "Les lavandes", "Les vergers", "Les vignes", "La lande", "La pinède", "Le marais", "La garrigue", "Les alpages", "Les prés-bois", "La sapinière"]
# espèces : sapin0 sapin1 chene0 chene1 pin bouleau platane palmier mort buisson0 buisson1 buisson2
S0, S1, C0, C1, PIN, BOU, PLA, PAL, MORT, B0, B1, B2 = range(12)


def bruit(s, graine):
    g = gaussian_filter(np.random.default_rng(graine).standard_normal((NT, N)).astype(np.float32), s, mode="wrap")
    return g / g.std()


def pays(H, mer, cours):
    """Un pavage tremblé de grandes cellules ; chaque cellule reçoit le biome permis le moins vu chez ses voisines."""
    pas = 760.0
    gx, gz = np.meshgrid(np.arange(-DEMI + pas / 2, DEMI, pas), np.arange(Z0 + pas / 2, DEMI, pas))
    g = np.stack([gx.ravel(), gz.ravel()], 1) + al.uniform(-240, 240, (gx.size, 2))
    X = (-DEMI + np.arange(N) * PAS)[None, :] + bruit(34, 1) * 150
    Z = (Z0 + np.arange(NT) * PAS)[:, None] + bruit(34, 2) * 150
    _, idx = cKDTree(g).query(np.stack([X.ravel(), Z.ravel()], 1).astype(np.float32), workers=-1)
    idx = idx.reshape(NT, N)
    n = len(g)
    terre = H > 3.2
    cnt = np.bincount(idx[terre], minlength=n).astype(float)
    alt = np.bincount(idx[terre], H[terre], n) / np.maximum(cnt, 1)
    cote = np.bincount(idx[terre], mer[terre], n) / np.maximum(cnt, 1)
    humide = np.bincount(idx[terre], (cours[terre] < 60).astype(float), n) / np.maximum(cnt, 1)
    bio = np.full(n, -1)
    ordre = np.argsort(g[:, 1] * 7 + g[:, 0])
    tree = cKDTree(g)
    for k in ordre:
        if cnt[k] < 400:
            continue
        cz = g[k, 1] < -DEMI - 150
        if cz:                                               # Limousin : bocage, vergers de pommiers, landes des hauteurs, tourbières, sapinières
            permis = [PRAIRIE, VERGERS, CULTURES, PREBOIS, SAPINIERE]
            if alt[k] > np.percentile(alt[(g[:, 1] < -DEMI) & (cnt > 400)], 60): permis += [LANDE, LANDE]
            if humide[k] > .10: permis += [MARAIS]
        elif alt[k] > 250:
            permis = [ALPAGE, LANDE]
        elif cote[k] < 420:                                  # le littoral
            permis = [GARRIGUE, PINEDE, VIGNES, LAVANDE] + ([MARAIS] if alt[k] < 22 else [])
        else:                                                # l'arrière-pays de la baie
            permis = [CULTURES, LAVANDE, VIGNES, VERGERS, GARRIGUE, PINEDE, PRAIRIE] + ([LANDE] if alt[k] > 120 else [])
        vois = [bio[j] for j in tree.query_ball_point(g[k], 1500) if bio[j] >= 0]
        tous = np.bincount(bio[bio >= 0], minlength=12)
        bio[k] = min(permis, key=lambda b: (vois.count(b) * 10 + tous[b] + al.random() * .5))
    B = np.where(bio[idx] < 0, PRAIRIE, bio[idx])
    return B, idx, g, bio


def main():
    H = np.fromfile(A / "hauteur.bin", np.float32).reshape(NT, N)
    MK = np.asarray(Image.open(A / "masques.png"))
    camp = np.concatenate([np.load(TMP / "cz_campagne.npy"), np.load(TMP / "baie_campagne.npy")])
    eau_cz = np.concatenate([np.load(TMP / "cz_eau.npy"), np.zeros((N, N), bool)])
    mer = distance_transform_edt(H > .5) * PAS
    cours = distance_transform_edt(~eau_cz) * PAS
    cours[NZ:] = np.minimum(cours[NZ:], 1e4)
    gy, gx = np.gradient(H, PAS); pente = np.hypot(gx, gy)
    B, idx, g, bio = pays(H, mer, cours)
    bois = MK[..., 0] > 110
    libre0 = camp & (H > 2.0)                               # pour les rochers : les pentes raides comptent aussi
    camp &= (H > 3.2) & (pente < .6)
    ouvert = camp & ~bois

    # ---------------------------------------------------------- parcelles
    w1, w2 = bruit(9, 3) * 22, bruit(9, 4) * 22
    U = (np.arange(N) * PAS)[None, :] + w1; V = (np.arange(NT) * PAS)[:, None] + w2
    LU, LV = 132.0, 96.0
    pu, pv = np.floor(U / LU).astype(int) + 2, np.floor(V / LV).astype(int) + 2
    bord = np.minimum(np.minimum(U % LU, LU - U % LU), np.minimum(V % LV, LV - V % LV))
    tab = al.random((pv.max() + 3, pu.max() + 3, 4)).astype(np.float32)
    r1, r2, r3 = tab[pv, pu, 0], tab[pv, pu, 1], tab[pv, pu, 2]
    I, J = np.meshgrid(np.arange(N), np.arange(NT))
    sens = r2 < .5
    rang = np.where(sens, J, I)                              # numéro du rang dans la parcelle
    long = np.where(sens, I, J)
    fin, moyen, gros = bruit(1.2, 5), bruit(5, 6), bruit(18, 7)
    hasard = al.random((NT, N)).astype(np.float32)

    T = np.zeros((NT, N, 4), np.float32)                     # teinte linéaire, force

    def peins(m, coul, force, grain=.06):
        c = np.asarray(coul, np.float32)
        T[m, :3] = c * (1 + grain * fin[m, None]); T[m, 3] = force

    def tacheté(m, couls, seuils, force):
        v = moyen * .7 + gros * .5
        for c, s in zip(couls, seuils):
            peins(m & (v > s), c, force)

    arbres = []                                              # (masque de cases, espèce, échelle mini, maxi)

    def plante(m, esp, e0=.8, e1=1.2):
        arbres.append((m & ouvert, esp, e0, e1))

    haie = (bord < 2.2) & ouvert
    chemin = (bord < 3.4) & ~haie

    # bocage : prés de toutes les nuances, haies partout
    m = B == PRAIRIE
    for k, c in enumerate([(.30, .42, .12), (.42, .46, .14), (.22, .36, .10), (.50, .47, .18)]):
        peins(m & ((r1 * 4).astype(int) == k), c, .55)
    peins(m & (r1 > .88) & (rang % 3 == 0), (.60, .52, .22), .8)                      # foin fauché, en andains
    plante(m & haie & (hasard < .62), [C1, B0, B1, C0, B2, BOU], .7, 1.2)
    plante(m & ~haie & (hasard < .0022), [C0, C1, C1, BOU], .9, 1.4)

    # grandes cultures : blé, colza, tournesol, labours, luzerne, chaumes
    m = B == CULTURES
    k = (r1 * 6).astype(int)
    peins(m & (k == 0), (.68, .50, .16), .95); peins(m & (k == 0) & (rang % 4 == 0), (.56, .40, .12), .95)      # blé, traces de roues
    peins(m & (k == 1), (.80, .66, .04), .95)                                                               # colza
    peins(m & (k == 2), (.20, .30, .08), .95); peins(m & (k == 2) & (rang % 2 == 0), (.74, .52, .05), .95)       # tournesols
    peins(m & (k == 3), (.20, .13, .08), .95); peins(m & (k == 3) & (rang % 2 == 0), (.27, .18, .11), .95)       # labour
    peins(m & (k == 4), (.16, .36, .08), .95); peins(m & (k == 4) & (rang % 5 == 0), (.12, .28, .06), .95)       # luzerne
    peins(m & (k == 5), (.72, .62, .36), .95); peins(m & (k == 5) & (rang % 3 == 0), (.60, .50, .28), .95)       # chaumes
    peins(m & chemin, (.42, .34, .24), .9)
    plante(m & haie & (r3 < .4) & (hasard < .55), [C1, B0, B1, C0, B2, PLA], .7, 1.2)
    plante(m & haie & (r3 > .85) & (long % 4 == 0), [PLA], 1.0, 1.25)                 # alignements de platanes

    # lavandes : rangs mauves sur terre claire, quelques blés, oliveraies, haies de cyprès
    m = B == LAVANDE
    lav = m & (r1 < .62)
    peins(lav, (.44, .34, .24), .95); peins(lav & (rang % 2 == 0), (.30, .16, .52), .97, .12)
    peins(m & (r1 >= .62) & (r1 < .80), (.70, .52, .17), .95)
    oli = m & (r1 >= .80)
    peins(oli, (.46, .40, .24), .8)
    plante(oli & ~haie & (rang % 3 == 1) & (long % 3 == 1), [C0, C1], .42, .56)
    peins(m & chemin, (.50, .42, .30), .9)
    plante(m & haie & (r3 < .45), [S1], .55, .8)

    # vergers : pommiers alignés sur herbe tondue
    m = B == VERGERS
    peins(m, (.24, .40, .10), .6); peins(m & (rang % 3 == 1), (.20, .32, .09), .7)
    ver = m & ~haie & ~chemin & (r1 < .82)
    plante(ver & (rang % 3 == 1) & (long % 3 == 1) & (hasard < .93), [C0, PLA, C1], .40, .52)
    peins(m & (r1 >= .82), (.52, .48, .16), .7)
    plante(m & haie & (hasard < .5), [C1, B0, B1, B2, BOU], .7, 1.1)

    # vignes : rangs serrés sur terre ocre, murets de buissons
    m = B == VIGNES
    vig = m & (r1 < .86) & ~haie & ~chemin
    peins(m, (.50, .36, .20), .95); peins(vig & (rang % 2 == 0), (.20, .34, .08), .95)
    plante(vig & (rang % 2 == 0) & (long % 2 == 0) & (hasard < .8), [B0, B1, B2], .5, .68)
    plante(m & (r1 >= .86) & (hasard < .012), [C0, PIN], .6, 1.0)
    peins(m & chemin, (.56, .46, .32), .9)
    plante(m & haie & (r3 < .25) & (long % 3 == 0), [S1], .6, .8)

    # lande : bruyère, genêts, fougère rousse
    m = B == LANDE
    tacheté(m, [(.34, .30, .13), (.42, .18, .34), (.50, .24, .42), (.62, .50, .08), (.40, .24, .10)], [-9, -.35, .35, 1.0, 1.45], .88)
    plante(m & (hasard < .020 + .02 * (moyen > .6)), [B0, B1, B2], .5, 1.1)
    plante(m & (hasard > .9965), [PIN, BOU, BOU, MORT, S1], .7, 1.2)

    # pinède claire : pins parasols sur un tapis d'aiguilles
    m = B == PINEDE
    tacheté(m, [(.36, .24, .11), (.44, .30, .14), (.30, .30, .12)], [-9, .1, .9], .8)
    plante(m & (hasard < .050 * (gros > -.6)), [PIN, PIN, PIN, PIN, B1], .8, 1.35)

    # marais et tourbière : mousses, joncs, eaux noires
    m = B == MARAIS
    tacheté(m, [(.13, .17, .06), (.24, .30, .07), (.40, .44, .10), (.035, .045, .04)], [-9, -.2, .6, 1.15], .92)
    plante(m & (hasard < .030), [B2, B0, B2, B1], .45, .9)
    plante(m & (hasard > .994), [BOU, MORT, MORT, BOU], .7, 1.1)

    # garrigue : pierre claire, touffes sèches, chênes verts nains
    m = B == GARRIGUE
    tacheté(m, [(.52, .45, .29), (.60, .54, .38), (.30, .33, .14), (.66, .60, .46)], [-9, -.1, .7, 1.3], .85)
    plante(m & (hasard < .030), [B0, B1, B2], .45, .95)
    plante(m & (hasard > .9945), [C0, C0, PIN, C1], .42, .7)
    plante(m & (mer < 380) & (hasard > .988) & (hasard < .990), [PAL], .8, 1.2)

    # alpages : herbe rase très verte, semis de fleurs, sapins isolés
    m = B == ALPAGE
    tacheté(m, [(.20, .40, .08), (.28, .46, .10), (.62, .56, .10), (.50, .30, .46)], [-9, .0, 1.25, 1.7], .7)
    plante(m & (hasard < .004 + .03 * (gros > 1.1)), [S0, S1, S0, B1], .7, 1.2)

    # prés-bois : herbe profonde sous de très grands arbres espacés
    m = B == PREBOIS
    tacheté(m, [(.18, .34, .08), (.24, .38, .10), (.32, .38, .12)], [-9, .0, .9], .55)
    plante(m & (rang % 4 == 1) & (long % 4 == 1) & (hasard < .45), [C0, C1, C1, C0, BOU], 1.1, 1.6)
    plante(m & haie & (hasard < .5), [B0, B1, C1, BOU], .7, 1.1)

    # sapinière : plantations en lignes, coupes rases et andains de branches
    m = B == SAPINIERE
    coupe = m & (r1 > .72)
    peins(m & ~coupe, (.10, .15, .06), .8)
    peins(coupe, (.30, .22, .13), .9); peins(coupe & (rang % 4 == 0), (.20, .15, .10), .9)
    plante(m & ~coupe & ~chemin & (rang % 2 == 0) & (long % 2 == 0) & (hasard < .82), [S0, S1], .7, 1.25)
    plante(coupe & (hasard < .008), [MORT, B0, BOU], .6, 1.0)
    peins(m & chemin, (.36, .30, .22), .9)

    T[~camp, 3] = 0                                          # ni ville, ni route, ni pente raide
    T[..., 3] = np.minimum(T[..., 3], np.clip(1.35 - MK[..., 0] / 150., 0, 1))        # les bois gardent leur sol
    T[..., 3] = np.minimum(T[..., 3], uniform_filter(camp.astype(np.float32), 3) ** 2)
    Image.fromarray((np.clip(T, 0, 1) ** np.array([1 / 2.2, 1 / 2.2, 1 / 2.2, 1], np.float32) * 255).astype(np.uint8), "RGBA").save(A / "biomes.png", compress_level=3)

    rochers(H, pente, libre0, B, al)
    # ---------------------------------------------------------- arbres
    old = np.fromfile(TMP / "arbres_avant_biomes.bin", np.float32).reshape(-1, 6).copy()
    oi = ((old[:, 0] + DEMI) / PAS).astype(int).clip(0, N - 1); oj = ((old[:, 2] - Z0) / PAS).astype(int).clip(0, NT - 1)
    ob = B[oj, oi]; oc = camp[oj, oi] | bois[oj, oi]
    r = al.random(len(old))
    change = {LANDE: [PIN, BOU, BOU, B0, MORT], PINEDE: [PIN, PIN, PIN, B1], MARAIS: [BOU, MORT, B2, BOU], GARRIGUE: [PIN, C0, B0, B1], ALPAGE: [S0, S1, S0, S1],
              LAVANDE: [C0, PIN, S1, C1], VIGNES: [C0, PIN, C1, B0], SAPINIERE: [S0, S1, S0, S1], PREBOIS: [C0, C1, C1, BOU]}
    for b, l in change.items():
        m = (ob == b) & oc
        old[m, 3] = np.choose((r[m] * len(l)).astype(int), l)
    hors = ~(bois[oj, oi]) & oc & np.isin(ob, [CULTURES, LAVANDE, VIGNES, VERGERS, SAPINIERE]) & camp[oj, oi]
    old = old[~hors]                                         # les arbres semés au hasard ne restent pas au milieu des rangs
    neufs = []
    pris = np.zeros((NT, N), bool)
    for m, esp, e0, e1 in arbres:
        m = m & ~pris
        pris |= m
        j, i = np.nonzero(m)
        aligne = len(esp) <= 3 and e1 < .7                   # rangs : presque pas de tremblé
        t = .25 if aligne else 1.3
        x = -DEMI + i * PAS + al.uniform(-t, t, len(i)); z = Z0 + j * PAS + al.uniform(-t, t, len(i))
        k = np.asarray(esp)[al.integers(0, len(esp), len(i))]
        neufs.append(np.stack([x, H[j, i] - .08, z, k, al.uniform(0, 6.283, len(i)), al.uniform(e0, e1, len(i))], 1))
    tout = np.concatenate([old] + neufs).astype(np.float32)
    tout.tofile(A / "arbres.bin")
    (TMP / "cz_arbres.taille").write_text(str((A / "arbres.bin").stat().st_size))
    print("arbres", len(old), "+", len(tout) - len(old), "=", len(tout), np.bincount(tout[:, 3].astype(int), minlength=12))

    # ---------------------------------------------------------- pays et carte
    liste = []
    for k in range(len(g)):
        if bio[k] >= 0:
            m = (idx == k) & camp
            if m.sum() > 2500:
                j, i = np.nonzero(m)
                liste.append(dict(b=int(bio[k]), nom=NOMS[bio[k]], x=round(float(-DEMI + i.mean() * PAS)), z=round(float(Z0 + j.mean() * PAS)), ha=round(float(m.sum() * 9 / 1e4))))
    json.dump(liste, open(A / "biomes.json", "w"), ensure_ascii=False)
    terrains(liste, H, tout, camp, B)
    part = np.bincount(B[camp], minlength=12) / camp.sum()
    print("pays", len(liste), {NOMS[k]: round(float(part[k]) * 100) for k in range(12)})
    src = TMP / "carte_avant_biomes.png"
    shutil.copy2(A / "carte.png", src)
    c = np.asarray(Image.open(src).convert("RGB")).astype(np.float32) / 255
    f = gaussian_filter(T[..., 3], 1.5)[..., None] * .30
    tt = np.stack([gaussian_filter(T[..., k], 2.5) for k in range(3)], -1) ** (1 / 2.2)
    c = c * (1 - f) + (tt * .55 + .05) * f
    Image.fromarray((np.clip(c, 0, 1) * 255).astype(np.uint8)).save(A / "carte.png")


NB_ROCHERS = 16                                            # modèles scannés disponibles (scripts/scans.gd)


def rochers(H, pente, libre, B, al):
    """Blocs scannés : en chaos sur les pentes rocheuses, épars dans la lande, la garrigue, les alpages et les marais."""
    amas = bruit(7, 31)
    h = al.random((NT, N)).astype(np.float32)
    p = np.where((pente > .24) & (pente < 1.0), .006 + .03 * (amas > 1.0), 0.0)
    for b, q in ((LANDE, .0016), (GARRIGUE, .0026), (ALPAGE, .0018), (MARAIS, .0006), (PINEDE, .0006), (PREBOIS, .0003)):
        p = np.maximum(p, np.where(B == b, q * (1 + 3 * (amas > 1.0)), 0))
    j, i = np.nonzero((h < p) & libre)
    n = len(j)
    x = -DEMI + i * PAS + al.uniform(-1.4, 1.4, n); z = Z0 + j * PAS + al.uniform(-1.4, 1.4, n)
    gros = al.random(n) ** 3
    e = 1.0 + 4.0 * gros + 2.0 * (amas[j, i] > 1.3) * al.random(n)             # 0,6 à 5 : du caillou au bloc de la taille d'une voiture
    t = np.stack([x, H[j, i], z, al.uniform(0, 6.283, n), e, al.integers(0, NB_ROCHERS, n)], 1).astype(np.float32)
    t.tofile(A / "rochers.bin")
    print("rochers", n)


LIEUX_DITS = ["du Puy-Haut", "de la Combe-Noire", "des Trois-Bornes", "de Malepeyre", "du Mas-Vieux", "de Font-Claire", "des Aubes", "de la Sourde", "du Guet", "de Cantegril", "des Quatre-Vents",
              "de Roquebrune", "du Pas-de-l'Âne", "de Belle-Étoile", "des Sorbiers", "de la Hulotte", "du Bout-du-Monde", "de Peyrelade", "des Graves", "de l'Estang", "du Loup-Pendu", "de Montjoie",
              "des Encombres", "de la Brande", "du Chêne-Seul", "de Sainte-Aube", "des Mille-Sources", "du Diable", "de la Lune", "des Demoiselles", "de Val-Clair", "du Rocher-Gris", "de l'Oustal",
              "des Hirondelles", "de Bramefan", "du Pendu", "de la Fageole", "des Cabanes", "de Tire-Vent", "du Moulin-Mort"]
#           jeu, phrase, hauteur de vol, temps
JEUX = {PRAIRIE: ("fil", "Saute les haies, d'une lumière à l'autre", 21, 8), CULTURES: ("ras", "Rase les épis, vite et bas", 0, 16), LAVANDE: ("fil", "Suis les rangs de lavande", 4, 7),
        VERGERS: ("fil", "Slalome au-dessus des pommiers", 10, 7), VIGNES: ("ras", "File entre les rangs de vigne", 0, 16), LANDE: ("fuyard", "Un feu follet court sur la bruyère", 9, 0),
        PINEDE: ("nuee", "Une luciole sur chaque cime", 30, 70), MARAIS: ("pose", "Tiens-toi immobile sur les eaux noires", 6, 2), GARRIGUE: ("nuee", "Cueille les lucioles avant qu'elles ne s'éteignent", 12, 60),
        ALPAGE: ("figures", "L'alpage est à toi : fais des figures", 0, 2500), PREBOIS: ("fuyard", "Une lumière passe d'un grand arbre à l'autre", 30, 0), SAPINIERE: ("nuee", "Une lumière au-dessus de chaque coupe", 36, 70)}


def terrains(liste, H, arbres, camp, B):
    """Un terrain de vol par pays et un par hameau de Corrèze : plus aucun endroit sans rien à faire."""
    f = A / "zones.json"
    Z = {k: v for k, v in json.load(open(f)).items() if not k.startswith(("pays", "hameau"))}
    cz = json.load(open(A / "correze.json"))["lieux"]
    grands = cKDTree(arbres[arbres[:, 3] < 9][:, [0, 2]])

    def sol(x, z):
        return float(max(H[int(np.clip((z - Z0) / PAS, 0, NT - 1)), int(np.clip((x + DEMI) / PAS, 0, N - 1))], 0))

    def degage(x, z, h):                                     # pas dans une cime : on s'écarte des grands arbres quand on vole bas
        for s in (.8, .6, .4, .2, 0):                         # ni sur un bâtiment ni sur une route : on revient vers le cœur du pays
            if camp[int(np.clip((z - Z0) / PAS, 0, NT - 1)), int(np.clip((x + DEMI) / PAS, 0, N - 1))]: break
            x, z = ici[0] + (x - ici[0]) * s, ici[1] + (z - ici[1]) * s
        if h < 20:
            for _ in range(6):
                d, k = grands.query([x, z])
                if d > 7: break
                v = np.array([x, z]) - grands.data[k]; v = v / (np.linalg.norm(v) + 1e-6)
                x, z = x + v[0] * 4, z + v[1] * 4
        return [round(x, 1), round(sol(x, z) + h, 1), round(z, 1)]

    def loin(x, z, r):
        return all(np.hypot(x - v["c"][0], z - v["c"][1]) > v["r"] + r * .75 for v in Z.values())

    ici = [0.0, 0.0]
    n = 0
    rg = np.random.default_rng(52)
    for p in sorted(liste, key=lambda p: -p["ha"]):
        x, z, b = p["x"], p["z"], p["b"]
        j, i = int((z - Z0) / PAS), int((x + DEMI) / PAS)
        if not camp[j, i] or B[j, i] != b:                    # le centre de gravité peut tomber hors du pays : on prend le point libre le plus proche
            jj, ii = np.nonzero(camp[max(0, j - 80):j + 80, max(0, i - 80):i + 80] & (B[max(0, j - 80):j + 80, max(0, i - 80):i + 80] == b))
            if not len(jj): continue
            k = np.argmin(np.hypot(jj - min(j, 80), ii - min(i, 80)))
            j, i = max(0, j - 80) + jj[k], max(0, i - 80) + ii[k]
            x, z = -DEMI + i * PAS, Z0 + j * PAS
        r = 210
        ici[:] = [x, z]
        if not loin(x, z, r): continue
        jeu, mot, h, t = JEUX[b]
        a0 = rg.uniform(0, 6.28)
        if jeu == "fil":                                     # un serpent
            pts = [degage(x + np.cos(a0) * (u - 5.5) * 30 - np.sin(a0) * np.sin(u * 1.4) * 34, z + np.sin(a0) * (u - 5.5) * 30 + np.cos(a0) * np.sin(u * 1.4) * 34, h) for u in range(12)]
        elif jeu == "fuyard":                                # une boucle fermée
            pts = [degage(x + np.cos(a0 + u * 6.2832 / 12) * (110 + 30 * np.sin(u * 2.1)), z + np.sin(a0 + u * 6.2832 / 12) * (110 + 30 * np.sin(u * 2.1)), h) for u in range(12)]
            pts.append(pts[0])
        elif jeu == "nuee":
            pts = [degage(x + np.cos(a0 + u * 2.4) * (30 + u * 13), z + np.sin(a0 + u * 2.4) * (30 + u * 13), h) for u in range(10)]
        elif jeu == "pose":
            pts = [degage(x + np.cos(a0 + u * 2.1) * 70, z + np.sin(a0 + u * 2.1) * 70, h) for u in range(3)]
        else:
            pts = []
        if z < -DEMI and cz:
            l = min(cz, key=lambda l: np.hypot(l[1] - x, l[2] - z))
            de = (" d'" if l[0][0] in "AEIOUYÉHaeiouyéh" else " de ") + l[0]
            de = de.replace(" de Le ", " du ").replace(" de Les ", " des ")
        else:
            de = " " + LIEUX_DITS[n % len(LIEUX_DITS)]
        Z[f"pays{n}"] = dict(nom=NOMS[b] + de, c=[round(float(x), 1), round(float(z), 1)], r=r, jeu=jeu, mot=mot, t=t, pts=pts)
        n += 1
    m = 0
    for nom, x, z in cz:                                     # chaque hameau : des lumières au-dessus des toits
        if not loin(x, z, 120): continue
        a0 = rg.uniform(0, 6.28)
        pts = [[round(x + np.cos(a0 + u * .785) * 55, 1), round(sol(x + np.cos(a0 + u * .785) * 55, z + np.sin(a0 + u * .785) * 55) + 24 + 5 * (u % 2), 1), round(z + np.sin(a0 + u * .785) * 55, 1)] for u in range(8)]
        Z[f"hameau{m}"] = dict(nom=nom, c=[x, z], r=130, jeu="nuee", mot="Une lumière veille sur chaque toit", t=45, pts=pts)
        m += 1
    json.dump(Z, open(f, "w"), ensure_ascii=False)
    print("terrains de vol :", len(Z), "dont pays", n, "hameaux", m)
    # ce qu'il reste de vide : la plus grande distance d'un point de terre à une chose à faire
    D = np.ones((NT // 4, N // 4), bool)
    for v in Z.values():
        D[int(np.clip((v["c"][1] - Z0) / 12, 0, NT // 4 - 1)), int(np.clip((v["c"][0] + DEMI) / 12, 0, N // 4 - 1))] = False
    d = distance_transform_edt(D) * 12
    terre = H[::4, ::4][:NT // 4, :N // 4] > 3
    # dans les creux qui restent : des guirlandes d'éclats à cueillir, tous les 260 m
    fils = []
    for gz in np.arange(Z0 + 130, DEMI, 260):
        for gx in np.arange(-DEMI + 130, DEMI, 260):
            x, z = gx + rg.uniform(-70, 70), gz + rg.uniform(-70, 70)
            x, z = float(np.clip(x, -DEMI + 20, DEMI - 20)), float(np.clip(z, Z0 + 20, DEMI - 20))
            j, i = int((z - Z0) / 12), int((x + DEMI) / 12)
            if not terre[j, i] or d[j, i] < 300: continue
            libre = camp[int((z - Z0) / PAS), int((x + DEMI) / PAS)]
            a0 = rg.uniform(0, 6.28)
            ici[:] = [x, z]
            fils.append([degage(x + np.cos(a0) * (u - 2.5) * 5, z + np.sin(a0) * (u - 2.5) * 5, (6 if libre else 34) + 2.5 * np.sin(u * 1.05)) for u in range(6)])
    json.dump(fils, open(A / "guirlandes.json", "w"))
    print("guirlandes d'éclats :", len(fils))
    print("terre à plus de 500 m d'un terrain de vol : %.1f %%, au pire %d m" % (100 * (d[terre] > 500).mean(), d[terre].max()))


if __name__ == "__main__":
    main()
