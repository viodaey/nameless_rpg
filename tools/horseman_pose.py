"""Turns the horseman's head towards the party in the pose before a heavy blow. He used to look back.
Run once on the original picture:  python tools/horseman_pose.py [out.png]
"""
import sys

from PIL import Image, ImageDraw

P = "enemy_resources/enemy_texturefiles/equinox/painted/horseman_evo1.png"
img = Image.open(P).convert("RGBA")
X0, Y0, X1, Y1 = 600, 10, 700, 100

# the head: hair, face and beard, without the hand, the scarf and the shoulder
S = 4
big = Image.new("L", ((X1 - X0) * S, (Y1 - Y0) * S), 0)
outline = [(606, 40), (612, 14), (690, 10), (690, 40), (683, 45), (683, 56), (683, 64), (680, 71), (674, 76), (667, 81), (660, 82),
           (652, 80), (646, 84), (640, 92), (628, 90), (618, 80), (619, 72), (614, 67), (606, 62)]
ImageDraw.Draw(big).polygon([((x - X0) * S, (y - Y0) * S) for x, y in outline], fill=255)
mask = big.resize((X1 - X0, Y1 - Y0), Image.LANCZOS)
head = img.crop((X0, Y0, X1, Y1))
clear = Image.new("RGBA", head.size, (0, 0, 0, 0))
cut = Image.composite(head, clear, mask)
rest = Image.composite(clear, head, mask)

# what was behind the head: the shaft of the spear, and his neck
under = Image.new("RGBA", (head.width * S, head.height * S), (0, 0, 0, 0))
d = ImageDraw.Draw(under)


def q(x, y):
    return ((x - X0) * S, (y - Y0) * S)


d.polygon([q(640, 74), q(668, 74), q(672, 88), q(656, 98), q(638, 98)], fill=(214, 140, 92, 255))
d.polygon([q(640, 74), q(646, 74), q(648, 98), q(636, 98)], fill=(150, 88, 58, 255))
d.line([q(612, 71.5), q(684, 49)], fill=(38, 20, 16, 255), width=int(10.5 * S))
d.line([q(612, 71.5), q(684, 49)], fill=(128, 78, 46, 255), width=int(7.5 * S))
d.line([q(612, 70), q(684, 47.5)], fill=(166, 106, 64, 255), width=int(3 * S))
under = under.resize(head.size, Image.LANCZOS)

out = Image.new("RGBA", head.size, (0, 0, 0, 0))
out.alpha_composite(under)
out.alpha_composite(rest)
turned = cut.transpose(Image.FLIP_LEFT_RIGHT)
# mirrored around the middle of the head
shift = int(2 * 650 - (X0 + X1))
layer = Image.new("RGBA", head.size, (0, 0, 0, 0))
layer.paste(turned, (shift + 9, -4))
# crumbs that were left around the old outline
px = out.load()
for y in range(out.height):
    for x in range(out.width):
        r, g, b, a = px[x, y]
        blue = b > r
        if y + Y0 < 80 and x + X0 > 620 and not blue and under.getpixel((x, y))[3] < 40 and x + X0 < 692 and y + Y0 > 47:
            px[x, y] = (r, g, b, 0)
out.alpha_composite(layer)
img.paste(out, (X0, Y0))
img.save(sys.argv[1] if len(sys.argv) > 1 else P)
