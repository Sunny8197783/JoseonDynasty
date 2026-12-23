"""깨달음 여섯의 삽화(awaken/pages/*.png)와 장군신의 몸."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import more_art
from paper_cut import art, fit, on_paper, picked, soft, wipe

INK_LINE, RED, GOLD = (30, 27, 31), (168, 36, 48), (206, 158, 62)


def mended(picture, hole):
    """구멍을 둘레의 먹이 스며든 듯 메운다."""
    page = np.asarray(picture.convert("RGB")).astype(float)
    page[hole] = page[ndimage.binary_dilation(hole, iterations=4) & ~hole].mean(axis=0)
    for _ in range(500):
        page[hole] = ndimage.uniform_filter(page, (3, 3, 0))[hole]
    return Image.fromarray(page.clip(0, 255).astype("uint8"))


def general():
    """장군신의 몸. 얼굴은 투구 밑의 먹안개에 잠겨 보이지 않는다. 들고 있던 도끼는 지우고, 휘두를 월도를 따로 쥐여 준다."""
    body = picked("general_veil_1")
    shaft = Image.new("L", body.size, 0)      # 소매 앞을 지나던 자루. 둘레의 먹으로 메운다.
    ImageDraw.Draw(shaft).polygon([(267, 452), (293, 443), (301, 478), (324, 562), (322, 570), (296, 572), (286, 548), (274, 494)], fill=255)
    body = mended(body, np.asarray(shaft) > 0)
    ImageDraw.Draw(body).line([(292, 562), (308, 571), (326, 573)], fill=(12, 12, 12), width=6, joint="curve")      # 끊긴 소매 밑선
    wipe(body, [(0, 0), (300, 0), (300, 180), (330, 300), (300, 371), (284, 371), (275, 375), (272, 385), (262, 380), (252, 376), (242, 378), (231, 388), (0, 394)],
         [(297, 578), (322, 577), (346, 660), (362, 706), (372, 760), (338, 780), (316, 720)])
    page = np.asarray(on_paper(body)).astype(float)
    yy, xx = np.mgrid[0:page.shape[0], 0:page.shape[1]].astype(float)
    ragged = 26 * soft(page.shape[:2], 22)
    page[..., 3] *= np.clip((800 + ragged - yy) / 230, 0, 1)      # 허리 아래는 안개로 풀린다
    page[..., 3] *= np.maximum(np.clip((xx + 0.4 * ragged - 318) / 70, 0, 1), np.clip((yy - 366) / 6, 0, 1))      # 도끼를 지운 자리에서 잘린 먹안개를 푼다
    return Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA")


def page_general():
    page = Image.new("RGB", (1024, 1024), "white")
    behind = fit(general(), 760, 800)
    page.paste(behind, (170, 0), behind)
    blade = fit(more_art.cut_out("_m_woldo_22"), 900, 900).rotate(-74, Image.BICUBIC, expand=True)
    page.paste(blade, (60, 20), blade)
    kneeling = picked("page_general_11").crop((360, 715, 690, 1010))
    mask = np.asarray(kneeling).max(axis=2) < 92      # 뒤의 먹 연기는 빼고 사람만
    mask |= np.ptp(np.asarray(kneeling).astype(int), axis=2) > 34
    mask = ndimage.binary_fill_holes(ndimage.binary_opening(ndimage.binary_closing(mask, iterations=3), iterations=3))
    parts, _ = ndimage.label(mask)
    mask = parts == np.argmax(np.bincount(parts.ravel())[1:]) + 1
    page.paste(kneeling, (350, 690), Image.fromarray((ndimage.gaussian_filter(mask.astype(float), 0.8) * 255).astype("uint8")))
    return page


def blade(page, guard, way, long, wide, bend):
    """휜 외날(환도). guard에서 way로 뻗고, 끝이 칼등 쪽(bend의 부호)으로 휜다. 칼등을 따라 홈이 하나 지난다."""
    big = page.resize((page.width * 2, page.height * 2), Image.LANCZOS)
    pen, ink = ImageDraw.Draw(big), (30, 27, 31)
    way = np.array(way, float) / np.hypot(*way)
    side = np.array([-way[1], way[0]]) * np.sign(bend)      # 칼등 쪽
    t = np.linspace(0, 1, 120)
    spine = np.array(guard) + np.outer(t * long, way) + np.outer(abs(bend) * t ** 2, side)
    thick = wide * (1 - 0.14 * t) * np.sqrt(np.clip(1 - np.clip((t - 0.90) / 0.10, 0, 1) ** 2, 0, 1))
    edge = spine - thick[:, None] * side
    shape = [tuple(v * 2) for v in np.concatenate([spine, edge[::-1]])]
    pen.polygon(shape, fill="white")
    groove = [spine[8:100] - side * wide * k for k in (0.16, 0.34)]
    pen.polygon([tuple(v * 2) for v in np.concatenate([groove[0], groove[1][::-1]])], fill=(176, 174, 172))
    pen.line([tuple(v * 2) for v in groove[0]], fill=(92, 88, 90), width=max(2, round(wide * 0.10)))
    press = 0.8 + 0.35 * np.abs(np.sin(np.linspace(0, 9, len(shape)))) ** 0.6      # 눌렀다 떼는 붓
    for i in range(len(shape)):
        x, y = shape[i]
        r = wide * 0.115 * press[i] * 1.3
        pen.ellipse((x - r, y - r, x + r, y + r), fill=ink)
        pen.line([shape[i], shape[(i + 1) % len(shape)]], fill=ink, width=max(2, round(r * 2)))
    return big, (spine + edge) / 2


def page_heirloom():
    """때가 떨어져 나가는 환도. 휜 외날을 따라 노란 별 일곱이 줄로 이어지고(칠성검), 붉은 자루에는 끈을 감고 술을 단다."""
    old = np.asarray(picked("page_sword_1")).copy()
    old[:, 484:548] = 255
    old[770:] = 255      # 칼은 지우고 떨어져 나간 때만 남긴다
    for y in range(40, 770):
        old[y] = np.roll(old[y], round(-86 * ((790 - y) / 750) ** 2), axis=0)
    big, middle = blade(Image.fromarray(old), (490, 800), (0, -1), 762, 46, -86)
    pen, ink, red = ImageDraw.Draw(big), (30, 27, 31), (168, 36, 48)
    dabs = np.random.default_rng(7)
    stars = [middle[k] + np.array([off, 0]) for k, off in ((100, -3), (87, 5), (73, -4), (60, 4), (46, -6), (32, 6), (17, -3))]
    pen.line([tuple(v * 2) for v in stars], fill=ink, width=6)
    turns = np.arange(12) * 2 * np.pi / 12
    for at in stars:
        edge = dabs.uniform(19, 25) * dabs.uniform(0.88, 1.12, 12)
        for grow, color in ((1.32, ink), (1.0, (206, 158, 62))):
            pen.polygon([(at[0] * 2 + np.cos(a) * r * grow, at[1] * 2 + np.sin(a) * r * grow) for a, r in zip(turns, edge)], fill=color)
    x = 513 * 2      # 자루의 한가운데
    pen.rounded_rectangle((x - 46, 1610, x + 46, 1900), 14, fill=ink)
    pen.rectangle((x - 34, 1622, x + 34, 1860), fill=red)
    for k in range(7):
        pen.line([(x - 40, 1664 + 36 * k), (x + 40, 1630 + 36 * k)], fill=ink, width=8)
    pen.rounded_rectangle((x - 106, 1584, x + 106, 1626), 20, fill=ink)
    pen.rounded_rectangle((x - 92, 1594, x + 92, 1616), 11, fill=(206, 158, 62))      # 코등이
    for k, reach in enumerate((-30, -14, 2, 18)):      # 자루 끝에 늘어진 붉은 술
        path = [(x + 30 + 62 * u + reach * u ** 2, 1872 - 40 * np.sin(np.pi * u) + 150 * u ** 1.6) for u in np.linspace(0, 1, 24)]
        pen.line(path, fill=ink, width=18, joint="curve")
        pen.line(path, fill=red, width=11, joint="curve")
    return big.resize((1024, 1024), Image.LANCZOS).rotate(-34, Image.BICUBIC, expand=True, fillcolor="white")


def page_stroke():
    """화면 밖으로 잘려 나간 획의 두 끝을, 획이 가는 쪽을 따라 마른 붓처럼 푼다. 곧은 짧은 칼은 게임 속 칼처럼 휜 외날로 바꾼다."""
    page = np.asarray(picked("page_stroke_32")).astype(float)
    size = page.shape[0]
    y, x = np.mgrid[0:size, 0:size] / size
    hairs = soft((900, 1), (1.1, 0))[:, 0]
    keep = np.ones((size, size))
    for turn, end, side in ((-0.61, -0.30, 1), (0.26, 1.04, -1)):      # 왼쪽 끝은 비스듬히 오르고, 오른쪽 끝은 조금 내려간다
        along, over = x * np.cos(turn) + y * np.sin(turn), y * np.cos(turn) - x * np.sin(turn)
        keep *= np.clip((side * (along - end) - 0.085 - 0.022 * hairs[(over * 420).astype(int) % 900]) * 70, 0, 1)
    keep[int(size * 0.62):] = 1
    page = Image.fromarray((255 - (255 - page) * keep[..., None]).astype("uint8"))
    ImageDraw.Draw(page).polygon([(289, 716), (300, 752), (150, 872), (128, 862), (150, 826)], fill="white")
    big, _ = blade(page, (281, 733), (-0.80, 0.60), 262, 19, 30)
    page = np.asarray(big.resize(page.size, Image.LANCZOS)).copy()
    y, x = np.mgrid[0:size, 0:size]
    guard = (((x - 299) * 0.80 - (y - 731) * 0.60) / 13) ** 2 + (((x - 299) * 0.60 + (y - 731) * 0.80) / 25) ** 2 < 1
    page[guard & (page.min(axis=2) > 120)] = GOLD
    big = Image.fromarray(page).resize((size * 4, size * 4), Image.LANCZOS)
    pen = ImageDraw.Draw(big)
    at = lambda *spots: [(px * 4, py * 4) for px, py in spots]
    for k in (-3, 1, 5):      # 자루 끝의 붉은 술
        pen.line(at((361, 690), (366 + k * 0.5, 700), (368 + k, 717)), fill=INK_LINE, width=18, joint="curve")
        pen.line(at((361, 690), (366 + k * 0.5, 700), (368 + k, 716)), fill=RED, width=9, joint="curve")
    pen.line(at((313, 721), (357, 692)), fill=INK_LINE, width=48)      # 엇갈려 감은 끈을 지우고 붉은 자루로
    pen.line(at((315, 720), (354, 694)), fill=RED, width=26)
    pen.ellipse(at((354, 684), (366, 696)), fill=INK_LINE)
    pen.ellipse(at((357.5, 687.5), (362.5, 692.5)), fill=GOLD)
    return big.resize((size, size), Image.LANCZOS)


def short_sash(page, box, end):
    """box 안에서 end보다 아래로 늘어진 붉은 띠를 옷 빛으로 덮는다. 한가운데로 길게 내려오면 다른 것으로 보인다."""
    left, top, right, bottom = box
    page = np.asarray(page).copy()
    y, x = np.mgrid[0:page.shape[0], 0:page.shape[1]]
    red = (page[..., 0].astype(int) - page[..., 1] > 26) & (x > left) & (x < right) & (y > end + (x - left) * 0.35) & (y < bottom)
    for row in range(top, bottom):
        spots = np.nonzero(ndimage.binary_dilation(red, iterations=2)[row])[0] if red[row].any() else []
        if len(spots):
            page[row, spots] = np.median(page[row, spots[0] - 16:spots[0] - 5], axis=0)
    return Image.fromarray(page)


def page_storm():
    """게임 속 천벌 두 줄기가 먹구름에서 게임 속 먹물로 떨어지고, 주인공은 그 사이에 선다."""
    old = picked("page_storm_21")
    page = Image.new("RGB", old.size, "white")
    pool, bolt = art("player/ink_pool.png"), art("player/bolt_2.png")
    for x, y, wide in ((232, 872, 330), (792, 872, 330), (512, 904, 270)):
        one = pool.resize((wide, round(pool.height * wide / pool.width)), Image.LANCZOS)
        page.paste(one, (x - wide // 2, y - one.height // 2), one)
    for x, mirrored in ((232, False), (792, True)):
        one = bolt.resize((round(bolt.width * 1.78), round(bolt.height * 1.78)), Image.LANCZOS)
        one = (one.transpose(Image.FLIP_LEFT_RIGHT) if mirrored else one).rotate(14 if mirrored else -14, Image.BICUBIC, expand=True)
        solid = np.asarray(one)[..., 3] > 120
        low = np.nonzero(solid.any(axis=1))[0][-1]
        page.paste(one, (x - int(np.nonzero(solid[low])[0].mean()), 868 - low), one)
    dark = np.asarray(old).min(axis=2) < 236
    y, x = np.mgrid[0:1024, 0:1024]
    cloud = dark & (y < 330) & (ndimage.uniform_filter(dark.astype(float), 13) > 0.72)
    man = dark & (x > 415) & (x < 625) & (y > 505) & (y < 872)
    parts, _ = ndimage.label(ndimage.binary_dilation(man, iterations=2))
    man = ndimage.binary_erosion(ndimage.binary_fill_holes(parts == np.argmax(np.bincount(parts.ravel())[1:]) + 1), iterations=1)
    shoes = Image.new("L", old.size)
    ImageDraw.Draw(shoes).polygon([(459, 884), (470, 872), (492, 862), (512, 862), (512, 878), (498, 890), (470, 894)], fill=255)
    ImageDraw.Draw(shoes).polygon([(507, 900), (512, 886), (524, 872), (546, 870), (548, 890), (540, 906), (522, 910)], fill=255)
    for mask, soften in ((cloud, 1.2), (man | (np.asarray(shoes) > 0), 0.7)):
        page.paste(old, (0, 0), Image.fromarray((ndimage.gaussian_filter(mask.astype(float), soften) * 255).astype("uint8")))
    return short_sash(page, (484, 700, 516, 812), 742)


def page_dance():
    """옷자락에 번진 붉은 얼룩은 먹으로 되돌리고, 서양 종 묶음은 게임 속 무당 방울로 바꾼다."""
    whole = picked("page_dance_22")
    zoom = lambda *spots: [(60 + x / 2.467, 120 + y / 2.467) for x, y in spots]
    hand = Image.new("L", whole.size)
    ImageDraw.Draw(hand).polygon(zoom((1085 - 700, 306), (1112 - 700, 306), (1202 - 700, 368), (1228 - 700, 408), (1250 - 700, 530), (1185 - 700, 484), (1130 - 700, 482),
                                      (1085 - 700, 460), (1056 - 700, 434), (1036 - 700, 392), (1072 - 700, 362), (1092 - 700, 348)), fill=255)
    before = whole.copy()
    ImageDraw.Draw(whole).polygon(zoom((40, 40), (357, 40), (360, 110), (408, 250), (400, 480), (478, 476), (480, 600), (455, 775), (195, 775), (205, 560), (186, 530), (40, 540)), fill=(255, 255, 255))
    bell = art("player/bell.png")
    bell = bell.resize((round(bell.width * 250 / bell.height), 250), Image.LANCZOS).rotate(16, Image.BICUBIC, expand=True)
    spot = zoom((1096 - 700, 420))[0]
    whole.paste(bell, (round(spot[0] - bell.width * 0.53), round(spot[1] - bell.height * 0.50)), bell)
    whole.paste(before, (0, 0), hand)
    page = np.asarray(whole).copy()
    hem = page[700:, :]
    hem[:] = np.where(np.ptp(hem.astype(int), axis=2)[..., None] > 18, hem.min(axis=2, keepdims=True), hem)
    return Image.fromarray(page)


PAGES = {"stroke": page_stroke, "general": page_general, "storm": page_storm,
         "heirloom": page_heirloom, "dance": page_dance}
