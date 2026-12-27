"""Pixel art helpers for the story maps: rock, water, ground and cave paintings.
Everything is drawn at the size it has in the game (16-bit look, few colours)."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
from scipy.spatial import cKDTree


def hexc(s):
    return np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], np.uint8)


def ramp(s):
    return np.stack([hexc(c) for c in s.split()])


CAVE = dict(floor=ramp("373a50 3b3e55 3f435b 454962"), floor_line="282a3c",
            face=ramp("231f30 322c42 433b56 564d69 6d6480 8a829a"), top=ramp("0d0c14 0f0e17"), rim="8f8aa6",
            water=ramp("123450 174262 1c5277"), shore="4d93b0", bank=ramp("231f30 322c42"))
EMBER = dict(CAVE, floor=ramp("42303a 47343e 4c3841 543f47"), floor_line="2b1f2a",
             face=ramp("271820 3a222b 512f36 6b4042 87574f a87860"), rim="b98a6c", top=ramp("0d090e 100b11"))
HALL = dict(EMBER, floor=ramp("4a3a42 54434a 5f4d52 6b585a"), floor_line="2d2029",
            face=ramp("1d141d 2c1f29 3f2d36 543d43 6c5050 87675c"), rim="b98a6c")
# the same halls, each with its own stone: iron grey for the army, green bronze for the singers, and Murr's own
ARMY = dict(HALL, floor=ramp("41434f 4b4d5a 565866 616370"), floor_line="262834",
            face=ramp("14151e 21242f 313642 434957 5c6372 7d8592"), rim="98a0ab", top=ramp("0a0b10 0d0e14"))
CHOIR = dict(HALL, floor=ramp("3b4a4c 455557 516163 5c6d6d"), floor_line="212d30",
             face=ramp("10191d 1a272c 283a3e 394e50 516766 728983"), rim="95ab9c", top=ramp("090e10 0c1214"))
LAIR = dict(HALL, floor=ramp("513a39 5d4441 6a4f49 765a51"), floor_line="301c1f",
            face=ramp("1b0f14 2e191e 45272a 5d3935 795047 996b58"), rim="c49070", top=ramp("0c070a 10090c"))
LAVA = ramp("5c1a1c 8f2a20 c9481f f08232 ffc65a")
SNOW = dict(floor=ramp("c3d0e3 cbd8e9 d2deed dbe6f2"), floor_line="96a5c0",
            face=ramp("2b2f42 3c4158 525872 6b7390 8a93ae b0bbd0"), top=ramp("1a1c2a 1d1f2c"), rim="eef5fb",
            water=ramp("1d3b57 24486a 2b557a"), shore="8fb8d0", bank=ramp("3c4158 525872"))
GRASS = dict(floor=ramp("6fa25a 72a55d 74a75f 78ab62"), floor_line="4f8248",
             face=ramp("33312f 4a4a55 61594b 6f6559 877a6d a0948a"), top=ramp("74a75f 7bb064"), rim="a0b0b6",
             water=ramp("1f5f6b 276b75 2f7580"), shore="a8d4d8", bank=ramp("4a4a55 61594b"))
SAND = ramp("ccb185 d1b78a d5bc90 dac299")
PATH = ramp("82756a 877a6d 8b7e71 908376")


class Canvas:
    def __init__(self, w, h, seed=1):
        self.w, self.h = w, h
        self.rng = np.random.default_rng(seed)
        self.img = np.zeros((h, w, 4), np.uint8)
        self.img[..., 3] = 255
        self.yy, self.xx = np.mgrid[0:h, 0:w].astype(np.float32)

    def noise(self, size, octaves=1):
        out = np.zeros((self.h, self.w), np.float32)
        amp, tot = 1.0, 0
        for _ in range(octaves):
            g = self.rng.random((int(self.h / size) + 4, int(self.w / size) + 4))
            z = nd.zoom(g, size, order=3)[:self.h, :self.w]
            out += z * amp
            tot += amp
            amp *= 0.5
            size = max(2, size // 2)
        return out / tot

    # shapes as signed fields: below 0 is inside
    def line(self, pts, width):
        d = np.full((self.h, self.w), 1e9, np.float32)
        ws = width if isinstance(width, (list, tuple)) else [width] * len(pts)
        for (x0, y0), (x1, y1), w0, w1 in zip(pts, pts[1:], ws, ws[1:]):
            dx, dy = x1 - x0, y1 - y0
            t = np.clip(((self.xx - x0) * dx + (self.yy - y0) * dy) / max(1, dx * dx + dy * dy), 0, 1)
            d = np.minimum(d, np.hypot(self.xx - x0 - t * dx, self.yy - y0 - t * dy) - (w0 + (w1 - w0) * t) / 2)
        return d

    def ellipse(self, cx, cy, rx, ry):
        return (np.hypot((self.xx - cx) / rx, (self.yy - cy) / ry) - 1) * min(rx, ry)

    def rect(self, x0, y0, x1, y1):
        return np.maximum(np.maximum(x0 - self.xx, self.xx - x1), np.maximum(y0 - self.yy, self.yy - y1))

    def rough(self, field, amount=6, size=24):
        """A mask with a natural, slightly wobbly edge, without loose pixels."""
        m = field + (self.noise(size) - 0.5) * 2 * amount < 0
        return nd.median_filter(m, 5)

    def shade(self, mask, colors, value):
        i = np.clip((value * len(colors)).astype(int), 0, len(colors) - 1)
        self.img[mask, :3] = colors[i][mask]

    def fill(self, mask, color):
        self.img[mask, :3] = hexc(color) if isinstance(color, str) else color

    def stones(self, sx, sy, jitter=0.9):
        """Cells like cracked rock. Returns id value, distance to the edge, and position in the cell."""
        gx, gy = int(self.w / sx) + 3, int(self.h / sy) + 3
        px = (np.arange(gx)[None, :] + self.rng.random((gy, gx)) * jitter - 1) * sx
        py = (np.arange(gy)[:, None] + self.rng.random((gy, gx)) * jitter - 1) * sy
        pts = np.stack([px.ravel() / sx, py.ravel() / sy], 1)
        d, i = cKDTree(pts).query(np.stack([self.xx.ravel() / sx, self.yy.ravel() / sy], 1), k=2)
        shape = (self.h, self.w)
        val = self.rng.random(len(pts))[i[:, 0]].reshape(shape)
        rel_x = (self.xx.ravel() / sx - pts[i[:, 0], 0]).reshape(shape)
        rel_y = (self.yy.ravel() / sy - pts[i[:, 0], 1]).reshape(shape)
        return val, (d[:, 1] - d[:, 0]).reshape(shape), rel_x, rel_y

    def ground(self, mask, pal, line=None, flags=False):
        v = self.noise(34, 2)
        self.shade(mask, pal, np.clip((v - 0.25) * 1.9, 0, 0.999))
        if flags:
            _, e, _, _ = self.stones(30, 22)
            self.fill(mask & (e < 0.045) & (self.noise(20) > 0.45), line)
        # small stones and cracks
        spots = np.argwhere(mask)
        for y, x in spots[self.rng.integers(0, len(spots), len(spots) // 420)]:
            n = self.rng.integers(1, 4)
            if y + 1 < self.h and x + n < self.w and mask[y:y + 2, x:x + n].all():
                self.img[y, x:x + n, :3] = pal[-1] if self.rng.random() < 0.5 else hexc(line)
                if self.rng.random() < 0.4:
                    self.img[y + 1, x:x + n, :3] = hexc(line)

    def grass_tufts(self, mask, n):
        spots = np.argwhere(nd.binary_erosion(mask, iterations=6))
        for y, x in spots[self.rng.integers(0, len(spots), n)]:
            for dx in range(0, self.rng.integers(5, 12), 3):
                if x + dx + 1 >= self.w:
                    break
                self.img[y - 1, x + dx, :3] = hexc("4f8248")
                self.img[y, x + dx + 1, :3] = hexc("4f8248")

    def cliff(self, mask, pal, cell=(15, 13)):
        """Rock faces: blocks lit from the upper left, darker towards the bottom."""
        val, e, rx, ry = self.stones(*cell)
        depth = np.zeros((self.h, self.w), np.float32)
        run = np.zeros(self.w, np.float32)
        for y in range(self.h):
            run = np.where(mask[y], run + 1, 0)
            depth[y] = run
        total = np.zeros_like(depth)
        run[:] = 0
        for y in range(self.h - 1, -1, -1):
            run = np.where(mask[y], np.maximum(run, depth[y]), 0)
            total[y] = run
        t = depth / np.maximum(total, 1)
        v = 0.62 + (val - 0.5) * 0.26 - (rx + ry) * 0.24 - t * 0.34
        v[e < 0.10] -= 0.30
        self.shade(mask, pal["face"], np.clip(v, 0.02, 0.98))
        self.fill(mask & (depth <= 1), pal["rim"])
        self.fill(mask & (depth > 1) & (depth <= 2) & (val > 0.4), pal["face"][-1])
        # shadow on the ground below
        below = nd.shift(mask, (6, 0), order=0) & ~mask
        dark = below & ~nd.shift(mask, (0, 0), order=0)
        self.img[dark, :3] = (self.img[dark, :3] * 0.72).astype(np.uint8)

    def tops(self, mask, pal):
        self.shade(mask, pal["top"], self.noise(40))
        edge = mask & ~nd.binary_erosion(mask, iterations=1, border_value=1)
        self.fill(edge, pal["face"][3])

    def water(self, mask, pal):
        """Still water. The moving glints come from a shader in the game."""
        d = nd.distance_transform_edt(mask)
        self.shade(mask, pal["water"], np.clip(0.95 - d / 60 + (self.noise(30) - 0.5) * 0.4, 0, 0.99))
        # the bank on the far side drops into the water
        for i in range(5, 0, -1):
            lip = mask & ~nd.shift(mask, (i, 0), order=0, cval=1)
            self.fill(lip, pal["bank"][1 if i > 3 else 0])
        lip = nd.shift(mask & ~nd.shift(mask, (1, 0), order=0, cval=1), (5, 0), order=0) & mask
        self.fill(lip, pal["shore"])
        edge = mask & ~nd.binary_erosion(mask, iterations=1, border_value=1) & nd.shift(mask, (1, 0), order=0, cval=1)
        self.fill(edge, pal["shore"])

    def glow(self, cx, cy, rx, ry, color, strength, steps=5, mask=None):
        """Light in a few flat steps, so that it stays pixel art."""
        d = np.hypot((self.xx - cx) / rx, (self.yy - cy) / ry)
        k = np.ceil(np.clip(1 - d, 0, 1) * steps) / steps * strength
        if mask is not None:
            k = k * mask
        c = hexc(color).astype(np.float32)
        a = self.img[..., :3].astype(np.float32)
        self.img[..., :3] = np.clip(a + (c - a) * k[..., None], 0, 255).astype(np.uint8)

    def masonry(self, mask, pal, bw=34, bh=17, top=0, dark=0.35):
        """Big cut blocks in rows, lit from above, darker towards the top where the light doesn't reach."""
        row = np.floor((self.yy - top) / bh)
        x = self.xx + (row % 2) * bw / 2
        col = np.floor(x / bw)
        fx, fy = x - col * bw, (self.yy - top) - row * bh
        h = np.sin(col * 127.1 + row * 311.7) * 43758.5453
        val = h - np.floor(h)
        bottom = self.yy[mask].max()
        v = 0.30 + (val - .5) * .16 + (self.yy - top) / (bottom - top) * dark - (self.noise(9) - .5) * .16
        v = np.where(fy < 1.5, v + .16, v)
        v = np.where((fx < 1) | (fy >= bh - 1), v - .26, v)
        chip = (self.noise(6) > .84) & ((fx < 5) | (fy > bh - 5))
        v = np.where(chip, v - .16, v)
        self.shade(mask, pal["face"], np.clip(v, .02, .98))

    def slabs(self, mask, pal, sx=48, sy=32, broken=.5):
        """Laid floor: straight slabs, with cracks in some of them"""
        row = np.floor(self.yy / sy)
        x = self.xx + (row % 2) * sx / 2
        col = np.floor(x / sx)
        h = np.sin(col * 91.7 + row * 47.3) * 9631.77
        val = h - np.floor(h)
        v = .5 + (val - .5) * .5 + (self.noise(30, 2) - .5) * .7
        self.shade(mask, pal["floor"], np.clip(v, 0, .99))
        fx, fy = x - col * sx, self.yy - row * sy
        self.fill(mask & (fy < 1) & (fx > 1), pal["floor"][3])
        self.fill(mask & ((fx < 1) | (fy >= sy - 1)), pal["floor_line"])
        _, e, _, _ = self.stones(26, 20)
        self.fill(mask & (e < .05) & (self.noise(26) > broken + .08), pal["floor_line"])

    def chasm(self, mask, pal, depth=44, burning=True):
        """A deep split: the far wall goes down into the dark, with a river of fire at the bottom."""
        d = np.zeros((self.h, self.w), np.float32)
        run = np.zeros(self.w, np.float32)
        for y in range(self.h):
            run = np.where(mask[y], run + 1, 0)
            d[y] = run
        wall = mask & (d <= depth)
        fire = mask & (d > depth)
        if not burning:
            depth *= 2
            wall, fire = mask, mask & False
        val, e, rx, ry = self.stones(13, 17)
        t = d / depth
        v = .72 - t * .55 + (val - .5) * .2 - rx * .22 - (e < .1) * .2
        self.shade(wall, pal["face"], np.clip(v, .02, .98))
        # the wall is lit from below, just above the fire
        red = np.clip((t - .55) * 1.6, 0, 1) * wall * burning
        k = (np.ceil(red * 4) / 4 * .62)[..., None]
        a = self.img[..., :3].astype(float)
        self.img[..., :3] = (a * (1 - k) + np.array([201, 72, 31]) * k).astype(np.uint8)
        edge = nd.distance_transform_edt(fire)
        flow = np.abs(self.noise(22, 2) - .5)
        v = np.clip(.98 - flow * 5.2, 0, .99) * np.clip(edge / 7 + .35, 0, 1)
        self.shade(fire, LAVA, v)
        self.fill(wall & (d <= 1), pal["rim"])
        self.fill(wall & (d > 1) & (d <= 3), pal["face"][4])
        # near rim
        near = ~mask & nd.shift(mask, (2, 0), order=0, cval=0)
        self.fill(near, pal["rim"])

    def heat(self, split, mask, reach=44, strength=.30):
        """What a chasm full of fire does to the floor around it"""
        d = nd.distance_transform_edt(~split)
        k = np.ceil(np.clip(1 - d / reach, 0, 1) * 4) / 4 * strength * mask
        a = self.img[..., :3].astype(float)
        self.img[..., :3] = (a + (np.array([217, 90, 40]) - a) * k[..., None]).astype(np.uint8)

    def dim(self, mask, k):
        self.img[mask, :3] = (self.img[mask, :3] * k).astype(np.uint8)

    def frieze(self, wall, y, pal):
        """A band of cut stone high on a wall"""
        f = pal["face"]
        for dy, i in ((0, 5), (1, 3), (2, 3), (3, 1), (18, 4), (19, 1)):
            self.fill(wall & (self.yy == y + dy), f[i])
        band = wall & (self.yy > y + 3) & (self.yy < y + 18)
        self.fill(band, f[1])
        self.fill(band & (self.xx % 16 < 9) & (self.yy > y + 6) & (self.yy < y + 16), f[2])
        self.fill(band & (self.xx % 16 < 9) & (self.yy == y + 7), f[4])

    def coping(self, rock, open_, pal, wide=11):
        """The cut stones along the top of a wall, where the light just reaches them"""
        d = nd.distance_transform_edt(~open_)
        band = rock & (d <= wide)
        self.shade(band, pal["face"], np.clip(.52 - d / wide * .2 + (self.noise(7) - .5) * .2, .02, .98))
        self.fill(band & (((self.xx + self.yy) % 30 < 1) | (d > wide - 1)), pal["face"][0])
        self.fill(band & (d <= 1), pal["face"][4])

    def niche(self, wall, x, top, base, r, pal):
        """An arched hollow in a wall, for a statue"""
        n = np.minimum(self.rect(x - r, top + r, x + r, base), self.ellipse(x, top + r, r, r * .9))
        self.fill(wall & (n < 4), pal["face"][4])
        self.fill(wall & (n < 1), pal["face"][0])
        self.shade(wall & (n < -1), pal["top"], np.clip((self.yy - top) / (base - top), 0, .99))

    def road(self, mask, pal, x, split):
        """What is left of a bridge: a slab road with broken edges, and its sides against the fire"""
        self.slabs(mask, pal, 36, 18, .4)
        self.fill(mask & ~nd.shift(mask, (0, 2), order=0) & (self.xx < x), pal["rim"])
        self.fill(mask & ~nd.shift(mask, (0, -3), order=0) & (self.xx > x), pal["face"][1])
        for sgn in (-1, 1):
            rim = split & ~mask & nd.shift(mask, (0, sgn * 7), order=0)
            self.fill(rim, pal["face"][2 if sgn < 0 else 1])
            self.fill(rim & (self.yy % 18 < 1), pal["face"][0])

    def paste(self, sprite, x, y):
        im = Image.fromarray(self.img)
        im.alpha_composite(sprite, (int(x), int(y)))
        self.img = np.array(im)

    def save(self, path):
        Image.fromarray(self.img[..., :3]).save(path, optimize=True)


# --- cave paintings ----------------------------------------------------------

INK = dict(black="2a2026", red="a63a2c", dark="6e1f22", ochre="cf8a3e", yellow="e8c14d", white="e6dccb",
           blue="3f86c4", green="58a866", grey="8c8494")


class Mural:
    """Rough strokes on rock, drawn after the sketches in the concept video."""

    def __init__(self, w=128, h=88, seed=3):
        self.im = Image.new("RGBA", (w, h))
        self.d = ImageDraw.Draw(self.im)
        self.rng = np.random.default_rng(seed)

    def ink(self, c):
        return tuple(int(v) for v in hexc(INK[c])) + (255,)

    def stroke(self, pts, c="black", w=2, wobble=0.6):
        out = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:]):
            n = max(1, int(np.hypot(x1 - x0, y1 - y0) / 6))
            for i in range(n):
                t = i / n
                j = self.rng.normal(0, wobble, 2) if i or out else (0, 0)
                out.append((x0 + (x1 - x0) * t + j[0], y0 + (y1 - y0) * t + j[1]))
        out.append(pts[-1])
        self.d.line([(round(a), round(b)) for a, b in out], fill=self.ink(c), width=w, joint="curve")

    def ring(self, x, y, r, c="black", w=2, ry=None):
        a = np.linspace(0, 2 * np.pi, 18)
        self.stroke([(x + np.cos(t) * r, y + np.sin(t) * (ry or r)) for t in a], c, w, 0.25)

    def blob(self, pts, c):
        self.d.polygon(pts, fill=self.ink(c))

    def dot(self, x, y, c="black", r=1):
        self.d.rectangle([x, y, x + r, y + r], fill=self.ink(c))

    def person(self, x, y, s=1.0, c="black", arms=((-8, -4), (8, -4)), mouth=None, dead=False, flip=False, legs=((-6, 16), (6, 16))):
        """x, y is the middle of the body."""
        k = -1 if flip else 1
        P = lambda dx, dy: (x + dx * s, y + dy * s * k)
        r = 7 * s
        hx, hy = P(0, -16)
        self.ring(hx, hy, r, c)
        self.stroke([P(0, -9), P(0, 6)], c)
        for a in arms:
            self.stroke([P(0, -4), P(*a)], c)
        for l in legs:
            self.stroke([P(0, 6), P(*l)], c)
        if dead:
            for ex in (-3, 3):
                self.stroke([(hx + ex - 1, hy - 2), (hx + ex + 1, hy)], c, 1, 0)
                self.stroke([(hx + ex + 1, hy - 2), (hx + ex - 1, hy)], c, 1, 0)
        else:
            self.dot(hx - 3, hy - 2 * k, c, 0)
            self.dot(hx + 2, hy - 2 * k, c, 0)
        if mouth == "smile":
            self.stroke([(hx - 3, hy + 2 * k), (hx, hy + 4 * k), (hx + 3, hy + 2 * k)], c, 1, 0)
        elif mouth == "sad":
            self.stroke([(hx - 3, hy + 4 * k), (hx, hy + 2 * k), (hx + 3, hy + 4 * k)], c, 1, 0)
        elif mouth == "grin":
            self.stroke([(hx - 3, hy + 3 * k), (hx + 1, hy + 3 * k), (hx + 4, hy + 1 * k)], c, 1, 0)

    def flame(self, x, y, s=1.0):
        self.blob([(x - 4 * s, y), (x - 3 * s, y - 6 * s), (x, y - 12 * s), (x + 3 * s, y - 6 * s), (x + 4 * s, y)], "red")
        self.blob([(x - 2 * s, y), (x, y - 7 * s), (x + 2 * s, y)], "yellow")

    def cloud(self, x, y, s=1.0, c="grey"):
        for dx, dy, r in [(-10, 2, 6), (-2, -3, 8), (8, 0, 7), (0, 4, 7)]:
            self.d.ellipse([x + (dx - r) * s, y + (dy - r * .7) * s, x + (dx + r) * s, y + (dy + r * .7) * s], fill=self.ink(c))

    def done(self, wear=0.13):
        """Old paint: worn away in places, and a little transparent."""
        a = np.array(self.im)
        h, w = a.shape[:2]
        g = nd.zoom(self.rng.random((h // 3 + 2, w // 3 + 2)), 3, order=1)[:h, :w]
        gone = (g < wear) | (self.rng.random((h, w)) < 0.05)
        a[gone, 3] = 0
        lighter = g > 0.72
        a[lighter, :3] = np.clip(a[lighter, :3] * 1.13 + 6, 0, 255)
        a[..., 3] = (a[..., 3] * 0.94).astype(np.uint8)
        return Image.fromarray(a)


def murals():
    out = {}
    # 1 Roy aims, Wenna holds up the arrow
    def archers(third=False):
        m = Mural(seed=11)
        m.person(34, 50, 1.25, arms=((22, -5), (10, -6)))
        a = np.linspace(-1.1, 1.1, 9)
        m.stroke([(48 + np.cos(t) * 14, 43 + np.sin(t) * 19) for t in a], "ochre", 2, .2)
        m.stroke([(54, 26), (44, 44), (54, 60)], "white", 1, .2)
        m.stroke([(42, 44), (70, 43)], "black", 1, .1)
        m.stroke([(66, 40), (70, 43), (66, 46)], "red", 1, 0)
        m.person(92, 50, 1.25, arms=((-11, -2), (12, -9)))
        m.stroke([(107, 54), (109, 26)], "ochre", 1, .1)
        m.stroke([(106, 31), (109, 26), (112, 31)], "red", 1, 0)
        # the white cloth of a truce, on the ground
        m.blob([(62, 78), (72, 72), (84, 76), (80, 82), (68, 83)], "white")
        m.stroke([(56, 84), (90, 70)], "ochre", 1, .1)
        if third:
            m.person(12, 70, 0.75, "grey", mouth="grin")
            m.stroke([(0, 80), (6, 85), (20, 85), (27, 79)], "ochre", 2, .2)
            m.stroke([(20, 66), (26, 86)], "dark", 2, .1)
        return m.done()
    out["01_archer"] = archers()
    out["01_archer_true"] = archers(True)
    # 2 Murr
    m = Mural(seed=12)
    body = [(46, 26), (42, 8), (52, 20), (62, 17), (74, 20), (85, 6), (82, 26), (92, 36), (97, 58), (90, 66), (84, 52),
            (84, 72), (80, 84), (68, 84), (64, 72), (60, 84), (47, 84), (44, 72), (43, 52), (36, 66), (30, 57), (36, 36)]
    m.blob(body, "dark")
    m.stroke(body + body[:1], "red", 2, 1.4)
    for _ in range(46):
        x, y = m.rng.integers(42, 86), m.rng.integers(38, 78)
        m.stroke([(x, y), (x + m.rng.integers(-2, 3), y + 5)], "red", 1, 0)
    for x in (54, 70):
        m.dot(x, 31, "white", 2)
    m.stroke([(55, 45), (60, 41), (67, 41), (72, 45)], "white", 2, .2)
    out["02_demon"] = m.done(.08)
    # 3 every mountain, in one night
    m = Mural(seed=13)
    for bx, by in ((20, 40), (110, 42)):
        m.stroke([(bx - 15, by + 16), (bx - 4, by), (bx + 4, by), (bx + 15, by + 16)], "ochre", 2)
        for x1 in (-4, 0, 4):
            m.stroke([(bx, by - 2), (bx + x1, by - 13)], "red", 1)
    m.stroke([(14, 80), (34, 66), (46, 40), (52, 34), (70, 34), (78, 44), (88, 66), (108, 80)], "ochre", 3)
    for x0, x1 in ((54, 48), (61, 61), (68, 76)):
        m.stroke([(x0, 32), (x1, 12)], "red", 2)
    m.stroke([(62, 34), (68, 46), (63, 54), (72, 64), (70, 78)], "red", 3)
    for x, y, s in ((86, 18, .5), (103, 10, .55), (36, 14, .5)):
        m.cloud(x, y, s)
    out["03_volcano"] = m.done()
    # 4 one of a hundred towns: the fire comes out of the chimneys
    m = Mural(seed=14)
    for x, y in ((18, 74), (38, 60), (56, 77)):
        m.stroke([(x + 3, y - 14), (x + 3, y - 21), (x + 8, y - 21), (x + 8, y - 10)], "black", 1, .1)
        m.flame(x + 5, y - 26, 1.1)
        m.stroke([(x - 9, y - 9), (x, y - 18), (x + 9, y - 9), (x + 8, y + 5), (x - 8, y + 5), (x - 9, y - 9)])
        m.dot(x, y - 3, "red", 2)
    m.stroke([(96, 82), (96, 32), (110, 32), (110, 82), (96, 82)])
    m.stroke([(92, 33), (103, 14), (114, 33)])
    m.d.ellipse([99, 40, 107, 49], fill=m.ink("ochre"))
    m.dot(103, 51, "ochre", 1)
    for r in (9, 14):
        for side in (-1, 1):
            m.stroke([(103 + side * (r + np.cos(t) * 2), 45 + np.sin(t) * r * .6) for t in np.linspace(-1, 1, 5)], "ochre", 1, .1)
    out["04_village"] = m.done()
    # 5 two dead, tumbled over each other
    for name, c1, c2 in (("05_two", "black", "black"),):
        m = Mural(seed=15)
        m.ring(58, 44, 9, c1)
        m.stroke([(51, 51), (32, 66)], c1)
        m.stroke([(40, 60), (30, 52)], c1)
        m.stroke([(40, 60), (48, 72)], c1)
        m.stroke([(32, 66), (14, 68)], c1)
        m.stroke([(32, 66), (30, 80)], c1)
        m.ring(80, 50, 9, c2)
        m.stroke([(78, 41), (72, 22)], c2)
        m.stroke([(76, 32), (60, 28)], c2)
        m.stroke([(76, 32), (92, 26)], c2)
        m.stroke([(72, 22), (60, 10)], c2)
        m.stroke([(72, 22), (84, 6)], c2)
        for x, y in ((55, 43), (62, 45), (77, 49), (84, 51)):
            m.stroke([(x - 1, y - 2), (x + 2, y + 1)], "black", 1, 0)
            m.stroke([(x + 2, y - 2), (x - 1, y + 1)], "black", 1, 0)
        out[name] = m.done()
    # 6 the sky people drop their cities, and Azuur gives the order
    m = Mural(seed=16)
    for x, h in ((44, 9), (52, 15), (61, 11), (70, 17), (79, 8)):
        m.stroke([(x, 22), (x, 22 - h), (x + 5, 22 - h), (x + 5, 22)], "blue", 2, .1)
        m.stroke([(x - 1, 22 - h), (x + 2, 17 - h), (x + 6, 22 - h)], "white", 1, .1)
    m.cloud(64, 26, 1.4)
    for bx, by in ((18, 44), (108, 38)):
        m.stroke([(bx, by), (bx + 7, by - 11), (bx + 12, by - 8), (bx + 5, by + 3), (bx, by)], "blue", 2, .1)
        m.cloud(bx + 2, by + 6, .5)
        for k in (0, 6, 12):
            m.stroke([(bx + k, by - 22), (bx + k - 1, by - 14)], "white", 1, .1)
    for x in (44, 84):
        m.stroke([(x + 4, 36), (x - 1, 46), (x + 3, 47), (x - 4, 60)], "yellow", 2, .2)
    m.d.ellipse([55, 42, 73, 58], fill=m.ink("blue"))
    m.blob([(56, 49), (45, 52), (56, 55)], "yellow")
    m.dot(60, 47, "black", 1)
    m.stroke([(64, 57), (64, 72)], "blue", 4, .2)
    m.stroke([(64, 61), (52, 70)], "blue", 3, .2)
    m.stroke([(64, 61), (78, 48)], "blue", 3, .2)
    m.stroke([(64, 72), (57, 84), (52, 84)], "blue", 3, .2)
    m.stroke([(64, 72), (73, 83), (69, 85)], "blue", 3, .2)
    out["06_storm"] = m.done(.06)
    # 7 three friends
    m = Mural(seed=17)
    m.person(26, 54, 1.25, arms=((-13, -14), (13, -14)), mouth="smile")
    m.person(64, 54, 1.25, arms=((-5, 7), (5, 7)), mouth="sad")
    m.person(102, 54, 1.25, arms=((-12, -3), (11, -10)), mouth="grin")
    out["07_friends"] = m.done()
    # 8 the crystal has two ends: it gives to one, and takes from the other
    m = Mural(seed=18)
    for y0 in (36, 46, 56):
        m.stroke([(112, 88 - y0), (92, 46 + (46 - y0) * .5), (64, 46), (38, y0), (18, y0 + 2)], "green", 1, .4)
    a = [(-90 + i * 36) * np.pi / 180 for i in range(11)]
    star = [(64 + np.cos(t) * (25 if i % 2 == 0 else 11), 46 + np.sin(t) * (25 if i % 2 == 0 else 11)) for i, t in enumerate(a)]
    m.blob([(x * .6 + 64 * .4, y * .6 + 46 * .4) for x, y in star], "green")
    m.stroke(star, "green", 2, .3)
    m.person(30, 46, 1.0, "green", arms=((-8, -6), (9, -7)), mouth="smile")
    m.stroke([(10, 80), (10, 50)], "ochre", 2, .2)
    m.d.ellipse([1, 28, 20, 52], fill=m.ink("green"))
    m.person(96, 46, 1.0, "ochre", arms=((-8, 5), (8, 5)), mouth="sad", flip=True)
    for x in (92, 100):
        m.stroke([(x, 58), (x, 63)], "white", 2, 0)
    m.stroke([(117, 10), (117, 44)], "dark", 2, .2)
    for y0, dx in ((24, -7), (30, 7), (36, -6), (40, 6)):
        m.stroke([(117, y0), (117 + dx, y0 + 9)], "dark", 1, .2)
    out["08_crystal"] = m.done(.06)
    # on a stone in the dead lands: what they looked like
    m = Mural(seed=28)
    for x, y in ((16, 40), (42, 34), (70, 36), (98, 33), (118, 42)):
        m.stroke([(x, y), (x, y + 18)], "ochre", 3, .2)
        m.d.ellipse([x - 12, y - 24, x + 12, y + 3], fill=m.ink("green"))
        for dx, dy in ((-5, -12), (4, -16), (2, -5)):
            m.dot(x + dx, y + dy, "red", 1)
    m.stroke([(2, 80), (40, 77), (84, 80), (126, 77)], "green", 2, .4)
    for x, big in ((28, 1.0), (62, .7), (92, 1.0)):
        m.person(x, 64, big, "dark", arms=((-9, 3), (9, -9)), mouth="smile")
        m.stroke([(x - 13, 72), (x - 12, 77), (x - 6, 77), (x - 5, 72)], "ochre", 2, .1)
    out["13_orchard"] = m.done(.12)
    # 9 the song
    m = Mural(seed=19)
    m.stroke([(20, 78), (25, 80), (27, 74), (22, 16), (27, 8), (30, 16), (17, 42), (17, 56), (28, 58), (31, 48), (23, 44), (20, 50)], "black", 2, .3)
    for x, y in ((46, 58), (62, 54)):
        m.d.ellipse([x - 5, y - 3, x + 3, y + 3], fill=m.ink("black"))
        m.stroke([(x + 2, y), (x + 2, y - 26)], "black", 2, .2)
    m.stroke([(48, 32), (64, 28)], "black", 4, .1)
    m.d.ellipse([73, 45, 81, 51], fill=m.ink("red"))
    m.stroke([(80, 48), (80, 26), (86, 32)], "red", 2, .2)
    m.d.ellipse([88, 50, 112, 74], fill=m.ink("ochre"))
    m.ring(100, 62, 12)
    m.ring(100, 62, 4, w=1)
    m.stroke([(105, 52), (121, 20)], "black", 4, .2)
    m.stroke([(117, 16), (126, 22)], "black", 2, .1)
    m.stroke([(96, 68), (119, 22)], "white", 1, 0)
    out["09_song"] = m.done(.08)
    # 10 the split world
    m = Mural(seed=20)
    for side in (-1, 1):
        cx = 64 + side * 11
        t = np.linspace(-np.pi / 2, np.pi / 2, 14)
        half = [(cx + side * np.cos(k) * 32, 45 + np.sin(k) * 35) for k in t]
        m.blob(half, "blue")
        m.blob([(cx + side * dx, 45 + dy) for dx, dy in ((4, -24), (16, -20), (20, -8), (10, 0), (6, -8))], "green")
        m.blob([(cx + side * dx, 45 + dy) for dx, dy in ((10, 8), (22, 6), (20, 18), (12, 24))], "green")
        m.stroke(half + half[:1], "white", 1, .4)
    m.d.ellipse([54, 35, 74, 55], fill=m.ink("red"))
    m.d.ellipse([58, 38, 65, 45], fill=m.ink("yellow"))
    # it looks back
    m.stroke([(67, 40), (67, 50)], "black", 2, 0)
    out["10_world"] = m.done(.08)
    # 11 Draco and the Little Bear
    m = Mural(seed=21)
    m.d.rectangle([4, 4, 123, 83], fill=m.ink("black"))
    draco = [(118, 12), (108, 26), (102, 44), (88, 58), (74, 64), (60, 58), (52, 44), (44, 28), (30, 22), (22, 34), (27, 56), (18, 68), (30, 70), (27, 56)]
    m.stroke(draco, "red", 1, .2)
    bear = [(70, 14), (76, 24), (80, 34), (90, 32), (94, 40), (84, 43), (80, 34)]
    m.stroke(bear, "grey", 1, .1)
    for x, y in draco:
        m.dot(x - 1, y - 1, "white", 2)
    for x, y in bear:
        m.dot(x - 1, y - 1, "yellow", 1)
    # the star that stands still: it was in the Dragon, and is on its way to the Bear
    for (x, y), col in (((44, 28), "red"), ((70, 14), "yellow")):
        m.ring(x, y, 5, col, 1)
        m.dot(x - 1, y - 1, "white", 2)
    for t in np.linspace(.2, .8, 5):
        m.dot(44 + 26 * t, 28 - 14 * t - 5 * np.sin(t * np.pi), "yellow", 0)
    for _ in range(50):
        m.dot(m.rng.integers(7, 121), m.rng.integers(7, 80), "grey", 0)
    out["11_stars"] = m.done(.05)
    # what the player can paint on the empty wall
    m = Mural(seed=22)
    m.person(48, 46, 1.0, mouth="smile", arms=((-9, -3), (9, 0)))
    m.person(78, 46, 1.0, "grey", mouth="grin", arms=((-9, 0), (8, 4)))
    m.stroke([(28, 58), (38, 72), (88, 72), (100, 57)], "ochre", 3)
    m.stroke([(28, 58), (100, 57)], "ochre", 2)
    m.stroke([(86, 48), (98, 80)], "dark", 3, .2)
    out["12_boat"] = m.done(.03)
    m = Mural(seed=23)
    m.im.alpha_composite(out["02_demon"].resize((90, 62), 0), (30, 16))
    m.d.ellipse([50, 62, 78, 86], fill=m.ink("red"))
    m.d.ellipse([55, 66, 64, 74], fill=m.ink("yellow"))
    out["12_nest"] = m.done(.03)
    m = Mural(seed=24)
    for i, (x, c) in enumerate(((18, "blue"), (42, "red"), (66, "black"), (88, "grey"), (110, "ochre"))):
        m.person(x, 54, 1.05, c, mouth=("smile", "smile", "smile", "grin", "smile")[i], arms=((-11, 0), (11, 0)))
    out["12_all"] = m.done(.03)
    return out


if __name__ == "__main__":
    import sys
    ms = murals()
    sheet = Image.new("RGBA", (4 * 134, 4 * 94), (86, 77, 105, 255))
    for i, k in enumerate(ms):
        sheet.alpha_composite(ms[k], ((i % 4) * 134 + 3, (i // 4) * 94 + 3))
    sheet.resize((sheet.width * 3, sheet.height * 3), 0).save(sys.argv[1])
