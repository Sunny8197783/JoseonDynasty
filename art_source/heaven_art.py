"""주인공에게서 나가지 않는 공격들의 그림: 벼락, 먹구름, 그을음, 신칼, 장승과 그 울림, 호랑이. 모두 player/에 넣는다."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

import brush
from more_art import cut_out

HERE = Path(__file__).parent
OUT = HERE.parent / "player"
INK = (20, 17, 21)
rng = np.random.default_rng(61)


def small(picture, name, tall, crop=True):
    if crop:
        picture = picture.crop(picture.getbbox())
    picture.convert("RGBa").resize((round(picture.width * tall / picture.height), tall), Image.LANCZOS).convert("RGBA").save(OUT / f"{name}.png")


def crooked(start, end, bends, sway):
    """start에서 end까지 꺾이며 내려가는 길"""
    t = np.sort(np.r_[0, rng.uniform(0.06, 0.94, bends), 1])
    line = np.array(start) + (np.array(end) - np.array(start)) * t[:, None]
    side = np.where(np.arange(len(t)) % 2 == 0, 1, -1) * rng.uniform(0.45, 1, len(t)) * sway
    line[1:-1, 0] += side[1:-1]
    return line


def blade(path, widths):
    """꺾인 길을 따라 폭이 변하는 뾰족한 다각형. 붓을 꺾을 때처럼 모서리마다 두꺼워진다."""
    way = np.gradient(path, axis=0)
    way /= np.hypot(*way.T)[:, None]
    side = np.stack([-way[:, 1], way[:, 0]], axis=1) * np.array(widths)[:, None]
    return [tuple(p) for p in np.r_[path + side, (path - side)[::-1]]]


def bolt(number):
    """벼락 한 줄기: 굵은 먹 획 한가운데가 하얗게 빛난다. 아래 끝이 떨어진 자리다."""
    wide, high = 760, 1360
    main = crooked((wide / 2 + rng.uniform(-50, 50), -40), (wide / 2, high - 6), 9, 92)
    main[1:-1, 1] = np.linspace(-40, high, len(main))[1:-1] + rng.uniform(-34, 34, len(main) - 2)
    thick = np.linspace(40, 25, len(main)) * rng.uniform(0.75, 1.3, len(main))
    thick[-1] = 3
    shapes = [(main, thick)]
    for at in (2, 4, 5, 7):
        way = 1 if main[at][0] > main[at - 1][0] else -1
        far = rng.uniform(130, 230)
        twig = crooked(main[at], (np.clip(main[at][0] + way * far, 24, wide - 24), main[at][1] + far * rng.uniform(0.7, 1.2)), 2, 30)
        shapes.append((twig, np.linspace(21, 1.5, len(twig))))
    ink, core = (Image.new("L", (wide, high)) for _ in range(2))
    for path, widths in shapes:
        ImageDraw.Draw(ink).polygon(blade(path, widths), fill=255)
        ImageDraw.Draw(core).polygon(blade(path, np.clip(np.array(widths) * 0.62 - 4, 0, None)), fill=255)
    rough = ndimage.gaussian_filter(rng.normal(size=(high, wide)), 3.0)
    rough /= rough.std()
    def torn(mask, much):
        return np.clip((ndimage.gaussian_filter(np.asarray(mask).astype(float) / 255, 3) - 0.5 + much * rough) * 5 + 0.5, 0, 1)
    body, light = torn(ink, 0.09), torn(core, 0.05)[..., None]
    color = np.array(INK, float) * (1 - light) + np.array([255.0, 253, 244]) * light
    small(Image.fromarray(np.dstack([color, body * 255]).astype("uint8"), "RGBA"), f"bolt_{number}", 360, crop=False)


def scorch():
    """그을음 세 장: 떨어진 순간의 하얀 불빛, 검게 탄 자국, 말라 부서진 자국"""
    rgb = np.asarray(Image.open(HERE / "m_fx_scorch2.png").convert("L")).astype(float)
    alpha = np.clip((238 - rgb) / 170, 0, 1)
    ys, xs = np.nonzero(ndimage.binary_opening(alpha > 0.7, iterations=20))
    middle, half = np.array([ys.mean(), xs.mean()]), 420
    yy, xx = np.mgrid[0:1024, 0:1024]
    far = np.hypot(yy - middle[0], xx - middle[1])
    grain = ndimage.gaussian_filter(rng.normal(size=(1024, 1024)), 5)
    grain /= grain.std()
    light = np.clip(1.25 - far / (150 + 26 * grain), 0, 1)
    for stage in "123":
        color, a = np.broadcast_to(np.array(INK, float), (1024, 1024, 3)), alpha
        if stage == "1":
            color = color * (1 - light[..., None]) + np.array([255.0, 252, 240]) * light[..., None]
            a = np.maximum(alpha, light)
        elif stage == "3":
            a = alpha * np.clip(0.55 + 0.35 * ndimage.gaussian_filter(grain, 6) * 8, 0, 1)
        page = Image.fromarray(np.dstack([color, a * 255]).clip(0, 255).astype("uint8"), "RGBA")
        y, x = middle
        small(page.crop([round(v) for v in (x - half, y - half, x + half, y + half)]), f"scorch_{stage}", 320, crop=False)


def pound(side=768):
    """장승이 구를 때 바닥에 번지는 먹 고리"""
    yy, xx = np.mgrid[0:side, 0:side] - (side - 1) / 2
    far, turn = np.hypot(xx, yy) / (side / 2), np.arctan2(yy, xx)
    total = np.zeros((side, side))
    for middle, half, dry in ((0.86, 0.075, 0.3), (0.70, 0.03, 0.8)):
        table = ndimage.gaussian_filter(rng.normal(size=(14, 720)), (0.6, 22), mode="wrap")
        table /= table.std()
        lane = ((far - middle) / half + 1) / 2 * 13
        grain = ndimage.map_coordinates(table, [lane, (turn + np.pi) / (2 * np.pi) * 719], order=1, mode="nearest")
        total = np.maximum(total, np.clip((1 - np.abs(far - middle) / half) * 4, 0, 1) * np.clip((grain + 1.5 - dry) * 2, 0, 1))
    page = np.dstack([np.broadcast_to(np.array(INK, float), (side, side, 3)), total * 215]).astype("uint8")
    Image.fromarray(page, "RGBA").resize((384, 384), Image.LANCZOS).save(OUT / "pound.png")


def jangseung():
    """통나무 얼굴(m_totem)에 사모와 부라린 눈썹을 얹고, 몸통에 천하대장군이라고 쓴다."""
    face = Image.open(HERE / "m_totem.png").convert("RGB")
    page = Image.new("RGB", (face.width, face.height + 160), "white")
    page.paste(face, (0, 160))
    pen = ImageDraw.Draw(page)
    wood, black, dark = (112, 98, 92), INK, (44, 41, 46)
    pen.rectangle([300, 190, 720, 300], fill="white")
    pen.rounded_rectangle([352, 258, 670, 330], 26, fill=black)                      # 모자 테
    pen.rounded_rectangle([362, 268, 660, 318], 20, fill=dark)
    pen.polygon([(384, 270), (398, 120), (452, 66), (572, 66), (624, 120), (638, 270)], fill=black)
    pen.polygon([(396, 264), (409, 128), (458, 78), (566, 78), (613, 128), (626, 264)], fill=dark)
    pen.line([(400, 176), (622, 176)], fill=black, width=12)
    for side in (-1, 1):      # 양옆으로 뻗은 날개
        x = 511 + side * 215
        pen.line([(511 + side * 110, 226), (x, 222)], fill=black, width=20)
        pen.ellipse([x - 88, 176, x + 88, 264], fill=black)
        pen.ellipse([x - 76, 188, x + 76, 252], fill=dark)
        inner, outer = (511 + side * 24, 452), (511 + side * 128, 384)
        pen.line([(511 + side * 40, 404), (511 + side * 122, 412)], fill=wood, width=44)      # 웃는 눈썹을 지운다
        pen.polygon([inner, (inner[0] + side * 4, inner[1] - 40), (outer[0], outer[1] - 26), (outer[0] + side * 12, outer[1] + 8)], fill=black)
    letters = ImageFont.truetype(str(HERE.parent / "ui/font/NanumBrushScript-Regular.ttf"), 104)
    for i, letter in enumerate("천하대장군"):
        pen.text((511, 832 + i * 66), letter, font=letters, fill=black, anchor="mm", stroke_width=3, stroke_fill=black)
    page.save(HERE / "m_jangseung.png")


def thing(source, name, tall, wide=14):
    small(brush.outline(cut_out(source), 7, wide), name, tall)


def tiger(tall=300):
    """달리는 네 장. 몸이 튀지 않게 몸통 한가운데와 발바닥 높이를 맞춘다."""
    pages = []
    for number in "1234":
        p = np.asarray(cut_out(f"m_tiger_run{number}")).copy()
        head = np.asarray(cut_out(f"m_tiger_run{number}", 2)).copy()      # 얼굴 쪽은 수염 사이에 흰 바탕이 끼지 않게 바싹 지운다
        thin = ndimage.binary_opening(head[..., 3] > 110, iterations=5)
        head[~ndimage.binary_dilation(thin, iterations=8)] = 0
        p[:, :300] = head[:, :300]
        picture = brush.outline(Image.fromarray(p), 5, 12)
        solid = np.asarray(picture)[..., 3] > 110
        core = np.nonzero(ndimage.binary_opening(solid, iterations=46))
        page = Image.new("RGBA", (1500, 1100))
        page.paste(picture, (750 - int(core[1].mean()), 1000 - int(np.nonzero(solid)[0].max())))
        pages.append(page)
    boxes = [p.getbbox() for p in pages]
    half = max(max(750 - b[0], b[2] - 750) for b in boxes)
    top = min(b[1] for b in boxes)
    for number, page in zip("1234", pages):
        small(page.crop((750 - half, top, 750 + half, 1006)), f"tiger_{number}", tall * 2 // 3, crop=False)


if __name__ == "__main__":
    for i in (1, 2, 3):
        bolt(i)
    pound()
    scorch()
    thing("m_cloud", "cloud", 150)
    thing("m_sinkal", "sinkal", 340)
    jangseung()
    thing("m_jangseung", "jangseung", 380)
    tiger()
    small(Image.open(OUT / "bell.png"), "rite_bell", 84)      # 무당이 손에 쥔 방울
    print("완료")
