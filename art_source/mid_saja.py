"""저승사자의 그림. 자세마다 얼굴과 갓이 달라서, 한 머리(넓은 갓과 입 다문 흰 얼굴)를 만들어 모든 자세에 얹는다.
발은 지우고 옷자락 끝을 먹으로 풀어 놓는다. mid_cut.py가 부른다."""
import numpy as np
from PIL import Image, ImageDraw, ImageFont
from scipy import ndimage

from mid_cut import OUT, WHITE, placed, rgba, solid, tint
from paper_cut import INK, LIGHT, ROOT, picked

W = 1024
rng = np.random.default_rng(21)
CHIN, BIGGER = (495, 266), 1.22      # 머리 그림의 턱 끝. 작은 화면에서도 갓과 얼굴이 보이게 머리를 조금 키운다
FACE = [(457, 150), (456, 190), (460, 200), (459, 222), (468, 241), (478, 264), (485, 269), (500, 268), (522, 251), (535, 234), (541, 229), (551, 204), (557, 198), (557, 150)]
# 자세마다: 본 그림, 지울 옛 머리, 지울 다른 것들, 새 턱 자리, 머리가 기운 각도
POSES = {
    "drift": ("saja_gat", [(330, 10), (700, 10), (700, 196), (562, 200), (556, 212), (545, 227), (535, 240), (520, 254), (500, 268), (484, 268), (470, 246), (460, 222), (456, 200), (330, 196)], [], (497, 270), 0),
    "call": ("saja_call_1", [(330, 10), (700, 10), (700, 192), (566, 196), (560, 215), (546, 236), (536, 262), (515, 277), (490, 277), (478, 262), (465, 230), (458, 200), (330, 196)], [], (505, 276), 0),
    "raise": ("saja_raise_1", [(330, 10), (700, 10), (700, 196), (562, 200), (556, 218), (545, 232), (535, 241), (522, 255), (500, 268), (482, 268), (470, 250), (458, 220), (455, 200), (330, 196)], [], (492, 268), 0),
    "throw": ("saja_throw_1", [(330, 10), (700, 10), (700, 196), (556, 200), (551, 212), (541, 224), (531, 236), (522, 250), (505, 262), (490, 270), (478, 267), (468, 246), (457, 220), (454, 200), (330, 196)],
              [[(0, 280), (100, 303), (139, 304), (158, 305), (161, 308), (150, 317), (145, 322), (100, 345), (0, 360)]], (487, 270), 4),
    "reel": ("saja_reel_1", [(330, 60), (600, 60), (600, 168), (530, 194), (519, 215), (506, 226), (500, 250), (498, 276), (488, 291), (474, 291), (455, 272), (446, 262), (400, 262), (380, 250), (330, 262)], [], (486, 288), 20),
}
HAND = [(392, 292), (378, 291), (384, 272), (402, 262), (418, 238), (434, 224), (452, 217), (463, 222), (463, 235), (455, 250), (441, 257), (428, 265), (420, 278), (408, 288)]      # 얼굴을 가린 손
LOOP = [(352, 640), (398, 640), (396, 790), (318, 790), (318, 690)]      # 손에 든 오랏줄 고리. 안쪽은 비어 있다
TRAIN = [(696, 830), (1023, 780), (1023, 1023), (640, 1023), (672, 930)]      # 뒤로 끌리는 옷자락 끝
FOOT_AT = (512, 940)      # 본 그림에서 발밑이 되는 점


def area(points, blur=0.8):
    page = Image.new("L", (W, W))
    ImageDraw.Draw(page).polygon(points, fill=255)
    return ndimage.gaussian_filter(np.asarray(page) / 255.0, blur)


def line(size, seed, count=W):
    x = ndimage.gaussian_filter1d(np.random.default_rng(seed).normal(size=count), size)
    return x / x.std()


def head():
    """갓과 얼굴. 얼굴은 입을 다문 것(gat_2), 갓은 챙이 넓은 것(raise_1)에서 온다."""
    face = np.asarray(picked("saja_gat_2")).astype(float).copy()
    page = Image.fromarray(face.astype("uint8"))
    pen = ImageDraw.Draw(page)
    for x, y, a, b in ((474, 209, 8, 14), (507, 207, 14, 15)):      # 움푹 파인 눈구멍을 덮고 먹 점만 찍는다
        pen.ellipse([x - a, y - b, x + a, y + b], fill="white")
    pen.polygon([(529, 208), (516, 218), (508, 231), (506, 248), (513, 248), (521, 235), (527, 224), (529, 216)], fill="white")      # 해골처럼 파인 볼을 메운다
    for x, y, a, b in ((473, 209, 5, 7), (506, 208, 6.5, 7.5)):
        pen.ellipse([x - a, y - b, x + a, y + b], fill=(8, 6, 8))
    done = rgba(tint(np.asarray(page).astype(float)), area(FACE))
    hat = np.asarray(picked("saja_raise_1")).astype(float)
    fine = 4
    shape = Image.new("L", (W * fine, W * fine))
    pen = ImageDraw.Draw(shape)
    t = np.linspace(0, 2 * np.pi, 240)
    rough = 1 + 0.010 * line(3, 5, 240)
    pen.polygon([(float((509 + 169 * np.cos(a) * r) * fine), float((163 + 24.5 * np.sin(a) * r) * fine)) for a, r in zip(t, rough)], fill=255)
    pen.polygon([(x * fine, y * fine) for x, y in ((470, 69), (478, 64), (500, 61), (530, 61), (545, 64), (551, 70), (560, 150), (461, 150))], fill=255)
    shape = np.asarray(shape.resize((W, W), Image.LANCZOS)) / 255.0
    dark = np.where((hat @ LIGHT < 110)[..., None], hat, 12.0)
    top = Image.new("RGBA", (W, W))
    top.alpha_composite(rgba(tint(dark), shape))
    done.alpha_composite(Image.fromarray(np.roll(np.asarray(top), -5, axis=0)))      # 챙을 조금 올려 눈이 보이게
    return done


def put(head_art, chin, turn):
    """머리를 턱 자리에 맞춰 키우고 기울인다."""
    a = np.radians(turn)
    back = np.array([[np.cos(a), -np.sin(a)], [np.sin(a), np.cos(a)]]) / BIGGER
    shift = np.array(CHIN) - back @ np.array(chin)
    return head_art.convert("RGBa").transform((W, W), Image.AFFINE, (back[0, 0], back[0, 1], shift[0], back[1, 0], back[1, 1], shift[1]), Image.BICUBIC).convert("RGBA")


def melt(page, alpha):
    """옷자락 끝이 먹으로 풀린다. 어디까지 남는지가 붓털처럼 들쭉날쭉하다."""
    yy = np.arange(W)[:, None]
    low = 925 + 20 * line(17, 3) + 12 * line(3.0, 4)
    left = np.clip((low - yy) / (150 + 26 * line(14, 6)), 0, 1)
    hair = ndimage.gaussian_filter(np.random.default_rng(7).normal(size=(W, W)), (46, 1.5))
    hair = hair / hair.std()
    dry = np.clip(left * 2.3 - (hair * 0.62 + 0.55) * (1 - left), 0, 1) * np.clip(left * 2.6, 0, 1) ** 0.7
    dark = np.clip((235 - page @ LIGHT) / 120, 0, 1)
    soft = np.clip((yy - 780) / 90, 0, 1)      # 아래로 갈수록 옅은 먹은 옅게 비친다
    return alpha * dry * (1 - soft * (1 - dark))


def names(page):
    """펼친 두루마리에 이름을 세로로 적는다. 마지막 이름만 붉다."""
    font = ImageFont.truetype(str(ROOT / "ui/font/NanumBrushScript-Regular.ttf"), 44)
    pen = ImageDraw.Draw(page)
    for i, words in enumerate(("개똥이", "곱단이", "마당쇠", "네이름")):
        red = i == 3
        for k, word in enumerate(words):
            pen.text((566 - i * 40, 440 + k * 58), word, font=font, fill=(168, 36, 48) if red else (30, 26, 30), anchor="mm", stroke_width=2 if red else 1)
    return page


def make():
    top = head()
    for name, (source, old, off, chin, turn) in POSES.items():
        picture = picked(source)
        for part in off:
            ImageDraw.Draw(picture).polygon(part, fill="white")
        page = np.asarray(picture).astype(float)
        alpha = solid(page, 4)
        if name == "drift":
            rope = np.clip((238 - page @ LIGHT) / 30, 0, 1)
            inside = area(LOOP)
            alpha = alpha * (1 - inside) + rope * inside * alpha
            alpha *= 1 - area([(0, 790), (374, 790), (366, 1023), (0, 1023)], 3)      # 옷 밖으로 튄 먹
        alpha = melt(page, alpha * (1 - area(old)) * (1 - area(TRAIN, 7)))
        color = tint(page)
        if name == "call":      # 붉은 글씨까지 남기려고 색을 입힌 뒤에 쓴다
            color = np.asarray(names(Image.fromarray(color.clip(0, 255).astype("uint8")))).astype(float)
        body = rgba(color, alpha)
        body.alpha_composite(put(top, chin, turn))
        if name == "reel":
            body.alpha_composite(rgba(tint(page), area(HAND) * solid(page, 4)))
        done, move = placed(body, 1.0, 0, FOOT_AT, foot=(256, 490))
        done.save(OUT / f"saja_{name}.png")
        if name == "throw":
            print("줄을 쥔 손", move((146, 312)))
