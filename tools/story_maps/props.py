"""Small things that stand on the story maps, drawn at game size."""
import os
import numpy as np
from scipy import ndimage as nd
from PIL import Image, ImageDraw
from paint import hexc

OUT = "1c2028"


def c(s, a=255):
    return tuple(int(v) for v in hexc(s)) + (a,)


def new(w, h):
    im = Image.new("RGBA", (w, h))
    return im, ImageDraw.Draw(im)


def outline(im, color=OUT):
    a = np.array(im)
    m = a[..., 3] > 0
    p = np.pad(m, 1)
    n = p[:-2, 1:-1] | p[2:, 1:-1] | p[1:-1, :-2] | p[1:-1, 2:]
    a[n & ~m] = c(color)
    return Image.fromarray(a)


def boat_with_oar(rowboat):
    """The rowboat of the overworld, seen from the side the video shows, without its own oar."""
    im, d = new(64, 26)
    d.polygon([(3, 5), (10, 18), (20, 22), (44, 22), (54, 18), (61, 5), (52, 9), (12, 9)], fill=c("735040"))
    d.line([(3, 5), (12, 9), (52, 9), (61, 5)], fill=c("d8b984"), width=1)
    d.line([(8, 12), (56, 12)], fill=c("976f4e"))
    d.line([(10, 15), (54, 15)], fill=c("4f372f"))
    d.line([(13, 18), (51, 18)], fill=c("976f4e"))
    d.line([(20, 21), (44, 21)], fill=c("4f372f"))
    return outline(im)


def oar():
    im, d = new(12, 40)
    d.line([(5, 1), (5, 28)], fill=c("8a2b28"), width=2)
    d.line([(5, 1), (5, 28)], fill=c("b84a3c"), width=1)
    d.polygon([(3, 27), (8, 27), (9, 37), (6, 39), (2, 37)], fill=c("6e1f22"))
    d.line([(4, 29), (4, 36)], fill=c("a63a2c"))
    return outline(im)


def lantern():
    im, d = new(12, 16)
    d.rectangle([3, 4, 8, 12], fill=c("f3c660"))
    d.rectangle([5, 6, 6, 11], fill=c("fff3c0"))
    d.line([(2, 3), (9, 3)], fill=c("735040"))
    d.line([(2, 13), (9, 13)], fill=c("735040"))
    d.arc([3, 0, 8, 5], 180, 360, fill=c("735040"))
    return outline(im)


def post(h=26, cut=False):
    im, d = new(12, h)
    d.rectangle([3, 2, 8, h - 3], fill=c("4f372f"))
    d.line([(4, 3), (4, h - 4)], fill=c("735040"))
    d.line([(3, 2), (8, 2)], fill=c("976f4e" if not cut else "bb9464"))
    d.line([(1, h - 3), (10, h - 3)], fill=c("4d93b0"))
    return outline(im)


def stalagmite(h, w, pal):
    im, d = new(w, h)
    cx = w // 2
    for i in range(h - 2):
        t = i / h
        r = max(1, int((w / 2 - 1) * t ** 1.4))
        y = i + 1
        d.line([(cx - r, y), (cx + r, y)], fill=c(pal[1]))
        d.line([(cx - r, y), (cx - r // 3, y)], fill=c(pal[2]))
        d.point((cx - r + 1, y), fill=c(pal[3]))
        if i % 7 == 3 and r > 2:
            d.line([(cx - r + 1, y), (cx + r - 1, y)], fill=c(pal[0]))
    return outline(im)


def crystal(color=("2a6f8f", "4db4d6", "b8f0ff"), h=30):
    im, d = new(28, h + 2)
    for x, top, w in ((13, 1, 5), (6, h * 0.42, 4), (21, h * 0.32, 4)):
        d.polygon([(x - w, top + w + 2), (x, top), (x + w, top + w + 2), (x + w - 1, h), (x - w + 1, h)], fill=c(color[1]))
        d.polygon([(x, top), (x + w, top + w + 2), (x + w - 1, h), (x, h)], fill=c(color[0]))
        d.line([(x - w + 1, top + w + 3), (x - w + 2, h - 2)], fill=c(color[2]))
    return outline(im)


def mushrooms(col="4db4d6", hi="b8f0ff"):
    im, d = new(24, 16)
    for x, y, r in ((7, 6, 5), (16, 9, 4), (12, 3, 3)):
        d.line([(x, y), (x, 14)], fill=c("a8a0b8"), width=2)
        d.pieslice([x - r, y - r + 1, x + r, y + r - 1], 180, 360, fill=c(col))
        d.point((x - 1, y - 2), fill=c(hi))
        d.point((x + 2, y - 1), fill=c(hi))
    return outline(im)


def bell(cracked=True):
    im, d = new(30, 36)
    d.rectangle([2, 2, 27, 4], fill=c("735040"))
    d.rectangle([2, 4, 4, 34], fill=c("4f372f"))
    d.rectangle([25, 4, 27, 34], fill=c("4f372f"))
    d.polygon([(12, 7), (18, 7), (20, 17), (23, 23), (7, 23), (10, 17)], fill=c("b8863a"))
    d.line([(12, 9), (10, 20)], fill=c("f0cf78"))
    d.line([(7, 23), (23, 23)], fill=c("7a5424"))
    d.rectangle([14, 24, 16, 26], fill=c("4a4a55"))
    if cracked:
        d.line([(18, 22), (16, 18), (18, 14)], fill=c("2e2226"))
    return outline(im)


def shoe():
    im, d = new(16, 11)
    d.polygon([(3, 2), (7, 2), (7, 5), (12, 6), (13, 8), (3, 8)], fill=c("5a4036"))
    d.line([(3, 8), (13, 8)], fill=c("2e2226"))
    d.point((8, 5), fill=c("d8b984"))
    d.line([(3, 2), (4, 4)], fill=c("2a2026"))
    return outline(im)


def tally():
    """Fifty-seven marks: eleven times five, and the two with a circle"""
    im, d = new(70, 26)
    for n in range(12):
        x, y = 2 + n % 6 * 11, 2 + n // 6 * 12
        for k in range(4 if n < 11 else 2):
            d.line([(x + k * 2, y), (x + k * 2, y + 7)], fill=c("e6dccb"))
        if n < 11:
            d.line([(x - 1, y + 6), (x + 7, y + 1)], fill=c("e6dccb"))
    d.ellipse([54, 11, 64, 24], outline=c("a63a2c"))
    return im


def bed():
    im, d = new(70, 34)
    d.ellipse([2, 6, 67, 32], fill=c("5a4036"))
    d.ellipse([7, 9, 62, 28], fill=c("8a6a4a"))
    rng = np.random.default_rng(4)
    for _ in range(46):
        x, y = rng.integers(8, 58), rng.integers(10, 27)
        d.line([(x, y), (x + rng.integers(3, 9), y + rng.integers(-2, 3))], fill=c(["bb9464", "976f4e", "6e1f22"][rng.integers(0, 3)]))
    return outline(im)


def grave_goods(kind):
    """The six things from the shared grave, and the two hands."""
    im, d = new(20, 20)
    bone, dark = c("e6dccb"), c("a89c8c")
    if kind == "finger":
        d.line([(4, 15), (14, 5)], fill=bone, width=3)
        d.line([(8, 12), (10, 10)], fill=dark)
    elif kind == "palm":
        d.ellipse([5, 9, 14, 17], fill=bone)
        for i in range(4):
            d.line([(6 + i * 2, 10), (5 + i * 3, 3)], fill=bone)
        d.line([(6, 13), (13, 12)], fill=c("a63a2c"))
    elif kind == "boot":
        d.polygon([(6, 3), (11, 3), (11, 11), (16, 13), (16, 16), (6, 16)], fill=c("5a4036"))
        d.point((8, 15), fill=c("f0cf78"))
        d.point((9, 15), fill=c("f0cf78"))
    elif kind == "ankle":
        d.line([(9, 3), (9, 11)], fill=bone, width=3)
        d.line([(9, 11), (15, 15)], fill=bone, width=3)
        d.line([(7, 8), (12, 6)], fill=dark)
    elif kind == "rib":
        d.arc([3, 3, 17, 18], 120, 320, fill=bone, width=2)
        d.line([(9, 3), (12, 7)], fill=c("a63a2c"))
    elif kind == "shawl":
        d.polygon([(3, 5), (17, 4), (14, 11), (10, 17), (6, 11)], fill=c("3f86c4"))
        d.line([(4, 6), (16, 5)], fill=c("a9c9e8"))
        d.line([(7, 12), (13, 11)], fill=c("2a3858"))
    elif kind == "hands":
        d.line([(1, 14), (9, 10)], fill=bone, width=3)
        d.line([(18, 5), (10, 10)], fill=c("d8cbb4"), width=3)
        d.ellipse([6, 7, 14, 14], fill=bone)
        d.line([(7, 9), (12, 13)], fill=dark)
        d.line([(9, 8), (13, 11)], fill=dark)
    return outline(im)


def skull():
    im, d = new(18, 18)
    d.ellipse([2, 2, 15, 13], fill=c("e6dccb"))
    d.rectangle([5, 11, 12, 15], fill=c("d8cbb4"))
    d.rectangle([4, 7, 7, 10], fill=c("2a2026"))
    d.rectangle([10, 7, 13, 10], fill=c("2a2026"))
    d.point((5, 8), fill=c("ff8a3d"))
    d.point((11, 8), fill=c("ff8a3d"))
    for x in (6, 8, 10):
        d.line([(x, 13), (x, 15)], fill=c("8a7e70"))
    return outline(im)


def cloud():
    im, d = new(76, 38)
    for x, y, r, col in ((16, 22, 13, "2b2f42"), (34, 16, 15, "2b2f42"), (54, 20, 14, "2b2f42"), (38, 26, 11, "2b2f42"),
                         (18, 18, 10, "3c4158"), (34, 12, 11, "4b5270"), (52, 16, 10, "3c4158")):
        d.ellipse([x - r, y - r * .8, x + r, y + r * .8], fill=c(col))
    return outline(im, "161824")


def bolt():
    im, d = new(18, 64)
    p = [(11, 0), (5, 20), (10, 21), (4, 42), (9, 43), (6, 63), (15, 38), (10, 37), (15, 17), (10, 16), (15, 0)]
    d.polygon(p, fill=c("ffe95c"))
    d.line([(12, 2), (8, 18), (12, 19), (7, 40), (11, 41)], fill=c("fffbe0"))
    return im


def door(pal):
    """The way in on foot, in a cliff."""
    im, d = new(36, 36)
    d.pieslice([2, 2, 33, 40], 180, 360, fill=c(pal[4]))
    d.rectangle([2, 21, 33, 35], fill=c(pal[4]))
    for x, y in ((3, 22), (5, 10), (14, 3), (24, 5), (29, 14), (30, 27)):
        d.rectangle([x, y, x + 3, y + 4], fill=c(pal[2]))
    d.pieslice([7, 7, 28, 38], 180, 360, fill=c("0d0c14"))
    d.rectangle([7, 22, 28, 35], fill=c("0d0c14"))
    d.arc([7, 7, 28, 38], 190, 300, fill=c("2a6f8f"))
    return outline(im)


def crack():
    im, d = new(26, 44)
    d.polygon([(12, 0), (18, 8), (16, 18), (22, 30), (21, 43), (4, 43), (6, 28), (3, 18), (9, 10)], fill=c("0d0c14"))
    d.line([(12, 0), (9, 10), (3, 18), (6, 28), (4, 43)], fill=c("8f8aa6"))
    return im


def tuft():
    im, d = new(12, 8)
    for x0, y0, x1, y1 in ((1, 6, 5, 2), (3, 7, 8, 3), (5, 6, 10, 4), (2, 4, 7, 6)):
        d.line([(x0, y0), (x1, y1)], fill=c("a63a2c"))
    d.line([(3, 6), (8, 5)], fill=c("6e1f22"))
    return im


def shoot():
    """One green shoot with a small fence around it"""
    im, d = new(30, 22)
    for x in (2, 9, 20, 27):
        d.line([(x, 20), (x, 12)], fill=c("8a6a48"), width=2)
        d.rectangle([x - 1, 9, x + 1, 12], fill=c("6b4f36"))
    d.line([(2, 16), (27, 16)], fill=c("6b4f36"))
    d.line([(15, 19), (15, 10)], fill=c("4f9a4a"))
    d.ellipse([10, 6, 14, 10], fill=c("7fd069"))
    d.ellipse([16, 4, 21, 9], fill=c("7fd069"))
    return im


SOOT = ["1b181b", "2b2728", "3d3736", "524a47", "6b615c", "857a72"]


def ruin(im, wall, chimney, seed, low=0.75):
    """What is left of a house after the fire: the foot of the walls, and the whole chimney with its hearth.
    wall: where the walls start, chimney: the x it stands at."""
    rng = np.random.default_rng(seed)
    a = np.array(im.convert("RGBA"))
    h, w = a.shape[:2]
    rgb = a[..., :3].astype(int)
    lum = rgb @ [0.3, 0.55, 0.15]
    glass = (rgb[..., 0] > 215) & (rgb[..., 1] > 130) & (rgb[..., 2] < 150)
    ramp = np.array([c(k)[:3] for k in SOOT])
    i = np.clip((lum / 256 * 6.5).astype(int), 0, 5)
    a[..., :3] = ramp[i]
    a[glass, :3] = ramp[0]
    # broken off in steps, like bricks
    n = w // 6 + 2
    top = wall + (h - wall) * np.clip(rng.random(n) * low + 0.12, 0, .86)
    top = np.repeat(np.round((top + np.roll(top, 1)) / 2 / 4) * 4, 6)[:w]
    yy = np.arange(h)[:, None]
    a[yy < top[None, :], 3] = 0
    im = outline(Image.fromarray(a))
    d = ImageDraw.Draw(im)
    for _ in range(4):
        x, y = int(rng.integers(10, w - 30)), h - int(rng.integers(6, 22))
        d.line([(x, y), (x + int(rng.integers(14, 26)), y - int(rng.integers(8, 26)))], fill=c(SOOT[0]), width=3)
    # the chimney
    x0, x1, by = chimney - 8, chimney + 8, h - 1
    d.rectangle([x0 - 1, 2, x1 + 1, by], fill=c("17141a"))
    d.rectangle([x0 - 7, by - 24, x1 + 7, by], fill=c("17141a"))
    for y in range(3, by, 5):
        wide = 6 if y > by - 24 else 0
        off = (y // 5 % 2) * 4
        for x in range(x0 - wide - off, x1 + wide, 8):
            q0, q1 = max(x, x0 - wide), min(x + 6, x1 + wide)
            if q1 > q0:
                d.rectangle([q0, y, q1, min(y + 3, by - 1)], fill=c(["6b615c", "7a6f69", "857a72", "5c5350"][int(rng.integers(0, 4))]))
    d.rectangle([x0 - 2, 0, x1 + 2, 4], fill=c("857a72"), outline=c("17141a"))
    d.rectangle([chimney - 7, by - 15, chimney + 7, by], fill=c("100d11"))
    d.arc([chimney - 8, by - 20, chimney + 8, by - 8], 180, 360, fill=c("9a8d82"), width=2)
    return im


def charred(im):
    a = np.array(im.convert("RGBA"))
    ramp = np.array([c(k)[:3] for k in SOOT])
    lum = a[..., :3].astype(int) @ [0.3, 0.55, 0.15]
    a[..., :3] = ramp[np.clip((lum / 256 * 5).astype(int), 0, 5)]
    return Image.fromarray(a)


def cold_fire(strip):
    """The campfire without wood or stones, in a colour that isn't quite right. Four frames"""
    a = np.array(strip.convert("RGBA"))[:26]
    rgb = a[..., :3].astype(int)
    flame = rgb[..., 0] - rgb[..., 2] > 70
    flame &= rgb[..., 0] > 150
    a[~flame, 3] = 0
    out = a.copy()
    out[..., 1] = np.clip(rgb[..., 1] * .82, 0, 255)
    out[..., 2] = np.clip(rgb[..., 2] * .8 + 70 + rgb[..., 1] * .25, 0, 255)
    return Image.fromarray(out)


def townspeople(folder):
    """The people of Saltmere: Roy and Wenna's standing pictures in other colours. The girl is a shorter one."""
    roy = Image.open(os.path.join(folder, "roy_young.png")).convert("RGBA").crop((120, 0, 150, 38))
    wenna = Image.open(os.path.join(folder, "wenna.png")).convert("RGBA").crop((144, 0, 180, 38))

    def dye(im, hair, cloth):
        """hair and cloth: how much of red, green and blue is left"""
        a = np.array(im).astype(float)
        r, g, b = a[..., 0], a[..., 1], a[..., 2]
        skin = (r > 185) & (g > 130)
        head = np.arange(a.shape[0])[:, None] < 16
        for mask, k in ((head & ~skin, hair), (~head & ~skin, cloth)):
            light = a[..., :3].max(2)
            for i in range(3):
                a[..., i] = np.where(mask & (light > 45), np.clip(light * k[i] * 1.15, 0, 255), a[..., i])
        return Image.fromarray(a.astype(np.uint8))

    def child(im):
        rows = [y for y in range(im.height) if y < 19 or y % 2 == 0]
        return Image.fromarray(np.array(im)[rows])

    return dict(woman=dye(wenna, (.62, .45, .3), (.45, .6, .85)), old=dye(wenna, (.95, .95, 1), (.6, .5, .62)),
                man=dye(roy, (.95, .7, .4), (.42, .62, .72)), man2=dye(roy, (.4, .34, .36), (.7, .4, .38)),
                maud=dye(wenna, (.72, .74, .8), (.36, .52, .5)),
                girl=child(dye(wenna, (.62, .45, .36), (.85, .7, .36))), roy=roy)


def bucket():
    im, d = new(16, 18)
    d.arc([3, 0, 12, 12], 180, 360, fill=c("8c8494"))
    d.polygon([(2, 6), (13, 6), (11, 16), (4, 16)], fill=c("8a6a48"), outline=c("2b2230"))
    d.line([(3, 10), (12, 10)], fill=c("5c4632"))
    d.line([(4, 6), (11, 6)], fill=c("4d93b0"))
    return im


def new_wall():
    """Put up by somebody with very big hands"""
    im, d = new(62, 30)
    rng = np.random.default_rng(4)
    for r, (y, n) in enumerate(((20, 5), (11, 4), (3, 2))):
        for i in range(n):
            x = 2 + i * 12 + (r % 2) * 5
            col = ["a0948a", "b3a79b", "8f847b"][int(rng.integers(0, 3))]
            d.rounded_rectangle([x, y, x + 11, y + 9], 2, fill=c(col), outline=c("2b2230"))
    return im


def big_mushroom(lit):
    im, d = new(30, 30)
    d.rectangle([12, 15, 17, 27], fill=c("d8cdb8" if lit else "7d7a80"))
    d.line([(12, 16), (12, 27)], fill=c("a99f90" if lit else "5e5b66"))
    d.pieslice([2, 2, 27, 28], 180, 360, fill=c("35b8c8" if lit else "3c4a5c"))
    d.rectangle([3, 15, 26, 16], fill=c("1f7f94" if lit else "2a3444"))
    for x, y, r in ((8, 9, 2), (15, 5, 2), (21, 10, 2), (13, 11, 1)):
        d.ellipse([x - r, y - r, x + r, y + r], fill=c("d8fff8" if lit else "566478"))
    return outline(im)


def lever(up):
    im, d = new(20, 24)
    d.rectangle([4, 16, 15, 21], fill=c("6d6480"))
    d.line([(4, 16), (15, 16)], fill=c("8a829a"))
    x = 15 if up else 4
    d.line([(10, 16), (x, 5)], fill=c("976f4e"), width=2)
    d.ellipse([x - 2, 2, x + 2, 6], fill=c("c95536"))
    return outline(im)


def sluice(is_open):
    im, d = new(18, 44)
    for y in (6, 38):
        d.rectangle([4, y - 5, 13, y + 4], fill=c("776862"))
        d.line([(4, y - 5), (13, y - 5)], fill=c("a99686"))
    if not is_open:
        d.rectangle([7, 9, 10, 34], fill=c("735040"))
        for y in range(12, 34, 6):
            d.line([(7, y), (10, y)], fill=c("4f372f"))
    return outline(im)


def page():
    im, d = new(14, 12)
    d.polygon([(2, 3), (11, 1), (12, 9), (3, 10)], fill=c("f0e6cc"))
    for y in (4, 6, 8):
        d.line([(4, y), (10, y - 1)], fill=c("8a7a66"))
    return outline(im)


def shard():
    im, d = new(14, 12)
    d.polygon([(2, 9), (4, 3), (9, 2), (12, 7), (8, 10)], fill=c("5a6480"))
    d.line([(4, 3), (9, 2)], fill=c("a8b4d0"))
    d.line([(5, 6), (9, 5)], fill=c("e6dccb"))
    return outline(im)


def candle(lit):
    im, d = new(10, 20)
    d.rectangle([3, 9, 6, 17], fill=c("e6dccb" if lit else "9a9088"))
    d.line([(2, 18), (7, 18)], fill=c("6d6480"))
    if lit:
        d.polygon([(4, 8), (2, 6), (4, 1), (6, 4), (6, 7)], fill=c("ff9a35"))
        d.line([(4, 5), (4, 7)], fill=c("fff3c0"))
    return outline(im)


def fruit_tree(old, bloom):
    """The dead tree of the overworld, browner. With bloom it has its first leaves and a few fruits."""
    a = np.array(old).astype(float)
    a[..., :3] = np.clip(a[..., :3] * [1.12, 1.12, 1.05] + 8, 0, 255)
    a = a.astype(np.uint8)
    if bloom:
        rng = np.random.default_rng(6)
        ys, xs = np.nonzero(a[:34, :, 3])
        for i in rng.integers(0, len(ys), 95):
            y, x = ys[i], xs[i]
            col = ["58a866", "7bc06a", "3f8a52"][int(rng.integers(0, 3))]
            a[max(0, y - 1):y + 1, x:x + 2] = c(col)
        for i in rng.integers(0, len(ys), 9):
            a[ys[i]:ys[i] + 2, xs[i]:xs[i] + 2] = c("e0663a")
    return Image.fromarray(a)


def singing_flower():
    im, d = new(18, 24)
    d.line([(9, 12), (9, 22)], fill=c("3f8a52"), width=2)
    d.line([(9, 19), (4, 16)], fill=c("58a866"))
    d.line([(9, 20), (14, 17)], fill=c("58a866"))
    for x, y in ((9, 3), (4, 7), (14, 7), (6, 12), (12, 12)):
        d.ellipse([x - 3, y - 2, x + 3, y + 3], fill=c("e88ac8"))
        d.point((x, y - 1), fill=c("ffd0f0"))
    d.ellipse([7, 6, 11, 10], fill=c("ffe88a"))
    return outline(im)


def leaves_on(frame):
    """Only the leaves, to lay over a bare tree"""
    a = np.array(frame)
    out = np.zeros_like(a)
    rng = np.random.default_rng(8)
    ys, xs = np.nonzero(a[:int(a.shape[0] * .5), :, 3])
    for i in rng.integers(0, len(ys), 90):
        out[max(0, ys[i] - 1):ys[i] + 1, xs[i]:xs[i] + 2] = c(["58a866", "7bc06a", "3f8a52"][int(rng.integers(0, 3))])
    for i in rng.integers(0, len(ys), 7):
        out[ys[i]:ys[i] + 2, xs[i]:xs[i] + 2] = c("e0663a")
    return Image.fromarray(out)


def new_things():
    return dict(singing_flower=singing_flower(), shroom_on=big_mushroom(True), shroom_off=big_mushroom(False), lever_up=lever(True), lever_down=lever(False),
                sluice_open=sluice(True), sluice_shut=sluice(False), page=page(), shard=shard(), candle_on=candle(True), candle_off=candle(False))


def egg(open_eye=False):
    im, d = new(96, 108)
    for i in range(12):
        col = ["4a1518", "5c1a1c", "6e1f22", "842a26", "9a3529", "a63a2c", "b9452f", "c95536", "d96a3e", "e8854c", "f0a562", "f6c47e"][i]
        k = i / 12
        d.ellipse([4 + 34 * k * .9, 4 + 30 * k * .8, 91 - 46 * k, 103 - 58 * k], fill=c(col))
    for pts in ([(20, 60), (34, 52), (40, 64), (54, 58), (62, 70), (80, 62)], [(40, 64), (36, 80), (46, 92)], [(62, 70), (66, 88)]):
        d.line(pts, fill=c("ffe9a0"), width=2)
    rng = np.random.default_rng(7)
    for _ in range(26):
        x, y = rng.integers(16, 80), rng.integers(18, 94)
        if ((x - 48) / 40) ** 2 + ((y - 54) / 46) ** 2 < 0.8:
            d.point((int(x), int(y)), fill=c("fff3c0"))
    if open_eye:
        d.ellipse([52, 30, 70, 44], fill=c("ffe9a0"))
        d.ellipse([59, 31, 63, 43], fill=c("1c2028"))
    else:
        d.arc([50, 26, 72, 44], 20, 160, fill=c("4a1518"), width=2)
    return outline(im)


def bridge():
    """A natural arch of rock. The boat goes underneath."""
    im, d = new(58, 128)
    from paint import CAVE
    floor = ["%02x%02x%02x" % tuple(v) for v in CAVE["floor"]]
    face = ["%02x%02x%02x" % tuple(v) for v in CAVE["face"]]
    rng = np.random.default_rng(9)
    for y in range(128):
        l = 5 + int(3 * np.sin(y / 9)) + (rng.random() < .3)
        r = 52 + int(2 * np.sin(y / 7 + 2)) + (rng.random() < .3)
        d.line([(l, y), (r, y)], fill=c(floor[2]))
        d.line([(l, y), (l + 2, y)], fill=c(face[5]))
        d.line([(r - 4, y), (r, y)], fill=c(face[2]))
        d.point((r, y), fill=c(face[0]))
    for _ in range(26):
        x, y = rng.integers(12, 44), rng.integers(4, 122)
        d.line([(x, y), (x + rng.integers(2, 6), y)], fill=c(floor[int(rng.integers(0, 4))]))
    return im


def pup():
    im, d = new(22, 16)
    d.ellipse([5, 6, 16, 13], fill=c("e8c14d"))
    d.ellipse([1, 3, 9, 10], fill=c("f3d873"))
    d.polygon([(2, 4), (3, 0), (5, 3)], fill=c("e8c14d"))
    d.polygon([(6, 3), (8, 0), (9, 4)], fill=c("e8c14d"))
    d.line([(16, 8), (20, 4)], fill=c("f3d873"), width=2)
    for x in (6, 9, 12, 15):
        d.line([(x, 12), (x, 14)], fill=c("a8842c"))
    d.point((3, 6), fill=c("1c2028"))
    d.point((1, 7), fill=c("1c2028"))
    return outline(im)


def stairs(pal, w=48, h=44):
    """Steps in a cliff."""
    im, d = new(w, h)
    for i in range(h // 5 + 1):
        y = i * 5
        d.rectangle([0, y, w, y + 3], fill=c(pal[4]))
        d.line([(0, y), (w, y)], fill=c(pal[5]))
        d.line([(0, y + 4), (w, y + 4)], fill=c(pal[1]))
    d.rectangle([0, 0, 2, h], fill=c(pal[2]))
    d.rectangle([w - 3, 0, w, h], fill=c(pal[1]))
    return im


def nest_ring():
    im, d = new(180, 96)
    rng = np.random.default_rng(3)
    for k in np.linspace(0, 2 * np.pi, 34, endpoint=False):
        if 0.32 * np.pi < k < 0.68 * np.pi:
            continue
        x, y = 90 + np.cos(k) * 76, 46 + np.sin(k) * 34
        r = rng.integers(7, 11)
        d.ellipse([x - r, y - r * .8, x + r, y + r * .8], fill=c("512f36"), outline=c("271820"))
        d.arc([x - r + 1, y - r * .8 + 1, x + r - 1, y + r * .8], 190, 290, fill=c("a87860"))
    return im


# --- the halls in the mountain ---------------------------------------------------
STONE = ["1d141d", "2c1f29", "3f2d36", "543d43", "6c5050", "87675c"]
IRON = ["17131a", "2a2329", "40363a", "5c4d4a", "7d6a5e"]
DARK = "120c14"


def shade_x(im, box, cols, lights=(.10, .28, .55, .78)):
    """A round shaft: light from the left in flat steps"""
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = box
    for x in range(x0, x1 + 1):
        t = (x - x0) / max(1, x1 - x0)
        i = 2 if t < lights[0] else 4 if t < lights[1] else 3 if t < lights[2] else 2 if t < lights[3] else 1
        d.line([(x, y0), (x, y1)], fill=c(cols[i]))


def column(h=170, w=34, broken=False, seed=1, f=STONE):
    rng = np.random.default_rng(seed)
    im, d = new(w + 16, h)
    x0, x1 = 8, 8 + w - 1
    shade_x(im, (x0, 0 if broken else 14, x1, h - 16), f)
    for k in range(3, w - 2, 6):                       # grooves
        d.line([(x0 + k, 16), (x0 + k, h - 18)], fill=c(f[1 if k > w * .5 else 2]))
    y = h - 16 - 34                                     # drums
    while y > 16:
        d.line([(x0, y), (x1, y)], fill=c(f[0]))
        d.line([(x0 + 2, y + 1), (x0 + w // 2, y + 1)], fill=c(f[4]))
        y -= 34
    for _ in range(7):
        x, y = rng.integers(x0, x1 - 4), rng.integers(20, h - 24)
        d.polygon([(int(x), int(y)), (int(x) + 5, int(y) + 1), (int(x) + 3, int(y) + 6)], fill=c(f[1]))
    # foot
    for i, (dx, y0, y1) in enumerate(((4, h - 17, h - 12), (7, h - 11, h - 2))):
        shade_x(im, (x0 - dx, y0, x1 + dx, y1), f)
        d.line([(x0 - dx, y0), (x1 + dx, y0)], fill=c(f[5]))
    if broken:
        a = np.array(im)
        n = a.shape[1]
        cut = np.round(10 + np.interp(np.arange(n), np.linspace(0, n, 6), rng.integers(0, 14, 6)) + np.arange(n) * .55).astype(int)
        yy = np.arange(h)[:, None]
        a[yy < cut[None, :], 3] = 0
        a[(yy >= cut[None, :]) & (yy < cut[None, :] + 5) & (a[..., 3] > 0)] = c(f[4])
        a[(yy >= cut[None, :]) & (yy < cut[None, :] + 1) & (a[..., 3] > 0)] = c(f[5])
        im = Image.fromarray(a)
    else:
        for dx, y0, y1 in ((3, 10, 14), (7, 3, 9), (4, 0, 2)):
            shade_x(im, (x0 - dx, y0, x1 + dx, y1), f)
            d.line([(x0 - dx, y0), (x1 + dx, y0)], fill=c(f[5]))
    return outline(im, DARK)


def statue(flip=False, headless=False, h=150, f=STONE):
    """A giant in a long robe that holds a bell in front of it. Drawn at 2x in tones, then in flat steps."""
    w = 74
    g = Image.new("L", (w, h))
    d = ImageDraw.Draw(g)
    B = h - 22
    d.polygon([(22, 36), (52, 36), (60, 62), (62, B), (12, B), (14, 62)], fill=120)        # robe
    d.polygon([(22, 36), (32, 36), (27, B), (12, B), (14, 62)], fill=165)
    d.polygon([(48, 38), (52, 36), (60, 62), (62, B), (50, B)], fill=70)
    for x, t in ((20, 95), (29, 80), (38, 78), (46, 60), (55, 45)):                          # folds
        d.line([(37 + (x - 37) * .6, 92), (x, B)], fill=t, width=2)
        d.line([(37 + (x - 37) * .6 - 2, 94), (x - 2, B)], fill=190 if x < 35 else 130)
    d.polygon([(20, 36), (54, 36), (61, 60), (50, 58), (37, 50), (24, 58), (13, 60)], fill=145)  # shoulders
    d.line([(20, 37), (13, 60)], fill=215, width=2)
    if not headless:
        d.polygon([(37, 4), (49, 14), (52, 38), (37, 46), (22, 38), (25, 14)], fill=150)     # hood
        d.polygon([(37, 4), (25, 14), (22, 38), (29, 41), (30, 18)], fill=205)
        d.polygon([(37, 14), (45, 20), (46, 34), (37, 41), (29, 34), (30, 20)], fill=22)
        d.line([(33, 30), (41, 30)], fill=60)
        d.line([(37, 22), (37, 33)], fill=75, width=2)
    else:
        d.polygon([(28, 38), (33, 30), (38, 35), (44, 28), (47, 38)], fill=205)
    d.polygon([(14, 58), (24, 56), (34, 76), (30, 84), (17, 72)], fill=185)                  # arms
    d.polygon([(60, 58), (50, 56), (40, 76), (44, 84), (57, 72)], fill=95)
    d.rectangle([33, 72, 41, 78], fill=175)
    d.rectangle([4, B, 69, h - 1], fill=110)                                                 # block it stands on
    d.rectangle([4, B, 69, B + 3], fill=220)
    d.rectangle([4, B + 4, 20, h - 1], fill=140)
    d.rectangle([54, B + 4, 69, h - 1], fill=70)
    a = np.array(g).astype(float)
    m = a > 0
    rng = np.random.default_rng(5 + headless)
    n = nd.zoom(rng.random((h // 5 + 2, w // 5 + 2)), 5, order=1)[:h, :w]
    a = a + (n - .5) * 46
    pal = np.stack([np.array(c(k)[:3], np.uint8) for k in f])
    i = np.clip((a / 256 * 6.4).astype(int), 0, 5)
    out = np.zeros((h, w, 4), np.uint8)
    out[..., :3] = pal[i]
    out[..., 3] = m * 255
    im = Image.fromarray(out)
    d = ImageDraw.Draw(im)
    d.polygon([(33, 80), (41, 80), (45, 94), (49, 100), (25, 100), (29, 94)], fill=c("7a5424"))   # the bell
    d.line([(32, 82), (28, 97)], fill=c("d99f4c"), width=2)
    d.line([(25, 100), (49, 100)], fill=c("4a2f1a"))
    d.rectangle([35, 101, 39, 104], fill=c("4a2f1a"))
    d.line([(47, 44), (42, 60), (46, 66), (43, 74)], fill=c(f[0]))
    if flip:
        im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return outline(im, DARK)


def great_bell(w=54, burned=True, fallen=False):
    """A town bell, scorched black at the mouth."""
    h = int(w * 1.05)
    im, d = new(w + 4, h + 4)
    for y in range(h - 8):
        t = y / (h - 9)
        r = w * (.20 + .13 * min(1, t * 5) + .05 * t + .13 * max(0, (t - .72) / .28) ** 1.6)
        cx = w / 2 + 2
        for x in range(int(cx - r), int(cx + r) + 1):
            s = (x - cx) / r
            i = 2 if s < -.75 else 4 if s < -.35 else 3 if s < .15 else 2 if s < .6 else 1
            cols = ["2e1c16", "4f3420", "7a5228", "a87434", "dda84f"]
            if burned and t > .5 + .16 * np.sin(x * .55) + .08 * np.sin(x * 1.9):
                cols = ["120e12", "1f181a", "332828", "4a3a34", "6b5546"]
            d.point((x, y + 6), fill=c(cols[i]))
    for y in (int(h * .28), int(h * .33), int(h * .74)):
        d.line([(w * .24, y), (w * .80, y)], fill=c("4f3420"))
    d.ellipse([w * .5 - 4, 0, w * .5 + 8, 9], outline=c("7a5228"), width=3)
    d.line([(w * .64, h - 3), (w * .58, h * .74), (w * .66, h * .6), (w * .6, h * .48)], fill=c("120e12"), width=2)
    im = outline(im, DARK)
    if fallen:
        im = im.rotate(-64, Image.NEAREST, expand=True)
        im = im.crop(im.getbbox())
    return im


def chain(h):
    im, d = new(6, h)
    for y in range(0, h, 6):
        d.rectangle([1, y, 4, y + 3], outline=c(IRON[3]))
        d.line([(2, y + 4), (2, y + 5)], fill=c(IRON[4]))
    return im


def grand_stairs(w, h, step=8, broken=((0, 0, 0),), f=STONE):
    """Wide steps with a lit edge. broken: x, first step, width of what has fallen out"""
    im, d = new(w, h)
    n = h // step
    for i in range(n):
        y, spread = i * step, int((n - 1 - i) * 2.2)
        d.rectangle([spread, y, w - 1 - spread, y + step - 1], fill=c(f[2]))
        d.rectangle([spread, y, w - 1 - spread, y + 3], fill=c(f[4]))
        d.line([(spread, y), (w - 1 - spread, y)], fill=c(f[5]))
        d.line([(spread, y + step - 1), (w - 1 - spread, y + step - 1)], fill=c(f[0]))
        for x in range(spread + 20 + (i % 2) * 17, w - spread, 34):
            d.line([(x, y + 1), (x, y + step - 2)], fill=c(f[1]))
    rng = np.random.default_rng(2)
    for x, s0, bw in broken:
        for i in range(s0, n):
            q = x + int(rng.integers(-4, 5))
            d.polygon([(q, i * step), (q + bw - i * 2, i * step), (q + bw - i * 2 - 4, i * step + step - 1), (q + 5, i * step + step - 1)], fill=c(f[0]))
            d.line([(q + 5, i * step + step - 1), (q + bw - 12, i * step + step - 1)], fill=c(f[2]))
    return im


def rubble(seed=1, n=7, w=52, f=STONE):
    rng = np.random.default_rng(seed)
    im, d = new(w, 24)
    for x, y, r in sorted(((int(rng.integers(5, w - 9)), int(rng.integers(8, 19)), int(rng.integers(4, 9))) for _ in range(n)), key=lambda q: q[1]):
        d.polygon([(x - r, y + 2), (x - r + 2, y - r + 1), (x + r - 2, y - r), (x + r, y + 1), (x + r - 2, y + 4), (x - r + 2, y + 4)], fill=c(f[2]))
        d.polygon([(x - r + 2, y - r + 1), (x + r - 2, y - r), (x + r - 3, y - 1), (x - r + 3, y)], fill=c(f[4]))
        d.line([(x - r + 2, y - r + 1), (x + r - 2, y - r)], fill=c(f[5]))
    return outline(im, DARK)


def great_door(is_open=False, w=184, h=232, seal=True, f=STONE):
    """Two iron leaves in a stepped frame, made for people twice our size. The bell of the three peoples is on them."""
    im, d = new(w, h)
    for i, k in enumerate((1, 4, 2, 3, 0)):
        k0 = i * 5
        d.pieslice([k0, k0, w - 1 - k0, w - k0 - 1], 180, 360, fill=c(f[k]))
        d.rectangle([k0, w // 2, w - 1 - k0, h - 1], fill=c(f[k]))
    a = np.array(im)                                                # joints in the arch
    yy, xx = np.mgrid[0:h, 0:w]
    r = np.hypot(xx - w / 2, np.minimum(0, yy - w / 2))
    ang = np.arctan2(yy - w / 2, xx - w / 2)
    ring = (r > w / 2 - 20) & (a[..., 3] > 0)
    j = np.where(yy < w / 2, np.abs(((ang * 11 / np.pi) % 1) - .5) > .47, yy % 20 == 0)
    a[ring & j] = c(f[0])
    im = Image.fromarray(a)
    m = 25
    mask = Image.new("L", (w, h))
    md = ImageDraw.Draw(mask)
    md.pieslice([m, m, w - 1 - m, w - m - 1], 180, 360, fill=255)
    md.rectangle([m, w // 2, w - 1 - m, h - 1], fill=255)
    leaf, l = new(w, h)
    cx, cy = w // 2, int(h * .45)
    if not is_open:
        l.rectangle([0, 0, w, h], fill=c(IRON[2]))
        for x in range(m, w - m, 13):
            l.line([(x, 0), (x, h)], fill=c(IRON[1]))
            l.line([(x + 1, 0), (x + 1, h)], fill=c(IRON[3]))
        for y in (int(h * .26), int(h * .64), h - 30):              # bands with rivets
            l.rectangle([m, y, w - m, y + 10], fill=c(IRON[1]))
            l.line([(m, y), (w - m, y)], fill=c(IRON[4]))
            l.line([(m, y + 10), (w - m, y + 10)], fill=c(IRON[0]))
            for x in range(m + 5, w - m, 13):
                l.rectangle([x, y + 4, x + 2, y + 6], fill=c(IRON[4]))
                l.point((x + 2, y + 6), fill=c(IRON[0]))
        if seal:                                                    # a bell in a ring
            R = int(w * .19)
            l.ellipse([cx - R - 2, cy - R - 2, cx + R + 2, cy + R + 2], fill=c(IRON[0]))
            l.ellipse([cx - R, cy - R, cx + R, cy + R], fill=c("8a5c2c"))
            l.arc([cx - R, cy - R, cx + R, cy + R], 170, 300, fill=c("e0a94e"), width=2)
            l.ellipse([cx - R + 6, cy - R + 6, cx + R - 6, cy + R - 6], fill=c(IRON[1]))
            k = R / 25
            l.polygon([(cx + x * k, cy + y * k) for x, y in ((-5, -14), (5, -14), (9, 3), (14, 9), (-14, 9), (-9, 3))], fill=c("b87f36"))
            l.line([(cx - 4 * k, cy - 12 * k), (cx - 9 * k, cy + 5 * k)], fill=c("f0cf78"), width=2)
            l.rectangle([cx - 3, cy + 10 * k, cx + 2, cy + 13 * k], fill=c("8a5c2c"))
        for side in (-1, 1):                                        # rings to pull
            x, y = cx + side * int(w * .11), int(h * .73)
            l.ellipse([x - 7, y, x + 7, y + 16], outline=c(IRON[4]), width=2)
            l.rectangle([x - 3, y - 3, x + 3, y + 2], fill=c("8a5c2c"))
        l.line([(cx - 1, 0), (cx - 1, h)], fill=c("0d090e"), width=2)
        l.line([(cx + 1, 0), (cx + 1, h)], fill=c(IRON[3]))
    else:
        # a passage behind it, arch after arch, with a glow far away, and the leaves pushed inwards
        l.rectangle([0, 0, w, h], fill=c("0b070b"))
        flo, far = h - 46, w * .13
        for i, col in enumerate(("1d1218", "170e13", "20131a", "1a0f13", "2a171a", "3c1d1b")):
            q = i / 6
            r = (w / 2 - m) * (1 - q) + far * q
            top, bot = m + (h * .42 - m) * q, h + (flo - h) * q
            l.pieslice([cx - r, top, cx + r, top + 2 * r], 180, 360, fill=c(col))
            l.rectangle([cx - r, top + r, cx + r, bot], fill=c(col))
        l.pieslice([cx - far, h * .42, cx + far, h * .42 + 2 * far], 180, 360, fill=c("6e2f1e"))
        l.rectangle([cx - far, h * .42 + far, cx + far, flo], fill=c("6e2f1e"))
        l.rectangle([cx - far * .6, h * .42 + far * 1.4, cx + far * .6, flo], fill=c("a34a26"))
        for i in range(9):                                          # slabs, lighter towards the glow
            y0, y1 = flo + (h - flo) * (i / 9) ** 1.5, flo + (h - flo) * ((i + 1) / 9) ** 1.5
            half = lambda y: far + (w / 2 - m - far) * (y - flo) / (h - flo)
            t = i / 8
            col = np.array(hexc("8a4a30")) * (1 - t) + np.array(hexc("3a2428")) * t
            l.polygon([(cx - half(y0), y0), (cx + half(y0), y0), (cx + half(y1), y1), (cx - half(y1), y1)], fill=tuple(int(v) for v in col) + (255,))
            l.line([(cx - half(y1), y1), (cx + half(y1), y1)], fill=c("24141a"))
        for side in (-1, 1):
            l.line([(cx + side * far * .5, flo), (cx + side * (w / 2 - m) * .5, h)], fill=c("24141a"))
        lw = int(w * .13)
        for side in (-1, 1):
            x0 = m if side < 0 else w - m
            x1 = x0 - side * lw
            l.polygon([(x0, 0), (x1, 34), (x1, h - 16), (x0, h)], fill=c(IRON[2 if side < 0 else 1]))
            l.line([(x1, 34), (x1, h - 16)], fill=c("c9481f" if side < 0 else "8f2a20"), width=2)
            for t in (.26, .64, .87):
                l.line([(x0, h * t), (x1, h * t + (6 if t < .5 else -4))], fill=c(IRON[4 if side < 0 else 3]), width=3)
    im.paste(leaf, (0, 0), mask)
    d = ImageDraw.Draw(im)
    d.arc([m, m, w - 1 - m, w - m - 1], 180, 360, fill=c("0d090e"), width=3)
    d.line([(m, w // 2), (m, h)], fill=c("0d090e"), width=3)
    d.line([(w - m - 1, w // 2), (w - m - 1, h)], fill=c("0d090e"), width=2)
    return outline(im, "0d090e")


def bowl(lit, frame=0):
    """A bronze fire bowl on a stone foot, as high as your chest"""
    im, d = new(40, 58)
    d.polygon([(12, 57), (15, 44), (25, 44), (28, 57)], fill=c(STONE[2]))
    d.polygon([(12, 57), (15, 44), (18, 44), (17, 57)], fill=c(STONE[4]))
    d.rectangle([9, 54, 31, 57], fill=c(STONE[3]))
    d.line([(9, 54), (31, 54)], fill=c(STONE[5]))
    d.pieslice([4, 14, 36, 46], 0, 180, fill=c("5a3b22"))
    d.pieslice([4, 14, 28, 46], 60, 180, fill=c("8a5c2c"))
    d.arc([5, 15, 35, 45], 100, 170, fill=c("d99f4c"), width=2)
    d.ellipse([3, 25, 37, 34], fill=c("8a5c2c"))
    d.arc([3, 25, 37, 34], 180, 360, fill=c("b87f36"))
    d.ellipse([6, 27, 34, 33], fill=c("1a1216"))
    for x, y in ((11, 30), (17, 31), (24, 30), (28, 30), (20, 29)):
        d.ellipse([x - 3, y - 2, x + 2, y + 1], fill=c("ff9a35" if lit else "4a3f3f"))
    if lit:
        s = (0, 2, -1, 1)[frame]
        t = (0, -2, 2, -1)[frame]
        d.polygon([(7, 30), (8, 19 + t), (12, 22), (16 + s, 6 + t), (20, 13), (25 - s, 3 - t), (27, 17), (32, 14 + s), (33, 30), (20, 33)], fill=c("d9481f"))
        d.polygon([(11, 30), (12, 23 - t), (17 + s, 13 + t), (20, 20), (25 - s, 11 - t), (27, 21), (29, 30), (20, 32)], fill=c("ff9a35"))
        d.polygon([(15, 30), (18 + s, 20), (21, 25), (24 - s, 19), (26, 30), (20, 32)], fill=c("ffe08a"))
    return outline(im, DARK)


def rack(full=1, f=STONE):
    """A rack for spears, almost empty"""
    im, d = new(92, 74)
    for x in (4, 84):
        d.rectangle([x, 16, x + 4, 72], fill=c("4a342a"))
        d.line([(x, 16), (x, 72)], fill=c("7d5a42"))
    for y in (24, 58):
        d.rectangle([2, y, 90, y + 5], fill=c("5a4032"))
        d.line([(2, y), (90, y)], fill=c("8f6a4c"))
        for x in range(12, 84, 12):
            d.rectangle([x, y, x + 3, y + 2], fill=c("1d141a"))
    for i in range(full):
        x = 13 + [0, 5, 3][i] * 12
        d.line([(x, 70), (x + 1, 10)], fill=c("8a6a48"), width=2)
        d.polygon([(x - 2, 12), (x + 1, 0), (x + 4, 12), (x + 1, 15)], fill=c("8d929c"))
        d.line([(x + 1, 1), (x - 1, 11)], fill=c("cfd4da"))
    return outline(im, DARK)


def map_table(f=STONE):
    """The land, cut into a block of stone. Where the towns were it is burnt."""
    im, d = new(124, 66)
    d.rectangle([4, 34, 119, 64], fill=c(f[2]))
    d.rectangle([4, 34, 119, 36], fill=c(f[0]))
    for x in (34, 64, 92):
        d.line([(x, 38), (x, 64)], fill=c(f[1]))
    d.rectangle([4, 60, 119, 64], fill=c(f[1]))
    d.polygon([(12, 0), (111, 0), (122, 34), (1, 34)], fill=c(f[4]))
    d.line([(12, 0), (111, 0)], fill=c(f[5]))
    d.line([(1, 34), (122, 34)], fill=c(f[5]), width=2)
    d.polygon([(17, 4), (106, 4), (114, 30), (9, 30)], fill=c(f[3]))
    d.polygon([(17, 4), (40, 4), (34, 14), (22, 19), (24, 30), (9, 30)], fill=c(f[2]))                # the sea
    d.line([(40, 4), (34, 14), (22, 19), (24, 30)], fill=c(f[5]))
    d.line([(58, 4), (54, 12), (66, 18), (60, 30)], fill=c(f[2]), width=2)                             # a river
    for x, y in ((78, 9), (84, 12), (90, 8), (74, 14)):
        d.line([(x - 4, y + 4), (x, y), (x + 4, y + 4)], fill=c(f[5]))
    for x, y in ((44, 10), (49, 20), (38, 24), (70, 23), (83, 21), (95, 18), (99, 26), (62, 9), (31, 23)):
        d.ellipse([x - 3, y - 2, x + 3, y + 2], fill=c("0f0b0d"))
        d.point((x, y), fill=c("c9481f"))
    return outline(im, DARK)


def shields():
    """Swords bent double, and a shield with four holes in it"""
    im, d = new(78, 44)
    for x0, y0, x1, y1, x2, y2 in ((6, 38, 20, 14, 34, 26), (40, 40, 58, 18, 74, 34), (24, 40, 44, 30, 50, 12)):
        d.line([(x0, y0), (x1, y1), (x2, y2)], fill=c("6f7682"), width=3)
        d.line([(x0, y0 - 1), (x1, y1 - 1), (x2, y2 - 1)], fill=c("b4bbc6"))
        d.line([(x0 - 2, y0 - 5), (x0 + 5, y0)], fill=c("8a5c2c"), width=2)
    d.ellipse([20, 12, 54, 42], fill=c("3b3f4c"))
    d.ellipse([22, 13, 51, 39], fill=c("6e3a34"))
    d.arc([21, 12, 53, 41], 170, 300, fill=c("aab0bb"), width=2)
    d.ellipse([33, 22, 41, 30], fill=c("8d929c"))
    for i in range(4):
        d.ellipse([25 + i * 7, 17 + i * 3, 29 + i * 7, 25 + i * 3], fill=c("0f0b0d"))
    return outline(im, DARK)


def banner(seed, h=104, f=STONE, cloth=("3a1418", "5c1f22", "7c2c2a")):
    """The red horned head on torn cloth"""
    rng = np.random.default_rng(seed)
    im, d = new(46, h)
    d.rectangle([1, 2, 44, 5], fill=c(IRON[3]))
    for x in range(4, 42):
        t = h - 26 + int(8 * np.sin(x * .5 + seed)) + int(rng.integers(-3, 4)) - (abs(x - 23) < 5) * int(rng.integers(8, 26))
        fold = np.sin(x * .45 + seed) + .3
        d.line([(x, 5), (x, t)], fill=c(cloth[0 if fold < -.3 else 1 if fold < .7 else 2]))
    g = c("b08a50")
    d.ellipse([16, 36, 30, 52], fill=g)
    d.line([(17, 40), (10, 34), (11, 25)], fill=g, width=3)
    d.line([(29, 40), (36, 34), (35, 25)], fill=g, width=3)
    d.rectangle([19, 42, 20, 44], fill=c(cloth[0]))
    d.rectangle([26, 42, 27, 44], fill=c(cloth[0]))
    d.rectangle([21, 50, 25, 56], fill=g)
    d.line([(4, 12), (41, 12)], fill=c("8a6a40"))
    a = np.array(im)
    for _ in range(5):
        x, y, r = rng.integers(6, 40), rng.integers(16, h - 34), rng.integers(1, 4)
        yy, xx = np.mgrid[0:h, 0:46]
        a[np.hypot(xx - x, (yy - y) / 1.8) < r, 3] = 0
    return outline(Image.fromarray(a), DARK)


def seats(n, f, swept=-1, seed=1, gone=()):
    """A row of stone seats from behind: made for people twice our size"""
    rng = np.random.default_rng(seed)
    w = 46
    v = [np.array(hexc(k)).astype(int) for k in f]                  # a little lighter than the walls: they stand in the dark
    f = ["%02x%02x%02x" % tuple((v[k] * 2 + v[min(5, k + 1)] * 3) // 5) for k in range(6)]
    im, d = new(n * w + 8, 56)
    for i in range(n):
        x = 4 + i * w
        if i in gone:                                               # broken off
            d.polygon([(x + 2, 55), (x + 2, 40), (x + 12, 36), (x + 22, 44), (x + 34, 41), (x + 43, 46), (x + 43, 55)], fill=c(f[2]))
            d.line([(x + 2, 40), (x + 12, 36), (x + 22, 44), (x + 34, 41), (x + 43, 46)], fill=c(f[4]))
            continue
        hi = 2 if i == swept else 0
        g = lambda k: c(f[min(5, k + hi)])
        d.rectangle([x - 2, 33, x + 47, 50], fill=g(1))             # the arms, on both sides
        d.rectangle([x - 2, 31, x + 47, 34], fill=g(4))
        for side in (3, 38):                                        # and two horns on the back
            d.polygon([(x + side - 1, 10), (x + side + (0 if side < 9 else 4), 0), (x + side + 5, 10)], fill=g(4))
        d.pieslice([x + 2, 1, x + 43, 30], 180, 360, fill=g(3))
        d.rectangle([x + 2, 15, x + 43, 55], fill=g(3))
        d.arc([x + 2, 1, x + 43, 30], 180, 330, fill=g(5), width=2)
        d.line([(x + 2, 15), (x + 2, 54)], fill=g(4), width=2)
        d.rectangle([x + 38, 17, x + 43, 55], fill=g(2))
        d.pieslice([x + 9, 9, x + 36, 32], 180, 360, fill=g(2))      # a panel with a small bell
        d.rectangle([x + 9, 20, x + 36, 44], fill=g(2))
        d.line([(x + 9, 44), (x + 36, 44)], fill=g(4))
        d.polygon([(x + 20, 20), (x + 25, 20), (x + 28, 31), (x + 17, 31)], fill=g(1) if i != swept else c("d99f4c"))
        d.rectangle([x, 50, x + 45, 55], fill=g(1))
        if i != swept:                                              # thick with dust
            for k in range(x + 5, x + 40, 2):
                if rng.random() < .55:
                    y = 15 - np.sqrt(max(0, 1 - ((k - x - 22.5) / 20.5) ** 2)) * 14
                    d.line([(k, y), (k, y + rng.integers(0, 3))], fill=c("8b9189"))
        if rng.random() < .3 and i != swept:
            y = int(rng.integers(14, 34))
            d.line([(x + 30, y), (x + 34, y + 7), (x + 31, y + 14)], fill=c(f[0]))
    return outline(im, DARK)


def grave(seed, f):
    """A heap of stones with a helmet on it"""
    im = rubble(seed, 9, 46, f)
    out, d = new(46, 40)
    out.alpha_composite(im, (0, 15))
    d = ImageDraw.Draw(out)
    d.pieslice([14, 4, 32, 26], 180, 360, fill=c("6f7682"))
    d.rectangle([14, 15, 32, 20], fill=c("5a606c"))
    d.arc([14, 4, 32, 26], 185, 280, fill=c("c2c8d0"), width=2)
    d.rectangle([22, 13, 24, 22], fill=c("8d929c"))
    d.rectangle([16, 17, 20, 18], fill=c("14100f"))
    d.rectangle([26, 17, 30, 18], fill=c("14100f"))
    if seed % 3 == 0:
        d.line([(29, 6), (26, 11), (29, 14)], fill=c("2a2226"))
    if seed % 3 == 1:
        d.polygon([(21, 4), (25, 4), (30, 0), (18, 0)], fill=c("7c2c2a"))
    return outline(out, DARK)


def throne(f, w=190, h=196):
    """Made for somebody even bigger than he is. Half of the back has come down."""
    im, d = new(w, h)
    d.polygon([(30, h), (30, 40), (44, 26), (44, 8), (56, 0), (68, 16), (84, 10), (98, 22), (112, 48), (128, 62), (138, 88), (150, 96), (160, 104), (160, h)], fill=c(f[2]))
    d.polygon([(40, h), (40, 46), (58, 30), (84, 26), (104, 52), (122, 70), (132, 96), (150, 110), (150, h)], fill=c(f[1]))
    d.line([(30, h), (30, 40), (44, 26), (44, 8), (56, 0), (68, 16), (84, 10), (98, 22), (112, 48), (128, 62), (138, 88), (150, 96), (160, 104)], fill=c(f[5]), width=2)
    for y in range(24, h, 22):
        d.line([(31, y), (39, y)], fill=c(f[0]))
        d.line([(151, y + 90), (159, y + 90)], fill=c(f[0]))
    # rings of a sun with a bell in it, broken by the same blow
    for r, k in ((38, 3), (33, 0), (24, 3), (20, 0)):
        d.ellipse([90 - r, 92 - r, 90 + r, 92 + r], fill=c(f[k]))
    d.polygon([(85, 80), (95, 80), (100, 98), (105, 104), (75, 104), (80, 98)], fill=c("8a5c2c"))
    d.line([(86, 82), (80, 100)], fill=c("d99f4c"), width=2)
    d.line([(118, 70), (104, 88), (108, 100), (96, 120), (100, 140)], fill=c(f[0]), width=3)
    for x0, x1 in ((4, 40), (150, 186)):                            # the arms
        d.rectangle([x0, 118, x1, h], fill=c(f[2]))
        d.rectangle([x0, 118, x1, 128], fill=c(f[4]))
        d.line([(x0, 118), (x1, 118)], fill=c(f[5]), width=2)
        d.rectangle([x0 + 6, 138, x1 - 6, h - 12], fill=c(f[1]))
        d.line([(x0 + 6, h - 12), (x1 - 6, h - 12)], fill=c(f[4]))
    d.rectangle([40, 150, 150, h], fill=c(f[3]))                    # the seat
    d.rectangle([40, 150, 150, 158], fill=c(f[4]))
    d.line([(40, 150), (150, 150)], fill=c(f[5]), width=2)
    for x in (68, 95, 122):
        d.line([(x, 160), (x, h)], fill=c(f[2]))
    return outline(im, DARK)


def great_nest():
    """Straw, branches, blankets and what is left of the banners, in a ring"""
    W, H = 196, 92
    im, d = new(W, H)
    rng = np.random.default_rng(6)
    d.ellipse([3, 8, W - 4, H - 3], fill=c("2e1a16"))
    straw = ["bb9464", "976f4e", "7a5236", "5a3a2a", "d0ae78", "6e1f22"]
    for ring, n, cols in ((1.0, 240, (1, 2, 3, 5)), (.86, 220, (0, 1, 2, 3)), (.72, 150, (1, 2, 3))):
        for _ in range(n):
            t = rng.random() * 2 * np.pi
            x, y = W / 2 + np.cos(t) * (W / 2 - 14) * ring, H / 2 + 3 + np.sin(t) * (H / 2 - 13) * ring
            a = t + np.pi / 2 + rng.normal(0, .5)
            l = rng.integers(5, 13)
            d.line([(x - np.cos(a) * l, y - np.sin(a) * l * .5), (x + np.cos(a) * l, y + np.sin(a) * l * .5)],
                   fill=c(straw[cols[int(rng.integers(0, len(cols)))]]), width=1 + int(rng.random() < .3))
    d.ellipse([36, 24, W - 37, H - 20], fill=c("4a2c22"))
    d.ellipse([42, 28, W - 43, H - 23], fill=c("6b4632"))
    for _ in range(150):
        x, y = rng.normal(W / 2, 27), rng.normal(H / 2 + 1, 7)
        if ((x - W / 2) / 54) ** 2 + ((y - H / 2 - 1) / 18) ** 2 < 1:
            d.line([(x, y), (x + rng.integers(3, 9), y + rng.integers(-2, 3))], fill=c(straw[int(rng.integers(0, 4))]))
    # what is left of the banners, for a blanket
    for seed, turn, x, y, cloth in ((3, 58, 10, 42, ("3a1418", "5c1f22", "7c2c2a")), (5, -72, 112, 8, ("1c2c40", "2a435c", "3d6078"))):
        b = banner(seed, 84, STONE, cloth).crop((0, 8, 46, 84)).rotate(turn, Image.NEAREST, expand=True)
        b = b.crop(b.getbbox())
        b = b.resize((b.width, int(b.height * .62)), 0)
        im.alpha_composite(b, (x, y))
    d = ImageDraw.Draw(im)
    for _ in range(70):                                             # and straw over it
        t = rng.random() * 2 * np.pi
        x, y = W / 2 + np.cos(t) * (W / 2 - 16), H / 2 + 3 + np.sin(t) * (H / 2 - 14)
        d.line([(x, y), (x + rng.integers(-9, 10), y + rng.integers(-3, 4))], fill=c(straw[int(rng.integers(0, 5))]))
    a = np.array(im)
    a[..., 3] = np.where(a[..., 3] > 0, 255, 0)
    return outline(Image.fromarray(a), DARK)


def great_tally(w=280, h=104):
    """Fifty-seven marks, taller than you, each with a name next to it. After the last one there is a circle, empty."""
    im, d = new(w, h)
    rng = np.random.default_rng(57)
    col = ["e6dccb", "cbbda8", "b3a28e"]
    n = 0
    for row, much in enumerate((19, 19, 19)):
        for i in range(much):
            x, y = 6 + i * 14, 5 + row * 33
            t = int(rng.integers(-1, 2))
            d.line([(x + t, y), (x, y + 20)], fill=c(col[int(rng.integers(0, 2))]), width=3)
            d.line([(x + t + 3, y + 1), (x + 3, y + 19)], fill=c("2a1a1c"))
            for k in range(int(rng.integers(3, 6))):                # the name, too small to read from here
                q = y + 1 + k * 4
                d.line([(x + 6, q), (x + 6 + int(rng.integers(2, 5)), q + int(rng.integers(-1, 2)))], fill=c(col[2]))
            n += 1
    assert n == 57
    d.ellipse([w - 13, 73, w - 3, 95], outline=c("a63a2c"), width=2)
    return im


def hearth_bell(w=52):
    """The bell of Emberwick: carried here, and set down on a clean cloth"""
    b = great_bell(w, False)
    im, d = new(w + 34, b.height + 12)
    H = im.height
    edge = [(2, H - 13), (9, H - 6), (16, H - 5), (24, H - 1), (40, H - 3), (56, H - 1), (w + 16, H - 4), (w + 24, H - 3), (w + 32, H - 10)]
    d.polygon(edge + [(w + 25, H - 19), (w, H - 22), (30, H - 21), (12, H - 20)], fill=c("b8a890"))
    d.line(edge, fill=c("7a6a5c"), width=2)
    for x in (12, 30, w + 8, w + 22):
        d.line([(x, H - 14), (x + 3, H - 6)], fill=c("978873"))
    d.ellipse([18, H - 16, w + 18, H - 5], fill=c("5a4a44"))
    im.alpha_composite(b, (17, 4))
    return outline(im, DARK)


def clean_cloth():
    im, d = new(44, 20)
    d.polygon([(2, 8), (9, 3), (20, 1), (35, 3), (41, 10), (35, 14), (31, 18), (20, 16), (8, 17)], fill=c("cdbfa6"))
    d.line([(2, 8), (8, 17), (20, 16), (31, 18), (35, 14), (41, 10)], fill=c("8a7a68"), width=2)
    d.line([(12, 3), (10, 15)], fill=c("b3a58e"))
    d.line([(33, 4), (30, 15)], fill=c("b3a58e"))
    return outline(im, DARK)


def flat_door(flip=False):
    """A bronze door on its back on the floor, bent outwards"""
    im, d = new(150, 78)
    p = [(16, 12), (118, 2), (146, 48), (34, 70)]
    d.polygon([(x, y + 6) for x, y in p], fill=c("2e1f18"))
    d.polygon(p, fill=c("7a5830"))
    L = lambda u, v: tuple((1 - v) * ((1 - u) * np.array(p[0]) + u * np.array(p[1])) + v * ((1 - u) * np.array(p[3]) + u * np.array(p[2])))
    for u0, u1 in ((.07, .33), (.38, .64), (.69, .94)):
        for v0, v1 in ((.1, .46), (.55, .9)):
            d.polygon([L(u0, v0), L(u1, v0), L(u1, v1), L(u0, v1)], fill=c("59401f"), outline=c("a87a3c"))
    d.line([p[0], p[1]], fill=c("d2a052"), width=2)
    d.line([p[0], p[3]], fill=c("b88a44"), width=2)
    d.line([p[3], p[2]], fill=c("4a3318"), width=2)
    q = L(.52, .5)                                                  # the dent, from the inside
    burst = [(-34, -4), (-20, -9), (-14, -20), (-2, -11), (14, -17), (18, -7), (36, -5), (22, 3), (28, 14), (8, 11), (-4, 20), (-12, 10), (-28, 12), (-22, 2)]
    d.polygon([(q[0] + x, q[1] + y) for x, y in burst], fill=c("17100e"))
    for (x, y), (x1, y1) in zip(burst, burst[1:] + burst[:1]):      # the bronze is torn, and stands up
        if y + y1 > -8:
            d.line([(q[0] + x, q[1] + y), (q[0] + x1, q[1] + y1)], fill=c("e0b060"), width=2)
        else:
            d.line([(q[0] + x, q[1] + y), (q[0] + x1, q[1] + y1)], fill=c("4a3318"), width=2)
    for i in range(4):                                              # green with age
        x, y = L(.12 + i * .23, .3 + (i % 2) * .4)
        d.line([(x, y), (x + 5, y + 2)], fill=c("5a7a66"), width=2)
    im = outline(im, DARK)
    return im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im


def claws(w=150, h=96, f=STONE):
    """Four at a time, twice"""
    im, d = new(w, h)
    for x0, y0, dx, dy, k in ((14, 8, -7, 62, 1.0), (84, 0, 14, 78, 1.0)):
        for i in range(4):
            x, y = x0 + i * 14, y0 + (6, 0, 2, 9)[i]
            d.polygon([(x, y), (x + 5, y + 4), (x + 5 + dx, y + dy * .8), (x + dx + 1, y + dy), (x + dx - 1, y + dy * .7)], fill=c("0f0a0e"))
            d.line([(x + 6, y + 5), (x + 6 + dx, y + dy * .8)], fill=c(f[5]))
    return im


def wall_shield(seed, f):
    im, d = new(26, 28)
    d.ellipse([1, 2, 24, 26], fill=c(f[0]))
    d.ellipse([2, 1, 23, 23], fill=c("4b505f"))
    d.ellipse([4, 3, 21, 21], fill=c(("4f2226", "2f4452")[seed % 2]))
    d.arc([2, 1, 23, 23], 180, 300, fill=c("9aa2b0"), width=2)
    d.ellipse([9, 8, 16, 15], fill=c("7d8592"))
    d.point((11, 10), fill=c("d5dae0"))
    if seed % 3 == 0:
        d.line([(6, 5), (18, 20)], fill=c(f[0]), width=2)
    return outline(im, DARK)


def singers(f, n=5):
    """Cut into the wall: a row of big horned people with their mouths open, and a bell above them"""
    im, d = new(n * 30 + 6, 96)
    W = im.width
    d.rectangle([0, 0, W - 1, 95], fill=c(f[4]))
    d.rectangle([3, 3, W - 4, 92], fill=c(f[0]))
    d.rectangle([3, 86, W - 4, 92], fill=c(f[2]))
    for i in range(n):
        x, y = 18 + i * 30, 40 + abs(i - n // 2) * 4
        for k, dx in ((3, 1), (4, 0)):                              # light from the left
            col = c(f[k])
            d.polygon([(x - 13 + dx, 86), (x - 11 + dx, y + 17), (x - 5 + dx, y + 11), (x + 5 + dx, y + 11), (x + 11 + dx, y + 17), (x + 13 + dx, 86)], fill=col)
            d.ellipse([x - 7 + dx, y - 6, x + 7 + dx, y + 12], fill=col)
            d.line([(x - 6 + dx, y), (x - 11 + dx, y - 5), (x - 10 + dx, y - 13)], fill=col, width=3)
            d.line([(x + 6 + dx, y), (x + 11 + dx, y - 5), (x + 10 + dx, y - 13)], fill=col, width=3)
        d.ellipse([x - 2, y + 3, x + 3, y + 9], fill=c(f[0]))        # singing
        d.line([(x - 4, y), (x - 2, y)], fill=c(f[0]))
        d.line([(x + 3, y), (x + 5, y)], fill=c(f[0]))
        for q in (-6, 0, 6):
            d.line([(x + q, y + 26), (x + q, 85)], fill=c(f[2]))
        d.line([(x - 12, y + 20), (x - 12, 85)], fill=c(f[5]))
        if i == 3:                                                  # somebody has knocked a face off
            d.polygon([(x - 8, y - 4), (x + 4, y - 8), (x + 9, y + 6), (x - 2, y + 13)], fill=c(f[1]))
    return im


def plinth(f, w=104):
    im, d = new(w, 26)
    d.rectangle([4, 2, w - 5, 14], fill=c(f[4]))
    d.rectangle([4, 14, w - 5, 24], fill=c(f[2]))
    d.line([(4, 14), (w - 5, 14)], fill=c(f[5]))
    d.line([(4, 2), (w - 5, 2)], fill=c(f[3]))
    return outline(im, DARK)


def halls():
    """Everything that stands in the halls"""
    from paint import HALL, ARMY, CHOIR, LAIR
    h = lambda p: ["%02x%02x%02x" % tuple(v) for v in p["face"]]
    out = dict(door_great_shut=great_door(), door_great_open=great_door(True), door_side_shut=great_door(False, 116, 172, False), door_side_open=great_door(True, 116, 172),
               bowl_cold=bowl(False), bowl_lit=bowl(True), hall_rack0=rack(0), hall_rack1=rack(1), hall_rack3=rack(3), hall_map=map_table(h(ARMY)), hall_shields=shields(),
               hall_fallen_bell=great_bell(84, True, True), hall_fallen_bell2=great_bell(50, True, True), den_nest=great_nest(), den_tally=great_tally(),
               den_bell=hearth_bell(), clean_cloth=clean_cloth(), hall_plinth=plinth(h(CHOIR)))
    strip = Image.new("RGBA", (160, 58))
    for i in range(4):
        strip.paste(bowl(True, i), (i * 40, 0))
    out["bowl_fire"] = strip                                        # the same bowl, four pictures next to each other
    for k, p in (("gate", HALL), ("muster", ARMY), ("bells", CHOIR), ("den", LAIR)):
        f = h(p)
        out["col_%s" % k] = column({"gate": 230, "muster": 176, "bells": 200, "den": 210}[k], {"gate": 44}.get(k, 36), seed=3, f=f)
        out["col_%s_broken" % k] = column(112, {"gate": 44}.get(k, 36), True, 4, f)
        out["col_%s_stump" % k] = column(64, {"gate": 44}.get(k, 36), True, 12, f)
        for i in range(2):
            out["rubble_%s%d" % (k, i)] = rubble(2 + i * 3, 7, 52, f)
    for i in range(9):
        out["grave%d" % i] = grave(i + 1, h(CHOIR))
    f = h(CHOIR)
    for i, (n, swept, gone) in enumerate(((6, -1, (1,)), (7, -1, ()), (6, 5, ()), (7, -1, (4,)), (6, -1, (0, 3)), (7, -1, (6,)))):
        out["seats%d" % i] = seats(n, f, swept, i + 1, gone)
    return out


# --- the way down: the fallen sky city, and the burned chimneys ---------------------------------------------

MARBLE = ("3b4560", "5a6684", "7f8eab", "a5b3ca", "c9d4e2", "eef3f7")


def tower(h=150, w=46, lean=0, roof=True, seed=1):
    """A tower of the sky people: pale stone, a blue pointed roof, gold edges. Fallen ones lean, or have lost their top"""
    rng = np.random.default_rng(seed)
    im, d = new(w + 20, h + 4)
    d = ImageDraw.Draw(im)
    x0, x1, top = 10, 10 + w, 50 if roof else 14
    for x in range(x0, x1):
        k = (x - x0) / w
        i = 1 if k < .1 else 2 if k < .24 else 4 if k < .42 else 5 if k < .54 else 4 if k < .66 else 3 if k < .82 else 2
        y0 = top if roof else top + int(rng.integers(0, 3)) + int(12 * abs(np.sin(k * 7 + seed)))
        d.line([(x, y0), (x, h)], fill=c(MARBLE[i]))
    for y in range(top + 14, h, 14):
        d.line([(x0, y), (x1 - 1, y)], fill=c(MARBLE[2]))
        for x in range(x0 + (y // 14 % 2) * 8, x1, 16):
            d.line([(x, y), (x, min(h, y + 13))], fill=c(MARBLE[2]))
    for y in (top + 20, top + 62):
        if y + 24 < h:
            d.rectangle([x0 + w // 2 - 5, y + 5, x0 + w // 2 + 5, y + 22], fill=c("141a2c"))
            d.ellipse([x0 + w // 2 - 5, y, x0 + w // 2 + 5, y + 10], fill=c("141a2c"))
    if roof:
        d.polygon([(x0 - 6, top), (x0 + w // 2, 2), (x1 + 5, top)], fill=c("2f5f9c"))
        d.polygon([(x0 + w // 2, 2), (x1 + 5, top), (x0 + w * 2 // 3, top)], fill=c("214673"))
        d.polygon([(x0 + 4, top), (x0 + w // 2, 4), (x0 + 14, top)], fill=c("5a94cf"))
        d.rectangle([x0 - 6, top, x1 + 5, top + 4], fill=c("d9a945"))
        d.line([(x0 - 6, top + 4), (x1 + 5, top + 4)], fill=c("8a5f22"))
    im = outline(im)
    if lean:
        im = im.rotate(lean, Image.NEAREST, expand=True)
        im = im.crop(im.getbbox())
    return im


def wind_bell(ringing=False):
    """A bent golden post with a bell on it"""
    im, d = new(40, 62)
    d = ImageDraw.Draw(im)
    d.rectangle([7, 10, 10, 60], fill=c("8a5f22"))
    d.line([(8, 10), (8, 60)], fill=c("d9a945"))
    d.arc([7, 2, 31, 26], 180, 300, fill=c("d9a945"), width=3)
    d.rectangle([3, 57, 14, 61], fill=c(MARBLE[2]))
    d.line([(3, 57), (14, 57)], fill=c(MARBLE[4]))
    s = 2 if ringing else 0
    d.line([(25, 4), (25 + s, 12)], fill=c("8a5f22"))
    b = ["5a6684", "7f8eab", "c9d4e2"] if not ringing else ["b07a26", "ecc25a", "fff3bf"]
    d.polygon([(21 + s, 13), (29 + s, 13), (32 + s, 28), (18 + s, 28)], fill=c(b[1]))
    d.line([(22 + s, 14), (20 + s, 27)], fill=c(b[2]), width=2)
    d.line([(29 + s, 14), (31 + s, 27)], fill=c(b[0]), width=2)
    d.rectangle([17 + s, 28, 33 + s, 30], fill=c(b[0]))
    d.rectangle([24 - s, 31, 26 - s, 34], fill=c("d9a945"))
    return outline(im)


def chimney(h=110, w=26, seed=1):
    """All that a burned town leaves behind"""
    rng = np.random.default_rng(seed)
    wide = w + 26
    im, d = new(wide + 4, h + 4)
    d = ImageDraw.Draw(im)
    m = wide // 2 + 2
    for y in range(4, h, 6):
        hw = w // 2 + (10 if y > h - 38 else 0)
        off = (y // 6 % 2) * 5
        for x in range(m - hw - off, m + hw, 10):
            q0, q1 = max(x, m - hw), min(x + 8, m + hw)
            if q1 > q0:
                col = ["4a4348", "5b5255", "6b605f", "3a3439"][int(rng.integers(0, 4))]
                d.rectangle([q0, y, q1, y + 4], fill=c(col))
                d.line([(q0, y), (q1, y)], fill=c("7d706c"))
    d.rectangle([m - w // 2 - 3, 2, m + w // 2 + 3, 7], fill=c("7d706c"))
    d.rectangle([m - 13, h - 22, m + 13, h], fill=c("0e0b0f"))
    d.pieslice([m - 13, h - 34, m + 13, h - 10], 180, 360, fill=c("0e0b0f"))
    d.arc([m - 15, h - 36, m + 15, h - 8], 180, 360, fill=c("9a8d82"), width=2)
    return outline(im)


def descent():
    out = dict(sky_bell=wind_bell(), sky_bell_on=wind_bell(True), sky_tower0=tower(170, 50, 0, True, 1), sky_tower1=tower(120, 46, 0, False, 5),
               sky_tower2=tower(150, 44, 74, True, 3), sky_tower3=tower(150, 48, -13, True, 7), sky_tower4=tower(74, 50, 0, False, 9))
    for i in range(3):
        out["chimney%d" % i] = chimney(104 + i * 16, 26, i + 1)
        out["rubble_sky%d" % i] = rubble(2 + i * 3, 7, 52, MARBLE)
    return out
