"""고른 그림(m_*.png)의 바탕을 지우고 붓선을 입혀 enemy/와 player/에 넣는다. 사용: more_art.py [이름 일부]"""
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

import brush

HERE = Path(__file__).parent
PAGE, FOOT = 1200, 1050
# 이름: (그림, 줄이는 비율, 붓선 굵기). 여러 자세는 몸이 같은 자리에 서도록 발의 가운데를 맞춘다.
BODIES = {"subi_drift": ("m_subi", 0.32, 0), "subi_reel": ("m_subi_reel", 0.32, 0),
          "mongdal_drift": ("m_mongdal", 0.32, 30), "mongdal_reel": ("m_mongdal_reel", 0.32, 30), "mongdal_dash": ("m_mongdal_dash", 0.32, 30),
          "cheonyeo_drift": ("m_cheonyeo", 0.32, 30), "cheonyeo_reel": ("m_cheonyeo_reel", 0.32, 30), "cheonyeo_cast": ("m_cheonyeo_cast", 0.32, 30),
          "dueok_drift": ("m_dueok", 0.6, 20), "dueok_raise": ("m_dueok_raise", 0.6, 20), "dueok_slam": ("m_dueok_slam", 0.6, 20), "dueok_reel": ("m_dueok_reel", 0.6, 20)}
for number in range(1, 9):
    BODIES[f"mongdal_walk{number}"] = (f"m_mongdal_walk{number}", 0.32, 30)
    BODIES[f"dueok_walk{number}"] = (f"m_dueok_walk{number}", 0.6, 20)
BODIES |= {f"mongdal_{pose}": (f"m_mongdal_{pose}", 0.32, 30) for pose in ("crouch", "dash2", "skid")}
BODIES |= {f"cheonyeo_{pose}": (f"m_cheonyeo_{pose}", 0.32, 30) for pose in ("glide1", "glide2", "glide3", "cast1", "cast2", "throw")}
BODIES |= {f"dueok_{pose}": (f"m_dueok_{pose}", 0.6, 20) for pose in ("raise1", "slam1", "rise", "crouch", "run1", "run2", "skid", "roar1", "roar2", "roar3",
                                                                       "sweep1", "sweep2", "sweep3", "stomp1", "stomp2", "leap")}
# 몸이 크게 기울거나 다리를 뻗는 자세는 발 대신 몸 전체의 가운데를 맞춘다.
WHOLE = ("reel", "dash", "run", "skid", "leap", "stomp", "sweep", "crouch")
# 두 팔을 치켜들어 몸이 작게 그려진 자세는 다른 자세와 얼굴 크기가 같아지게 키운다.
GROW = {"dueok_leap": 1.15}
EFFECTS = {"crack": 640, "fissure": 768, "claw": 512, "roar": 640, "dust": 420}
THINGS = {"bell": ("m_bangul", 300), "fan": ("m_buchae", 340)}

HOLLOW = ("bangul", "dueok")      # 고리 안, 팔과 몸 사이처럼 막힌 틈도 뚫는 그림
MARK = (255, 0, 255)      # 저절로 뚫리지 않는 좁은 틈은 고른 그림(m_*.png)에 이 색으로 칠해 두면 뚫는다


def cut_out(name, gap=7):
    """바깥에서부터 흰 바탕을 지운다. 흰 옷으로 새지 않게 먹선의 끊긴 틈을 먼저 메운다. 수염처럼 가는 선이 많으면 gap을 줄인다."""
    rgb = np.asarray(Image.open(HERE / f"{name}.png").convert("RGB")).astype(float)
    marked = (rgb == MARK).all(axis=2)
    rgb[marked] = 255
    light = rgb.min(axis=2)
    line = light < 205
    near = ndimage.distance_transform_edt(~line) < gap      # 7이면 14픽셀 틈까지 메워진다
    parts, _ = ndimage.label(~near)
    edge = np.unique(np.concatenate([parts[0], parts[-1], parts[:, 0], parts[:, -1]]))
    outside = np.isin(parts, edge[edge > 0])
    if any(word in name for word in HOLLOW):
        blank, count = ndimage.label(light > 247)
        sizes = ndimage.sum_labels(blank > 0, blank, range(1, count + 1))
        plain = ndimage.maximum_filter(light, 3) - ndimage.minimum_filter(light, 3)
        flat = ndimage.mean(plain, blank, range(1, count + 1))
        outside |= np.isin(blank, 1 + np.nonzero((sizes > 500) & (flat < 12.0))[0])
    outside |= marked
    # 막아 둔 7픽셀을 선에 닿을 때까지 되돌린다.
    outside = ndimage.binary_dilation(outside, iterations=gap + 2, mask=light > 215)
    alpha = np.clip(ndimage.gaussian_filter((~outside).astype(float), 0.9) * 2 - 0.6, 0, 1)
    keep, count = ndimage.label(alpha > 0.4)
    sizes = ndimage.sum_labels(alpha > 0.4, keep, range(1, count + 1))
    alpha[~np.isin(keep, 1 + np.nonzero(sizes > 700)[0])] = 0
    rgb *= np.array([0.972, 0.962, 0.940])      # 한지에 어울리게 흰색을 살짝 누른다
    return Image.fromarray(np.dstack([rgb, alpha * 255]).astype("uint8"), "RGBA")


def smoke(picture):
    """먹 연기는 바탕이 흴수록 투명하게 뺀다. 두 눈은 한지보다 희게 남긴다."""
    light = np.asarray(picture.convert("L")).astype(float)
    solid = ndimage.binary_fill_holes(light < 90)
    eyes = ndimage.binary_opening(solid & (light > 200), iterations=4)
    eyes = ndimage.gaussian_filter(ndimage.binary_dilation(eyes, iterations=3).astype(float), 1.2)
    alpha = np.maximum(np.clip((242 - light) / 170, 0, 1), eyes)
    alpha[alpha < 0.03] = 0
    color = np.full(light.shape + (3,), 18.0) * (1 - eyes[..., None]) + np.array([252.0, 249, 240]) * eyes[..., None]
    return Image.fromarray(np.dstack([color, alpha * 255]).astype("uint8"), "RGBA")


def strokes(shape, angle, rng, long=60, thin=2.2):
    """angle(도) 쪽으로 길게 늘어진 마른 붓결. 0~1 사이에 고르게 퍼진다."""
    side = int(np.hypot(*shape)) + 8
    rough = ndimage.rotate(ndimage.gaussian_filter(rng.standard_normal((side, side)), (thin, long)), angle, reshape=False, mode="wrap", order=1)
    top, left = (side - shape[0]) // 2, (side - shape[1]) // 2
    rough = rough[top:top + shape[0], left:left + shape[1]]
    return rough.argsort(axis=None).argsort().reshape(shape) / rough.size


def slash_stages(alpha):
    """할퀸 자국: 오른쪽 위에서 그어 내려오다가, 그은 차례대로 말라 갈라진다."""
    rng = np.random.default_rng(4)
    yy, xx = np.mgrid[0:alpha.shape[0], 0:alpha.shape[1]].astype(float)
    ys, xs = np.nonzero(alpha > 0.5)
    along = (yy - xx - (ys - xs).min()) / np.ptp(ys - xs)      # 0 = 긋기 시작한 끝, 1 = 마지막
    hair = strokes(alpha.shape, 40, rng)
    return alpha * np.clip((0.62 + 0.16 * hair - along) / 0.03, 0, 1), alpha, alpha * np.clip((hair - 0.72 + 0.34 * along) / 0.06, 0, 1)


def wave_stages(alpha):
    """포효: 안쪽 고리부터 퍼져 나가고, 마지막에는 바깥 고리만 갈라진 붓자국으로 남는다."""
    rng = np.random.default_rng(6)
    yy, xx = np.mgrid[0:alpha.shape[0], 0:alpha.shape[1]].astype(float)
    ys, xs = np.nonzero(alpha > 0.5)
    down, over = yy - (ys.min() + ys.max()) / 2, xx - (xs.min() + xs.max()) / 2
    far, turn = np.hypot(down, over) / (np.ptp(xs) / 2), (np.arctan2(down, over) / np.pi + 1) / 2
    rough = ndimage.gaussian_filter(rng.standard_normal((420, 1440)), (1.3, 70), mode="wrap")      # 세로는 반지름, 가로는 각도. 고리를 따라 길게 마른 붓결
    rough = rough.argsort(axis=None).argsort().reshape(rough.shape) / rough.size
    hair = ndimage.map_coordinates(rough, [far * 300, turn * 1440], order=1, mode="grid-wrap")
    return alpha * np.clip((0.60 + 0.05 * hair - far) / 0.02, 0, 1), alpha, alpha * np.clip((hair - 0.52) / 0.10, 0, 1) * np.clip((far - 0.60) / 0.10, 0, 1)


STAGES = {"claw": slash_stages, "roar": wave_stages}      # 가운데 그림 한 장에서 시작과 끝을 만드는 이펙트


def effect(kind):
    """이펙트 세 장. 흰 바탕을 농도로 바꾸고, 세 장이 같은 자리에 오도록 한꺼번에 자른다."""
    pages = []
    for stage in "222" if kind in STAGES else "123":
        rgb = np.asarray(Image.open(HERE / f"m_fx_{kind}{stage}.png").convert("RGB")).astype(float)
        alpha = np.clip((240 - rgb.min(axis=2)) / 170, 0, 1)
        color = np.clip((rgb - 248 * (1 - alpha[..., None])) / np.maximum(alpha[..., None], 0.05), 0, 255)
        pages.append(Image.fromarray(np.dstack([color, alpha * 255]).astype("uint8"), "RGBA"))
    if kind in STAGES:
        for page, alpha in zip(pages, STAGES[kind](np.asarray(pages[1])[..., 3] / 255.0)):
            page.putalpha(Image.fromarray((alpha * 255).astype("uint8")))
    boxes = [Image.fromarray((np.asarray(p)[..., 3] > 60).astype("uint8")).getbbox() for p in pages]
    box = (min(b[0] for b in boxes), min(b[1] for b in boxes), max(b[2] for b in boxes), max(b[3] for b in boxes))
    wide = EFFECTS[kind]
    for stage, page in zip("123", pages):
        page = page.crop(box).convert("RGBa").resize((wide, round(wide * (box[3] - box[1]) / (box[2] - box[0]))), Image.LANCZOS).convert("RGBA")
        page.save(HERE.parent / "enemy" / f"fx_{kind}{stage}.png")
    return f"fx_{kind} {box}"


def make(name):
    if name in EFFECTS:
        return effect(name)
    if name in THINGS:
        source, tall = THINGS[name]
        picture = brush.outline(cut_out(source), 3, 16)
        picture = picture.crop(picture.getbbox())
        picture.convert("RGBa").resize((round(picture.width * tall / picture.height), tall), Image.LANCZOS).convert("RGBA").save(HERE.parent / "player" / f"{name}.png")
        return name
    source, shrink, wide = BODIES[name]
    picture = brush.outline(cut_out(source), len(name), wide) if wide else smoke(Image.open(HERE / f"{source}.png"))
    if name in GROW:
        picture = picture.convert("RGBa").resize([round(side * GROW[name]) for side in picture.size], Image.LANCZOS).convert("RGBA")
    solid = np.asarray(picture)[..., 3] > 110
    ys, xs = np.nonzero(solid)
    if wide:
        low = np.nonzero(solid[ys.max() - 130:ys.max()])[1]
        middle, foot = (low.min() + low.max()) // 2 if not any(word in name for word in WHOLE) else (xs.min() + xs.max()) // 2, ys.max()
    else:      # 수비는 꼬리를 뺀 머리가 가운데에 온다
        core = np.nonzero(ndimage.binary_opening(solid, iterations=30))
        middle, foot = int(core[1].mean()), core[0].max() + 40
    page = Image.new("RGBA", (PAGE, PAGE))
    page.paste(picture, (PAGE // 2 - int(middle), FOOT - int(foot)))
    page.convert("RGBa").resize([round(PAGE * shrink)] * 2, Image.LANCZOS).convert("RGBA").save(HERE.parent / "enemy" / f"{name}.png")
    return f"{name} {picture.getbbox()}"


if __name__ == "__main__":
    have = lambda n: all((HERE / f"m_fx_{n}{i}.png").exists() for i in ("2" if n in STAGES else "123")) if n in EFFECTS else (HERE / f"{ {**BODIES, **THINGS}[n][0] }.png").exists()
    want = [n for n in [*BODIES, *THINGS, *EFFECTS] if (not sys.argv[1:] or any(w in n for w in sys.argv[1:])) and have(n)]
    with ProcessPoolExecutor(6) as pool:
        for done in pool.map(make, want):
            print(done, flush=True)
