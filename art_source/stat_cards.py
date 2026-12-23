"""능력치 카드 그림(growth/*.png). 주인공이 나오는 무기 카드는 cards.py가 만든다."""
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

import more_art
import puddle
import tone
from paper_cut import INK, ROOT, art, centered, fit, on_paper, picked, soft, wipe

CARDS = {"power": "stat_power_11", "pace": "stat_power_11", "size": "stat_size_11", "crit": "stat_crit_21", "shove": "stat_push_11", "pull": "stat_pull_11", "wisdom": "stat_wisdom_11",
         "guard": "stat_armor_1", "offering": "offering_11", "pool": "pool_card_11"}


def spreading():
    """작은 붓 동그라미가 큰 동그라미로 번진다."""
    page = np.zeros((400, 440))
    yy, xx = np.mgrid[0:400, 0:440]
    for reach, thick, start, much in ((40, 11, 2.2, 0.55), (92, 17, 0.9, 0.75), (160, 27, -0.7, 1.0)):
        far = np.hypot(xx - 220, yy - 200) + 1.6 * soft((400, 440), 14)
        turn = (np.arctan2(yy - 200, xx - 220) - start) % (2 * np.pi) / (2 * np.pi)      # 붓을 댄 곳에서 한 바퀴
        hair = ndimage.map_coordinates(soft((120, 900), (1.0, 60)), [np.clip((far - reach) / thick * 30 + 60, 0, 119), turn * 899], order=1)
        body = np.clip((thick * (1.0 - 0.35 * turn) - np.abs(far - reach)) / 1.6, 0, 1) * np.clip((hair + 1.9 - 2.3 * np.clip(turn - 0.45, 0, 1) * 1.6) * 2, 0, 1)
        body *= np.clip((0.965 - turn) * 60, 0, 1)
        page = np.maximum(page, body * much)
    return Image.fromarray(np.dstack([np.broadcast_to(INK, (400, 440, 3)), page * 255]).clip(0, 255).astype("uint8"), "RGBA")


def sleeve(picture):
    """종이 끝에서 자로 자른 듯한 소매를 마른 붓처럼 끝낸다. 소매는 왼쪽 아래에서 온다."""
    page = np.asarray(picture).astype(float)
    size = page.shape[0]
    y, x = np.mgrid[0:size, 0:size] / size
    dark = np.argwhere(page.min(axis=2) < 90) / size
    end = float((dark[:, 1] - dark[:, 0]).min())
    hairs = soft((900, 1), (1.2, 0))[:, 0]
    keep = np.clip((x - y - end - 0.15 - 0.03 * hairs[((x + y) * 330).astype(int) % 900]) * 60, 0, 1)
    return Image.fromarray((255 - (255 - page) * keep[..., None]).astype("uint8"))


def weak_spot():
    """급소: 달걀귀신의 머리가 비스듬히 갈라져 어긋난다."""
    ghost = fit(art("enemy/dalgyal_reel.png"), 330, 330)
    whole = Image.new("RGBA", (440, 400))
    corner = (230 - round(ghost.width * 0.5), 396 - ghost.height)
    whole.alpha_composite(ghost, corner)
    at = np.array([corner[0] + ghost.width * 0.385, corner[1] + ghost.height * 0.185])
    along = np.array([np.cos(np.radians(34)), -np.sin(np.radians(34))])
    over = np.array([along[1], -along[0]])
    y, x = np.mgrid[0:400, 0:440]
    side = (x - at[0]) * over[0] + (y - at[1]) * over[1]
    body = np.asarray(whole).astype(float)
    top, rest = body.copy(), body.copy()
    top[..., 3] *= np.clip(side - 2, 0, 1)
    rest[..., 3] *= np.clip(-side - 2, 0, 1)
    page = Image.fromarray(rest.astype("uint8"), "RGBA")
    layer = Image.new("RGBA", page.size)
    slip = along * 30 + over * 15
    layer.paste(Image.fromarray(top.astype("uint8"), "RGBA"), (round(slip[0]), round(slip[1])))
    page.alpha_composite(layer)
    big = Image.new("RGBA", (880, 800))
    pen = ImageDraw.Draw(big)
    ink = (*INK.astype(int), 255)
    t = np.linspace(0, 1, 40)
    middle = at + slip * 0.25 + np.outer(t * 330 - 175, along)      # 한쪽이 굵고 끝이 마르는 획
    half = 9.0 * np.sin(np.pi * t ** 0.55) ** 0.8
    edge = np.concatenate([middle + half[:, None] * over, (middle - half[:, None] * over * 0.7)[::-1]]) * 2
    pen.polygon([tuple(v) for v in edge], fill=ink)
    for far, off, size in ((172, -22, 6), (184, -44, 4), (160, -58, 5), (-196, 12, 5), (-212, -6, 3)):      # 획이 지나간 쪽으로 튄 먹
        cx, cy = (at + along * far + over * off) * 2
        pen.ellipse((cx - size * 2, cy - size * 2, cx + size * 2, cy + size * 2), fill=ink)
    page.alpha_composite(big.resize((440, 400), Image.LANCZOS))
    return page


def swift():
    """왼쪽으로 잇달아 내지르는 주먹. "힘" 카드의 주먹을 눕히고, 옅은 잔상 둘을 뒤에 겹친다."""
    fist = np.asarray(tone.keep(more_art.cut_out("_m_stat_power_11"))).copy()
    parts, _ = ndimage.label(fist[..., 3] > 60)
    fist[parts != np.argmax(np.bincount(parts.ravel())[1:]) + 1] = 0      # 둘레의 짧은 획은 뺀다
    fist = Image.fromarray(fist)
    fist = fist.crop(fist.getbbox()).rotate(90, expand=True)
    fist = fist.resize((286, round(fist.height * 286 / fist.width)), Image.LANCZOS)
    dry = np.clip((286 * 0.93 - np.arange(286) + 9 * soft((fist.height, 286), (1.3, 30))) / 60, 0, 1)      # 소매 끝은 마른 붓으로 풀린다
    page = Image.new("RGBA", (440, 400))
    for x, y, much in ((146, 34, 0.20), (120, 226, 0.36), (8, 128, 1.0)):
        one = np.asarray(fist).astype(float)
        one[..., 3] *= dry * much
        page.alpha_composite(Image.fromarray(one.clip(0, 255).astype("uint8"), "RGBA"), (x, y))
    big = Image.new("RGBA", (880, 800))
    pen = ImageDraw.Draw(big)
    for x, y, long, thick in ((296, 150, 120, 3.4), (304, 178, 132, 2.4), (300, 206, 96, 3.0), (300, 232, 126, 2.2)):      # 뒤로 흐르는 획
        pen.polygon([(2 * x, 2 * y - thick), (2 * x + long * 0.6, 2 * y - thick), (2 * (x + long), 2 * y), (2 * x + long * 0.6, 2 * y + thick), (2 * x, 2 * y + thick)], fill=(*INK.astype(int), 235))
    page.alpha_composite(big.resize((440, 400), Image.LANCZOS))
    return page


def card(name):
    if name == "pace":
        return swift()
    picture = picked(CARDS[name])
    if name == "size":
        return spreading()
    if name == "pool":
        return puddle.dropping()
    if name == "crit":
        return weak_spot()
    if name in ("shove", "pull"):
        picture = sleeve(picture)
    if name == "pull":      # 떠오는 것은 게임의 넋불이다
        page = Image.new("RGBA", (440, 400))
        page.alpha_composite(fit(on_paper(wipe(picture, (640, 0, 1024, 470))), 330, 260), (0, 140))
        soul = Image.open(ROOT / "growth/soul.png").convert("RGBA")
        for x, y, tall in ((262, 118, 78), (334, 72, 62), (398, 36, 46)):
            page.alpha_composite(soul.resize((tall, tall), Image.LANCZOS), (x - tall // 2, y - tall // 2))
        return page
    if name == "guard":
        return centered(tone.keep(more_art.cut_out("_m_stat_armor_1")), 440, 400, 14)
    return centered(on_paper(picture), 440, 400, 14)


def vigor():
    """붉은 획 다섯 옆에 새 획 하나가 크게 는다."""
    page = Image.new("RGBA", (440, 400))
    strokes = art("ui/life.png")
    for i in range(5):
        one = strokes.crop((96 * i, 0, 96 * i + 96, 96)).resize((104, 104), Image.LANCZOS)
        page.alpha_composite(one, (4 + i * 62, 236))
    page.alpha_composite(strokes.crop((0, 0, 96, 96)).resize((230, 230), Image.LANCZOS), (206, 14))
    return page
