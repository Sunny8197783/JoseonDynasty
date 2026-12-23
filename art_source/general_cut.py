"""장군 내림의 몸(awaken/general.png)에서 들어 올린 팔의 소매를 다시 그리고, 칼자루 위에 얹을 주먹(awaken/general_fist.png)과
장군이 쥐는 큰 신칼(awaken/general_blade.png)을 만든다. 다시 실행해도 같은 그림이 나온다. 얼굴은 건드리지 않는다(먹 연기에 가려 보이지 않는다)."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.interpolate import splev, splprep

from paper_cut import ROOT, soft

INK, PAPER = np.array([33.0, 30, 33]), np.array([240.0, 233, 218])
FINE = 4      # 네 배로 그려 줄인다


def curve(points, many=160):
    points = np.array(points, float).T
    knots, _ = splprep(points, s=0, k=min(3, points.shape[1] - 1))
    return np.stack(splev(np.linspace(0, 1, many), knots), axis=1)


def inside(size, points):
    page = Image.new("L", (size[0] * FINE, size[1] * FINE), 0)
    ImageDraw.Draw(page).polygon([tuple(p) for p in np.asarray(points) * FINE], fill=255)
    return np.asarray(page.resize(size, Image.LANCZOS)) / 255.0


def stroke(size, points, thick):
    """붓으로 그은 굽은 선. thick은 처음부터 끝까지의 굵기"""
    line = curve(points)
    fat = np.interp(np.linspace(0, 1, len(line)), np.linspace(0, 1, len(thick)), thick)
    page = Image.new("L", (size[0] * FINE, size[1] * FINE), 0)
    pen = ImageDraw.Draw(page)
    for (x, y), wide in zip(line * FINE, fat * FINE / 2):
        pen.ellipse([x - wide, y - wide, x + wide, y + wide], fill=255)
    return np.asarray(page.resize(size, Image.LANCZOS)) / 255.0


def sleeve(body):
    """흐릿하게 문지른 자리와 뚝 잘린 소매 밑을 지우고, 손목이 들어간 소매 부리와 둥근 밑선을 새로 긋는다. 그림은 먹 한 빛깔이고 짙기는 알파다."""
    page = np.asarray(body).astype(float)
    size = body.size
    ink = page[..., 3] / 255
    bottom = [(24, 447), (40, 461), (58, 474), (78, 483), (100, 485), (122, 479), (145, 467)]
    lost = inside(size, [(38, 380), (58, 374), (62, 384), (66, 402), (80, 404), (96, 398), (112, 404), (122, 420), (124, 440), (143, 452), (144, 470)] + bottom[::-1] + [(20, 446), (24, 443), (42, 440), (43, 428), (39, 412)])
    ink = ink * (1 - np.clip(inside(size, [(24, 452), (58, 477), (78, 486), (100, 488), (122, 482), (138, 474), (136, 505), (60, 505), (20, 470)]) * 1.5, 0, 1))      # 소매 밖의 찌꺼기
    yy, xx = np.mgrid[0:size[1], 0:size[0]].astype(float)
    # 소매 천: 위는 밝고 아래로 갈수록 그늘지며, 붓 자국이 번진다
    wash = 0.12 + 0.40 * np.clip((yy - 400) / 74, 0, 1) ** 1.1 + 0.035 * soft((size[1], size[0]), 9) + 0.02 * soft((size[1], size[0]), 3)
    wash += 0.10 * np.clip((soft((size[1], size[0]), 14) - 0.2), 0, 0.6) * np.clip((yy - 410) / 40, 0, 1)
    blend = np.clip(ndimage.gaussian_filter(lost, 2.2) * 1.15, 0, 1) * (lost > 0.02)
    ink = ink * (1 - blend) + np.clip(wash, 0.08, 0.62) * blend
    rim_in, rim_out = [(66, 398), (63, 412), (56, 424), (47, 432), (36, 438)], [(69, 416), (64, 430), (55, 440), (45, 444), (34, 448)]
    band = curve(rim_in).tolist() + curve(rim_out).tolist()[::-1]
    ink = np.where(inside(size, band) > 0.5, 0.10, ink)      # 소매 부리의 밝은 단
    hole = inside(size, [(38, 392), (62, 384)] + curve(rim_in).tolist() + [(30, 434), (30, 410)])
    ink = ink * (1 - hole) + np.clip(0.93 + 0.03 * soft((size[1], size[0]), 5), 0, 1) * hole      # 소매 속의 어둠
    wrist = inside(size, [(24, 385), (36, 379), (58, 373), (62, 385), (63, 402), (56, 417), (47, 416), (38, 398)])
    ink = ink * (1 - wrist)      # 손목은 종이 그대로
    ink = np.maximum(ink, 0.22 * wrist * np.clip((yy - 392) / 22, 0, 1))      # 소매 속으로 들며 그늘진다
    for points, thick in (([(20, 383), (30, 389), (39, 397), (47, 416)], (3.5, 4, 3)), ([(58, 374), (63, 386), (64, 402)], (2.4, 3)), ([(66, 380), (67, 392), (66, 401), (62, 414), (55, 424), (45, 431), (34, 437), (27, 432)], (4, 5, 4.5, 5)),
                          ([(80, 372), (78, 392), (73, 408), (67, 424), (57, 437), (46, 443), (34, 448), (24, 446)], (2, 2.2, 3, 4, 5)), (bottom, (6.5, 7, 7.5, 6.5, 6, 7)),
                          ([(76, 444), (92, 452), (112, 452)], (0.8, 2.6, 0.6)), ([(66, 456), (80, 466), (100, 468)], (0.6, 2.2, 0.5))):
        ink = np.maximum(ink, 0.97 * stroke(size, points, thick))
    for x, y in ((93, 418), (88, 436)):      # 소매에도 갑옷의 징이 이어진다
        far = np.hypot(xx - x, yy - y)
        ink = np.maximum(ink * (1 - 0.8 * np.clip(3.2 - far, 0, 1)), 0.95 * np.clip(1.6 - np.abs(far - 3.4), 0, 1))
    keep = np.maximum.reduce([blend, wrist, hole, (ink * 255 != page[..., 3]).astype(float)])[..., None] > 0.02
    page[..., :3] = np.where(keep, INK, page[..., :3])
    page[..., 3] = np.clip(ink, 0, 1) * 255
    return Image.fromarray(page.round().astype("uint8"), "RGBA")


def fist(body):
    """칼자루를 감싸 쥔 주먹만 오려 종이빛으로 채운다. 자리는 몸 그림과 같다."""
    shape = inside(body.size, curve([(4, 343), (6, 330), (12, 318), (24, 313), (38, 320), (44, 313), (52, 310), (58, 318), (62, 328), (67, 345), (62, 362), (57, 374), (40, 379), (30, 382), (19, 383), (12, 370), (7, 356), (4, 343)], 400))
    shape = ndimage.minimum_filter(shape, 3)      # 먹선 밖으로 종이빛이 비어져 나오지 않게
    ink = np.asarray(body)[..., 3:4] / 255.0
    color = PAPER * (1 - ink) + INK * ink
    out = Image.fromarray(np.dstack([color, np.clip(shape, 0, 1) * 255]).round().astype("uint8"), "RGBA")
    return out.crop((0, 300, 76, 392))


def blade():
    """신칼(player/sinkal.png)의 날은 길고 넓게, 술은 짧게. 날 안쪽은 종이빛으로 꽉 채운다."""
    small = Image.open(ROOT / "player/sinkal.png").convert("RGBA")
    page = Image.new("RGBA", (190, 700))
    middle = 95
    for top, low, wide, tall, at in ((226, 340, 1.05, 1.15, 524), (0, 227, 2.0, 2.35, 0)):
        part = small.crop((0, top, 90, low))
        part = part.resize((round(90 * wide), round((low - top) * tall)), Image.LANCZOS)
        page.alpha_composite(part, (round(middle - 43 * wide), at))
    look = np.asarray(page).astype(float)
    solid = ndimage.binary_fill_holes(look[..., 3] > 90)
    solid[520:] = look[520:, :, 3] > 90
    full = ndimage.gaussian_filter(solid.astype(float), 0.7)
    part = look[..., 3:] / 255
    look[..., :3] = look[..., :3] * part + PAPER * (1 - part)
    look[..., 3] = np.maximum(look[..., 3], full * 255)
    return Image.fromarray(look.round().astype("uint8"), "RGBA")


if __name__ == "__main__":
    body = sleeve(Image.open(ROOT / "awaken/general.png").convert("RGBA"))
    body.save(ROOT / "awaken/general.png", optimize=True)
    fist(body).save(ROOT / "awaken/general_fist.png", optimize=True)
    blade().save(ROOT / "awaken/general_blade.png", optimize=True)
    print("장군의 소매와 주먹과 큰 신칼")
