"""Three birdmen and the Teen Orc looked back over their shoulder in the pose before a heavy blow. This gives the birdmen
the head of their normal pose, and the orc his normal eye. Run once on the original pictures:
    python tools/look_ahead.py [folder to write to instead]
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ROOT = "enemy_resources/enemy_texturefiles/"
S = 4


def shape(size, points, soft=0.0):
    m = Image.new("L", (size[0] * S, size[1] * S), 0)
    ImageDraw.Draw(m).polygon([(x * S, y * S) for x, y in points], fill=255)
    m = m.resize(size, Image.LANCZOS)
    return m.filter(ImageFilter.GaussianBlur(soft)) if soft else m


def times(a, b):
    return Image.fromarray((np.asarray(a, float) * np.asarray(b, float) / 255).astype(np.uint8))


def cut(img, mask):
    out = img.copy()
    out.putalpha(times(img.getchannel("A"), mask))
    return out


def bird(file, width, head, scale, move, old, front, behind, color):
    """head: around the head in the normal pose. move: where its top left corner goes.
    old: what has to go in the other pose. front: what is in front of the head there.
    behind: a piece of scarf or feathers that fills the gap in his neck"""
    img = Image.open(ROOT + file).convert("RGBA")
    calm = img.crop((0, 0, width, img.height))
    pose = img.crop((width, 0, 2 * width, img.height))
    new = cut(calm, shape(calm.size, head))
    x0, y0, x1, y1 = new.getbbox()
    new = new.crop((x0, y0, x1, y1))
    new = new.resize((round(new.width * scale), round(new.height * scale)), Image.LANCZOS)
    before = shape(pose.size, front)
    gone = times(shape(pose.size, old), before.point(lambda v: 255 - v))
    pose = cut(pose, gone.point(lambda v: 255 - v))
    layer = Image.new("RGBA", pose.size)
    layer.paste(new, move)
    neck = Image.new("RGBA", pose.size, color + (255,))
    pose.alpha_composite(cut(neck, times(shape(pose.size, behind, 0.6), before.point(lambda v: 255 - v))))
    pose.alpha_composite(cut(layer, before.point(lambda v: 255 - v)))
    img.paste(pose, (width, 0))
    save(img, file)


def save(img, file):
    to = os.path.join(sys.argv[1], os.path.basename(file)) if len(sys.argv) > 1 else ROOT + file
    img.save(to)


bird("ornis/painted/birdman_evo1.png", 518,
     [(180, 60), (340, 60), (336, 178), (322, 184), (313, 190), (290, 198), (262, 203), (240, 207), (212, 203), (185, 190)], 0.9, (216, 92),
     [(204, 142), (208, 134), (224, 115), (238, 108), (246, 92), (330, 90), (345, 170), (325, 200), (316, 222), (303, 224), (250, 204), (240, 190), (215, 170)],
     [(190, 100), (205, 145), (213, 160), (216, 172), (221, 178), (221, 181), (232, 182), (240, 187), (247, 196), (249, 200), (270, 209), (288, 218), (306, 222), (306, 240), (190, 240)],
     [(262, 195), (322, 196), (314, 212), (306, 224), (284, 216)], (52, 56, 84))
bird("ornis/painted/birdman_Evo2.png", 594,
     [(205, 60), (320, 60), (318, 126), (311, 131), (305, 135), (300, 144), (255, 165), (238, 160), (240, 147), (228, 145), (222, 153), (205, 145)], 0.9, (246, 60),
     [(236, 100), (262, 85), (290, 58), (326, 72), (345, 110), (334, 128), (326, 134), (318, 128), (283, 131), (262, 124), (247, 121)],
     [(200, 85), (241, 109), (250, 116), (250, 121), (262, 123), (270, 125), (283, 130), (300, 128), (318, 126), (330, 134), (345, 170), (200, 170)],
     [(300, 100), (318, 106), (322, 128), (300, 130)], (27, 44, 110))
bird("ornis/painted/birdman_evo3.png", 580,
     [(205, 40), (315, 40), (306, 97), (292, 101), (280, 110), (262, 133), (240, 145), (228, 126), (215, 131), (205, 120)], 0.9, (243, 47),
     [(250, 112), (249, 100), (256, 86), (262, 70), (285, 52), (320, 60), (333, 95), (331, 114), (320, 113), (300, 106), (268, 106)],
     [(200, 118), (240, 116), (262, 115), (270, 108), (285, 105), (302, 107), (315, 116), (320, 113), (332, 116), (360, 150), (200, 150)],
     [(285, 95), (312, 90), (321, 100), (330, 117), (300, 112)], (34, 40, 74))

orc = Image.open(ROOT + "humanoid/orcs/painted/orc_evo2.png").convert("RGBA")
eye = orc.crop((197, 80, 219, 99))
mask = shape(eye.size, [(2, 5), (6, 2), (18, 1), (20, 3), (20, 12), (15, 18), (6, 18), (1, 13)], 0.8)
orc.paste(eye, (478 + 146, 67), mask)
save(orc, "humanoid/orcs/painted/orc_evo2.png")
