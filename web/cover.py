"""웹 첫 화면의 단추 그림(web/enter.png). 첫 화면은 빈 종이라, 누르면 그대로 게임의 첫 장면(먹 한 방울)으로 이어진다. InkShaman 폴더에서 실행한다."""
from PIL import Image, ImageDraw, ImageFont

RED, PAPER = (168, 36, 48, 255), (241, 234, 219, 230)
font = ImageFont.truetype("ui/font/NanumBrushScript-Regular.ttf", 72)
words = "들어가기"
wide = round(font.getlength(words))
button = Image.new("RGBA", (wide + 44, 110))
line = Image.open("map/border.png").convert("RGBA").crop((0, 0, 900, 48)).resize((wide + 36, 13), Image.LANCZOS)
button.alpha_composite(line, (0, 88))
ImageDraw.Draw(button).text((10, 46), words, font=font, fill=RED, anchor="lm", stroke_width=5, stroke_fill=PAPER)
button.save("web/enter.png", optimize=True)
