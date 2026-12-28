"""Draws the way up to the last city and the city itself: Scenes/Story/skyway.tscn and lastcity.tscn.
  python tools/sky_maps.py       (needs numpy, pillow and scipy)
The islands come from LAYOUT in Scenes/Story/skyway.gd. Who and what is in the city: Scenes/Story/lastcity.gd."""
import os, re, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "story_maps"))
from build import *

CELL, EDGE = (128, 108), (48, 60)
CLOUDS = ramp("56699c 6b80b3 8698c6 a5b3d8 c3cce6 dfe2f0 f2ecee")
LAND = ramp("3f6b52 4f7d58 648f5c 8a9c66 a9a878")
MARBLE = dict(SKY, floor=ramp("93a0b8 a3b0c5 b3bfd1 c4cedc"), floor_line="66738f")


def clouds(cv, mask, k=1.0):
    v = cv.noise(150, 3) * .62 + cv.noise(40, 3) * .38
    # lighter on the side where the light comes from
    lit = v - nd.shift(v, (7, 7), order=1, mode="nearest")
    cv.shade(mask, CLOUDS, np.clip((v - .3) * 1.1 + lit * 2.2, 0, .6) * k)
    # heaps of cloud, the ones in front over the ones behind
    big = cv.noise(190, 2)
    val = np.full((cv.h, cv.w), -1., np.float32)
    n = cv.w * cv.h // 1500
    at = sorted((cv.rng.random((n, 3)) * (cv.h + 80, cv.w, 1)).tolist())
    for y, x, r in at:
        b = big[min(cv.h - 1, int(y)), min(cv.w - 1, int(x))]
        if b < .42:
            continue
        r = 12 + r * 34 * (b + .3)
        y0, y1, x0, x1 = max(0, int(y - r)), min(cv.h, int(y + r)), max(0, int(x - r * 1.3)), min(cv.w, int(x + r * 1.3))
        if y1 <= y0 or x1 <= x0:
            continue
        yy, xx = cv.yy[y0:y1, x0:x1] - y, cv.xx[y0:y1, x0:x1] - x
        u = (xx / (r * 1.3)) ** 2 + (yy / (r * .8)) ** 2
        val[y0:y1, x0:x1] = np.where((u < 1) & (yy < r * .55), .62 - yy / r * .42 - xx / r * .12, val[y0:y1, x0:x1])
    heap = mask & (val >= 0)
    cv.shade(heap, CLOUDS, np.clip(val + (cv.noise(9) - .5) * .12, 0, .999))
    return v


def island(cv, open_, deep=30):
    """A floating piece of ground: stone below its south edge, a light rim around it"""
    below = np.zeros_like(open_)
    for d in range(1, deep):
        below |= nd.shift(open_, (d, 0), order=0) & (d < deep * (.45 + .55 * cv_teeth(cv, d)))
    below &= ~open_
    cv.cliff(below, MARBLE, (15, 13))
    far = nd.distance_transform_edt(below)
    cv.fill(below & (far <= 1), MARBLE["face"][0])
    rim = open_ & ~nd.binary_erosion(open_, iterations=2)
    cv.fill(rim, MARBLE["rim"])
    cv.fill(open_ & ~nd.binary_erosion(open_, iterations=1), MARBLE["floor_line"])


def cv_teeth(cv, d):
    """How far the stone hangs down, for every column"""
    if not hasattr(cv, "teeth"):
        cv.teeth = np.repeat(cv.noise(22)[:1], cv.h, 0)
    return cv.teeth


def grass(cv, mask):
    cv.ground(mask, GRASS["floor"], GRASS["floor_line"])
    cv.grass_tufts(mask, int(mask.sum() / 700))


def skyway():
    layout = re.search(r"const LAYOUT := \[(.*?)\]", open(os.path.join(ROOT, "Scenes", "Story", "skyway.gd"), encoding="utf8").read(), re.S)[1]
    rows = re.findall(r'"([^"]+)"', layout)
    W, H = EDGE[0] * 2 + CELL[0] * len(rows[0]), EDGE[1] * 2 + CELL[1] * len(rows)
    cv = Canvas(W, H, 21)
    clouds(cv, np.ones((H, W), bool))
    cells = {}
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c.isalpha():
                cells.setdefault(c, []).append((x, y))
    parts = []
    for c in cells.values():
        x0, y0 = min(a for a, _ in c), min(b for _, b in c)
        x1, y1 = max(a for a, _ in c) + 1, max(b for _, b in c) + 1
        parts.append(cv.rect(EDGE[0] + x0 * CELL[0] + 5, EDGE[1] + y0 * CELL[1] + 5, EDGE[0] + x1 * CELL[0] - 5, EDGE[1] + y1 * CELL[1] - 5))
    f = np.minimum.reduce(parts)
    open_ = nd.binary_fill_holes(cv.rough(f, 7, 26))
    cv.slabs(open_, MARBLE, 44, 28, .5)
    grass(cv, open_ & (cv.noise(60, 2) > .56))
    island(cv, open_)
    s = Scene("skyway", "Scenes/Story/skyway.gd", W, H, music='"shore"')
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/LastCity_painted.png")
    s.background(cv)
    # the rim of the map; the script closes the holes between the islands
    edge = np.ones((H, W), bool)
    edge[EDGE[1]:H - EDGE[1], EDGE[0]:W - EDGE[0]] = False
    gx, gy = cells["G"][1]
    x0 = EDGE[0] + gx * CELL[0]
    edge[:EDGE[1] + 8, x0 + 20:x0 + 76] = False
    s.solid(edge, 4)
    s.area("North", x0 + 24, EDGE[1] - 10, x0 + 72, EDGE[1] + 4)
    sx, sy = min(cells["S"])
    s.player(EDGE[0] + (sx + .5) * CELL[0] + 20, EDGE[1] + (sy + .5) * CELL[1] + 6)
    s.write()


def ferry_cloud():
    w, h = 126, 106
    cv = Canvas(w, h, 9)
    f = np.full((h, w), 1e9, np.float32)
    for x, y, rx, ry in ((63, 54, 52, 40), (30, 40, 26, 24), (92, 36, 28, 24), (28, 70, 24, 24), (96, 72, 26, 24), (60, 26, 30, 20), (62, 82, 34, 20)):
        f = np.minimum(f, cv.ellipse(x, y, rx, ry))
    m = f < 0
    v = .82 - np.clip((cv.yy - 40) / 90, 0, 1) * .45 + (cv.noise(18, 2) - .5) * .5
    cv.shade(m, ramp("a9b7dc c6d0ea e2e7f5 f6f6fb ffffff"), np.clip(v, 0, .999))
    edge = m & ~nd.binary_erosion(m, iterations=1)
    cv.fill(edge, "7487b8")
    a = cv.img.copy()
    a[~m, 3] = 0
    Image.fromarray(a).save(os.path.join(TEX, "sky_cloud.png"), optimize=True)


def chain():
    """The end of the anchor chain, as it hangs down on the shore"""
    a = Image.new("RGBA", (11, 200))
    for y in range(0, 200, 10):
        for (x0, x1), dy in (((2, 8), 0), ((4, 6), 6)):
            for yy in range(8):
                for x in range(x0, x1 + 1):
                    rim = x in (x0, x1) or yy in (0, 7)
                    if 0 <= y + dy + yy < 200 and rim:
                        a.putpixel((x, y + dy + yy), (104, 112, 130, 255) if x < 5 else (66, 72, 92, 255))
    for x in range(11):
        for yy in range(3):
            a.putpixel((x, 197 + yy), (52, 58, 76, 255))
    a.save(os.path.join(TEX, "sky_chain.png"))


W, H = 1280, 1140


def city(clear):
    cv = Canvas(W, H, 33)
    f = np.minimum.reduce([cv.ellipse(640, 600, 240, 150), cv.rect(430, 330, 860, 540), cv.ellipse(640, 280, 200, 110), cv.rect(590, 600, 690, 1010),
                           cv.ellipse(640, 990, 180, 76), cv.rect(400, 580, 1000, 650), cv.rect(280, 580, 500, 650), cv.ellipse(1050, 600, 180, 140)])
    garden = cv.rough(cv.ellipse(210, 620, 170, 180), 10, 34)
    marble = cv.rough(f, 5, 30)
    open_ = nd.binary_fill_holes(marble | garden)
    marble |= open_ & ~garden
    v = clouds(cv, ~open_)
    if clear:
        # the clouds have opened: far below lies the land
        d = nd.distance_transform_edt(~open_)
        hole = ~open_ & (v + cv.noise(70, 2) * .5 - np.clip(d / 260, 0, 1) * .16 < .80)
        hole = nd.median_filter(hole, 9)
        n = cv.noise(60, 3)
        cv.shade(hole, LAND, np.clip((n - .25) * 1.7, 0, .999))
        sea = hole & (cv.noise(170, 2) > .56)
        cv.shade(sea, ramp("2f6f8c 3a7d98 4a8fa6"), np.clip(cv.noise(40), 0, .999))
        cv.fill(sea & ~nd.binary_erosion(sea, iterations=2), "cdbf8a")
        # a thin haze between here and there
        cv.img[hole, :3] = (cv.img[hole, :3] * .80 + np.array([168, 186, 220]) * .20).astype(np.uint8)
        cv.fill(~open_ & ~hole & nd.binary_dilation(hole, iterations=3), "f2ecee")
    grass(cv, garden & ~marble)
    cv.slabs(marble, MARBLE, 48, 32, .66)
    # an old mosaic around the fountain
    ring = cv.ellipse(640, 610, 104, 66)
    cv.fill(marble & (abs(ring) < 2), "5f7fb0")
    cv.fill(marble & (abs(ring + 8) < 1), "c9a45a")
    island(cv, open_, 44)
    return cv, open_


def main():
    ferry_cloud()
    chain()
    skyway()
    cv, open_ = city(True)
    cv.save(os.path.join(TEX, "lastcity_clear.png"))
    cv, open_ = city(False)
    s = Scene("lastcity", "Scenes/Story/lastcity.gd", W, H, music='"shore"')
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/LastCity_painted.png")
    s.background(cv)
    s.node("Clear", "Sprite2D", z_index=-10, texture_filter=1, texture=s.tex("story/lastcity_clear.png"), centered="false", visible="false")
    walk = open_.copy()
    walk[1040:, 600:680] = True
    s.solid(~walk)
    s.area("South", 604, 1066, 676, 1078)
    s.player(640, 1020)
    s.write()


main()
