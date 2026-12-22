"""새 공격(천벌, 신칼, 장승, 호랑이)과 새 직업 무당의 그림. 이 컴퓨터의 ComfyUI로 그린다. 사용: new_attacks.py <이름:본뜰 그림:씨앗> ..."""
import sys
from pathlib import Path

import comfy
from more_poses import INK, STAGE, THING

HERE = Path(__file__).parent
STYLE = (" Same drawing style as the reference: Korean ink wash painting style, bold black brush outline, a few dry grey brush strokes, very few details, strong clean silhouette. "
         "Full body, centered, plain pure white background, no shadow, no text, no blood.")
TIGER = ("Replace the character with one powerful Korean tiger painted in bold black ink like an old Korean minhwa ink painting: white fur with thick black brush stripes, big head, round fierce eyes, long thick striped tail. Strict side view facing left, ")
SAME = "Keep exactly the same tiger, stripes, face, size and drawing style. Only change the pose: "
SHAMAN = ("Keep exactly the same pose, body size, position and drawing style. Only change the clothes: a Korean shaman woman wearing a black round felt jeonrip hat with a low dome crown and a flat brim, one red tassel and two long striped pheasant feathers standing up from the hat, "
          "instead of the straw hat; a white hanbok jacket with very wide long white sleeves instead of the black robe, a dark charcoal grey skirt below the waist, and the same crimson sash. The face stays completely black in shadow under the hat. Empty hands, no sword, no weapon.")
WORDS = {
    "sinkal": "Replace the character with one Korean shaman ritual knife: a short straight wide steel blade with a rounded tip and thin engraved line, plain dark wooden handle, a brass ring at the end of the handle with a bundle of long white paper streamers tied to it. The knife is upright, blade pointing up." + THING,
    "jangseung": "Replace the character with one Korean jangseung, an old village guardian wooden totem pole: one single tall thick upright tree trunk of weathered grey-brown wood, the upper half roughly carved into a stern folk-art face made of the same bare wood: huge round bulging eyes, long fat triangular nose, wide mouth with a row of square teeth and two fangs, a short carved beard. On top a black Korean samo hat with two flat oval wings sticking out to the left and right. The lower half is a plain round log. No skin color, no neck, no western hat, no person." + THING,
    "cloud": "Replace the character with one wide flat dark thundercloud with swirling curls in the style of traditional Korean cloud patterns, heavy black ink wash, completely flat bottom edge, no lightning, no rain, nothing below the cloud." + THING,
    "tiger_run1": TIGER + "running at full gallop, body stretched out in mid-air, front legs reaching far forward to the left, back legs kicking far back, mouth open roaring." + STYLE,
    "tiger_run2": SAME + "gallop with the body bunched up, all four legs gathered together under the belly, back arched, tail raised." + STYLE,
    "tiger_run3": SAME + "gallop, the front paws landing on the ground under the chest, back legs lifted in the air behind." + STYLE,
    "tiger_run4": SAME + "gallop, back legs pushing off the ground, front legs lifted and beginning to reach forward to the left, chest up." + STYLE,
    "shaman": SHAMAN + STYLE,
    "shaman_up": SHAMAN + " Her front arm is stretched straight up high above the hat, the closed fist clearly visible above the hat, sleeve falling down to the elbow." + STYLE,
    "shaman_lie": SHAMAN + " She has fallen and lies flat on the ground face down, seen from the side, body horizontal, head and black hat on the left side touching the ground, feet on the right. Not standing." + STYLE,
    "totem": "Replace the object with one Korean jangseung, a rough village guardian totem pole carved by a farmer with an axe from a single log: a flat wide mask-like face cut into bare grey-brown wood, two perfectly round bulging ball eyes with thick rims, a big fat triangle nose, a very wide open grin showing two rows of blocky square teeth, no beard, no human skin, no hair. The log top is simply cut flat with a small wooden topknot, no hat. Below the face a long plain straight log. Naive, funny and scary folk sculpture." + THING,
    "tiger_low": TIGER + "running, all four legs folded and gathered tightly together under the belly, hind paws passing in front of the front paws, back arched high like a drawn bow, head low, tail straight up." + STYLE,
    "tiger_land": TIGER + "running, both front legs straight down with paws on the ground under the chest, head low, rump high, both hind legs lifted in the air behind, tail curved." + STYLE,
}
FX = {
    "bolt": "one single tall vertical lightning bolt striking straight down from the top edge to the bottom edge: thick jagged black ink brush stroke with a few thin side branches",
    "scorch": "a round scorch mark burst seen from directly above: thin jagged black lightning cracks radiating from a dark center, flying ink sparks",
}
if __name__ == "__main__":
    comfy.start()
    for item in sys.argv[1:]:
        name, source, seed = item.split(":")
        kind, stage = name[3:-1], name[-1]
        if name.startswith("fx_"):
            words = (STAGE[stage] if stage in STAGE else f"Replace the character with {FX[kind]}.") + INK.replace(" and a few deep crimson red strokes", "")
        else:
            words = WORDS[name.split("@")[0]]
        comfy.repaint(HERE / f"{source}.png", words, int(seed)).save(HERE / f"_m_{name.replace('@', '_')}_{seed}.png")
        print(name, seed, flush=True)
    comfy.stop()
