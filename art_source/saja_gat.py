"""저승사자의 모자를 진짜 갓으로 바꾼다. 뽑기로는 넓은 챙이 나오지 않아, 갓을 붓 느낌으로 직접 그려 얹는다. 결과는 _m_saja_gat.png(동작을 뽑을 본)"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

HERE = Path(__file__).parent
BIG = 3      # 크게 그려 줄여서 가장자리를 부드럽게 한다
rng = np.random.default_rng(4)
base = Image.open(HERE / "_m_saja_black_2.png").convert("RGB")
W, H = base.size
DOWN = 60      # 갓이 위로 잘리지 않게 몸을 내린다
lower = Image.new("RGB", (W, H), (254, 254, 254))
lower.paste(base.resize((W - DOWN, H - DOWN), Image.LANCZOS), (DOWN // 2, DOWN))
base = lower
u = (W - DOWN) / 420.0      # 견본 크기(420) 기준으로 잰 자리
page = base.copy()
wipe = ImageDraw.Draw(page)
ox, oy = DOWN / 2, float(DOWN)
wipe.rectangle([ox + 180 * u, 0, ox + 240 * u, oy + 46 * u], fill=(254, 254, 254))      # 옛 모자와 흰 띠를 지운다

hat = Image.new("L", (W * BIG, H * BIG), 0)
draw = ImageDraw.Draw(hat)
k = u * BIG
cx, brim = 208.0, 46.0


def rough(points, wobble):      # 붓 가장자리처럼 조금 떨리게
    return [((x + rng.normal(0, wobble)) * k + ox * BIG, (y + rng.normal(0, wobble)) * k + oy * BIG) for x, y in points]


t = np.linspace(0, 2 * np.pi, 160)
draw.polygon(rough(zip(cx + 74 * np.cos(t), brim + 11.5 * np.sin(t)), 0.22), fill=235)      # 넓은 챙
draw.polygon(rough([(cx - 21, brim - 1), (cx - 17, brim - 45), (cx - 8, brim - 48.5), (cx + 8, brim - 48.5), (cx + 17, brim - 45), (cx + 21, brim - 1)], 0.25), fill=255)      # 좁고 높은 대우
for line in ([(189, brim + 9), (191, brim + 26), (197, brim + 38), (204, brim + 47)], [(219, brim + 9), (217, brim + 28), (211, brim + 40), (204, brim + 47)],
             [(204, brim + 47), (201, brim + 64), (203, brim + 84)], [(204, brim + 47), (207, brim + 62), (206, brim + 78)]):      # 턱을 따라 내려와 묶고 늘어뜨린 갓끈
    draw.line(rough(line, 0.0), fill=255, width=int(1.4 * k), joint="curve")
hat = hat.resize((W, H), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.5))
page.paste(Image.new("RGB", (W, H), (16, 14, 17)), (0, 0), hat)
page.save(HERE / "_m_saja_gat.png")
