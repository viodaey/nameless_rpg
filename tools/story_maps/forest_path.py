"""Draws the worn path through the first forest, over ground where you can really walk.
    godot --path . res://tests/screenshots.tscn -- <folder> reach
    python tools/story_maps/forest_path.py <folder>/reach.json
Prints where the lanterns go; those are in Scenes/Forest/Forest_main.gd.
"""
import heapq
import json
import math
import random
import sys

from PIL import Image

d = json.load(open(sys.argv[1]))
G = d["grid"]
FX, FY = d["feet"]
cells = {(int(x), int(y)) for x, y in d["cells"]}
random.seed(3)


def near(p):
    return min(cells, key=lambda c: (c[0] - p[0]) ** 2 + (c[1] - p[1]) ** 2)


# how much room there is around a cell: paths keep away from the trees
room = {}
for c in cells:
    room[c] = sum((c[0] + i * G, c[1] + j * G) in cells for i in range(-2, 3) for j in range(-2, 3))


def way(a, b, used):
    a, b = near(a), near(b)
    todo, cost, back = [(0, a)], {a: 0}, {}
    while todo:
        _, c = heapq.heappop(todo)
        if c == b:
            break
        for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            n = (c[0] + i * G, c[1] + j * G)
            if n not in cells:
                continue
            step = math.hypot(i, j) * (1 + (25 - room[n]) * 0.12) * (0.4 if n in used else 1)
            if cost[c] + step < cost.get(n, 1e9):
                cost[n] = cost[c] + step
                back[n] = c
                heapq.heappush(todo, (cost[n] + math.dist(n, b) / G * 0.4, n))
    out = [b]
    while out[-1] != a:
        out.append(back[out[-1]])
    return out[::-1]


start, clearing, west = (1138, 543), (850, 150), (18, 588)
one = way(start, clearing, set())
two = way(start, west, set(one))


def smooth(line, n=4):
    return [tuple(sum(q[k] for q in line[max(0, i - n):i + n + 1]) / len(line[max(0, i - n):i + n + 1]) for k in (0, 1)) for i in range(len(line))]


W, H = 1152, 648
dist = {}
for line in (smooth(one), smooth(two)):
    for (x0, y0), (x1, y1) in zip(line, line[1:]):
        for s in range(4):
            cx, cy = x0 + (x1 - x0) * s / 4 + FX, y0 + (y1 - y0) * s / 4 + FY
            for y in range(int(cy) - 12, int(cy) + 13):
                for x in range(int(cx) - 14, int(cx) + 15):
                    if 0 <= x < W and 0 <= y < H:
                        r = math.hypot(x - cx, (y - cy) * 1.15)
                        if r < dist.get((x, y), 99):
                            dist[(x, y)] = r
wob = [[random.uniform(-1, 1) for _ in range(W // 6 + 2)] for _ in range(H // 6 + 2)]
img = Image.new("RGBA", (W, H))
px = img.load()
for (x, y), r in dist.items():
    edge = 8.5 + 2.6 * wob[y // 6][x // 6]
    if r > edge:
        continue
    c = (176, 150, 98) if r < edge - 2 else (146, 134, 80)
    if random.random() < 0.05:
        c = (150, 124, 80)
    elif random.random() < 0.04:
        c = (196, 174, 122)
    if r > edge - 1.2 and random.random() < 0.35:
        continue
    px[x, y] = (*c, 255)
img.save("textures/story/forest_path.png")

# a lantern beside the path now and then, where there is grass on both sides of it
found = []
for line in (one, two):
    for i in range(6, len(line) - 6):
        for n in cells:
            r = min(math.dist(n, c) for c in line[max(0, i - 6):i + 7])
            if 16 <= r <= 20 and math.dist(n, line[i]) < 21 and room[n] >= 20 and all(math.dist(n, f) > 150 for f in found):
                found.append(n)
print(", ".join("Vector2(%d, %d)" % f for f in found))

img = Image.new("RGBA", (16, 34))
q = img.load()
for y in range(6, 34):
    for x, c in ((6, (28, 22, 30)), (7, (122, 78, 50)), (8, (92, 58, 40)), (9, (28, 22, 30))):
        q[x, y] = (*c, 255)
lamp = Image.open("textures/story/lantern.png").convert("RGBA")
img.alpha_composite(lamp, (8 - lamp.width // 2, 0))
img.save("textures/story/lantern_post.png")
