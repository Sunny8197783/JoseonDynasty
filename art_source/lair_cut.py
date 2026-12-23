"""두억시니의 싸움터 그림을 뽑은 그림(_m_lair_*.png)에서 떼어 map/lair_*.png로 만든다. 다시 실행하면 같은 결과가 나온다.
사용: lair_cut.py [이름...]  (이름이 없으면 모두)"""
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

from paper_cut import HERE, LIGHT, ROOT
from brush import noise

INK = np.array([15.0, 13, 16])
OUT = ROOT / "map"


def light_of(name):
    return np.asarray(Image.open(HERE / f"_m_lair_{name}.png").convert("RGB")).astype(float) @ LIGHT


def inked(alpha, color=INK):
    """먹 한 겹. color는 한 빛깔이거나 점마다의 빛깔"""
    color = np.broadcast_to(np.asarray(color, dtype=float), alpha.shape + (3,))
    return Image.fromarray(np.dstack([color.clip(0, 255), alpha.clip(0, 1) * 255]).astype("uint8"), "RGBA")


def shrink(picture, wide):
    high = round(picture.height * wide / picture.width)
    return picture.convert("RGBa").resize((wide, high), Image.LANCZOS).convert("RGBA")


def save(picture, name, colors=0):
    """colors를 주면 빛깔 수를 줄여 가볍게 한다."""
    path = OUT / f"lair_{name}.png"
    if colors:
        picture = picture.quantize(colors, method=Image.Quantize.FASTOCTREE, dither=Image.Dither.FLOYDSTEINBERG).convert("RGBA")
    picture.save(path, optimize=True)
    print(name, picture.size, path.stat().st_size // 1024, "KB")


def moon():
    """그림 속 흰 달을 핏빛으로. 둘레에 번진 붉은 물기까지"""
    page = light_of("back_2")
    x, y, r, big, side = 518, 298, 134, 1.6, 640
    half = round(side / 2 / (big * 1.04))      # 달 가장자리의 밤하늘이 묻어나지 않게 조금 더 키운다
    cut = Image.fromarray(page[y - half:y + half, x - half:x + half].astype("float32")).resize((side, side), Image.LANCZOS)
    yy, xx = np.mgrid[0:side, 0:side] - (side - 1) / 2
    far, edge = np.hypot(xx, yy), r * big
    rng = np.random.default_rng(3)
    edge = edge + noise((side, side), 26, rng) * 1.6 + noise((side, side), 7, rng) * 0.8
    level = np.clip((ndimage.gaussian_filter(np.asarray(cut), 1.2) - 150) / 100, 0, 1) ** 1.5
    level = level * 0.72 + 0.20 + 0.05 * noise((side, side), 60, rng) - 0.34 * np.clip(far / edge, 0, 1) ** 5      # 둘레로 갈수록 어둡다
    level = level.clip(0, 1)[..., None]
    disc = np.array([58.0, 10, 18]) * (1 - level) + np.array([198.0, 42, 50]) * level
    body = np.clip((edge - far) / 2.2, 0, 1)
    glow = 0.55 * np.clip(1 - (far - r * big) / (side / 2 - r * big), 0, 1) ** 2.3 * (1 + 0.10 * noise((side, side), 40, rng))
    color = disc * body[..., None] + np.array([110.0, 16, 26]) * (1 - body[..., None])
    save(inked(np.maximum(body, glow), color), "moon")


def ridge(page, x0, x1, start):
    """산과 하늘이 갈리는 선. 골짜기 바닥(start)에서 위로 가며 위가 밝고 아래가 어두운 곳을 잇는다."""
    calm = ndimage.gaussian_filter1d(ndimage.gaussian_filter(page, 1.0), 2.0, axis=0)
    step = np.roll(calm, 7, axis=0) - np.roll(calm, -7, axis=0)
    step[:8] = 0
    cols = range(start[0], x0 - 1, -1) if abs(start[0] - x1) < abs(start[0] - x0) else range(start[0], x1)
    best = np.full(page.shape[0], -1e9)
    best[start[1] - 20:start[1] + 20] = 0
    back = []
    for x in cols:
        near = np.stack([np.roll(best, k) - abs(k) * 0.4 for k in range(-9, 10)])
        pick = near.argmax(axis=0)
        back.append(pick - 9)
        best = near.max(axis=0) + np.clip(step[:, x], -20, 45)
    y = int(best[:700].argmax())
    line = {}
    for x, moved in zip(reversed(cols), reversed(back)):
        line[x] = y
        y = int(np.clip(y - moved[y], 0, page.shape[0] - 1))
    return np.array([line[x] for x in sorted(line)], dtype=float), min(line)


def peak(name, up, down, wide, clear):
    """오른쪽으로 오르는 비탈(up)과 내리는 비탈(down)을 이어 봉우리 하나를 만든다. 아래는 안개로 풀린다."""
    high, pages, tops = 640, [], []
    for (source, x0, x1, start) in (up, down):
        page = light_of(source)
        top, first = ridge(page, x0, x1, start)
        page = page[:, first:first + len(top)]
        lowest = top[-1] if not tops else top[0]
        pages.append(page)
        tops.append(top - lowest)
    lift = 16 - min(t.min() for t in tops)
    joined = []
    for page, top, (source, x0, x1, start) in zip(pages, tops, (up, down)):
        real = ridge(light_of(source), x0, x1, start)[0]
        joined.append(ndimage.shift(page, (lift + top[0] - real[0], 0), order=1, mode="nearest"))
    page, top = np.concatenate(joined, axis=1)[:high], np.concatenate(tops) + lift
    rows = np.arange(high)[:, None]
    rng = np.random.default_rng(wide)
    seam = np.exp(-((np.arange(page.shape[1]) - pages[0].shape[1]) / 14.0) ** 2)[None, :]
    tone = 9 + (np.clip(page, 8, 90) - 8) * 0.32
    tone = tone * (1 - seam) + ndimage.gaussian_filter(tone, (2, 16)) * seam
    body = np.clip((rows - top[None, :]) / 2.0, 0, 1)
    fog = np.clip(1 - (rows - clear + 34 * noise(page.shape, 70, rng) + 14 * noise(page.shape, 22, rng)) / (high - clear - 40), 0, 1) ** 1.25
    save(shrink(inked(body * fog, tone[..., None] * np.array([0.97, 0.93, 1.02])).resize((page.shape[1], round(high * 1.3))), wide), name)


def peaks():
    peak("peak1", ("back_2", 516, 934, (516, 572)), ("back_2", 92, 516, (514, 572)), 500, 330)
    peak("peak2", ("back_1", 522, 868, (522, 600)), ("back_1", 140, 516, (516, 600)), 440, 300)


def woods():
    """죽은 숲 사이로 난 안개 낀 길. 산과 하늘과 달은 걷어 내고 나무와 땅과 안개만 남긴다."""
    page = light_of("back_2")
    thin = ndimage.gaussian_filter(page, 0.6)

    def trees(size, soft):
        around = ndimage.gaussian_filter(ndimage.grey_closing(thin, size=(size, size)), soft)      # 나무를 지운 바탕
        return np.clip((around - thin) / np.maximum(around * 0.72, 16) * 1.25 - 0.18, 0, 1)

    rows, cols = np.mgrid[0:1024, 0:1024].astype(float)
    side = np.abs(cols - 516)
    under = rows - (575 - 1.25 * np.clip(side - 10, 0, None))      # 산 윗선에서 얼마나 내려왔나
    deep = np.clip((under - 150) / 110, 0, 1)
    tree = trees(61, 6) * deep + trees(15, 2) * (1 - deep) * np.clip((under - 70) / 60, 0, 1)
    floor = 640 + 90 * np.clip(side / 430, 0, 1)      # 이 아래의 어두운 것은 땅이다
    ground = np.clip((170 - thin) / 130, 0, 1) * np.clip((rows - floor) / 60, 0, 1)
    alpha = np.maximum(tree, ground) * np.clip((1000 - rows) / 130, 0, 1) * np.clip((rows - 190) / 40, 0, 1)
    alpha *= np.clip(np.minimum(cols, 1023 - cols) / 50, 0, 1)
    alpha[alpha < 0.03] = 0
    color = np.repeat(np.clip(thin, 8, 90)[..., None], 3, axis=2) * 0.62
    save(inked(alpha[190:1010], color[190:1010]), "woods", 96)


def cut(name, box=None):
    """흰 바탕에서 먹만 떼어 낸다. 먹선 안쪽의 흰 곳은 잿빛 종이로 채워 뒤가 비치지 않게 한다."""
    page = light_of(name)
    ink = np.clip((246 - page) / 200, 0, 1)
    if box is not None:
        ink = ink * box
    solid = ndimage.binary_fill_holes(ndimage.binary_closing(np.pad(ink, 12) > 0.45, iterations=5))[12:-12, 12:-12]
    return page, ink, solid


def trimmed(picture, margin=4):
    x0, y0, x1, y1 = picture.getbbox()
    return picture.crop((max(x0 - margin, 0), max(y0 - margin, 0), min(x1 + margin, picture.width), min(y1 + margin, picture.height)))


def trees():
    """휘어진 죽은 나무와, 그 나무를 허리에서 꺾은 것"""
    page = light_of("tree_1")
    rows = np.arange(1024)[:, None]
    ink = np.clip((175 - page) / 110, 0, 1)      # 밑에 깔린 옅은 갈색 그림자는 뺀다
    tree = inked(ink, np.clip(page, 10, 80)[..., None] * 0.55)
    save(shrink(trimmed(tree), 620), "tree", 64)
    # 밑동은 그대로 서 있고, 윗부분은 옆으로 꺾여 매달린다.
    rng = np.random.default_rng(9)
    brink = 560 + 20 * ndimage.gaussian_filter1d(rng.normal(size=1024), 2.0) + 18 * ((np.arange(1024) // 9) % 2)      # 삐죽삐죽하게 찢긴 자리
    low = inked(ink * (rows > brink[None, :]), np.clip(page, 10, 80)[..., None] * 0.55)
    top = inked(ink * (rows < brink[None, :] + 26), np.clip(page, 10, 80)[..., None] * 0.55)
    hung = top.convert("RGBa").rotate(-104, resample=Image.BICUBIC, center=(452, 560), translate=(26, 22)).convert("RGBA")
    sheet = Image.new("RGBA", (1024, 1024))
    sheet.alpha_composite(hung)
    sheet.alpha_composite(low)
    save(shrink(trimmed(sheet), 620), "broken", 64)


def post():
    """쓰러져 가는 부러진 장승. 노란 술은 지우고 잿빛으로"""
    rgb = np.asarray(Image.open(HERE / "_m_lair_post_1.png").convert("RGB")).astype(float)
    mask = Image.new("L", (1024, 1024), 255)
    pen = ImageDraw.Draw(mask)
    pen.polygon([(648, 300), (672, 330), (720, 640), (690, 690), (600, 640), (606, 480), (628, 372)], fill=0)
    keep = np.asarray(mask) > 0
    vivid = ndimage.maximum_filter(rgb.max(axis=2) - rgb.min(axis=2), 5)
    page, ink, solid = cut("post_1", keep & (vivid < 40))
    alpha = np.maximum(ink, ndimage.gaussian_filter(solid.astype(float), 0.8))
    made = shrink(trimmed(inked(alpha, 10 + np.clip(page, 0, 255)[..., None] * 0.52)), 300)
    body = np.asarray(made).astype(float)
    high, wide = body.shape[:2]
    foot = np.linspace(0, 1, high)[:, None] + 0.035 * noise((high, wide), 9, np.random.default_rng(3))      # 밑동은 땅의 먹에 묻힌다
    body[..., 3] *= np.clip((0.985 - foot) / 0.13, 0, 1)
    save(Image.fromarray(body.astype(np.uint8), "RGBA"), "post", 64)


def bones():
    page, ink, solid = cut("bones_1")
    alpha = np.maximum(np.clip((200 - page) / 120, 0, 1), ndimage.gaussian_filter(solid.astype(float), 0.8))
    save(shrink(trimmed(inked(alpha, 12 + np.clip(page, 0, 255)[..., None] * 0.66)), 400), "bones", 64)


def ground():
    """잿빛으로 탄 땅(이음매 없는 타일), 그 위의 탄 자국과 갈라진 금"""
    paper = np.asarray(Image.open(ROOT / "player" / "paper.png").convert("RGB")).astype(float) @ LIGHT
    rng = np.random.default_rng(21)

    def cloud(size, shape=(640, 640)):
        x = ndimage.gaussian_filter(rng.normal(size=shape), size, mode="wrap")
        return x / x.std()

    tone = 128 + (paper - paper.mean()) * 1.7 + 5.0 * cloud(60) + 3.4 * cloud(16) + 2.6 * cloud(1.0)
    specks = ndimage.gaussian_filter((rng.random((640, 640)) > 0.9994).astype(float), 1.2, mode="wrap") * 260      # 재 알갱이
    tone = (tone - specks).clip(45, 168)
    paper = Image.fromarray((tone[..., None] * np.array([1.0, 0.975, 0.965])).clip(0, 255).astype("uint8"))
    paper.quantize(48, dither=Image.Dither.FLOYDSTEINBERG).save(OUT / "lair_paper.png", optimize=True)
    print("paper", (OUT / "lair_paper.png").stat().st_size // 1024, "KB")

    # 그을음: 가운데가 짙고, 바깥은 마른 붓처럼 성기게 흩어진다.
    yy, xx = np.mgrid[0:360, 0:600].astype(float)
    far = np.hypot((xx - 300) / 290, (yy - 180) / 170) + 0.16 * noise((360, 600), 80, rng) + 0.07 * noise((360, 600), 24, rng)
    body = np.clip(1.0 - far, 0, 1)
    dry = 0.5 + 0.5 * np.tanh(1.6 * noise((360, 600), 3.2, rng) + 0.9 * noise((360, 600), 11, rng) + 4.2 * (body - 0.42))
    save(inked(0.66 * np.minimum(body, 0.55) ** 0.8 * (0.35 + 0.65 * dry), np.array([30.0, 26, 28])), "scorch")
    for name, seed, wide, high, cell in (("crack1", 5, 620, 380, 74), ("crack2", 12, 460, 300, 60)):
        crack(name, seed, wide, high, cell)


def crack(name, seed, wide, high, cell):
    """바싹 타서 거북등처럼 갈라진 땅. 가운데는 틈이 벌어지고 바깥으로 갈수록 가늘어지다 끊긴다."""
    rng = np.random.default_rng(seed)
    big = 2
    h, w = high * big, wide * big
    yy, xx = np.mgrid[0:h, 0:w].astype(float)
    xx, yy = xx / big + 9 * noise((h, w), 60, rng) + 3 * noise((h, w), 15, rng), (yy / big + 6 * noise((h, w), 60, rng) + 2 * noise((h, w), 15, rng)) / 0.62
    spots = [(x + rng.uniform(-0.42, 0.42) * cell, y + rng.uniform(-0.42, 0.42) * cell) for y in np.arange(-cell, high / 0.62 + cell, cell) for x in np.arange(-cell, wide + cell, cell)]
    first, second = np.full((h, w), 1e9), np.full((h, w), 1e9)
    for (x, y) in spots:
        far = np.hypot(xx - x, yy - y)
        second = np.minimum(second, np.maximum(first, far))
        first = np.minimum(first, far)
    middle = np.hypot((np.mgrid[0:h, 0:w][1] / w - 0.5) * 2, (np.mgrid[0:h, 0:w][0] / h - 0.5) * 2) + 0.20 * noise((h, w), 120, rng) + 0.10 * noise((h, w), 40, rng)
    gap = np.clip(1.02 - middle, 0, 1) ** 0.9 * 13.0 * (1 + 0.45 * noise((h, w), 34, rng)) - 0.8      # 틈의 너비
    line = np.clip((gap - (second - first)) / 1.6, 0, 1)
    lip = np.clip((gap + 5 - (second - first)) / 6, 0, 1) * (gap > 0.6) * 0.22      # 틈 가장자리에 앉은 그을음
    alpha = np.maximum(line * 0.92, lip)
    save(trimmed(shrink(inked(alpha, np.array([20.0, 17, 19])), wide)), name, 64)


def rock():
    """하늘에서 떨어지는 먹바위. 울퉁불퉁한 덩어리에 위쪽만 마른 붓결로 밝히고, 갈라진 금을 굵은 먹선으로 긋는다."""
    from brush import outline
    rng = np.random.default_rng(8)
    high, wide = 440, 500
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    x, y = xx - 250 + 26 * noise((high, wide), 70, rng) + 5 * noise((high, wide), 14, rng), (yy - 220) * 1.14 + 22 * noise((high, wide), 60, rng) + 5 * noise((high, wide), 12, rng)
    turn = np.arctan2(y, x)
    size = np.zeros((high, wide))
    for i in range(9):      # 모난 둘레: 여러 방향에서 깎아 낸다
        way = i * 2 * np.pi / 9 + rng.normal(0, 0.16)
        size = np.maximum(size, (x * np.cos(way) + y * np.sin(way)) / rng.uniform(158, 198))
    solid = np.clip((1.0 - size) * 60, 0, 1)
    spots = [(rng.uniform(-170, 170), rng.uniform(-150, 150)) for _ in range(9)]      # 금이 가는 덩이들
    first, second = np.full((high, wide), 1e9), np.full((high, wide), 1e9)
    lump = np.zeros((high, wide))
    for (u, v) in spots:
        far = np.hypot(x - u, y - v)
        lump = np.where(far < first, rng.uniform(-13, 13), lump)
        second = np.minimum(second, np.maximum(first, far))
        first = np.minimum(first, far)
    crack_line = np.clip((7.0 + 4 * noise((high, wide), 26, rng) - (second - first)) / 3.0, 0, 1)
    light = np.clip(-(y * 0.85 + x * 0.35) / 190 + 0.10, -1, 1)      # 왼쪽 위에서 비친다
    strokes = ndimage.gaussian_filter(rng.normal(size=(high, wide)), (1.3, 16))
    strokes = ndimage.rotate(strokes / strokes.std(), 24, reshape=False, mode="wrap")
    dry = np.clip(light * 1.5 + 0.55 * strokes - 0.15, 0, 1)
    tone = 30 + ndimage.gaussian_filter(lump, 3) + 74 * dry * np.clip((1.0 - size) * 7, 0, 1) + 4 * noise((high, wide), 6, rng)
    tone = tone * (1 - crack_line) + 12 * crack_line
    save(shrink(trimmed(outline(inked(solid, tone.clip(12, 130)[..., None]), 7, 18.0)), 260), "rock", 64)


def sky():
    """산 뒤의 하늘. 위는 새까맣고 산 아래로 갈수록 잿빛 안개다. 맨 아래는 숲 바닥으로 풀린다."""
    rng = np.random.default_rng(31)
    high, wide = 300, 700
    down = np.linspace(0, 1, high)[:, None]
    tone = 26 + 104 * down ** 1.15
    streak = ndimage.gaussian_filter(rng.normal(size=(high, wide)), (9, 60))
    puff = noise((high, wide), 80, rng) * 0.6 + noise((high, wide), 34, rng) * 0.4
    tone = tone * (1 + 0.16 * streak / streak.std() + 0.13 * puff)
    alpha = np.clip((0.97 - down) / 0.34 + 0.16 * puff * np.clip((down - 0.6) / 0.2, 0, 1), 0, 1) * np.clip((1 - down) / 0.03, 0, 1)
    save(inked(np.broadcast_to(alpha, tone.shape), tone[..., None] * np.array([1.0, 0.95, 0.97])), "sky")


def dusk():
    """화면 가장자리에서 안으로 번진 먹. 화면 크기로 늘려 쓴다."""
    rng = np.random.default_rng(17)
    high, wide = 360, 640
    yy, xx = np.mgrid[0:high, 0:wide].astype(float)
    x, y = (xx - wide / 2 + 0.5) / (wide / 2), (yy - high / 2 + 0.5) / (high / 2)
    far = (np.abs(x) ** 2.6 + np.abs(y) ** 2.6) ** (1 / 2.6)
    far = far + 0.045 * noise((high, wide), 90, rng) + 0.022 * noise((high, wide), 30, rng)
    alpha = 0.90 * np.clip((far - 0.46) / 0.68, 0, 1) ** 1.75
    save(inked(alpha, np.array([11.0, 10, 12])), "dusk")


def ash():
    """날리는 재 한 조각"""
    rng = np.random.default_rng(2)
    yy, xx = np.mgrid[0:28, 0:28] - 13.5
    far = np.hypot(xx / 9.5, yy / 6.0) + 0.30 * noise((28, 28), 7, rng)
    save(inked(np.clip((1.0 - far) / 0.35, 0, 1) * 0.85, np.array([30.0, 27, 29])), "ash")


if __name__ == "__main__":
    makers = {"moon": moon, "peaks": peaks, "woods": woods, "trees": trees, "post": post, "bones": bones, "ground": ground, "rock": rock, "sky": sky,
              "dusk": dusk, "ash": ash}
    for asked in sys.argv[1:] or makers:
        makers[asked]()
