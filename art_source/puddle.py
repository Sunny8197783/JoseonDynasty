"""고인 먹물 한 웅덩이. 가장자리가 들쭉날쭉하고 속은 젖은 먹으로 차 있으며, 떨어진 방울의 잔물결만 은은한 노란빛으로 비친다(주인공의 것).
저승사자가 부리는 웅덩이(enemy/saja_pool.png)는 물결이 없고 붓을 둥글게 돌린 자국이라 주인공의 것과 갈린다. 사용: puddle.py (두 장을 다시 만든다)"""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

INK, PAPER = np.array([20.0, 17, 21]), np.array([236.0, 228, 210])
GOLD = np.array([222.0, 170, 66])


def puddle(wide=360, high=226, seed=5):
    rng = np.random.default_rng(seed)
    big = 2      # 두 배로 그려 줄인다
    w, h = wide * big, high * big
    yy, xx = np.mgrid[0:h, 0:w]
    x, y = (xx - w / 2) / (w * 0.43), (yy - h / 2) / (h * 0.42)
    turn = np.arctan2(y, x)
    shape = sum(a * np.sin(k * turn + p) for k, a, p in ((2, 0.035, 1.1), (3, 0.05, 0.3), (5, 0.035, 2.2), (8, 0.022, 4.0), (13, 0.012, 1.0)))
    far = np.hypot(x, y) / (1.0 + shape)
    noise = ndimage.gaussian_filter(rng.normal(size=(h, w)), (22, 70))
    noise /= noise.std()
    body = np.clip((1.0 + 0.006 * noise - far) * 60, 0, 1)
    wash = 0.88 + 0.025 * noise + 0.14 * np.clip((far - 0.80) / 0.16, 0, 1)      # 가장자리에 먹이 몰려 더 짙다
    shine = np.zeros((h, w))
    calm = np.hypot(x + 0.04, y + 0.06)
    for ring, thick, much in ((0.17, 0.030, 0.95), (0.37, 0.026, 0.82), (0.60, 0.022, 0.62)):      # 잔물결은 위쪽 앞만 비친다
        part = np.clip(np.cos(turn + 1.9) * 0.9 + 0.55, 0, 1)
        shine = np.maximum(shine, much * part * np.clip((thick - np.abs(calm - ring)) / 0.01, 0, 1))
    for _ in range(26):      # 둘레에 튄 방울
        a, r, size = rng.uniform(0, 2 * np.pi), rng.uniform(1.04, 1.17), rng.uniform(1.5, 5.5) * big
        cx, cy = w / 2 + np.cos(a) * r * w * 0.43, h / 2 + np.sin(a) * r * h * 0.42
        body = np.maximum(body, np.clip(size - np.hypot(xx - cx, (yy - cy) * 1.5), 0, 1))
    color = INK + (GOLD - INK) * shine[..., None]
    page = np.dstack([color, body * np.clip(wash, 0, 1) * 255]).clip(0, 255).astype("uint8")
    return Image.fromarray(page, "RGBA").resize((wide, high), Image.LANCZOS)


def torn(wide=360, high=226, seed=11):
    """저승사자의 웅덩이. 마른 붓을 눌러 둥글게 돌린 자국이라, 가장자리에 붓털이 돌아간 결이 드러난다."""
    dice = np.random.default_rng(seed)
    big = 2
    w, h = wide * big, high * big
    yy, xx = np.mgrid[0:h, 0:w]
    x, y = (xx - w / 2) / (w * 0.46), (yy - h / 2) / (h * 0.45)
    turn = np.arctan2(y, x)
    shape = sum(a * np.sin(k * turn + p) for k, a, p in ((1, 0.03, 0.4), (2, 0.04, 2.0), (3, 0.045, 5.1), (5, 0.02, 1.2)))
    far = np.hypot(x, y) / (0.90 + shape)
    around, across = 720, 260
    hairs = ndimage.gaussian_filter(dice.normal(size=(across, around)), (1.5, 34), mode=("nearest", "wrap"))      # 붓털 한 가닥은 둥글게 길게 이어진다
    hairs /= hairs.std()
    spin = (turn / (2 * np.pi) + 0.5) * around
    grain = ndimage.map_coordinates(hairs, [np.clip(far * 200 + 9 * np.sin(turn + 0.8), 0, across - 1), spin], order=1, mode="grid-wrap")
    dry = np.clip((far - 0.70) / 0.32, 0, 1)      # 바깥으로 갈수록 먹이 마른다
    body = np.clip((grain + 2.6 - 4.4 * dry) * 1.5, 0, 1) * np.clip((1.06 - far) * 26, 0, 1)
    for _ in range(14):      # 털끝에서 튄 먹
        a, r, size = dice.uniform(0, 2 * np.pi), dice.uniform(0.98, 1.10), dice.uniform(1.2, 3.6) * big
        cx, cy = w / 2 + np.cos(a) * r * w * 0.42, h / 2 + np.sin(a) * r * h * 0.41
        body = np.maximum(body, np.clip(size - np.hypot((xx - cx) * 0.7, (yy - cy) * 1.4), 0, 1))
    wash = 0.90 + 0.035 * grain
    page = np.dstack([np.broadcast_to(INK, (h, w, 3)), np.clip(body * wash, 0, 1) * 255]).clip(0, 255).astype("uint8")
    return Image.fromarray(page, "RGBA").resize((wide, high), Image.LANCZOS)


def dropping():
    """카드: 먹 방울이 웅덩이로 떨어진다."""
    page = Image.new("RGBA", (440, 400))
    page.alpha_composite(puddle(400, 236), (20, 156))
    yy, xx = np.mgrid[0:300, 0:200]
    for cy, size in ((236, 40), (58, 20)):
        neck = np.clip((cy - yy) / (size * 3.0), 0, 1)
        half = size * np.where(yy < cy, (1 - neck) ** 1.5, np.sqrt(np.clip(1 - ((yy - cy) / size) ** 2, 0, 1)))
        drop = np.clip(half - np.abs(xx - 100), 0, 1)
        small = Image.fromarray(np.dstack([np.broadcast_to(INK, (300, 200, 3)), drop * 255]).astype("uint8"), "RGBA").resize((100, 150), Image.LANCZOS)
        page.alpha_composite(small, (170, 14))
    return page


def blots(side=256):
    """비급서에서 아직 모르는 것을 덮는 먹 얼룩 셋. 가운데는 짙고 가장자리는 종이로 번진다."""
    sheet = Image.new("RGBA", (side * 3, side))
    yy, xx = np.mgrid[0:side, 0:side] - side / 2
    turn, far = np.arctan2(yy, xx), np.hypot(xx, yy)
    for i in range(3):
        dice = np.random.default_rng(40 + i)
        noise = lambda size: (lambda n: n / n.std())(ndimage.gaussian_filter(dice.normal(size=(side, side)), size))
        edge = side * 0.30 + sum(dice.uniform(3, 9) / k ** 0.5 * np.sin(k * turn + dice.uniform(0, 6.3)) for k in (2, 3, 5, 7, 11, 17))
        inside = edge - far + 3.5 * noise(3)
        body = np.clip(inside / 3.0, 0, 1) * (0.90 + 0.07 * noise(16) + 0.16 * np.clip(1 - np.abs(inside - 5) / 5, 0, 1))
        halo = 0.26 * np.clip(1 + inside / 30, 0, 1) ** 1.6 * (inside < 3)
        for _ in range(9):
            a, r, size = dice.uniform(0, 6.3), dice.uniform(0.36, 0.46) * side, dice.uniform(1.5, 5.0)
            body = np.maximum(body, np.clip(size - np.hypot(xx - r * np.cos(a), yy - r * np.sin(a)), 0, 1) * 0.85)
        page = np.dstack([np.broadcast_to(INK, (side, side, 3)), np.clip(np.maximum(body, halo), 0, 1) * 255])
        sheet.paste(Image.fromarray(page.astype("uint8"), "RGBA"), (side * i, 0))
    return sheet


if __name__ == "__main__":
    ROOT = Path(__file__).parents[1]
    puddle().save(ROOT / "player/ink_pool.png", optimize=True)
    torn().save(ROOT / "enemy/saja_pool.png", optimize=True)
    print("웅덩이 둘")
