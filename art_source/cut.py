"""귀신 몸에 그어지는 칼자국(enemy/cut.png). 한지색 심을 먹 붓결이 감싼, 양 끝이 뾰족한 한 획."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

import brush

W, H = 1280, 256
rng = np.random.default_rng(11)
yy, xx = np.mgrid[0:H, 0:W]
t = xx / W
bow = H / 2 + 10 * np.sin(t * np.pi)
fat = np.clip(np.sin(np.clip(t, 0, 1) ** 0.75 * np.pi), 0, 1) ** 0.8      # 앞쪽이 두껍고 뒤로 길게 빠진다
hair = np.repeat(brush.noise((H, W // 40 + 1), 5, rng), 40, axis=1)[:, :W]      # 획을 따라 길게 늘어진 붓털 결
hair = ndimage.gaussian_filter1d(hair, 24, axis=1)
off = np.abs(yy - bow)
ink = np.clip((fat * 58 * (1 + 0.45 * hair) - off) / 3, 0, 1)
core = np.clip((fat * 22 - off) / 3, 0, 1)
color = np.array([16, 14, 17]) * (1 - core[..., None]) + np.array([255, 252, 243]) * core[..., None]
out = Image.fromarray(np.dstack([color, np.maximum(ink, core) * 255]).astype("uint8"), "RGBA")
out.convert("RGBa").resize((320, 64), Image.LANCZOS).convert("RGBA").save(Path(__file__).parents[1] / "enemy" / "cut.png")
