"""낱장을 한 장에 모아 본다. 사용: sheet.py <폴더> <간격> <결과>"""
import sys
from pathlib import Path
from PIL import Image
fs = sorted(Path(sys.argv[1]).glob("*.png"))[::int(sys.argv[2])]
o = Image.new("RGB", (1500, 300 * -(-len(fs) // 5)))
for i, f in enumerate(fs):
    o.paste(Image.open(f).convert("RGB").resize((300, 300)), (i % 5 * 300, i // 5 * 300))
o.save(sys.argv[3])
