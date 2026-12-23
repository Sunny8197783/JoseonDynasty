"""중간 보스가 쓰는 것들: 여우구슬, 솟아오르는 먹 손, 오랏줄 한 마디, 떨어뜨린 두루마리. mid_cut.py가 부른다."""
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy import ndimage

from mid_cut import OUT, WHITE, rgba, solid
from paper_cut import INK, LIGHT, ROOT, picked, soft
from tone import RED

FONT = str(ROOT / "ui/font/NanumBrushScript-Regular.ttf")


def bead(side=176):
    """얇은 먹 테를 두른 붉은 구슬. 가운데에만 작은 흰 점이 있어 달걀귀신의 머리와 헷갈리지 않는다.
    붉은 꼬리를 끌며 오른쪽으로 난다. 구슬 가운데는 가로 0.68, 지름은 0.325"""
    fine = 4
    yy, xx = np.mgrid[0:side, 0:side] / side
    x, y = xx - 0.68, yy - 0.5
    ball = np.hypot(x, y)
    r = 0.1625
    back = np.clip(-x / 0.64, 0, 1)
    wave = 0.030 * np.sin(back * 7.0) * back
    half = 0.150 * (1 - back) ** 0.9
    hair = ndimage.gaussian_filter(np.random.default_rng(4).normal(size=(side, side)), (1.6, 26))
    tail = np.clip((half - np.abs(y - wave) + 0.012 * hair / hair.std() * back) * side / 2.2, 0, 1) * (x < 0) * np.clip(1.25 - back * 1.05, 0, 1)
    wobble = 1 + 0.03 * np.sin(np.arctan2(y, x) * 3 + 0.6)
    inside = np.clip((r * wobble - ball) * side / 1.4, 0, 1)
    core = np.clip((r * wobble * 0.86 - np.hypot(x - 0.003, y + 0.004)) * side / 1.6, 0, 1)
    dot = np.clip((r * 0.30 - np.hypot(x - 0.002, y + 0.004) * (1 + 0.05 * np.sin(np.arctan2(y, x) * 2))) * side / 2.4, 0, 1)
    color = RED * np.ones((side, side, 3))
    color = color * (1 - inside[..., None]) + INK * inside[..., None]
    color = color * (1 - core[..., None]) + RED * 1.08 * core[..., None]
    shade = np.clip((np.hypot(x + 0.035, y + 0.045) - 0.095) / 0.09, 0, 1)[..., None] * core[..., None] * 0.45      # 둥글어 보이게 아래쪽만 조금 어둡다
    color = color * (1 - shade) + INK * shade
    glow = np.exp(-((np.hypot(x, y + 0.004) / (r * 0.52)) ** 2))[..., None] * core[..., None] * 0.45      # 흰 점 둘레가 붉게 달아오른다
    color = color * (1 - glow) + np.array([236.0, 120, 104]) * glow
    color = color * (1 - dot[..., None]) + np.array([255.0, 253, 247]) * dot[..., None]
    return rgba(color, np.maximum(tail, inside))


def hand(close, side=384):
    """바닥에서 솟은 먹 손. 두 팔 든 자세의 활짝 편 손을 떼어 검게 물들인다. close가 1이면 손가락이 오므라든다."""
    page = picked("saja_raise_1").crop((118, 38, 262, 182)).resize((576, 576), Image.LANCZOS).filter(ImageFilter.GaussianBlur(1.6))
    pen = ImageDraw.Draw(page)
    pen.polygon([(576, 290), (550, 330), (420, 510), (380, 576), (576, 576)], fill="white")      # 소매는 빼고 손목을 막는다
    pen.line([(550, 330), (420, 510)], fill="black", width=10)
    look = np.asarray(page).astype(float)
    shape = solid(np.pad(look, ((40, 40), (40, 40), (0, 0)), constant_values=255), 3)[40:-40, 40:-40]
    shape = np.clip((shape - 0.5) * 3 + 0.5, 0, 1)
    dark = np.clip((190 - look @ LIGHT) / 110, 0, 1)
    a = np.radians(64)      # 손가락이 위로 가게 돌린다
    yy, xx = np.mgrid[0:side, 0:side].astype(float)
    palm = (side * 0.49, side * 0.60)
    x, y = xx - palm[0], palm[1] - yy
    up = np.clip(y / (side * 0.52), 0, 1)
    y = y * (1 + 0.55 * close * up)      # 손끝이 내려오고 안쪽으로 모인다
    x = x / (1 + close * (0.16 * np.sin(up * np.pi) - 0.62 * up ** 2.2))
    scale = 1.52
    u = 312 + (x * np.cos(a) * scale + -y * np.sin(a) * scale)
    v = 268 + (-x * np.sin(a) * scale + -y * np.cos(a) * scale)
    take = lambda layer: ndimage.map_coordinates(layer, [v, u], order=1, mode="constant")
    alpha, line = take(shape), take(dark * shape)
    edge = alpha * (1 - ndimage.gaussian_filter(alpha, 3.4)) * 2.0
    glow = np.clip(line * (ndimage.gaussian_filter(alpha, 5) > 0.93) * 0.62, 0, 1)      # 손금만 옅게 남긴다
    color = INK * 0.8 * (1 - glow[..., None]) + np.array([176.0, 168, 156]) * glow[..., None]
    # 손목은 먹물 속에서 솟는다: 밑동에 퍼진 먹과 튄 방울
    base = np.hypot((xx - palm[0]) / (side * 0.30), (yy - side * 0.90) / (side * 0.060))
    rough = soft((side, side), 9)
    pool = np.clip((1.0 + 0.16 * rough - base) * 7, 0, 1)
    arm = np.clip((side * 0.105 + 3 * rough - np.abs(xx - palm[0] - 3)) / 2.5, 0, 1) * (yy > side * 0.70) * (yy < side * 0.91)
    alpha = np.clip(np.maximum(np.maximum(alpha * (yy < side * 0.88), arm), pool), 0, 1)
    page = rgba(color, alpha)
    pen = ImageDraw.Draw(page)
    rng = np.random.default_rng(12 + int(close * 10))
    for i in range(15):
        turn = rng.uniform(np.pi * 1.06, np.pi * 1.94)
        far, r = rng.uniform(0.27, 0.42) * side, rng.uniform(1.5, 5.5)
        cx, cy = palm[0] + np.cos(turn) * far, side * 0.89 + np.sin(turn) * far * 0.55
        pen.ellipse([cx - r, cy - r * 1.3, cx + r, cy + r * 1.3], fill=tuple(int(c) for c in INK) + (235,))
    return page


def rope(wide=72, high=30):
    """꼰 줄 한 마디. 옆으로 이어 붙인다."""
    fine = 4
    yy, xx = np.mgrid[0:high * fine, 0:wide * fine].astype(float)
    x, y = xx / (wide * fine), yy / (high * fine) - 0.5
    turn = (x * 3 - y * 0.95 + 0.10 * np.sin(y * np.pi * 2)) % 1.0
    strand = np.abs(turn - 0.5) * 2
    bulge = 0.40 + 0.065 * np.cos((x * 3 + 0.5) * 2 * np.pi)
    inside = np.clip((bulge - np.abs(y)) * high * fine / 3, 0, 1)
    rim = np.clip((np.abs(y) - bulge + 0.105) * 22, 0, 1)
    line = np.clip((strand - 0.74) * 9, 0, 1)
    dark = np.clip(np.maximum(line, rim) + 0.32 * np.clip(y * 2 + 0.2, 0, 1), 0, 1)[..., None]
    color = np.array([214.0, 205, 188]) * (1 - dark) + INK * dark
    return rgba(color, inside).convert("RGBa").resize((wide, high), Image.LANCZOS).convert("RGBA")


def scroll(wide=300, high=170):
    """바닥에 떨어진 이름 두루마리. 양 끝이 말려 있다."""
    fine = 3
    page = Image.new("RGBA", (wide * fine, high * fine))
    pen = ImageDraw.Draw(page)
    ink, paper = tuple(int(c) for c in INK) + (255,), tuple(int(c) for c in WHITE) + (255,)
    k = fine
    sheet = [(52, 30), (250, 22), (254, 138), (46, 146)]
    pen.polygon([(x * k, y * k) for x, y in sheet], fill=paper, outline=ink, width=3 * k)
    font = ImageFont.truetype(FONT, 42 * k)
    for i, words in enumerate(("개똥이", "곱단이", "마당쇠", "네이름")):
        for j, word in enumerate(words):
            red = i == 3
            pen.text(((224 - i * 45) * k, (50 + j * 34) * k), word, font=font, fill=tuple(int(c) for c in RED) + (255,) if red else ink, anchor="mm", stroke_width=k if red else 0)
    for x, top, low, r in ((44, 18, 156, 13), (256, 12, 150, 13)):      # 말린 축
        pen.rounded_rectangle([(x - 5) * k, (top - 9) * k, (x + 5) * k, (low + 9) * k], 4 * k, fill=ink)
        pen.rounded_rectangle([(x - r) * k, top * k, (x + r) * k, low * k], 8 * k, fill=paper, outline=ink, width=3 * k)
        pen.line([((x + 4) * k, (top + 8) * k), ((x + 4) * k, (low - 8) * k)], fill=(120, 114, 108, 255), width=2 * k)
    a = np.array(page)
    move = np.mgrid[0:a.shape[0], 0:a.shape[1]] + 2.6 * np.stack([soft(a.shape[:2], 14), soft(a.shape[:2], 14)])      # 손으로 그은 떨림
    a = np.stack([ndimage.map_coordinates(a[..., c].astype(float), move, order=1) for c in range(4)], axis=2)
    page = Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA").rotate(-9, Image.BICUBIC, expand=True)
    return page.convert("RGBa").resize((round(page.width / fine), round(page.height / fine * 0.72)), Image.LANCZOS).convert("RGBA")


def fox_things():
    bead().save(OUT / "gumiho_bead.png")


def saja_things():
    for i, close in enumerate((0.0, 0.5, 1.0)):
        page = hand(close)
        for left in (0, page.width - 40):      # 뽑은 그림의 귀퉁이에 남은 먹 조각
            page.paste((0, 0, 0, 0), (left, page.height - 20, left + 40, page.height))
        page.save(OUT / f"saja_hand{i + 1}.png")
    rope().save(OUT / "saja_rope.png")
    scroll().save(OUT / "saja_scroll.png")
