#!/usr/bin/env python3
"""`make textures`: fetch the scanned CC0 material sets the ship is painted with and pack them
for Godot into assets/textures/NAME/ (#874).

Every set is a Poly Haven texture (polyhaven.com, CC0), listed in SETS below and recorded in
assets/LICENSES.md. For each one this writes, at SIZE pixels a side:

  NAME_detail.jpg  the scan's base colour as its luminance about its mean, mean at half grey:
                   the paint's colour is the palette's (ArtPalette, the ship's vertex colours)
                   and the scan gives only its grain, wear and grime (ship.gdshaderinc reads
                   twice the texel as a multiplier)
  NAME_normal.jpg  tangent-space normal, OpenGL (Y up) as Godot reads it, as scanned
  NAME_orm.jpg     R ambient occlusion, G roughness, B metal: the scan's own arm map

and nothing else: no map is painted or generated. Needs Pillow (`pip install pillow`).
Downloads are kept in CACHE (default: a folder in the system's temp directory) and fetched
once. The requests carry a generic User-Agent and nothing of this project.
"""

import argparse
import os
import sys
import tempfile
import urllib.request

from PIL import Image, ImageOps, ImageStat

AGENT = "texture-fetch/1.0"
SOURCE = "https://dl.polyhaven.org/file/ph-assets/Textures/jpg/{res}/{name}/{name}_{map}_{res}.jpg"
SIZE = 1024
QUALITY = 90

# name in assets/textures: Poly Haven asset. Each is laid at its scan's real size
# (ShipArt.SCANS says how wide and on which finishes).
SETS = {
    "grain": "oak_veneer_01",
    "paint": "green_metal_rust",
    "matchboard": "white_planks_clean",
}


def fetch(cache, name, which):
    """One 1K map of a Poly Haven texture, downloaded once into the cache."""
    url = SOURCE.format(res="1k", name=name, map=which)
    path = os.path.join(cache, os.path.basename(url))
    if not os.path.exists(path):
        request = urllib.request.Request(url, headers={"User-Agent": AGENT})
        with urllib.request.urlopen(request, timeout=60) as response:
            data = response.read()
        with open(path, "wb") as out:
            out.write(data)
    return Image.open(path)


def detail(diffuse):
    """The base colour's luminance about its mean, the mean at half grey."""
    grey = ImageOps.grayscale(diffuse.convert("RGB"))
    mean = max(ImageStat.Stat(grey).mean[0], 1.0)
    return grey.point(lambda v: max(0, min(255, round(v * 127.5 / mean))))


def pack(cache, out_dir, name, source):
    folder = os.path.join(out_dir, name)
    os.makedirs(folder, exist_ok=True)
    maps = {
        "detail": detail(fetch(cache, source, "diff")),
        "normal": fetch(cache, source, "nor_gl").convert("RGB"),
        "orm": fetch(cache, source, "arm").convert("RGB"),
    }
    for kind, image in maps.items():
        if image.size != (SIZE, SIZE):
            image = image.resize((SIZE, SIZE), Image.LANCZOS)
        image.save(os.path.join(folder, f"{name}_{kind}.jpg"), quality=QUALITY)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", default="assets/textures")
    parser.add_argument("--cache", default=os.path.join(tempfile.gettempdir(), "texture-fetch"))
    parser.add_argument("names", nargs="*", help="sets to fetch (default: all)")
    args = parser.parse_args()
    os.makedirs(args.cache, exist_ok=True)
    for name in args.names or SETS:
        if name not in SETS:
            sys.exit(f"no set {name}: {', '.join(SETS)}")
        pack(args.cache, args.out, name, SETS[name])
        print(f"{name}: {SETS[name]}")


if __name__ == "__main__":
    main()
