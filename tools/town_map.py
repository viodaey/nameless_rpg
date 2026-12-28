"""Draws the town south of the valley: Scenes/Story/town.tscn, with two grounds (empty, and lived in).
  python tools/town_map.py       (needs numpy, pillow and scipy)
Who lives there and what is built when is in Scenes/Story/town.gd; the places have to be the same in both."""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "story_maps"))
from build import *

W, H = 1280, 960
SQUARE = (640, 480)
MEADOW = (830, 610, 1190, 860)
# where something is or will be built: keep the trees away
BUILT = [(400, 400, 110), (880, 390, 100), (1130, 340, 80), (170, 350, 90), (230, 720, 100), (640, 650, 60), (500, 235, 80), (790, 225, 70), (420, 780, 95)]


def ground(lived):
    cv = Canvas(W, H, 77)
    whole = np.ones((H, W), bool)
    cv.ground(whole, GRASS["floor"], GRASS["floor_line"])
    cv.grass_tufts(whole, 900)
    old = cv.ellipse(*SQUARE, 128, 78)
    for p, wide in [([(640, -10), (640, 420)], 38)]:
        old = np.minimum(old, cv.line(p, wide))
    if lived:
        for p in [[(640, 480), (400, 430)], [(640, 480), (880, 420)], [(880, 420), (1130, 370)], [(400, 430), (180, 380)], [(640, 520), (640, 680)],
                  [(560, 500), (330, 660), (240, 750)], [(330, 660), (420, 780)], [(700, 520), (820, 735)], [(640, 270), (510, 262)], [(640, 260), (790, 250)]]:
            old = np.minimum(old, cv.line(p, 24))
    cv.ground(cv.rough(old, 5 if lived else 12, 20), PATH, "6b6055", flags=True)
    # an old threshing floor
    ring = cv.rough(cv.ellipse(420, 790, 84, 48), 3, 16)
    cv.ground(ring, SAND, "b09468")
    # a pond in the meadow
    pond = cv.rough(cv.ellipse(1090, 790, 62, 36), 5, 18)
    cv.water(pond, GRASS)
    return cv, old, pond


def main():
    cv, _, _ = ground(True)
    cv.save(os.path.join(TEX, "town_lived.png"))
    cv, road, pond = ground(False)
    s = Scene("town", "Scenes/Story/town.gd", W, H, music='"fieldOverworld"')
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/Forest_painted.png")
    s.background(cv)
    s.node("Lived", "Sprite2D", z_index=-10, texture_filter=1, texture=s.tex("story/town_lived.png"), centered="false", visible="false")
    # the forest around it
    edge = np.ones((H, W), bool)
    edge[70:H - 50, 60:W - 60] = False
    edge[:90, 600:680] = False
    s.solid(edge)
    s.node("PondWall", "StaticBody2D")
    s.node("Shape", "CollisionShape2D", "PondWall", position="Vector2(1090, 788)", shape=s.subres("CapsuleShape2D", radius=28.0, height=104.0), rotation=1.5708)
    rng = np.random.default_rng(12)
    spots = []
    for y in range(24, H + 20, 25):
        for x in range(8, W, 27):
            if 60 < x < W - 60 and 78 < y < H - 34:
                continue
            if 592 < x < 688 and y < 110:
                continue
            spots.append((x + int(rng.integers(-7, 8)), y + int(rng.integers(-6, 7)), False))
    tries, inside = 0, []
    while len(inside) < 34 and tries < 6000:
        tries += 1
        x, y = int(rng.integers(70, W - 70)), int(rng.integers(100, H - 60))
        if any(abs(x - a) < r and -r * 1.25 < y - b < r * .6 for a, b, r in BUILT) or road[y, x] < 26 or any(abs(x - a) < 40 and abs(y - b) < 32 for a, b, _ in inside):
            continue
        if MEADOW[0] - 40 < x < MEADOW[2] + 24 and MEADOW[1] - 30 < y < MEADOW[3] + 40:
            continue
        # room for the paths that come later
        if any(np.hypot(x - a, y - b) < 34 for a, b in [(520, 455), (460, 440), (760, 450), (1000, 400), (290, 405), (470, 570), (400, 610), (300, 690), (760, 620), (640, 580), (570, 265), (710, 255)]):
            continue
        inside.append((x, y, True))
    for i, (x, y, solid) in enumerate(spots + inside):
        s.sprite("Tree%d" % i, "story/town_then_%s.png" % ("pine" if rng.random() < .55 else "round"), x, y)
        if solid:
            s.body("TreeBody%d" % i, x, y - 5, 12, 8)
    s.area("North", 600, 0, 680, 12)
    s.player(640, 60)
    s.write()


def road_down():
    """The way there, painted over the valley's grass: from the road by the cart to the south edge."""
    cv = Canvas(120, 346, 5)
    way = cv.rough(cv.line([(48, 0), (52, 90), (82, 160), (74, 340)], 30), 4, 16)
    cv.ground(way, PATH, "6b6055")
    a = cv.img.copy()
    edge = nd.binary_dilation(way, iterations=1) & ~way
    a[edge, :3] = hexc(GRASS["floor_line"])
    a[~(way | edge), 3] = 0
    Image.fromarray(a).save(os.path.join(TEX, "road_down.png"), optimize=True)


def small_ones():
    props = OVER("props")
    props.crop((52, 119, 77, 144)).save(os.path.join(TEX, "home_sign.png"))
    props.crop((16, 157, 32, 176)).save(os.path.join(TEX, "home_fence.png"))
    props.crop((37, 157, 43, 176)).save(os.path.join(TEX, "home_post.png"))


main()
road_down()
small_ones()
