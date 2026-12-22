"""방울, 신칼, 부채를 붓으로 그린다. 금속의 빛과 그늘 없이, 조금 어긋나게 칠한 옅은 색 위에 굵기가 변하는 먹선만 얹는다.
장승은 고른 그림(_r_guard_*)을 먹빛으로 눌러 두 눈만 노랗게 남긴다. 다 그리면 player/에 넣는다."""
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.interpolate import splev, splprep

import brush
from more_art import cut_out
from tone import INK, PAPER, YELLOW, grey

HERE = Path(__file__).parent
OUT = HERE.parent / "player"
# 고른 장승 그림에서 얼굴의 가운데와 반폭·반높이, 두 눈의 자리
FACE, EYES = (513, 440, 130, 150), [(465, 407), (561, 404)]


class Page:
    """먹선 한 장과 그 밑에 까는 색들."""

    def __init__(self, wide, high, seed):
        self.size, self.rng = (wide, high), np.random.default_rng(seed)
        self.sheet = Image.new("L", (wide * brush.FINE, high * brush.FINE))
        self.pen = ImageDraw.Draw(self.sheet)
        self.under = np.zeros((high, wide, 4))

    def stroke(self, points, width, bend=True, twice=False):
        """points를 지나는 붓 한 획."""
        points = np.array(points, float)
        if bend and len(points) > 2:
            path, _ = splprep(points.T, s=0, k=min(3, len(points) - 1))
            points = np.stack(splev(np.linspace(0, 1, 60), path), axis=1)
        else:
            points = np.stack([np.interp(np.linspace(0, len(points) - 1, 60), range(len(points)), points[:, k]) for k in (0, 1)], axis=1)
        points += np.cumsum(self.rng.normal(size=points.shape), axis=0) * width * 0.010      # 살짝 떨리는 손
        along = np.gradient(points, axis=0)
        out = np.stack([along[:, 1], -along[:, 0]], axis=1) / np.maximum(np.hypot(*along.T), 1e-6)[:, None]
        brush.sweep(self.pen, points, out, width, 0, self.rng)
        if twice:      # 가운데가 비지 않게 한 번 더
            brush.sweep(self.pen, points, out, width * 0.8, 0, self.rng)

    def ring(self, x, y, r, width):
        start = self.rng.uniform(-2.6, -1.8)
        turn = np.linspace(start, start + 2 * np.pi * 1.03, 14)
        self.stroke(np.stack([x + r * np.cos(turn), y + r * np.sin(turn) * 1.03], axis=1), width)

    def wash(self, draw, color, much=1.0, shift=(0, 0), dry=0.0):
        """draw(pen)가 그린 모양을 color로 고르게 칠한다. dry만큼 붓이 말라 종이가 드러난다."""
        mask = Image.new("L", self.size)
        draw(ImageDraw.Draw(mask))
        shape = np.asarray(mask).astype(float) / 255
        high, wide = shape.shape
        shape = ndimage.shift(shape, shift[::-1], order=1)
        rough = ndimage.gaussian_filter(self.rng.normal(size=shape.shape), 7)
        shape = np.clip((ndimage.gaussian_filter(shape, 3) - 0.5 + 0.10 * rough / rough.std() * 0.6) * 5 + 0.5, 0, 1) * much
        if dry:
            hair = ndimage.gaussian_filter(self.rng.normal(size=shape.shape), (26, 1.6))
            shape *= np.clip(1 - dry * np.clip(hair / hair.std() - 0.7, 0, 2), 0, 1)
        low = self.under
        alpha = shape + low[..., 3] * (1 - shape)
        low[..., :3] = (np.array(color, float) * shape[..., None] + low[..., :3] * (low[..., 3] * (1 - shape))[..., None]) / np.maximum(alpha, 1e-6)[..., None]
        low[..., 3] = alpha

    def done(self):
        ink = np.asarray(self.sheet.resize(self.size, Image.LANCZOS)).astype(float) / 255
        low = self.under
        alpha = ink + low[..., 3] * (1 - ink)
        color = (INK * ink[..., None] + low[..., :3] * (low[..., 3] * (1 - ink))[..., None]) / np.maximum(alpha, 1e-6)[..., None]
        return Image.fromarray(np.dstack([color, alpha * 255]).clip(0, 255).astype("uint8"), "RGBA")


def save(picture, name, tall):
    picture = picture.crop(picture.getbbox())
    picture.convert("RGBa").resize((round(picture.width * tall / picture.height), tall), Image.LANCZOS).convert("RGBA").save(OUT / f"{name}.png")


def bell():
    """일곱 방울. 노란 동그라미와 먹선, 틈 하나."""
    page = Page(560, 1180, 3)
    spots = [(280, 118, 84), (150, 200, 84), (410, 200, 84), (280, 268, 90), (168, 356, 82), (392, 356, 82), (280, 432, 80)]
    page.wash(lambda pen: pen.line([(280, 470), (280, 900)], fill=255, width=40), PAPER)
    for x, y, r in spots:
        page.wash(lambda pen: pen.ellipse([x - r - 10, y - r - 10, x + r + 10, y + r + 10], fill=255), PAPER)
        page.wash(lambda pen: pen.ellipse([x - r + 4, y - r + 4, x + r - 4, y + r - 4], fill=255), YELLOW, 1.0, (7, 6), 0.35)
    page.stroke([(276, 500), (284, 640), (278, 800), (282, 905)], 46, twice=True)
    for x, y, r in spots:
        page.ring(x, y, r, 25)
        turn = page.rng.uniform(-0.5, 0.5) + (x - 280) / 420
        way = np.array([np.cos(turn), np.sin(turn)])
        page.stroke([np.array([x, y + 14]) - way * r * 0.5, np.array([x, y + 30]), np.array([x, y + 14]) + way * r * 0.5], 21)
    page.stroke([(222, 520), (280, 540), (340, 518)], 34)      # 자루를 묶은 끈
    page.stroke([(268, 530), (214, 660), (238, 820), (150, 1010), (166, 1130)], 36, twice=True)
    page.stroke([(292, 530), (356, 670), (330, 830), (424, 990), (402, 1150)], 30)
    page.stroke([(286, 540), (322, 700), (286, 860), (330, 1040)], 20)
    return page.done()


def sinkal():
    """신칼. 흰 종이 날에 한 획으로 그은 칼등, 먹 자루, 흰 종이술 세 가닥."""
    page = Page(460, 1240, 8)
    blade = [(236, 34), (318, 190), (326, 660), (150, 664), (146, 250)]
    page.wash(lambda pen: pen.polygon(blade, fill=255), PAPER)
    page.wash(lambda pen: pen.polygon([(250, 90), (316, 210), (322, 650), (262, 650)], fill=255), np.array([150.0, 146, 144]), 0.75, (0, 0), 0.9)
    foot = [(92, 1130), (128, 1196), (168, 1150), (206, 1222), (244, 1160), (284, 1220), (318, 1150), (360, 1190), (388, 1118)]      # 종이술: 가늘게 오린 흰 종이 다발
    skirt = [(214, 830), (166, 930), (118, 1040)] + foot + [(360, 1030), (312, 926), (264, 830)]
    page.wash(lambda pen: pen.polygon(skirt, fill=255), PAPER)
    page.stroke([(212, 830), (160, 930), (112, 1050), (92, 1130)], 17)
    page.stroke([(266, 830), (318, 926), (370, 1040), (388, 1118)], 26)
    page.stroke(foot, 10, bend=False)
    for top, bottom, wide in [((228, 850), (168, 1140), 9), ((238, 850), (242, 1150), 13), ((250, 850), (316, 1140), 9)]:
        page.stroke([top, ((top[0] + bottom[0]) / 2 + 4, 980), bottom], wide)
    page.stroke([(236, 664), (240, 760), (236, 872)], 62, twice=True)      # 자루
    page.stroke([(118, 672), (240, 690), (352, 664)], 44, twice=True)      # 코등이
    page.stroke([(238, 24), (308, 150), (330, 330), (328, 668)], 42, twice=True)      # 등은 굵게
    page.stroke([(236, 28), (164, 170), (144, 380), (150, 668)], 22)      # 날은 가늘게
    return page.done()


def fan():
    """부채. 흰 종이에 먼 산 세 봉우리, 먹 살, 노란 술."""
    page = Page(1180, 960, 5)
    hub = np.array([590.0, 760.0])
    spot = lambda turn, far: tuple(hub + far * np.array([np.sin(turn), -np.cos(turn)]))
    edge = np.linspace(-1.16, 1.16, 40)
    page.wash(lambda pen: pen.polygon([spot(t, 640) for t in edge] + [spot(t, 226) for t in edge[::-1]], fill=255), PAPER)
    for t in np.linspace(-0.92, 0.92, 7):      # 종이 뒤로 비치는 살
        page.stroke([spot(t, 40), spot(t, 232)], 19, bend=False)
        page.wash(lambda pen: pen.line([spot(t, 236), spot(t, 626)], fill=255, width=5), np.array([176.0, 171, 164]), 0.8)
    for x, y, wide, high, much in [(420, 420, 150, 130, 0.45), (770, 410, 170, 120, 0.4), (600, 392, 190, 190, 0.75)]:      # 산
        page.wash(lambda pen: pen.polygon([(x - wide, y + 50), (x - wide * 0.35, y - high * 0.45), (x, y - high), (x + wide * 0.4, y - high * 0.4), (x + wide, y + 50)], fill=255), np.array([110.0, 106, 106]), much, (0, 0), 0.7)
        page.stroke([(x - wide, y + 50), (x - wide * 0.35, y - high * 0.45), (x, y - high), (x + wide * 0.4, y - high * 0.4), (x + wide, y + 50)], 24 if much > 0.5 else 15, bend=False)
        page.stroke([(x, y - high), (x + 18, y - high * 0.4), (x - 6, y + 20)], 16 if much > 0.5 else 9)
    page.stroke([spot(t, 640) for t in edge[::4]] + [spot(1.16, 640)], 26)
    page.stroke([spot(t, 226) for t in edge[::5]] + [spot(1.16, 226)], 15)
    for side in (-1, 1):
        page.stroke([spot(1.16 * side, -30), spot(1.17 * side, 300), spot(1.16 * side, 660)], 48, twice=True)
    page.wash(lambda pen: pen.polygon([(572, 790), (610, 790), (640, 930), (540, 930)], fill=255), YELLOW, 1.0, (0, 0), 0.5)
    for x in (-34, -10, 14, 38):
        page.stroke([(590 + x * 0.3, 792), (590 + x * 0.8, 860), (590 + x, 936)], 10)
    page.ring(590, 768, 20, 24)
    return page.done()


def jangseung(source="_r_guard_a_5"):
    """벼락 맞은 고목 장승. 몸은 거의 검은 먹 덩어리로 누르고, 얼굴의 밝은 곳과 금줄만 남긴 뒤 두 눈에 노란 불을 켠다."""
    rgba = np.asarray(brush.outline(cut_out(source, 3), 7, 9)).astype(float)
    light = rgba[..., :3] @ np.array([0.30, 0.59, 0.11])
    vivid = rgba[..., :3].max(axis=2) - rgba[..., :3].min(axis=2)
    straw = ndimage.binary_dilation(ndimage.binary_opening((vivid > 30) & (rgba[..., 3] > 128), iterations=2), iterations=14)      # 금줄과 거기 매단 종이
    yy, xx = np.mgrid[0:light.shape[0], 0:light.shape[1]]
    face = (np.abs(xx - FACE[0]) < FACE[2]) & (np.abs(yy - FACE[1]) < FACE[3])
    blank, count = ndimage.label((light > 214) & ~face & ~straw)      # 가지 사이에 남은 흰 바탕
    big = 1 + np.nonzero(ndimage.sum_labels(blank > 0, blank, range(1, count + 1)) > 60)[0]
    alpha = rgba[..., 3] * (1 - np.clip(ndimage.gaussian_filter(ndimage.binary_dilation(np.isin(blank, big), iterations=3).astype(float), 1.0) * 1.3, 0, 1))
    dark = 255 * np.clip((ndimage.median_filter(light, 7) - 88) / 120, 0, 1) ** 1.25      # 가는 빗금은 먹 속에 묻힌다
    rope = ndimage.gaussian_filter(straw.astype(float), 3)
    level = dark * (1 - rope) + np.clip(light * 1.12, 0, 255) * rope
    color = grey(np.repeat(level[..., None], 3, axis=2))
    for x, y in EYES:
        near = np.hypot((xx - x) / 1.25, yy - y)
        glow = np.clip(1 - near / 62, 0, 1)[..., None] ** 1.5 * 0.8
        color = color * (1 - glow) + YELLOW * glow
        ball = ndimage.gaussian_filter(ndimage.binary_dilation((near < 24) & (light > 120), iterations=3).astype(float), 1.2)[..., None]
        color = color * (1 - ball) + np.array([255.0, 232, 140]) * ball
    return Image.fromarray(np.dstack([color.clip(0, 255), alpha]).astype("uint8"), "RGBA")


if __name__ == "__main__":
    want = sys.argv[1:] or ["bell", "sinkal", "fan", "jangseung"]
    if "bell" in want:
        picture = bell()
        save(picture, "bell", 300)
        save(picture, "rite_bell", 84)
    if "sinkal" in want:
        save(sinkal(), "sinkal", 340)
    if "fan" in want:
        save(fan(), "fan", 340)
    if "jangseung" in want:
        save(jangseung(), "jangseung", 420)
    print("완료", *want)
