"""타오르는 부적의 먹 불꽃(awaken/ink_flame_1.png, _2.png)을 다듬는다. 뽑은 본 그림은 _m_ink_flame_1.png, _m_ink_flame_3.png
흰 종이를 빼고, 불꽃 속 둥근 빈자리의 가장자리에 주인공의 노란색을 얇게 두른다."""
import numpy as np
from PIL import Image
from scipy import ndimage

import tone
from paper_cut import ROOT, on_paper, picked, soft

SIDE = 440
for name, source in (("ink_flame_1", "ink_flame_1"), ("ink_flame_2", "ink_flame_3")):
    whole = on_paper(picked(source))
    ink = np.asarray(whole).astype(float)[..., 3] / 255
    solid = ndimage.gaussian_filter(ink, 6) > 0.35
    parts, count = ndimage.label(~solid)
    ys, xs = np.nonzero(solid)
    middle = (int(np.median(ys)), int(np.median(xs)))
    hole = parts == parts[middle]      # 불꽃 한가운데의 빈자리
    cy, cx = (int(v) for v in ndimage.center_of_mass(hole))
    half = 430
    page = Image.new("RGBA", (half * 2, half * 2))
    page.paste(whole, (half - cx, half - cy))
    small = page.resize((SIDE, SIDE), Image.LANCZOS)
    rgba = np.asarray(small).astype(float)
    spot = Image.new("L", (half * 2, half * 2))
    spot.paste(Image.fromarray((hole * 255).astype("uint8")), (half - cx, half - cy))
    inside = np.asarray(spot.resize((SIDE, SIDE), Image.LANCZOS)).astype(float) / 255 > 0.5
    deep = ndimage.distance_transform_edt(inside) - ndimage.distance_transform_edt(~inside)
    deep += 1.6 * soft((SIDE, SIDE), 5)      # 붓으로 두른 듯 굵기가 들쭉날쭉하게
    band = np.clip((deep + 5) / 2.5, 0, 1) * np.clip((3.5 - deep) / 2.5, 0, 1)
    alpha = rgba[..., 3] / 255
    gold = band * 0.95
    out = gold + alpha * (1 - gold)
    color = (tone.YELLOW * gold[..., None] + rgba[..., :3] * (alpha * (1 - gold))[..., None]) / np.maximum(out, 0.01)[..., None]
    done = Image.fromarray(np.dstack([color, out * 255]).clip(0, 255).astype("uint8"), "RGBA")
    done.save(ROOT / "awaken" / f"{name}.png", optimize=True)
    print(name, done.size, "빈자리 반지름", round(np.sqrt(inside.sum() / np.pi)))
