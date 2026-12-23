"""쓰러진 무당의 갓 깃을 뒤로 눕힌다. 둘이 나란히 서 있으면 토끼 귀로 읽혀 하나만 남긴다. 한 번만 돌린다(다시 돌리면 더 눕는다)."""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

OUT = Path(__file__).parents[1] / "player"
FEATHERS = [(70, 200), (124, 200), (123, 258), (117, 267), (108, 271), (98, 262), (72, 236)]
KEPT = [(100, 200), (124, 200), (123, 258), (117, 267), (109, 270), (104, 248)]
BASE = (113, 268)


def inside(size, points):
    big = Image.new("L", (size[0] * 4, size[1] * 4))
    ImageDraw.Draw(big).polygon([(x * 4, y * 4) for x, y in points], fill=255)
    return big.resize(size, Image.LANCZOS)


def lay(path=OUT / "shaman_down.png", turn=62):
    page = Image.open(path).convert("RGBA")
    feathers, rest = page.copy(), page.copy()
    feathers.putalpha(ImageChops.multiply(page.getchannel("A"), inside(page.size, KEPT)))
    rest.putalpha(ImageChops.multiply(page.getchannel("A"), ImageChops.invert(inside(page.size, FEATHERS))))
    lying = feathers.rotate(turn, Image.BICUBIC, center=BASE)
    lying.alpha_composite(rest)
    lying.save(path)


if __name__ == "__main__":
    lay(Path(sys.argv[1])) if len(sys.argv) > 1 else lay()
