"""Tous les modules de la baie : nom -> (fichier, fonction, réglages, graine)."""
MODULES = {}


def _a(nom, mod, f, g=1, **k):
    MODULES[nom] = (mod, f, k, g)


# immeubles de ville : façade, longueur, étages, boutique, toit
for i, (st, L, n, b, t, fr) in enumerate([
        ("haussmann", 20, 6, "cafe", "mansarde", None), ("haussmann", 16, 6, "librairie", "mansarde", "fresque_ville"), ("haussmann", 24, 5, None, "mansarde", None),
        ("crepi", 14, 5, "boulangerie", "tuiles", None), ("crepi", 18, 4, "epicerie", "tuiles", "fresque_oiseaux"), ("crepi", 12, 6, "coiffeur", "plat", None), ("crepi", 16, 5, None, "tuiles", None),
        ("brique", 16, 5, "disques", "plat", "fresque_oiseaux"), ("brique", 20, 4, "garage", "tuiles", None), ("brique", 14, 6, None, "plat", None),
        ("moderne", 22, 7, "pharmacie", "plat", "fresque_ville"), ("moderne", 18, 9, "photo", "plat", None), ("moderne", 24, 6, None, "plat", None),
        ("colombage", 11, 4, "fleurs", "tuiles", None), ("colombage", 13, 4, "poisson", "tuiles", None), ("colombage", 10, 3, "tabac", "tuiles", None)]):
    _a(f"immeuble{i:02d}", "ville", "immeuble", 100 + i, L=L, niv=n, style=st, boutique=b, toit=t, fresque=fr)
for i, (L, P, n, t) in enumerate([(9, 8, 2, "tuiles"), (12, 8, 2, "tuiles"), (8, 7, 1, "tuiles"), (11, 9, 2, "ardoise"), (10, 8, 1, "ardoise")]):
    _a(f"maison{i}", "ville", "maison", 200 + i, L=L, P=P, niv=n, toit=t, veranda=i != 3)
_a("barre0", "ville", "barre", 300, L=52, niv=10)
_a("barre1", "ville", "barre", 301, L=39, niv=14)
_a("barre2", "ville", "barre", 302, L=65, niv=7)

I = "infra"
for i, (c, g) in enumerate([((.62, .20, .16), 0), ((.24, .40, .56), 1), ((.86, .80, .62), 0), ((.34, .46, .34), 1), ((.90, .58, .20), 0), ((.78, .80, .80), 2), ((.30, .32, .40), 1), ((.46, .22, .34), 2)]):
    _a(f"voiture{i}", I, "voiture", 400 + i, c=c, genre=g, epave=.4 + .05 * i)
_a("camion0", I, "camion", 410); _a("camion1", I, "camion", 411, bache=False); _a("autobus", I, "autobus", 412)
for i, c in enumerate([(.62, .24, .16), (.20, .40, .56), (.86, .62, .22), (.28, .46, .34), (.70, .70, .66)]):
    _a(f"conteneur{i}", I, "conteneur", 420 + i, c=c, ouvert=i % 3 != 2)
_a("portique", I, "portique", 430)
_a("entrepot0", I, "entrepot", 431); _a("entrepot1", I, "entrepot", 432, L=32.0, P=18.0, H=7.0)
for i, c in enumerate([(.24, .42, .56), (.70, .28, .20), (.88, .72, .34)]):
    _a(f"chalutier{i}", I, "bateau_peche", 440 + i, c=c)
_a("cargo", I, "cargo", 445)
for i, (g, c) in enumerate([("voyageurs", (.24, .42, .40)), ("voyageurs", (.72, .66, .50)), ("fret", (.48, .24, .18)), ("fret", (.34, .36, .34))]):
    _a(f"wagon{i}", I, "wagon", 450 + i, genre=g, c=c)
for n in ("lampadaire", "reverbere", "poteau", "pylone", "eolienne", "pale", "chateau_eau", "station_essence", "kiosque", "fontaine", "banc", "abribus", "jeux", "relais_argos", "ponton", "guerite", "camionnette"):
    _a(n, I, n, 460)
for i, c in enumerate([(1.0, .96, .84), (.70, .86, .84), (1.0, .82, .72)]):
    _a(f"caravane{i}", I, "caravane", 480 + i, c=c)
_a("caravane_odette", I, "caravane", 483, allume=True)
for n in ("grande_roue", "roue", "montagnes_russes", "manege", "autos", "chapiteau", "entree_fete", "phare", "maison_gardien", "pont", "barrage", "eglise", "gare", "cinema", "hangar",
          "tour_controle", "coupole", "oreille", "serre_ferme", "grange", "silo", "halle", "pile", "panneau_auto"):
    _a(n, "lieux", n, 500)
for i in range(3):
    _a(f"nacelle{i}", "lieux", "nacelle", 520 + i, i=i)
_a("avion0", "lieux", "avion", 530, genre=0); _a("avion1", "lieux", "avion", 531, genre=1)
A = "arbres"
_a("arbre_sapin0", A, "sapin", 601, h=19.0, t=(1.55, 1.45, 1.2)); _a("arbre_sapin1", A, "sapin", 602, h=13.0, t=(1.9, 1.6, 1.05))
_a("arbre_chene0", A, "feuillu", 603, h=13.0); _a("arbre_chene1", A, "feuillu", 604, h=10.0, ray=4.0, t=(1.25, 1.0, .62), n=100, taille=2.3)
_a("arbre_pin", A, "pin", 605, t=(1.6, 1.45, 1.05)); _a("arbre_bouleau", A, "bouleau", 606)
_a("arbre_platane", A, "feuillu", 607, h=15.0, feuille="buisson", ray=4.6, tronc=.36, n=130, taille=2.7)
_a("arbre_palmier", A, "palmier", 608); _a("arbre_mort", A, "mort", 609)
_a("arbre_buisson0", A, "buisson", 610); _a("arbre_buisson1", A, "buisson", 611, feuille="laurier", r=1.5); _a("arbre_buisson2", A, "buisson", 612, feuille="chene", r=1.9, n=24)

for n in ("cheminee", "haut_fourneau", "citernes", "pont_roulant", "usine", "stade"):
    _a(n, "usine", n, 700)

# terrains de vol (zones.py)
Z = "zones"
for n in ("aqueduc", "arche_roche", "fusee", "arbres_village", "tremplin", "telesiege", "cabine", "gare_tele", "derive", "bassin", "heliostat", "tour_solaire", "presse", "chateau", "biodome", "echangeur",
          "passerelle", "statue", "labyrinthe", "tribune", "silo_missile", "radome", "scene", "tour_son", "fort", "passerelle_mer", "plateforme", "chevalement", "convoyeur", "antenne",
          "moulin", "chapelle", "tour_guet", "menhirs", "tuyaux", "tetes"):
    _a(n, Z, n, 800)
_a("arche_roche1", Z, "arche_roche", 811, l=24.0, h=34.0, e=5.0); _a("arche_roche2", Z, "arche_roche", 812, l=56.0, h=46.0, e=9.0)
_a("orgue0", Z, "orgue", 813); _a("orgue1", Z, "orgue", 814, n=20, h=34.0, r=8.0)
_a("cercle0", Z, "cercle", 815); _a("cercle1", Z, "cercle", 816, R=14.0, e=1.9); _a("cercle2", Z, "cercle", 817, R=11.0, brise=.22)
_a("fuselage0", Z, "fuselage", 818); _a("fuselage1", Z, "fuselage", 819, L=30.0, aile=0); _a("fuselage2", Z, "fuselage", 820, L=36.0, r=3.0)
_a("toboggan0", Z, "toboggan", 821); _a("toboggan1", Z, "toboggan", 822, c=(.92, .45, .25), tours=1.75, H=16.0, R=9.0, sens=-1); _a("toboggan2", Z, "toboggan", 823, c=(.85, .75, .25), tours=3.5, H=31.0, R=13.0)
_a("pilotis0", Z, "pilotis", 824); _a("pilotis1", Z, "pilotis", 825, L=7.0, P=6.0, h=5.6, c=(.62, .34, .28)); _a("pilotis2", Z, "pilotis", 826, L=12.0, P=8.0, h=4.6, c=(.66, .62, .44))
_a("coque0", Z, "coque", 827); _a("coque1", Z, "coque", 828, L=44.0, l=10.0, h=9.0, c=(.24, .36, .46))
_a("portail0", Z, "portail", 829); _a("portail1", Z, "portail", 830, c=(.2, .5, .7))
for i, (h, c) in enumerate(((34.0, ((.85, .28, .22), (.96, .82, .5))), (52.0, ((.22, .42, .62), (.92, .9, .82))), (22.0, ((.42, .56, .34), (.95, .7, .3))))):
    _a(f"ballon{i}", Z, "ballon", 831 + i, H=h, c=c)
