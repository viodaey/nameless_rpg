"""Builds the two candle rooms of the crypt: Scenes/Cave/crypt_a.tscn and crypt_b.tscn, with their pictures.
  python tools/crypt_rooms.py        (needs numpy and pillow)
Two columns and three rows of chambers. The bricks come from the same tiles as the rest of the crypt.
What the candles do is in Scenes/Cave/crypt.gd, and so are the places of the graves: keep the gaps the same there."""
import os
import numpy as np
from PIL import Image

R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "")
ATLAS = np.asarray(Image.open(R + "textures/Tilesets/Dungeon_rogue/mainlevbuild.png").convert("RGBA"))
W, H = 744, 876
COLS = [(24, 352), (392, 720)]
ROWS = [(676, 852), (396, 572), (116, 292)]     # from the bottom to the top
FACE = 76                                       # how much of a wall you see from the front
GAP = 44

ROOMS = {
    # which chambers there are; gaps between rows: (column, lower row, x); gaps between columns: row; stairs: x; way in: x
    "crypt_a": {"rooms": [(0, 0), (0, 1), (0, 2), (1, 1)], "up": [(0, 0, 130), (0, 1, 250)], "side": [1], "stairs": 130, "door": 188},
    "crypt_b": {"rooms": [(c, r) for c in (0, 1) for r in (0, 1, 2)], "up": [(0, 0, 130), (1, 0, 610), (0, 1, 250), (1, 1, 500)], "side": [0], "stairs": 620, "door": 188},
}


def tex(x0, y0, x1, y1):
    return ATLAS[y0:y1, x0:x1]


def build(name, d):
    rng = np.random.default_rng(len(name) + ord(name[-1]))
    floor = np.zeros((H, W), bool)
    for c, r in d["rooms"]:
        floor[ROWS[r][0]:ROWS[r][1], COLS[c][0]:COLS[c][1]] = True
    for c, r, x in d["up"]:
        floor[ROWS[r + 1][1]:ROWS[r][0], x - GAP // 2:x + GAP // 2] = True
    for r in d["side"]:
        floor[ROWS[r][0] + 100:ROWS[r][0] + 156, COLS[0][1]:COLS[1][0]] = True
    floor[ROWS[0][1]:, d["door"] - 24:d["door"] + 24] = True

    im = np.zeros((H, W, 4), np.uint8)
    im[..., 3] = 255
    # the floor: big slabs, now and then a broken one
    slabs = [tex(736, 208, 768, 256), tex(784, 208, 816, 256)]
    for y in range(0, H, 48):
        for x in range(0, W, 32):
            s = slabs[int(rng.random() < .3)]
            part = im[y:y + 48, x:x + 32]
            part[:] = s[:part.shape[0], :part.shape[1]]
    solid = ~floor
    # the front of a wall: everything solid with floor less than FACE below it
    face = np.zeros((H, W), int)            # 1 at the bottom row of the wall
    for x in range(W):
        n = 0
        for y in range(H - 1, -1, -1):
            if floor[y, x]:
                n = 1
            elif n:
                if n <= FACE:
                    face[y, x] = n
                    n += 1
                else:
                    n = 0
    top = solid & (face == 0)
    brick = tex(80, 114, 144, 190)
    pillar = tex(150, 114, 170, 190)
    for y, x in zip(*np.where(face)):
        im[y, x] = brick[FACE - face[y, x], x % 64]
    # a pillar at both ends of every front, and some in between
    for r0 in range(H):
        row = face[r0] == 1
        xs = np.where(row)[0]
        if len(xs) == 0:
            continue
        for run in np.split(xs, np.where(np.diff(xs) > 1)[0] + 1):
            a, b = run[0], run[-1] + 1
            n = max(1, round((b - a) / 88))
            for x in [a + round(i * (b - a - 20) / n) for i in range(n + 1)] if b - a > 44 else [a, b - 20]:
                part = im[r0 - FACE + 1:r0 + 1, x:x + 20]
                p = pillar[:, :part.shape[1]]
                part[p[..., 3] > 0] = p[p[..., 3] > 0]
    # the top: black, with a rim of stone
    im[top] = (5, 5, 6, 255)
    pad = np.pad(top, 1, constant_values=True)
    rim_h, rim_v = tex(80, 49, 144, 57), tex(65, 60, 73, 108)
    far = 8
    dist = {}
    for side, (dy, dx) in {"u": (-1, 0), "d": (1, 0), "l": (0, -1), "r": (0, 1)}.items():
        n = np.full((H, W), 99)
        for k in range(1, far + 1):
            yy, xx = np.clip(np.arange(H) + dy * k, -1, H) + 1, np.clip(np.arange(W) + dx * k, -1, W) + 1
            hit = ~pad[yy][:, xx] & (n == 99)
            n[hit] = k
        dist[side] = n
    best = np.min(list(dist.values()), 0)
    for y, x in zip(*np.where(top & (best <= far))):
        k = best[y, x] - 1
        if min(dist["u"][y, x], dist["d"][y, x]) == best[y, x]:
            im[y, x] = rim_h[k, x % 64]
        else:
            im[y, x] = rim_v[y % 48, k]
    # soft shadow on the floor under the walls
    shade = np.ones((H, W))
    for k in range(1, 9):
        above = np.zeros_like(floor)
        above[k:] = solid[:-k]
        shade[floor & above] = np.minimum(shade[floor & above], .45 + k * .065)
    im[..., :3] = (im[..., :3] * shade[..., None]).astype(np.uint8)
    # the stairs further down
    st = tex(880, 16, 944, 105)
    x, y = d["stairs"] - 32, ROWS[2][0] - 89
    part = im[y:y + 89, x:x + 64]
    part[st[..., 3] > 0] = st[st[..., 3] > 0]
    Image.fromarray(im).convert("RGB").save(R + "Scenes/Cave/%s.png" % name)

    # walls as few boxes as possible
    boxes, left = [], solid[::4, ::4].copy()
    while left.any():
        y, x = np.argwhere(left)[0]
        w = 1
        while x + w < left.shape[1] and left[y, x + w]:
            w += 1
        h = 1
        while y + h < left.shape[0] and left[y + h, x:x + w].all():
            h += 1
        left[y:y + h, x:x + w] = False
        boxes.append((x * 4, y * 4, w * 4, h * 4))
    subs, nodes = "", ""
    for i, (x, y, w, h) in enumerate(boxes):
        subs += '[sub_resource type="RectangleShape2D" id="w%d"]\nsize = Vector2(%d, %d)\n\n' % (i, w, h)
        nodes += '[node name="W%d" type="CollisionShape2D" parent="Walls"]\nposition = Vector2(%g, %g)\nshape = SubResource("w%d")\n\n' % (i, x + w / 2, y + h / 2, i)
    subs += '[sub_resource type="RectangleShape2D" id="in"]\nsize = Vector2(48, 12)\n\n[sub_resource type="RectangleShape2D" id="out"]\nsize = Vector2(34, 10)\n\n'
    text = '''[gd_scene format=3]

[ext_resource type="Script" path="res://Scenes/Cave/crypt.gd" id="1"]
[ext_resource type="Texture2D" path="res://Scenes/Cave/cave_bg_1.png" id="2"]
[ext_resource type="Texture2D" path="res://Scenes/Cave/%s.png" id="3"]
[ext_resource type="Script" path="res://src/ow_player_body.gd" id="4"]
[ext_resource type="SpriteFrames" path="res://textures/player/hero_map_frames.tres" id="5"]
[ext_resource type="Texture2D" path="res://textures/story/light.png" id="6"]

%s[node name="Crypt" type="Node2D"]
y_sort_enabled = true
script = ExtResource("1")
music = "dungeon"
battle_bg = ExtResource("2")

[node name="Background" type="Sprite2D" parent="."]
z_index = -10
texture_filter = 1
texture = ExtResource("3")
centered = false

[node name="Walls" type="StaticBody2D" parent="."]

%s[node name="Dark" type="CanvasModulate" parent="."]
color = Color(0.62, 0.58, 0.72, 1)

[node name="In" type="Area2D" parent="."]
position = Vector2(%d, %d)

[node name="Shape" type="CollisionShape2D" parent="In"]
shape = SubResource("in")

[node name="Out" type="Area2D" parent="."]
position = Vector2(%d, %d)

[node name="Shape" type="CollisionShape2D" parent="Out"]
shape = SubResource("out")

[node name="Player" type="CharacterBody2D" parent="."]
y_sort_enabled = true
position = Vector2(%d, %d)
motion_mode = 1
script = ExtResource("4")

[node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="Player"]
sprite_frames = ExtResource("5")
animation = &"idle up"

[node name="CollisionPolygon2D" type="CollisionPolygon2D" parent="Player"]
polygon = PackedVector2Array(-3, 7, 3, 7, 6, 10, 6, 13, 3, 16, -3, 16, -6, 13, -6, 10)

[node name="Torch" type="PointLight2D" parent="Player"]
color = Color(1, 0.86, 0.68, 1)
energy = 0.7
texture = ExtResource("6")
texture_scale = 2.6

[node name="Camera2D" type="Camera2D" parent="Player"]
zoom = Vector2(2, 2)
limit_left = 0
limit_top = 0
limit_right = %d
limit_bottom = %d
position_smoothing_enabled = true
position_smoothing_speed = 8.0
''' % (name, subs, nodes, d["door"], H - 4, d["stairs"], ROWS[2][0] + 3, d["door"], H - 46, W, H)
    open(R + "Scenes/Cave/%s.tscn" % name, "w", encoding="utf8", newline="\n").write(text)
    print(name, len(boxes), "walls")


if __name__ == "__main__":
    for n, d in ROOMS.items():
        build(n, d)
