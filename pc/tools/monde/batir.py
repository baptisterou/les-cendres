#!/usr/bin/env python3
"""Bâtit et éclaire les modules. Usage : python3 pc/tools/monde/batir.py [noms ou préfixes...] [--vite]
Résultat dans /tmp/pc/mod/<nom>, repris par tools/assembler.gd."""
import importlib
import sys
from multiprocessing import Pool
import outils
import catalogue


def un(a):
    nom, vite = a
    mod, f, k, graine = catalogue.MODULES[nom]
    M = outils.Module(graine)
    getattr(importlib.import_module(mod), f)(M, **k)
    if "--compte" in sys.argv:
        print(nom, {c: sum(map(len, getattr(M, c).t)) if hasattr(getattr(M, c), "t") else 0 for c in "SPDG"}, flush=True); return
    outils.cuis(M, nom, .12 if vite else .45)


if __name__ == "__main__":
    q = [a for a in sys.argv[1:] if a[0] != "-"]
    noms = [n for n in catalogue.MODULES if not q or any(n.startswith(x) for x in q)]
    outils.albedos()
    vite = "--vite" in sys.argv
    with Pool(3) as p:
        for _ in p.imap_unordered(un, [(n, vite) for n in noms], chunksize=1):
            pass
