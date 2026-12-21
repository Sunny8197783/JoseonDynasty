"""달걀귀신 그림의 바탕을 지우고 붓선을 입혀 enemy/에 넣는다. 머리는 한지보다 흰 달걀색, 옷은 잿빛 상복."""
import ast
from pathlib import Path

import numpy as np
from PIL import Image
from scipy import ndimage

import brush

HERE = Path(__file__).parent
OUT = HERE.parent / "enemy"
PAGE, FOOT, SHRINK = 1200, 1050, 0.32
# 이름: (그림, 종이 가운데에 올 x, 바닥에 가장 가까운 옷자락 y)
POSES = {"dalgyal_drift": ("g_drift_2", 560, 890), "dalgyal_reel": ("g_reel_2", 610, 900)}

# pack.py는 불러오기만 해도 그림을 다시 만들므로 바탕 지우는 함수만 꺼내 쓴다.
tree = ast.parse((HERE / "pack.py").read_text(encoding="utf-8"))
exec(compile(ast.Module([n for n in tree.body if isinstance(n, ast.FunctionDef) and n.name == "cut_out"], []), "pack.py", "exec"))


def egg(picture):
    """가장 큰 고른 회색 덩어리가 머리다. 희게 바꾸고 아래쪽에 옅은 먹 그늘을 준다."""
    p = np.asarray(picture).astype(float)
    light = p[..., :3].mean(axis=2)
    flat = (np.abs(ndimage.uniform_filter(light, 9) - light) < 3) & (light > 165) & (light < 225) & (p[..., 3] > 250)
    flat = ndimage.binary_opening(flat, iterations=6)
    parts, count = ndimage.label(flat)
    head = parts == 1 + np.argmax(ndimage.sum_labels(flat * (np.indices(flat.shape)[0] < 420), parts, range(1, count + 1)))
    head = ndimage.binary_fill_holes(ndimage.binary_dilation(head, iterations=9)) & (light > 60)
    ys, xs = np.nonzero(head)
    yy, xx = np.indices(head.shape)
    across, down = (xx - xs.mean()) / np.ptp(xs) * 2, (yy - ys.mean()) / np.ptp(ys) * 2
    rng = np.random.default_rng(4)
    shade = np.clip((across * 0.5 + down * 0.85 - 0.25 + 0.16 * brush.noise(head.shape, 60, rng)) / 0.8, 0, 1)
    soft = ndimage.gaussian_filter(head.astype(float), 1.5)[..., None]
    color = np.array([250, 247, 238]) - shade[..., None] * np.array([84, 84, 78])
    p[..., :3] = p[..., :3] * (1 - soft) + color * soft
    return Image.fromarray(p.astype("uint8"), "RGBA")


def no_hands(picture):
    """소매 밖으로 나온 살색 손을 지운다."""
    p = np.asarray(picture).copy()
    skin = ndimage.binary_dilation((p[..., 0].astype(int) - p[..., 2] > 12) & (p[..., 3] > 100), iterations=9)
    skin[:, 330:] = False
    p[skin, 3] = 0
    parts, count = ndimage.label(p[..., 3] > 60)
    p[parts != 1 + np.argmax(ndimage.sum_labels(p[..., 3] > 60, parts, range(1, count + 1)))] = 0
    return Image.fromarray(p)


for name, (source, middle, foot) in POSES.items():
    picture = no_hands(cut_out(Image.open(HERE / f"{source}.png")))
    picture = brush.outline(egg(picture), len(name), 38)
    page = Image.new("RGBA", (PAGE, PAGE))
    page.paste(picture, (PAGE // 2 - middle, FOOT - foot))
    page.convert("RGBa").resize([round(PAGE * SHRINK)] * 2, Image.LANCZOS).convert("RGBA").save(OUT / f"{name}.png")
