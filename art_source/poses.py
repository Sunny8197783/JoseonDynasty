"""참고 그림에서 깨끗한 주인공을 그리고, 동작별 첫 자세를 그린다. 사용: poses.py <이름:씨앗> ..."""
import sys
from pathlib import Path

import comfy

HERE = Path(__file__).parent
KEEP = (" Same man, same straw satgat hat, same black and white hanbok robe with crimson waist sash, same Korean ink wash painting style with bold black brush outlines. "
        "Full body from hat to feet visible, centered, with empty space around him. Plain pure white background, no talismans, no paper, no ink circle, no splatter, no text, no shadow.")
POSES = {
    "mini": ("base.png", "Redesign this man as a very minimal, simplified small 2D game character: compact body about three heads tall, one oversized wide straw satgat hat that completely hides his face in shadow, "
             "plain solid black ink robe with very few folds, one simple white collar line, one crimson waist sash without hanging ends, dark trousers, white leg wraps, simple black shoes. Few bold clean brush lines, large flat ink areas, strong readable silhouette. Side three-quarter view facing left, standing."),
    "base": ("reference.png", "Remove all floating paper talismans, the ink circle and every ink splatter. The man stands calmly at rest in three-quarter view facing left, both arms relaxed at his sides, both feet on the ground, robe hanging down naturally, simple compact silhouette."),
    "run": ("base.png", "The man is sprinting fast to the left, side view, body leaning forward, one knee raised high in front and the other leg stretched back, arms pumping, robe and sash streaming behind him to the right."),
    "sword": ("base.png", "The man stands in a ready fighting stance in side view facing left, knees bent, holding one long straight Korean sword with both hands, the sword raised back over his shoulder, about to strike."),
    "slash": ("sword_1.png", "He holds only one single sword. Remove the second blade behind the hat. The one sword is raised high, pointing up, held with both hands. Everything else stays identical."),
    "cast": ("base.png", "The man in side view facing left, one arm pulled back and holding a single yellow paper talisman between two fingers, about to throw it forward to the left, feet apart."),
    "hurt": ("base.png", "The man has just been hit hard from the left: he recoils backward to the right, back arched, head snapped back, chin up, face grimacing in pain, one arm flung up in front of his chest, one foot lifted off the ground, robe and sash whipping to the left."),
}
comfy.start()
for item in sys.argv[1:]:
    name, seed = item.split(":")
    source, text = POSES[name]
    comfy.repaint(HERE / source, text + KEEP, int(seed)).save(HERE / f"{name}_{seed}.png")
