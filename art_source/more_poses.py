"""새 귀신(수비, 몽달귀신, 처녀귀신), 보스 두억시니, 무기(방울, 부채)의 그림.
첫 자세는 주인공 그림의 화풍을, 나머지 자세는 고른 첫 자세를 본떠 그린다. 본뜰 그림이 -면 글만 보고 그린다. 사용: more_poses.py <이름:본뜰 그림:씨앗> ..."""
import sys
from pathlib import Path

import comfy

HERE = Path(__file__).parent
STYLE = (" Same drawing style as the reference: Korean ink wash painting style, bold black brush outline, a few dry grey brush strokes on the cloth, very few details, strong clean silhouette. "
         "No straw hat, no red sash, no sword, no weapon, no blood. Full body, centered, plain pure white background, no shadow, no text.")
THING = (" Same drawing style as the reference: Korean ink wash painting style, bold black brush outline, flat colors with a few dry brush strokes, clear readable silhouette. "
         "Only the object, no person, no hand. Centered, large, plain pure white background, no shadow, no text.")
SAME = "Keep exactly the same character, clothes, face and drawing style. Only change the pose: "
# 머리나 얼굴을 움직이라고 하면 원래 얼굴을 둔 채 하나를 더 그리기 쉽다. 동물 이름을 넣으면 얼굴까지 그 동물이 된다.
ONE = " It has exactly one head with one single pale mask face in the middle of the mane, exactly two arms and exactly two legs. A braided straw rope belt with two short white paper strips is tied around the waist. Nothing else is added."
LOOK = {
    "subi": ("Replace the character with a tiny non-human ghost creature that is just a round blob of thick black ink smoke: two big simple round white eyes, no mouth, no nose, no ears, no hair, no clothes, no legs. Two little stubby smoke arms reach out to the left, "
             "and the body trails off to the right into a long wispy brushstroke tail. It rushes to the left."),
    "mongdal": ("Replace the character with a Korean bachelor ghost, a gaunt young man: a full thick head of black hair combed back and parted in the middle, covering the whole scalp, tied into one long braid down his back with a dark ribbon, pale white face with deep black hollow eye sockets, no mouth. He wears a loose white Korean jeogori jacket and wide white baji trousers, "
                "the trouser hems are torn and fade into ragged strips with no feet. Side three-quarter view facing left, slouching, arms hanging down."),
    "cheonyeo": ("Replace the character with a Korean maiden ghost, tall and slender: very long straight black hair hanging in front of the shoulders and covering most of her pale white face, only one dark hollow eye visible, no mouth. She wears a long flowing plain white hanbok dress with wide white sleeves, "
                 "the long skirt is torn at the hem and trails to the right with no feet. Side three-quarter view facing left, standing still and upright, arms hanging, sleeves hiding the hands."),
    "dueok": ("Replace the character with a gigantic hulking monster spirit of Korean folklore: enormous hunched shoulders covered by a shaggy mane of thick black ink-like fur, two extremely long massive arms with huge heavy dark fists hanging to the ground, short thick legs, "
              "a small wide pale bone-white face like a plain wooden mask sunk low between the shoulders with two small angry black eye holes, no horns, no teeth. A thick straw rope is tied around its waist with a few white paper strips. Side three-quarter view facing left, standing heavily, fills the picture."),
}
POSE = {
    "mongdal_dash": SAME + "he charges to the left with his head down, body almost horizontal, both arms swept back to the right, braid and torn clothes streaming to the right.",
    "mongdal_reel": SAME + "he is knocked backward, body bent back to the right, head thrown back, both arms flung forward to the left, braid flying.",
    "cheonyeo_cast": SAME + "she raises both arms forward to the left at shoulder height, long sleeves hanging down, head tilted up, hair floating upward and spreading to the right.",
    "cheonyeo_reel": SAME + "she is knocked backward, body bent back to the right, head thrown back, both sleeves flung forward to the left, long hair flying.",
    "subi_reel": SAME + "it is knocked backward, tumbling back to the right, head thrown back, both stubby arms and the tail flung forward to the left.",
    "dueok_raise": SAME + "it rears up and lifts both huge fists high above its head, ready to smash the ground.",
    "dueok_slam": SAME + "it has just smashed both huge fists down onto the ground. The body is bent low and far forward to the left, the back is almost level, both knees are deeply bent. Both fists are planted firmly on the ground side by side in front of its feet on the left, as low as the feet. The two legs stand wide apart behind the fists on the right side, and both clawed feet are fully visible, not hidden by the arms. The mask face stays calm and frowning with open eyes and closed mouth. Wide loose trousers cover both legs down to the shins. Empty white background, no ground, no puddle, no dust." + ONE,
    "dueok_reel": SAME + "it has just been hit hard and staggers backwards to the right: the whole body leans back to the right, both arms flung out wide with open hands, one foot sliding on the ground and the other foot lifted a little to the left. The huge shaggy black mane still surrounds the pale mask face, which grimaces in pain with clenched teeth. Wide loose trousers cover both legs down to the shins." + ONE,
}
STEPS = ["legs spread wide in a long stride, the near leg stretched forward to the left and heel touching the ground, the far leg stretched back",
         "body sinking low, all weight on the bent near leg in front, the far foot peeling off the ground behind",
         "standing on the straight near leg, the far leg bent with its knee lifted, passing beside it",
         "body at its highest on the toes of the near leg, the far leg swinging forward to the left, foot in the air",
         "legs spread wide in a long stride, the far leg stretched forward to the left and heel touching the ground, the near leg stretched back",
         "body sinking low, all weight on the bent far leg in front, the near foot peeling off the ground behind",
         "standing on the straight far leg, the near leg bent with its knee lifted high, passing beside it",
         "body at its highest on the toes of the far leg, the near leg swinging forward to the left, foot in the air"]
for i, step in enumerate(STEPS, 1):
    POSE[f"mongdal_walk{i}"] = SAME + f"one frame of a slow creepy walk to the left, shoulders slumped, arms dangling: {step}."
    POSE[f"dueok_walk{i}"] = SAME + f"one frame of a slow heavy menacing walk to the left, huge arms swinging like pendulums: {step}."
POSE |= {
    "mongdal_crouch": SAME + "he crouches very low like a sprinter about to burst forward to the left, knees deeply bent, both arms pulled far back, staring ahead.",
    "mongdal_dash2": SAME + "he sprints to the left, body almost horizontal, legs crossed under the body in mid-air, both arms swept back to the right, braid streaming to the right.",
    "mongdal_skid": SAME + "he skids to a stop facing left, leaning back to the right, front leg braced straight, arms thrown forward for balance.",
    "cheonyeo_glide1": SAME + "she floats to the left, long hair and the hem of the skirt gently swaying to the right.",
    "cheonyeo_glide2": SAME + "she floats to the left, long hair and the hem of the skirt billowing far to the right, body leaning slightly forward.",
    "cheonyeo_glide3": SAME + "she floats to the left, long hair and the hem of the skirt curling back down, sleeves swaying.",
    "cheonyeo_cast1": SAME + "she bows her head deeply, both sleeves pressed against her face as if weeping, hair hanging down.",
    "cheonyeo_cast2": SAME + "she slowly lifts her head, both arms half raised to the left at waist height, hair beginning to float up.",
    "cheonyeo_throw": SAME + "she violently thrusts both arms forward to the left, body leaning far forward, hair and sleeves whipping to the right.",
    "dueok_raise1": SAME + "it starts to rear up, both huge fists lifted to chest height, elbows bent.",
    "dueok_slam1": SAME + "it is swinging both huge fists down in front of it to the left, arms at shoulder height, body lunging forward.",
    "dueok_rise": SAME + "it pushes itself up from the ground with one fist, the other arm hanging, body still bent.",
    "dueok_crouch": SAME + "it squats very low and heavy, both knees deeply bent, both fists pressed on the ground, shoulders hunched, coiled and ready to spring to the left." + ONE,
    "dueok_run1": SAME + "it runs to the left with an enormous heavy stride, body leaning far forward, the front leg stretched far out to the left, the back leg kicking off behind, one long arm swinging forward and the other swinging back. The shaggy mane and the pale mask face stay the same." + ONE,
    "dueok_run2": SAME + "it runs to the left, body leaning far forward, both legs crossing under the body in mid-stride with one knee lifted high, both long arms swinging. The shaggy mane and the pale mask face stay the same." + ONE,
    "dueok_skid": SAME + "it skids to a stop facing left, leaning back to the right, both fists dragging on the ground in front.",
    "dueok_roar1": SAME + "it draws a deep breath, chest swelling, head pulled back, both arms bent and drawn in, fists clenched.",
    "dueok_roar2": SAME + "it spreads both huge arms wide open to the sides and puffs up its chest, fists clenched. On its one pale mask face both eyes are tightly shut, only two thin slanted lines, and the mouth is a wide open black hole." + ONE,
    "dueok_roar3": SAME + "it leans forward and roars, both arms spread low to the sides with clenched fists. On its one pale mask face both eyes are tightly shut, only two thin slanted lines, and the mouth is a wide open black hole." + ONE,
    "dueok_sweep1": SAME + "it winds up for a swipe: the arm on the left side of the picture is raised high above the shoulder with an open clawed hand, the other arm hangs down with its fist near the ground." + ONE,
    "dueok_sweep2": SAME + "it swipes one huge arm horizontally across in front of it to the left, arm fully stretched, open clawed hand, body twisting.",
    "dueok_sweep3": SAME + "it has finished a huge swipe, body twisted, the striking arm wrapped across its chest to the other side, leaning forward.",
    "dueok_stomp1": SAME + "it stands on one leg and lifts the other leg out to the left side with the knee bent, the big clawed foot in the air, ready to stomp down like a sumo wrestler. Wide loose trousers cover both legs down to the shins. Both arms are bent at the sides with clenched fists, away from the legs. Only one foot touches the ground." + ONE,
    "dueok_stomp2": SAME + "it has just stomped the ground: a low wide stance, both knees bent outwards, two big clawed feet flat on the ground far apart, both fists clenched at the sides, away from the legs. Wide loose trousers cover both legs down to the shins." + ONE,
    "dueok_leap": SAME + "it is in the air in a mighty jump to the left, both arms raised high with two clenched fists above its mane, both knees bent and pulled up to the sides, both clawed feet hanging in the air apart from each other. The huge shaggy black mane still surrounds the pale wooden mask face, no beard. Wide loose trousers cover both legs down to the shins, no bare thighs." + ONE,
}
INK = " Korean ink wash brush painting, thick black ink with dry brush texture, ink splatter and a few deep crimson red strokes. Only the effect, no person, no creature, no text, centered, plain pure white background, no shadow."
FX = {
    "crack": "a round burst of cracked ground seen from directly above: jagged black cracks radiating from the center in every direction with flying ink shards",
    "fissure": "one long straight horizontal ground fissure seen from above, running from the left edge to the right edge: a jagged black crack with sharp ink spikes bursting out along both sides",
    "claw": "the marks of one huge beast claw swipe: exactly four long separate parallel slashes side by side, each one thick in the middle and tapering to a sharp thin point at both ends, all slightly curved the same way like the scratches of a tiger, running from the top right to the bottom left, white gaps between them, no ring, no circle, no spiral",
    "roar": "a round shockwave of a monster roar: three rough concentric black brush rings with jagged spikes pointing outward, empty center",
    "dust": "a low wide cloud of ink dust and small rock shards kicked up from the ground",
}
STAGE = {"1": "Keep the same drawing style, center and direction. Show the very first instant of this same effect: much smaller, thin and sharp, just starting.",
         "3": "Keep the same drawing style, center, direction and size. Show the last moment of this same effect: broken into thin dry brush fragments and scattered ink drops, mostly faded away."}
THINGS = {
    "bangul": "Replace the character with one Korean shaman bell rattle: a cluster of seven round golden brass jingle bells, each with a small dark slit, attached around a ring at the top of a short dark wooden handle, long red and blue ribbons hanging from the bottom of the handle. Upright.",
    "buchae": "Replace the character with one large open Korean folding fan, spread in a wide half circle, off-white paper with thin dark bamboo ribs, one simple red and blue taegeuk circle painted in the middle of the paper, dark wooden handle at the bottom center, a short red tassel. Upright, front view.",
}
if __name__ == "__main__":
    comfy.start()
    for item in sys.argv[1:]:
        name, source, seed = item.split(":")
        kind, stage = name[3:-1], name[-1]
        if name.startswith("fx_"):
            words = (STAGE[stage] if stage in STAGE else f"Replace the character with {FX[kind]}.") + INK
        else:
            words = LOOK[name] + STYLE if name in LOOK else POSE[name] + STYLE if name in POSE else THINGS[name] + THING
        words = words.replace("Replace the character with ", "") if source == "-" else words
        picture = comfy.paint(words, int(seed)) if source == "-" else comfy.repaint(HERE / f"{source}.png", words, int(seed))
        picture.save(HERE / f"_m_{name}_{seed}.png")
        print(name, seed, flush=True)
    comfy.stop()
