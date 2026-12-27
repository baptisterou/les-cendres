#!/usr/bin/env python3
"""Reprend les trois grands lieux du jeu mobile (sanatorium, centrale, galerie) comme modules de la baie :
même géométrie, lumière du ciel recalculée, abords rognés pour se fondre dans le relief.
Usage : python3 pc/tools/monde/grands.py [noms] [--vite]"""
import importlib
import sys
import numpy as np
import outils
import plan
import kit


def un(nom, qualite):
    m = importlib.import_module(nom)
    maille = kit.Monde(1).maille

    class Grand(outils.Module):
        def __init__(self, graine=1):
            super().__init__(graine)
            self.maille = maille
    m.Monde = Grand
    M, amb = m.batir()
    x0, z0, x1, z1 = plan.GRANDS[nom]["rect"]
    dy = plan.GRANDS[nom]["p"][1]

    def garde(q):
        return (q[:, 0] > x0) & (q[:, 0] < x1) & (q[:, 2] > z0) & (q[:, 2] < z1)
    outils.cuis(M, "grand_" + nom, qualite, (48.0, 4000.0, 48.0), garde)


if __name__ == "__main__":
    q = [a for a in sys.argv[1:] if a[0] != "-"] or list(plan.GRANDS)
    outils.albedos()
    for n in q:
        un(n, .10 if "--vite" in sys.argv else .35)
