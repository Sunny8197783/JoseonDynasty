"""보스가 바닥을 칠 때 이는 흙먼지 세 장(터지는 순간, 다 퍼진 순간, 흩어지는 순간).
바닥을 따라 양옆으로 낮게 번진다. 위로 솟는 기둥이나 붉은색은 없다. 코드로만 그린다."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

OUT = Path(__file__).resolve().parent.parent / "enemy"
WIDE, HIGH = 480, 240
INK, PALE = np.array([34.0, 31, 33]), np.array([150.0, 143, 138])
FLOOR = 176      # 먼지가 앉는 바닥의 높이


def noise(size, rng):
    x = ndimage.gaussian_filter(rng.normal(size=(HIGH, WIDE)), size)
    return x / x.std()


def dust(name, spread, big, thick, broken, seed):
    """spread는 양옆으로 번진 거리, big은 뭉치의 크기, thick은 짙기, broken은 흩어진 정도"""
    rng = np.random.default_rng(seed)
    yy, xx = np.mgrid[0:HIGH, 0:WIDE].astype(float)
    xx = xx + 5 * noise(9, rng) + 2.2 * noise(3, rng)
    yy = yy + 4 * noise(9, rng) + 2.0 * noise(3, rng)
    alpha, dark = np.zeros((HIGH, WIDE)), np.zeros((HIGH, WIDE))
    puffs = []
    for i in range(30):      # 왼쪽 끝에서 오른쪽 끝까지 크고 작은 뭉치가 고르지 않게 이어진다. 바깥으로 갈수록 낮고 작다
        t = (i + rng.uniform(0.0, 1.0)) / 30 * 2 - 1
        r = big * (0.72 - 0.42 * abs(t)) * rng.uniform(0.55, 1.35)
        puffs.append((WIDE / 2 + spread * t + 10 * np.sign(t), FLOOR - r * rng.uniform(0.2, 0.9), r))
    for x, y, r in sorted(puffs, key=lambda puff: puff[1]):
        far = np.hypot(xx - x, (yy - y) * 1.25) / r
        body = np.clip((1 - far) * r / 3.0, 0, 1)
        rim = np.exp(-((far - 0.90) / 0.10) ** 2) * (0.35 + 0.65 * np.clip((yy - y) / r + 0.55, 0, 1))      # 아래쪽 테두리에 먹이 고인다
        low = np.clip((yy - y) / r * 0.5 + 0.42, 0, 1)
        dark = dark * (1 - body) + np.clip(0.42 + 0.55 * low + 0.8 * rim, 0, 1) * body
        alpha = np.maximum(alpha, body * (0.60 + 0.40 * np.clip(rim + low * 0.5, 0, 1)))
    dry = ndimage.gaussian_filter(rng.normal(size=(HIGH, WIDE)), (1.2, 4.5))
    dry = dry / dry.std()
    alpha *= np.clip(1.25 - broken * (0.9 + 0.65 * dry + 0.4 * noise(12, rng)), 0, 1)
    alpha *= np.clip((FLOOR + 10 - yy) / 9, 0, 1) * thick
    for _ in range(46):      # 튀는 흙과 돌 조각
        side = rng.choice((-1, 1))
        x, y = WIDE / 2 + side * rng.uniform(40, 50 + spread * 1.12), FLOOR + 6 - abs(rng.normal(0, big * 0.75))
        a, b, turn = rng.uniform(1.2, 4.6), rng.uniform(1.0, 2.8), rng.uniform(0, np.pi)
        u, v = (xx - x) * np.cos(turn) + (yy - y) * np.sin(turn), (yy - y) * np.cos(turn) - (xx - x) * np.sin(turn)
        bit = np.clip((1 - np.hypot(u / a, v / b)) * 2.2, 0, 1) * min(1.0, thick + 0.15)
        alpha, dark = np.maximum(alpha, bit), np.maximum(dark, bit)
    color = PALE * (1 - dark[..., None]) + INK * dark[..., None]
    page = np.dstack([color, alpha * 255]).clip(0, 255).astype(np.uint8)
    Image.fromarray(page, "RGBA").save(OUT / f"fx_{name}.png", optimize=True)


if __name__ == "__main__":
    dust("dust1", 118, 46, 0.95, 0.05, 3)
    dust("dust2", 165, 46, 0.88, 0.32, 5)
    dust("dust3", 188, 38, 0.66, 0.74, 8)
