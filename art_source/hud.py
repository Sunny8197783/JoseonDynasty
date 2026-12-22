"""화면 표시 그림: 붉은 붓획 다섯(ui/life.png, 윗줄은 남은 것, 아랫줄은 잃은 것), 삿갓 얼굴(ui/portrait.png), 귀신 머리(ui/ghost_mark.png)."""
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

ROOT = Path(__file__).parents[1]
OUT = ROOT / "ui"
rng = np.random.default_rng(21)
INK, PAPER, RED = np.array([24.0, 21, 25]), np.array([240.0, 233, 218]), np.array([168.0, 36, 48])


def soft(shape, size, mode="nearest"):
    x = ndimage.gaussian_filter(rng.normal(size=shape), size, mode=mode)
    return x / x.std()


def over(low, color, alpha):
    """low(rgba, 0~1 알파) 위에 색을 얹는다."""
    a = alpha + low[..., 3] * (1 - alpha)
    rgb = (color * alpha[..., None] + low[..., :3] * (low[..., 3] * (1 - alpha))[..., None]) / np.maximum(a, 1e-6)[..., None]
    return np.dstack([rgb, a])


def save(page, name, size=None):
    page = np.dstack([page[..., :3], page[..., 3] * 255]).clip(0, 255).astype("uint8")
    picture = Image.fromarray(page, "RGBA")
    (picture.resize(size, Image.LANCZOS) if size else picture).save(OUT / name)


def dab(full, wide=192, high=192):
    """비스듬히 눌러 그은 짧은 획. 위가 굵고 아래에서 붓이 갈라진다."""
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    x, y = (xx - wide / 2) + (yy - high / 2) * 0.30, (yy - high / 2) / 66       # 기울기, 길이(-1~1)
    x = x + 5 * np.sin(y * 2.1 + rng.uniform(0, 6)) + 2.0 * soft((high, 1), (12, 0))
    hair = np.repeat(soft((1, wide * 2), (0, 2.2)), high, axis=0)
    hair = hair[np.arange(high)[:, None], np.clip((x + wide).astype(int), 0, wide * 2 - 1)]
    half = 31 * np.clip(1.0 - 0.20 * (y + 0.2) ** 2 - 0.10 * y, 0.2, 1.2) + 1.6 * soft((high, wide), 5)
    ends = np.minimum((y + 1.0 + 0.05 * hair + 0.10 * (x / 31) ** 2) * 66, (0.98 + 0.13 * hair - y) * 66)
    deep = np.minimum(half - np.abs(x), ends)                                   # 획 가장자리에서 안쪽으로의 거리
    halo, body = np.clip((deep + 9) / 3, 0, 1), np.clip(deep / 1.5, 0, 1)
    page = np.zeros((high, wide, 4))
    page = over(page, PAPER, halo * 0.85)
    if full:
        page = over(page, INK, np.clip((deep + 3) / 2, 0, 1) * 0.95)
        red = RED + (12 * hair + 9 * soft((high, wide), (14, 3)))[..., None] * np.array([1.0, 0.5, 0.5])
        return over(page, red, np.clip((deep - 3.5 - 1.5 * soft((high, wide), 9)) / 2.0, 0, 1))
    dry = np.clip(0.9 + 0.5 * soft((high, wide), 9), 0.25, 1)
    page = over(page, np.array([120.0, 114, 112]), body * 0.16)
    return over(page, INK, body * np.clip(1 - np.abs(deep - 2.5) / 3.0, 0, 1) * dry * 0.62)


def portrait(name="portrait", source="ready", crop=(74, 129, 230, 285), side=384):
    """한 붓에 돌려 그린 동그라미 안의 얼굴. source 자세 그림의 crop만 쓴다."""
    yy, xx = np.mgrid[0:side, 0:side].astype(float) - side / 2 + 0.5
    far, turn = np.hypot(xx, yy), (np.arctan2(yy, xx) + 2.2) % (2 * np.pi) / (2 * np.pi)     # 붓을 댄 곳에서부터 0~1
    hair = soft((1, side), (0, 3.0))[0][np.clip((far - 110).astype(int) * 3, 0, side - 1)]
    ring = 150 + 5 * np.sin(turn * 9) - 5 * turn
    half = 17 * (1.0 - 0.55 * turn) + 2 * np.sin(turn * 23)
    stroke = np.clip((half - np.abs(far - ring) + 1.5 * hair) / 1.8, 0, 1)
    stroke *= np.clip((0.965 + 0.02 * hair - turn) * 60, 0, 1) * np.clip(1.25 - np.clip(turn - 0.45, 0, 1) * np.clip(hair + 0.8, 0, 2) * 0.9, 0.15, 1)
    page = over(np.zeros((side, side, 4)), PAPER, np.clip((ring + 6 - far) / 3, 0, 1) * 0.97)
    page = over(page, INK, stroke * 0.95)
    body = Image.open(ROOT / "player" / f"{source}.png").convert("RGBA")
    body = body.crop(crop)
    body = np.asarray(body.resize((288, 288), Image.LANCZOS)).astype(float)
    face = np.zeros((side, side, 4))
    face[58:346, 50:338] = body
    inside = np.clip((ring - 12 - far) / 3, 0, 1)
    hat = np.clip((yy < 0) * 1.0, 0, 1) * np.clip((ring + 40 - far) / 3, 0, 1)              # 삿갓은 동그라미 밖으로 살짝 나온다
    save(over(page, face[..., :3], face[..., 3] / 255 * np.maximum(inside, hat)), f"{name}.png", (256, 256))


rows = [np.hstack([dab(full) for _ in range(5)]) for full in (True, False)]
save(np.vstack(rows), "life.png", (480, 192))
portrait()
ghost = Image.open(ROOT / "enemy" / "dalgyal_drift.png").convert("RGBA")
ghost = np.asarray(ghost.crop(ghost.getbbox()).crop((0, 0, 150, 130))).astype(float)
ghost = np.dstack([ghost[..., :3], ghost[..., 3] / 255 * np.clip((126 - np.arange(130)[:, None] + 5 * soft((1, 150), (0, 3))) / 12, 0, 1)])
save(ghost, "ghost_mark.png")
portrait("portrait_shaman", "shaman_idle", (112, 38, 248, 174))
