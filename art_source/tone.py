"""게임에 남기는 색은 셋뿐이다. 붉은색은 위험과 목숨, 푸른색은 넋불, 노란색은 주인공의 것. 나머지는 먹색과 종이색으로 바꾼다.
사용: tone.py  (그림을 제자리에서 고친다. 이미 고친 그림은 다시 돌려도 거의 그대로다)"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.spatial import ConvexHull

ROOT = Path(__file__).parents[1]
INK, PAPER = np.array([24.0, 21, 25]), np.array([240.0, 233, 218])
RED, BLUE, YELLOW = np.array([168.0, 36, 48]), np.array([44.0, 122, 150]), np.array([206.0, 158, 62])
HUES = {"red": (330, 14), "yellow": (22, 72)}


def grey(rgb):
    """밝기만 남겨 먹색에서 종이색 사이로 옮긴다."""
    light = (rgb @ np.array([0.30, 0.59, 0.11]))[..., None] / 255
    return INK * (1 - light) + PAPER * light * 1.02


def hat(much, light):
    """노란 곳 가운데 삿갓만 고른다. 칼집처럼 가는 것은 빼고, 삿갓 안에 낀 옅은 얼룩은 메운다."""
    thick = ndimage.binary_opening(much > 0.4, iterations=4)
    parts, count = ndimage.label(ndimage.binary_dilation(thick, iterations=6))
    if not count:
        return much * 0
    biggest = parts == 1 + np.argmax(ndimage.sum_labels(thick, parts, range(1, count + 1)))
    ys, xs = np.nonzero(biggest & (much > 0.2))
    corners = ConvexHull(np.stack([xs, ys], axis=1))
    page = Image.new("L", light.shape[::-1])
    ImageDraw.Draw(page).polygon([(int(xs[k]), int(ys[k])) for k in corners.vertices], fill=255)
    whole = ndimage.binary_dilation(np.asarray(page) > 0, np.ones((1, 41)))      # 챙 양 끝의 옅은 곳까지
    return np.maximum(much * biggest, ndimage.gaussian_filter((whole & (light > 95)).astype(float), 0.8))


def keep(picture, colors=(), strong=34, soft=26, only_hat=False, split=None):
    """colors에 든 색만 남긴다. 남기는 색도 빛깔은 하나로 맞춘다. split은 붉은색과 노란색을 가르는 빛깔(도)."""
    rgba = np.asarray(picture.convert("RGBA")).astype(float)
    rgb = rgba[..., :3]
    vivid = rgb.max(axis=2) - rgb.min(axis=2)
    hue = np.asarray(picture.convert("RGB").convert("HSV"))[..., 0].astype(float) * 360 / 255
    out = grey(rgb)
    light = rgb @ np.array([0.30, 0.59, 0.11])
    for name in colors:
        low, high = HUES[name]
        if split:
            low, high = (low, split) if name == "red" else (split, high)
        here = (hue >= low) & (hue <= high) if low < high else (hue >= low) | (hue <= high)
        much = np.clip((vivid - strong) / soft, 0, 1) * here
        if only_hat and name == "yellow":
            much = hat(much, light)
        much = much[..., None]
        base = {"red": RED, "yellow": YELLOW}[name]
        level = light / (base @ np.array([0.30, 0.59, 0.11]))
        if name == "red":      # 밝은 붉은빛도 바래지 않고 진홍으로 남게
            level = np.minimum(level, 1.1)
        tint = np.where(level[..., None] < 1, base * level[..., None], base + (PAPER - base) * np.clip((level[..., None] - 1) / 1.1, 0, 1))
        out = out * (1 - much) + tint * much
    return Image.fromarray(np.dstack([out.clip(0, 255), rgba[..., 3]]).astype("uint8"), "RGBA")


HERO = ["down", "hurt", "idle", "ready", "run", "strike", "strike_run", "throw", "throw_run"]
JOBS = {**{f"player/{n}": ("red", "yellow") for n in HERO}, **{f"player/shaman_{n}": ("red", "yellow") for n in ["down", "hurt", "idle", "run", "strike", "strike_run", "throw", "throw_run"]},
        "player/scabbard": (), "player/sheathed": ("red",), "player/glint": (), "player/bell_ring": ("yellow",), "player/ribbon": ("red",)}

if __name__ == "__main__":
    for name, colors in JOBS.items():
        path = ROOT / f"{name}.png"
        with Image.open(path) as picture:
            done = keep(picture, colors, only_hat=Path(name).name in HERO)
        done.save(path)
    with Image.open(ROOT / "player/talisman.png") as picture:
        done = keep(picture, ("red", "yellow"), split=30)
    done.save(ROOT / "player/talisman.png")
    for path in sorted((ROOT / "enemy").glob("dueok_*.png")):
        with Image.open(path) as picture:
            done = keep(picture)
        done.save(path)
    print("색을 맞췄다")
