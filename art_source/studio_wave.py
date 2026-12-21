"""공방(ComfyUI/output/studio)에서 만든 검기 영상을 한지 위의 먹 검기 그림(4×4칸)으로 바꿔 player/에 넣는다.

공방 영상은 검은 바탕의 밝은 획이다. 밝기를 먹의 짙기로 뒤집고, 초승달의 등이 왼쪽(나아가는 쪽)을 보게 돌린다.
"""
import subprocess
import sys
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

HERE = Path(__file__).parent
STUDIO = HERE.parent.parent / "ComfyUI" / "output" / "studio"
CELL, COLS, ROWS = 256, 4, 4
SIDE = 704
## 이름: (공방 폴더, 돌리는 각도, 쓰는 구간(낱장), 획을 불리는 정도)
WAVES = {
    "bristle": ("20261221_000728_613_effect", -47, (0, 54), 2.8),
    "round": ("20261221_000728_614_effect", -30, (0, 50), 1.0),
    "gold": ("20261220_231717_996_effect", 0, (0, 70), 1.6),
}


def frames(folder):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(STUDIO / folder / "video.mp4"), "-f", "rawvideo", "-pix_fmt", "rgb24", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, np.uint8).reshape(-1, SIDE, SIDE, 3)


def ink(picture, swell, turn, crescent):
    rgb = picture.astype(float)
    if crescent:                       # 초승달 위쪽에 따로 떠 있는 가는 고리는 뺀다
        rgb[:150, 215:] = 0
    bright = np.clip((rgb.max(axis=2) - 26) / 120, 0, 1)
    core = ndimage.gaussian_filter(bright, swell) * (1 + 0.9 * swell)
    bleed = ndimage.gaussian_filter(bright, 5 + swell * 2) * 0.55          # 종이에 번진 옅은 먹
    alpha = np.clip(np.maximum(np.maximum(core, bright), bleed), 0, 1)
    gold = np.clip((rgb.max(axis=2) - rgb.min(axis=2) - 60) / 80, 0, 1) * np.clip((ndimage.uniform_filter(bright, 5) - 0.75) / 0.2, 0, 1)
    color = np.array([17.0, 15, 19]) * (1 - gold[..., None]) + np.array([196.0, 148, 58]) * gold[..., None]
    page = Image.fromarray(np.dstack([color, alpha * 255]).astype("uint8")).convert("RGBa")
    return page.rotate(turn, Image.BICUBIC).resize((CELL, CELL), Image.LANCZOS).convert("RGBA")


def sheet(name):
    folder, turn, (first, last), swell = WAVES[name]
    clip = frames(folder)
    page = Image.new("RGBA", (CELL * COLS, CELL * ROWS))
    for i, at in enumerate(np.linspace(first, last, COLS * ROWS).round().astype(int)):
        page.paste(ink(clip[at], swell, turn, name == "bristle"), (i % COLS * CELL, i // COLS * CELL))
    return page


if __name__ == "__main__":
    sheet(sys.argv[1] if len(sys.argv) > 1 else "bristle").save(HERE.parent / "player" / "sword_wave.png")
