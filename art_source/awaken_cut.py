"""고른 깨달음 그림(_m_*.png)을 다듬어 awaken/, map/, growth/, ui/에 넣는다. 사용: awaken_cut.py [이름 일부]
종이에 그린 그림은 어두운 만큼만 남기고, 앞에 서는 그림은 속을 종이색으로 채운다. 색은 붉은색과 노란색만 남긴다(tone.py)."""
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

import more_art
import puddle
import tone
from awaken_pages import PAGES, general
from paper_cut import INK, PAPER, ROOT, art, centered, filled, fit, on_paper, picked, soft, white, wipe
from stat_cards import CARDS, card, vigor


def big_stroke(wide=1400, high=260):
    """화면을 가로지르는 굵은 마른 붓획. 흰색으로 두고 게임에서 먹색을 입힌다."""
    xx, yy = np.meshgrid(np.linspace(0, 1, wide), np.arange(high) - high / 2)
    half = (high * 0.40) * np.clip(np.minimum(xx * 26, 1), 0.25, 1) * (0.94 + 0.05 * soft((1, wide), (0, 90)))
    middle = 5 * np.sin(xx * 3.4 + 0.5)
    edge = half + 3.4 * soft((high, wide), (1.2, 26)) + 2.6 * soft((1, wide), (0, 60)) - np.abs(yy - middle)      # 털이 삐져나온 가장자리
    body = np.clip(edge / 2.0, 0, 1)
    hair = soft((high, wide), (1.0, 130))
    dry = np.clip((xx - 0.50) * 2.6, 0, 1.35) + 0.42 * np.clip(1 - edge / 22, 0, 1)      # 뒤로 갈수록, 가장자리일수록 마른다
    body *= np.clip((hair + 1.75 - dry * 2.3) * 2.2, 0, 1)
    ends = soft((high, 1), (1.6, 0))      # 털마다 닿고 떨어지는 데가 다르다
    body *= np.clip((xx - 0.018 - 0.012 * ends) * 90, 0, 1) * np.clip((0.945 + 0.03 * ends - xx) * 60, 0, 1)
    return white(body)


def stamp(side=256):
    """붉은 도장 "개안". 이가 빠지고 인주가 덜 묻은 곳이 있다."""
    page = Image.new("L", (side, side), 0)
    pen = ImageDraw.Draw(page)
    pen.rounded_rectangle((12, 12, side - 12, side - 12), 22, fill=255)
    pen.rounded_rectangle((25, 25, side - 25, side - 25), 14, outline=0, width=7)
    font = ImageFont.truetype(str(ROOT / "ui/font/NanumBrushScript-Regular.ttf"), 148)
    for word, y in (("개", 86), ("안", 176)):
        pen.text((side / 2, y), word, font=font, fill=0, anchor="mm", stroke_width=5, stroke_fill=0)
    body = np.asarray(page) / 255.0
    rough = ndimage.map_coordinates(body, np.mgrid[0:side, 0:side] + 2.0 * np.stack([soft((side, side), 7), soft((side, side), 7)]), order=1)
    rough *= np.clip(1.35 - 0.5 * np.clip(soft((side, side), 2.0) - 0.9, 0, 2) - 0.35 * np.clip(soft((side, side), 26), 0, 1), 0, 1)
    whole = Image.new("L", (side, side), 0)
    ImageDraw.Draw(whole).rounded_rectangle((16, 16, side - 16, side - 16), 20, fill=255)
    under = np.maximum(rough, np.asarray(whole) / 255.0 * (body < 0.5))      # 글자는 종이색으로 비워 검은 붓 위에서도 읽힌다
    mixed = tone.RED * rough[..., None] + PAPER * (1 - rough[..., None])
    return Image.fromarray(np.dstack([mixed, under * 255]).clip(0, 255).astype("uint8"), "RGBA")


def hwando(fine=3):
    """작은 동그라미에 넣는 조선 환도 한 자루. 거의 곧은 날, 둥근 코등이, 무늬 없는 붉은 자루, 자루 끝의 고리와 짧은 붉은 술"""
    page = Image.new("RGBA", (500 * fine, 520 * fine))
    pen = ImageDraw.Draw(page)
    ink, paper, red = tuple(int(v) for v in INK) + (255,), (240, 233, 217, 255), tuple(int(v) for v in tone.RED) + (255,)

    def stroke(points, color, wide):
        pen.line([(x * fine, y * fine) for x, y in points], fill=color, width=round(wide * fine), joint="curve")
        for x, y in (points[0], points[-1]):
            pen.ellipse([(v - wide / 2) * fine for v in (x, y)] + [(v + wide / 2) * fine for v in (x, y)], fill=color)
    t = np.linspace(0, 1, 40)
    back = np.stack([152 + 318 * t, 328 - 292 * t - 10 * np.sin(np.pi * t)], 1)      # 등은 아주 조금만 휜다
    wide = 24 * np.sqrt(1 - np.clip((t - 0.80) / 0.20, 0, 1) ** 2)      # 끝은 둥글게 모인다
    blade = [tuple(v) for v in np.concatenate([back, (back + np.stack([wide, wide], 1))[::-1]])]
    stroke(blade + blade[:1], ink, 21)
    pen.polygon([(x * fine, y * fine) for x, y in blade], fill=paper)
    for color, wide in ((ink, 20), (red, 9)):      # 고리에 매단 술은 아래로 늘어지고, 끝이 고르지 않다
        for k, low in ((-1, 484), (0, 498), (1, 488)):
            stroke([(50, 440), (50 + 6 * k, 464), (50 + 15 * k, low)], color, wide)
    stroke([(76, 422), (150, 352)], ink, 50)
    stroke([(80, 418), (150, 352)], red, 26)
    pen.ellipse([v * fine for v in (32, 416, 74, 458)], fill=ink)
    pen.ellipse([v * fine for v in (46, 430, 60, 444)], fill=paper)
    guard = Image.new("RGBA", page.size)      # 비스듬히 보이는 둥근 코등이
    at = ImageDraw.Draw(guard)
    at.ellipse([v * fine for v in (107, 321, 213, 367)], fill=ink)
    at.ellipse([v * fine for v in (127, 336, 193, 352)], fill=paper)
    page.alpha_composite(guard.rotate(-45, Image.BICUBIC, center=(160 * fine, 344 * fine)))
    return page.resize((500, 520), Image.LANCZOS)


def icons():
    """왼쪽 위 동그라미에 넣는 무기 그림들. 차례는 ui/relic_marks.gd의 ICONS와 같다."""
    sword = hwando()
    bells = art("player/bell.png")
    ring = art("player/bell_ring.png").resize((300, 300), Image.LANCZOS)
    ring.alpha_composite(centered(bells.crop((0, 0, bells.width, bells.width + 20)), 170, 170), (65, 65))      # 직업 무기인 방울과 달리 울림이 크게 보인다
    bolt = art("player/bolt_1.png")
    bolt = bolt.resize((bolt.width * 2, bolt.height), Image.LANCZOS)
    paper = art("player/talisman.png").rotate(60, Image.BICUBIC, expand=True)
    things = [sword, art("player/bell.png"), paper, ring, art("player/fan.png"), bolt, art("player/sinkal.png").rotate(-40, Image.BICUBIC, expand=True),
              art("player/jangseung.png"), art("player/tiger_1.png"), puddle.dropping()]
    sheet = Image.new("RGBA", (96 * len(things), 96))
    for i, thing in enumerate(things):      # 작게 놓여도 보이게 먹을 진하게, 획을 조금 굵게 한다
        small = np.asarray(centered(thing, 96, 96, 4)).astype(float)
        if i == 9:      # 웅덩이 둘레에 튄 작은 먹은 이 크기에서 네모로 뭉친다
            spots, _ = ndimage.label(small[..., 3] > 60)
            small[..., 3] *= ndimage.gaussian_filter(np.isin(spots, np.nonzero(np.bincount(spots.ravel()) > 24)[0][1:]).astype(float), 0.6)
        round_brush = np.hypot(*np.mgrid[-2:3, -2:3]) < 2.3
        fat = ndimage.maximum_filter(small[..., 3], footprint=round_brush) if i == 5 else ndimage.maximum_filter(small[..., 3], size=3)
        color = np.stack([ndimage.minimum_filter(np.where(small[..., 3] > 40, small[..., k], 255), size=3) for k in range(3)], axis=2)
        small = np.dstack([np.where(small[..., 3:] > 90, small[..., :3], color), np.clip(fat * 1.25, 0, 255)])
        sheet.alpha_composite(Image.fromarray(small.clip(0, 255).astype("uint8"), "RGBA"), (96 * i, 0))
    return sheet


def wave():
    """왼쪽으로 달려가는 큰물. 비급서의 명당 삽화에서 주인공을 감싼 붓 물결 하나를 오려 뒤집고 눕힌다. 물마루의 흰 띠는 종이빛으로 채운다."""
    whole = picked("page_spot_1").resize((2048, 2048), Image.LANCZOS)
    shape = [(500, 934), (548, 930), (566, 862), (622, 836), (662, 806), (702, 768), (744, 724), (752, 700), (776, 682), (786, 652), (812, 634), (850, 622), (890, 612), (930, 622),
             (950, 660), (952, 720), (936, 762), (896, 786), (888, 812), (850, 850), (800, 886), (740, 920), (660, 952), (580, 968), (500, 968)]
    inside = Image.new("L", whole.size)
    ImageDraw.Draw(inside).polygon([(x * 2, y * 2) for x, y in shape], fill=255)
    inside = np.asarray(inside.filter(ImageFilter.GaussianBlur(2))).astype(float) / 255
    page = np.asarray(on_paper(whole)).astype(float)
    page[..., 3] *= inside
    body = ndimage.binary_erosion(ndimage.binary_fill_holes(ndimage.binary_closing(page[::4, ::4, 3] > 70, iterations=9)), iterations=2)
    under = np.asarray(Image.fromarray((ndimage.gaussian_filter(body.astype(float), 1.2) * 225).astype("uint8")).resize(whole.size, Image.BILINEAR)).astype(float) / 255
    part = page[..., 3:] / 255
    mixed = part + under[..., None] * (1 - part)
    page[..., :3] = (page[..., :3] * part + np.array([238.0, 230.0, 212.0]) * under[..., None] * (1 - part)) / np.maximum(mixed, 0.001)
    page[..., 3] = mixed[..., 0] * 255
    x = np.arange(2048)[None] / 2
    page[..., 3] *= np.clip((x - 552 + 34 * soft((2048, 2048), (3, 60))) / 150, 0, 1)      # 꼬리는 마른 붓으로 사라진다
    turned = Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA").crop((960, 1180, 1940, 1960)).transpose(Image.FLIP_LEFT_RIGHT).rotate(17, Image.BICUBIC, expand=True)
    return fit(turned.crop(turned.getchannel("A").point(lambda v: 255 * (v > 12)).getbbox()), 470, 330)


def gold_hat(picture):
    """옅은 살굿빛으로 뽑힌 삿갓을 게임 속 삿갓의 노란색으로 맞춘다."""
    page = np.asarray(picture).astype(float)
    color, light = page[..., :3], page[..., :3].max(axis=2)
    vivid = (light - color.min(axis=2)) / np.maximum(light, 1)
    warm = (color[..., 0] >= color[..., 1]) & (color[..., 1] > color[..., 2] * 1.08) & (color[..., 0] < color[..., 1] * 1.45)
    much = np.clip((vivid - 0.13) / 0.10, 0, 1) * np.clip((0.66 - vivid) / 0.06, 0, 1) * warm * (light > 90)
    much = ndimage.gaussian_filter(ndimage.grey_closing(much, 3), 0.6)[..., None]
    page[..., :3] = color * (1 - much) + much * (tone.YELLOW * 1.05 * np.clip(light / 226, 0, 1.08)[..., None])
    return Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA")


def make(want):
    done = []

    def save(picture, path):
        if want in path:
            (ROOT / path).parent.mkdir(exist_ok=True)
            picture().save(ROOT / path)
            done.append(path)
    for name, page in PAGES.items():
        save(lambda: gold_hat(centered(on_paper(page(), ("red", "yellow")), 560, 560, 6)), f"awaken/pages/{name}.png")
    for name in CARDS:
        save(lambda: card(name), f"growth/{name}.png")
    save(vigor, "growth/vigor.png")
    save(lambda: centered(stamp(), 440, 400, 70), "growth/deepen.png")
    save(lambda: fit(on_paper(picked("spot_fall_1")), 520, 520), "map/fall.png")
    save(lambda: fit(on_paper(picked("spot_tree_11")), 560, 560), "map/tree.png")
    save(lambda: fit(on_paper(picked("spot_rock_11")), 640, 460), "map/rock.png")
    save(wave, "awaken/wave.png")
    save(lambda: fit(general(), 700, 700), "awaken/general.png")
    save(puddle.puddle, "player/ink_pool.png")
    save(puddle.blots, "menu/blots.png")
    save(stamp, "awaken/stamp.png")
    save(big_stroke, "ui/big_stroke.png")
    save(icons, "ui/icons.png")
    print(len(done), "장:", *done)


if __name__ == "__main__":
    make(sys.argv[1] if len(sys.argv) > 1 else "")
