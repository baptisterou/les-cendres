#!/usr/bin/env python3
"""Modèles scannés de Poly Haven (licence CC0) : rochers, souches et objets, en glTF avec textures 1k.
Usage : python3 pc/tools/monde/modeles_scans.py   (réseau vers api.polyhaven.com et dl.polyhaven.org)"""
import json
import urllib.request
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent.parent / "assets/scans"
LISTE = ["rock_07", "boulder_01", "namaqualand_boulder_04", "rock_moss_set_01", "rock_moss_set_02", "tree_stump_01",
         "Barrel_01", "old_tyre", "metal_toolbox", "portable_generator", "propane_tank", "ammo_box", "plastic_crate_03"]


def lis(url):
    return urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "game-asset-build"}), timeout=180).read()


for nom in LISTE:
    d = OUT / nom
    if (d / f"{nom}.gltf").exists():
        continue
    f = json.loads(lis(f"https://api.polyhaven.com/files/{nom}"))["gltf"]["1k"]["gltf"]
    d.mkdir(parents=True, exist_ok=True)
    (d / f"{nom}.gltf").write_bytes(lis(f["url"]))
    for chemin, x in f.get("include", {}).items():
        p = d / chemin
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_bytes(lis(x["url"]))
    print(nom, sum(q.stat().st_size for q in d.rglob("*") if q.is_file()) // 1024, "Ko")
(OUT / "SOURCES.txt").write_text("Modèles scannés : Poly Haven (polyhaven.com), licence CC0.\n" + "\n".join(LISTE) + "\n")

# Après le premier import par Godot, les textures des modèles passent en compression avec pertes (sinon 65 Mo de plus dans le jeu) :
# relancer ce script puis l'import.
for f in OUT.glob("*/textures/*.import"):
    t = f.read_text()
    f.write_text(t.replace("compress/mode=0", "compress/mode=1").replace("compress/lossy_quality=0.7", "compress/lossy_quality=0.8")
                 .replace("mipmaps/generate=false", "mipmaps/generate=true").replace("detect_3d/compress_to=1", "detect_3d/compress_to=0"))
