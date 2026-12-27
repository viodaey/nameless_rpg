"""Draws the story maps and writes their scenes.
  python tools/story_maps/build.py [names]
WARNING: this overwrites Scenes/Story/*.tscn and textures/story/*.png. Once a map has been changed by hand in Godot,
don't run it for that map again."""
import re
import sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as nd
sys.path.insert(0, os.path.dirname(__file__))
from paint import *
import props as P

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TEX = os.path.join(ROOT, "textures", "story")
SCN = os.path.join(ROOT, "Scenes", "Story")


def hexs(pal):
    return ["%02x%02x%02x" % tuple(v) for v in pal]


class Scene:
    def __init__(self, name, script, w, h, **exports):
        self.name, self.w, self.h = name, w, h
        self.ext, self.sub, self.nodes = [], [], []
        self.exports = exports
        self.script = self.res("Script", script)

    def res(self, kind, path):
        path = "res://" + path
        for i, (k, p) in enumerate(self.ext):
            if p == path:
                return 'ExtResource("%d")' % (i + 1)
        self.ext.append((kind, path))
        return 'ExtResource("%d")' % len(self.ext)

    def subres(self, kind, **props):
        self.sub.append((kind, props))
        return 'SubResource("s%d")' % len(self.sub)

    def node(self, name, kind, parent=".", **props):
        self.nodes.append((name, kind, parent, props))
        return name

    def tex(self, file):
        return self.res("Texture2D", "textures/" + file)

    def sprite(self, name, file, x, y, parent=".", **props):
        """x, y is where it touches the ground, so that it sorts with the characters."""
        im = Image.open(os.path.join(ROOT, "textures", file))
        # people stand 16 pixels above their feet, so things sort at the same height
        off = "Vector2(%d, %d)" % (-(im.width // 2), 16 - im.height)
        self.node(name, "Sprite2D", parent, texture_filter=1, position="Vector2(%g, %g)" % (x, y - 16), texture=self.tex(file),
                  centered="false", offset=off, **props)

    def marker(self, name, x, y, parent="."):
        self.node(name, "Marker2D", parent, position="Vector2(%g, %g)" % (x, y))

    def area(self, name, x0, y0, x1, y1):
        self.node(name, "Area2D", position="Vector2(%g, %g)" % ((x0 + x1) / 2, (y0 + y1) / 2))
        self.node("Shape", "CollisionShape2D", name, shape=self.subres("RectangleShape2D", size="Vector2(%g, %g)" % (x1 - x0, y1 - y0)))

    def body(self, name, x, y, w, h):
        """Something solid with its middle at x, y."""
        self.node(name, "StaticBody2D", position="Vector2(%g, %g)" % (x, y))
        self.node("Shape", "CollisionShape2D", name, shape=self.subres("RectangleShape2D", size="Vector2(%g, %g)" % (w, h)))

    def solid(self, mask, cell=8):
        """Merges the solid parts of the map into rectangles."""
        h, w = self.h // cell, self.w // cell
        g = mask[:h * cell, :w * cell].reshape(h, cell, w, cell).mean((1, 3)) > 0.45
        self.node("Walls", "StaticBody2D")
        n = 0
        g = g.copy()
        for y in range(h):
            x = 0
            while x < w:
                if not g[y, x]:
                    x += 1
                    continue
                x1 = x
                while x1 < w and g[y, x1]:
                    x1 += 1
                y1 = y + 1
                while y1 < h and g[y1, x:x1].all():
                    y1 += 1
                g[y:y1, x:x1] = False
                n += 1
                self.node("W%d" % n, "CollisionShape2D", "Walls", position="Vector2(%g, %g)" % ((x + x1) * cell / 2, (y + y1) * cell / 2),
                          shape=self.subres("RectangleShape2D", size="Vector2(%g, %g)" % ((x1 - x) * cell, (y1 - y) * cell)))
                x = x1
        return n

    def background(self, cv, water=None, glint="a8d4d8", flow="Vector2(6, 0)"):
        os.makedirs(TEX, exist_ok=True)
        cv.save(os.path.join(TEX, self.name + ".png"))
        self.node("Background", "Sprite2D", z_index=-10, texture_filter=1, texture=self.tex("story/%s.png" % self.name), centered="false")
        if water is not None:
            m = np.zeros((self.h, self.w, 4), np.uint8)
            m[..., :3] = 255
            m[water, 3] = 255
            Image.fromarray(m).save(os.path.join(TEX, self.name + "_water.png"), optimize=True)
            g = hexc(glint) / 255
            mat = self.subres("ShaderMaterial", shader=self.res("Shader", "Scenes/Story/water.gdshader"),
                              **{"shader_parameter/glint": "Color(%.3f, %.3f, %.3f, 1)" % tuple(g), "shader_parameter/flow": flow,
                                 "shader_parameter/size": "Vector2(%d, %d)" % (self.w, self.h)})
            self.node("Water", "Sprite2D", z_index=-9, texture_filter=1, material=mat, texture=self.tex("story/%s_water.png" % self.name), centered="false")

    def player(self, x, y):
        self.node("Player", "CharacterBody2D", y_sort_enabled="true", position="Vector2(%g, %g)" % (x, y), motion_mode=1,
                  script=self.res("Script", "src/ow_player_body.gd"))
        self.node("AnimatedSprite2D", "AnimatedSprite2D", "Player", sprite_frames=self.res("SpriteFrames", "textures/player/hero_map_frames.tres"),
                  animation='&"idle down"')
        self.node("CollisionPolygon2D", "CollisionPolygon2D", "Player", polygon="PackedVector2Array(-3, 7, 3, 7, 6, 10, 6, 13, 3, 16, -3, 16, -6, 13, -6, 10)")
        self.node("Camera2D", "Camera2D", "Player", zoom="Vector2(2, 2)", limit_left=0, limit_top=0, limit_right=self.w, limit_bottom=self.h,
                  position_smoothing_enabled="true", position_smoothing_speed=8.0)

    def light(self, name, x, y, r, color, energy=1.0, parent="."):
        g = hexc(color) / 255
        self.node(name, "PointLight2D", parent, position="Vector2(%g, %g)" % (x, y), color="Color(%.3f, %.3f, %.3f, 1)" % tuple(g),
                  energy=energy, texture=self.tex("story/light.png"), texture_scale=r / 64)

    def foe(self, name, kind, x, y, chance=100):
        """A monster with its own place. Below 100 some of them never wake up, so you can't tell which are real."""
        self.node(name, "CharacterBody2D", motion_mode=1, position="Vector2(%g, %g)" % (x, y - 16), script=self.res("Script", "Global/static_npc.gd"),
                  enemy=self.res("Resource", "enemy_resources/enemy_identityfiles/%s.tres" % kind), activation_chance=chance, detection_range=110.0)
        im = Image.open(os.path.join(ROOT, "enemy_resources", "enemy_texturefiles", "natural", "map", kind + ".png"))
        self.node("AnimatedSprite2D", "AnimatedSprite2D", name, texture_filter=1, position="Vector2(0, %g)" % (16 - im.height / 2),
                  sprite_frames=self.res("SpriteFrames", "enemy_spriteframes/%s_map.tres" % kind), animation='&"idle"', autoplay='"idle"')
        self.node("CollisionShape2D", "CollisionShape2D", name, position="Vector2(0, 11)", shape=self.subres("RectangleShape2D", size="Vector2(20, 10)"))

    def enemies(self, ids):
        t = self.res("Script", "enemy_resources/enemies.gd")
        self.exports["world_enemies"] = "Array[%s]([%s])" % (t, ", ".join(self.res("Resource", "enemy_resources/enemy_identityfiles/%s.tres" % i) for i in ids))

    def write(self, path=None):
        """path: for scenes that don't live in Scenes/Story"""
        os.makedirs(SCN, exist_ok=True)
        o = ["[gd_scene format=3]\n"]
        for i, (k, p) in enumerate(self.ext):
            o.append('[ext_resource type="%s" path="%s" id="%d"]' % (k, p, i + 1))
        o.append("")
        for i, (k, pr) in enumerate(self.sub):
            o.append('[sub_resource type="%s" id="s%d"]' % (k, i + 1))
            o += ["%s = %s" % kv for kv in pr.items()]
            o.append("")
        o.append('[node name="%s" type="Node2D"]\ny_sort_enabled = true\nscript = %s' % (self.name.title().replace("_", ""), self.script))
        o += ["%s = %s" % kv for kv in self.exports.items()]
        o.append("")
        for n, k, par, pr in self.nodes:
            o.append('[node name="%s" type="%s" parent="%s"]' % (n, k, par))
            o += ["%s = %s" % kv for kv in pr.items()]
            o.append("")
        with open(os.path.join(ROOT, path) if path else os.path.join(SCN, self.name + ".tscn"), "w", newline="\n") as f:
            f.write("\n".join(o))


def face_of(rock, height):
    """The wall that you see below the edge of high rock."""
    out = np.zeros_like(rock)
    for i in range(1, height + 1):
        out |= nd.shift(rock, (i, 0), order=0, cval=0)
    return out & ~rock


# -----------------------------------------------------------------------------

MURAL_X = [470 + i * 166 for i in range(11)]
WALL_TOP, WALL_BOTTOM = 148, 264


def river():
    W, H = 2624, 720
    cv = Canvas(W, H, 5)
    path = [(116, 760), (116, 610), (136, 510), (214, 412), (350, 372), (700, 388), (1200, 402), (1750, 388), (2140, 402), (2330, 372), (2410, 262), (2436, 120), (2440, -20)]
    wet = np.minimum(cv.line(path, [120, 124, 104, 100, 96, 92, 96, 92, 96, 104, 112, 130, 150]), cv.ellipse(116, 640, 92, 60))
    water = cv.rough(wet, 5, 26)
    land = cv.rect(385, WALL_BOTTOM - 14, 2340, 350)                       # ledge under the paintings
    land = np.minimum(land, cv.ellipse(2296, 318, 60, 52))
    land = np.minimum(land, cv.line([(270, 500), (420, 520), (760, 540), (1080, 500)], [120, 190, 250, 110]))
    land = np.minimum(land, cv.ellipse(735, 560, 175, 128))                # around the shrine
    land = np.minimum(land, cv.rect(440, 560, 520, 760))                   # the way in on foot
    land = np.minimum(land, cv.line([(1080, 520), (1080, 440)], [110, 110]))
    open_ = cv.rough(land, 7, 30) | water
    # straight wall where the paintings are
    open_[:WALL_BOTTOM, 385:2352] = water[:WALL_BOTTOM, 385:2352]
    open_ = nd.binary_opening(open_, iterations=3) | water
    rock = ~open_
    # the wall itself is as high as the paintings need, everywhere else lower
    face = np.zeros_like(rock)
    high = np.zeros_like(rock)
    high[:, 385:2352] = True
    face |= rock & nd.shift(open_, (-(WALL_BOTTOM - WALL_TOP), 0), order=0, cval=0) & high & (cv.yy < WALL_BOTTOM + 4)
    low = np.zeros_like(rock)
    for i in range(1, 47):
        low |= nd.shift(open_, (-i, 0), order=0, cval=0)
    low[:WALL_TOP + 6, 2325:2372] = False
    face |= rock & low
    top = rock & ~face
    ground = open_ & ~water
    cv.ground(ground, CAVE["floor"], CAVE["floor_line"], True)
    cv.water(water, CAVE)
    cv.cliff(face, CAVE)
    # pale, smooth rock where Joris painted
    plaster = cv.rough(np.maximum(cv.rect(400, WALL_TOP + 9, 2342, WALL_BOTTOM - 9), -1e9), 4, 18) & face
    pale = ramp("71665f 7f7369 8d8175 998c7f a69a8b")
    val, e, rx, ry = cv.stones(46, 34)
    v = 0.55 + (cv.noise(26, 2) - 0.5) * 0.9 - (rx + ry) * 0.12
    v[e < 0.035] -= 0.4
    cv.shade(plaster, pale, np.clip(v, 0, 0.99))
    cv.fill(plaster & ~nd.binary_erosion(plaster), "5a4f55")
    cv.tops(top, CAVE)
    # the shrine: a big round floor of stones
    sh = np.hypot((cv.xx - 740) / 1.0, (cv.yy - 566) / 0.62)
    inside = ground & (sh < 104)
    cv.fill(inside, "565273")
    ang = np.arctan2((cv.yy - 566) / 0.62, cv.xx - 740)
    for r, n, off in ((104, 26, 0), (82, 20, .4), (58, 14, .1), (34, 8, .3)):
        ringm = inside & (sh < r) & (sh > r - 22)
        cv.fill(ringm & (np.floor(ang * n / 6.2832 + off) % 2 == 0), "605c80")
        cv.fill(inside & (np.abs(sh - r) < 1.3), "2b2940")
        cv.fill(ringm & (np.abs(((ang * n / 6.2832 + off) % 1) - 0.0) < 0.035 * 60 / r), "2b2940")
    cv.fill(inside & (sh < 12), "8f3a30")
    cv.fill(inside & (sh < 7), "c95536")
    cv.fill(ground & (np.abs(sh - 105) < 2), "8f8aa6")
    # daylight behind the falls, and at the end of the river
    lit = open_ | face
    cv.glow(116, 740, 190, 210, "8fd0e0", 0.55, 6, lit)
    cv.glow(2440, -10, 330, 330, "2f7fd0", 0.45, 7, lit)
    cv.glow(2440, -20, 170, 210, "f4fbff", 0.95, 7, lit)
    s = Scene("river", "Scenes/Story/river.gd", W, H, music='"river"', min_spawn_range=300)
    s.exports.pop("min_spawn_range")
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/RiverCave_painted.png")
    s.background(cv, water, "7fc4dc", "Vector2(9, 0)")
    solid = rock | water
    bridge_x = 1080
    solid[330:470, bridge_x - 22:bridge_x + 22] = False
    s.solid(solid)
    s.node("Dark", "CanvasModulate", color="Color(0.62, 0.64, 0.8, 1)")
    keys = ["01_archer", "02_demon", "03_volcano", "04_village", "05_two", "06_storm", "07_friends", "08_crystal", "09_song", "10_world", "11_stars"]
    s.node("Murals", "Node2D", z_index=-8)
    for k, x in zip(keys, MURAL_X):
        s.node("M" + k, "Sprite2D", "Murals", texture_filter=1, position="Vector2(%d, 206)" % x, texture=s.tex("story/mural_%s.png" % k))
    s.sprite("Bridge", "story/bridge.png", bridge_x, 462, z_index=-7)
    for i, (x, y, k) in enumerate(((236, 392, "post"), (262, 410, "post"), (250, 430, "post"), (280, 400, "post_cut"))):
        s.sprite("Post%d" % i, "story/%s.png" % k, x, y)
    s.sprite("Chest", "Tilesets/overworld/chest.png", 330, 540)
    s.body("ChestBody", 330, 534, 20, 12)
    for i, (x, y, k) in enumerate(((566, 486, "stal_a"), (930, 512, "stal_b"), (420, 292, "crystal"), (1216, 292, "stal_a"), (2262, 292, "crystal"),
                                   (600, 660, "stal_b"), (884, 640, "crystal"), (250, 556, "stal_b"), (1000, 560, "crystal"))):
        s.sprite("Prop%d" % i, "story/%s.png" % k, x, y)
        s.body("PropBody%d" % i, x, y - 4, 14, 8)
    for i, (x, y) in enumerate(((395, 476), (545, 640), (820, 470), (1140, 480), (1560, 340), (1990, 340), (700, 470))):
        s.sprite("Shroom%d" % i, "story/mushrooms.png", x, y)
        s.light("ShroomLight%d" % i, x, y - 8, 60, "4db4d6", 0.8)
    for i, x in enumerate((600, 960, 1400, 1720, 2060)):
        s.light("WallLight%d" % i, x, 300, 190, "5a78b8", 0.35)
    s.light("ShrineLight", 740, 566, 150, "ff8a5a", 0.6)
    s.light("FallsLight", 116, 700, 210, "a8e4f0", 0.9)
    s.light("GrottoLight", 2440, 40, 330, "9cc8ff", 1.2)
    s.sprite("Crack", "story/crack.png", 400, 268)
    s.marker("DenDoor", 400, 274)
    s.sprite("Tufts1", "story/tuft.png", 560, 288)
    s.sprite("Tufts2", "story/tuft.png", 486, 300)
    s.sprite("Tufts3", "story/tuft.png", 432, 290)
    s.sprite("Boat", "story/boat.png", 2362, 330)
    s.marker("Shrine", 740, 566)
    s.marker("Blank", 2290, 270)
    s.area("FootExit", 450, 700, 510, 716)
    s.player(480, 660)
    s.write()
    return cv


def outside_cliffs(cv, lines, height, ramps):
    """Terraces: a cliff below each line, with stairs in it. Returns the solid part."""
    face = np.zeros((cv.h, cv.w), bool)
    for pts in lines:
        xs = np.arange(cv.w)
        ys = np.interp(xs, [p[0] for p in pts], [p[1] for p in pts], left=-999, right=-999)
        ys = ys + (nd.gaussian_filter1d(cv.rng.random(cv.w), 9) - .5) * 14
        f = (cv.yy > ys[None, :]) & (cv.yy < ys[None, :] + height) & (ys[None, :] > -500)
        face |= f
    solid = face.copy()
    for x0, x1, y in ramps:
        solid[y - 14:y + height + 16, x0:x1] = False
    return face, solid


def shore():
    W, H = 1120, 1200
    cv = Canvas(W, H, 8)
    sea = cv.rough(np.minimum(cv.rect(-50, -50, 150, H + 50), np.minimum(cv.ellipse(120, 1090, 250, 190), cv.rect(-50, 1120, W + 50, H + 50))), 13, 60)
    sand = cv.rough(np.minimum(cv.rect(-50, 850, W + 50, H + 50), cv.line([(150, -50), (165, 600), (190, 900)], [70, 70, 160])), 12, 50) & ~sea
    grass = ~sea & ~sand
    cv.ground(grass, GRASS["floor"], GRASS["floor_line"])
    cv.ground(sand, SAND, "b09468")
    cv.grass_tufts(grass, 420)
    path = cv.rough(np.minimum(cv.line([(470, 1040), (700, 960), (860, 900), (880, 780), (800, 680), (420, 640), (350, 560)], 34),
                               cv.line([(350, 560), (360, 430), (560, 380), (820, 340), (850, 240), (760, 150)], 32)), 5, 18) & grass
    cv.ground(path, PATH, "6b6055")
    lines = [[(0, 852), (170, 850), (420, 830), (760, 840), (1119, 815)], [(0, 548), (168, 545), (500, 530), (820, 545), (1119, 520)], [(0, 262), (165, 262), (600, 250), (1119, 240)]]
    ramps = [(856, 904, 836), (326, 374, 538), (826, 874, 246)]
    face, solid = outside_cliffs(cv, lines, 50, ramps)
    face &= ~sea
    solid &= ~sea
    cv.cliff(face, GRASS)
    for x0, x1, y in ramps:
        st = P.stairs(hexs(GRASS["face"]), x1 - x0, 66)
        cv.paste(st, x0, y - 8)
    cv.water(sea, GRASS)
    # foam
    d = nd.distance_transform_edt(sea)
    cv.fill(sea & (d > 7) & (d < 9) & (cv.noise(14) > .5), "a8d4d8")
    # the cliff with the way back into the dark
    s = Scene("shore", "Scenes/Story/shore.gd", W, H, music='"fieldOverworld"', min_lvl=2, max_lvl=9)
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/StormCliff_painted.png")
    s.background(cv, sea, "e8f8f4", "Vector2(4, 0)")
    s.solid(solid | sea)
    s.sprite("Boat", "story/boat.png", 318, 1010)
    s.marker("BoatSpot", 352, 1004)
    ts = s.res("TileSet", "Scenes/Overworld/tileset_overworld.tres")
    import base64, struct
    cells = []
    trees = {"pine": (0, 0), "round": (10, 0)}
    rng = np.random.default_rng(5)
    placed = []
    bad = nd.binary_dilation(sea | sand | face | path | nd.shift(face, (40, 0), order=0), iterations=14)
    tries = 0
    while len(placed) < 74 and tries < 6000:
        tries += 1
        tx, ty = int(rng.integers(12, W // 16 - 2)), int(rng.integers(4, H // 16 - 2))
        x, y = tx * 16 + 8, ty * 16 + 8
        if bad[min(H - 1, y), x] or any(abs(tx - a) < 3 and abs(ty - b) < 3 for a, b in placed):
            continue
        if 700 < x < 960 and y < 235:
            continue
        placed.append((tx, ty))
        ax, ay = [(0, 0), (2, 0), (0, 0), (10, 0), (8, 0)][rng.integers(0, 5)]
        cells.append((tx, ty, 1, ax, ay, 0))
    data = struct.pack("<H", 0) + b"".join(struct.pack("<hhHHHH", *c) for c in cells)
    s.node("Trees", "TileMapLayer", y_sort_enabled="true", texture_filter=1, tile_map_data='PackedByteArray("%s")' % base64.b64encode(data).decode(), tile_set=ts)
    s.marker("AzuurBeach", 520, 1010)
    s.marker("AzuurMeadow", 880, 770)
    s.marker("AzuurLedge", 366, 480)
    s.marker("AzuurTop", 800, 168)
    s.marker("KnightTop1", 740, 120)
    s.marker("KnightTop2", 850, 122)
    s.area("Gate1", 850, 760, 910, 800)
    s.area("Gate2", 320, 452, 380, 500)
    s.area("Top", 820, 180, 880, 226)
    s.player(380, 1010)
    s.write()
    return cv


def den():
    W, H = 800, 460
    cv = Canvas(W, H, 12)
    f = np.minimum(cv.ellipse(400, 240, 250, 128), cv.ellipse(230, 280, 110, 78))
    f = np.minimum(f, cv.ellipse(590, 270, 110, 84))
    f = np.minimum(f, cv.rect(366, 300, 434, 520))
    open_ = cv.rough(f, 9, 34)
    face = np.zeros_like(open_)
    for i in range(1, 61):
        face |= nd.shift(open_, (-i, 0), order=0, cval=0)
    face &= ~open_
    cv.ground(open_, EMBER["floor"], EMBER["floor_line"], True)
    cv.cliff(face, EMBER)
    cv.tops(~open_ & ~face, EMBER)
    cv.glow(400, 190, 230, 130, "d96a3e", 0.22, 4, open_ | face)
    s = Scene("den", "Scenes/Story/den.gd", W, H, music='"river"')
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/RiverCave_painted.png")
    s.background(cv)
    s.solid(~open_)
    s.node("Dark", "CanvasModulate", color="Color(0.72, 0.62, 0.66, 1)")
    s.sprite("Bed", "story/bed.png", 400, 202, z_index=-5)
    s.sprite("Bell", "story/bell.png", 212, 270)
    s.body("BellBody", 212, 266, 26, 8)
    s.sprite("Shoe", "story/shoe.png", 610, 300)
    s.sprite("Tally", "story/tally.png", 540, 142, z_index=-5)
    s.marker("TallySpot", 540, 170)
    s.marker("Murr", 400, 190)
    s.body("MurrBody", 400, 190, 40, 14)
    s.light("Fire", 400, 190, 230, "ff9a5a", 1.0)
    s.light("BellLight", 212, 250, 90, "ffb070", 0.6)
    s.light("ShoeLight", 610, 292, 90, "ffb070", 0.6)
    s.area("Exit", 366, 440, 434, 456)
    s.player(400, 400)
    s.write()
    return cv


def crater():
    W, H = 960, 560
    cv = Canvas(W, H, 15)
    lake = cv.rough(cv.rect(-50, 456, W + 50, H + 50), 10, 50)
    pit = cv.rough(cv.ellipse(760, 180, 170, 82), 8, 30)
    open_ = ~lake & ~pit
    cliff_top = cv.rough(cv.rect(-50, -50, W + 50, 60), 10, 50)
    cv.ground(open_, SNOW["floor"], SNOW["floor_line"])
    face = face_of(cliff_top, 46)
    cv.cliff(face, SNOW)
    cv.tops(cliff_top, SNOW)
    # inside the crater
    d = nd.distance_transform_edt(pit)
    cv.shade(pit, ramp("f0a562 d96a3e a63a2c 6e1f22 3a1a22"), np.clip(1 - d / 62, 0, 0.99))
    inner = pit & nd.shift(~pit, (26, 0), order=0, cval=0) & ~nd.shift(pit, (26, 0), order=0, cval=0)
    cv.cliff(inner, EMBER)
    cv.glow(760, 180, 280, 170, "ff8a5a", 0.2, 4, open_)
    # footprints: two people came out of the water, one big one was already here
    for pts, r, step in (([(250, 452), (290, 380), (392, 322)], 2, 9), ([(262, 456), (330, 400), (470, 350), (552, 312)], 2, 9), ([(690, 262), (660, 284), (640, 292)], 4, 16)):
        way = np.array(pts, float)
        for a, b in zip(way[:-1], way[1:]):
            n = max(1, int(np.hypot(*(b - a)) // step))
            for i in range(n):
                p = a + (b - a) * i / n
                q = np.array([-(b - a)[1], (b - a)[0]]) / np.hypot(*(b - a)) * (r + 1) * (1 if i % 2 else -1)
                cv.fill(np.hypot(cv.xx - p[0] - q[0], (cv.yy - p[1] - q[1]) / 0.8) < r, "9fb2cf")
    cv.water(lake, SNOW)
    s = Scene("crater", "Scenes/Story/crater.gd", W, H, music='"dungeon"')
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/SnowCrater_painted.png")
    s.background(cv, lake, "cfe6f2", "Vector2(5, 0)")
    s.solid(lake | pit | cliff_top | face)
    s.node("Tint", "CanvasModulate", color="Color(0.92, 0.94, 1, 1)")
    s.node("Snow", "CPUParticles2D", position="Vector2(480, -20)", z_index=20, amount=160, lifetime=9.0, preprocess=9.0, emission_shape=3,
           emission_rect_extents="Vector2(560, 4)", direction="Vector2(-0.3, 1)", spread=12.0, gravity="Vector2(0, 0)",
           initial_velocity_min=45.0, initial_velocity_max=80.0, scale_amount_min=1.0, scale_amount_max=2.0)
    s.sprite("Boat", "story/boat.png", 236, 486)
    s.marker("BoatSpot", 236, 446)
    s.marker("Murr", 640, 270)
    s.marker("Roy", 400, 300)
    s.marker("Wenna", 560, 290)
    s.player(300, 330)
    s.write()
    return cv


def below():
    W, H = 960, 720
    cv = Canvas(W, H, 21)
    f = np.minimum(cv.ellipse(480, 340, 330, 210), cv.rect(440, 420, 520, 800))
    open_ = cv.rough(f, 11, 40)
    face = np.zeros_like(open_)
    for i in range(1, 79):
        face |= nd.shift(open_, (-i, 0), order=0, cval=0)
    face &= ~open_
    cv.ground(open_, EMBER["floor"], EMBER["floor_line"], True)
    cv.cliff(face, EMBER, (20, 17))
    cv.tops(~open_ & ~face, EMBER)
    cv.glow(480, 300, 330, 220, "e8653a", 0.35, 6, open_ | face)
    # the crack that runs through the world
    pts = [(480, 300), (420, 340), (380, 330), (320, 372), (270, 366), (190, 400)]
    pts2 = [(480, 300), (548, 330), (600, 316), (660, 352), (720, 340), (780, 372)]
    for p in (pts, pts2):
        k = cv.line(p, [16, 12, 11, 8, 6, 2])
        m = open_ & (k + (cv.noise(9) - .5) * 7 < 0)
        cv.fill(m, "f0a562")
        cv.fill(m & (k < -2.5), "ffe9a0")
        cv.fill(nd.binary_dilation(m, iterations=2) & ~m & open_, "6e1f22")
    s = Scene("below", "Scenes/Story/below.gd", W, H, music='"river"')
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/EggChamber_painted.png")
    s.background(cv)
    s.solid(~open_)
    s.node("Dark", "CanvasModulate", color="Color(0.74, 0.62, 0.64, 1)")
    s.sprite("Nest", "story/nest.png", 480, 340, z_index=-5)
    s.sprite("Egg", "story/egg.png", 480, 318)
    s.body("EggBody", 480, 300, 130, 40)
    s.light("EggLight", 480, 280, 380, "ff8a4a", 1.1)
    s.marker("Sing", 480, 356)
    s.marker("AzuurSpot", 352, 372)
    s.marker("MurrSpot", 610, 360)
    s.marker("RoySpot", 402, 412)
    s.marker("JorisSpot", 566, 412)
    s.area("Exit", 440, 700, 520, 716)
    s.player(480, 640)
    s.write()
    return cv


ASH = dict(floor=ramp("453f43 4c4649 534c4e 5b5354"), floor_line="332e33")
ASH_PATH = ramp("5a5152 615857 685f5c 706661")
ASH_SAND = ramp("7d7168 857970 8c8076 94887d")


def saltmere():
    """One town, drawn twice: Now (burned) and Then. The script fades between the two."""
    W, H = 1200, 900
    old = lambda f: Image.open(os.path.join(ROOT, "textures", "Tilesets", "overworld", f + ".png")).convert("RGBA")
    props = old("props")
    crop = lambda x, y, w, h: props.crop((x, y, x + w, y + h))
    big, small = old("house"), old("shack")
    then = dict(house=big, shack=small, pine=crop(128, 0, 32, 48), round=crop(160, 0, 32, 48), well=crop(48, 70, 32, 42), net=crop(6, 114, 36, 30),
                crates=crop(118, 80, 36, 32), barrel=crop(0, 155, 16, 21), lamp=crop(162, 80, 14, 32), pumpkin=crop(64, 162, 16, 14), stump=None)
    now = {k: P.charred(v) for k, v in then.items() if v is not None}
    now["pine"] = now["round"] = P.charred(crop(69, 5, 54, 59))
    for i in range(3):
        now["house%d" % i] = P.ruin(big, 66, 108, 40 + i)
    for i in range(6):
        now["shack%d" % i] = P.ruin(small, 38, 54, 60 + i, 0.6)
    # the well lost its roof
    a = np.array(now["well"]); a[:17] = 0; now["well"] = Image.fromarray(a)
    extra = dict(hearth_fire=P.cold_fire(old("campfire")), bucket=P.bucket(), new_wall=P.new_wall(),
                 **P.townspeople(os.path.join(ROOT, "enemy_resources", "enemy_texturefiles", "story", "map")),
                 boat=Image.open(os.path.join(TEX, "boat.png")).convert("RGBA"))
    for k, v in [("then_" + k, v) for k, v in then.items() if v is not None] + [("now_" + k, v) for k, v in now.items()] + list(extra.items()):
        v.save(os.path.join(TEX, "town_" + k + ".png"), optimize=True)

    houses = [("house", 300, 350), ("house", 900, 330), ("house", 600, 210)]
    shacks = [("shack", 130, 520), ("shack", 1070, 540), ("shack", 410, 610), ("shack", 800, 620), ("shack", 110, 270), ("shack", 1090, 250)]
    paths = [[(600, 450), (600, 780)], [(600, 450), (340, 440), (330, 366)], [(600, 450), (930, 430), (930, 346)], [(640, 226), (620, 330), (600, 450)],
             [(340, 440), (140, 540)], [(930, 430), (1070, 560)], [(600, 560), (420, 626)], [(600, 560), (810, 636)], [(340, 440), (110, 290)], [(930, 430), (1090, 270)]]
    things = [("net", 486, 726), ("net", 720, 722), ("crates", 690, 760), ("barrel", 516, 756), ("lamp", 660, 640), ("lamp", 540, 400), ("pumpkin", 200, 372),
              ("pumpkin", 222, 382), ("barrel", 830, 346), ("crates", 1000, 352), ("barrel", 482, 632), ("lamp", 1010, 452)]
    cvs = {}
    for name, floor, line, road, beach in (("then", GRASS["floor"], GRASS["floor_line"], PATH, SAND), ("now", ASH["floor"], ASH["floor_line"], ASH_PATH, ASH_SAND)):
        cv = Canvas(W, H, 31)
        sea = cv.rough(np.minimum(cv.rect(-50, 800, W + 50, H + 50), cv.ellipse(600, 860, 210, 74)), 11, 60)
        sand = cv.rough(cv.rect(-50, 700, W + 50, H + 50), 13, 50) & ~sea
        grass = ~sea & ~sand
        cv.ground(grass, floor, line)
        cv.ground(sand, beach, "b09468" if name == "then" else "5e554f")
        if name == "then":
            cv.grass_tufts(grass, 420)
        road_field = cv.ellipse(600, 455, 112, 66)
        for p in paths:
            road_field = np.minimum(road_field, cv.line(p, 30))
        cv.ground(cv.rough(road_field, 5, 18) & ~sea, road, "6b6055" if name == "then" else "453e40")
        if name == "now":
            for i in range(26):
                x, y = cv.rng.integers(40, W - 40), cv.rng.integers(60, 690)
                cv.glow(x, y, cv.rng.integers(20, 60), cv.rng.integers(12, 34), "231f22", 0.4, 3, grass)
            for _, x, y in houses + shacks:
                cv.glow(x, y, 96, 40, "1b181b", 0.6, 4, grass)
        cv.water(sea, GRASS)
        cvs[name] = cv
    s = Scene("saltmere", "Scenes/Story/saltmere.gd", W, H, music='"river"')
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/Deadland_painted.png")
    cvs["then"].save(os.path.join(TEX, "saltmere_then.png"))
    s.background(cvs["now"], sea, "e8f8f4", "Vector2(4, 0)")
    s.node("ThenGround", "Sprite2D", z_index=-10, texture_filter=1, texture=s.tex("story/saltmere_then.png"), centered="false")
    s.nodes.insert(1, s.nodes.pop())
    s.solid(sea)
    s.node("Light", "CanvasModulate", color="Color(0.8, 0.77, 0.86, 1)")
    s.node("Now", "Node2D", y_sort_enabled="true")
    s.node("Then", "Node2D", y_sort_enabled="true")
    for i, (k, x, y) in enumerate(houses + shacks):
        n = i if k == "house" else i - 3
        s.sprite("H%d" % i, "story/town_now_%s%d.png" % (k, n), x, y, "Now")
        s.sprite("H%d" % i, "story/town_then_%s.png" % k, x, y, "Then")
        s.body("HBody%d" % i, x, y - 12, 120 if k == "house" else 62, 22)
    for i, (k, x, y) in enumerate([("well", 600, 462)] + things):
        s.sprite("T%d" % i, "story/town_now_%s.png" % k, x, y, "Now")
        s.sprite("T%d" % i, "story/town_then_%s.png" % k, x, y, "Then")
        if k in ("well", "net", "crates", "barrel"):
            s.body("TBody%d" % i, x, y - 5, dict(well=28, net=32, crates=32, barrel=12)[k], 9)
    rng = np.random.default_rng(8)
    placed, tries = [(44, 118), (716, 120)], 0
    busy = nd.binary_dilation(road_field < 6, iterations=12) | sea | sand
    while len(placed) < 46 and tries < 5000:
        tries += 1
        x, y = int(rng.integers(20, W - 20)), int(rng.integers(50, 690))
        near = any(abs(x - a) < 34 and abs(y - b) < 26 for a, b in placed)
        if busy[y, x] or busy[max(0, y - 30), x] or near or any(abs(x - a) < 105 and -120 < y - b < 74 for _, a, b in houses + shacks):
            continue
        placed.append((x, y))
        k = "pine" if rng.random() < .55 else "round"
        s.sprite("Tree%d" % len(placed), "story/town_then_%s.png" % k, x, y, "Then")
        if len(placed) % 2:
            s.sprite("Tree%d" % len(placed), "story/town_now_%s.png" % k, x, y, "Now")
            s.body("TreeBody%d" % len(placed), x, y - 5, 12, 8)
    # the hearth is at the foot of the chimney: x 108 of 136, seen from the middle
    for i, (_, x, y) in enumerate(houses):
        s.marker("Hearth%d" % i, x + 40, y - 6)
    s.sprite("Boat", "story/boat.png", 600, 806)
    s.marker("BoatSpot", 600, 766)
    s.marker("Square", 600, 500)
    for n, x, y in (("Table", 806, 628), ("Doorpost", 386, 618), ("Wood", 130, 528), ("Ropes", 690, 762), ("Well", 600, 466)):
        s.marker(n, x, y - 4)
    for n, x, y in (("ChestWoods", 44, 118), ("ChestBehind", 716, 120), ("ChestBeach", 1150, 742)):
        s.sprite(n, "Tilesets/overworld/chest.png", x, y)
    s.sprite("Maud", "story/town_maud.png", 868, 752)
    s.sprite("MaudBoat", "story/town_boat.png", 930, 800)
    s.body("MaudBody", 868, 748, 16, 8)
    s.player(600, 748)
    s.write()
    return cvs["now"]


OVER = lambda f: Image.open(os.path.join(ROOT, "textures", "Tilesets", "overworld", f + ".png")).convert("RGBA")
DUST = dict(CAVE, floor=ramp("6b5850 725e55 78645a 806b60"), floor_line="4e3f3b", face=ramp("2b2226 3f3236 554447 6b5757 866e69 a38a80"),
            rim="b89d8e", top=ramp("181316 1b1518"), water=ramp("2a5a66 34707a 3f838a"), shore="9fd0cc")
DEEP = dict(floor=ramp("2f5a55 33615a 38685e 3d7063"), floor_line="24453f", water=ramp("173e55 1d4c63 245a70"), shore="7fc4dc", bank=ramp("22302f 2c3d3a"))
CHANNEL = [(1340, 200), (1340, 440), (430, 440), (430, 350)]
GATES = [1180, 900, 620]


def deadland():
    """The old country of the orcs. The channel can be filled as far as the first gate that is shut."""
    W, H = 1600, 1100
    cv = Canvas(W, H, 44)
    f = cv.rect(70, 130, W - 60, H - 60)
    f = np.minimum(f, cv.rect(-40, 590, 120, 670))
    for x, y, rx, ry in ((250, 330, 120, 60), (1560, 640, 120, 90), (760, 1060, 190, 60), (1010, 130, 160, 50)):
        f = np.maximum(f, -cv.ellipse(x, y, rx, ry))
    open_ = nd.binary_opening(cv.rough(f, 16, 46), iterations=4)
    face = np.zeros_like(open_)
    for i in range(1, 61):
        face |= nd.shift(open_, (-i, 0), order=0, cval=0)
    face &= ~open_
    cv.ground(open_, DUST["floor"], DUST["floor_line"], True)
    # the furrows of the old fields
    for x0, y0, x1, y1 in ((640, 500, 1460, 720), (600, 230, 1240, 400), (620, 800, 860, 980)):
        field = cv.rough(cv.rect(x0, y0, x1, y1), 10, 30) & open_
        cv.fill(field & ((cv.yy + (cv.noise(30) * 6)).astype(int) % 13 < 2), "5c4a44")
    cv.ground(cv.rough(np.minimum(cv.line([(-20, 632), (300, 640), (480, 840), (980, 880), (1360, 900)], 34), cv.line([(300, 640), (560, 470), (1340, 480)], 24)), 5, 18) & open_,
              ramp("86736a 8c7970 927f75"), "6b5850")
    bed = cv.rough(cv.line(CHANNEL, 20), 2, 12) & open_
    wide = nd.binary_dilation(bed, iterations=3) & open_
    cv.fill(wide, "a38a80")
    cv.fill(bed, "4b3b3a")
    cv.fill(bed & ~nd.shift(bed, (3, 0), order=0), "33282b")
    cv.cliff(face, DUST)
    cv.tops(~open_ & ~face, DUST)
    pool = cv.rough(cv.ellipse(1340, 190, 62, 32), 4, 18)
    cv.water(pool, DUST)
    s = Scene("deadland", "Scenes/Deadland/Deadland_main.gd", W, H, min_lvl=16, max_lvl=25)
    s.enemies(["wolfearth_evo2", "wolffire_evo2", "wolfice_evo2", "wolfelec_evo2", "wolfwind_evo2", "wolfwater_evo2", "skellywarrior_evo1", "skellymage_evo1", "Shadowwraith", "warbear_evo2"])
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/Deadland_painted.png")
    s.background(cv, pool, "d8f0ec", "Vector2(3, 0)")
    # green along the water, and the water itself in four pieces
    near = nd.distance_transform_edt(~bed) + cv.noise(24) * 40
    g = Canvas(W, H, 45)
    green = (near < 88) & open_ & ~bed & ~nd.binary_dilation(pool, iterations=3)
    g.ground(green, GRASS["floor"], GRASS["floor_line"])
    g.grass_tufts(green, 260)
    im = g.img.copy(); im[..., 3] = np.where(green, 255, 0)
    Image.fromarray(im).save(os.path.join(TEX, "deadland_green.png"), optimize=True)
    s.node("Green", "Sprite2D", z_index=-9, visible="false", texture_filter=1, texture=s.tex("story/deadland_green.png"), centered="false")
    wv = Canvas(W, H, 46)
    wv.water(bed, DUST)
    after = (cv.yy < 425) & (cv.xx < 500)
    for i in range(4):
        hi = GATES[i - 1] if i else 9999
        lo = GATES[i] if i < 3 else -1
        part = bed & (cv.xx <= hi) & (cv.xx > lo)
        if i < 3:
            part &= ~after
        im = wv.img.copy(); im[..., 3] = np.where(part, 255, 0)
        ys, xs = np.nonzero(part)
        box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
        Image.fromarray(im).crop(box).save(os.path.join(TEX, "deadland_flow%d.png" % i), optimize=True)
        s.node("Flow%d" % i, "Sprite2D", z_index=-8, visible="false", texture_filter=1, position="Vector2(%d, %d)" % box[:2], texture=s.tex("story/deadland_flow%d.png" % i), centered="false")
    s.solid(~open_ | pool)
    s.node("Light", "CanvasModulate", color="Color(0.86, 0.82, 0.86, 1)")
    s.node("Dead", "Node2D", y_sort_enabled="true")
    s.node("Alive", "Node2D", y_sort_enabled="true", visible="false")
    n = 0
    rng = np.random.default_rng(3)
    ents = {(2, 1), (5, 0), (8, 2), (10, 1), (3, 4), (6, 3), (1, 5)}
    for r, (y, xs) in enumerate(((548, range(690, 1440, 72)), (622, range(690, 1440, 72)), (698, range(690, 1440, 72)), (290, range(650, 1230, 74)), (372, range(650, 1230, 74)), (850, range(640, 860, 70)), (950, range(640, 860, 70)))):
        for q, x0 in enumerate(xs):
            x, y1 = x0 + int(rng.integers(-5, 6)), y + int(rng.integers(-4, 5))
            if (q, r) in ents:
                s.foe("DeadEnt%d" % n, "DeadEnt", x, y1, 60)
                n += 1
                continue
            if rng.random() < .16 or not open_[y1 - 8:y1 + 8, x - 14:x + 14].all():
                continue
            n += 1
            s.sprite("Tree%d" % n, "story/orchard_dead.png", x, y1, "Dead")
            s.sprite("Tree%d" % n, "story/orchard_%s.png" % ("alive" if near[y1, x] < 175 else "dead"), x, y1, "Alive")
            s.body("TreeBody%d" % n, x, y1 - 5, 14, 8)
    for i, x in enumerate(GATES):
        s.marker("Gate%d" % i, x, 440)
        s.marker("Lever%d" % i, x + 34, 486)
    for i, (k, x, y) in enumerate((("tent", 400, 850), ("tent", 520, 940), ("tent", 330, 960))):
        s.sprite("Tent%d" % i, "Tilesets/overworld/tent.png", x, y)
        s.body("TentBody%d" % i, x, y - 8, 50, 16)
    for i, (k, x, y) in enumerate((("shack1", 980, 850), ("shack3", 1160, 960), ("house1", 1330, 860), ("shack4", 1420, 990))):
        s.sprite("Ruin%d" % i, "story/town_now_%s.png" % k, x, y)
        s.body("RuinBody%d" % i, x, y - 10, 120 if "house" in k else 62, 20)
    s.sprite("Barrel", "story/town_then_barrel.png", 452, 846)
    s.sprite("Crates", "story/town_then_crates.png", 300, 850)
    s.body("CratesBody", 300, 844, 32, 10)
    s.marker("Fire", 440, 900)
    s.light("FireLight", 440, 890, 150, "ff9a5a", 0.8)
    s.marker("Elder", 480, 890)
    s.marker("OldTree", 430, 330)
    s.sprite("ChestCorner", "Tilesets/overworld/chest.png", 1470, 1010)
    s.sprite("ChestSpring", "Tilesets/overworld/chest.png", 1470, 230)
    s.sprite("ChestRock", "Tilesets/overworld/chest.png", 120, 300)
    s.area("Cave_00bEntrance", 0, 600, 14, 664)
    s.player(48, 616)
    s.write("Scenes/Deadland/Deadland.tscn")
    return cv


def deep_forest():
    W, H = 1500, 1000
    cv = Canvas(W, H, 52)
    clear = [(250, 790, 150, 84), (760, 540, 190, 130), (760, 300, 96, 62), (1190, 330, 150, 92), (330, 300, 170, 100), (1240, 760, 130, 84)]
    ways = [[(1520, 880), (1360, 860), (1240, 760)], [(1240, 760), (1000, 800), (760, 640)], [(760, 640), (520, 800), (250, 790)], [(760, 420), (760, 300)],
            [(940, 520), (1100, 460), (1190, 330)], [(1190, 330), (980, 180), (760, 150), (560, 200), (330, 300)], [(330, 300), (180, 480), (230, 640), (250, 790)],
            [(1240, 760), (1390, 600), (1330, 440), (1190, 330)], [(560, 540), (400, 470), (330, 300)], [(1190, 330), (1400, 200), (1420, 110)], [(250, 790), (120, 900), (90, 940)]]
    f = np.full((H, W), 1e9, np.float32)
    for e in clear:
        f = np.minimum(f, cv.ellipse(*e))
    for w in ways:
        f = np.minimum(f, cv.line(w, 64))
    open_ = cv.rough(f, 9, 30)
    pond = cv.rough(cv.ellipse(330, 270, 84, 40), 5, 20)
    cv.ground(np.ones_like(open_), DEEP["floor"], DEEP["floor_line"])
    cv.grass_tufts(open_, 520)
    walk = np.full((H, W), 1e9, np.float32)
    for w in ways[:4]:
        walk = np.minimum(walk, cv.line(w, 24))
    cv.ground(cv.rough(walk, 5, 16) & open_, ramp("4c5a56 52615c 586862"), "394743")
    cv.water(pond, DEEP)
    s = Scene("deep_forest", "Scenes/Forest2/Forest2_main.gd", W, H, min_lvl=7, max_lvl=14)
    s.enemies(["Ent", "kabout", "wolfnature_evo2", "birdman_Evo2", "orc_evo2", "horseman_evo1"])
    s.exports["battle_bg"] = s.res("Texture2D", "bg_art/Forest2_painted.png")
    # trees: the ones that can cover the player are nodes, the rest is part of the picture
    rng = np.random.default_rng(9)
    props = OVER("props")
    kinds = {"deep_pine": props.crop((0, 0, 32, 64)), "deep_pine2": props.crop((128, 0, 160, 48)), "deep_round": props.crop((160, 0, 192, 48))}
    for k, v in kinds.items():
        a = np.array(v).astype(float)
        a[..., :3] = np.clip(a[..., :3] * ([.5, .68, .95] if "round" in k else [.72, .86, .98]), 0, 255)
        kinds[k] = Image.fromarray(a.astype(np.uint8))
        kinds[k].save(os.path.join(TEX, k + ".png"))
    names = list(kinds)
    ring = nd.binary_dilation(open_, iterations=5)
    # trees below a path stand back, or their tops would hide it
    for i in range(4, 34, 4):
        ring |= nd.shift(open_, (i, 0), order=0, cval=0)
    front = []
    big = Image.new("RGBA", (W + 64, H + 192))
    for ty in range(20, H + 60, 17):
        for tx in range(-8 + (ty // 17 % 2) * 12, W + 16, 25):
            x, y = tx + int(rng.integers(-3, 4)), ty + int(rng.integers(-3, 4))
            if 0 <= y < H and 0 <= x < W and ring[y, x]:
                continue
            k = names[int(rng.choice(3, p=[.5, .32, .18]))]
            v = kinds[k]
            y0, x0 = max(0, y - v.height), max(0, x - 16)
            if y0 < H and open_[y0:min(H, y), x0:max(1, x + 16)].any():
                front.append((k, x, y))
            else:
                big.alpha_composite(v, (x + 16, y - v.height + 64))
    cv.paste(big.crop((32, 64, W + 32, H + 64)), 0, 0)
    s.background(cv, pond, "9fe0e8", "Vector2(2, 0)")
    s.solid(~open_ | pond)
    s.node("Light", "CanvasModulate", color="Color(0.72, 0.8, 0.94, 1)")
    for i, (k, x, y) in enumerate(front):
        s.sprite("Tree%d" % i, "story/%s.png" % k, x, y)
    s.sprite("House", "story/shroomhouse.png", 210, 780)
    s.body("HouseBody", 210, 774, 40, 14)
    s.light("HouseLight", 210, 770, 110, "ffb070", 0.7)
    s.marker("Gnome", 270, 806)
    import math
    for i in range(5):
        a = -math.pi / 2 + i * 2 * math.pi / 5
        s.marker("Ring%d" % i, round(760 + math.cos(a) * 112), round(548 + math.sin(a) * 74))
    s.marker("Sleeper", 760, 290)
    s.sprite("item_1", "Tilesets/overworld/chest.png", 1420, 130)
    s.sprite("Item_2", "Tilesets/overworld/chest.png", 330, 356)
    s.sprite("ChestDeep", "Tilesets/overworld/chest.png", 88, 944)
    for i, (x, y, ch) in enumerate(((1130, 300, 100), (1240, 290, 0), (1270, 370, 60), (1120, 380, 0), (1190, 270, 60), (420, 350, 100), (560, 215, 60), (1330, 520, 60), (180, 560, 100))):
        s.foe("Ent%d" % i, "Ent", x, y, ch)
    for i, (x, y) in enumerate(((880, 650), (640, 470), (230, 860), (1290, 800), (1160, 720), (300, 370), (700, 330), (830, 330), (1000, 190))):
        s.sprite("Shroom%d" % i, "story/mushrooms.png", x, y)
        s.light("ShroomLight%d" % i, x, y - 8, 60, "4db4d6", 0.7)
    s.area("Forest2Exit", 1486, 850, 1500, 912)
    s.player(1452, 864)
    s.write("Scenes/Forest2/Forest2.tscn")
    return cv


def area_things():
    for k, v in P.new_things().items():
        v.save(os.path.join(TEX, k + ".png"))
    old = OVER("props").crop((69, 5, 123, 64))
    P.fruit_tree(old, False).save(os.path.join(TEX, "orchard_dead.png"))
    P.fruit_tree(old, True).save(os.path.join(TEX, "orchard_alive.png"))
    with open(os.path.join(ROOT, "enemy_spriteframes", "old_orchard_map.tres")) as f:
        x, y, w, h = (int(float(v)) for v in re.search(r"region = Rect2\((.*?)\)", f.read())[1].split(","))
    sheet = Image.open(os.path.join(ROOT, "enemy_resources", "enemy_texturefiles", "natural", "map", "old_orchard.png")).convert("RGBA")
    P.leaves_on(sheet.crop((x, y, x + w, y + h))).save(os.path.join(TEX, "old_tree_leaves.png"))
    im = Image.open(os.path.join(ROOT, "textures", "Objects", "Shroomhouse.png")).convert("RGBA")
    im = im.crop(im.getbbox())
    im = im.resize((round(im.width * .4), round(im.height * .4)), Image.BOX)
    a = np.array(im); a[..., 3] = np.where(a[..., 3] > 120, 255, 0)
    Image.fromarray(a).save(os.path.join(TEX, "shroomhouse.png"))


def small_things():
    os.makedirs(TEX, exist_ok=True)
    pal = hexs(CAVE["face"])
    sp = dict(boat=P.boat_with_oar(None), oar=P.oar(), lantern=P.lantern(), post=P.post(), post_cut=P.post(18, True), stal_a=P.stalagmite(44, 20, pal[1:]),
              stal_b=P.stalagmite(28, 18, pal[1:]), crystal=P.crystal(), mushrooms=P.mushrooms(), bell=P.bell(), shoe=P.shoe(), tally=P.tally(),
              bed=P.bed(), skull=P.skull(), cloud=P.cloud(), bolt=P.bolt(), cave_door=P.door(hexs(GRASS["face"])), crack=P.crack(), tuft=P.tuft(), shoot=P.shoot(),
              egg=P.egg(), egg_awake=P.egg(True), bridge=P.bridge(), pup=P.pup(), nest=P.nest_ring())
    for k in ("finger", "palm", "boot", "ankle", "rib", "shawl", "hands"):
        sp["relic_" + k] = P.grave_goods(k)
    for k, v in murals().items():
        sp["mural_" + k] = v
    slab = Image.new("RGBA", (144, 108), (0, 0, 0, 0))
    d = ImageDraw.Draw(slab)
    d.polygon([(8, 107), (0, 60), (6, 14), (30, 1), (110, 0), (138, 12), (143, 66), (136, 107)], fill=(43, 39, 52, 255))
    d.polygon([(11, 104), (4, 60), (9, 16), (31, 4), (109, 3), (135, 14), (140, 66), (133, 104)], fill=(139, 128, 120, 255))
    slab.alpha_composite(sp.pop("mural_13_orchard"), (8, 11))
    sp["orchard_stone"] = slab
    y, x = np.mgrid[0:128, 0:128]
    d = np.clip(1 - np.hypot(x - 63.5, y - 63.5) / 64, 0, 1)
    k = np.ceil(d ** 1.3 * 7) / 7 * 0.35 + d ** 1.5 * 0.65
    sp["light"] = Image.fromarray((np.dstack([k, k, k, np.ones_like(k)]) * 255).astype(np.uint8))
    for k, v in sp.items():
        v.save(os.path.join(TEX, k + ".png"), optimize=True)
    return sp


if __name__ == "__main__":
    small_things()
    for n in sys.argv[1:] or ["river", "shore", "den", "crater", "below", "saltmere", "deadland", "deep_forest"]:
        globals()[n]()
        print(n)
