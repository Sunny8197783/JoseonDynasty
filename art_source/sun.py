"""새벽 해(ui/sun.png). 붉은 먹을 듬뿍 묻힌 붓으로 한 번에 둥글린 해. 가장자리가 번지고 끝에 마른 붓결이 남는다."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

N = 512
rng = np.random.default_rng(12)
y, x = np.mgrid[0:N, 0:N] - N / 2 + 0.5
r, a = np.hypot(x, y) / (N * 0.44), np.arctan2(y, x)


def noise(blur, wrap=False):
    n = ndimage.gaussian_filter(rng.normal(size=(N, N)), blur, mode="wrap")
    return n / np.abs(n).max()


edge = 0.93 + 0.035 * noise(26) + 0.02 * noise(7)
body = np.clip((edge - r) / 0.012, 0, 1)
turns = ndimage.gaussian_filter1d(rng.normal(size=400), 1.1)      # 붓털이 돌며 남긴 결
turns = turns / np.abs(turns).max()
hair = turns[np.clip((r * 300 + 6 * np.sin(a * 2)).astype(int), 0, 399)]
dry = np.clip((a + np.pi) / (2 * np.pi), 0, 1) ** 5      # 붓을 떼는 쪽일수록 마른다
gaps = np.clip((hair * 0.9 + noise(3) * 0.5 - 0.62 + dry * 0.55) / 0.12, 0, 1) * np.clip((r - 0.35) / 0.4, 0, 1)
alpha = body * (1 - 0.85 * gaps) * (0.93 + 0.07 * noise(20))
tone = 1 + 0.16 * noise(40) - 0.14 * np.clip((r - 0.80) / 0.14, 0, 1)      # 가장자리에 물감이 고인다
color = np.array([186, 40, 44])[None, None] * tone[..., None]
out = np.dstack([np.clip(color, 0, 255), np.clip(alpha, 0, 1) * 255]).astype("uint8")
Image.fromarray(out, "RGBA").save(Path(__file__).parents[1] / "ui" / "sun.png")
