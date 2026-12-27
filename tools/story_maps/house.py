"""Draws the furniture of the house by the road (Scenes/H1). Run from the project folder:
    python tools/story_maps/house.py
"""
import random
from PIL import Image, ImageDraw

OUT = "textures/story/"
LINE = (28, 22, 30, 255)
WOOD = [(92, 58, 40, 255), (122, 78, 50, 255), (156, 104, 66, 255), (186, 134, 88, 255)]
STONE = [(62, 58, 70, 255), (88, 84, 98, 255), (116, 112, 126, 255), (146, 142, 154, 255)]
random.seed(4)


def new(w, h):
    i = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    return i, ImageDraw.Draw(i)


def hearth():
    i, d = new(56, 60)
    d.rectangle((8, 0, 47, 24), STONE[1], LINE)
    d.rectangle((0, 22, 55, 59), STONE[1], LINE)
    for y in range(3, 58, 6):
        left, right = (9, 46) if y < 22 else (1, 54)
        x = left + (y // 6 % 2) * 4
        while x < right - 3:
            w = random.randint(6, 10)
            d.rectangle((x, y, min(x + w - 2, right), y + 4), random.choice(STONE[1:]))
            x += w
    d.rectangle((2, 22, 53, 26), WOOD[1], LINE)
    d.line((3, 23, 52, 23), WOOD[3])
    d.rectangle((13, 32, 42, 59), (16, 13, 18, 255), LINE)
    d.polygon([(13, 32), (18, 32), (13, 37)], STONE[2])
    d.polygon([(42, 32), (37, 32), (42, 37)], STONE[2])
    # cold ash, and nothing else
    d.ellipse((18, 53, 37, 59), (86, 82, 86, 255))
    d.ellipse((21, 53, 33, 56), (120, 116, 118, 255))
    # a cup and a small carved wolf on the shelf
    d.rectangle((10, 17, 14, 21), (90, 130, 150, 255), LINE)
    d.rectangle((38, 18, 44, 21), WOOD[2], LINE)
    d.point((44, 16), LINE)
    i.save(OUT + "house_hearth.png")


def logs():
    i, d = new(64, 40)
    for row in range(4):
        for n in range(7 - row):
            x, y = 2 + row * 4 + n * 8 + random.randint(0, 1), 30 - row * 8
            d.ellipse((x, y, x + 8, y + 8), WOOD[1], LINE)
            d.ellipse((x + 2, y + 2, x + 6, y + 6), WOOD[3])
            d.point((x + 4, y + 4), WOOD[1])
    i.save(OUT + "house_logs.png")


def bed():
    i, d = new(36, 58)
    d.rectangle((1, 0, 34, 13), WOOD[1], LINE)
    d.line((3, 2, 32, 2), WOOD[3])
    d.rectangle((2, 12, 33, 54), (226, 218, 200, 255), LINE)
    d.rounded_rectangle((8, 14, 27, 23), 3, (246, 242, 230, 255), (170, 160, 150, 255))
    d.rectangle((3, 27, 32, 53), (70, 92, 122, 255))
    for y in range(27, 54, 9):
        for x in range(3, 32, 10):
            c = random.choice([(148, 74, 66, 255), (196, 152, 84, 255), (70, 92, 122, 255), (92, 120, 96, 255)])
            d.rectangle((x, y, min(x + 8, 32), min(y + 7, 53)), c)
    d.line((3, 27, 32, 27), (240, 232, 214, 255))
    d.rectangle((1, 52, 34, 57), WOOD[1], LINE)
    i.save(OUT + "house_bed.png")


def shelf():
    i, d = new(60, 52)
    d.rectangle((0, 0, 59, 51), WOOD[0], LINE)
    d.line((1, 1, 58, 1), WOOD[3])
    for y in (4, 20, 36):
        d.rectangle((3, y, 56, y + 12), (42, 28, 26, 255))
        x = 4
        while x < 53:
            kind = random.random()
            if kind < 0.8:
                w, h = random.randint(3, 5), random.randint(8, 11)
                c = random.choice([(146, 62, 58, 255), (72, 98, 134, 255), (92, 122, 84, 255), (190, 150, 80, 255), (118, 88, 128, 255)])
                d.rectangle((x, y + 12 - h, x + w - 1, y + 12), c, LINE)
                x += w
            else:
                d.ellipse((x + 1, y + 6, x + 7, y + 12), (200, 216, 210, 255), LINE)
                x += 9
        d.line((2, y + 13, 57, y + 13), WOOD[2])
    i.save(OUT + "house_shelf.png")


def table():
    i, d = new(52, 34)
    d.rectangle((3, 18, 7, 33), WOOD[0], LINE)
    d.rectangle((44, 18, 48, 33), WOOD[0], LINE)
    d.rounded_rectangle((0, 4, 51, 22), 3, WOOD[2], LINE)
    d.line((3, 6, 48, 6), WOOD[3])
    d.line((2, 19, 49, 19), WOOD[1])
    # the book lies open
    d.polygon([(14, 8), (25, 10), (25, 18), (14, 16)], (240, 230, 204, 255), LINE)
    d.polygon([(36, 8), (25, 10), (25, 18), (36, 16)], (228, 216, 188, 255), LINE)
    for y in (11, 13):
        d.line((16, y, 23, y + 1), (130, 110, 96, 255))
        d.line((27, y + 1, 34, y), (130, 110, 96, 255))
    d.line((40, 7, 44, 14), (240, 240, 244, 255))
    i.save(OUT + "house_table.png")


def rug():
    i, d = new(110, 58)
    d.ellipse((0, 0, 109, 57), (112, 50, 52, 255), (70, 32, 38, 255))
    d.ellipse((6, 4, 103, 53), (188, 146, 84, 255))
    d.ellipse((10, 6, 99, 51), (132, 60, 58, 255))
    d.ellipse((30, 16, 79, 41), (74, 92, 116, 255), (188, 146, 84, 255))
    i.save(OUT + "house_rug.png")


hearth()
logs()
bed()
shelf()
table()
rug()
