"""동작별 첫 자세를 움직여 낱장으로 저장한다. 사용: motions.py <동작:씨앗[:장수]> ..."""
import sys
import time
from pathlib import Path

from PIL import Image

import comfy

HERE = Path(__file__).parent
STYLE = (" 2D hand-drawn animation, Korean ink wash painting style, bold black brush outlines, flat plain pure white background. "
         "Static locked camera, the whole body from hat to feet stays inside the frame, same clothes and same straw hat all the time.")
NEGATIVE = ("camera movement, zoom, pan, cut, scene change, background, ground, floor, shadow, scenery, 3d render, photo, blurry, motion blur, extra limbs, extra legs, "
            "extra arms, extra person, two people, deformed hands, text, watermark, color shift, dark background, fading, slow motion, still image")
MOTIONS = {
    "idle": ("base.png", "The man in a straw hat stands still and breathes calmly, chest and shoulders rising and falling gently, the hem of his robe, the long red sash and the braided hair cord swaying softly in a light breeze. His feet do not move."),
    "run": ("run.png", "The man in a straw hat runs in place at full speed like on a treadmill, side view, a smooth continuous looping run cycle, legs alternating, both feet always visible, trousers and feet clearly drawn, left leg then right leg, arms pumping, robe and red sash fluttering behind him. He stays in the center of the frame."),
    "slash": ("slash.png", "The man in a straw hat swings his sword down in one fast powerful diagonal slash to the left, stepping forward with his whole body, the blade cuts from above his head down to his knees, sleeves and robe whipping, then he returns to his ready stance."),
    "cast": ("cast.png", "The man in a straw hat pulls his hand back and then quickly throws the yellow paper talisman forward to the left with a sharp snap of his arm. The talisman flies away out of the frame. His sleeve and robe billow, then he lowers his arm and stands calmly."),
    "hit": ("hurt.png", "The man in a straw hat has just been hit. He staggers back half a step, plants his foot, catches his balance and quickly straightens up into a calm standing pose, arms lowering to his sides, robe settling."),
    "down": ("hurt.png", "The man in a straw hat has been defeated. He staggers, his knees give way, he drops to his knees and then collapses forward onto the ground and lies there completely motionless."),
}


def with_margin(source, scale=0.74):
    """팔과 칼이 화면 밖으로 나가지 않게 둘레에 여백을 둔다."""
    image = Image.open(source).convert("RGB").resize((round(1024 * scale),) * 2, Image.LANCZOS)
    page = Image.new("RGB", (1024, 1024), (255, 255, 255))
    page.paste(image.point(lambda v: 255 if v > 246 else v), (round(512 * (1 - scale)), round(1024 * (1 - scale) * 0.62)))
    path = source.with_name("_start_" + source.name)
    page.save(path)
    return path


comfy.start()
for item in sys.argv[1:]:
    name, seed, *rest = item.split(":")
    source, text = MOTIONS[name]
    began = time.time()
    folder = HERE / "motions" / f"{name}_{seed}"
    folder.mkdir(parents=True, exist_ok=True)
    for i, frame in enumerate(comfy.animate(with_margin(HERE / source), text + STYLE, NEGATIVE, int(seed), int(rest[0]) if rest else 49, 704, 30)):
        frame.save(folder / f"{i:03d}.png")
    print(name, seed, round(time.time() - began), "초", flush=True)
