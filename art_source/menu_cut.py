"""메인 화면 다섯 장에 쓰는 그림(menu/*.png)을 만든다. 다시 실행하면 똑같이 나온다. 사용: menu_cut.py [이름 일부]
가로 두루마리, 엽전, 붓 단추, 붓 테두리, 넘기는 화살표, 하룻밤을 그린 긴 산줄기, 다섯 장의 작은 그림, 새벽 결과 화면의 산줄기."""
import sys
from functools import partial

import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

import tone
from paper_cut import ROOT, art, centered, white

INK, PAPER, YELLOW = tone.INK, tone.PAPER, tone.YELLOW
OUT = ROOT / "menu"


def noise(seed):
    rng = np.random.default_rng(seed)

    def soft(shape, size, mode="nearest"):
        x = ndimage.gaussian_filter(rng.normal(size=shape), size, mode=mode)
        return x / max(x.std(), 1e-6)
    return soft


def picture(color, alpha):
    return Image.fromarray(np.dstack([np.broadcast_to(color, alpha.shape + (3,)), alpha.clip(0, 1) * 255]).clip(0, 255).astype("uint8"), "RGBA")


def shaken(mask, much, size, seed):
    """그린 선을 붓처럼 살짝 흔든다."""
    soft = noise(seed)
    at = np.mgrid[0:mask.shape[0], 0:mask.shape[1]] + much * np.stack([soft(mask.shape, size), soft(mask.shape, size)])
    return ndimage.map_coordinates(mask, at, order=1)


def handscroll(wide=640, high=592):
    """가로 두루마리: 양쪽 끝에 세로로 선 나무 축, 먹빛 비단 띠, 가운데 한지. 축은 종이보다 위아래로 조금 길다."""
    soft = noise(12)
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    page = np.zeros((high, wide, 4))
    top, low = 16 + 1.1 * soft((1, wide), (0, 16)), high - 16 + 1.1 * soft((1, wide), (0, 16))
    body = np.clip(np.minimum(yy - top, low - yy) + 0.5, 0, 1) * ((xx > 20) & (xx < wide - 20))
    silk = np.array([66.0, 63, 66]) + (4 * soft((high, wide), (0.6, 9)) + 4 * soft((high, wide), (9, 0.6)))[..., None]
    inside = np.minimum(np.minimum(xx - 56, wide - 56 - xx), np.minimum(yy - 30, high - 30 - yy)) + 1.2 * soft((high, wide), 9)
    hanji = np.array([241.0, 234, 219]) + (1.6 * soft((high, wide), 40) + 1.0 * soft((high, wide), (1.4, 0.9)))[..., None] * np.array([1.5, 1.7, 2.1])
    line = np.clip(1 - np.abs(inside - 11) / (1.5 + 0.6 * soft((high, wide), 22)).clip(0.6, 3), 0, 1) * 0.6
    hanji = hanji * (1 - line[..., None]) + INK * line[..., None]
    hanji *= (1 - 0.10 * np.clip(1 - inside / 26, 0, 1) ** 2)[..., None]      # 가장자리가 살짝 그늘진다
    curl = np.clip(1 - (np.minimum(xx, wide - xx) - 36) / 60, 0, 1) ** 2      # 축에 감기는 쪽이 둥글게 어두워진다
    on = np.clip(inside + 0.5, 0, 1)[..., None]
    page[..., :3] = (silk * (1 - on) + hanji * on) * (1 - 0.34 * curl[..., None])
    page[..., 3] = body
    for middle in (20, wide - 20):      # 나무 축
        thick = np.where((yy < 13) | (yy > high - 13), 12.0, 17.0)      # 위아래 끝은 가늘게 깎은 손잡이
        rod = np.clip(thick - np.abs(xx - middle) + 0.5, 0, 1) * np.clip(np.minimum(yy - 1, high - 1 - yy) + 0.5, 0, 1)
        shade = 1.12 - 0.62 * np.abs((xx - middle + 5) / 20)
        wood = np.array([66.0, 58, 58]) * shade[..., None] + (8 * soft((high, wide), (34, 0.8)))[..., None]
        shine = np.clip(1 - np.abs(xx - middle + 7) / 3.0, 0, 1) * 0.16
        wood = wood * (1 - shine[..., None]) + PAPER * shine[..., None]
        edge = np.clip(1 - np.abs(thick - np.abs(xx - middle) - 1.5) / 1.8, 0, 1)
        edge = np.maximum(edge, np.clip(1 - np.abs(np.minimum(yy, high - yy) - 13) / 1.6, 0, 1))[..., None] * 0.9
        wood = wood * (1 - edge) + INK * edge
        page[..., :3] = page[..., :3] * (1 - rod[..., None]) + wood * rod[..., None]
        page[..., 3] = np.maximum(page[..., 3], rod)
    page[..., 3] *= 255
    return Image.fromarray(page.clip(0, 255).astype("uint8"), "RGBA")


def coin(side=144):
    """엽전: 둥근 테, 가운데 네모 구멍, 둘레에 "상평통보" 네 글자(위, 아래, 오른쪽, 왼쪽 차례)"""
    big, soft = side * 3, noise(4)
    yy, xx = np.mgrid[0:big, 0:big].astype(float)
    x, y = (xx - big / 2) / (big * 0.46), (yy - big / 2) / (big * 0.46)
    far = np.hypot(x, y) + 0.008 * soft((big, big), 26)
    hole = np.maximum(np.abs(x), np.abs(y)) + 0.006 * soft((big, big), 14)
    body = np.clip((1.0 - far) * 90, 0, 1) * np.clip((hole - 0.235) * 90, 0, 1)
    light = np.clip(0.98 - 0.20 * (x + y) + 0.05 * soft((big, big), 40), 0.6, 1.25)
    color = YELLOW * light[..., None]
    rim = np.clip(1 - np.abs(far - 0.84) / 0.022, 0, 1) * 0.75 + np.clip(1 - np.abs(hole - 0.33) / 0.02, 0, 1) * 0.7
    marks = Image.new("L", (big, big))
    font = ImageFont.truetype(str(ROOT / "ui/font/NanumBrushScript-Regular.ttf"), round(big * 0.235))
    for word, dx, dy in (("상", 0, -0.585), ("평", 0, 0.585), ("통", 0.585, 0), ("보", -0.585, 0)):      # 상평통보
        ImageDraw.Draw(marks).text((big / 2 + dx * big * 0.46, big / 2 + dy * big * 0.46), word, font=font, fill=255, anchor="mm", stroke_width=round(big * 0.004), stroke_fill=255)
    rim = np.maximum(rim, ndimage.gaussian_filter(np.asarray(marks) / 255.0, 1.0) * 0.8)
    outline = np.maximum(np.clip(1 - (1.0 - far) / 0.055, 0, 1), np.clip(1 - (hole - 0.235) / 0.05, 0, 1))
    dark = np.maximum(rim, outline).clip(0, 1)[..., None]
    color = color * (1 - dark) + INK * dark
    return picture(color, body).resize((side, side), Image.LANCZOS)


def button(wide=760, high=208):
    """붓으로 한 번에 쓸어 그은 넓은 획. 흰색으로 두고 게임에서 먹색이나 붉은색을 입힌다."""
    soft = noise(9)
    xx, yy = np.meshgrid(np.linspace(0, 1, wide), np.arange(high) - high / 2)
    half = high * 0.42 * (0.95 + 0.03 * soft((1, wide), (0, 70)))
    edge = half + 2.6 * soft((high, wide), (1.2, 30)) + 2.4 * soft((1, wide), (0, 40)) - np.abs(yy - 3 * np.sin(xx * 3.2))
    body = np.clip(edge / 1.8, 0, 1)
    hair = soft((high, wide), (1.0, 100))
    dry = np.clip((xx - 0.72) * 3.0, 0, 1.0) + 0.5 * np.clip(1 - edge / 16, 0, 1)
    body *= np.clip((hair + 2.2 - dry * 2.2) * 2.2, 0, 1)
    ends = soft((high, 1), (2.0, 0))
    body *= np.clip((xx - 0.020 - 0.008 * ends) * 100, 0, 1) * np.clip((0.970 + 0.016 * ends - xx) * 70, 0, 1)
    return white(body)


def frame(wide=300, high=220):
    """칸을 두르는 붓선. 네 모서리에서 획이 살짝 엇갈린다. 흰색으로 두고 색을 입힌다."""
    page = Image.new("L", (wide * 2, high * 2))
    pen = ImageDraw.Draw(page)
    a, b, c, d = 16, 16, wide * 2 - 16, high * 2 - 16
    for (x0, y0, x1, y1), press in zip(((a - 6, b, c + 4, b + 2), (c, b - 6, c - 2, d + 5), (c + 6, d, a - 4, d - 2), (a, d + 6, a + 2, b - 4)), (7.4, 6.0, 8.0, 6.4)):
        for k in range(80):
            t = k / 80
            fat = press * (0.55 + 0.45 * np.sin(np.pi * min(1, t * 1.25 + 0.08)) + 0.10 * np.sin(t * 17))
            x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
            pen.line([(x, y), (x0 + (x1 - x0) * (t + 0.0135), y0 + (y1 - y0) * (t + 0.0135))], fill=255, width=max(2, round(fat)))
    return white(shaken(np.asarray(page) / 255.0, 1.6, 20, 3)).resize((wide, high), Image.LANCZOS)


def arrow(wide=64, high=96):
    """왼쪽을 가리키는 붓 꺾쇠. 오른쪽은 게임에서 뒤집어 쓴다."""
    fine = 4
    page = Image.new("L", (wide * fine, high * fine))
    pen = ImageDraw.Draw(page)
    tip = np.array([15.0, 48.0]) * fine
    for end, fat in ((np.array([44.0, 12.0]), 8), (np.array([47.0, 86.0]), 10)):
        end = end * fine
        for k in range(60):
            t = k / 60
            at = tip + (end - tip) * t + np.array([-6.0, 0]) * fine * np.sin(np.pi * t) * 0.35
            r = fat * fine * 0.5 * (0.62 + 0.5 * np.sin(np.pi * min(1, t + 0.25)))
            pen.ellipse((at[0] - r, at[1] - r, at[0] + r, at[1] + r), fill=255)
    return white(shaken(np.asarray(page) / 255.0, 1.8, 12, 6)).resize((wide, high), Image.LANCZOS)


def night_strip(wide=1360, high=300):
    """하룻밤의 길. 왼쪽 깊은 밤에서 오른쪽 새벽으로 갈수록 옅어지는 산줄기 위로 길 하나가 이어진다."""
    soft = noise(21)
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    part = xx / wide
    alpha = np.zeros((high, wide))
    for base, rise, rough, tone_much, seed in ((132, 44, 95, 0.20, 1), (158, 34, 60, 0.34, 2)):      # 먼 산, 가까운 산
        ridge = base - rise * (0.9 + soft((1, wide), (0, rough))[0]) * 0.72 - 6 * soft((1, wide), (0, 12))[0] * 0.5
        deep = yy - ridge
        wash = np.clip(deep / 2.2, 0, 1) * np.exp(-np.clip(deep, 0, None) / 58) * np.clip((262 - yy) / 90, 0, 1)      # 아래 끝이 네모나게 보이지 않게
        crest = np.clip(1 - np.abs(deep - 1.5) / 2.6, 0, 1) * 0.35
        alpha = np.maximum(alpha, (wash + crest).clip(0, 1) * tone_much * (1.25 - 0.95 * part) * (1 + 0.16 * soft((high, wide), 18)))
    road = 196 + 5 * np.sin(part * 9.0) + 2.0 * soft((1, wide), (0, 40))[0]
    fat = (8.5 - 3.2 * part) * (1 + 0.16 * soft((1, wide), (0, 26))[0])
    hair = soft((high, wide), (0.9, 60))
    stroke = np.clip((fat + 0.9 * hair - np.abs(yy - road)) / 1.4, 0, 1)
    dry = np.clip((part - 0.55) * 1.8, 0, 0.8)
    stroke *= np.clip((hair + 1.9 - dry * 2.0) * 2.0, 0, 1)
    ends = np.clip(xx / 26, 0, 1) * np.clip((wide - xx) / 40, 0, 1)
    alpha = np.maximum(alpha * np.clip(xx / 90, 0, 1) * np.clip((wide - xx) / 150, 0, 1), stroke * ends * (0.96 - 0.2 * part))
    return picture(INK, alpha)


def dawn_ridge(which, wide=1720, high=330):
    """새벽 결과 화면의 산줄기 한 겹(먼 산, 가운데 산, 가까운 산). 능선 아래는 종이색으로 막혀 있어 뒤의 해를 가리고, 밑은 안개에 풀린다.
    해는 그림 가운데에서 오른쪽(SUN_AT)에 떠오르므로 먼 산은 그 자리가 움푹하다."""
    base, tone_much, reach, seed, bumps = RIDGES[which]
    soft = noise(50 + seed)
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    ridge = np.full(wide, float(base))
    for middle, half, rise in bumps:      # 봉우리마다 완만한 언덕
        ridge -= rise * np.exp(-np.abs((xx[0] - middle) / half) ** 1.7)
    ridge += 5.0 * soft((1, wide), (0, 34))[0] + 2.2 * soft((1, wide), (0, 9))[0]
    deep = yy - ridge
    under = np.clip(deep / 1.8 + 0.5, 0, 1)
    grain = 1 + 0.09 * soft((high, wide), (16, 34)) + 0.03 * soft((high, wide), (24, 7))      # 물 먹은 얼룩과 아래로 끌어내린 붓결
    wash = np.exp(-np.clip(deep, 0, None) / reach) * grain * (1 + 0.12 * soft((1, wide), (0, 160)))
    crest = np.clip(1 - np.abs(deep - 1.6) / (2.2 + 0.7 * soft((1, wide), (0, 40))), 0, 1) * 0.5
    much = ((wash + crest * 0.6) * tone_much).clip(0, 1)[..., None]
    mist = np.clip((high - 8 - yy + 6 * soft((1, wide), (0, 60))) / 110, 0, 1)
    paper = np.array([241.0, 234, 219])      # 메뉴의 종이색(Brush.PAPER)
    return picture(paper * (1 - much) + INK * much, under * mist * mist * (3 - 2 * mist))


SUN_AT = 1030
## 능선의 바탕 높이, 짙기, 먹이 풀리는 길이, 씨앗, 봉우리들(가운데, 너비의 절반, 높이)
RIDGES = {
    "far": (150, 0.24, 80, 1, ((250, 230, 70), (620, 200, 96), (820, 120, 40), (1330, 190, 104), (1610, 180, 62))),
    "mid": (150, 0.38, 72, 2, ((90, 260, 78), (470, 170, 40), (900, 190, 34), (1180, 150, 30), (1560, 260, 92))),
    "near": (120, 0.52, 58, 3, ((0, 320, 66), (700, 260, 30), (1130, 240, 24), (1720, 330, 74))),
}


def moon(side=150):
    """옅은 먹구름을 두른 그믐달. 달은 비워 두고 둘레를 칠한다."""
    soft = noise(33)
    yy, xx = np.mgrid[0:side, 0:side].astype(float)
    x, y = (xx - side / 2) / (side / 2), (yy - side / 2) / (side / 2)
    far = np.hypot(x, y)
    halo = np.clip(1 - far, 0, 1) ** 0.9 * (0.62 + 0.10 * soft((side, side), 12))
    disc = np.clip((0.46 - np.hypot(x + 0.02, y)) * 40, 0, 1)
    bite = np.clip((0.42 - np.hypot(x + 0.22, y + 0.06)) * 40, 0, 1)
    crescent = disc * (1 - bite)
    alpha = np.maximum(halo * (1 - crescent), crescent)
    color = INK * (1 - crescent[..., None]) + PAPER * crescent[..., None]
    return picture(color, alpha)


def tab_training():
    return centered(art("growth/power.png"), 144, 144, 4)


def tab_weapon():
    page = Image.new("RGBA", (300, 300))
    fan = art("player/fan.png")
    fan = fan.crop(fan.getbbox())
    fan = fan.resize((240, round(fan.height * 240 / fan.width)), Image.LANCZOS)
    page.alpha_composite(fan, (30, (300 - fan.height) // 2))
    return centered(page, 144, 144, 2)


def tab_stage(side=432):
    """달 아래 산봉우리. 능선에서 아래로 붓을 끌어내린 결이 있고 밑은 안개에 풀린다."""
    soft = noise(5)
    yy, xx = np.mgrid[0:side, 0:side].astype(float)
    x, y = xx / side, yy / side
    alpha, solid = np.zeros((side, side)), np.zeros((side, side))
    grain = soft((side, side), (26, 2.4)) + 0.6 * soft((side, side), (12, 5))
    for middle, top, left, right, much in ((0.74, 0.40, 0.42, 0.34, 0.5), (0.30, 0.30, 0.34, 0.46, 0.8), (0.60, 0.56, 0.36, 0.44, 1.0)):
        slope = np.abs(x - middle) / np.where(x < middle, left, right)
        ridge = top + 0.60 * slope ** 0.92 + 0.012 * soft((1, side), (0, 6)) + 0.022 * soft((1, side), (0, 22))
        deep = y - ridge
        mist = np.clip((0.93 + 0.015 * soft((1, side), (0, 16)) - y) * 7, 0, 1)
        shade = np.where(x > middle, 1.0, 0.62)      # 달빛을 등진 쪽이 짙다
        wash = np.clip(deep * 90, 0, 1) * np.clip(0.92 - deep * 2.0, 0.10, 1) * np.clip(0.72 + 0.42 * grain, 0.12, 1.25) * shade * much
        crest = np.clip((0.017 + 0.006 * soft((1, side), (0, 14)) - np.abs(deep - 0.012)) * 110, 0, 1) * (0.7 + 0.3 * much)
        under = np.clip(deep * 90, 0, 1)
        alpha = alpha * (1 - under) + np.maximum(wash, crest).clip(0, 1) * mist
        alpha = np.maximum(alpha, crest * mist)
        solid = np.maximum(solid, under * mist)
    disc = np.hypot(x - 0.70, y - 0.19) + 0.004 * soft((side, side), 16)
    ring = np.clip((0.011 - np.abs(disc - 0.135)) * 140, 0, 1)
    alpha = np.maximum(alpha, ring)
    solid = np.maximum(np.maximum(alpha, solid), np.clip((0.135 - disc) * 90, 0, 1))
    much = (alpha / np.maximum(solid, 1e-3)).clip(0, 1)[..., None]
    return centered(picture(INK * much + PAPER * (1 - much), solid), 144, 144, 4)


def tab_job():
    hat = art("player/idle.png")
    box = hat.getbbox()
    top = hat.crop((box[0], box[1], box[2], box[1] + round((box[3] - box[1]) * 0.36)))
    alpha = np.asarray(top).astype(float)
    fade = np.clip((top.height - np.arange(top.height)) / 26, 0, 1)[:, None]
    alpha[..., 3] *= fade
    return centered(Image.fromarray(alpha.astype("uint8"), "RGBA"), 144, 144, 2)


def tab_codex(fine=4):
    """다섯 군데를 꿰맨 옛 책. 조금 기울어져 놓여 있다."""
    side = 144 * fine
    fill, line = Image.new("L", (side, side)), Image.new("L", (side, side))
    f, p = ImageDraw.Draw(fill), ImageDraw.Draw(line)
    def at(u, v):      # 책 위의 자리(0~1)를 기울어진 네모로
        return (side * (0.20 + 0.60 * u + 0.05 * (1 - v)), side * (0.10 + 0.78 * v + 0.03 * (1 - u)))
    f.polygon([at(0, 0), at(1, 0), at(1, 1), at(0, 1)], fill=255)
    outline = [at(0, 0), at(1, 0), at(1, 1), at(0, 1), at(0, 0)]
    p.line(outline, fill=255, width=5 * fine, joint="curve")
    p.line([at(0.83, 0), at(0.83, 1)], fill=255, width=round(1.8 * fine))
    for v in (0.08, 0.29, 0.5, 0.71, 0.92):
        p.line([at(0.83, v), at(1.0, v)], fill=255, width=round(2.4 * fine))
    label = [at(0.07, 0.08), at(0.46, 0.08), at(0.46, 0.74), at(0.07, 0.74)]
    p.line(label + label[:1], fill=255, width=round(2.2 * fine))
    font = ImageFont.truetype(str(ROOT / "ui/font/NanumBrushScript-Regular.ttf"), 37 * fine)
    for word, v in (("도", 0.265), ("감", 0.545)):
        p.text(at(0.262, v), word, font=font, fill=255, anchor="mm", stroke_width=round(0.7 * fine), stroke_fill=255)
    ink = shaken(np.asarray(line) / 255.0, 3.0, 16, 8)
    body = shaken(np.asarray(fill) / 255.0, 3.0, 16, 8)
    soft = noise(8)
    cover = PAPER * (0.80 + 0.045 * soft((side, side), 40))[..., None]
    mask = Image.new("L", (side, side))
    ImageDraw.Draw(mask).polygon(label, fill=255)
    tag = shaken(np.asarray(mask) / 255.0, 3.0, 16, 8)[..., None]
    cover = cover * (1 - tag) + PAPER * 1.02 * tag
    color = cover * (1 - ink[..., None]) + INK * ink[..., None]
    return centered(picture(color, np.maximum(body, ink)), 144, 144, 4)


JOBS = {
    "handscroll": handscroll, "coin": coin, "button": button, "frame": frame, "arrow": arrow, "night_strip": night_strip, "moon": moon,
    "tabs/training": tab_training, "tabs/weapon": tab_weapon, "tabs/stage": tab_stage, "tabs/job": tab_job, "tabs/codex": tab_codex,
    **{f"dawn_{which}": partial(dawn_ridge, which) for which in RIDGES},
}

if __name__ == "__main__":
    (OUT / "tabs").mkdir(exist_ok=True)
    only = sys.argv[1] if len(sys.argv) > 1 else ""
    for name, make in JOBS.items():
        if only in name:
            made = make()
            if name == "handscroll" or name.startswith("dawn"):      # 눈에 띄지 않는 잔빛을 덜어 300KB 아래로
                made = Image.fromarray(np.asarray(made) // 4 * 4 + 3 * (np.asarray(made) == 255).astype(np.uint8))
            made.save(OUT / f"{name}.png", optimize=True)
            print(name, (OUT / f"{name}.png").stat().st_size // 1024, "KB")
