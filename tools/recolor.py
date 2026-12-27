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


def leaves(a, colors):
    rgb, v, r, g, b = parts(a)
    out = rgb.copy()
    leaf = (g > r * 1.04) | ((b > r) & (v > .15))
    out[leaf] = ramp(v * 1.35, colors)[leaf]
    return out


def elder_ent(a):
    """Older and paler than the young ones, and green all year"""
    return leaves(a, ["0c2424", "1f4f42", "4a8250", "93b866", "e2eeb0"])


def elder_autumn(a):
    """The same one, once he is asleep"""
    return leaves(a, ["2a1420", "6e2a1e", "b8541f", "e89a35", "ffd36a"])


def old_orchard(a):
    """The oldest fruit tree: pale bark, and eyes the colour of the spring"""
    rgb, v, r, g, b = parts(a)
    out = ramp(v * 1.25, ["1c1614", "4a3a34", "8a7262", "c4ab90", "efe0c4"])
    eyes = (b > r * 1.1) & (v > .45)
    out[eyes] = hexc("7fe0e8")
    return out


def cantor(a):
    """The mage from the crypt in the robe of a choir"""
    rgb, v, r, g, b = parts(a)
    out = rgb.copy()
    robe = (b > g * 1.12) & (r > g * 1.02)
    out[robe] = ramp(v * 1.7, ["2a1512", "7a2420", "b8402f", "e8b45a", "fff0c8"])[robe]
    glow = (g > r * 1.25) & (g > b * 1.25)
    out[glow] = ramp(v, ["6e4a10", "e8c14d", "fff6d0"])[glow]
    return out


def drowned(a):
    rgb, v, r, g, b = parts(a)
    out = ramp(v * 1.05, ["0c1c26", "1f4a55", "3f8a86", "8cc9b4", "e0f8e4"])
    warm = (r > g * 1.3) & (v > .2)
    out[warm] = ramp(v, ["10242c", "2c5a50", "6a8a5a", "b0b87a"])[warm]
    return out


NEW = {
    "elder_ent": ("Ent", "natural", elder_ent),
    "elder_autumn": ("Ent", "natural", elder_autumn),
    "old_orchard": ("DeadEnt", "natural", old_orchard),
    "cantor": ("skellymage_evo1", "humanoid", cantor),
    "drowned": ("skellywarrior_evo1", "humanoid", drowned),
    "cinderwraith": ("Shadowwraith", "humanoid", cinder_wraith),
    "hearth_golem": ("golem", "golem", hearth_golem),
}


def make(new):
    old, folder, how = NEW[new]
    base = "enemy_resources/enemy_texturefiles/%s/" % folder
    for kind, frames in (("painted", "battle"), ("map", "map")):
        if new == "elder_autumn" and kind == "painted":
            continue  # he only sleeps on the map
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
