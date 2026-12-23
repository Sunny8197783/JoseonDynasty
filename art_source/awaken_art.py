"""깨달음(오의)에 쓰는 그림의 주문. 이 컴퓨터의 ComfyUI로 그린다. 사용: awaken_art.py <이름:본뜰 그림:씨앗> ...  본뜰 그림이 -면 글만 보고 그린다."""
import sys
from pathlib import Path

import comfy

HERE = Path(__file__).parent
INK = (" Traditional Korean ink wash painting (sumukhwa), black ink on plain pure white background, bold brush outline with a few dry brush strokes and pale grey wash, very few details, strong clean silhouette, lots of empty space. "
       "No color, no text, no seal, no signature, no frame.")
SCENE = (" Traditional Korean ink wash painting (sumukhwa) on plain white background, bold expressive black brush strokes, dry brush texture, a little ink splatter, very few details, strong clear composition, lots of empty white space. "
         "Black and grey ink only. No text, no letters, no seal, no signature, no frame.")
SAME = "Keep exactly the same character with the wide straw hat with the face hidden in black shadow, the same black robe and red sash, and the same drawing style. "
WORDS = {
    # 맵에 그려지는 세 자리. 귀신보다 옅게 깔 것이라 외곽선보다 번진 먹으로 그린다
    "spot_fall": "One small steep rocky cliff with one tall narrow waterfall falling straight down its middle into a small round pool with a few curling waves at the bottom. Seen from the front, compact, wide base, the whole thing is visible and centered." + INK,
    "spot_tree": "One very old huge Korean village guardian zelkova tree with a thick short trunk and a wide round dome of dense leafy foliage painted with many soft wet ink dabs, the crown is much wider than tall, big roots gripping the ground. One thin plain straw string is tied around the trunk with a few short white cloth strips. Seen from the front, whole tree visible and centered." + INK,
    "spot_rock": "One massive smooth rounded granite boulder mountain like in the Korean painting Inwangjesaekdo, wide and low, painted with broad wet overlapping dark ink strokes going down, a few small pine trees at its foot and a thin band of mist. Seen from the front, whole rock visible and centered." + INK,
    # 명당의 기운
    "nature_wave": "One single tall rounded wave of water like a small hill, about as tall as it is wide, moving to the left, drawn like the waves in the Korean royal folding screen Irworobongdo: many rows of rounded overlapping scale-shaped ripples with thick black outlines, topped with five or six small round balls of white foam. Smooth round shapes, no claws, no fingers, no spikes, isolated object." + INK,
    "nature_surge": "One single big ocean wave rolling to the left, seen exactly from the side, like a simple bold emblem: one thick crescent-shaped body painted dark grey with a few broad black brush strokes following its curve, the top curls over forward to the left, a row of small round white foam drops along the curling crest, flat wide base. Solid, heavy, smooth. No claws, no net pattern, isolated object." + INK,
    "nature_peak": "One single tall sharp steep mountain peak shooting up like a spear, painted with long vertical ink strokes, two smaller peaks at its sides, the bottom fades into mist, isolated object, no ground line." + INK,
    "nature_root": "A bundle of three thick twisted tree roots bursting upward out of the ground like curved spears, sharp tips pointing up, rough bark, a few clods of earth flying at the bottom, isolated object, no ground line." + INK,
    # 등 뒤에 서는 장군신. 뿔, 어깨 판갑, 긴 수염, 빛나는 눈은 다른 나라 무사로 보이게 한다
    "general": ("A gigantic Korean Joseon dynasty general guardian spirit seen from the waist up, facing the viewer slightly turned to the left, like the general god in Korean shaman paintings. He wears a long plain cloth brigandine coat (dujeonggap) covered with rows of small round metal studs, wide sleeves, no shoulder plates, no scales. "
                "On his head a simple smooth round Joseon iron helmet with a narrow brim, a short spear tip and one small tassel on top, and cloth flaps with round studs covering the ears and neck. A stern broad face with thick eyebrows, wide open staring eyes and a short neat black beard. "
                "His right hand raises a Korean woldo: a long wooden pole with one single broad heavy curved blade like a big cleaver at the top end. No horns, no spikes, no sickle. Below the waist the body dissolves into soft pale ink mist.") + INK,
    # 장군신이 휘두르는 월도. 따로 그려 돌린다
    "woldo": "One single Korean woldo polearm lying perfectly horizontal, long straight thin wooden pole on the right, at the left end one single broad heavy curved blade like a crescent moon with a sharp upper tip, one small tassel tied where the blade meets the pole. The whole weapon is visible and centered, nothing else." + INK,
    # 능력치 카드. 무기는 물건으로, 능력치는 몸의 한 부분으로 그린다
    "stat_power": "One single clenched human fist raised upward with the forearm in a black sleeve, a few short bold strokes radiating around it." + INK,
    "stat_pace": "One single human hand in a black sleeve seen from the side, fingers straight and together like a knife hand, thrusting to the left very fast, five long thin horizontal dry brush speed lines trailing to the right behind the sleeve." + INK,
    "stat_size": "One big thick round open circle painted with a single bold brush stroke (enso), dry brush end, and one small calligraphy brush standing inside it." + INK,
    "stat_crit": "One round straw target with three thick rings standing upright, seen from the front, and one single straight sword stuck exactly into its center, a small burst of short strokes around the center." + INK,
    "stat_push": "One single open palm of a human hand pushing forward toward the viewer with the arm in a black sleeve, two curved shock lines around the palm." + INK,
    "stat_pull": "One single cupped human hand in a black sleeve held palm up, three small floating flame-shaped wisps are drawn toward it from the right along thin curved lines." + INK,
    "stat_wisdom": "One single calm half open human eye with a thick black eyebrow painted with a few bold strokes, a small flame reflected in the pupil." + INK,
    "stat_guard": "The upper body of a man seen from the front with both arms firmly crossed over his chest, wearing a black robe, wide straw hat covering the face in shadow, standing solid like a rock." + INK,
    "offering": "One small low Korean wooden table with one white bowl of clear water on top and two burning strips of paper beside the bowl, thin smoke rising straight up." + INK,
    "pool_card": "One flat round puddle of black ink on the ground seen from slightly above, with a thick dark rim, a few slow ripples and one single ink drop falling into the middle." + INK,
    # 검수에서 나온 다시 그리기. 말린 갈고리 파도는 일본 판화로, 밑동 있는 뿌리는 어린나무로 읽혔다
    "nature_swell": "Three long low rounded swells of river water rolling to the left, one behind another like soft round hills, seen from the side. Each swell is one single broad wet ink brush stroke, black along the round top edge and fading to pale grey and white at the bottom. A few short dry brush dashes of spray above. Much wider than tall. Smooth, calm, heavy, round tops. No curling crest, no hook, no claws, no foam balls." + INK,
    "nature_fang": "Three thick gnarled tree roots bursting up out of cracked dry ground, each one rises separately from its own crack in the ground and arches over to the side like a big curved tusk, thick at the ground and sharp at the tip, rough bark. Clods of earth and short cracks at the bottom. No tree trunk, no branches, no twigs, no leaves, not a tree." + INK,
    "stat_armor": "One single empty Korean Joseon dujeonggap armor coat seen from the front, a long thick padded cloth coat covered with rows of small round metal studs, short wide sleeves spread to both sides, belt tied at the waist, nobody wearing it, the neck opening is empty and dark." + INK,
    "stat_heart": "One simple straw scarecrow dummy tied on a wooden post, seen from the front, a round straw head without a face, and one single straight sword stuck exactly into the middle of its chest, a small burst of short strokes around that point." + INK,
    "stat_swift": "One human right hand in a black sleeve seen from the side reaching to the left, and behind it two more fading pale grey echoes of the very same hand trailing to the right, with long thin horizontal dry brush speed lines behind the sleeve on the right side only. Nothing in front of the fingers." + INK,
    "page_sword": "One single very long and very slender straight Korean sword standing upright in the exact center, point down, blade eight times longer than the handle, thin plain blade with one straight edge line, a small flat simple guard, a slim handle wrapped with cord. Flakes of black crusty grime are cracking and flying away from the blade to both sides. No round pommel, no dagger, no gems." + SCENE,
    # 두 번째 검수: 낮은 물결은 언덕으로, 매끈한 뿌리는 뿔로 읽혔다
    "nature_rush": "A rushing flood of river water surging to the left, seen from the side, long and low. The front on the left is a messy burst of white splashing water and many round flying droplets. Behind it on the right the water stretches out as many thin parallel flowing wavy ink lines that get thinner and fade away to the right. White water with black ink lines, very little grey. Much wider than tall. No curling hook, no claw shapes, no hills, no mountains." + INK,
    "nature_gnarl": "One thick old tree root bursting up out of cracked ground, twisted and knotted like a rope, rough cracked bark, it splits near the top into four or five crooked thinner root ends that spread out like a grasping hand, with many hair-thin rootlets hanging from it and clods of soil falling off. Broken ground at the bottom. No trunk, no leaves, no smooth horn, no single tip, no eye shaped hole." + INK,
    # 비급의 삽화 여섯
    "page_stroke": SAME + "He is small, lunging low at the lower left with one plain straight Korean sword with a simple black handle in his hand. One single enormous thick horizontal black brush stroke cuts through the entire picture from edge to edge behind him." + SCENE,
    "page_spot": SAME + "He is very small, standing still in front of a tall waterfall between steep mountain cliffs, a huge ink wave curls up protectively around him." + SCENE,
    "page_general": SAME + "He is very small at the bottom center, seen from behind, kneeling. Behind and above him towers a gigantic Korean Joseon general spirit in a long cloth coat covered with small round studs, a simple round iron helmet with a narrow brim and a small tassel, a short beard, holding a long pole with one broad heavy blade. No horns, no shoulder plates. His lower body fades into ink mist." + SCENE,
    "page_storm": SAME + "He is very small, standing between three flat round black ink puddles on the ground. Many thin jagged branching black lightning lines, like cracks in ice, jump from puddle to puddle and up into one dark ink cloud above." + SCENE,
    "page_heirloom": "Replace the character with one single old Korean straight sword standing upright in the center, point down, round simple guard and plain wooden handle at the top. Black crusty grime is cracking and flying away from it to both sides in flakes, and under the grime the narrow blade is clean and white with seven small dots in a zigzag line along it." + SCENE,
    "page_dance": SAME + "He is dancing on one bent leg with the other bent leg clearly lifted in front of him, both legs and both feet visible, both arms spread wide, holding a cluster of small bells in one hand and an open folding fan in the other hand, two long white ribbons swirl around him in big circles." + SCENE,
}
if __name__ == "__main__":
    comfy.start()
    for item in sys.argv[1:]:
        name, source, seed = item.split(":")
        words = WORDS[name]
        picture = comfy.paint(words, int(seed)) if source == "-" else comfy.repaint(HERE / f"{source}.png", words, int(seed))
        picture.save(HERE / f"_m_{name}_{seed}.png")
        print(name, seed, flush=True)
    comfy.stop()
