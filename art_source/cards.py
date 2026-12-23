"""레벨업 카드 그림(growth/*.png)과 족자(ui/scroll.png), 넋불(growth/soul.png), 경험치 붓줄(ui/growth_line.png).
카드 그림은 게임 안의 그림을 그대로 모아서, 고르면 화면에서 볼 모습을 보여 준다.
cards.py shaman: 주인공이 나오는 카드를 무당 모습으로 한 벌 더 만든다(growth/shaman/*.png)."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).parents[1]
OUT = ROOT / "growth"
rng = np.random.default_rng(31)
W, H = 440, 400
SHAMAN = "shaman" in sys.argv[1:]
INK = (24, 21, 25)


def art(name):
    return Image.open(ROOT / name).convert("RGBA")


def fade(picture, much):
    r, g, b, a = picture.split()
    return Image.merge("RGBA", (r, g, b, a.point(lambda v: int(v * much))))


def put(page, picture, x, y, tall, turn=0.0, much=1.0, flip=False):
    """picture의 가운데가 (x, y)에 오게, 높이 tall로 놓는다."""
    picture = picture.crop(picture.getbbox())
    if flip:
        picture = picture.transpose(Image.FLIP_LEFT_RIGHT)
    picture = picture.resize((max(1, round(picture.width * tall / picture.height)), round(tall)), Image.LANCZOS)
    picture = picture.rotate(turn, Image.BICUBIC, expand=True)
    if much < 1:
        picture = fade(picture, much)
    layer = Image.new("RGBA", page.size)
    layer.paste(picture, (round(x - picture.width / 2), round(y - picture.height / 2)))
    page.alpha_composite(layer)


hero, cut, shadow = art("player/ready.png"), art("player/strike.png"), art("player/shadow.png")
sheet = art("player/sword_wave.png")
wave = sheet.crop((256, 0, 512, 256))      # 막 나간 검기(왼쪽으로 나아간다)
paper = art("player/talisman.png")
marks = art("player/ink.png")


def blank():
    return Image.new("RGBA", (W, H))


def man(page, x, y, tall=150, much=1.0, flip=False, body=None):
    body = body or hero
    put(page, shadow, x, y + tall * 0.47, tall * 0.22, much=much * 0.8)
    put(page, body, x, y, tall, much=much, flip=flip)


def streaks(page, x, y, long, count, spread):
    pen = ImageDraw.Draw(page)
    for i in range(count):
        at = y + spread * (i / max(count - 1, 1) - 0.5) + rng.uniform(-4, 4)
        far = long * rng.uniform(0.5, 1.0)
        start = x + rng.uniform(0, 30)
        for k in range(24):
            t = k / 24
            pen.line([(start + far * t, at), (start + far * (t + 0.05), at)], fill=INK + (int(190 * (1 - t) * min(1, k / 4)),), width=max(1, round(5 * (1 - t) * min(1, (k + 1) / 5))))


def more_waves():
    page = blank()
    man(page, 335, 205)
    for turn, x, y in [(-32, 170, 82), (0, 118, 200), (32, 170, 318)]:
        put(page, wave, x, y, 150, turn)
    return page


def big_wave():
    page = blank()
    put(page, wave, 152, 200, 340)
    man(page, 345, 225, 128)
    return page


def fast_blade():
    page = blank()
    for x, much in [(72, 0.45), (150, 0.7), (230, 1.0)]:
        put(page, wave, x, 195, 190, much=much)
    man(page, 340, 205, 150, body=cut)
    return page


def behind():
    page = blank()
    put(page, wave, 82, 200, 200)
    put(page, wave.transpose(Image.FLIP_LEFT_RIGHT), 358, 200, 200)
    man(page, 220, 205, 150)
    return page


def talismans():
    page = blank()
    man(page, 220, 215, 150)
    for angle in (200, 262, 325, 20, 140):
        way = np.radians(angle)
        x, y = 220 + 152 * np.cos(way), 206 + 132 * np.sin(way)
        put(page, paper, x, y, 40, -angle + (180 if np.cos(way) < 0 else 0))
        pen = ImageDraw.Draw(page)
        for side in (-9, 0, 9):
            a = np.array([x, y]) - np.array([np.cos(way), np.sin(way)]) * 50 + np.array([-np.sin(way), np.cos(way)]) * side
            b = a - np.array([np.cos(way), np.sin(way)]) * (26 if side == 0 else 17)
            pen.line([tuple(a), tuple(b)], fill=INK + (170,), width=3)
    return page


def runner():
    """두 다리를 벌리고 내달리는 주인공. 다리는 게임(ninja_body.gd)과 같은 조각을 같은 길이로 잇는다."""
    page = Image.new("RGBA", (384, 384))
    foot_at, bone = np.array([192.0, 352.0]), 48
    bits = [art(f"player/{name}.png") for name in ("thigh", "shin", "foot")]
    if SHAMAN:      # 무당의 바지는 잿빛이다(job_shaman.tres의 legs)
        bits[:2] = [Image.merge("RGBA", (*(c.point(lambda v: min(255, int(v * 1.75))) for c in b.split()[:3]), b.getchannel("A"))) for b in bits[:2]]
    for thigh, shin in ((-34, -82), (60, 6)) if SHAMAN else ((-50, 22), (58, -14)):      # 뒷다리, 앞다리. 치마 밑은 다리가 드러나 뒤로 차올린다. 아래로 곧게 선 것이 0도이고 앞(왼쪽)이 플러스
        joint = foot_at + (0, -84)
        for bit, turn in zip(bits, (thigh, shin, shin)):
            big = Image.new("RGBA", (240, 240))
            big.paste(bit, (120 - 38, 120 - 32))
            layer = Image.new("RGBA", page.size)
            layer.paste(big.rotate(-turn, Image.BICUBIC), (round(joint[0]) - 120, round(joint[1]) - 120))
            page.alpha_composite(layer)
            joint = joint + bone * np.array([-np.sin(np.radians(turn)), np.cos(np.radians(turn))])
    page.alpha_composite(art("player/shaman_run.png" if SHAMAN else "player/run.png"))
    return page


def fast_feet():
    page = blank()
    body = runner()
    streaks(page, 250, 180, 170, 6, 120)
    for x, much in [(330, 0.14), (258, 0.34)]:
        man(page, x, 190, 190, much, body=body)
    man(page, 140, 190, 205, body=body)
    foot = marks.crop((0, 384, 96, 480))
    for i, x in enumerate((215, 268, 321, 374, 420)):
        put(page, foot, x, 322 + (9 if i % 2 else -5), 17, much=0.95 - 0.15 * i)
    return page


def mend():
    page = blank()
    strokes = art("ui/life.png")
    for i in range(5):
        put(page, strokes.crop((96 * i, 0 if i < 3 else 96, 96 * i + 96, 96 if i < 3 else 192)), 58 + i * 81, 270, 120)
    put(page, strokes.crop((288, 0, 384, 96)), 301, 130, 205)      # 떨어진 획 자리로 붉은 획이 돌아온다
    pen = ImageDraw.Draw(page)
    for angle in range(0, 360, 30):
        way = np.array([np.cos(np.radians(angle)), np.sin(np.radians(angle))])
        a, b = np.array([301, 130]) + way * (100 if angle % 60 else 106), np.array([301, 130]) + way * 124
        if b[1] < 200:
            pen.line([tuple(a), tuple(b)], fill=(168, 36, 48, 230), width=5)
    return page


def bell():
    page = blank()
    ripple = art("player/bell_ring.png")
    put(page, ripple, 220, 186, 330)      # 바로 아래에 카드 이름이 오므로 고리를 띄운다
    man(page, 220, 200, 118)
    put(page, art("player/bell.png"), 220, 78, 132, 14)
    return page


def fan():
    page = blank()
    put(page, art("player/gust.png").transpose(Image.FLIP_LEFT_RIGHT), 108, 200, 300)
    put(page, art("player/fan.png"), 262, 196, 165, 78)
    man(page, 366, 214, 140)
    return page


def heaven():
    page = blank()
    for x, y, tall, name in [(104, 318, 200, 2), (322, 318, 200, 3), (214, 342, 256, 1)]:
        spot = art("player/scorch_2.png").resize((170, 105), Image.LANCZOS)
        page.alpha_composite(spot, (x - 85, y - 52))
        put(page, art(f"player/bolt_{name}.png"), x, y - tall / 2, tall)
    for x, y, tall in [(104, 118, 84), (326, 112, 84), (216, 74, 116)]:
        put(page, art("player/cloud.png"), x, y, tall)
    return page


def knives():
    page = blank()
    pen = ImageDraw.Draw(page)
    pen.arc([62, 76, 378, 340], 0, 360, fill=INK + (70,), width=5)
    man(page, 220, 214, 130)
    for i in range(3):      # 처음에는 한 자루, 다 익히면 여섯 자루
        way = np.radians(-60 + 120 * i)
        put(page, art("player/sinkal.png"), 220 + 146 * np.cos(way), 206 + 124 * np.sin(way), 158, -(np.degrees(way) + 180 + 20))
    return page


def totem():
    page = blank()
    ring = art("player/pound.png").resize((400, 210), Image.LANCZOS)
    page.alpha_composite(ring, (20, 186))
    put(page, shadow, 220, 336, 44)
    put(page, art("player/jangseung.png"), 220, 186, 316)
    return page


def tiger():
    page = blank()
    before = rng.bit_generator.state      # 뒤에 만드는 족자와 넋불의 결이 바뀌지 않게
    streaks(page, 300, 196, 130, 6, 150)
    rng.bit_generator.state = before
    put(page, shadow, 214, 318, 60)
    put(page, art("player/tiger_1.png"), 210, 192, 268)
    return page


def big_bolt():
    page = blank()
    page.alpha_composite(art("player/scorch_2.png").resize((400, 220), Image.LANCZOS), (20, 180))
    bolt = art("player/bolt_1.png")
    put(page, bolt.resize((bolt.width * 2, bolt.height)), 220, 168, 262)
    put(page, art("player/cloud.png"), 220, 72, 136)
    return page


def fast_bell():
    page = blank()
    for x, turn, much in [(120, 34, 0.35), (320, -34, 0.35), (220, 0, 1.0)]:
        put(page, art("player/bell.png"), x, 200, 300 if much == 1 else 250, turn, much)
    return page


if SHAMAN:      # 다른 말이 함께 와도 검객 그림을 덮지 않는다
    hero = art("player/shaman_strike.png")
    (OUT / "shaman").mkdir(exist_ok=True)
    for name, make in dict(talismans=talismans, fast_feet=fast_feet, bell=bell, fan=fan, knives=knives).items():
        make().save(OUT / "shaman" / f"{name}.png")
    sys.exit()

for name, make in dict(more_waves=more_waves, big_wave=big_wave, fast_blade=fast_blade, behind=behind, talismans=talismans, fast_feet=fast_feet, mend=mend, bell=bell, fan=fan,
                       heaven=heaven, knives=knives, totem=totem, tiger=tiger, big_bolt=big_bolt, fast_bell=fast_bell).items():
    make().save(OUT / f"{name}.png")


def soft(shape, size, mode="nearest"):
    x = ndimage.gaussian_filter(rng.normal(size=shape), size, mode=mode)
    return x / x.std()


def scroll(wide=600, high=880):
    """족자: 위아래 먹칠한 나무 축, 먹빛 비단 띠, 가운데 한지"""
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    page = np.zeros((high, wide, 4))
    grain = 1.6 * soft((high, wide), 40) + 1.4 * soft((high, wide), 0.8)
    left, right = 26 + 1.2 * soft((high, 1), (16, 0)), wide - 26 + 1.2 * soft((high, 1), (16, 0))
    body = np.clip(np.minimum(xx - left, right - xx) + 0.5, 0, 1) * ((yy > 26) & (yy < high - 26))
    silk = np.array([66.0, 63, 66]) + (4 * soft((high, wide), (0.6, 9)) + 4 * soft((high, wide), (9, 0.6)))[..., None]
    sheet_edge = 2.0 * soft((high, wide), 9)
    inside = np.minimum(np.minimum(xx - 50, wide - 50 - xx), np.minimum(yy - 84, high - 84 - yy)) + sheet_edge * 0.6
    hanji = np.array([240.0, 233, 217]) + grain[..., None] * np.array([1.5, 1.7, 2.1])
    line = np.clip(1 - np.abs(inside - 13) / (1.7 + 0.7 * soft((high, wide), 22)).clip(0.6, 3), 0, 1) * 0.75
    hanji = hanji * (1 - line[..., None]) + np.array(INK, float) * line[..., None]
    on = np.clip(inside + 0.5, 0, 1)[..., None]
    page[..., :3], page[..., 3] = silk * (1 - on) + hanji * on, body
    for middle in (22, high - 22):      # 나무 축
        rod = np.clip(17 - np.abs(yy - middle) + 0.5, 0, 1) * np.clip(np.minimum(xx - 4, wide - 4 - xx) + 0.5, 0, 1)
        shade = 1 - 0.55 * np.abs((yy - middle + 5) / 20)
        wood = np.array([62.0, 56, 57]) * shade[..., None] + (7 * soft((high, wide), (0.8, 30)))[..., None]
        cap = ((xx < 24) | (xx > wide - 24))[..., None]
        wood = np.where(cap, np.array([44.0, 34, 34]) * shade[..., None] * 1.1, wood)
        edge = np.clip(1 - np.abs(17 - np.abs(yy - middle) - 1.5) / 1.8, 0, 1)[..., None] * 0.85
        wood = wood * (1 - edge) + np.array(INK, float) * edge
        page[..., :3] = page[..., :3] * (1 - rod[..., None]) + wood * rod[..., None]
        page[..., 3] = np.maximum(page[..., 3], rod)
    page[..., 3] *= 255
    Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA").save(ROOT / "ui" / "scroll.png")


def soul(side=192):
    """넋불: 먹으로 두른 푸른 불꽃. 붉은 목숨, 검은 먹과 헷갈리지 않게 이것만 푸르다."""
    yy, xx = np.mgrid[0:side, 0:side].astype(float)
    x, y = (xx - side / 2) / 50, (yy - 118) / 50
    x = x - 0.34 * np.clip(-y, 0, 3) ** 1.6 * np.sin(np.clip(-y, 0, 3) * 1.7 + 0.4) * 0.8
    half = np.where(y > 0, np.sqrt(np.clip(1 - y ** 2, 0, 1)), np.clip(1 + y / 1.95, 0, 1) ** 0.75)
    deep = (half - np.abs(x)) * 50 + 1.2 * soft((side, side), 6)
    deep = np.minimum(deep, np.minimum((y + 1.80) * 50, (0.985 - y) * 50))
    core = np.clip((deep - 16 - 18 * np.clip(-y, 0, 1)) / 14, 0, 1)
    color = np.array([44.0, 122, 150]) * (1 - core[..., None]) + np.array([214.0, 240, 238]) * core[..., None]
    ring = np.clip((6.5 + 1.6 * soft((side, side), 9) - deep) / 2, 0, 1)[..., None]
    color = color * (1 - ring) + np.array(INK, float) * ring
    alpha = np.clip(deep / 1.6, 0, 1)
    halo = np.clip(1 - np.clip(-deep, 0, 60) / 26, 0, 1) ** 2 * 0.28 * (deep < 1)
    out = np.maximum(alpha, halo)
    color = np.where((alpha < 0.5)[..., None] & (deep < 0)[..., None], np.array([70.0, 150, 172]), color)
    Image.fromarray(np.dstack([color, out * 255]).clip(0, 255).astype("uint8"), "RGBA").resize((96, 96), Image.LANCZOS).save(OUT / "soul.png")


def growth_line(wide=1280, high=24):
    """흰 붓줄. 게임에서 색을 입혀 옅은 바탕줄과 차오르는 푸른 줄로 쓴다."""
    yy = np.arange(high * 2)[:, None]
    hair = soft((high * 2, wide * 2), (0.8, 70))
    half = 13 + 2.4 * soft((1, wide * 2), (0, 60))
    body = np.clip((half + 1.6 * hair - np.abs(yy - high)) / 1.6, 0, 1) * np.clip(1.1 - 0.35 * np.clip(hair, 0, 3), 0, 1)
    white = np.full((high * 2, wide * 2, 3), 255.0)
    Image.fromarray(np.dstack([white, body * 255]).astype("uint8"), "RGBA").resize((wide, high), Image.LANCZOS).save(ROOT / "ui" / "growth_line.png")


scroll()
soul()
growth_line()
