"""Makes new monsters out of existing ones: same poses, different colours, for the battle and for the map.
  python tools/recolor.py [names]
Each entry: new id, id it is based on, folder of the pictures, how to colour it."""
import os, re, sys
import numpy as np
from PIL import Image

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
hexc = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)


def ramp(light, colors):
    """light 0..1 to a colour, smoothly between the given ones"""
    c = np.array([hexc(k) for k in colors])
    p = np.clip(light, 0, 1) * (len(c) - 1)
    i = np.minimum(p.astype(int), len(c) - 2)
    f = (p - i)[..., None]
    return c[i] * (1 - f) + c[i + 1] * f


SOOT = ["120e12", "2c2528", "4a3f3f", "776862", "a99686"]
EMBER = ["7a1d14", "d9481f", "ff9a35", "ffe08a"]


def parts(a):
    rgb = a[..., :3].astype(float)
    return rgb, rgb.max(2) / 255, rgb[..., 0], rgb[..., 1], rgb[..., 2]


def hearth_golem(a):
    rgb, v, r, g, b = parts(a)
    out = ramp(v * 1.05, SOOT)
    moss = (g > r * (.9 if a.shape[0] > 100 else 1)) & (g > b * 1.3) & (v > .2)
    eyes = (r > 215) & (g > 190) & (b < 190)
    out[moss] = ramp(v * 1.5 - .15, EMBER)[moss]
    out[eyes] = hexc("ffd36a")
    return out


def cinder_wraith(a):
    rgb, v, r, g, b = parts(a)
    cloth = (b > r * 1.02) & (v > .12)
    out = rgb.copy()
    h = np.linspace(0, 1, a.shape[0])[:, None]
    glow = np.clip((h - .42) * 2.1, 0, 1) * np.ones_like(v)
    dark = ramp(v * 1.7, SOOT)
    hot = ramp(v * 2.1 - .1, EMBER)
    out[cloth] = (dark * (1 - glow[..., None]) + hot * glow[..., None])[cloth]
    eyes = (v > .85) & (np.abs(r - b) < 40)
    out[eyes] = hexc("ffb84d")
    return out


NEW = {
    "cinderwraith": ("Shadowwraith", "humanoid", cinder_wraith),
    "hearth_golem": ("golem", "golem", hearth_golem),
}


def make(new):
    old, folder, how = NEW[new]
    base = "enemy_resources/enemy_texturefiles/%s/" % folder
    for kind, frames in (("painted", "battle"), ("map", "map")):
        im = Image.open(os.path.join(ROOT, base, kind, old + ".png")).convert("RGBA")
        a = np.array(im)
        a[..., :3] = np.clip(how(a), 0, 255).astype(np.uint8)
        Image.fromarray(a).save(os.path.join(ROOT, base, kind, new + ".png"), optimize=True)
        t = open(os.path.join(ROOT, "enemy_spriteframes", "%s_%s.tres" % (old, frames)), encoding="utf8").read()
        t = t.replace("%s/%s.png" % (kind, old), "%s/%s.png" % (kind, new))
        t = re.sub(r' uid="uid://\w+"', "", t)
        with open(os.path.join(ROOT, "enemy_spriteframes", "%s_%s.tres" % (new, frames)), "w", encoding="utf8", newline="\n") as f:
            f.write(t)


if __name__ == "__main__":
    for n in sys.argv[1:] or NEW:
        make(n)
