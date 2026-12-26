#!/usr/bin/env python3
"""Écrit les réglages d'import des textures (tableaux compressés, lightmaps sans mipmaps)."""
from pathlib import Path
A = Path(__file__).resolve().parent.parent / "assets"
TAB = """[remap]

importer="2d_array_texture"
type="CompressedTexture2DArray"

[deps]

source_file="res://assets/matieres/{n}.png"

[params]

compress/mode=2
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/channel_pack=1
mipmaps/generate=true
mipmaps/limit=-1
slices/horizontal=4
slices/vertical=6
"""
TEX = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="res://assets/{n}"

[params]

compress/mode={mode}
compress/high_quality=false
compress/lossy_quality={q}
compress/hdr_compression=1
compress/normal_map=2
compress/channel_pack=0
mipmaps/generate={mip}
mipmaps/limit=-1
roughness/mode=1
process/fix_alpha_border=false
process/premult_alpha=false
process/size_limit=0
detect_3d/compress_to=0
"""
for n in ("couleur", "relief"):
    (A / f"matieres/{n}.png.import").write_text(TAB.format(n=n))
(A / "matieres/decoupes.png.import").write_text(TEX.format(n="matieres/decoupes.png", mode=2, q=.7, mip="true"))
(A / "matieres/bruit.png.import").write_text(TEX.format(n="matieres/bruit.png", mode=0, q=.7, mip="true"))
for f in (A / "cartes").glob("*/*.webp"):
    (f.parent / (f.name + ".import")).write_text(TEX.format(n=f.relative_to(A), mode=1, q=.92 if "lum" in f.name else .85, mip="false"))
