"""중간 보스 그림을 다듬어 enemy/에 넣는다. 사용: mid_cut.py [fox] [saja]  (없으면 둘 다)
구미호는 여기서 꼬리를 모두 떼어 내고, 게임에서 아홉 꼬리를 붙인다. 저승사자는 mid_saja.py가 맡는다."""
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from paper_cut import INK, LIGHT, ROOT, picked

OUT = ROOT / "enemy"
WHITE = np.array([252.0, 249, 241])      # 흰 털과 흰 얼굴. 한지보다 조금 밝다
SIZE, FOOT = 512, (250, 468)      # 나오는 그림의 크기와 발이 닿는 점

# 자세마다: 본 그림, 지울 꼬리의 둘레, 끊긴 엉덩이 선을 잇는 획, 꼬리가 나는 점, (크기, 도는 각도), 본 그림에서 FOOT에 올 점
FOX = {
    "walk1": ("fox_walk1_1", [(712, 520), (722, 538), (738, 564), (753, 592), (759, 625), (758, 668), (758, 703), (766, 718), (784, 737), (815, 752), (1023, 800), (1023, 400), (740, 440)],
              [], (728, 578), (0.98, 0), (405, 930)),
    "walk2": ("fox_walk2_1", [(738, 556), (742, 580), (748, 610), (748, 650), (746, 690), (741, 705), (741, 730), (752, 742), (800, 752), (1023, 800), (1023, 400), (770, 500)],
              [(712, 535), (728, 556), (738, 580), (744, 606)], (722, 585), (0.92, 6), (412, 887)),
    "walk3": ("fox_walk3_1", [(676, 536), (690, 556), (706, 581), (721, 610), (724, 650), (726, 690), (734, 727), (752, 744), (782, 760), (1023, 800), (1023, 380), (700, 380)],
              [], (694, 592), (1.05, 0), (402, 940)),
    "crouch": ("fox_crouch_2", [(560, 382), (610, 390), (655, 407), (706, 443), (739, 474), (765, 509), (774, 527), (786, 548), (810, 600), (1023, 600), (1023, 100), (560, 100)],
               [], (742, 512), (0.98, 0), (412, 936)),
    "run": ("fox_run_2", [(733, 420), (748, 452), (773, 473), (794, 497), (806, 530), (810, 560), (818, 588), (840, 596), (1023, 596), (1023, 300), (740, 300)],
            [(712, 437), (732, 444), (752, 460), (772, 480)], (752, 480), (0.95, 0), (430, 800)),
    "reel": ("fox_reel_2", [(708, 566), (717, 594), (726, 625), (729, 660), (729, 700), (731, 733), (747, 750), (785, 764), (1023, 780), (1023, 400), (740, 400)],
             [(692, 572), (707, 594), (718, 624)], (702, 612), (0.98, 0), (470, 930)),
    "howl": ("fox_howl_1", [(703, 632), (711, 660), (716, 690), (719, 720), (724, 741), (737, 755), (753, 766), (775, 776), (1023, 800), (1023, 560), (730, 590)],
             [], (702, 690), (0.92, 0), (520, 948)),
}
TAIL_LONG, TAIL_WIDE = 250, 76
# 부채꼴의 가운데 방향과 벌어지는 각도, 끝이 말리는 각도, 꼬리 길이. fox_tails.gd와 같은 값이다.
AIM, SPREAD, CURL, LONG = 52, 70, 46, 250


def solid(page, gap=5):
    """둘레가 이어진 그림의 속을 채운 모양(0~1). gap은 끊긴 선을 이어 주는 폭"""
    dark = page @ LIGHT < 205
    closed = ndimage.binary_closing(np.pad(dark, 30), iterations=gap)[30:-30, 30:-30]
    parts, _ = ndimage.label(~closed)
    edge = np.unique(np.concatenate([parts[0], parts[-1], parts[:, 0], parts[:, -1]]))
    body = ~np.isin(parts, edge[edge > 0])
    body = ndimage.binary_opening(body, iterations=1) | dark
    parts, count = ndimage.label(body)      # 따로 떨어진 티끌은 버린다
    if count > 1:
        body = parts == 1 + np.argmax(ndimage.sum_labels(body, parts, range(1, count + 1)))
    return ndimage.gaussian_filter(body.astype(float), 0.8)


def tint(page):
    """흰 종이는 흰 털빛으로, 검은 선은 먹빛으로"""
    light = np.clip((page @ LIGHT / 255 - 0.02) / 0.95, 0, 1)[..., None]
    return INK * (1 - light) + WHITE * light


def rgba(color, alpha):
    return Image.fromarray(np.dstack([color, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")


def placed(picture, share, turn, middle, size=SIZE, foot=FOOT):
    """middle이 foot에 오도록 줄이고 돌려 놓는다. 점을 옮기는 함수도 함께 돌려준다."""
    k, a = share * size / 1024, np.radians(turn)
    spin = np.array([[np.cos(a), np.sin(a)], [-np.sin(a), np.cos(a)]])      # 시계 반대쪽으로 돈다
    back = np.linalg.inv(spin) / k
    fine = 2      # 두 배로 그려 줄인다
    m = back / fine
    shift = np.array(middle) - back @ np.array(foot)
    big = picture.convert("RGBa").transform((size * fine, size * fine), Image.AFFINE, (m[0, 0], m[0, 1], shift[0], m[1, 0], m[1, 1], shift[1]), Image.BICUBIC)
    move = lambda at: tuple(float(v) for v in np.round(spin @ (np.array(at) - middle) * k + foot, 1))
    return big.resize((size, size), Image.LANCZOS).convert("RGBA"), move


def fox():
    roots = {}
    for name, (source, off, line, root, (share, turn), middle) in FOX.items():
        picture = picked(source)
        pen = ImageDraw.Draw(picture)
        pen.polygon(off, fill="white")
        for (a, b), fat in zip(zip(line, line[1:]), (9, 10, 9)):
            pen.line([a, b], fill=(12, 10, 12), width=fat)
            pen.ellipse([b[0] - fat / 2, b[1] - fat / 2, b[0] + fat / 2, b[1] + fat / 2], fill=(12, 10, 12))
        page = np.asarray(picture).astype(float)
        done, move = placed(rgba(tint(page), solid(page)), share, turn, middle)
        done.save(OUT / f"gumiho_{name}.png")
        roots[name] = move(root)
    print("꼬리가 나는 점", roots)
    small = tail(TAIL_LONG, TAIL_WIDE)
    small.save(OUT / "gumiho_tail.png")
    tail(560, 120).save(OUT / "gumiho_tail_long.png")
    portrait(Image.open(OUT / "gumiho_walk1.png"), small, roots["walk1"]).save(OUT / "gumiho_drift.png")


def portrait(body, one, root):
    """귀신 정보에 보일 그림. 게임의 fox_tails.gd와 같은 부채꼴로 아홉 꼬리를 붙인다."""
    fine, wide = 2, 672      # 꼬리가 잘리지 않게 오른쪽을 넓힌다
    page = Image.new("RGBA", (wide * fine, SIZE * fine))
    for i in sorted(range(9), key=lambda i: -abs(i - 4)):
        side = (i - 4) / 4
        page.alpha_composite(strip(one, np.array(root) * fine, AIM + SPREAD * side, side, LONG * (1 - 0.10 * abs(side)) * fine, page.size))
    page = page.resize((wide, SIZE), Image.LANCZOS)
    page.alpha_composite(body)
    return page


def strip(one, root, turn, side, long, size):
    """휘어진 꼬리 한 가닥. 뿌리에서는 모여 나와 끝으로 갈수록 벌어진다."""
    look = np.asarray(one).astype(float)
    steps, wide = int(long * 1.6), int(long * one.width / one.height * 1.6)
    t = np.linspace(0, 1, steps)
    way = np.radians(AIM + (turn - AIM) * (0.45 + 0.80 * t) + CURL * side * t ** 2)
    step = long / steps
    xs, ys = root[0] + np.cumsum(np.cos(way)) * step, root[1] - np.cumsum(np.sin(way)) * step
    across = (np.arange(wide) / (wide - 1) - 0.5) * long * one.width / one.height
    px = xs[:, None] + np.sin(way)[:, None] * across[None, :]
    py = ys[:, None] + np.cos(way)[:, None] * across[None, :]
    row, col = np.meshgrid((1 - t) * (one.height - 1), np.linspace(0, one.width - 1, wide), indexing="ij")
    out = np.zeros((size[1], size[0], 4))
    ix, iy = px.round().astype(int), py.round().astype(int)
    keep = (ix >= 0) & (iy >= 0) & (ix < size[0]) & (iy < size[1])
    for k in range(4):
        out[iy[keep], ix[keep], k] = ndimage.map_coordinates(look[..., k], [row, col], order=1)[keep]
    return Image.fromarray(out.clip(0, 255).astype("uint8"), "RGBA")


def tail(long, wide):
    """곧게 편 꼬리 한 가닥. 위가 끝, 아래가 뿌리. 뿌리는 가늘고 가운데가 부풀게 폭을 바꾼다."""
    page = np.asarray(picked("fox_tail_1")).astype(float)
    alpha = solid(page, 7)
    rows = np.nonzero(alpha.max(axis=1) > 0.5)[0]
    top, low = rows[0], rows[-1]
    inside = alpha[top:low + 1] > 0.5
    left, right = inside.argmax(axis=1).astype(float), inside.shape[1] - 1.0 - inside[:, ::-1].argmax(axis=1)
    middle = ndimage.gaussian_filter1d((left + right) / 2, 14)
    half = ndimage.gaussian_filter1d((right - left) / 2, 14)
    fine = 3
    t = np.linspace(0, 1, long * fine)      # 0 = 끝, 1 = 뿌리
    at = np.interp(t, [0, 0.24, 1], [0, 0.13, 1]) * (low - top)      # 검은 끝을 늘려 작은 화면에서도 하나하나 세어진다
    shape = np.sin(np.pi * t ** 0.86) ** 0.86 * (1 - 0.18 * t)
    shape = np.maximum(shape / shape.max(), 0.30 * np.clip((t - 0.5) * 2, 0, 1)) * 0.94      # 뿌리는 3할 굵기로 끝난다
    old = np.interp(at, np.arange(len(half)), half)
    across = np.linspace(-1, 1, wide * fine)
    grow = np.maximum(old, 6) / np.maximum(shape, 0.05)
    xs = np.interp(at, np.arange(len(middle)), middle)[:, None] + across[None, :] * grow[:, None]
    ys = np.repeat((at + top)[:, None], wide * fine, axis=1)
    take = lambda layer: ndimage.map_coordinates(layer, [ys, xs], order=1, mode="nearest")
    color, sheer = tint(page), take(alpha)
    shade = np.clip((t - 0.78) / 0.22, 0, 1)[:, None] * 0.30      # 뿌리 쪽은 몸에 가려 조금 어둡다
    shown = np.dstack([take(color[..., k]) for k in range(3)]) * (1 - shade[..., None]) + INK * shade[..., None]
    return rgba(shown, sheer).convert("RGBa").resize((wide, long), Image.LANCZOS).convert("RGBA")


if __name__ == "__main__":
    asked = sys.argv[1:] or ["fox", "saja"]
    import mid_saja
    import mid_things
    if "fox" in asked:
        fox()
        mid_things.fox_things()
    if "saja" in asked:
        mid_saja.make()
        mid_things.saja_things()
