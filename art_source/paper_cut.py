"""뽑은 그림(_m_*.png)을 종이에서 떼어 내고, 줄이고, 붓결을 내는 공통 함수."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import tone

HERE, ROOT = Path(__file__).parent, Path(__file__).parents[1]
INK, PAPER = tone.INK, tone.PAPER
LIGHT = np.array([0.30, 0.59, 0.11])
rng = np.random.default_rng(8)


def picked(name):
    return Image.open(HERE / f"_m_{name}.png").convert("RGB")


def art(name):
    return Image.open(ROOT / name).convert("RGBA")


def soft(shape, size, mode="nearest"):
    x = ndimage.gaussian_filter(rng.normal(size=shape), size, mode=mode)
    return x / x.std()


def white(alpha):
    return Image.fromarray(np.dstack([np.full(alpha.shape + (3,), 255.0), alpha.clip(0, 1) * 255]).astype("uint8"), "RGBA")


def on_paper(picture, colors=(), hat=False):
    """종이 위에 얹었을 때 그림 그대로 보이게, 종이색을 빼낸다."""
    page = np.asarray(tone.keep(picture, colors, only_hat=hat)).astype(float)[..., :3]
    vivid = page.max(axis=2) - page.min(axis=2)
    alpha = np.clip((PAPER @ LIGHT - page @ LIGHT) / ((PAPER - INK) @ LIGHT) * 1.05, 0, 1)
    alpha = np.maximum(alpha, np.clip((vivid - 26) / 30, 0, 1))
    alpha[alpha < 0.035] = 0
    solid = np.maximum(alpha, 0.02)[..., None]
    color = ((page - PAPER * (1 - solid)) / solid).clip(0, 255)
    return Image.fromarray(np.dstack([color, alpha * 255]).astype("uint8"), "RGBA")


def filled(picture, fade=0):
    """윤곽 아래를 종이색으로 채워 뒤가 비치지 않게 한다. fade는 밑에서 풀리는 높이(픽셀)"""
    page = np.asarray(tone.keep(picture)).astype(float)[..., :3]
    ink = np.asarray(on_paper(picture)).astype(float)[..., 3] / 255
    dark = ndimage.binary_opening(ink > 0.35, iterations=1)
    under = np.maximum.accumulate(dark, axis=0) & np.maximum.accumulate(ink[::-1] > 0.12, axis=0)[::-1]
    under = ndimage.gaussian_filter(ndimage.binary_closing(under, iterations=4).astype(float), 1.0)
    alpha = np.maximum(ink, under)
    if fade:
        rows = np.nonzero(alpha.max(axis=1) > 0.3)[0]
        alpha *= np.clip((rows[-1] - np.arange(len(alpha))) / fade, 0, 1)[:, None]
    return Image.fromarray(np.dstack([page, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")


def fit(picture, wide, high):
    picture = picture.crop(picture.getbbox())
    share = min(wide / picture.width, high / picture.height)
    return picture.resize((round(picture.width * share), round(picture.height * share)), Image.LANCZOS)


def centered(picture, wide, high, margin=0):
    page = Image.new("RGBA", (wide, high))
    small = fit(picture, wide - margin * 2, high - margin * 2)
    page.alpha_composite(small, ((wide - small.width) // 2, (high - small.height) // 2))
    return page


def wipe(picture, *boxes):
    """그림에서 필요 없는 곳을 흰 종이로 덮는다."""
    pen = ImageDraw.Draw(picture)
    for box in boxes:
        pen.polygon(box, fill="white") if isinstance(box[0], tuple) else pen.rectangle(box, fill="white")
    return picture
