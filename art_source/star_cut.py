"""칠성검의 노란 별(awaken/star.png, 64x64)을 그린다. 뾰족한 별이 아니라 붓끝으로 콕 찍은 점이고, 먹 테를 둘렀다."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).parents[1]
SIDE = 64
BIG = SIDE * 6
INK, GOLD = np.array([18.0, 16, 20]), np.array([226.0, 170, 52])
rng = np.random.default_rng(4)
yy, xx = np.mgrid[0:BIG, 0:BIG] / (BIG - 1) * 2 - 1
turn, far = np.arctan2(yy, xx), np.hypot(xx, yy)
edge = 0.035 * np.sin(turn * 2 + 0.7) + 0.030 * np.sin(turn * 3 + 2.0) + 0.018 * np.sin(turn * 7 + 1.0)      # 고르지 않은 붓점
soft = lambda size: (lambda x: x / np.abs(x).max())(ndimage.gaussian_filter(rng.normal(size=(BIG, BIG)), size))
inside = lambda half: np.clip((half + edge + 0.02 * soft(5) - far) * 60, 0, 1)
body, heart = inside(0.86), inside(0.58 + 0.03 * np.sin(turn + 0.8))
light = np.clip(1.0 - np.hypot(xx + 0.16, yy + 0.18) / 0.42, 0, 1)[..., None]      # 왼쪽 위가 조금 밝다
color = INK * (1 - heart[..., None]) + (GOLD * (1 + 0.05 * soft(12)[..., None]) + light * np.array([26, 40, 60])) * heart[..., None]
picture = Image.fromarray(np.dstack([color, body * 255]).clip(0, 255).astype(np.uint8), "RGBA").resize((SIDE, SIDE), Image.LANCZOS)
picture.save(ROOT / "awaken" / "star.png", optimize=True)
print("별 그림")
