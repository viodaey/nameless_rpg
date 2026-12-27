"""Small things that stand on the story maps, drawn at game size."""
import os
import numpy as np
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
