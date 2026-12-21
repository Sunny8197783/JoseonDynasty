"""자세 그림의 바탕을 지우고, 갓 크기에 맞춰 비율을 통일해 player/에 넣는다. 다리 부품과 베기 이펙트도 만든다."""
import math
import random
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

HERE = Path(__file__).parent
OUT = HERE.parent / "player"
INK, CLOTH, WRAP = (12, 11, 13, 255), (38, 37, 40, 255), (240, 232, 218, 255)
PAGE, GROUND, SHRINK = 1200, 1050, 0.32     # 종이 한 변, 발이 닿는 높이, 게임용 축소
STRAW = (222, 196, 152)
FX = HERE.parents[1] / "ComfyUI/output/studio/20261221_000728_614_effect/flipbook/T_VFX_Effect_Flipbook.png"
# 이름: (그림, 비율, 종이 가운데에 올 x, 발이 닿는 y, 허리 아래를 자를 선)
POSES = {
    "idle": ("n_idle_1", 1.00, 520, 935, None),
    "run": ("n_slash_1", 0.86, 540, 880, [(100, 520), (310, 520), (400, 650), (490, 642), (625, 600), (660, 560), (1024, 560)]),
    "ready": ("n_slash_1", 0.86, 540, 880, None),
    "strike": ("n_strike_1", 0.94, 540, 932, None),
    "strike_run": ("n_strike_1", 0.92, 545, 932, [(100, 800), (428, 800), (440, 610), (560, 630), (660, 600), (1024, 610)]),
    "throw": ("n_throw_1", 1.00, 540, 940, None),
    "throw_run": ("n_throw_1", 0.96, 545, 940, [(100, 590), (420, 600), (545, 625), (690, 600), (900, 590)]),
    "hurt": ("n_hurt_1", 0.90, 530, 940, None),
    "down": ("n_down_2", 0.80, 560, 748, [(100, 770), (450, 770), (466, 722), (612, 722), (630, 770), (1024, 770)]),
}


def cut_out(image):
    """가장자리와 이어진 흰색과 팔 사이에 갇힌 흰색을 투명하게 한다."""
    rgb = np.asarray(image.convert("RGB"), float)
    light = rgb.min(axis=2)
    labels, _ = ndimage.label(light > 236)
    edge = np.unique(np.concatenate([labels[0], labels[-1], labels[:, 0], labels[:, -1]]))
    outside = np.isin(labels, edge[edge > 0])
    near = ndimage.binary_dilation(outside, iterations=2)
    alpha = np.where(outside, 0.0, np.where(near, np.clip((250.0 - light) / 90.0, 0, 1), 1.0))
    parts, count = ndimage.label(alpha > 0.2)
    alpha[parts != 1 + np.argmax(ndimage.sum_labels(alpha, parts, range(1, count + 1)))] = 0
    a = np.maximum(alpha, 0.05)[..., None]
    color = np.where(near[..., None], np.clip((rgb - 255.0 * (1 - a)) / a, 0, 255), rgb)
    return Image.fromarray(np.dstack([color, alpha * 255]).astype("uint8"), "RGBA")


def match_hat(image, name):
    """그림마다 조금씩 다른 갓 색을 같은 짚색으로 맞춘다."""
    p = np.asarray(image).astype(float)
    hat = (p[..., 0] - p[..., 2] > 22) & (p[..., 1] - p[..., 2] > 12) & (p[..., 0] > 140) & (p[..., 3] > 200)
    if name != "down":
        hat[385:] = False
    p[hat, :3] = np.clip(p[hat, :3] * (np.array(STRAW) / np.median(p[hat, :3], axis=0)), 0, 255)
    return Image.fromarray(p.astype("uint8"), "RGBA")


def small(image, name):
    image.convert("RGBa").resize([round(v * SHRINK) for v in image.size], Image.LANCZOS).convert("RGBA").save(OUT / f"{name}.png")


def sheathed(with_hilt=True):
    """검집에 꽂힌 검(560×80). 칼자루가 왼쪽, 검집 입구가 x=112."""
    big = Image.new("RGBA", (2240, 320))
    d = ImageDraw.Draw(big)

    def bar(a, b, wide, color):
        up = [(x * 4, (40 + 9 * ((x - 280) / 280) ** 2 - wide) * 4) for x in range(a, b + 1, 4)]
        low = [(x, y + wide * 8) for x, y in up]
        d.polygon(up + low[::-1], fill=color)

    bar(108, 548, 14, INK)
    bar(114, 542, 9, (112, 66, 40, 255))
    bar(118, 520, 2, (158, 104, 66, 255))
    for a, b in ((112, 128), (300, 310), (522, 544)):
        bar(a, b, 10, (186, 150, 78, 255))
    if with_hilt:
        bar(8, 104, 13, INK)
        for x in range(18, 96, 14):
            d.line([(x * 4, 36 * 4), ((x + 8) * 4, 54 * 4)], fill=(160, 36, 52, 255), width=20)
        d.rounded_rectangle([98 * 4, 20 * 4, 112 * 4, 68 * 4], 24, fill=INK)
        d.rounded_rectangle([101 * 4, 24 * 4, 109 * 4, 64 * 4], 12, fill=(186, 150, 78, 255))
    return big


def grip_scabbard(drawing):
    """돌진 자세 그림의 맨 칼날을 지우고, 두 손이 검집에 든 검을 잡게 한다."""
    hands = Image.new("L", drawing.size, 0)
    d = ImageDraw.Draw(hands)
    d.polygon([(456, 574), (478, 578), (494, 592), (492, 604), (470, 624), (452, 622), (434, 606)], fill=255)
    d.polygon([(718, 446), (736, 432), (764, 440), (772, 466), (764, 482), (742, 486), (728, 468)], fill=255)
    fixed = drawing.copy()
    d = ImageDraw.Draw(fixed)
    d.polygon([(764, 424), (1000, 380), (1000, 500), (764, 492), (773, 468)], fill=(255, 255, 255))
    d.line([(458, 556), (598, 508)], fill=(38, 37, 40), width=20)
    d.line([(598, 508), (690, 474)], fill=(38, 37, 40), width=16)
    art = sheathed().resize((640, 91), Image.LANCZOS).rotate(25.5, expand=True, resample=Image.BICUBIC)
    fixed.paste(art, (680 - art.width // 2, 490 - art.height // 2), art)
    fixed.paste(drawing, (0, 0), hands)
    return fixed


def blur_arm(picture):
    """검을 뽑는 팔은 너무 빨라 붓 자국처럼 번져 보인다."""
    whole = np.asarray(picture).copy()
    arm = whole.copy()
    yy, xx = np.mgrid[0:1024, 0:1024]
    here = (xx < 425) & (yy > 375) & (yy < 600)
    arm[~here] = 0
    whole[here] = 0
    out = Image.new("RGBA", picture.size)
    for angle, strength in ((58, 0.10), (47, 0.16), (36, 0.22), (25, 0.30), (14, 0.42), (5, 0.6)):
        copy = np.asarray(Image.fromarray(arm).rotate(angle, center=(440, 430), resample=Image.BICUBIC)).copy()
        copy[..., 3] = ndimage.gaussian_filter(copy[..., 3].astype(float), 5) * strength
        out.alpha_composite(Image.fromarray(copy))
    out.alpha_composite(Image.fromarray(whole))
    return out


def pose(name, source, scale, middle, foot, cut):
    drawing = Image.open(HERE / f"{source}.png").convert("RGB")
    picture = match_hat(cut_out(grip_scabbard(drawing) if source == "n_slash_1" else drawing), name)
    if source == "n_strike_1":
        picture = blur_arm(picture)
    if cut:
        keep = Image.new("L", (4096, 4096), 0)
        ImageDraw.Draw(keep).polygon([(0, 0), (4096, 0), (4096, cut[-1][1] * 4)] + [(x * 4, y * 4) for x, y in cut[::-1]] + [(0, cut[0][1] * 4)], fill=255)
        picture.putalpha(Image.fromarray(np.minimum(np.asarray(picture)[..., 3], np.asarray(keep.resize((1024, 1024), Image.LANCZOS)))))
    picture = picture.convert("RGBa").resize((round(1024 * scale),) * 2, Image.LANCZOS).convert("RGBA")
    page = Image.new("RGBA", (PAGE, PAGE))
    page.paste(picture, (round(PAGE / 2 - middle * scale), round(GROUND - foot * scale)))
    small(page, name)


def blob(draw, points, color):
    """(x, y, 반지름)을 잇는 매끈한 덩어리."""
    for (x0, y0, r0), (x1, y1, r1) in zip(points, points[1:]):
        for i in range(61):
            t = i / 60
            x, y, r = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, r0 + (r1 - r0) * t
            draw.ellipse([(x - r) * 4, (y - r) * 4, (x + r) * 4, (y + r) * 4], fill=color)


def limb(name, size, draw_part, strokes=None, seed=1):
    """다리 부품. 위쪽 관절이 (폭/2, 100)에 온다. strokes 안쪽에 마른 붓결을 남긴다."""
    big = Image.new("RGBA", (size[0] * 4, size[1] * 4))
    draw = ImageDraw.Draw(big)
    draw_part(draw)
    if strokes:
        rng = random.Random(seed)
        for _ in range(26):
            x, y = rng.uniform(strokes[0], strokes[2]), rng.uniform(strokes[1], strokes[3])
            draw.line([(x * 4, y * 4), ((x + rng.uniform(-9, 9)) * 4, (y + rng.uniform(16, 52)) * 4)], fill=(96, 96, 100, 255), width=rng.randint(3, 11))
    small(big.resize(size, Image.LANCZOS), name)


for key, value in POSES.items():
    pose(key, *value)


def thigh(d):
    blob(d, [(120, 100, 72), (120, 250, 52)], INK)
    blob(d, [(120, 100, 62), (120, 250, 42)], CLOTH)


def shin(d):
    blob(d, [(120, 190, 27), (120, 250, 23)], INK)
    blob(d, [(120, 190, 18), (120, 250, 14)], WRAP)
    for y in (212, 230, 248):
        d.line([(103 * 4, y * 4), (137 * 4, (y - 7) * 4)], fill=INK, width=12)
    blob(d, [(120, 100, 52), (123, 176, 43)], INK)
    blob(d, [(120, 100, 42), (123, 176, 33)], CLOTH)


def foot(d):            # 발목이 (120, 100), 발끝은 왼쪽
    blob(d, [(120, 96, 25), (116, 116, 26)], INK)
    blob(d, [(120, 96, 16), (116, 112, 17)], WRAP)
    blob(d, [(142, 124, 17), (100, 124, 19), (62, 128, 14)], INK)


limb("thigh", (240, 360), thigh, (96, 120, 140, 220), 3)
limb("shin", (240, 360), shin, (100, 85, 136, 150), 5)
limb("foot", (240, 200), foot)


small(sheathed().resize((560, 80), Image.LANCZOS), "sheathed")
small(sheathed(False).resize((560, 80), Image.LANCZOS), "scabbard")


def arc(d, wide, reach, color, start=8, end=212):
    """몸 앞을 가로지르는 납작한 타원 호. 왼쪽 앞에서 가장 두껍고 양끝은 실처럼 가늘다."""
    edge = []
    for side in (1, -1):
        row = []
        for a in np.linspace(start, end, 120):
            grow = np.sin(np.clip((a - start) / (end - start), 0, 1) ** 1.7 * np.pi)
            size = reach + side * wide * grow
            row.append((2800 + 2560 * np.cos(np.radians(a)) * size, 1400 + 900 * np.sin(np.radians(a)) * size))
        edge += row[::side]
    d.polygon(edge, fill=color)


flash = Image.new("RGBA", (5600, 2800))
pen = ImageDraw.Draw(flash)
arc(pen, 0.052, 1.0, INK)
arc(pen, 0.034, 1.004, (255, 253, 246, 255), 14, 206)
for reach, start, end in ((0.90, 60, 190), (0.84, 95, 178), (1.09, 70, 200)):
    arc(pen, 0.008, reach, INK, start, end)
small(flash.resize((1400, 700), Image.LANCZOS).rotate(-9, resample=Image.BICUBIC), "iai")


def star(d):
    for size, color in ((96, (186, 150, 78, 255)), (78, (255, 253, 244, 255))):
        d.polygon([((100 + size * (1 if k % 2 == 0 else 0.13) * np.cos(k * np.pi / 4)) * 4, (100 + size * (1 if k % 2 == 0 else 0.13) * np.sin(k * np.pi / 4)) * 4) for k in range(8)], fill=color)


limb("glint", (200, 200), star)

# 공방의 붓 고리(8×8칸)를 날아가는 먹 검기(4×3칸)로 바꾼다. 왼쪽으로 날아가는 초승달 모양.
FRAMES = [20, 21, 23, 25, 27, 30, 33, 37, 41, 46, 51, 56]
CELL, TURN = 256, 45        # 고리에서 가장 굵은 왼쪽 아래를 앞(왼쪽)으로 돌린다
alpha = np.asarray(Image.open(FX).convert("RGBA"))[..., 3] / 255.0
OUTER, THICK, SPAN = 108, 46, np.radians(82)      # 바깥 반지름, 가운데 두께, 위아래로 벌어진 각도
yy, xx = np.mgrid[0:CELL, 0:CELL] - (CELL - 1) / 2
turn = np.arctan2(yy, -xx)                         # 0 = 앞(왼쪽)
taper = np.sqrt(np.clip(np.cos(turn / SPAN * np.pi / 2), 0, 1)) * (np.abs(turn) < SPAN)
depth = (OUTER - np.hypot(xx, yy)) / np.maximum(THICK * taper ** 1.6, 0.5)      # 0 = 바깥 날, 1 = 안쪽
sheet = np.zeros((CELL * 3, CELL * 4, 4), np.uint8)
sheet[..., :3] = (14, 12, 15)
radii = np.arange(40, 128)
for i, frame in enumerate(FRAMES):
    ring = alpha[frame // 8 * 256:frame // 8 * 256 + 256, frame % 8 * 256:frame % 8 * 256 + 256]
    ring = ndimage.gaussian_filter(ring, 0.4)
    # 붓 고리를 각도별로 펴서 획의 안팎을 찾고, 그 붓결을 초승달 두께에 맞춰 늘려 입힌다.
    angles = np.linspace(-SPAN, SPAN, 361)
    ways = np.pi - angles * 0.8 - np.radians(TURN)
    strip = ndimage.map_coordinates(ring, [127.5 + np.outer(np.sin(ways), radii), 127.5 + np.outer(np.cos(ways), radii)], order=1)
    inked = strip > 0.12
    far = np.where(inked.any(1), radii[-1] - np.argmax(inked[:, ::-1], axis=1), np.nan)
    near = np.where(inked.any(1), radii[0] + np.argmax(inked, axis=1), np.nan)
    far, near = (ndimage.gaussian_filter1d(np.where(np.isnan(v), np.nanmedian(v), v), 9) for v in (far, near))
    at = (turn + SPAN) / (2 * SPAN) * 360
    top = np.interp(at, np.arange(361), far) + 1
    low = np.interp(at, np.arange(361), near) - 1
    crescent = ndimage.map_coordinates(strip, [at, top - depth * (top - low) - radii[0]], order=1, mode="constant")
    crescent = np.clip(crescent * 1.25, 0, 1) * (depth > -0.15) * (depth < 1.1) * np.clip(taper * 6, 0, 1)
    if i < 4:                                      # 갓 나온 검기는 먹이 흠뻑 묻어 있다
        crescent = np.maximum(crescent, np.clip(np.minimum(depth * 8, (0.62 - i * 0.12 - depth) * 5), 0, 1) * (taper > 0.05))
    y, x = i // 4 * CELL, i % 4 * CELL
    sheet[y:y + CELL, x:x + CELL, 3] = crescent * 255
Image.fromarray(sheet).save(OUT / "sword_wave.png")
print("완료")
