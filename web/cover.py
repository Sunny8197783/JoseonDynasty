"""첫 화면 그림(web/cover.png)을 게임 그림으로 엮는다. InkShaman 폴더에서 실행한다."""
from PIL import Image, ImageDraw, ImageFont

W, H = 900, 560
cover = Image.new("RGBA", (W, H))
sun = Image.open("ui/sun.png").convert("RGBA").resize((470, 470), Image.LANCZOS)
cover.alpha_composite(sun, (40, 20))
hero = Image.open("player/ready.png").convert("RGBA")
hero = hero.crop(hero.getbbox())
hero = hero.resize((hero.width * 420 // hero.height, 420), Image.LANCZOS)
cover.alpha_composite(hero, (20, 130))
pen = ImageDraw.Draw(cover)
font = ImageFont.truetype("ui/font/NanumBrushScript-Regular.ttf", 230)
for line, y in (("수묵", 60), ("무당", 265)):
    pen.text((560, y), line, font=font, fill=(34, 30, 34, 255), stroke_width=3, stroke_fill=(34, 30, 34, 255))
cover.save("web/cover.png", optimize=True)
