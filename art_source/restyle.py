"""실물처럼 보이던 무구(방울, 신칼, 부채)와 우스꽝스럽던 장승을 조선 그림답게 다시 그린다. 이 컴퓨터의 ComfyUI로 그린다. 사용: restyle.py <이름:본뜰 그림:씨앗> ..."""
import sys
from pathlib import Path

import comfy

HERE = Path(__file__).parent
FOLK = (" Painted like an old Joseon dynasty folk painting (minhwa) with a soft worn brush on mulberry paper: loose uneven black ink outline that swells and thins, one single flat matte wash of color that does not quite fill the outline, two or three quick dry brush strokes. "
        "Absolutely no shading, no gradient, no highlight, no reflection, no metal shine, no 3D volume, no realistic detail, very simple. Only the object, no person, no hand. Centered, large, plain pure white background, no shadow, no text.")
BOLD = (" Painted with a very wide wet ink brush in a few bold strokes, like an old Korean woodblock talisman print: the wood is one almost solid flat black ink mass with rough dry brush edges, and the face is left as big simple bare white paper shapes cut into the black. "
        "Black, dark grey and white only. No thin lines, no hatching, no engraving, no shine, no highlights, no wood grain, no 3D shading, no realistic detail. Strict front view, full height visible, centered, fills the picture, plain pure white background, no shadow, no text, no letters. "
        "Cold, silent, majestic and frightening. No smile, no pointed ears, no horns, no hair, no arms, no legs, no person, no branches.")
WORDS = {
    "bell": "Redraw it as one Korean shaman bell rattle: a cluster of seven round bells drawn as plain flat ochre yellow circles, each with one short black ink slit, on a short straight black ink stick, with two long black and grey ink ribbon strokes trailing below." + FOLK,
    "knife": "Redraw it as one Korean shaman ritual knife: a wide short blade left as bare white paper inside a rough black ink outline, with one grey ink stroke along the back of the blade, a short black ink handle, and a bundle of three long white paper streamers drawn with a few quick ink lines. The knife is upright, blade pointing up." + FOLK,
    "fan": "Redraw it as one open Korean folding fan: a wide half circle of bare white paper with only seven thin ink rib lines, and on it a small quick ink painting of three mountain peaks, dark ink end sticks, a short ochre yellow tassel at the pivot." + FOLK,
    "guard_c": ("Replace the character with one towering ancient Korean jangseung, a village guardian spirit post: a tall heavy black wooden pillar, wider at the head than at the foot, wearing a tall black Korean official crown carved from the same wood. The carved face covers the upper half: two narrow slanted glaring eyes with tiny pupils looking down, "
                "thick heavy brows that sweep up like flames, a broad flat nose, a long wide mouth with both corners pulled down and four big fangs, a stiff straight wedge beard. A thick twisted straw rope with torn white paper strips hangs around the pillar below the face.") + BOLD,
    "guard_d": ("Replace the character with one towering ancient Korean jangseung, a village guardian spirit post like a wrathful temple gate king: a huge black wooden pillar with a carved stern warrior face, heavy overhanging brow like a cliff that casts the eyes into deep black sockets, only two small white slits of eyes glowing inside, "
                "a big hooked nose, a wide clenched mouth turned down with two long tusks rising from the lower jaw, deep carved wrinkles. The top of the post is cracked and split. A thick twisted straw rope with torn white paper strips hangs around the pillar below the face.") + BOLD,
}
if __name__ == "__main__":
    comfy.start()
    for item in sys.argv[1:]:
        name, source, seed = item.split(":")
        comfy.repaint(HERE / f"{source}.png", WORDS[name], int(seed)).save(HERE / f"_r_{name}_{seed}.png")
        print(name, seed, flush=True)
    comfy.stop()
