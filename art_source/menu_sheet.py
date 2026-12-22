"""메뉴 시험에서 찍은 화면(_menu_*.png)을 크기가 달라도 한 장으로 모은다."""
from glob import glob

from PIL import Image

W, H, COLUMNS = 640, 480, 4
shots = [shot for shot in sorted(glob("art_source/_menu_[0-9]*.png"))]
sheet = Image.new("RGB", (W * COLUMNS, H * -(-len(shots) // COLUMNS)), (60, 60, 60))
for i, shot in enumerate(shots):
    picture = Image.open(shot).convert("RGB")
    picture.thumbnail((W - 8, H - 8))
    sheet.paste(picture, (i % COLUMNS * W, i // COLUMNS * H))
sheet.save("art_source/_menu_sheet.png")
print(len(shots), "장")
