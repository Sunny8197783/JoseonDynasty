"""그림에 붓맛을 입힌다. 옷은 옅은 먹으로 풀고, 윤곽은 눌렀다 떼는 붓선으로 다시 긋는다."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

INK = np.array([16.0, 14.0, 17.0])
FINE = 2          # 획을 그릴 때 키우는 배수


def stretch(rough, width, height, how=Image.BICUBIC):
    return np.asarray(Image.fromarray(rough.astype("float32")).resize((width, height), how))


def trace(shape):
    """덩어리 하나의 가장자리를 한 바퀴 따라간 (x, y) 목록."""
    grid = np.pad(shape, 1)
    ys, xs = np.nonzero(grid)
    first = (int(ys[0]), int(xs[0]))
    ways = [(0, 1), (1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1)]
    here, way, path = first, 0, []
    while True:
        path.append(here)
        for turn in range(8):
            look = (way + 6 + turn) % 8
            y, x = here[0] + ways[look][0], here[1] + ways[look][1]
            if grid[y, x]:
                break
        else:
            break
        if here == first and len(path) > 1 and (y, x) == path[1]:
            path.pop()
            break
        here, way = (y, x), look
    line = np.array(path) - 1
    return line[:, 1], line[:, 0]


def outlines(solid):
    """바깥 윤곽들과 팔 사이처럼 뚫린 곳의 윤곽들."""
    for mask in (solid, ~solid):
        parts, count = ndimage.label(mask, np.ones((3, 3)) if mask is solid else None)
        for i, box in enumerate(ndimage.find_objects(parts), 1):
            part = parts[box] == i
            if part.sum() < 200 or (mask is not solid and i == parts[0, 0]):
                continue
            x, y = trace(part)
            yield x + box[1].start, y + box[0].start


def noise(shape, size, rng):
    """부드러운 얼룩(-1~1쯤). size 는 얼룩 하나의 크기."""
    rough = rng.normal(size=(int(shape[0] / size) + 4, int(shape[1] / size) + 4)).astype("float32")
    full = stretch(rough, int(rough.shape[1] * size) + 1, int(rough.shape[0] * size) + 1)
    return full[int(size):int(size) + shape[0], int(size):int(size) + shape[1]]


def wash(picture, seed):
    """어두운 천을 물 섞은 먹색으로. 짙은 주름은 그대로 남고, 위는 맑고 아래로 갈수록 먹이 고인다."""
    rgba = np.asarray(picture).astype(float)
    rng = np.random.default_rng(seed)
    rgb = rgba[..., :3]
    light, vivid = rgb.mean(axis=2), rgb.max(axis=2) - rgb.min(axis=2)
    cloth = np.clip((ndimage.gaussian_filter(light, 2.0) - 22) / 14, 0, 1) * np.clip((130 - light) / 50, 0, 1) * np.clip((34 - vivid) / 14, 0, 1)
    ys = np.nonzero(rgba[..., 3].max(axis=1) > 128)[0]
    down = np.clip((np.arange(light.shape[0]) - ys[0]) / max(ys[-1] - ys[0], 1), 0, 1)[:, None]
    # 붓이 지나간 결: 아래로 길고 옆으로 촘촘한 얼룩
    grain = np.repeat(noise((light.shape[0] // 8 + 1, light.shape[1]), 11, rng), 8, axis=0)[:light.shape[0]]
    grain = ndimage.gaussian_filter1d(grain, 12, axis=0)
    pool = 98 - 30 * down + 16 * noise(light.shape, 90, rng) + 13 * grain + (ndimage.gaussian_filter(light, 1.2) - 42) * 1.0
    cloth = cloth[..., None]
    rgba[..., :3] = rgb * (1 - cloth) + np.clip(pool, 50, 190)[..., None] * np.array([0.985, 0.98, 1.0]) * cloth
    return Image.fromarray(np.clip(rgba, 0, 255).astype("uint8"))


def split(x, y, rng):
    """꺾이는 곳과 너무 긴 곳에서 윤곽을 끊어 획의 (시작, 끝)들로 나눈다."""
    count, step = len(x), 16
    way = np.arctan2(np.roll(y, -step) - y, np.roll(x, -step) - x)
    bend = np.abs(np.angle(np.exp(1j * (way - np.roll(way, step)))))
    peak = (bend > 0.75) & (bend >= ndimage.maximum_filter1d(bend, 61, mode="wrap") - 1e-9)
    corners = list(np.nonzero(peak)[0]) or [0]
    corners = [c for i, c in enumerate(corners) if i == 0 or c - corners[i - 1] > 26]
    for a, b in zip(corners, corners[1:] + [corners[0] + count]):
        while b - a > 470:
            cut = a + int(rng.uniform(210, 340))
            yield a, cut
            a = cut - 24
        yield a, b


def sweep(pen, line, out, width, push, rng):
    """한 획. 붓털 가닥마다 눌린 곳, 마른 곳, 끊기는 곳이 다르다. 끝은 살짝 삐친다."""
    ends = [line[0] - line[min(9, len(line) - 1)], line[-1] - line[-min(10, len(line))]]
    ends = [e / max(np.hypot(*e), 1e-6) for e in ends]
    tail = rng.uniform(0.5, 1.5) * width
    line = np.concatenate([line[:1] + ends[0] * width * 0.25, line, line[-1:] + ends[1] * tail * 0.5, line[-1:] + ends[1] * tail])
    out = np.concatenate([out[:1], out, out[-1:], out[-1:]])
    far = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(line, axis=0).T))])
    count = max(int(far[-1] / 3), 6)
    t = np.linspace(0, 1, count)
    line = np.stack([np.interp(t * far[-1], far, line[:, k]) for k in (0, 1)], axis=1)
    out = np.stack([np.interp(t * far[-1], far, out[:, k]) for k in (0, 1)], axis=1)
    press = width * np.minimum(1, (t + 0.05) / 0.16) ** 0.7 * (1 - 0.86 * np.clip((t - 0.2) / 0.8, 0, 1) ** 1.35)
    press *= 1 + 0.10 * np.sin(t * rng.uniform(5, 11) + rng.uniform(0, 6))
    hairs = max(int(width / 1.7), 7)
    wet = rng.uniform(0.25, 0.95)
    for h in range(hairs):
        at = (h + rng.uniform(-0.3, 0.3)) / (hairs - 1) - 0.5
        spot = (line + out * ((at * press) + push)[:, None]) * FINE
        stop = 1 - rng.random() ** 2 * (0.85 - 0.6 * wet) * (1.5 if abs(at) > 0.3 else 0.8)
        begin = rng.random() ** 2 * 0.05
        dry = np.interp(t, np.linspace(0, 1, max(count // 9, 3)), rng.random(max(count // 9, 3))) > 0.42 * np.clip((t - 0.25) / 0.45, 0, 1) * (1.5 - wet)
        thick = press / hairs * 1.75 * rng.uniform(0.75, 1.2) * FINE
        for i in np.nonzero((t[:-1] >= begin) & (t[:-1] <= stop) & dry[:-1])[0]:
            r = max(thick[i], 1.4) / 2
            (x0, y0), (x1, y1) = spot[i], spot[i + 1]
            pen.line([x0, y0, x1, y1], fill=255, width=max(int(round(r * 2)), 1))
            pen.ellipse([x0 - r, y0 - r, x0 + r, y0 + r], fill=255)


def outline(picture, seed, wide=25.0):
    """바깥 윤곽을 붓으로 다시 긋는다. 가는 물건(검, 손)은 안쪽을 덮지 않게 선을 바깥으로 민다."""
    rgba = np.asarray(picture).astype(float)
    rng = np.random.default_rng(seed)
    solid = ndimage.gaussian_filter(rgba[..., 3], 2.5) > 128
    inside = ndimage.distance_transform_edt(solid)
    deep = ndimage.grey_dilation(inside, size=(31, 31))
    sheet = Image.new("L", (solid.shape[1] * FINE, solid.shape[0] * FINE))
    pen = ImageDraw.Draw(sheet)
    for x, y in outlines(solid):
        if len(x) < 60:
            continue
        room = ndimage.gaussian_filter1d(deep[y, x], 10, mode="wrap")
        x, y = (ndimage.gaussian_filter1d(v.astype(float), 3.5, mode="wrap") for v in (x, y))
        dx, dy = (ndimage.gaussian_filter1d(np.gradient(v), 5, mode="wrap") for v in (x, y))
        out = np.stack([dy, -dx], axis=1) / np.maximum(np.hypot(dx, dy), 1e-6)[:, None]
        probe = np.clip(np.stack([y, x], axis=1) + out[:, ::-1] * 4, 0, np.array(solid.shape) - 1).astype(int)
        if solid[probe[:, 0], probe[:, 1]].mean() > 0.5:
            out = -out
        for a, b in split(x, y, rng):
            at = np.arange(a, b + 1) % len(x)
            if len(at) < 12:
                continue
            if y[at[0]] > y[at[-1]] + 6:       # 붓은 위에서 아래로 긋는다
                at = at[::-1]
            # 빛은 왼쪽 위에서 온다. 아래와 등 쪽 획이 더 무겁다.
            heavy = 1 + 0.34 * np.mean(out[at] @ np.array([0.5, 0.85]))
            thin = np.clip(np.median(room[at]) / 34, 0.38, 1)
            width = wide * heavy * thin * rng.uniform(0.8, 1.25) * np.clip(len(at) / 90, 0.5, 1)
            push = max(width / 2 - np.median(room[at]) * 0.30 - 2, width * 0.06)
            sweep(pen, np.stack([x[at], y[at]], axis=1), out[at], width, push, rng)
            if len(at) > 130 and rng.random() < 0.6:       # 획 바깥으로 한 번 더 스친 마른 붓
                late = at[int(len(at) * rng.uniform(0.25, 0.5)):]
                sweep(pen, np.stack([x[late], y[late]], axis=1), out[late], width * 0.5, push + width * rng.uniform(0.55, 0.8), rng)
    ink = np.asarray(sheet.resize(solid.shape[::-1], Image.LANCZOS)).astype(float) / 255

    # 원래 있던 고른 검은 테두리는 바로 안쪽 색으로 덮어 없앤다.
    light = rgba[..., :3].mean(axis=2)
    core = (inside > 12) & (light > 48)
    iy, ix = ndimage.distance_transform_edt(~core, return_indices=True)[1]
    fade = (np.clip(1 - (inside - 9) / 4, 0, 1) * np.clip((70 - light) / 25, 0, 1) * (np.hypot(iy - np.indices(solid.shape)[0], ix - np.indices(solid.shape)[1]) < 22))[..., None]
    rgb = rgba[..., :3] * (1 - fade) + ndimage.gaussian_filter(rgba[iy, ix, :3], (1.5, 1.5, 0)) * fade
    under = np.clip(ndimage.gaussian_filter(solid.astype(float), 1.2), 0, 1) * np.minimum(rgba[..., 3] / 255 + (inside > 3), 1)
    alpha = ink + under * (1 - ink)
    color = (INK * ink[..., None] + rgb * (under * (1 - ink))[..., None]) / np.maximum(alpha, 1e-4)[..., None]
    return Image.fromarray(np.dstack([np.clip(color, 0, 255), np.clip(alpha, 0, 1) * 255]).astype("uint8"))


def paint(picture, seed, wide=25.0):
    return outline(wash(picture, seed), seed + 100, wide)
