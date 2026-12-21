"""한지 바탕(이음매 없는 타일), 먹 번짐 그림자, 붓으로 칠한 붉은 띠를 만들어 player/에 넣는다."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OUT = Path(__file__).parent.parent / "player"
rng = np.random.default_rng(11)


def cloud(shape, size, wrap="wrap"):
    spots = ndimage.gaussian_filter(rng.normal(size=shape), size, mode=wrap)
    return spots / spots.std()


def paper(side=640):
    tone = 1.0 * cloud((side, side), 70) + 0.9 * cloud((side, side), 14) + 0.9 * cloud((side, side), 0.8)
    fibres = Image.new("L", (side * 3, side * 3))
    pen = ImageDraw.Draw(fibres)
    for _ in range(330):                       # 닥나무 섬유
        x, y, way, bend = *rng.uniform(0, side, 2), rng.uniform(0, np.pi), rng.uniform(-0.05, 0.05)
        line = [(x, y)]
        for _ in range(int(rng.integers(8, 34))):
            way += bend + rng.normal(0, 0.06)
            line.append((line[-1][0] + 3 * np.cos(way), line[-1][1] + 3 * np.sin(way)))
        shade = int(rng.integers(50, 190))
        for ox in range(3):
            for oy in range(3):
                pen.line([(px + ox * side, py + oy * side) for px, py in line], fill=shade)
    thread = ndimage.gaussian_filter(np.asarray(fibres)[side:side * 2, side:side * 2].astype(float) / 255, 0.6, mode="wrap")
    page = np.array([236.0, 229, 213]) + tone[..., None] * np.array([1.5, 1.7, 2.1]) - thread[..., None] * np.array([13.0, 15, 19])
    Image.fromarray(np.clip(page, 0, 255).astype("uint8")).save(OUT / "paper.png")


def shadow(wide=432, high=136):
    """발밑을 넓은 붓으로 서너 번 쓱 문지른 옅은 먹. 획마다 길이와 기울기가 다르고 끝이 갈라진다."""
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    dark = np.zeros((high, wide))
    for x, y, long, thick, lean, deep in [(200, 62, 330, 46, 0.05, 0.30), (238, 84, 300, 34, -0.06, 0.24), (170, 48, 210, 22, 0.10, 0.20), (262, 104, 190, 18, -0.03, 0.18)]:
        along, across = (xx - x) / (long / 2), (yy - y - lean * (xx - x) + 5 * ((xx - x) / long * 2) ** 2) / (thick / 2)
        hair = np.repeat(ndimage.gaussian_filter1d(rng.normal(size=high * 2), 1.1)[:, None], wide, axis=1)
        hair = hair[np.clip((across * thick / 2 + high).astype(int), 0, high * 2 - 1), 0]
        hair /= hair.std()
        reach = 0.80 + 0.13 * hair                                  # 붓털마다 끝나는 곳이 다르다
        stroke = np.clip((reach - np.abs(along)) * 14, 0, 1) * np.clip((1 - np.abs(across) + 0.06 * cloud((high, wide), 3, "nearest")) * 7, 0, 1)
        dark = 1 - (1 - dark) * (1 - deep * stroke * np.clip(1 + 0.22 * hair, 0.3, 1.4))
    Image.fromarray(np.dstack([np.full((high, wide), v) for v in (30, 28, 33)] + [np.clip(dark, 0, 1) * 255]).astype("uint8")).save(OUT / "shadow.png")


def ribbon(long=256, high=64):
    """왼쪽 끝이 매듭. 양 가장자리는 굵기가 변하는 먹선, 안은 붉은 붓질."""
    across = np.linspace(0, 1, high)[:, None]
    def wander(size, much):
        return much * ndimage.gaussian_filter1d(rng.normal(size=long), size) * np.sqrt(size * 3.5)
    top, low = 0.10 + wander(10, 0.022), 0.90 + wander(10, 0.022)
    thick = np.clip(0.13 + wander(14, 0.045), 0.05, 0.24)
    heavy = np.clip(0.19 + wander(14, 0.05), 0.08, 0.30)
    streak = ndimage.gaussian_filter(rng.normal(size=(high, long)), (1.0, 26))
    streak /= streak.std()
    cloth = np.clip(np.minimum(across - top, low - across) * high / 1.5, 0, 1)
    ink = np.maximum((across - top < thick), (low - across < heavy)).astype(float)
    ink = ndimage.gaussian_filter(ink, 0.8) * np.clip(1.25 - 0.55 * np.clip(streak, 0, 2), 0, 1)
    red = np.array([156.0, 38, 52]) + streak[..., None] * np.array([13.0, 7, 8])
    color = red * (1 - ink[..., None]) + np.array([16.0, 14, 17]) * ink[..., None]
    Image.fromarray(np.dstack([np.clip(color, 0, 255), cloth * 255]).astype("uint8")).save(OUT / "ribbon.png")


paper()
shadow()
ribbon()
