"""Draws the frames and buttons of the menus: ink blue with thin gold lines and cut corners.
    python tools/ui_frames.py      -> textures/UI/frame.png, button.png, button_on.png, button_down.png, line.png
Everything is stretched from its middle, so keep the corners inside the margins in Global/ui_theme.tres."""
import os

import numpy as np
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures", "UI")
S = 8
GOLD = (201, 158, 86)
DIM = (120, 94, 62)


def cut(w, h, d, c):
    """A rectangle d pixels from the edge with its corners cut off"""
    p = [(d + c, d), (w - d - c, d), (w - d, d + c), (w - d, h - d - c), (w - d - c, h - d), (d + c, h - d), (d, h - d - c), (d, d + c)]
    return [(x * S, y * S) for x, y in p]


def fill(w, h, d, c, top, bottom, alpha):
    m = Image.new("L", (w * S, h * S), 0)
    ImageDraw.Draw(m).polygon(cut(w, h, d, c), fill=alpha)
    t = np.linspace(0, 1, h * S)[:, None, None]
    rgb = np.broadcast_to(np.array(top) * (1 - t) + np.array(bottom) * t, (h * S, w * S, 3)).astype(np.uint8)
    im = Image.fromarray(rgb).convert("RGBA")
    im.putalpha(m)
    return im


def line(im, w, h, d, c, color, wide):
    p = cut(w, h, d, c)
    ImageDraw.Draw(im).line(p + p[:2], fill=color, width=round(wide * S), joint="curve")


def diamond(im, x, y, r, color):
    ImageDraw.Draw(im).polygon([(a * S, b * S) for a, b in ((x, y - r), (x + r, y), (x, y + r), (x - r, y))], fill=color)


def save(im, name):
    im.resize((im.width // S, im.height // S), Image.LANCZOS).save(os.path.join(OUT, name + ".png"), optimize=True)


def frame():
    w = h = 96
    im = fill(w, h, 1, 13, (0, 0, 0), (0, 0, 0), 150)
    im.alpha_composite(fill(w, h, 3, 12, (34, 32, 52), (19, 18, 31), 246))
    line(im, w, h, 4, 12, GOLD, 2)
    line(im, w, h, 9, 11, DIM + (170,), 1)
    for x in (10, w - 10):
        for y in (10, h - 10):
            diamond(im, x, y, 5, (19, 18, 31))
            diamond(im, x, y, 3.6, (240, 200, 122))
    save(im, "frame")


def button(name, top, bottom, edge, wide, marks, alpha=235):
    w, h = 80, 48
    im = fill(w, h, 0.5, 7, (0, 0, 0), (0, 0, 0), 130)
    im.alpha_composite(fill(w, h, 1.5, 7, top, bottom, alpha))
    line(im, w, h, 2.5, 7, edge, wide)
    if marks:
        for x in (11, w - 11):
            diamond(im, x, h / 2, 3.6, (255, 224, 150))
    save(im, name)


def divider():
    w, h = 400, 16
    a = np.zeros((h * S, w * S, 4), np.uint8)
    a[..., :3] = GOLD
    x = np.abs(np.linspace(-1, 1, w * S))
    a[int(7.2 * S):int(8.8 * S), :, 3] = (255 * (1 - x) ** 0.7).astype(np.uint8)
    im = Image.fromarray(a)
    diamond(im, w / 2, 8, 7, (19, 18, 31))
    diamond(im, w / 2, 8, 5.4, (240, 200, 122))
    save(im, "line")


frame()
button("button", (52, 48, 74), (36, 33, 54), DIM, 1.4, False)
button("button_on", (156, 88, 38), (98, 48, 30), (255, 212, 128), 2, True, 250)
button("button_down", (92, 46, 28), (70, 34, 26), (214, 160, 88), 2, True, 250)
divider()
