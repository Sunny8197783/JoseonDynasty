"""미니멀 주인공의 닌자풍 자세들. 다리는 게임이 직접 그리므로 몸 위주로 본다. 사용: ninja_poses.py <이름:씨앗> ..."""
import sys
from pathlib import Path

import comfy

HERE = Path(__file__).parent
KEEP = (" Same minimal character: same wide plain straw hat, face completely hidden in black shadow under the hat, no visible face, same black robe, white collar line, crimson waist sash without hanging ends. "
        "Compact cute proportions, big hat, small body. Korean ink wash painting style, bold black brush outline, a few dry grey brush strokes on the robe, very few details, strong clean silhouette. "
        "Full body, centered, plain pure white background, no shadow, no text.")
POSES = {
    "iai": "The character is in a very low iaido quick-draw stance in pure side view facing left: deep crouching lunge, front knee strongly bent, upper body bent far forward, head low. BOTH arms are bent with elbows out and BOTH closed fists are close together at the front of his waist sash: "
           "the near arm's elbow points backward behind him and its fist is at his hip, the other arm crosses in front of the belly and its fist is just in front of the first fist. No arm is stretched out. Empty fists, no sword, no weapon.",
    "iai_sword": "The character is in a very low iaido quick-draw stance in pure side view facing left: deep crouching lunge, front knee strongly bent, upper body bent far forward, head low. A sheathed katana is worn at his waist, the long dark brown scabbard sticks out straight behind him to the right. "
           "One hand grips the scabbard right at its mouth at the hip with the elbow bent backward, the other arm is bent across the belly and its hand grips the sword hilt in front of the waist. Both hands are close together. The blade is not visible.",
    "raise": "The character winds up for a slash in pure side view facing left: wide low stance, body leaning slightly back, one arm raised high up and behind his head with a closed empty fist, wide sleeve hanging down from the raised arm, the other arm forward for balance. Empty hands, no sword, no weapon.",
    "strike": "The character has just swung his arm down in pure side view facing left: wide low lunging stance, body leaning forward, one arm fully stretched forward to the left and slightly down with a closed empty fist, wide sleeve swinging, the other arm pulled back. Empty hands, no sword, no weapon.",
    "idle": "The character stands relaxed but alert like a ninja, side three-quarter view facing left, knees slightly bent, short knee-length robe, arms hidden inside the wide sleeves hanging at his sides.",
    "run": "The character does a ninja run to the left in pure side view: upper body leaning far forward, head low, both arms stretched straight back behind him, wide sleeves and short robe hem trailing back, legs in a long stride.",
    "slash": "The character has just finished a lightning-fast sword slash in pure side view facing left: very low crouching lunge, body low and leaning forward, one arm holding a single thin straight sword stretched out backwards behind him to the right, robe hem trailing.",
    "throw": "The character flicks a throwing hand like a ninja in pure side view facing left: low stance, body turned, one arm fully stretched forward to the left with two fingers pointing, the other arm pulled back, wide sleeve trailing.",
    "hurt": "The character is knocked back, side view facing left: body bent backward to the right, head and hat thrown back, arms flung forward, knees bent.",
    "down": "The character lies defeated face down flat on the ground in side view, the straw hat lying over his head, robe spread, completely flat and low.",
}
comfy.start()
for item in sys.argv[1:]:
    name, seed = item.split(":")
    comfy.repaint(HERE / "mini.png", POSES[name] + KEEP, int(seed)).save(HERE / f"n_{name}_{seed}.png")
