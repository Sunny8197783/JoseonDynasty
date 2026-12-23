"""두억시니 허리의 땋은 새끼줄과 번개 모양 흰 종이를 무명 띠와 고름으로 덮어 그린다. 몸의 겉선은 바꾸지 않는다.
걷는 여덟 장은 띠의 굵기와 매듭, 늘어진 고름 두 가닥이 모두 같아야 걸을 때 허리가 깜빡이지 않는다.
다시 그리려면 먼저 git에서 덮기 전 그림을 꺼내 온다. 이름을 적으면 그 그림만 그린다(dueok_sash.py walk1 walk2)."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import interpolate, ndimage

ROOT = Path(__file__).resolve().parent.parent
BIG = 4      # 크게 그려서 줄인다
INK = (62, 57, 58)
CLOTH, SHADE, LIGHT = (146, 139, 132), (112, 106, 102), (180, 172, 161)


def hang(x, y):
    """매듭에서 엉덩이 쪽으로 늘어진 고름 두 가닥"""
    return [([(x + 14, y + 7), (x + 36, y + 25), (x + 64, y + 61)], 8, 13), ([(x, y + 12), (x + 1, y + 54), (x + 4, y + 98)], 9, 15)]


# 그림마다: 띠가 지나는 자리들과 반 너비, 매듭의 자리와 크기, 고름들(지나는 자리, 위와 아래의 반 너비)
STAND = ([(268, 364), (300, 381), (340, 385), (385, 380), (412, 370), (455, 351)], 12, (412, 370, 15, 13), hang(412, 370))
RAISED = ([(273, 366), (300, 381), (340, 385), (385, 380), (412, 370), (449, 353)], 12, (412, 370, 15, 13), hang(412, 370))
STRIDE = ([(328, 366), (350, 371), (375, 372), (408, 370), (428, 366), (468, 356)], 12, (428, 366, 15, 13), hang(428, 366))
SASHES = {
    "drift": STAND, "skid": STAND, "rise": STAND,
    "slam1": ([(222, 371), (262, 384), (310, 385), (342, 378), (361, 369), (398, 356)], 12, (361, 370, 14, 13), hang(361, 370)),
    "crouch": ([(268, 386), (300, 411), (350, 425), (400, 420), (436, 410), (462, 404), (482, 386)], 20, (436, 411, 17, 20),
               [([(455, 412), (470, 428), (476, 446)], 12, 10), ([(441, 428), (451, 478), (458, 516)], 9, 13), ([(428, 428), (419, 476), (408, 520)], 10, 17)]),
    "leap": ([(263, 352), (315, 354), (365, 350), (396, 344), (430, 340)], 13, (396, 344, 13, 13), []),
    "reel": ([(271, 351), (315, 363), (355, 377), (404, 386), (434, 380)], 13, (404, 386, 13, 13), []),
    "roar2": ([(266, 390), (300, 408), (345, 417), (390, 413), (432, 402), (453, 383)], 20, (432, 404, 19, 18),
              [([(444, 415), (468, 446), (494, 479)], 11, 18), ([(427, 418), (420, 460), (412, 503)], 12, 20)]),
    "roar3": ([(279, 405), (320, 431), (360, 439), (410, 434), (437, 422), (478, 408)], 16, (437, 424, 17, 19),
              [([(443, 440), (452, 485), (457, 527)], 10, 15), ([(431, 440), (423, 484), (413, 529)], 10, 18)]),
    "run1": ([(290, 352), (322, 381), (360, 387), (410, 368), (446, 352), (475, 346), (496, 338)], 17, (474, 348, 21, 21),
             [([(480, 368), (475, 410), (468, 444)], 11, 14), ([(459, 368), (448, 420), (436, 472)], 11, 16)]),
    "run2": ([(333, 401), (370, 387), (415, 372), (452, 354), (485, 350), (516, 362)], 12, (485, 352, 13, 13),
             [([(505, 368), (514, 403)], 7, 8), ([(482, 364), (476, 414), (456, 450), (436, 480)], 8, 11)]),
    "slam": ([(320, 378), (350, 394), (390, 396), (425, 384), (440, 377), (470, 364)], 11, (440, 377, 13, 12), []),
    "sweep1": ([(275, 393), (318, 419), (365, 422), (400, 419), (422, 409), (446, 385)], 18, (422, 410, 18, 17),
               [([(434, 418), (472, 448)], 9, 13), ([(428, 424), (440, 455), (449, 488)], 9, 11), ([(420, 424), (415, 474), (410, 527)], 11, 25)]),
    "stomp1": ([(326, 337), (357, 353), (403, 366), (458, 368)], 12, (357, 353, 15, 14), []),
    "stomp2": ([(299, 384), (344, 391), (389, 385), (412, 377), (450, 368)], 12, (412, 377, 15, 13), hang(412, 377)),
    "sweep2": ([(311, 369), (325, 380), (360, 385), (404, 380), (431, 370), (467, 354)], 12, (431, 370, 15, 13), hang(431, 370)),
    "sweep3": ([(418, 376), (428, 375), (440, 373), (449, 371)], 8, (408, 380, 12, 9), hang(408, 374)),      # 팔이 허리를 가려 매듭 아래만 보인다
    "raise": RAISED, "raise1": RAISED, "roar1": RAISED,
    "walk1": STRIDE, "walk5": STRIDE,
    "walk2": ([(327, 380), (345, 386), (366, 389), (400, 384), (426, 377), (466, 366)], 12, (426, 377, 15, 13), hang(426, 377)),
    "walk3": ([(283, 379), (303, 386), (325, 389), (360, 384), (387, 378), (430, 367)], 12, (387, 378, 15, 13), hang(387, 378)),
    "walk4": ([(337, 391), (389, 393), (422, 389), (442, 380), (486, 368)], 12, (442, 380, 15, 13), hang(442, 380)),
    "walk6": ([(322, 383), (340, 388), (358, 391), (392, 387), (421, 380), (460, 370)], 12, (421, 380, 15, 13), hang(421, 380)),
    "walk7": ([(301, 372), (320, 378), (342, 380), (375, 376), (404, 369), (446, 359)], 12, (404, 369, 15, 13), hang(404, 369)),
    "walk8": ([(337, 389), (356, 393), (380, 394), (414, 389), (441, 382), (482, 370)], 12, (441, 382, 15, 13), hang(441, 382)),
}


def curve(points, count=70):
    points = np.array(points, float)
    track, _ = interpolate.splprep(points.T, s=0, k=min(3, len(points) - 1))
    at = np.linspace(0, 1, count)
    spot, way = np.array(interpolate.splev(at, track)).T, np.array(interpolate.splev(at, track, der=1)).T
    way /= np.linalg.norm(way, axis=1, keepdims=True)
    return spot, np.stack([-way[:, 1], way[:, 0]], axis=1)


def big(points):
    return [tuple(point) for point in np.asarray(points) * BIG]


def brush(pen, points, wide, color=INK):
    """가운데가 굵고 양 끝이 뾰족한 붓선"""
    points = np.asarray(points, float)
    dense = np.linspace(0, len(points) - 1, len(points) * 9)
    points = np.stack([np.interp(dense, np.arange(len(points)), points[:, axis]) for axis in (0, 1)], axis=1)
    for i, point in enumerate(points):
        r = wide * 0.5 * BIG * np.sin(np.pi * (0.08 + 0.84 * i / (len(points) - 1))) ** 0.6
        x, y = point * BIG
        pen.ellipse([x - r, y - r, x + r, y + r], fill=color + (255,))


def strip(size, points, half, tip, folds, rng, cut_end):
    """천 한 가닥. 아래쪽에 그늘, 위쪽에 마른 붓의 빛, 길게 접힌 주름을 넣는다."""
    page = Image.new("RGBA", size, (0, 0, 0, 0))
    pen = ImageDraw.Draw(page)
    spot, side = curve(points)
    wide = np.linspace(half, tip, len(spot))[:, None] * (1 + 0.05 * np.sin(np.linspace(0, 9, len(spot))))[:, None]
    up, down = spot - side * wide, spot + side * wide
    if cut_end:
        down[-1] += (down[-1] - down[-6]) * 0.35      # 끝은 조금 비스듬히 잘렸다
    pen.polygon(big(np.concatenate([up, down[::-1]])), fill=CLOTH + (255,))
    pen.polygon(big(np.concatenate([spot + side * wide * 0.35, down[::-1]])), fill=SHADE + (255,))
    for at in folds:
        start, end = sorted(rng.integers(0, len(spot), 2)) if at == "?" else (0, len(spot))
        shift = rng.uniform(-0.7, 0.5) if at == "?" else at
        if end - start > 12:
            brush(pen, (spot + side * wide * shift)[start:end], 1.5)
    for _ in range(5):
        start = rng.integers(0, len(spot) - 24)
        brush(pen, (spot - side * wide * rng.uniform(0.35, 0.8))[start:start + rng.integers(14, 24)], 2.2, LIGHT)
    pen.line(big(up), fill=INK + (255,), width=int(3.2 * BIG), joint="curve")
    pen.line(big(down), fill=INK + (255,), width=int(3.6 * BIG), joint="curve")
    if cut_end:
        pen.line(big([up[-1], down[-1]]), fill=INK + (255,), width=int(3.2 * BIG))
    return page


def knot(size, x, y, wide, high, rng):
    page = Image.new("RGBA", size, (0, 0, 0, 0))
    pen = ImageDraw.Draw(page)
    turn = np.linspace(0, 2 * np.pi, 40)
    rough = 1 + 0.07 * np.sin(turn * 3 + 1) + 0.04 * np.sin(turn * 5)
    rim = np.stack([x + wide * rough * np.cos(turn), y + high * rough * np.sin(turn)], axis=1)
    pen.polygon(big(rim), fill=CLOTH + (255,))
    pen.polygon(big(np.concatenate([rim[2:19], [[x - wide * 0.3, y + high * 0.35], [x + wide * 0.4, y + high * 0.2]]])), fill=SHADE + (255,))
    for shift in (-0.45, 0.05, 0.5):      # 매듭으로 모이는 주름
        brush(pen, [(x + wide * (shift + 0.22 * t), y + high * (-0.72 + 1.35 * t)) for t in np.linspace(0, 1, 24)], 1.7)
    brush(pen, [(x - wide * 0.1 + wide * 0.4 * t, y - high * 0.6 + high * 0.2 * t) for t in np.linspace(0, 1, 16)], 2.4, LIGHT)
    pen.line(big(rim), fill=INK + (255,), width=int(3.4 * BIG), joint="curve")
    return page


def dress(name):
    path = ROOT / "enemy" / f"dueok_{name}.png"
    whole = Image.open(path).convert("RGBA")
    points, half, tie, tails = SASHES[name]
    size = (whole.width * BIG, whole.height * BIG)
    rng = np.random.default_rng(len(name) + 5)
    cloth = strip(size, points, half, half * 0.92, [-0.12, 0.42, "?", "?"], rng, False)
    for track, top, tip in tails:
        cloth.alpha_composite(strip(size, track, top, tip, [0.1, "?"], rng, True))
    cloth.alpha_composite(knot(size, *tie, rng))
    cloth = np.asarray(cloth.resize(whole.size, Image.LANCZOS)).astype(float)
    body = np.asarray(whole).astype(float)
    grain = ndimage.gaussian_filter(rng.normal(size=body.shape[:2]), (0.7, 2.2))
    cloth[..., :3] += (grain / grain.std() * 5.0)[..., None]
    part = cloth[..., 3:] / 255.0 * (body[..., 3:] / 255.0)
    body[..., :3] = body[..., :3] * (1 - part) + cloth[..., :3] * part
    Image.fromarray(body.clip(0, 255).astype(np.uint8), "RGBA").save(path, optimize=True)


if __name__ == "__main__":
    for asked in sys.argv[1:] or SASHES:
        dress(asked)
