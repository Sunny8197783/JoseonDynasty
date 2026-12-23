"""게임 화면을 찍은 그림에서 비급 한 장(awaken/pages/<id>.png, 560x560, 배경 투명)을 만든다.
사용: way_page.py 찍은그림.png <id> 가운데x 가운데y 한변     (무당의 그림은 id를 shaman/storm처럼 적는다)
      way_page.py tidy     이미 있는 그림을 모두 다듬는다(가장자리에서 잘린 귀신을 지우고 200KB 아래로 줄인다)
종이빛은 투명하게 빼고 먹과 색만 남긴 뒤, 가장자리를 붓이 스친 듯 풀어 준다."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

PAGES = Path(__file__).parents[1] / "awaken" / "pages"
SIDE, HEAVY = 560, 195_000
# 그림마다 따로 지우는 네모(왼쪽, 위, 오른쪽, 아래): 뚝 끊겨 떠 있는 번개 가지, 반만 남은 귀신
ERASE = {"general": [(0, 350, 66, 460)], "guardian": [(442, 170, 560, 420), (420, 298, 442, 334)], "shaman/volley": [(50, 150, 130, 205)], "heirloom": [(0, 320, 54, 402)], "king": [(520, 212, 560, 300)]}
# tidy에서 지우는 귀신: 가장자리에서 반만 남은 것의 한 점(x, y)
HALVES = {"flame": [(49, 354), (383, 532)], "king": [(538, 236)]}
INK = np.array([20.0, 17, 21]) / 255
yy, xx = np.mgrid[0:SIDE, 0:SIDE] / (SIDE - 1) * 2.0 - 1.0
noise = ndimage.gaussian_filter(np.random.default_rng(5).normal(size=(SIDE, SIDE)), 9)
EDGE = (np.abs(xx) ** 3.2 + np.abs(yy) ** 3.2) ** (1 / 3.2) + noise / np.abs(noise).max() * 0.10


def one_stroke(page, image, middle, lean):
    """한칼: 베기 직전의 화면 뒤에, 끝에서 끝까지 이어지는 굵은 먹 한 획을 깐다. 게임의 한칼과 같은 기울기다."""
    gy, gx = np.mgrid[0:SIDE, 0:SIDE].astype(float)
    along = (gx - middle[0]) * np.cos(lean) + (gy - middle[1]) * np.sin(lean)
    off = (gy - middle[1]) * np.cos(lean) - (gx - middle[0]) * np.sin(lean)
    dice = np.random.default_rng(8)
    row = np.clip((off * 2 + 400).astype(int), 0, 799)      # 붓털 한 올
    fine = ndimage.gaussian_filter1d(dice.normal(size=800), 1.3)[row]
    broad = ndimage.gaussian_filter1d(dice.normal(size=800), 9)[row]
    half = 56 + 5 * np.sin(along * 0.011 + 0.6) + 5 * fine * np.clip(np.abs(along) / 260, 0.15, 1)
    body = np.clip((half - np.abs(off)) / 1.4, 0, 1)
    ends = np.where(along < 0, 236 + 16 * fine + 60 * broad, 236 + 34 * fine + 110 * broad)      # 대는 쪽은 뭉툭하고 빼는 쪽은 갈라진다
    body *= np.clip((ends - np.abs(along)) / 5, 0, 1)
    dry = np.clip((along - 60) / 170, 0, 1) * (fine > 0.62)      # 빼는 쪽에만 마른 결이 조금 비친다
    body *= 1 - dry
    inked = ndimage.binary_closing(np.pad(page[..., 3] > 0.44, 8), iterations=3)[8:-8, 8:-8]
    solid = ndimage.binary_opening(ndimage.binary_fill_holes(inked), iterations=4)      # 사람과 귀신. 그림자와 튄 먹은 빠진다
    parts, count = ndimage.label(solid)
    solid = np.isin(parts, 1 + np.flatnonzero(ndimage.sum(solid, parts, range(1, count + 1)) > 700))
    solid = ndimage.gaussian_filter(solid.astype(float), 0.8)[..., None] * (body > 0)[..., None]
    out = page.copy()
    ink = np.maximum(body, page[..., 3])
    out[..., :3] = page[..., :3] * (1 - body[..., None]) + INK * body[..., None]
    out[..., 3] = ink
    front = np.dstack([image, np.ones((SIDE, SIDE))])
    return out * (1 - solid) + front * solid


def cut_from(shot, cx, cy, side):
    half = side // 2
    picture = Image.open(shot).convert("RGB").crop((cx - half, cy - half, cx - half + side, cy - half + side))
    image = np.asarray(picture.resize((SIDE, SIDE), Image.LANCZOS), dtype=float) / 255.0
    bright = image.min(axis=2)
    paper = np.stack([np.median(image[..., c][bright > np.quantile(bright, 0.6)]) for c in range(3)])
    dark = np.clip(1.0 - image / paper, 0.0, 1.0).max(axis=2)      # 종이보다 어두운 만큼이 먹이다
    alpha = np.clip((dark - 0.07) / 0.80, 0.0, 1.0) ** 0.85
    pale = np.clip((image.mean(axis=2) - paper.mean() - 0.035) / 0.05, 0.0, 1.0)      # 귀신 얼굴처럼 종이보다 흰 것
    alpha = np.maximum(alpha, pale)
    safe = np.maximum(alpha, 0.05)[..., None]
    color = np.clip((image - (1.0 - safe) * paper) / safe, 0.0, 1.0)
    alpha *= np.clip((0.97 - EDGE) / 0.13, 0.0, 1.0)
    return np.dstack([color, alpha]), image


def no_halves(page, points=None):
    """가장자리에 걸려 반만 남은 귀신과 부스러기를 지운다. 화면을 채우는 큰 획은 둔다. points를 주면 그 점에 있는 것만 지운다."""
    alpha = page[..., 3]
    parts, count = ndimage.label(ndimage.binary_closing(alpha > 0.16, iterations=2))
    gone = np.zeros_like(alpha, dtype=bool)
    for i, box in enumerate(ndimage.find_objects(parts), 1):
        here = parts[box] == i
        if here.sum() < SIDE * SIDE * 0.045 and (any(parts[y, x] == i for x, y in points) if points is not None else (here & (EDGE[box] > 0.83)).sum() > 0.05 * here.sum()):
            gone[box] |= here
    alpha[ndimage.binary_dilation(gone, iterations=3)] = 0
    near = ndimage.binary_dilation(gone, iterations=34)
    for i, box in enumerate(ndimage.find_objects(parts), 1):      # 지운 귀신의 그림자와 튄 먹
        here = parts[box] == i
        if here.sum() < 1100 and near[box][here].mean() > 0.5:
            alpha[box][ndimage.binary_dilation(here, iterations=3)] = 0
    faint, _ = ndimage.label(alpha > 0.02)      # 홀로 남은 옅은 먼지와 가장자리의 부스러기
    for i, box in enumerate(ndimage.find_objects(faint), 1):
        here = faint[box] == i
        if here.sum() < 900 and (alpha[box][here].max() < 0.3 or EDGE[box][here].mean() > 0.84):
            alpha[box][here] = 0
    return page


def save(page, name):
    """200KB를 넘으면 빛깔과 짙기의 눈금을 성기게 하고, 그래도 넘으면 색 수를 줄인다."""
    for left, top, right, low in ERASE.get(name, []):
        page[top:low, left:right, 3] = 0
    page[page[..., 3] < 0.02] = 0
    full = (page * 255).round()
    page = Image.fromarray(full.astype(np.uint8), "RGBA")
    where = PAGES / f"{name}.png"
    where.parent.mkdir(parents=True, exist_ok=True)
    page.save(where, optimize=True)
    for step in (6, 10, 14):
        if where.stat().st_size > HEAVY:
            Image.fromarray(np.minimum(np.round(full / step) * step, 255).astype(np.uint8), "RGBA").save(where, optimize=True)
    for many in (256, 192, 128):
        if where.stat().st_size <= HEAVY:
            break
        page.quantize(many, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.NONE).save(where, optimize=True)
    print("비급 그림", name, where.stat().st_size // 1000, "KB")


if __name__ == "__main__":
    if sys.argv[1] == "tidy":
        for file in sorted(PAGES.rglob("*.png")):
            name = file.relative_to(PAGES).with_suffix("").as_posix()
            save(no_halves(np.asarray(Image.open(file).convert("RGBA"), dtype=float) / 255.0, HALVES.get(name, [])), name)
    else:
        shot, name, cx, cy, side = sys.argv[1], sys.argv[2], *map(int, sys.argv[3:6])
        page, image = cut_from(shot, cx, cy, side)
        page = no_halves(page)
        save(one_stroke(page, image, (292, 272), -0.43) if name == "stroke" else page, name)
