"""Small pictures for what monsters can do on the map: loose earth, a molehill and the hole that is left.
  python tools/field_props.py"""
import os
import numpy as np
from PIL import Image

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures", "story", "")
EARTH = [(38, 26, 24), (74, 50, 38), (104, 72, 50), (134, 96, 64), (164, 124, 84)]
rng = np.random.default_rng(4)


def heap(w, h, top, hole=False, flat=False):
    a = np.zeros((h, w, 4), np.uint8)
    cx = (w - 1) / 2
    for y in range(h):
        for x in range(w):
            u = (x - cx) / (w / 2 - 1)
            edge = h - 2 - (h - 3) * max(0, 1 - u * u) ** (.5 if flat else .8)
            if abs(u) >= 1 or y < edge or y > h - 1 - 2 * u * u:
                continue
            light = 2.6 - 1.7 * u - 1.6 * (y - edge) / h + rng.normal(0, .55)
            a[y, x] = (*EARTH[int(np.clip(round(light), 1, 4))], 255)
    if hole:
        for y in range(h):
            for x in range(w):
                if ((x - cx) / (w * .24)) ** 2 + ((y - top) / (h * .2)) ** 2 < 1:
                    a[y, x] = (18, 13, 16, 255)
    solid = a[..., 3] > 0
    line = np.zeros_like(solid)
    line[1:] |= solid[:-1]; line[:-1] |= solid[1:]; line[:, 1:] |= solid[:, :-1]; line[:, :-1] |= solid[:, 1:]
    a[line & ~solid] = (*EARTH[0], 255)
    return a


for name, args in {"loose_earth": (24, 9, 0, False, True), "molehill": (26, 17, 5, False), "mole_hole": (28, 15, 6, True, True), "dug_up": (24, 9, 4, True, True)}.items():
    Image.fromarray(heap(*args)).save(OUT + name + ".png")


def small(sheet, columns, things, split=0.5):
    """Cuts a sheet of drawn props into cells and shrinks each to the size it has on the map. things: name, cell, width.
    split: where the second row starts"""
    im = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "monster_sheets", sheet + ".png")).convert("RGBA")
    w, ys = im.width / columns, [0, split * im.height, im.height]
    for name, at, wide in things:
        # a cell (column, row), or a box in pixels
        c = im.crop(at if len(at) == 4 else (int(at[0] * w), int(ys[at[1]]), int((at[0] + 1) * w), int(ys[at[1] + 1])))
        mask = c.getchannel("A").point(lambda v: 255 if v > 100 else 0)
        c = c.crop(mask.getbbox())
        p = np.asarray(c).astype(float)
        p[..., :3] *= p[..., 3:] / 255
        size = (wide, max(1, round(c.height * wide / c.width)))
        p = np.stack([np.asarray(Image.fromarray(p[..., i].astype("f")).resize(size, Image.BOX)) for i in range(4)], -1)
        solid = p[..., 3] > 120
        rgb = np.clip(p[..., :3] / np.maximum(p[..., 3:], 1) * 255, 0, 255).astype(np.uint8)
        rgb = np.asarray(Image.fromarray(rgb).quantize(24, dither=0).convert("RGB"))
        Image.fromarray(np.dstack([rgb * solid[..., None], solid * np.uint8(255)])).save(OUT + name + ".png")


small("props_1", 3, [("brambles", (0, 0), 64), ("brambles_burnt", (1, 0), 62), ("islet", (2, 0), 116), ("three_cups", (0, 1), 34), ("niche", (1, 1), 54)])
small("props_2", 4, [("coffin_sleep", (0, 0), 28), ("coffin_empty", (1, 0), 28), ("portcullis_shut", (2, 0), 62), ("portcullis_open", (3, 0), 62),
                        ("plate_up", (0, 1), 38), ("plate_down", (1, 1), 36), ("stand_on", (2, 1), 16), ("stand_off", (3, 1), 16)], 0.573)
box = lambda *b: tuple(int(v * 1.25) for v in b)
small("town_1", 4, [("home_bakery", box(10, 30, 333, 285), 152), ("home_workshop", box(335, 60, 568, 285), 116), ("home_tower", box(574, 10, 771, 290), 88),
                    ("home_burrow", box(771, 95, 1023, 290), 108), ("home_tent", box(10, 310, 385, 545), 132), ("home_bell", box(400, 300, 560, 545), 58),
                    ("home_frame", box(590, 300, 760, 545), 60), ("home_pot", box(780, 310, 1000, 550), 40)])
small("town_2", 4, [("home_tove", (0, 0), 23), ("home_rafe", (1, 0), 17), ("home_urga", (2, 0), 22), ("home_pim", (3, 0), 14),
                    ("home_tove2", (0, 1), 25), ("home_rafe2", (1, 1), 30), ("home_urga2", (2, 1), 22), ("home_pim2", (3, 1), 17)], 0.51)
small("sky_1", 4, [("sky_lighthouse", (0, 0), 66), ("sky_dome", (1, 0), 80), ("sky_house", (2, 0), 108), ("sky_vane", (3, 0), 46),
                   ("sky_fountain", (20, 408, 330, 700), 92), ("sky_telescope", (360, 408, 590, 700), 40), ("sky_winch", (670, 408, 958, 700), 84), ("sky_ivo", (1062, 408, 1240, 700), 25)], 0.556)
