"""벼락 몰아치기의 마지막 벼락이 바닥에 남기는 금(awaken/crack.png, 가로 720)을 그린다.
가운데에서 뻗은 날카로운 금 열과 그 사이를 잇는 잔금, 튄 먹. 바닥에 눕히는 것은 게임에서 한다."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

ROOT = Path(__file__).parents[1]
SIDE = 720
BIG = SIDE * 3
MANY = 10
rng = np.random.default_rng(31)
page = Image.new("L", (BIG, BIG))
pen = ImageDraw.Draw(page)
middle = np.array([BIG / 2, BIG / 2])
toward = lambda turn: np.array([np.cos(turn), np.sin(turn)])


def stroke(spots, fats):
    """꺾인 금 하나. 마디마다 굵기가 달라 쪼개진 틈처럼 보인다."""
    for a, b, wide, thin in zip(spots, spots[1:], fats, fats[1:]):
        way = (b - a) / max(np.hypot(*(b - a)), 1)
        side = np.array([-way[1], way[0]])
        pen.polygon([tuple(p) for p in (a - side * wide / 2, a + side * wide / 2, b + way * thin * 0.3 + side * thin / 2, b + way * thin * 0.3 - side * thin / 2)], fill=255)


def crack(at, turn, far, fat, depth=0):
    """at에서 turn 쪽으로 far만큼 뻗는 금. 지나간 마디들을 돌려준다."""
    steps = max(3, round(far / 110))
    bend = rng.choice([-1, 1])
    spots, fats = [at], [fat]
    for k in range(steps):
        way = turn + bend * rng.uniform(0.10, 0.60)
        bend = -bend
        spots.append(spots[-1] + toward(way) * far / steps * rng.uniform(0.6, 1.4))
        fats.append(max(3.0, fat * (1 - (k + 1) / steps) ** 1.15 * rng.uniform(0.6, 1.35)))
        if depth < 2 and k > 0 and rng.random() < (0.7 if depth == 0 else 0.3):
            crack(spots[-1], way - bend * rng.uniform(0.5, 1.0), far * rng.uniform(0.14, 0.34), fats[-1] * 0.7, depth + 1)
    stroke(spots, fats)
    return spots


arms = [crack(middle + toward(t) * 16, t, BIG * rng.uniform(0.30, 0.47), rng.uniform(40, 62)) for t in (np.pi * 2 * (i + rng.uniform(-0.25, 0.25)) / MANY for i in range(MANY))]
for i, arm in enumerate(arms):      # 뻗은 금 사이를 잇는 잔금. 땅이 조각나 보인다
    other = arms[(i + 1) % MANY]
    for at in (2, 4):
        if rng.random() < 0.72 and at < min(len(arm), len(other)):
            half = (arm[at] + other[at]) / 2 + rng.uniform(-34, 34, 2)
            fat = rng.uniform(9, 20) / at * 2
            stroke([arm[at], half, other[at]], [fat, fat * 0.5, fat * 0.9])
for i in range(70):      # 튄 먹
    far = BIG * rng.uniform(0.08, 0.40)
    spot = middle + toward(rng.uniform(0, np.pi * 2)) * far
    half = rng.uniform(3, 11) * (1.15 - far / BIG)
    pen.ellipse((*(spot - half), *(spot + half)), fill=255)
noise = lambda size: (lambda x: x / x.std())(ndimage.gaussian_filter(rng.normal(size=(SIDE, SIDE)), size))
body = ndimage.gaussian_filter(np.asarray(page.resize((SIDE, SIDE), Image.LANCZOS), dtype=float) / 255, 0.6)
body = np.clip((body + 0.09 * noise(2.2) - 0.40) * 4, 0, 1) * np.clip(1.0 - 0.25 * np.clip(noise(1.2) - 0.9, 0, 1), 0, 1)      # 가장자리가 거친 붓자국
shape = np.zeros((SIDE, SIDE, 4), dtype=np.uint8)
shape[..., :3] = (18, 16, 20)
shape[..., 3] = (body * 255).astype(np.uint8)
Image.fromarray(shape, "RGBA").save(ROOT / "awaken" / "crack.png", optimize=True)
print("금 그림")
