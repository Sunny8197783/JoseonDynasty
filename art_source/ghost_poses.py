"""달걀귀신(해원굿 enm_dalgyal_gwisin) 자세들. 주인공 그림을 본떠 같은 화풍으로 그린다. 사용: ghost_poses.py <이름:씨앗> ..."""
import sys
from pathlib import Path

import comfy

HERE = Path(__file__).parent
STYLE = (" Same drawing style as the reference: Korean ink wash painting style, bold black brush outline, a few dry grey brush strokes on the cloth, very few details, strong clean silhouette. "
         "No straw hat, no sash, no red color, no sword, no weapon, no feet. Full body, centered, plain pure white background, no shadow, no text.")
LOOK = ("a small hunched Korean egg ghost. Its head is one very large, perfectly smooth, pale grey egg shape, completely blank: no eyes, no nose, no mouth, no ears. No neck, the egg head sits directly on the shoulders. "
        "Long messy black hair hangs from the back of the head down its back. It wears a torn ash-grey Korean mourning robe with long drooping sleeves that hide the hands, and the bottom hem is ragged and torn into strips, with nothing below the hem. ")
POSES = {
    "drift": "Replace the character with " + LOOK + "Side three-quarter view facing left, hunched forward, both long sleeves dangling loosely in front of it, hem and hair trailing slightly to the right.",
    "reel": "Replace the character with " + LOOK + "Side three-quarter view facing left, knocked backward: the body is bent back to the right, the egg head thrown back, both long sleeves flung forward to the left, hair flying.",
}
if __name__ == "__main__":
    comfy.start()
    for item in sys.argv[1:]:
        name, seed = item.split(":")
        comfy.repaint(HERE / "mini.png", POSES[name] + STYLE, int(seed)).save(HERE / f"g_{name}_{seed}.png")
    comfy.stop()
