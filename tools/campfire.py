"""Cuts the painted sheet of the campfire (4 x 2 pictures: the hearth, then seven flames) for the start menu.
    python tools/campfire.py sheet.png     -> textures/title/campfire.png, campfire_front.png, campfire_flames.png
campfire_front is the front of the hearth once more, to put over the foot of the flames."""
import os
import sys

import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures", "title")
WIDE = 460          # of the hearth
CELL = (360, 440)   # of a flame
FRONT = (0.54, 0.72)  # where the front starts and is solid, as part of the height


def cells(im):
    w, h = im.width / 4, im.height / 2
    for i in range(8):
        x, y = i % 4, i // 4
        c = im.crop((round(x * w), round(y * h), round((x + 1) * w), round((y + 1) * h)))
        a = np.asarray(c.getchannel("A"))
        ys, xs = np.nonzero(a > 40)
        yield c.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def main():
    os.makedirs(OUT, exist_ok=True)
    all_ = list(cells(Image.open(sys.argv[1]).convert("RGBA")))
    hearth = all_[0]
    hearth = hearth.resize((WIDE, round(hearth.height * WIDE / hearth.width)), Image.LANCZOS)
    hearth.save(os.path.join(OUT, "campfire.png"), optimize=True)
    a = np.asarray(hearth).copy()
    t = np.linspace(0, 1, a.shape[0])[:, None]
    a[..., 3] = (a[..., 3] * np.clip((t - FRONT[0]) / (FRONT[1] - FRONT[0]), 0, 1)).astype(np.uint8)
    Image.fromarray(a).save(os.path.join(OUT, "campfire_front.png"), optimize=True)
    # one scale for all flames, standing on the same line, with the weight of their foot in the middle
    flames = all_[1:]
    s = min(CELL[1] / max(f.height for f in flames), CELL[0] / max(f.width for f in flames)) * 0.96
    sheet = Image.new("RGBA", (CELL[0] * len(flames), CELL[1]))
    for i, f in enumerate(flames):
        f = f.resize((round(f.width * s), round(f.height * s)), Image.LANCZOS)
        foot = np.asarray(f.getchannel("A"), float)[int(f.height * .7):].sum(axis=0)
        mid = (foot * np.arange(f.width)).sum() / foot.sum()
        x = int(np.clip(round(CELL[0] / 2 - mid), 0, CELL[0] - f.width))
        sheet.alpha_composite(f, (CELL[0] * i + x, CELL[1] - f.height))
    sheet.save(os.path.join(OUT, "campfire_flames.png"), optimize=True)
    print(hearth.size, sheet.size)


main()
