"""Writes the maps the figures are drawn with (#878), from the Unity port's.

    python3 tools/figures/figure_maps.py PORT_ART OUT_DIR

PORT_ART is ../sinking_ship_unity/Assets/Art: Figures/person/Textures and
Figures/woman/Textures hold every map the seven figures share, Textures/tweed the wool the
caps, braces and waistcoats are woven in (Poly Haven's poly_wool_herringbone). Each NAME_base and NAME_normal is
written to OUT_DIR at 1024 at most, 512 for a map with alpha: a colour without alpha and a normal map as JPEG, a
colour with alpha (hair cards, brows) as PNG. The port's HDRP masks are not: their
smoothness is one value a set (Figure.ROUGHNESS has it) and the colours carry the folds.
"""

import os
import sys

from PIL import Image

SIZE = 1024
# Hair cards and brows are small on screen and their alpha keeps a PNG large.
CARD_SIZE = 512
QUALITY = 90
SETS = ("Figures/person/Textures", "Figures/woman/Textures", "Textures/tweed")


def write(source, folder):
    stem, _ = os.path.splitext(os.path.basename(source))
    if not stem.endswith(("_base", "_normal")):
        return
    image = Image.open(source)
    carded = image.mode == "RGBA" and image.getchannel("A").getextrema()[0] < 255
    size = CARD_SIZE if carded else SIZE
    if max(image.size) > size:
        scale = size / max(image.size)
        image = image.resize((round(image.size[0] * scale), round(image.size[1] * scale)), Image.LANCZOS)
    if carded:
        target = os.path.join(folder, stem + ".png")
        image.save(target, optimize=True)
    else:
        target = os.path.join(folder, stem + ".jpg")
        image.convert("RGB").save(target, quality=QUALITY, optimize=True)
    print("figure maps: %s" % target.replace("\\", "/"))


def main():
    if len(sys.argv) != 3:
        raise SystemExit("usage: figure_maps.py PORT_ART OUT_DIR")
    port, folder = sys.argv[1], sys.argv[2]
    os.makedirs(folder, exist_ok=True)
    for kit in SETS:
        maps = os.path.join(port, kit)
        for name in sorted(os.listdir(maps)):
            write(os.path.join(maps, name), folder)


if __name__ == "__main__":
    main()
