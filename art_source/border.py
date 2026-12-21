"""맵 테두리 붓선(map/border.png). 가로로 이어 붙여도 이음매가 없는 마른 붓 한 줄."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

W, H = 1536, 48
rng = np.random.default_rng(9)


def soft(shape, size):
    x = ndimage.gaussian_filter(rng.normal(size=shape), size, mode=("nearest", "wrap"))
    return x / x.std()


yy = np.arange(H)[:, None]
hair = soft((H, W), (0.7, 60))                 # 획을 따라 길게 이어지는 붓털 결
middle = H / 2 + 2.2 * soft((1, W), (0, 90))
half = H * 0.30 + 2.6 * soft((1, W), (0, 70))
body = np.clip((half + 1.6 * hair - np.abs(yy - middle)) / 1.6, 0, 1)
dry = np.clip(1.15 - 0.55 * np.clip(hair + 0.9 * soft((1, W), (0, 110)) - 0.5, 0, 3), 0, 1)
alpha = body * dry * 0.88
page = np.dstack([np.full((H, W), v) for v in (24, 21, 25)] + [alpha * 255])
Image.fromarray(page.astype("uint8"), "RGBA").save(Path(__file__).parents[1] / "map" / "border.png")
