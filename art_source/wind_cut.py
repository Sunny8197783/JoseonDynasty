"""부채와 장승의 깨달음에 쓰는 그림(awaken/whirl_*.png, wind_line.png, wind_veil.png, wind_curl.png, root_claw_*.png, root_line.png, rift.png, husband.png, wife.png)을 만든다.
사용: wind_cut.py [이름 일부]. 뽑은 본(_m_whirl_*, _m_root_claw_*)은 다듬고, 나머지는 붓으로 그린다."""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage
from scipy.spatial import cKDTree

import brush
import tone
from paper_cut import INK, PAPER, ROOT, art, fit, on_paper, picked, soft

GOLD = tuple(int(v) for v in tone.YELLOW) + (255,)
BLACK = tuple(int(v) for v in INK) + (255,)
TAU = 2 * np.pi


def inked(alpha, color=INK):
    """짙기(0~1)만 있는 그림에 먹색을 입힌다."""
    return Image.fromarray(np.dstack([np.broadcast_to(color, alpha.shape + (3,)), alpha.clip(0, 1) * 255]).astype("uint8"), "RGBA")


def curled(line, width, tail=0.34):
    """말린 끝까지 먹이 남게, 끝에서 거꾸로 한 번 더 긋는다."""
    back = np.asarray(line)[::-1]
    return [(line, width), (back[:round(len(back) * (1 - tail))], width * 0.40)]


def strokes(wide, high, lines, seed):
    """(점들, 굵기)로 적은 붓획들을 그린다. 붓털이 갈라지고 끝이 마른다."""
    rng = np.random.default_rng(seed)
    sheet = Image.new("L", (wide * brush.FINE, high * brush.FINE))
    pen = ImageDraw.Draw(sheet)
    for line, width in lines:
        line = np.asarray(line, dtype=float)
        way = np.gradient(line, axis=0)
        out = np.stack([way[:, 1], -way[:, 0]], axis=1) / np.maximum(np.hypot(*way.T), 1e-6)[:, None]
        brush.sweep(pen, line, out, width, 0.0, rng)
    return np.asarray(sheet.resize((wide, high), Image.LANCZOS)) / 255.0


# --- 돌개바람 ---

def whirl(index, wide=300, high=330):
    """먹 회오리 한 장. 흩날리는 잎은 지우고, 세 장의 밑동과 키를 맞추고, 내려다본 화면에 맞게 납작하게 누른다."""
    page = np.asarray(on_paper(picked(f"whirl_{index}"))).astype(float)
    parts, _ = ndimage.label(ndimage.binary_dilation(page[..., 3] > 60, iterations=3))
    sizes = np.bincount(parts.ravel())
    sizes[0] = 0
    page[..., 3] *= ndimage.gaussian_filter(np.isin(parts, np.nonzero(sizes > 0.06 * sizes.max())[0]).astype(float), 1.5)
    ys, xs = np.nonzero(page[..., 3] > 90)
    foot = xs[ys > ys.max() - 40].mean()
    half = max(foot - xs.min(), xs.max() - foot)
    body = Image.fromarray(page.astype("uint8"), "RGBA").crop((round(foot - half), ys.min(), round(foot + half), ys.max() + 1))
    done = np.asarray(body.resize((wide, high), Image.LANCZOS)).astype(float)
    done[..., 3] *= 0.94 - 0.16 * soft((high, wide), (3, 50)).clip(0, 2) / 2      # 붓이 덜 묻은 곳
    return Image.fromarray(done.clip(0, 255).astype("uint8"), "RGBA")


def curl_path(start, end, radius, up, rounds=1.35, wave=0.0):
    """굽이치며 가다가 끝에서 말리는 바람 한 줄(부채 바람 gust.png와 같은 모양)"""
    start, end = np.array(start, float), np.array(end, float)
    t = np.linspace(0, 1, 90)[:, None]
    body = start + (end - start) * t + np.array([0, up * 9.0]) * np.sin(np.pi * t) + np.array([0, wave]) * np.sin(TAU * 1.15 * t) * (1 - t)
    turn = np.linspace(0, rounds * TAU, 110)
    far = radius * (1 - 0.80 * turn / turn[-1])
    hub = end + np.array([0, -up * radius])
    tip = hub + np.stack([np.sin(turn) * far, up * np.cos(turn) * far], axis=1)
    return np.concatenate([body[:-1], tip])


def wind_line(wide=640, high=124):
    """바람벽의 붓선 네 가지를 위아래로 쌓은 것. 오른쪽 끝이 말린다. 크게 말린 것과 가는 것을 섞는다."""
    rows = [
        (((14, 84), (548, 96), 44, 1, 1.45, 8), 31),
        (((120, 40), (590, 30), 26, -1, 1.25, -8), 17),
        (((40, 38), (560, 26), 38, -1, 1.40, -7), 25),
        (((210, 74), (612, 78), 15, 1, 1.15, 7), 10),
    ]
    page = np.zeros((high * 4, wide))
    for i, (path, width) in enumerate(rows):
        # 붓은 꼬리에서 가늘게 들어가 가운데가 굵고 말린 끝에서 다시 가늘어진다
        page[high * i:high * (i + 1)] = strokes(wide, high, curled(curl_path(*path), width), 11 + i)
    fade = np.clip(np.arange(wide) / 230.0, 0, 1) ** 0.8
    return inked(page * fade * 0.96)


def wind_veil(wide=460, high=460):
    """바람벽의 몸. 넓적한 붓으로 한 번에 쓸어낸 듯 앞이 짙고 뒤로 갈수록 붓털 사이가 비친다. 가운데가 앞으로 불룩하다."""
    rng = np.random.default_rng(8)
    page = np.zeros((high, wide))
    for layer, (many, thick, long, dark) in enumerate(((19, 40, 300, 0.36), (24, 17, 390, 0.42), (30, 7, 250, 0.60))):
        lines = []
        for i in range(many):
            across = (i + 0.5 + rng.uniform(-0.3, 0.3)) / many * 2 - 1
            y = high / 2 + across * (high / 2 - 26)
            front = wide - 34 - 70 * across ** 2 + rng.uniform(-9, 5)
            t = np.linspace(0, 1, 60)
            reach = long * rng.uniform(0.55, 1.0) * (1 - 0.3 * across ** 2)
            lines.append((np.stack([front - reach * t, y + 5 * np.sin(t * 5 + rng.uniform(0, 6)) * t], axis=1), thick * rng.uniform(0.75, 1.15)))
        page = 1 - (1 - page) * (1 - strokes(wide, high, lines, 31 + layer) * dark)
    return inked(page * np.clip(np.arange(wide) / 60.0, 0, 1))


def wind_curl(side=420):
    """회오리 아래에서 도는 바람. 부채 바람과 같은 말린 붓선 셋이 가운데를 감싸고 돈다."""
    lines = []
    for i in range(3):
        for out, width, long, start in ((0.90, 19, 1.75, 0.0), (0.63, 11, 1.35, 0.75)):
            turn = np.linspace(0, long, 90)
            far = side * 0.5 * (out - 0.10 * turn / long)
            spin = TAU * i / 3 + start + turn
            body = side / 2 + np.stack([np.cos(spin) * far, np.sin(spin) * far], axis=1)
            ahead = body[-1] - body[-2]
            ahead /= np.hypot(*ahead)
            inward = np.array([-ahead[1], ahead[0]])
            radius = side * 0.052 * (width / 19) ** 0.5
            bend = np.linspace(0, 1.25 * TAU, 80)[1:]
            r = radius * (1 - 0.78 * bend / bend[-1])
            hub = body[-1] + inward * radius
            tip = hub + np.outer(np.sin(bend) * r, ahead) - np.outer(np.cos(bend) * r, inward)
            lines += curled(np.concatenate([body, tip]), width)
    return inked(strokes(side, side, lines, 5))


# --- 뿌리내린 장승 ---

def laid(page, spine, curve, wide, high, thin, knuckle=9, fine=3):
    """page의 등뼈(spine)를 따라 놓인 것을 새 곡선(curve)을 따라 다시 놓는다. 뿌리를 손가락처럼 굽히는 데 쓴다. thin은 굵기를 줄이는 비율, knuckle이 작을수록 마디가 각진다"""
    wide, high, thin = wide * fine, high * fine, thin / fine
    curve = np.array(curve, float) * fine

    def even(points, many, round_off=20):
        points = np.array(points, float)
        t = np.linspace(0, 1, len(points))
        smooth = np.stack([np.interp(np.linspace(0, 1, 400), t, points[:, k]) for k in (0, 1)], axis=1)
        smooth = np.stack([ndimage.gaussian_filter1d(smooth[:, k], round_off, mode="nearest") for k in (0, 1)], axis=1)
        smooth[0], smooth[-1] = points[0], points[-1]
        far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(smooth, axis=0).T))])
        at = np.linspace(0, far[-1], many)
        line = np.stack([np.interp(at, far, smooth[:, k]) for k in (0, 1)], axis=1)
        way = np.gradient(line, axis=0)
        way /= np.hypot(*way.T)[:, None]
        return line, np.stack([-way[:, 1], way[:, 0]], axis=1)
    old, old_side = even(spine, 1500)
    new, new_side = even(curve, 1500, knuckle)
    yy, xx = np.mgrid[0:high, 0:wide]
    spots = np.stack([xx.ravel(), yy.ravel()], axis=1).astype(float)
    _, near = cKDTree(new).query(spots)
    off = ((spots - new[near]) * new_side[near]).sum(axis=1)
    along = ((spots - new[near]) * np.stack([new_side[near][:, 1], -new_side[near][:, 0]], axis=1)).sum(axis=1)
    source = old[near] + old_side[near] * (off * thin)[:, None]
    keep = (np.abs(off) * thin < np.interp(near, [0, 260, 1500], [66, 84, 92])) & (np.abs(along) < 3)      # 밑동에서 퍼진 뿌리는 잘라 낸다
    page = np.asarray(page).astype(float)
    done = np.stack([ndimage.map_coordinates(page[..., k], [source[:, 1], source[:, 0]], order=1, mode="constant") for k in range(4)], axis=1)
    done[:, 3] *= keep
    done = done.reshape(high, wide, 4)
    share = np.maximum(ndimage.uniform_filter(done[..., 3:], (fine, fine, 1)), 1.0)
    done[..., :3] = ndimage.uniform_filter(done[..., :3] * done[..., 3:], (fine, fine, 1)) / share
    done[..., 3:] = ndimage.uniform_filter(done[..., 3:], (fine, fine, 1))
    return Image.fromarray(done[fine // 2::fine, fine // 2::fine].clip(0, 255).astype("uint8"), "RGBA")


def bark(index, wipes, knots):
    """뽑은 뿌리에서 곁가지를 지우고 눈알처럼 보이는 옹이를 껍질로 덮은 것. 속은 비치지 않는다."""
    picture = picked(f"root_claw_{index}")
    pen = ImageDraw.Draw(picture)
    for box in wipes:
        pen.polygon(box, fill="white")
    for (x, y, size), (fx, fy) in knots:
        patch = picture.crop((fx - size, fy - size, fx + size, fy + size))
        spot = Image.new("L", patch.size)
        ImageDraw.Draw(spot).ellipse((2, 2, size * 2 - 2, size * 2 - 2), fill=255)
        picture.paste(patch, (x - size, y - size), Image.fromarray(ndimage.gaussian_filter(np.asarray(spot).astype(float), 5).astype("uint8")))
    for out, line in RIMS[index]:      # 덮은 자리의 겉선을 다시 긋는다
        pen.polygon([*line, (out, line[-1][1]), (out, line[0][1])], fill="white")
        pen.line(line, fill="black", width=11, joint="curve")
    page = np.asarray(tone.keep(picture)).astype(float)
    dark = np.asarray(picture.convert("L")) < 236
    solid = ndimage.binary_fill_holes(ndimage.binary_closing(dark, iterations=3))
    solid[:, :] &= ndimage.binary_opening(solid, iterations=2)
    page[..., :3] = page[..., :3] * 0.66 + INK * 0.34      # 장승의 검은 나무와 한 몸으로 보이게 조금 어둡게
    page[..., 3] = ndimage.gaussian_filter(solid.astype(float), 1.0) * 255
    return Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA")


CLAWS = {
    1: ([[(120, 360), (120, 262), (300, 256), (352, 224), (376, 250), (330, 372)]], [((630, 497, 34), (590, 420)), ((488, 720, 26), (520, 650))],
        [(520, 850), (512, 740), (556, 620), (598, 470), (590, 340), (500, 250), (400, 222), (330, 140), (228, 54)]),
    2: ([[(120, 520), (120, 372), (226, 372), (300, 284), (334, 306), (260, 420), (240, 520)]], [((655, 565, 44), (606, 640))],
        [(606, 850), (606, 740), (622, 600), (590, 480), (500, 376), (400, 308), (300, 256), (150, 180)]),
    3: ([[(230, 380), (230, 300), (262, 252), (284, 262), (290, 330)]], [((505, 636, 34), (520, 560)), ((562, 604, 26), (540, 700))],
        [(536, 850), (536, 740), (524, 620), (470, 470), (400, 330), (300, 238), (190, 160), (92, 70)]),
}
## 옹이를 덮은 자리의 (바깥쪽 x, 겉선)
RIMS = {
    1: [(690, [(627, 455), (629, 480), (624, 505), (614, 530), (602, 556)])],
    2: [(740, [(660, 488), (678, 520), (684, 555), (682, 590), (674, 625), (668, 655)])],
    3: [(430, [(474, 560), (480, 590), (482, 630), (487, 672)]), (640, [(544, 555), (560, 585), (568, 620), (569, 664)])],
}
## 손가락처럼 굽은 새 모양: 한 밑동에서 바깥으로 벌어져 나가다가, 마디에서 꺾여 뾰족한 끝이 안쪽을 향한다. 좌우로 놓으면 오므린 손아귀가 된다.
BENDS = {
    1: [(160, 254), (112, 240), (58, 212), (26, 162), (28, 106), (60, 64), (100, 52), (130, 78)],
    2: [(160, 254), (118, 242), (74, 220), (46, 182), (48, 138), (78, 106), (112, 100), (136, 124)],
    3: [(160, 254), (124, 236), (96, 200), (84, 152), (98, 104), (128, 70), (160, 72)],
}


def root_claw(index):
    """땅에서 솟아 안쪽으로 굽은 뿌리 하나. 왼쪽 손가락으로 쓰고, 뒤집으면 오른쪽이 된다."""
    wipes, knots, spine = CLAWS[index]
    page = laid(bark(index, wipes, knots), spine, BENDS[index], 200, 250, {1: 2.9, 2: 3.0, 3: 3.4}[index])
    body = np.asarray(page).astype(float).copy()
    body[..., 3] *= np.clip((240 - np.arange(250)) / 14.0, 0, 1)[:, None]
    return Image.fromarray(body.clip(0, 255).astype("uint8"), "RGBA").resize((144, 180), Image.LANCZOS)      # 화면에서 많이 줄지 않게


def root_line(wide=560, high=72):
    """장승의 발에서 뻗어 가는 뿌리 한 가닥. 왼쪽이 장승 쪽이다. 마디가 지고 잔뿌리가 갈라진다."""
    x = np.arange(wide)
    t = x / wide
    middle = high / 2 + 7 * np.sin(t * 15 + 0.6) + 4 * np.sin(t * 37)
    half = (17 * (1 - t) ** 0.7 + 4) * (1 + 0.16 * np.sin(t * 58) + 0.10 * soft((wide,), 5))
    yy = np.arange(high)[:, None] - middle[None]
    edge = half[None] + 1.4 * soft((high, wide), (1.4, 9)) - np.abs(yy)
    body = np.clip(edge / 1.6, 0, 1)
    shade = np.clip(edge / 5.5, 0, 1) * np.clip(0.55 - yy / half[None] * 0.55, 0, 1) * (0.75 + 0.25 * soft((high, wide), (0.8, 24)).clip(-1, 1))
    side = []
    for at, up, long in ((120, -1, 46), (205, 1, 52), (290, -1, 40), (372, 1, 38), (440, -1, 30)):
        y = middle[at] + up * half[at] * 0.6
        k = np.linspace(0, 1, 20)
        side.append((np.stack([at + long * k, (y + up * (high / 2 - 8) * 0.75 * k ** 0.8 + 2 * np.sin(k * 9)).clip(2, high - 3)], axis=1), 7))
    twigs = strokes(wide, high, side, 3)
    color = INK + (np.array([122.0, 118, 114]) - INK) * (shade * 0.62)[..., None]
    alpha = np.maximum(body, twigs * 0.95) * np.clip((wide - 4 - x) / 40, 0, 1)
    return Image.fromarray(np.dstack([np.where(body[..., None] > 0.4, color, INK), alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")


# --- 장승 부부 ---

def post(branches=True):
    """새끼줄을 벗긴 장승. branches가 거짓이면 머리 위 나뭇가지도 걷어 낸다."""
    page = np.asarray(art("player/jangseung.png")).copy()
    trunk = [(127, 214), (125, 230), (122, 246), (124, 262), (119, 278), (115, 292), (113, 302), (243, 302), (241, 292), (236, 278), (232, 266), (230, 248), (231, 230), (230, 214)]
    keep = Image.new("L", page.shape[1::-1])
    ImageDraw.Draw(keep).polygon(trunk, fill=255)
    keep = ndimage.gaussian_filter(np.asarray(keep).astype(float), 0.8) / 255
    band = slice(216, 294)
    page[band, :, :3] = INK
    page[band, :, 3] = keep[band] * 255
    if not branches:
        page[:, :118, 3][:150] = 0
        page[:, 238:, 3][:150] = 0
        page[:104, :, 3] = 0
        page[:142, :126, 3] = 0      # 머리카락 밖으로 삐져나온 가지 밑동
        page[:142, 228:, 3] = 0
    page = Image.fromarray(page, "RGBA")
    veins = strokes(*page.size, [([(x, 220), (x + d, 256), (x + d * 0.6, 292)], w) for x, d, w in ((136, -3, 5), (221, 4, 5), (146, 2, 3), (212, -2, 3))], 4)      # 걷어 낸 자리의 나뭇결
    page.alpha_composite(inked(veins * keep * 0.55, np.array([104.0, 100, 98])))
    return page


def paper(words, wide=62, high=184):
    """붓글씨를 세로로 쓴 한지 한 장. 가장자리가 살짝 뜯기고 위에서 눌러 붙인 못이 보인다."""
    fine = 4
    page = Image.new("RGBA", (wide * fine, high * fine), (244, 238, 222, 255))
    pen = ImageDraw.Draw(page)
    font = ImageFont.truetype(str(ROOT / "ui/font/NanumBrushScript-Regular.ttf"), round(63 * fine))
    step = (high - 10) / len(words)
    for i, word in enumerate(words):
        pen.text((wide * fine / 2, (6 + step * (i + 0.5)) * fine), word, font=font, fill=BLACK, anchor="mm", stroke_width=round(1.6 * fine), stroke_fill=BLACK)
    page = np.asarray(page.resize((wide, high), Image.LANCZOS)).astype(float)
    yy, xx = np.mgrid[0:high, 0:wide]
    edge = np.minimum(np.minimum(xx, wide - 1 - xx), np.minimum(yy, high - 1 - yy)) + 1.1 * soft((high, wide), 2.0)
    page[..., :3] *= (0.90 + 0.10 * np.clip(edge / 6, 0, 1))[..., None]
    page[..., 3] = np.clip(edge - 0.6, 0, 1) * 255
    return Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA")


def with_paper(page, words, middle, top, turn):
    note = paper(words).rotate(turn, Image.BICUBIC, expand=True)
    shade = Image.new("RGBA", page.size)
    dark = np.asarray(note.getchannel("A")).astype(float) * 0.5
    shade.paste(Image.fromarray(np.dstack([np.zeros(dark.shape + (3,)), dark]).astype("uint8"), "RGBA"), (round(middle - note.width / 2) + 3, top + 4))
    page = Image.alpha_composite(page, shade)
    page.alpha_composite(note, (round(middle - note.width / 2), top))
    return page


def husband():
    return with_paper(post(), "대장군", 176, 218, 1.5)


def hair(page):
    """가르마를 타서 목 뒤로 쪽을 찌고 금비녀를 꽂은 머리. 쪽과 비녀는 몸 뒤로 지나간다. 엄니는 지운다."""
    fine, mid = 4, 178
    size = (page.width * fine, page.height * fine)
    behind = Image.new("RGBA", size)
    pen = ImageDraw.Draw(behind)

    def disc(on, x, y, rx, ry, fill):
        on.ellipse(((x - rx) * fine, (y - ry) * fine, (x + rx) * fine, (y + ry) * fine), fill=fill)
    pin = [(mid - 101, 207), (mid + 98, 193)]
    for fill, width in ((BLACK, 12), (GOLD, 6.5)):
        pen.line([(x * fine, y * fine) for x, y in pin], fill=fill, width=round(width * fine))
    for (x, y), r in zip(pin, (6, 11)):
        disc(pen, x, y, r + 2.6, r + 2.6, BLACK)
        disc(pen, x, y, r, r, GOLD)
    disc(pen, pin[1][0] - 3, pin[1][1] - 3, 3, 3, (246, 226, 164, 255))
    disc(pen, mid, 200, 76, 25, BLACK)
    dome = [(mid + 66 * np.sin(a), 150 - 76 * np.cos(a)) for a in np.linspace(-np.pi / 2, np.pi / 2, 60)]
    side = [(mid + 64, 172), (mid + 58, 198), (mid + 53, 206)]
    brow = [(mid + 50, 184), (mid + 49, 160), (mid + 41, 138), (mid + 24, 121), (mid, 109)]      # 이마 양옆으로 갈라 빗은 앞머리
    shape = Image.new("L", size)
    left = [(2 * mid - x, y) for x, y in side + brow]
    ImageDraw.Draw(shape).polygon([(x * fine, y * fine) for x, y in dome + side + brow + left[len(side):][::-1] + left[:len(side)][::-1]], fill=255)
    cover = np.asarray(shape.resize(page.size, Image.LANCZOS)) / 255.0
    rough = np.mgrid[0:page.height, 0:page.width] + np.stack([1.1 * soft(cover.shape, 4), 1.1 * soft(cover.shape, 4)])
    cover = ndimage.map_coordinates(cover, rough, order=1, mode="nearest")
    combed = []
    for way in (-1, 1):
        for k in range(8):      # 가르마에서 옆으로 빗어 내린 머릿결
            t = np.linspace(0.05, 1, 40) * np.pi / 2
            top, low, out = 80 + k * 3.6, 150 + k * 5.5, 60 - k * 2.0
            combed.append((np.stack([mid + way * (3 + out * np.sin(t)), top + (low - top) * (1 - np.cos(t))], axis=1), 4.6 if k % 3 == 0 else 2.8))
        combed.append((np.stack([mid + way * np.linspace(54, 72, 20), 190 + 9 * np.linspace(-1, 1, 20) ** 2], axis=1), 3.0))
    shine = strokes(*page.size, combed, 12)
    face = np.asarray(page).astype(float)
    yy, xx = np.mgrid[0:page.height, 0:page.width].astype(float)
    for way in (-1, 1):
        cheek = np.hypot(xx - (mid + way * 36), (yy - 189) * 0.95)
        hide = np.clip((19 - cheek) / 5, 0, 1)[..., None]
        face[..., :3] = face[..., :3] * (1 - hide) + (INK + 9) * hide
    done = behind.resize(page.size, Image.LANCZOS)
    done.alpha_composite(Image.fromarray(face.clip(0, 255).astype("uint8"), "RGBA"))
    done.alpha_composite(inked(cover))
    done.alpha_composite(inked(shine * np.clip(cover + (np.asarray(done)[..., 3] > 200) * (yy > 180), 0, 1) * 0.55, np.array([132.0, 127, 122])))
    part = strokes(*page.size, [(np.stack([mid + 1.2 * np.sin(np.linspace(0, 3, 20)), np.linspace(77, 108, 20)], axis=1), 4.4)], 2)
    done.alpha_composite(inked(part, np.array([228.0, 221, 204])))
    return done


def wife():
    """같은 장승을 뒤집고, 나뭇가지 대신 쪽 찐 머리에 비녀를 꽂은 것"""
    return with_paper(hair(post(False)).transpose(Image.FLIP_LEFT_RIGHT), "여장군", 182, 218, -1.5)


def rift(wide=600, high=170):
    """장승 부부 사이 바닥에 간 먹 금. 가운데가 굵고, 꺾인 곳마다 가던 쪽으로 잔금이 갈라진다."""
    rng = np.random.default_rng(21)
    fine = 3
    sheet = Image.new("L", (wide * fine, high * fine))
    pen = ImageDraw.Draw(sheet)

    def crack(points, widths):
        """마디마다 굵기가 다른 금 하나"""
        points = np.array(points, float) * fine
        for a, b, w0, w1 in zip(points, points[1:], widths, widths[1:]):
            side = np.array([a[1] - b[1], b[0] - a[0]]) / max(np.hypot(*(b - a)), 1e-6) * fine / 2
            pen.polygon([tuple(a + side * w0), tuple(b + side * w1), tuple(b - side * w1), tuple(a - side * w0)], fill=255)
            pen.ellipse((*(b - w1 * fine / 2.3), *(b + w1 * fine / 2.3)), fill=255)
    at = [0, 46, 88, 150, 196, 262, 312, 372, 428, 478, 540, 599]
    lift = [0, -16, 10, -7, 21, -13, 16, -19, 8, -12, 14, 0]
    fat = [5, 17, 25, 21, 33, 25, 36, 24, 30, 19, 15, 4]
    knots = [(x, high / 2 + y) for x, y in zip(at, lift)]
    crack(knots, fat)
    for i in (1, 2, 4, 5, 6, 7, 8, 10):
        way = np.array(knots[i]) - np.array(knots[i - 1])
        turn = np.arctan2(way[1], way[0]) if i % 2 else np.arctan2(-(knots[i + 1][1] - knots[i][1]), -(knots[i + 1][0] - knots[i][0]))
        turn += np.sign(lift[i]) * 0.35 * (1 if i % 2 else -1)
        spot, points = np.array(knots[i], float), [knots[i]]
        for k in range(rng.integers(3, 5)):
            spot = spot + np.array([np.cos(turn), np.sin(turn)]) * rng.uniform(15, 27)
            turn += rng.uniform(-0.75, 0.75)
            points.append(tuple(spot.clip([6, 6], [wide - 6, high - 6])))
        crack(points, np.linspace(fat[i] * 0.45, 1.2, len(points)))
    whole = np.asarray(sheet.resize((wide, high), Image.LANCZOS)) / 255.0
    move = np.mgrid[0:high, 0:wide] + np.stack([1.7 * soft((high, wide), 3), 1.7 * soft((high, wide), 3)])      # 뜯긴 가장자리
    whole = ndimage.map_coordinates(whole, move, order=1, mode="nearest")
    wash = ndimage.gaussian_filter(whole, 8) * (0.5 + 0.16 * soft((high, wide), (4, 9)).clip(-1.5, 1.5))      # 둘레로 번진 먹
    return inked(np.maximum(whole * 0.97, wash))


def make(want):
    jobs = {f"whirl_{i}": lambda i=i: whirl(i) for i in (1, 2, 3)}
    jobs |= {"wind_line": wind_line, "wind_veil": wind_veil, "wind_curl": wind_curl, "root_line": root_line, "husband": husband, "wife": wife, "rift": rift}
    jobs |= {f"root_claw_{i}": lambda i=i: root_claw(i) for i in (1, 2, 3)}
    for name, draw in jobs.items():
        if want in name:
            draw().save(ROOT / "awaken" / f"{name}.png")
            print(name, end=" ")
    print("다듬었다")


if __name__ == "__main__":
    make(sys.argv[1] if len(sys.argv) > 1 else "")
