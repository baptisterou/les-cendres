"""Écrit scripts/perles.gd : perles semées sur le chemin par tools/elan.cpp, plus quelques gerbes à la main."""
import math, os, sys
L = [tuple(map(float, l.split())) for l in open(sys.argv[1])]
L += [(-7.4, 2.4 + i * .7) for i in range(4)]                                                          # au-dessus de la bouée
L += [(3.2 + 1.5 * math.cos(math.tau * i / 6), 18.2 + 1.5 * math.sin(math.tau * i / 6)) for i in range(6)]  # autour d'une bulle
L += [(1.0 + i * .8, 49.0 + .35 * math.sin(i * math.pi / 4)) for i in range(5)]                          # au-dessus du parapluie
G = []
for x, y in L:
    if all(math.hypot(x - a, y - b) > .75 for a, b in G): G.append((x, y))
with open(os.path.join(os.path.dirname(__file__), "..", "scripts", "perles.gd"), "w") as f:
    f.write("class_name Perles\nextends RefCounted\n## Écrit par tools/perles.py, ne pas modifier à la main.\n\nconst LIEUX: Array[Vector2] = [\n")
    for i in range(0, len(G), 6): f.write("\t" + ", ".join("Vector2(%.2f, %.2f)" % g for g in G[i:i + 6]) + ",\n")
    f.write("]\n")
print(len(G), "perles")
