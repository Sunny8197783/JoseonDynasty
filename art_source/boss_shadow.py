"""메인 화면 뒤에 서 있는 보스의 그림자(menu/boss_shadow.png). 정체는 가리고, 번진 먹 덩어리와 희미한 두 눈만 보인다."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).parents[1]
EYES = [(318, 226), (366, 226)]      # 그림 속 두 눈의 자리
rng = np.random.default_rng(4)
soft = lambda size: (lambda x: x / x.std())(ndimage.gaussian_filter(rng.normal(size=(720, 720)), size))
body = np.asarray(Image.open(ROOT / "enemy/dueok_drift.png").convert("RGBA"))[..., 3] / 255.0
yy, xx = np.mgrid[0:720, 0:720].astype(float)
bent = ndimage.map_coordinates(body, [yy + 7 * soft(9), xx + 7 * soft(9)], order=1)      # 가장자리를 번지게
inside = ndimage.gaussian_filter(bent, 2.2)
halo = ndimage.gaussian_filter(body, 26) * 0.35
fade = np.clip((650 - yy) / 330, 0, 1) ** 0.8      # 발치는 안개에 묻힌다
pool = np.clip(0.80 + 0.09 * soft(34) + 0.05 * soft(7), 0.4, 0.95)
alpha = np.maximum(inside * pool, halo) * fade
color = np.zeros((720, 720, 3)) + np.array([24.0, 21, 25])
for x, y in EYES:
    slant = (yy - y) - (0.42 if x < 342 else -0.42) * (xx - x)
    eye = np.clip(1.6 - np.hypot((xx - x) / 13, slant / 4.2), 0, 1)
    glow = np.clip(1 - np.hypot((xx - x) / 40, slant / 22), 0, 1) ** 2 * 0.35
    much = np.maximum(eye, glow)[..., None]
    color = color * (1 - much) + np.array([240.0, 233, 218]) * much
Image.fromarray(np.dstack([color, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA").save(ROOT / "menu/boss_shadow.png")
