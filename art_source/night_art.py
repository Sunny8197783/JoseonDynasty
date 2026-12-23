"""10분 밤에 새로 들어가는 그림의 주문: 중간 보스 둘, 두억시니 싸움터, 무기마다의 깨달음. 이 컴퓨터의 ComfyUI로 그린다.
사용: night_art.py <이름:본뜰 그림:씨앗> ...  본뜰 그림이 -면 글만 보고 그린다. 결과는 _m_이름_씨앗.png"""
import sys
from pathlib import Path

import comfy
from awaken_art import INK
from more_poses import STYLE

HERE = Path(__file__).parent
KEEP = "Keep exactly the same character, clothes, face and drawing style. Only change the pose: "
WORDS = {
    # 얼굴이 먹안개에 가린 장군신
    "general_veil": ("Keep the same standing pose, armor coat, helmet and arms. The face is completely gone: under the helmet there is only deep black ink shadow that melts into soft drifting ink mist, no eyes, no nose, no mouth, no beard, no skin. "
                     "The mist also covers the neck and the chest a little. The outline of the body is looser, painted with wet brush strokes that bleed.") + INK,
    # 중간 보스 1: 구미호
    "gumiho": ("Replace the character with a huge nine-tailed fox spirit of Korean folklore, a real four-legged animal: a lean long-legged white fox walking to the left on four legs, long narrow snout, tall pointed ears, two slanted sharp dark eyes, "
               "and exactly nine very long thick bushy white tails with black tips fanning out high behind it like a big open fan to the upper right. No clothes, no mask, no collar, no markings on the face, no fire.") + STYLE,
    # 중간 보스 2: 저승사자
    "saja": ("Replace the character with a gigantic tall gaunt Korean grim reaper of Joseon folklore: a black gat, the round Korean horsehair hat with a wide flat thin brim and a tall narrow cylinder top, tied under the chin with a black string, a pale chalk white long thin face with deep black hollow eye sockets and a thin closed mouth, "
             "a very long wide-sleeved plain black Korean durumagi robe with a white collar that reaches the ground and fades into ragged ink wisps with no feet. One hand holds a thick coiled rope. Three-quarter view facing left, standing very straight and still.") + STYLE.replace("No straw hat, ", "No straw hat, no yellow, "),
    # 옷깃이 양복처럼 보여서 다시: 겹쳐 여민 두루마기 깃
    "saja_robe": ("Keep the same character, hat, pale hollow-eyed face, rope, pose and drawing style. Only redraw the neck and chest: it is a traditional Korean hanbok robe whose two front panels cross over each other in a deep V, "
                  "edged with one narrow plain white cloth band that runs diagonally across the chest, tied at the side with one long black ribbon. Absolutely no shirt, no collar points, no necktie, no lapels, no buttons.") + STYLE.replace("No straw hat, ", "No straw hat, no yellow, "),
    # 꼬리는 하나만 그려 아홉 번 붙인다. 뽑기로는 수가 맞지 않는다.
    "fox_body": ("Keep the same white fox, face, legs and drawing style. Remove every tail completely: the rump is smooth and round with short fur and there is no tail at all, only empty white paper behind it.") + STYLE,
    "fox_tail": ("One single long thick bushy white fox tail alone, isolated object, no fox, no body: it stands upright, narrow at the bottom, swelling wide in the middle, curving gently and ending in a pointed black ink tip at the top. "
                 "Black brush outline, a few dry brush hair strokes and light grey wash.") + INK,
    "saja_black": ("Keep the same character, hat, pose, crossed collar and drawing style. Paint the whole robe, both sleeves and the skirt solid deep black ink, with only a few thin grey brush lines for the folds. The narrow collar band stays white. "
                   "The face is chalk white, long and gaunt like a skull with two big empty black eye holes, no pupils, thin closed mouth. The bottom of the robe dissolves into ragged floating ink wisps, no shoes, no feet. One hand holds a coiled thick rope.") + STYLE.replace("No straw hat, ", "No straw hat, no yellow, "),
    # 직접 그려 얹은 갓(saja_gat.py)을 같은 붓으로 다시 그리게 한다
    "saja_gat": ("Keep exactly the same character, wide flat round brim hat, hat string, face, black robe, rope, pose and drawing style. Only make the hat look painted with the same ink brush: thin wide brim, tall narrow crown. The robe has no belt.") + STYLE.replace("No straw hat, ", "No straw hat, no yellow, "),
    # 부적: 타오르는 부적
    "ink_flame": ("One single burst of black ink fire seen from the front: jagged flame tongues of wet black brush strokes exploding outward in all directions from an empty white center, sparks and torn scraps of paper flying off, dry brush edges. Isolated object, roughly round.") + INK,
    # 두억시니 싸움터
    "lair_back": ("A wide panorama of a cursed valley at night: a wall of jagged black dead trees with twisted bare branches like claws on both sides, steep pitch black mountains behind them, thick grey mist lying low in front. One enormous full moon hangs low in the middle between the mountains, painted as a plain empty pale disc. "
                  "Oppressive, frightening, silent. Traditional Korean ink wash painting, very heavy black ink, wet bleeding edges, dry brush. Black and grey only, no people, no animals, no buildings, no text, no seal, no frame."),
    "lair_tree": "One single dead leafless tree, thick black twisted trunk leaning, bare crooked branches spreading like long claws, roots gripping dry ground, seen from the front, isolated object." + INK,
    "lair_post": "One single old Korean village guardian totem pole (jangseung) that is broken in half and leaning, cracked dark wood, the carved face is worn away and split by a crack, a torn straw rope hanging from it, seen from the front, isolated object." + INK,
    "lair_bones": "A low pile of old animal rib bones, long leg bones and one ox skull with horns half sunk in the ground, seen from slightly above, isolated object." + INK,
    # 부채: 돌개바람
    "whirl": ("One single tall whirlwind standing upright, narrow at the bottom and wide at the top like a funnel, made only of loose curved horizontal black dry brush strokes winding around it, a few leaves and ink drops flying around, white empty gaps between the strokes. "
              "Isolated object, seen exactly from the side.") + INK,
    # 먹물: 먹 이무기
    "imugi": ("One giant black water serpent of Korean folklore (imugi) shooting straight up out of a round puddle of black ink: thick smooth snake body in one S-curve, scales hinted with a few brush marks, a long narrow dragon-like head without horns and without whiskers, mouth wide open facing left, no legs, no wings. "
              "Ink splashes around the bottom. Isolated object.") + INK,
    # 장승 부부의 지하여장군
    "jangseung_wife": ("Change only the carved figure: it becomes the female guardian post. The same black wooden post and the same drawing style, but the face is rounder with round cheeks, no beard, and on the head there is a plain round coiled braid of hair instead of the hat. "
                       "The same yellow round eyes and the same straw rope with white paper strips stay.") + INK.replace("No color, ", ""),
    # 장승 발밑에서 뻗는 뿌리
    "root_claw": ("One single thick bare tree root bursting up out of cracked ground like a giant bent claw: a gnarled dark root that rises, arches over to the left and ends in a sharp point, a few small side rootlets, clods of earth at the bottom. "
                  "Not a tree, no trunk, no branches, no leaves, no face. Isolated object.") + INK,
    # 산신 호랑이
    "tiger_sit": "The same white tiger with black stripes and the same drawing style, but now it sits calmly upright like a cat, side view facing left, front legs straight, tail curled around its feet, mouth closed." + INK.replace("No color, ", ""),
    "tiger_pounce": "The same white tiger with black stripes and the same drawing style, but now it pounces down to the left: the whole body is stretched in the air, both front paws reach far forward and down with open claws, mouth wide open, hind legs stretched back, tail straight." + INK.replace("No color, ", ""),
    "tiger_roar": "The same white tiger with black stripes and the same drawing style, but much more majestic and heavier, with a thick mane-like ruff: it stands with its front legs planted wide, side view facing left, head raised, roaring with its mouth wide open. No text, no letters." + INK.replace("No color, ", ""),
}
# 구미호의 몸(꼬리는 fox_tail.png를 아홉 번 붙인다)과 저승사자의 몸짓
FOX, SAJA = "the same white fox with no tail at all, ", "the same black robed grim reaper with the same black gat hat, "
POSES = {
    "fox_walk1": FOX + "walking to the left, the near front leg stretched far forward, the near hind leg stretched far back.",
    "fox_walk2": FOX + "walking to the left, the legs passing each other under the belly, one front paw lifted and bent.",
    "fox_walk3": FOX + "walking to the left, the near front leg stretched back, the near hind leg stretched forward under the belly.",
    "fox_crouch": FOX + "crouching very low like a cat before a jump, chest pressed to the ground, front legs flat forward, rump raised high, head low, teeth bared, facing left.",
    "fox_run": FOX + "in a full gallop to the left, the whole body stretched long and flat in the air, front legs reaching far forward, hind legs stretched far back.",
    "fox_howl": FOX + "standing with legs planted wide, neck stretched straight up, howling at the sky with its mouth wide open.",
    "fox_reel": FOX + "thrown back by a hit: weight on the hind legs, front legs lifted and crooked, head turned away with eyes squeezed shut and mouth open.",
    "saja_throw": SAJA + "leaning forward to the left, one long arm stretched straight out to the left with an open white hand, throwing a rope, the other arm pulled back.",
    "saja_call": SAJA + "holding up a long unrolled paper scroll in front of the chest with both hands, the scroll hangs down, the mouth slightly open as if reading a name aloud. The scroll is blank.",
    "saja_raise": SAJA + "both arms raised high to the sides with wide hanging black sleeves like the wings of a crow, white fingers spread.",
    "saja_reel": SAJA + "staggering backwards, bent at the waist, one arm in front of the face, the hat tilted.",
}
WORDS |= {name: KEEP + pose + STYLE.replace("No straw hat, ", "No straw hat, no yellow, ") for name, pose in POSES.items()}
if __name__ == "__main__":
    comfy.start()
    for item in sys.argv[1:]:
        name, source, seed = item.split(":")
        words = WORDS[name]
        size = 1024
        picture = comfy.paint(words, int(seed), size) if source == "-" else comfy.repaint(HERE / f"{source}.png", words, int(seed), size)
        picture.save(HERE / f"_m_{name}_{seed}.png")
        print(name, seed, flush=True)
    comfy.stop()
