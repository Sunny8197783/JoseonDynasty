"""먹 자국 24개를 만들어 player/ink.png에 넣는다. 두 줄씩 방울, 오른쪽으로 삐친 마른 붓, 그다음 한 줄씩 발자국(발끝이 오른쪽), 오른쪽으로 튄 줄기."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

OUT = Path(__file__).parent.parent / "player"
CELL, FINE = 96, 5
SIDE = CELL * FINE
rng = np.random.default_rng(23)


def blob(pen, x, y, size, rough):
    turn = np.linspace(0, 2 * np.pi, 90, endpoint=False)
    edge = np.ones(90)
    for wave in range(2, 9):
        edge += rough * 1.6 / wave ** 1.6 * rng.normal() * np.cos(wave * turn + rng.uniform(0, 6.3))
    for _ in range(int(rng.integers(1, 6) * min(size / 45, 1.5))):          # 튀면서 뻗은 가시
        edge += rng.uniform(0.3, 1.1) * np.exp(-((np.angle(np.exp(1j * (turn - rng.uniform(0, 6.3)))) / 0.07) ** 2))
    pen.polygon([(x + size * e * np.cos(a), y + size * e * np.sin(a)) for e, a in zip(edge, turn)], fill=255)


def drop(big):
    page = Image.new("L", (SIDE, SIDE))
    pen = ImageDraw.Draw(page)
    blob(pen, SIDE / 2, SIDE / 2, big, 0.17)
    for _ in range(int(rng.integers(1, 7))):
        way, far = rng.uniform(0, 6.3), big + rng.uniform(0.15, 1.0) * (SIDE * 0.46 - big)
        blob(pen, SIDE / 2 + far * np.cos(way), SIDE / 2 + far * np.sin(way), rng.uniform(4, 17), 0.25)
    return page


def flick(long, wide):
    """붓털 가닥마다 시작과 끝이 다른 짧은 획. 휘면서 가늘어지고 끝에서 갈라진다."""
    page = Image.new("L", (SIDE, SIDE))
    pen = ImageDraw.Draw(page)
    bow = rng.uniform(-0.16, 0.16) * long
    hairs = int(wide / 4)
    for h in range(hairs):
        at = h / max(hairs - 1, 1) - 0.5
        a, b = rng.random() ** 2 * 0.25, 1 - rng.random() ** 1.5 * 0.55
        t = np.linspace(a, b, 40)
        x = SIDE / 2 + (t - 0.5) * long
        y = SIDE / 2 + bow * (4 * (t - 0.5) ** 2 - 0.5) + at * wide * (1 - 0.75 * t) + rng.normal(0, 1.2)
        thick = rng.uniform(3, 8) * (1 - 0.7 * t)
        for i in range(39):
            if rng.random() > 0.25 * t[i]:
                pen.line([x[i], y[i], x[i + 1], y[i + 1]], fill=255, width=max(int(thick[i]), 1))
    for _ in range(int(rng.integers(0, 4))):
        blob(pen, SIDE / 2 + long * rng.uniform(0.3, 0.55), SIDE / 2 + rng.normal(0, wide * 0.6), rng.uniform(4, 10), 0.25)
    return page


def footprint():
    """신발 바닥에 묻은 먹이 찍힌 자국. 발볼과 뒤꿈치가 진하고 가운데는 옅으며, 걷는 쪽으로 결이 있다."""
    y, x = np.mgrid[0:SIDE, 0:SIDE] - SIDE / 2.0
    ball = np.hypot((x - 62) / 104, (y - 5) / 60)
    heel = np.hypot((x + 108) / 58, (y + 3) / 45)
    waist = np.hypot((x + 40) / 92, (y + 10) / 36)
    wobble = ndimage.gaussian_filter(rng.normal(size=x.shape), 9)
    grain = ndimage.gaussian_filter(rng.normal(size=x.shape), (3, 34))
    wobble, grain = wobble / wobble.std() * 0.05, grain / grain.std()
    whole = np.clip((1 - np.minimum(ball, heel) + wobble) * 9, 0, 1)
    whole = np.maximum(whole, np.clip((1 - waist + wobble) * 9, 0, 1) * 0.78)
    return Image.fromarray((whole * np.clip(1.15 + 0.42 * grain, 0.12, 1) * 255).astype("uint8"))


def spurt(long, head):
    """빠르게 스치며 박힌 먹. 양 끝이 가늘고, 날아가는 쪽 절반은 붓털처럼 몇 가닥으로 갈라지고 끊긴다."""
    page = Image.new("L", (SIDE, SIDE))
    pen = ImageDraw.Draw(page)
    t = np.linspace(0, 1, 70)
    left = SIDE / 2 - long / 2
    bow = rng.uniform(-0.10, 0.10) * long * (t - 0.3) ** 2
    hairs = max(int(head / 3), 7)
    for h in range(hairs):
        at = h / (hairs - 1) - 0.5
        end = rng.uniform(0.45, 1.0) if abs(at) > 0.15 else rng.uniform(0.8, 1.0)
        start = abs(at) * rng.uniform(0.1, 0.35)
        body = np.sin(np.pi * np.clip(t, 0, 1) ** 0.6) ** 0.8
        y = SIDE / 2 + bow + at * 2 * head * body * (1 + 0.35 * t) + ndimage.gaussian_filter1d(rng.normal(size=70), 6) * head * 0.25
        thick = np.maximum(head / hairs * 3.4 * body * (1 - 0.55 * t), 2)
        for i in np.nonzero((t[:-1] >= start) & (t[:-1] <= end))[0]:
            if t[i] < 0.5 or rng.random() > 0.35 * t[i]:
                pen.line([left + long * t[i], y[i], left + long * t[i + 1], y[i + 1]], fill=255, width=int(round(thick[i])))
    for _ in range(int(rng.integers(0, 3))):
        blob(pen, left + long * rng.uniform(0.7, 1.1), SIDE / 2 + rng.normal(0, head), rng.uniform(4, 11), 0.2)
    return page


def ink(page):
    mark = np.asarray(page).astype(float) / 255
    soft = ndimage.gaussian_filter(mark, 2.0)
    grain = ndimage.gaussian_filter(rng.normal(size=mark.shape), 14)
    rim = np.clip(ndimage.gaussian_filter(mark, 9), 0, 1)                    # 가운데가 살짝 옅고 가장자리에 먹이 고인다
    alpha = soft * np.clip(1.0 - 0.04 * rim ** 3 + 0.04 * grain / grain.std(), 0.8, 1)
    tint = np.dstack([np.full(mark.shape, v) for v in (18.0, 16.0, 20.0)] + [alpha * 255])
    return Image.fromarray(tint.astype("uint8")).convert("RGBa").resize((CELL, CELL), Image.LANCZOS).convert("RGBA")


pages = [drop(big) for big in (78, 60, 42, 28, 68, 50, 34, 20)] + [flick(rng.uniform(260, 440), rng.uniform(26, 90)) for _ in range(8)]
pages += [footprint() for _ in range(4)] + [spurt(long, head) for long, head in ((390, 34), (330, 24), (270, 40), (400, 17))]
sheet = Image.new("RGBA", (CELL * 4, CELL * 6))
for i, page in enumerate(pages):
    sheet.paste(ink(page), (i % 4 * CELL, i // 4 * CELL))
sheet.save(OUT / "ink.png")
