"""깨달은 호랑이와 이무기의 그림을 다듬어 awaken/에 넣는다. 사용: beast_cut.py [이름 일부]
임금 호랑이는 민화처럼 머리를 키우고 이마에 王을 쓴다. 이무기는 몸을 곧게 펴서 띠 한 장으로 만들고, 게임에서 다시 굽힌다."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

import brush
from more_art import cut_out

HERE = Path(__file__).parent
OUT = HERE.parent / "awaken"
INK, FUR, GOLD = (17, 15, 18), (247, 245, 238), (206, 158, 62)
# player/tiger_*.png 한 장(높이 200)이 본 그림에서 차지하는 높이. 이것으로 크기를 맞춘다.
RUN_HIGH = 800
# 임금의 머리를 키우는 배수와, 포효할 때 머리를 치켜드는 각도
HEAD, TILT = 1.30, 9
# 머리를 두르는 선, 머리가 목에 붙은 자리, 이마의 네 귀(코 쪽 위, 뒤통수 쪽 위, 뒤통수 쪽 아래, 코 쪽 아래), 목에 맨 끈이 지나는 자리
RUNS = {
    1: ([(110, 200), (262, 200), (376, 226), (380, 300), (374, 345), (380, 388), (366, 420), (330, 442), (296, 446), (256, 420), (238, 446), (165, 446), (110, 380)],
        (350, 350), [(212, 246), (290, 236), (298, 278), (222, 288)], [(396, 262), (412, 330), (400, 400), (352, 456), (256, 474)]),
    2: ([(85, 420), (140, 430), (163, 346), (200, 346), (230, 378), (262, 370), (297, 392), (302, 440), (320, 480), (324, 530), (306, 584), (270, 602), (225, 592), (200, 590), (165, 612), (118, 592), (85, 540)],
        (300, 490), [(158, 398), (222, 388), (220, 454), (150, 462)], [(322, 350), (342, 430), (344, 520), (316, 600), (250, 630)]),
    3: ([(60, 440), (150, 440), (158, 366), (186, 366), (214, 394), (262, 374), (294, 398), (298, 460), (318, 520), (322, 570), (302, 604), (260, 614), (214, 602), (190, 642), (138, 628), (60, 590)],
        (296, 506), [(152, 414), (218, 402), (218, 470), (142, 480)], [(312, 388), (336, 470), (338, 556), (314, 616), (260, 640)]),
    4: ([(90, 330), (150, 250), (222, 202), (272, 202), (378, 228), (380, 300), (364, 350), (364, 400), (342, 432), (300, 454), (262, 442), (210, 472), (145, 468), (90, 420)],
        (340, 356), [(186, 262), (266, 246), (276, 288), (196, 302)], [(400, 276), (412, 340), (396, 420), (348, 474), (254, 484)]),
}
ROAR = ([(140, 390), (215, 360), (262, 313), (300, 313), (325, 334), (370, 340), (394, 340), (401, 390), (396, 440), (391, 490), (371, 530), (320, 540), (288, 522), (276, 544), (228, 540), (198, 470), (140, 460)],
        (366, 436), [(252, 354), (326, 342), (334, 382), (262, 392)])
SITTING = [(424, 206), (442, 290), (432, 372), (384, 432), (314, 462)]
LEAPS = {"_m_tiger_pounce_2": [(428, 352), (450, 430), (440, 500), (394, 562), (296, 568)], "_m_tiger_pounce_1": [(398, 344), (432, 420), (426, 482), (380, 540), (286, 548)]}


def region(shape, spots, soft=3):
    """점들로 두른 안쪽을 1로, 가장자리는 부드럽게"""
    page = Image.new("L", (shape[1], shape[0]))
    ImageDraw.Draw(page).polygon(spots, fill=255)
    return np.asarray(page.filter(ImageFilter.GaussianBlur(soft))).astype(float) / 255


def bare(name):
    """바탕을 지운다. 얼굴 쪽은 수염 사이에 흰 바탕이 끼지 않게 바싹 지운다."""
    page = np.asarray(cut_out(name)).copy()
    head = np.asarray(cut_out(name, 2)).copy()
    thin = ndimage.binary_opening(head[..., 3] > 110, iterations=5)
    head[~ndimage.binary_dilation(thin, iterations=8)] = 0
    page[:, :330] = head[:, :330]
    return page.astype(float)


def over(low, high):
    """high를 low 위에 얹는다(둘 다 0~255 RGBA)."""
    a, b = high[..., 3:] / 255, low[..., 3:] / 255
    whole = a + b * (1 - a)
    color = (high[..., :3] * a + low[..., :3] * b * (1 - a)) / np.maximum(whole, 1e-3)
    return np.dstack([color, whole * 255])


def grow(page, times, pivot, turn=0.0, shift=(0, 0)):
    """pivot을 붙잡고 times배 키우고 turn(라디안)만큼 돌린다."""
    c, s = np.cos(turn), np.sin(turn)
    back = np.array([[c, s], [-s, c]]) / times      # (y, x)로 거꾸로 찾아간다
    here = np.array([pivot[1] + shift[1], pivot[0] + shift[0]])
    offset = np.array([pivot[1], pivot[0]]) - back @ here
    solid = page.copy()
    solid[..., :3] *= page[..., 3:] / 255
    out = np.stack([ndimage.affine_transform(solid[..., k], back, offset, order=1) for k in range(4)], axis=2)
    out[..., :3] /= np.maximum(out[..., 3:] / 255, 1e-3)
    return out.clip(0, 255)


def king_mark(page, quad, seed):
    """이마의 줄무늬를 지우고 붓으로 王을 쓴다. quad는 글자가 놓일 네 귀"""
    quad = np.array(quad, dtype=float)
    middle = quad.mean(axis=0)
    spot = lambda u, v: (quad[0] * (1 - u) + quad[1] * u) * (1 - v) + (quad[3] * (1 - u) + quad[2] * u) * v
    clean = region(page.shape, [tuple(middle + (p - middle) * 1.16) for p in quad], 5)[..., None] * (page[..., 3:] > 200)
    page[..., :3] = page[..., :3] * (1 - clean) + np.array(FUR) * clean
    fine = 4
    sheet = Image.new("L", (page.shape[1] * fine, page.shape[0] * fine))
    pen = ImageDraw.Draw(sheet)
    dice = np.random.default_rng(seed)
    side = np.hypot(*(quad[1] - quad[0]))
    for a, b, fat in (((0.10, 0.05), (0.92, 0.02), 0.105), ((0.16, 0.49), (0.86, 0.47), 0.10), ((0.0, 0.97), (1.0, 0.93), 0.125), ((0.50, 0.06), (0.50, 0.92), 0.105)):
        t = np.linspace(0, 1, 60)
        wide = side * fat * (0.80 + 0.45 * np.exp(-(t / 0.13) ** 2) + 0.30 * np.exp(-((t - 0.95) / 0.12) ** 2)) * (1 + 0.05 * ndimage.gaussian_filter1d(dice.normal(size=60), 5) * 4)
        for k in range(60):
            x, y = spot(a[0] + (b[0] - a[0]) * t[k], a[1] + (b[1] - a[1]) * t[k]) * fine
            r = wide[k] * fine / 2
            pen.ellipse((x - r, y - r, x + r, y + r), fill=255)
    ink = np.asarray(sheet.resize((page.shape[1], page.shape[0]), Image.LANCZOS)).astype(float)[..., None] / 255 * (page[..., 3:] / 255)
    page[..., :3] = page[..., :3] * (1 - ink) + np.array(INK) * ink
    return page


def crowned(page, head, pivot, quad, seed, turn=0.0, shift=(0, 0)):
    """머리만 떼어 王을 쓰고 키워서 다시 얹는다."""
    part = region(page.shape, head, 2.0)
    top = king_mark(page.copy(), quad, seed)
    top[..., 3] *= part
    body = page.copy()
    body[..., 3] *= 1 - region(page.shape, head, 0.8) * (np.arange(page.shape[1])[None] < pivot[0] - 30)
    return over(body, grow(top, HEAD, pivot, turn, shift))


def roar():
    """버티고 선 몸에, 갈기가 없는 머리와 어깨를 얹는다."""
    body, front = bare("_m_tiger_roar_2"), np.roll(bare("_m_tiger_pounce_2"), (-10, -25), axis=(0, 1))
    top = [(0, 0), (560, 0), (560, 396), (520, 470), (500, 520), (430, 556), (270, 566), (0, 566)]
    body[..., 3] *= 1 - region(body.shape, top, 1)
    front[..., 3] *= region(body.shape, top, 7)
    return over(body, front)


def king():
    """임금 호랑이: 달리는 네 장과 포효 한 장. 다섯 장의 크기와 발 높이가 같다."""
    pages = []
    for n, (head, pivot, quad, _) in RUNS.items():
        page = bare(f"m_tiger_run{n}")
        if n == 4:      # 앞발 하나가 잘려 나가고 남은 부스러기
            page[..., 3] *= 1 - region(page.shape, [(0, 470), (118, 470), (150, 560), (118, 640), (0, 640)], 1)
        pages.append(crowned(page, head, pivot, quad, 70 + n))
    pages.append(crowned(roar(), *ROAR, 76, np.radians(TILT)))
    return dict(zip([f"king_{n}" for n in RUNS] + ["king_roar"], pages))


def cord(page, spots):
    """산신이 매어 준 노란 끈과 작은 방울. 주인공의 편임을 색으로 알린다."""
    fine = 3
    size = (page.shape[1] * fine, page.shape[0] * fine)
    t = np.linspace(0, len(spots) - 1, 240)
    line = np.stack([ndimage.map_coordinates(np.array(spots, dtype=float)[:, k], [t], order=3, mode="nearest") for k in (0, 1)], axis=1)
    layers = []
    for grow_by in (6.5, 0.0):
        sheet = Image.new("L", size)
        pen = ImageDraw.Draw(sheet)
        for i, (x, y) in enumerate(line):
            r = (8.5 + 1.6 * np.sin(i * 0.33) + grow_by) * fine
            pen.ellipse((x * fine - r, y * fine - r, x * fine + r, y * fine + r), fill=255)
        layers.append(np.asarray(sheet.resize((page.shape[1], page.shape[0]), Image.LANCZOS)).astype(float) / 255 * page[..., 3] / 255)
    x, y = line[212] + (4, 20)
    for k, r in enumerate((25, 18)):      # 방울은 끈 앞에 매달려 몸 밖으로 조금 나와도 된다
        yy, xx = np.mgrid[0:page.shape[0], 0:page.shape[1]]
        layers[k] = np.maximum(layers[k], np.clip(r - np.hypot(xx - x, yy - y), 0, 1))
    slit = np.clip(3.2 - np.hypot(np.maximum(np.abs(xx - x) - 8, 0), yy - y - 5), 0, 1)
    page = over(page, np.dstack([np.broadcast_to(np.array(INK, dtype=float), page.shape[:2] + (3,)), layers[0] * 255]))
    page = over(page, np.dstack([np.broadcast_to(np.array(GOLD, dtype=float), page.shape[:2] + (3,)), layers[1] * 255]))
    return over(page, np.dstack([np.broadcast_to(np.array(INK, dtype=float), page.shape[:2] + (3,)), slit * 255]))


def scaled(page, times):
    """다른 자세와 얼굴 크기가 같아지게 키운다."""
    return grow(page, times, (512, 512))


def guardian():
    """산신 호랑이: 달리는 네 장, 앉은 한 장, 덮치는 두 장"""
    pages = {}
    for n, (_, _, _, neck) in RUNS.items():
        page = bare(f"m_tiger_run{n}")
        if n == 4:
            page[..., 3] *= 1 - region(page.shape, [(0, 470), (118, 470), (150, 560), (118, 640), (0, 640)], 1)
        pages[f"guard_{n}"] = cord(page, neck)
    pages["guard_sit"] = scaled(cord(bare("_m_tiger_sit_2"), SITTING), 1.10)
    for k, (name, neck) in enumerate(LEAPS.items(), 1):
        pages[f"guard_leap_{k}"] = cord(bare(name), neck)
    return pages


def hairs(shape, long, seed, mode="wrap"):
    """가로로 길게 누운 붓털 결"""
    grain = ndimage.gaussian_filter(np.random.default_rng(seed).normal(size=shape), (1.0, long), mode=mode)
    return grain / grain.std()


def roar_wave(high=660, far=400):
    """포효의 물결 한 줄. 왼쪽 가운데에서 오른쪽으로 부채꼴로 번지는 붓획이고, 양 끝은 마른 붓으로 풀린다."""
    wide = 440
    yy, xx = np.mgrid[0:high, 0:wide]
    x, y = xx.astype(float), yy - high / 2
    r, turn = np.hypot(x, y), np.arctan2(y, x)
    t = np.clip(np.abs(turn) / 0.92, 0, 1)
    grain = hairs((96, 700), 60, 5)
    row = np.clip((r - far * 0.80) / (far * 0.26) * 95, 0, 95)
    hair = ndimage.map_coordinates(grain, [row, (turn / 0.92 + 1) * 349], order=1)
    half = far * 0.075 * (1 - t ** 2.2) + 3
    edge = half - np.abs(r - far * 0.93 + 7 * np.sin(turn * 5))
    body = np.clip((edge / 5 + 0.9 * hair + 0.7 - 2.6 * np.clip(t - 0.45, 0, 1)) * 0.9, 0, 1) * (edge > -10)
    thin = np.clip(2.6 - np.abs(r - far * 0.80 - 5 * np.sin(turn * 4 + 1)), 0, 1) * np.clip(1.1 - 1.5 * t + 0.4 * hair, 0, 1) * 0.8
    alpha = np.maximum(body, thin) * (np.abs(turn) < 0.95)
    return Image.fromarray(np.dstack([np.broadcast_to(np.array(INK, dtype=float), alpha.shape + (3,)), alpha * 255]).astype("uint8"), "RGBA")


def road(wide=1400, high=200):
    """바닥에 죽 그은 먹길. 큰 붓이 끌고 간 자국이라, 가운데는 먹이 차 있고 가장자리로 갈수록 붓털 결이 갈라져 종이가 비친다.
    고인 먹물(player/ink_pool.png)처럼 주인공의 노란빛이 가늘게 어린다. 좌우로 끝없이 이어진다."""
    dice = np.random.default_rng(23)
    v = np.linspace(-1, 1, high)[:, None]
    grain = lambda tall, long: (lambda n: n / n.std())(ndimage.gaussian_filter(dice.normal(size=(high, wide)), (tall, long), mode=("nearest", "wrap")))
    wave = lambda soft: (lambda n: n / n.std())(ndimage.gaussian_filter1d(dice.normal(size=wide), soft, mode="wrap"))
    hair, clump = grain(1.0, 90), grain(4.0, 170)
    out = np.abs(v + 0.03 * wave(120)[None])
    full = 2.5 - 6.0 * np.clip(out - 0.36, 0, 1) - 60 * np.clip(out - 0.93, 0, 1)      # 가운데는 꽉 차고, 0.36 바깥부터 갈라진다
    alpha = np.clip((full + 1.45 * hair + 0.75 * clump) * 1.5, 0, 1) * 0.97
    gold = np.zeros((high, wide))
    for at, much in ((-0.27, 0.7), (0.16, 0.9)):
        middle = at + 0.05 * wave(150)
        fat = np.clip(wave(120) + 0.1, 0, 1.3) * 2.2
        gold = np.maximum(gold, np.clip(fat[None] - np.abs(v - middle[None]) * high / 2, 0, 1) * much * (fat[None] > 0.15))
    deep = np.array([22.0, 19, 23]) + 5 * np.clip(grain(3.0, 120), -1, 2)[..., None]
    color = deep * (1 - gold[..., None] * 0.75) + np.array([222.0, 170, 66]) * gold[..., None] * 0.75
    return Image.fromarray(np.dstack([color, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")


def claws(side=240):
    """산신 호랑이가 할퀸 자국. 나란한 붓획 셋이고, 검은 귀신 위에서도 보이게 종이빛 테를 두른다."""
    fine = 3
    sheet = Image.new("L", (side * fine, side * fine))
    pen = ImageDraw.Draw(sheet)
    dice = np.random.default_rng(31)
    for k, (x, y, long, fat) in enumerate(((58, 30, 150, 12), (98, 14, 200, 15), (146, 28, 172, 13))):
        t = np.linspace(0, 1, 300)
        wide = fat * np.sin(np.pi * t ** 0.62) ** 0.8 * (1 + 0.10 * ndimage.gaussian_filter1d(dice.normal(size=300), 9) * 3)
        xs, ys = x + 46 * t ** 1.5 - 26 * np.sin(np.pi * t), y + long * t
        for a, b, w in zip(xs, ys, wide):
            pen.ellipse(((a - w / 2) * fine, (b - w / 2) * fine, (a + w / 2) * fine, (b + w / 2) * fine), fill=255)
    ink = np.asarray(sheet.resize((side, side), Image.LANCZOS)).astype(float) / 255
    rim = np.clip(ndimage.gaussian_filter((ndimage.distance_transform_edt(ink < 0.5) < 3.6).astype(float), 0.7) * 1.3, 0, 1)
    color = np.array(INK, dtype=float) * ink[..., None] + np.array(FUR, dtype=float) * (1 - ink[..., None])
    return Image.fromarray(np.dstack([color, np.maximum(ink, rim) * 255]).clip(0, 255).astype("uint8"), "RGBA")


def framed(pages, tall):
    """여러 장의 몸통 한가운데와 발바닥 높이를 맞추고, 같은 배수로 줄여 같은 크기로 자른다. 발바닥이 그림의 맨 아래에서 조금 위에 온다."""
    done = {}
    for name, page in pages.items():
        picture = brush.outline(Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA"), 5, 12)
        solid = np.asarray(picture)[..., 3] > 110
        core = np.nonzero(ndimage.binary_opening(solid, iterations=46))
        sheet = Image.new("RGBA", (1500, 1100))
        sheet.paste(picture, (750 - int(core[1].mean()), 1000 - int(np.nonzero(solid)[0].max())))
        done[name] = sheet
    boxes = [p.getbbox() for p in done.values()]
    half, top = max(max(750 - b[0], b[2] - 750) for b in boxes), min(b[1] for b in boxes)
    share = tall / RUN_HIGH
    for name, sheet in done.items():
        cut = sheet.crop((750 - half, top, 750 + half, 1006))
        done[name] = cut.convert("RGBa").resize((round(cut.width * share), round(cut.height * share)), Image.LANCZOS).convert("RGBA")
    return done


# 이무기 몸의 한가운데를 머리 쪽부터 짚은 자리와 그 자리의 반 너비. 배는 머리가 보는 쪽(왼쪽)이다.
SPINE = [(470, 158, 46), (497, 166, 52), (538, 196, 58), (560, 246, 58), (552, 300, 56), (525, 350, 57), (511, 400, 60), (520, 450, 64), (546, 500, 66), (565, 550, 62), (569, 600, 62), (559, 650, 64), (536, 695, 66)]
NECK = [(330, 60), (470, 60), (540, 112), (520, 150), (500, 214), (470, 226), (400, 320), (290, 320), (290, 180)]
BODY = (900, 150)


def smooth(points, count):
    points = np.array(points, dtype=float)
    far = np.r_[0, np.cumsum(np.hypot(*np.diff(points[:, :2], axis=0).T))]
    fine = np.linspace(0, len(points) - 1, 900)
    line = np.stack([ndimage.map_coordinates(points[:, k], [fine], order=3, mode="nearest") for k in range(points.shape[1])], axis=1)
    far = np.r_[0, np.cumsum(np.hypot(*np.diff(line[:, :2], axis=0).T))]
    return np.stack([np.interp(np.linspace(0, far[-1], count), far, line[:, k]) for k in range(points.shape[1])], axis=1)


def ink_only(page):
    """흰 바탕을 뺀 먹. 비늘의 회색은 뒤가 비치지 않게 채운다."""
    light = np.asarray(page.convert("L")).astype(float)
    solid = ndimage.binary_fill_holes(ndimage.binary_closing(light < 205, iterations=2))
    solid = ndimage.binary_opening(solid, iterations=1)
    alpha = np.clip(ndimage.gaussian_filter(solid.astype(float), 0.8) * 2 - 0.7, 0, 1)
    tone = light[..., None] / 255
    color = np.array(INK) * (1 - tone) + np.array([238.0, 231, 214]) * tone
    return np.dstack([color, alpha * 255])


def whisker(shape, spots, fat):
    line = smooth(spots, 160)
    sheet = Image.new("L", (shape[1] * 3, shape[0] * 3))
    pen = ImageDraw.Draw(sheet)
    for i, (x, y) in enumerate(line):
        r = fat * (1 - i / 160) ** 0.7 * 1.5
        pen.ellipse((x * 3 - r, y * 3 - r, x * 3 + r, y * 3 + r), fill=255)
    much = np.asarray(sheet.resize((shape[1], shape[0]), Image.LANCZOS)).astype(float)
    return np.dstack([np.broadcast_to(np.array(INK, dtype=float), shape[:2] + (3,)), much])


def imugi():
    """이무기: 곧게 편 몸통 한 장(왼쪽 끝이 목, 아래가 배)과 머리 한 장"""
    page = ink_only(Image.open(HERE / "_m_imugi_2.png"))
    wide, high = BODY
    line = smooth(SPINE, wide)
    way = np.gradient(line[:, :2], axis=0)
    way = ndimage.gaussian_filter1d(way, 14, axis=0, mode="nearest")
    way /= np.hypot(*way.T)[:, None]
    side = np.stack([-way[:, 1], way[:, 0]], axis=1)      # 머리에서 꼬리로 갈 때 배가 있는 쪽
    v = np.linspace(-1.06, 1.06, high)[:, None]
    xs = line[:, 0][None] + side[:, 0][None] * line[:, 2][None] * v
    ys = line[:, 1][None] + side[:, 1][None] * line[:, 2][None] * v
    solid = page.copy()
    solid[..., :3] *= page[..., 3:] / 255
    strip = np.stack([ndimage.map_coordinates(solid[..., k], [ys, xs], order=1) for k in range(4)], axis=2)
    strip[..., :3] /= np.maximum(strip[..., 3:] / 255, 1e-3)
    head = page.copy()
    head[..., 3] *= region(page.shape, NECK, 2)
    for spots, fat in (([(322, 206), (288, 226), (276, 270), (292, 318), (284, 352)], 7.5), ([(340, 184), (306, 178), (280, 196), (264, 236)], 5.5)):      # 뿔은 없고 수염만 있다
        head = over(head, whisker(page.shape, spots, fat))
    return {"imugi_body": Image.fromarray(strip.clip(0, 255).astype("uint8"), "RGBA"), "imugi_head": Image.fromarray(head.clip(0, 255).astype("uint8"), "RGBA").crop((250, 60, 560, 360))}


if __name__ == "__main__":
    want = sys.argv[1] if len(sys.argv) > 1 else ""
    for kind, make, tall in (("king", king, 400), ("guard", guardian, 300)):
        if want in kind:
            for name, picture in framed(make(), tall).items():
                picture.save(OUT / f"{name}.png")
                print(name, picture.size)
    inks = {}
    if want in "imugi":
        inks |= imugi()
    if want in "roar_wave":
        inks["roar_wave"] = roar_wave()
    if want in "claws":
        inks["claws"] = claws()
    if want in "road":
        inks["road"] = road()
    for name, picture in inks.items():
        picture.save(OUT / f"{name}.png")
        print(name, picture.size)
