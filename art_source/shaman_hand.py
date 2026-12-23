"""달리는 무당의 뒷손. 검은 공처럼 뭉개진 주먹을, 다른 자세의 손과 같은 밝은 주먹으로 다시 그린다. 이미 고친 그림에는 다시 돌리지 않는다."""
from pathlib import Path

from PIL import Image, ImageDraw

FILE = Path(__file__).parents[1] / "player" / "shaman_run.png"
SKIN, INK = (222, 212, 196, 255), (44, 40, 44, 255)
BIG = 8


def fist(page):
    layer = Image.new("RGBA", (40 * BIG, 40 * BIG))
    pen = ImageDraw.Draw(layer)
    at = lambda *spots: [((x - 258) * BIG, (y - 192) * BIG) for x, y in spots]
    pen.polygon(at((264, 206), (270, 203), (278, 203.5), (283, 207), (284, 212), (281, 217), (274, 218.5), (266, 216)), fill=SKIN)
    for line in (((277, 206.5), (282.5, 208.5)), ((277, 210.5), (283.5, 212)), ((276.5, 214.5), (281.5, 215.8)), ((270, 205), (276, 208), (276.5, 214))):
        pen.line(at(*line), fill=INK, width=round(1.1 * BIG), joint="curve")
    page.alpha_composite(layer.resize((40, 40), Image.LANCZOS), (258, 192))
    return page


if __name__ == "__main__":
    fist(Image.open(FILE).convert("RGBA")).save(FILE)
