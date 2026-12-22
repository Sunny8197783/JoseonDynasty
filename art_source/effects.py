"""붉은 경고 자국(enemy/omen_*.png), 핏빛 눈물(enemy/tear.png), 방울 소리 물결(player/bell_ring.png), 부채 바람(player/gust.png)."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import brush

ROOT = Path(__file__).parents[1]
rng = np.random.default_rng(51)
INK, RED, GOLD = np.array([20.0, 17, 21]), np.array([176.0, 30, 44]), np.array([190.0, 142, 56])


def soft(shape, size, mode="nearest"):
    x = ndimage.gaussian_filter(rng.normal(size=shape), size, mode=mode)
    return x / x.std()


def save(name, color, alpha, size=None):
    page = np.dstack([np.broadcast_to(color, alpha.shape + (3,)), alpha.clip(0, 1) * 255]).clip(0, 255).astype("uint8")
    picture = Image.fromarray(page, "RGBA")
    (picture.resize(size, Image.LANCZOS) if size else picture).save(ROOT / name)


def around(side):
    """가운데에서 잰 거리(0~1)와 각도"""
    yy, xx = np.mgrid[0:side, 0:side] - (side - 1) / 2
    return np.hypot(xx, yy) / (side / 2), np.arctan2(yy, xx)


def bristles(far, turn, middle, half, hairs, dry):
    """둥글게 한 바퀴 돌린 붓 자국. 털 가닥마다 먹이 끊긴다."""
    table = ndimage.gaussian_filter(rng.normal(size=(hairs, 720)), (0.6, 26), mode="wrap")
    table /= table.std()
    lane = ((far - middle) / half + 1) / 2 * (hairs - 1)
    grain = ndimage.map_coordinates(table, [lane, (turn + np.pi) / (2 * np.pi) * 719], order=1, mode="nearest")
    return np.clip((1 - np.abs(far - middle) / half) * 5, 0, 1) * np.clip((grain + 1.5 - dry) * 2.2, 0, 1)


side = 768
far, turn = around(side)
wobble = 0.006 * np.sin(turn * 3 + 1) + 0.004 * np.sin(turn * 7)
press = 0.6 + 0.4 * np.cos((turn - 2.2) / 2) ** 2      # 눌렀다 떼는 붓
save("enemy/omen_ring.png", RED, bristles(far + wobble, turn, 0.86, 0.050 * press, 14, 0.55), (512, 512))
wash = np.clip((0.86 - far + 0.012 * soft((side, side), 14)) / 0.02, 0, 1) * (0.42 + 0.40 * np.clip(far / 0.86, 0, 1) ** 4 + 0.05 * soft((side, side), 30))
save("enemy/omen_fill.png", RED, wash, (512, 512))

high, wide = 256, 1024
yy, xx = np.mgrid[0:high, 0:wide].astype(float)
hair = soft((high, wide), (1.6, 150))
half = high / 2 * (0.86 + 0.05 * soft((1, wide), (0, 60))) * np.minimum(1, (xx / 40 + 0.25)) * np.clip((wide - xx) / 150, 0, 1) ** 0.55
edge = np.clip((half - np.abs(yy - high / 2) + 5 * hair) / 5, 0, 1)
rim = np.clip(1 - (half - np.abs(yy - high / 2)) / 30, 0, 1)
save("enemy/omen_path.png", RED, edge * np.clip(0.62 + 0.38 * rim - 0.42 * np.clip(hair - 0.3, 0, 2) * (0.35 + 0.65 * xx / wide), 0, 1))

# 눈물: 오른쪽으로 날아간다. 둥근 머리와 뒤로 끌리는 꼬리, 가운데는 밝다.
side = 256
yy, xx = np.mgrid[0:side, 0:side].astype(float)
x, y = (xx - 172) / 54, (yy - 128) / 54
body = np.where(x > 0, np.sqrt(np.clip(1 - x ** 2, 0, 1)), np.clip(1 + x / 2.9, 0, 1) ** 1.3)
deep = (body - np.abs(y + 0.10 * np.sin(x * 2.6) * np.clip(-x, 0, 3))) * 54 + 1.4 * soft((side, side), 5)
glow = np.clip(1 - np.hypot(x + 0.1, y) / 0.62, 0, 1)[..., None]
ring = np.clip((9 - deep) / 3, 0, 1)[..., None]
color = (RED * (1 - glow) + np.array([255.0, 214, 196]) * glow) * (1 - ring) + INK * ring
page = np.dstack([color, np.clip(deep / 2, 0, 1) * 255]).clip(0, 255).astype("uint8")
Image.fromarray(page, "RGBA").resize((96, 96), Image.LANCZOS).save(ROOT / "enemy/tear.png")

# 방울 소리: 먹 물결 세 겹과 그 사이의 놋빛 한 겹
side = 1024
far, turn = around(side)
wobble = 0.007 * np.sin(turn * 5) + 0.005 * np.sin(turn * 11 + 2)
rings = [(0.905, 0.046, INK, 0.35, 1.0), (0.80, 0.020, GOLD, 0.2, 1.0), (0.70, 0.022, INK, 0.75, 0.75), (0.57, 0.013, INK, 0.95, 0.5)]
total, color = np.zeros((side, side)), np.zeros((side, side, 3))
for middle, half, tint, dry, much in rings:
    a = bristles(far + wobble, turn, middle, half, 12, dry) * much
    color = np.where(a[..., None] > total[..., None], tint, color)
    total = np.maximum(total, a)
page = np.dstack([color, total * 255]).clip(0, 255).astype("uint8")
Image.fromarray(page, "RGBA").resize((512, 512), Image.LANCZOS).save(ROOT / "player/bell_ring.png")

# 부채 바람: 오른쪽으로 밀려간다. 앞이 말려 드는 소용돌이무늬(민화의 바람, 구름 무늬) 다섯 줄기
wide, high = 640, 760
sheet = Image.new("L", (wide * brush.FINE, high * brush.FINE))
pen = ImageDraw.Draw(sheet)


def curl(start, tip, size, lift, thick):
    """start에서 굽으며 나아가 tip에서 lift 쪽으로 말려 드는 한 획"""
    t = np.linspace(0, 1, 60)[:, None]
    bend = np.array([(start[0] + tip[0]) / 2, start[1] * 0.25 + tip[1] * 0.75 - lift * size * 0.3])
    line = (1 - t) ** 2 * np.array(start) + 2 * t * (1 - t) * bend + t ** 2 * np.array(tip)
    way = np.arctan2(*(line[-1] - line[-2])[::-1])
    turn = np.linspace(0, 2 * np.pi * 1.35, 90)
    radius = size * (1 - turn / turn[-1] * 0.80)
    middle = np.array(tip) + size * np.array([np.cos(way - lift * np.pi / 2), np.sin(way - lift * np.pi / 2)])
    angle = way + lift * np.pi / 2 - lift * turn
    line = np.concatenate([line, (middle + radius[:, None] * np.stack([np.cos(angle), np.sin(angle)], axis=1))[1:]])
    slope = np.gradient(line, axis=0)
    slope /= np.maximum(np.hypot(*slope.T), 1e-6)[:, None]
    brush.sweep(pen, line, np.stack([slope[:, 1], -slope[:, 0]], axis=1), thick, 0, rng)


for start, tip, size, lift, thick in [((40, 380), (470, 385), 62, 1, 40), ((60, 300), (420, 215), 54, 1, 34), ((60, 460), (420, 548), 54, -1, 34),
                                      ((90, 235), (330, 90), 40, 1, 25), ((90, 525), (330, 672), 40, -1, 25), ((150, 345), (380, 300), 24, 1, 14), ((150, 425), (380, 462), 24, -1, 14)]:
    curl(start, tip, size, lift, thick)
ink = np.asarray(sheet.resize((wide, high), Image.LANCZOS)).astype(float) / 255
bleed = ndimage.gaussian_filter(ink, 14) * 0.30
save("player/gust.png", INK, np.maximum(ink * 0.92, bleed), (256, 304))
